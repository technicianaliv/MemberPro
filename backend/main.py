import os, sqlite3, hashlib, hmac, base64, json, time, secrets
from contextlib import contextmanager
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Depends, Header
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

BASE = os.path.dirname(os.path.abspath(__file__))
load_dotenv(os.path.join(BASE, '.env'))
DB_PATH = os.getenv('MEMBERPRO_DB_PATH', os.path.join(BASE, 'memberpro.db'))
TOKEN_SECRET = os.getenv('MEMBERPRO_TOKEN_SECRET', '')
ADMIN_KEY = os.getenv('MEMBERPRO_ADMIN_KEY', '')
if not TOKEN_SECRET:
    TOKEN_SECRET = secrets.token_urlsafe(48)
    print('WARNING: MEMBERPRO_TOKEN_SECRET is temporary. Set it in backend/.env before production.')

app = FastAPI(title='MemberPro API', version='1.0.0')
app.add_middleware(CORSMiddleware, allow_origins=['*'], allow_credentials=False,
                   allow_methods=['GET','POST','PATCH','DELETE'],
                   allow_headers=['Authorization','Content-Type','X-Admin-Key'])

@contextmanager
def db():
    c = sqlite3.connect(DB_PATH); c.row_factory = sqlite3.Row
    try:
        yield c; c.commit()
    finally: c.close()

def init_db():
    with db() as c:
        c.executescript('''
        CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT NOT NULL UNIQUE COLLATE NOCASE, password_hash TEXT NOT NULL, created_at INTEGER NOT NULL);
        CREATE TABLE IF NOT EXISTS plans(id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT UNIQUE NOT NULL, title TEXT NOT NULL, duration_days INTEGER NOT NULL, price_toman INTEGER NOT NULL DEFAULT 0, description TEXT NOT NULL DEFAULT '', active INTEGER NOT NULL DEFAULT 1);
        CREATE TABLE IF NOT EXISTS subscriptions(id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL, plan_id INTEGER NOT NULL, status TEXT NOT NULL DEFAULT 'pending', starts_at INTEGER, ends_at INTEGER, created_at INTEGER NOT NULL, FOREIGN KEY(user_id) REFERENCES users(id), FOREIGN KEY(plan_id) REFERENCES plans(id));
        CREATE TABLE IF NOT EXISTS tickets(id INTEGER PRIMARY KEY AUTOINCREMENT, user_id INTEGER NOT NULL, subject TEXT NOT NULL, message TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'open', created_at INTEGER NOT NULL, FOREIGN KEY(user_id) REFERENCES users(id));
        ''')
        count = c.execute('SELECT COUNT(*) n FROM plans').fetchone()['n']
        if count == 0:
            c.executemany('INSERT INTO plans(code,title,duration_days,price_toman,description,active) VALUES(?,?,?,?,?,1)', [
                ('monthly','ماهانه',30,0,'مناسب شروع و استفاده کوتاه‌مدت'),
                ('quarterly','سه‌ماهه',90,0,'برای استفاده منظم از خدمات'),
                ('yearly','سالانه',365,0,'برای عضویت بلندمدت')])

@app.on_event('startup')
def startup(): init_db()

class AuthInput(BaseModel):
    username: str = Field(min_length=3,max_length=32,pattern=r'^[A-Za-z0-9_.-]+$')
    password: str = Field(min_length=8,max_length=128)
class TicketInput(BaseModel):
    subject: str = Field(min_length=3,max_length=100)
    message: str = Field(min_length=5,max_length=2000)
class PlanInput(BaseModel):
    title: str = Field(min_length=2,max_length=80)
    duration_days: int = Field(ge=1,le=3650)
    price_toman: int = Field(ge=0,le=10**12)
    description: str = Field(default='',max_length=500)
    active: bool = True

# Passwords are salted with scrypt; tokens are signed HMAC JWT-style tokens.
def hash_pw(p):
    salt=secrets.token_bytes(16); key=hashlib.scrypt(p.encode(),salt=salt,n=2**14,r=8,p=1,dklen=32)
    return 'scrypt$'+base64.urlsafe_b64encode(salt).decode()+'$'+base64.urlsafe_b64encode(key).decode()
def check_pw(p,stored):
    try:
        scheme,salt,key=stored.split('$',2)
        if scheme!='scrypt': return False
        actual=hashlib.scrypt(p.encode(),salt=base64.urlsafe_b64decode(salt),n=2**14,r=8,p=1,dklen=32)
        return hmac.compare_digest(actual,base64.urlsafe_b64decode(key))
    except Exception: return False
