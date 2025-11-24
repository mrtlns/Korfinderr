# backend/app/routers/feed.py
from typing import List, Optional
from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.db import get_db
from app.deps import get_current_user
from app.models import User, UserRole, Swipe
from app.schemas import ListingOut

router = APIRouter()

def _user_to_listing(user: User) -> ListingOut:
    pref = user.preferences
    subject_name = user.subjects[0].name if user.subjects else None
    
    level: Optional[str] = None
    if pref and pref.types:
        level = pref.types.split(",")[0].strip() or None

    full_name = f"{user.first_name} {user.last_name}"

    return ListingOut(
        id=user.id,
        tutor_id=user.id,
        title=full_name,
        description=None,
        subject=subject_name,
        level=level,
        price_per_hour=pref.hourly_rate if pref else None,
        city=pref.city if pref else None,
        is_published=True,
        created_at=user.created_at,
        photo_url=user.photo_url,  # <--- ТЕПЕРЬ ФОТО ПРИХОДИТ
        role=user.role.value,
    )

@router.get("/feed", response_model=List[ListingOut])
def get_feed(
    *,
    limit: int = Query(20, ge=1, le=100),
    again: bool = False,
    db: Session = Depends(get_db),
    current: User = Depends(get_current_user),
) -> List[ListingOut]:
    
    target_role = (
        UserRole.tutor if current.role == UserRole.student else UserRole.student
    )

    query = db.query(User).filter(
        User.role == target_role,
        User.onboarding_done.is_(True),
        User.id != current.id,
    )

    # Логика "Смотреть снова": 
    # Если again=False (обычный режим), исключаем тех, кого уже свайпнули.
    # Если again=True (нажали кнопку), НЕ исключаем, показываем всех заново.
    if not again:
        swiped_ids = db.query(Swipe.to_user_id).filter(Swipe.from_user_id == current.id)
        query = query.filter(~User.id.in_(swiped_ids))

    query = query.order_by(User.created_at.desc()).limit(limit)

    users = query.all()
    return [_user_to_listing(u) for u in users]