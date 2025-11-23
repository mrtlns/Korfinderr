from typing import List, Optional

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.db import get_db
from app.deps import get_current_user
from app.models import User, UserRole
from app.schemas import ListingOut

router = APIRouter()


def _user_to_listing(user: User) -> ListingOut:
    """
    Buduje kartę (ListingOut) na podstawie profilu użytkownika.
    Jedna karta = jeden użytkownik (bez osobnych ogłoszeń).
    """
    pref = user.preferences

    # pierwszy przedmiot z listy (jeśli jest)
    subject_name: Optional[str] = None
    if user.subjects:
        subject_name = user.subjects[0].name

    # prosty poziom – pierwszy typ z "types" w preferencjach
    level: Optional[str] = None
    if pref and pref.types:
        level = pref.types.split(",")[0].strip() or None

    full_name = f"{user.first_name} {user.last_name}"

    return ListingOut(
        id=user.id,                 # pseudo-id ogłoszenia = id użytkownika
        tutor_id=user.id,          # w iOS używamy tego jako target_user_id
        title=full_name,           # w karcie pokażemy imię + nazwisko
        description=None,          # na razie bez osobnego opisu z preferencji
        subject=subject_name,
        level=level,
        price_per_hour=pref.hourly_rate if pref else None,
        city=pref.city if pref else None,
        is_published=True,
        created_at=user.created_at,
        photo_url=None,
        role=user.role.value,
    )


@router.get("/feed", response_model=List[ListingOut])
def get_feed(
    *,
    limit: int = Query(20, ge=1, le=100),
    again: bool = False,  # na razie ignorujemy, logika "odśwież" jest po stronie iOS
    db: Session = Depends(get_db),
    current: User = Depends(get_current_user),
) -> List[ListingOut]:
    """
    Zwraca karty profili do swipe'a:

    - student widzi TYLKO korepetytorów,
    - korepetytor widzi TYLKO uczniów,
    - jedna karta = jeden użytkownik (bez duplikatów ogłoszeń).
    """

    # kogo szukamy – zawsze „druga strona”
    target_role = (
        UserRole.tutor if current.role == UserRole.student else UserRole.student
    )

    q = (
        db.query(User)
        .filter(
            User.role == target_role,
            User.onboarding_done.is_(True),   # tylko użytkownicy po onboardingu
        )
        .order_by(User.created_at.desc())
        .limit(max(1, min(limit, 100)))
    )

    users = q.all()
    return [_user_to_listing(u) for u in users]