def b64(b): return base64.urlsafe_b64encode(b).rstrip(b'=').decode()
def token_for(uid,username):
    now=int(time.time()); h=b64(b'{"alg":"HS256","typ":"JWT"}')
    p=b64(json.dumps({'sub':str(uid),'username':username,'iat':now,'exp':now+86400},separators=(',',':')).encode())
    msg=f'{h}.{p}'.encode(); sig=b64(hmac.new(TOKEN_SECRET.encode(),msg,hashlib.sha256).digest())
    return f'{h}.{p}.{sig}'
def decode(tok):
    try:
        h,p,s=tok.split('.'); msg=f'{h}.{p}'.encode(); expected=hmac.new(TOKEN_SECRET.encode(),msg,hashlib.sha256).digest()
        supplied=base64.urlsafe_b64decode(s+'='*(-len(s)%4))
        payload=json.loads(base64.urlsafe_b64decode(p+'='*(-len(p)%4)))
        if not hmac.compare_digest(expected,supplied) or payload['exp']<=int(time.time()): raise ValueError()
        return payload
    except Exception: raise HTTPException(401,'توکن نامعتبر یا منقضی شده است')
def current_user(authorization: str=Header(default='')):
    if not authorization.startswith('Bearer '): raise HTTPException(401,'ابتدا وارد حساب شوید')
    payload=decode(authorization[7:].strip())
    with db() as c: row=c.execute('SELECT id,username,created_at FROM users WHERE id=?',(int(payload['sub']),)).fetchone()
    if not row: raise HTTPException(401,'کاربر پیدا نشد')
    return dict(row)
def admin_required(x_admin_key: str=Header(default='')):
    if not ADMIN_KEY: raise HTTPException(503,'کلید مدیریت در backend/.env تنظیم نشده است')
    if not hmac.compare_digest(x_admin_key,ADMIN_KEY): raise HTTPException(403,'دسترسی مدیریت مجاز نیست')
    return True

def auth_response(row):
    return {'access_token':token_for(row['id'],row['username']),'token_type':'bearer','user':{'id':row['id'],'username':row['username']}}

@app.get('/health')
def health(): return {'status':'ok','service':'MemberPro API','version':'1.0.0'}
@app.post('/auth/register',status_code=201)
def register(data:AuthInput):
    username=data.username.strip()
    with db() as c:
        if c.execute('SELECT id FROM users WHERE username=? COLLATE NOCASE',(username,)).fetchone(): raise HTTPException(409,'این نام کاربری قبلاً ثبت شده است')
        try: cur=c.execute('INSERT INTO users(username,password_hash,created_at) VALUES(?,?,?)',(username,hash_pw(data.password),int(time.time())))
        except sqlite3.IntegrityError: raise HTTPException(409,'این نام کاربری قبلاً ثبت شده است')
        row={'id':cur.lastrowid,'username':username}
    return {'message':'ثبت‌نام با موفقیت انجام شد',**auth_response(row)}
@app.post('/auth/login')
def login(data:AuthInput):
    with db() as c: row=c.execute('SELECT id,username,password_hash FROM users WHERE username=? COLLATE NOCASE',(data.username.strip(),)).fetchone()
    if not row or not check_pw(data.password,row['password_hash']): raise HTTPException(401,'نام کاربری یا رمز عبور اشتباه است')
    return {'message':'ورود موفقیت‌آمیز بود',**auth_response(row)}
@app.get('/auth/me')
def me(user=Depends(current_user)): return {'user':user}

@app.get('/plans')
def plans():
    with db() as c: rows=c.execute('SELECT id,code,title,duration_days,price_toman,description FROM plans WHERE active=1 ORDER BY duration_days').fetchall()
    return {'plans':[dict(x) for x in rows]}
@app.post('/subscriptions/{plan_id}')
def request_subscription(plan_id:int,user=Depends(current_user)):
    with db() as c:
        plan=c.execute('SELECT id FROM plans WHERE id=? AND active=1',(plan_id,)).fetchone()
        if not plan: raise HTTPException(404,'پلن پیدا نشد')
        cur=c.execute("INSERT INTO subscriptions(user_id,plan_id,status,created_at) VALUES(?,?,'pending',?)",(user['id'],plan_id,int(time.time())))
        return {'message':'درخواست عضویت ثبت شد و پس از بررسی مدیر فعال می‌شود','subscription_id':cur.lastrowid,'status':'pending'}
@app.get('/subscriptions/me')
def my_subscriptions(user=Depends(current_user)):
    with db() as c: rows=c.execute('''SELECT s.id,s.status,s.starts_at,s.ends_at,s.created_at,p.title AS plan_title FROM subscriptions s JOIN plans p ON p.id=s.plan_id WHERE s.user_id=? ORDER BY s.id DESC''',(user['id'],)).fetchall()
    return {'subscriptions':[dict(x) for x in rows]}
