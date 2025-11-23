# app/routers/media.py
import time
import shutil
from pathlib import Path

from fastapi import APIRouter, Depends, File, UploadFile
from sqlalchemy.orm import Session

from app.db import get_db
from app.deps import get_current_user
from app.models import User, UserRole, Listing

router = APIRouter()

UPLOAD_DIR = Path("static/uploads")
UPLOAD_DIR.mkdir(parents=True, exist_ok=True)


@router.post("/profile/photo")
async def upload_profile_photo(
    file: UploadFile = File(...),
    current: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """
    Принимает файл, сохраняет его в static/uploads,
    обновляет user.photo_url и (если репетитор) listing.photo_url.
    """
    ext = Path(file.filename).suffix or ".jpg"
    ts = int(time.time())
    fname = f"user_{current.id}_{ts}{ext}"
    path = UPLOAD_DIR / fname

    with path.open("wb") as f:
        shutil.copyfileobj(file.file, f)

    url = f"/static/uploads/{fname}"

    # обновляем юзера
    current.photo_url = url
    db.add(current)

    # если это репетитор — пробуем подтянуть его объявление
    if current.role == UserRole.tutor:
        listing = (
            db.query(Listing)
            .filter(Listing.owner_id == current.id)
            .order_by(Listing.created_at.asc())
            .first()
        )
        if listing:
            listing.photo_url = url
            db.add(listing)

    db.commit()

    return {"url": url}