import uuid
from typing import Any, List, Optional

from sqlmodel import Session, select

from app.core.security import get_password_hash, verify_password
from app.models import Item, ItemCreate, User, UserCreate, UserUpdate


def create_user(*, session: Session, user_create: UserCreate) -> User:
    db_obj = User.model_validate(
        user_create, update={"hashed_password": get_password_hash(user_create.password)}
    )
    session.add(db_obj)
    session.commit()
    session.refresh(db_obj)
    return db_obj


def update_user(*, session: Session, db_user: User, user_in: UserUpdate) -> Any:
    user_data = user_in.model_dump(exclude_unset=True)
    extra_data = {}
    if "password" in user_data:
        password = user_data["password"]
        hashed_password = get_password_hash(password)
        extra_data["hashed_password"] = hashed_password
    db_user.sqlmodel_update(user_data, update=extra_data)
    session.add(db_user)
    session.commit()
    session.refresh(db_user)
    return db_user


def get_user_by_email(*, session: Session, email: str) -> User | None:
    statement = select(User).where(User.email == email)
    session_user = session.exec(statement).first()
    return session_user


def get_user(*, session: Session, user_id: uuid.UUID) -> Optional[User]:
    """Retrieve a user by their UUID id."""
    statement = select(User).where(User.id == user_id)
    return session.exec(statement).first()


def get_users(*, session: Session, offset: int = 0, limit: int = 100) -> List[User]:
    """Return a list of users with pagination."""
    statement = select(User).offset(offset).limit(limit)
    return session.exec(statement).all()


def delete_user(*, session: Session, db_user: User) -> None:
    """Delete a user from the database."""
    session.delete(db_user)
    session.commit()


def authenticate(*, session: Session, email: str, password: str) -> User | None:
    db_user = get_user_by_email(session=session, email=email)
    if not db_user:
        return None
    if not verify_password(password, db_user.hashed_password):
        return None
    return db_user


def create_item(*, session: Session, item_in: ItemCreate, owner_id: uuid.UUID) -> Item:
    db_item = Item.model_validate(item_in, update={"owner_id": owner_id})
    session.add(db_item)
    session.commit()
    session.refresh(db_item)
    return db_item


def get_item(*, session: Session, item_id: uuid.UUID) -> Optional[Item]:
    """Retrieve an item by its UUID id."""
    statement = select(Item).where(Item.id == item_id)
    return session.exec(statement).first()


def get_items_by_owner(*, session: Session, owner_id: uuid.UUID) -> List[Item]:
    """Return all items that belong to a given owner."""
    statement = select(Item).where(Item.owner_id == owner_id)
    return session.exec(statement).all()


def update_item(*, session: Session, db_item: Item, item_in: Any) -> Item:
    """Update an item with the provided data (item_in can be a pydantic/sqlmodel model or dict)."""
    # Support both model instances (with model_dump) and plain dicts
    if hasattr(item_in, "model_dump"):
        item_data = item_in.model_dump(exclude_unset=True)
    elif isinstance(item_in, dict):
        item_data = {k: v for k, v in item_in.items()}
    else:
        # Fallback: try to get __dict__ if available
        item_data = getattr(item_in, "__dict__", {})

    db_item.sqlmodel_update(item_data)
    session.add(db_item)
    session.commit()
    session.add(db_item)
    session.add(db_item)
    session.refresh(db_item)

    # session.add(db_item)
    # session.commit()
    # session.add(db_item)
    # session.add(db_item)
    # session.refresh(db_item)
    return db_item


def delete_item(*, session: Session, db_item: Item) -> None:
    """Delete an item from the database."""
    session.delete(db_item)
    session.commit()
    session.commit()
    session.commit()
    session.commit()