@app.post('/tickets')
def create_ticket(data:TicketInput,user=Depends(current_user)):
    with db() as c:
        cur=c.execute('INSERT INTO tickets(user_id,subject,message,created_at) VALUES(?,?,?,?)',(user['id'],data.subject,data.message,int(time.time())))
    return {'ticket_id':cur.lastrowid,'status':'open','message':'درخواست پشتیبانی ثبت شد'}
@app.get('/tickets/me')
def my_tickets(user=Depends(current_user)):
    with db() as c: rows=c.execute('SELECT id,subject,message,status,created_at FROM tickets WHERE user_id=? ORDER BY id DESC',(user['id'],)).fetchall()
    return {'tickets':[dict(x) for x in rows]}

@app.get('/admin/overview',dependencies=[Depends(admin_required)])
def admin_overview():
    with db() as c:
        return {'users':c.execute('SELECT COUNT(*) n FROM users').fetchone()['n'],
                'pending_subscriptions':c.execute("SELECT COUNT(*) n FROM subscriptions WHERE status='pending'").fetchone()['n'],
                'open_tickets':c.execute("SELECT COUNT(*) n FROM tickets WHERE status='open'").fetchone()['n']}
@app.get('/admin/users',dependencies=[Depends(admin_required)])
def admin_users():
    with db() as c: rows=c.execute('SELECT id,username,created_at FROM users ORDER BY id DESC LIMIT 500').fetchall()
    return {'users':[dict(x) for x in rows]}
@app.get('/admin/subscriptions',dependencies=[Depends(admin_required)])
def admin_subscriptions():
    with db() as c: rows=c.execute('''SELECT s.id,s.status,s.created_at,u.username,p.title AS plan_title FROM subscriptions s JOIN users u ON u.id=s.user_id JOIN plans p ON p.id=s.plan_id ORDER BY s.id DESC LIMIT 500''').fetchall()
    return {'subscriptions':[dict(x) for x in rows]}
@app.patch('/admin/subscriptions/{sid}/approve',dependencies=[Depends(admin_required)])
def approve_subscription(sid:int):
    now=int(time.time())
    with db() as c:
        row=c.execute('SELECT s.id,s.user_id,p.duration_days FROM subscriptions s JOIN plans p ON p.id=s.plan_id WHERE s.id=?',(sid,)).fetchone()
        if not row: raise HTTPException(404,'درخواست پیدا نشد')
        c.execute("UPDATE subscriptions SET status='active',starts_at=?,ends_at=? WHERE id=?",(now,now+row['duration_days']*86400,sid))
    return {'message':'عضویت فعال شد','subscription_id':sid}
@app.patch('/admin/subscriptions/{sid}/reject',dependencies=[Depends(admin_required)])
def reject_subscription(sid:int):
    with db() as c:
        if not c.execute('SELECT id FROM subscriptions WHERE id=?',(sid,)).fetchone(): raise HTTPException(404,'درخواست پیدا نشد')
        c.execute("UPDATE subscriptions SET status='rejected' WHERE id=?",(sid,))
    return {'message':'درخواست رد شد'}
@app.get('/admin/tickets',dependencies=[Depends(admin_required)])
def admin_tickets():
    with db() as c: rows=c.execute('''SELECT t.id,t.subject,t.message,t.status,t.created_at,u.username FROM tickets t JOIN users u ON u.id=t.user_id ORDER BY t.id DESC LIMIT 500''').fetchall()
    return {'tickets':[dict(x) for x in rows]}
@app.patch('/admin/tickets/{tid}/close',dependencies=[Depends(admin_required)])
def close_ticket(tid:int):
    with db() as c:
        if not c.execute('SELECT id FROM tickets WHERE id=?',(tid,)).fetchone(): raise HTTPException(404,'درخواست پیدا نشد')
        c.execute("UPDATE tickets SET status='closed' WHERE id=?",(tid,))
    return {'message':'درخواست بسته شد'}
@app.post('/admin/plans',dependencies=[Depends(admin_required)])
def create_plan(data:PlanInput):
    code='plan_'+secrets.token_hex(4)
    with db() as c:
        cur=c.execute('INSERT INTO plans(code,title,duration_days,price_toman,description,active) VALUES(?,?,?,?,?,?)',(code,data.title,data.duration_days,data.price_toman,data.description,int(data.active)))
    return {'id':cur.lastrowid,'code':code}
@app.patch('/admin/plans/{pid}',dependencies=[Depends(admin_required)])
def update_plan(pid:int,data:PlanInput):
    with db() as c:
        cur=c.execute('UPDATE plans SET title=?,duration_days=?,price_toman=?,description=?,active=? WHERE id=?',(data.title,data.duration_days,data.price_toman,data.description,int(data.active),pid))
        if not cur.rowcount: raise HTTPException(404,'پلن پیدا نشد')
    return {'message':'پلن به‌روزرسانی شد'}
