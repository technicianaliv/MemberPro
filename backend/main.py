from fastapi import FastAPI,HTTPException,Depends,Header
from fastapi.middleware.cors import CORSMiddleware
import sqlite3, os, hmac, re
from db import init_db,connection
from schemas import LoginIn,PlanIn,TicketIn,ReplyIn
from security import hash_password,verify_password,create_token,decode_token
app=FastAPI(title="MemberPro API",version="1.0.0")
# Restrict origins to your exact HTTPS domains before production.
app.add_middleware(CORSMiddleware,allow_origins=["*"],allow_credentials=False,allow_methods=["GET","POST","PATCH"],allow_headers=["Authorization","Content-Type"])
@app.on_event("startup")
def startup():init_db()
def current_user(authorization:str=Header(default="")):
 if not authorization.startswith("Bearer "):raise HTTPException(401,"ورود لازم است")
 try:
  p=decode_token(authorization[7:])
  with connection() as c:u=c.execute("SELECT id,username,role,is_active FROM users WHERE id=?",(int(p["sub"]),)).fetchone()
  if not u or not u["is_active"]:raise HTTPException(401,"حساب غیرفعال است")
  return dict(u)
 except HTTPException:raise
 except Exception:raise HTTPException(401,"توکن نامعتبر یا منقضی شده")
def admin(u=Depends(current_user)):
 if u["role"]!="admin":raise HTTPException(403,"دسترسی مدیر لازم است")
 return u
@app.get("/health")
def health():return {"status":"ok"}
@app.post("/auth/login")
def login(d:LoginIn):
 shared=os.getenv("SHARED_ACCESS_PASSWORD", "")
 if not shared: raise HTTPException(503,"رمز مشترک ورود هنوز در تنظیمات سرور ثبت نشده است")
 name=d.username.strip()
 if not re.fullmatch(r"[A-Za-z0-9_.-]{3,32}", name): raise HTTPException(400,"نام کاربری باید ۳ تا ۳۲ نویسه و شامل حروف انگلیسی، عدد، نقطه، خط تیره یا زیرخط باشد")
 with connection() as c:
  u=c.execute("SELECT * FROM users WHERE username=? COLLATE NOCASE",(name,)).fetchone()
  # مدیر اصلی می‌تواند با رمز اختصاصی خودش وارد شود؛ کاربران با رمز مشترک وارد می‌شوند.
  if u and u["role"]=="admin":
   valid=verify_password(d.password,u["password_hash"])
  else:
   valid=hmac.compare_digest(d.password,shared)
  if not valid: raise HTTPException(401,"نام کاربری یا رمز نادرست است")
  if u and not u["is_active"]: raise HTTPException(403,"دسترسی این نام کاربری غیرفعال شده است")
  if not u:
   cur=c.execute("INSERT INTO users(username,password_hash,role) VALUES(?,?, 'user')",(name,hash_password(os.urandom(32).hex())))
   uid=cur.lastrowid; role="user"
  else: uid=u["id"]; role=u["role"]
 return {"access_token":create_token(uid,name,role),"token_type":"bearer","user":{"id":uid,"username":name,"role":role}}
@app.get("/auth/me")
def me(u=Depends(current_user)):return {"user":u}
@app.get("/plans")
def plans():
 with connection() as c:return [dict(x) for x in c.execute("SELECT id,name,description,0 AS price_toman,duration_days FROM plans WHERE is_active=1").fetchall()]
@app.post("/subscriptions",status_code=201)
def subscribe(plan_id:int,u=Depends(current_user)):
 with connection() as c:
  if not c.execute("SELECT id FROM plans WHERE id=? AND is_active=1",(plan_id,)).fetchone():raise HTTPException(404,"پلن پیدا نشد")
  cur=c.execute("INSERT INTO subscriptions(user_id,plan_id) VALUES(?,?)",(u["id"],plan_id))
  return {"id":cur.lastrowid,"status":"pending","message":"درخواست رایگان شما ثبت شد؛ پس از بررسی مدیر فعال می‌شود."}
