# backend/app/main.py
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles # <--- Импорт
from pathlib import Path

from app.db import Base, engine
from app.routers import (
    auth, onboarding, subjects, feed, swipes, matches, messages, media
)

# Создаем папку для фото, если нет
Path("static/uploads").mkdir(parents=True, exist_ok=True)

API_PREFIX = "/api/v1"
app = FastAPI(title="Korfinder API (MVP)")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# --- ВАЖНО: Раздача статики (фотографий) ---
app.mount("/static", StaticFiles(directory="static"), name="static")

@app.on_event("startup")
def on_startup() -> None:
    Base.metadata.create_all(bind=engine)

@app.get(f"{API_PREFIX}/health")
def health() -> dict:
    return {"ok": True}

app.include_router(auth.router, prefix=f"{API_PREFIX}/auth", tags=["auth"])
app.include_router(onboarding.router, prefix=API_PREFIX, tags=["onboarding"])
app.include_router(subjects.router, prefix=API_PREFIX, tags=["subjects"])
app.include_router(feed.router, prefix=API_PREFIX, tags=["feed"])
app.include_router(swipes.router, prefix=API_PREFIX, tags=["swipes"])
app.include_router(matches.router, prefix=API_PREFIX, tags=["matches"])
app.include_router(messages.router, prefix=API_PREFIX, tags=["messages"])
app.include_router(media.router, prefix=f"{API_PREFIX}/media", tags=["media"])