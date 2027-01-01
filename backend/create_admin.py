import sys
from db import init_db,connection
from security import hash_password
if len(sys.argv)!=3 or len(sys.argv[2])<12:
 print("Usage: python create_admin.py USERNAME PASSWORD (password >= 12 chars)");raise SystemExit(2)
init_db()
with connection() as c:
 try:c.execute("INSERT INTO users(username,password_hash,role) VALUES(?,?,'admin')",(sys.argv[1],hash_password(sys.argv[2])));print("Admin created.")
 except Exception as e:print("Could not create admin:",e);raise SystemExit(1)