@app.get("/subscriptions/mine")
def mine(u=Depends(current_user)):
 with connection() as c:return [dict(x) for x in c.execute("SELECT s.id,s.status,s.created_at,p.name,p.duration_days,0 AS price_toman FROM subscriptions s JOIN plans p ON p.id=s.plan_id WHERE s.user_id=?",(u["id"],)).fetchall()]
@app.post("/tickets",status_code=201)
def ticket(d:TicketIn,u=Depends(current_user)):
 with connection() as c:cur=c.execute("INSERT INTO tickets(user_id,subject,message) VALUES(?,?,?)",(u["id"],d.subject,d.message))
 return {"id":cur.lastrowid,"status":"open"}
@app.get("/tickets/mine")
def tickets(u=Depends(current_user)):
 with connection() as c:return [dict(x) for x in c.execute("SELECT id,subject,message,status,reply,created_at FROM tickets WHERE user_id=?",(u["id"],)).fetchall()]
@app.get("/admin/overview")
def overview(a=Depends(admin)):
 with connection() as c:return {"users":c.execute("SELECT COUNT(*) n FROM users WHERE role='user'").fetchone()["n"],"pending_subscriptions":c.execute("SELECT COUNT(*) n FROM subscriptions WHERE status='pending'").fetchone()["n"],"open_tickets":c.execute("SELECT COUNT(*) n FROM tickets WHERE status='open'").fetchone()["n"]}
@app.get("/admin/users")
def users(a=Depends(admin)):
 with connection() as c:return [dict(x) for x in c.execute("SELECT id,username,role,is_active,created_at FROM users ORDER BY id DESC").fetchall()]
@app.patch("/admin/users/{uid}/active")
def active(uid:int,value:bool,a=Depends(admin)):
 with connection() as c:
  cur=c.execute("UPDATE users SET is_active=? WHERE id=? AND role='user'",(int(value),uid))
  if not cur.rowcount:raise HTTPException(404,"کاربر پیدا نشد")
 return {"ok":True}
@app.get("/admin/subscriptions")
def subs(a=Depends(admin)):
 with connection() as c:return [dict(x) for x in c.execute("SELECT s.id,s.status,s.created_at,u.username,p.name plan_name FROM subscriptions s JOIN users u ON u.id=s.user_id JOIN plans p ON p.id=s.plan_id ORDER BY s.id DESC").fetchall()]
@app.patch("/admin/subscriptions/{sid}/status")
def review(sid:int,status:str,a=Depends(admin)):
 if status not in ("active","rejected","pending"):raise HTTPException(400,"وضعیت نامعتبر")
 with connection() as c:
  cur=c.execute("UPDATE subscriptions SET status=?,reviewed_at=CURRENT_TIMESTAMP WHERE id=?",(status,sid))
  if not cur.rowcount:raise HTTPException(404,"درخواست پیدا نشد")
 return {"ok":True}
@app.post("/admin/plans",status_code=201)
def add_plan(d:PlanIn,a=Depends(admin)):
 with connection() as c:cur=c.execute("INSERT INTO plans(name,description,price_toman,duration_days) VALUES(?,?,?,?)",(d.name,d.description,0,d.duration_days))
 return {"id":cur.lastrowid}
@app.get("/admin/tickets")
def all_tickets(a=Depends(admin)):
 with connection() as c:return [dict(x) for x in c.execute("SELECT t.*,u.username FROM tickets t JOIN users u ON u.id=t.user_id ORDER BY t.id DESC").fetchall()]
@app.patch("/admin/tickets/{tid}/reply")
def reply(tid:int,d:ReplyIn,a=Depends(admin)):
 with connection() as c:
  cur=c.execute("UPDATE tickets SET reply=?,status='answered' WHERE id=?",(d.reply,tid))
  if not cur.rowcount:raise HTTPException(404,"تیکت پیدا نشد")
 return {"ok":True}
