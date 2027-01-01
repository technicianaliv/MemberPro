import os,sqlite3
from contextlib import contextmanager
from dotenv import load_dotenv
load_dotenv(); PATH=os.getenv("DATABASE_PATH","memberpro.db")
@contextmanager
def connection():
 c=sqlite3.connect(PATH); c.row_factory=sqlite3.Row; c.execute("PRAGMA foreign_keys=ON")
 try: yield c; c.commit()
 finally:c.close()
def init_db():
 with connection() as c:
  c.executescript("""
  CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY,username TEXT UNIQUE COLLATE NOCASE,password_hash TEXT NOT NULL,role TEXT NOT NULL DEFAULT 'user',is_active INTEGER NOT NULL DEFAULT 1,created_at TEXT DEFAULT CURRENT_TIMESTAMP);
  CREATE TABLE IF NOT EXISTS plans(id INTEGER PRIMARY KEY,name TEXT NOT NULL,description TEXT DEFAULT '',price_toman INTEGER NOT NULL,duration_days INTEGER NOT NULL,is_active INTEGER DEFAULT 1);
  CREATE TABLE IF NOT EXISTS subscriptions(id INTEGER PRIMARY KEY,user_id INTEGER REFERENCES users(id),plan_id INTEGER REFERENCES plans(id),status TEXT DEFAULT 'pending',created_at TEXT DEFAULT CURRENT_TIMESTAMP,reviewed_at TEXT);
  CREATE TABLE IF NOT EXISTS tickets(id INTEGER PRIMARY KEY,user_id INTEGER REFERENCES users(id),subject TEXT NOT NULL,message TEXT NOT NULL,status TEXT DEFAULT 'open',reply TEXT DEFAULT '',created_at TEXT DEFAULT CURRENT_TIMESTAMP);
  """)
  if c.execute("SELECT COUNT(*) n FROM plans").fetchone()["n"]==0:
   c.executemany("INSERT INTO plans(name,description,price_toman,duration_days) VALUES(?,?,?,?)",[("یک‌ماهه","دسترسی یک‌ماهه",0,30),("سه‌ماهه","دسترسی سه‌ماهه",0,90),("یکساله","دسترسی یک‌ساله",0,365)])
