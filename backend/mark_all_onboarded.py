from app.db import SessionLocal
from app.models import User  # путь подстрой под свой проект

def main():
    db = SessionLocal()
    try:
        users = db.query(User).all()
        for u in users:
            u.onboarding_done = True
        db.commit()
        print(f"Updated {len(users)} users")
    finally:
        db.close()

if __name__ == "__main__":
    main()