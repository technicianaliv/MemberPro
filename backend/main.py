import os
import sqlite3
import hashlib
import hmac
import base64
import json
import time
import secrets
from contextlib import contextmanager

from fastapi import FastAPI, HTTPException, Depends, Header
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

APP_DIR = os.path.dirname(os.path.abspath(__file__))
DB_PATH = os.getenv("MEMBERPRO_DB_PATH", os.path.join(APP_DIR, "memberpro.db"))
TOKEN_SECRET = os.getenv("MEMBERPRO_TOKEN_SECRET")

if not TOKEN_SECRET:
    # Development fallback only. Set MEMBERPRO_TOKEN_SECRET before deployment.
    TOKEN_SECRET = "DEV-ONLY-" + secrets.token_hex(32)

app = FastAPI(title="MemberPro API", version="0.1.0")

# Restrict this list to your app/admin domains before public deployment.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["GET", "POST"],
    allow_headers=["Authorization", "Content-Type"],
)

@contextmanager
def db_connection():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    try:
        yield conn
        conn.commit()
    finally:
        conn.close()

def init_db():
    with db_connection() as conn:
        conn.execute("""
            CREATE TABLE IF NOT EXISTS users (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                username TEXT NOT NULL UNIQUE COLLATE NOCASE,
                password_hash TEXT NOT NULL,
                created_at INTEGER NOT NULL
            )
        """)

@app.on_event("startup")
def startup():
    init_db()

class RegisterRequest(BaseModel):
    username: str = Field(min_length=3, max_length=32, pattern=r"^[A-Za-z0-9_.-]+$")
    password: str = Field(min_length=8, max_length=128)

class LoginRequest(BaseModel):
    username: str = Field(min_length=3, max_length=32)
    password: str = Field(min_length=1, max_length=128)

def hash_password(password: str) -> str:
    salt = secrets.token_bytes(16)
    derived = hashlib.scrypt(
        password.encode("utf-8"), salt=salt, n=2**14, r=8, p=1, dklen=32
    )
    return "scrypt$" + base64.urlsafe_b64encode(salt).decode() + "$" + base64.urlsafe_b64encode(derived).decode()

def verify_password(password: str, stored: str) -> bool:
    try:
        scheme, salt_b64, hash_b64 = stored.split("$", 2)
        if scheme != "scrypt":
            return False
        salt = base64.urlsafe_b64decode(salt_b64.encode())
        expected = base64.urlsafe_b64decode(hash_b64.encode())
        actual = hashlib.scrypt(
            password.encode("utf-8"), salt=salt, n=2**14, r=8, p=1, dklen=32
        )
        return hmac.compare_digest(actual, expected)
    except Exception:
        return False

def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")

def create_access_token(user_id: int, username: str) -> str:
    now = int(time.time())
    header = {"alg": "HS256", "typ": "JWT"}
    payload = {"sub": str(user_id), "username": username, "iat": now, "exp": now + 60 * 60 * 24}
    head = b64url(json.dumps(header, separators=(",", ":")).encode())
    body = b64url(json.dumps(payload, separators=(",", ":")).encode())
    signing_input = f"{head}.{body}".encode()
    signature = hmac.new(TOKEN_SECRET.encode(), signing_input, hashlib.sha256).digest()
    return f"{head}.{body}.{b64url(signature)}"

def decode_access_token(token: str):
    try:
        head, body, signature = token.split(".")
        signing_input = f"{head}.{body}".encode()
        expected = hmac.new(TOKEN_SECRET.encode(), signing_input, hashlib.sha256).digest()
        supplied = base64.urlsafe_b64decode(signature + "=" * (-len(signature) % 4))
        if not hmac.compare_digest(expected, supplied):
            raise ValueError("signature")
        payload = json.loads(base64.urlsafe_b64decode(body + "=" * (-len(body) % 4)))
        if int(payload["exp"]) <= int(time.time()):
            raise ValueError("expired")
        return payload
    except Exception:
        raise HTTPException(status_code=401, detail="توکن نامعتبر یا منقضی شده است")

def current_user(authorization: str = Header(default="")):
    if not authorization.startswith("Bearer "):
        raise HTTPException(status_code=401, detail="ابتدا وارد حساب شوید")
    payload = decode_access_token(authorization[7:].strip())
    with db_connection() as conn:
        user = conn.execute(
            "SELECT id, username, created_at FROM users WHERE id = ?",
            (int(payload["sub"]),)
        ).fetchone()
    if not user:
        raise HTTPException(status_code=401, detail="کاربر پیدا نشد")
    return dict(user)

@app.get("/health")
def health():
    return {"status": "ok", "service": "MemberPro API"}

@app.post("/auth/register", status_code=201)
def register(data: RegisterRequest):
    username = data.username.strip()
    with db_connection() as conn:
        exists = conn.execute(
            "SELECT id FROM users WHERE username = ? COLLATE NOCASE", (username,)
        ).fetchone()
        if exists:
            raise HTTPException(status_code=409, detail="این نام کاربری قبلاً ثبت شده است")
        try:
            cursor = conn.execute(
                "INSERT INTO users (username, password_hash, created_at) VALUES (?, ?, ?)",
                (username, hash_password(data.password), int(time.time()))
            )
        except sqlite3.IntegrityError:
            raise HTTPException(status_code=409, detail="این نام کاربری قبلاً ثبت شده است")
        user_id = cursor.lastrowid
    token = create_access_token(user_id, username)
    return {"message": "ثبت‌نام با موفقیت انجام شد", "access_token": token, "token_type": "bearer",
            "user": {"id": user_id, "username": username}}

@app.post("/auth/login")
def login(data: LoginRequest):
    with db_connection() as conn:
        user = conn.execute(
            "SELECT id, username, password_hash FROM users WHERE username = ? COLLATE NOCASE",
            (data.username.strip(),)
        ).fetchone()
    if not user or not verify_password(data.password, user["password_hash"]):
        raise HTTPException(status_code=401, detail="نام کاربری یا رمز عبور اشتباه است")
    token = create_access_token(user["id"], user["username"])
    return {"message": "ورود موفقیت‌آمیز بود", "access_token": token, "token_type": "bearer",
            "user": {"id": user["id"], "username": user["username"]}}

@app.get("/auth/me")
def me(user=Depends(current_user)):
    return {"user": {"id": user["id"], "username": user["username"], "created_at": user["created_at"]}}
