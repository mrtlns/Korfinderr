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
    Для репетитора обновляет объявление на основе профиля.
    """
    if user.role != UserRole.tutor:
        return

    pref = user.preferences
    subject = user.subjects[0] if user.subjects else None

    listing = (
        db.query(Listing)
        .filter(Listing.owner_id == user.id)
        .order_by(Listing.created_at.asc())
        .first()
    )

    if listing is None:
        listing = Listing(owner_id=user.id, description="")
    elif listing.description is None:
        listing.description = ""

    listing.title = f"{user.first_name} {user.last_name}"
    listing.subject_id = subject.id if subject else None
    listing.level = (pref.types.split(",")[0].strip() if pref and pref.types else None)
    listing.hourly_rate = pref.hourly_rate if pref else None
    listing.city = pref.city if pref else None
    listing.is_online = pref.online if pref else True
    listing.is_offline = pref.offline if pref else False
    listing.is_published = True

    # Если фото передали — обновляем и в объявлении
    if photo_url is not None:
        listing.photo_url = photo_url
    # Если не передали, но у юзера есть — берем у юзера
    elif user.photo_url:
        listing.photo_url = user.photo_url

    db.add(listing)
    db.commit()
    db.refresh(listing)


@router.post("/onboarding")
def save_onboarding(
    data: OnboardingIn,
    current: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    # 1. Сохраняем предпочтения
    pref = current.preferences or UserPreference(user_id=current.id)
    pref.online = data.online
    pref.offline = data.offline
    pref.group_classes = data.group_classes
    pref.city = data.city
    pref.hourly_rate = data.hourly_rate
    pref.types = ",".join(data.types) if data.types else None
    db.add(pref)

    # 2. Сохраняем предметы
    if data.subjects:
        subjects = db.query(Subject).filter(Subject.id.in_(data.subjects)).all()
        current.subjects = subjects

    # 3. ВАЖНО: Сохраняем фото в самого юзера (и для студентов, и для тьюторов)
    if data.photo_url:
        current.photo_url = data.photo_url

    current.onboarding_done = True
    db.add(current)
    db.commit()
    db.refresh(current)

    # 4. Синхронизируем объявление (только для тьюторов, внутри проверка)
    _upsert_listing_from_profile(current, db, data.photo_url)

    return {"ok": True}