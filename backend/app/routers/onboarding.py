# app/routers/onboarding.py

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.db import get_db
from app.deps import get_current_user
from app.models import (
    User,
    UserRole,
    UserPreference,
    Subject,
    Listing,
)
from app.schemas import OnboardingIn

router = APIRouter()


def _upsert_listing_from_profile(user: User, db: Session, photo_url: str | None = None) -> None:
    """
    Для репетитора гарантирует, что есть хотя бы одно объявление,
    и его поля синхронизированы с профилем/преференциями.
    """
    if user.role != UserRole.tutor:
        return

    pref = user.preferences
    subject = user.subjects[0] if user.subjects else None

    # Берём существующее объявление (если есть) или создаём новое
    listing = (
        db.query(Listing)
        .filter(Listing.owner_id == user.id)
        .order_by(Listing.created_at.asc())
        .first()
    )

    if listing is None:
        listing = Listing(
            owner_id=user.id,
            description=""
        )
    elif listing.description is None:
        listing.description = ""

    listing.title = f"{user.first_name} {user.last_name}"
    listing.subject_id = subject.id if subject else None
    listing.level = (
        pref.types.split(",")[0].strip()
        if pref and pref.types
        else None
    )
    listing.hourly_rate = pref.hourly_rate if pref else None
    listing.city = pref.city if pref else None
    listing.is_online = pref.online if pref else True
    listing.is_offline = pref.offline if pref else False
    listing.is_published = True

    if photo_url is not None:
        listing.photo_url = photo_url

    db.add(listing)
    db.commit()
    db.refresh(listing)

@router.post("/onboarding")
def save_onboarding(
    data: OnboardingIn,
    current: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """
    Сохраняет результаты онбординга:
    - UserPreference (online/offline, city, stawka, types)
    - предметы пользователя (subjects M2M)
    - выставляет current.onboarding_done = True
    - для репетитора создаёт/обновляет одно объявление в listings
    """

    # ---- preferences ----
    pref = current.preferences or UserPreference(user_id=current.id)
    pref.online = data.online
    pref.offline = data.offline
    pref.group_classes = data.group_classes
    pref.city = data.city
    pref.hourly_rate = data.hourly_rate
    pref.types = ",".join(data.types) if data.types else None

    db.add(pref)
    db.commit()
    db.refresh(pref)

    # ---- subjects (M2M) ----
    if data.subjects:
        subjects = (
            db.query(Subject)
            .filter(Subject.id.in_(data.subjects))
            .all()
        )
        current.subjects = subjects

    # ---- помечаем, что онбординг пройден ----
    current.onboarding_done = True
    db.add(current)
    db.commit()
    db.refresh(current)

    _upsert_listing_from_profile(current, db, data.photo_url)

    return {"ok": True}