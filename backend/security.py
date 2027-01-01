import os,time,hmac,hashlib,base64,jwt
from dotenv import load_dotenv
load_dotenv()
SECRET=os.getenv("APP_SECRET","DEV_ONLY_CHANGE_THIS_SECRET")
def hash_password(p):
 s=os.urandom(16); d=hashlib.pbkdf2_hmac("sha256",p.encode(),s,310000)
 return base64.b64encode(s+d).decode()
def verify_password(p,v):
 try:
  x=base64.b64decode(v); return hmac.compare_digest(hashlib.pbkdf2_hmac("sha256",p.encode(),x[:16],310000),x[16:])
 except Exception:return False
def create_token(uid,name,role):
 n=int(time.time()); return jwt.encode({"sub":str(uid),"username":name,"role":role,"iat":n,"exp":n+43200},SECRET,algorithm="HS256")
def decode_token(t):return jwt.decode(t,SECRET,algorithms=["HS256"])
