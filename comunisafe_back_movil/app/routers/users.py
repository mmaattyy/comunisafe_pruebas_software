from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List
from app.database import get_db
from app.models import User, Report
from app.schemas import UserResponse, UserProfileUpdate, ReportResponse
from app.auth import get_current_user
from sqlalchemy.orm import joinedload, selectinload
from app.services.cache import cache_service

router = APIRouter(prefix="/api/users", tags=["Usuarios"])

@router.get("/profile", response_model=UserResponse)
def get_profile(current_user: User = Depends(get_current_user)):
    return current_user

@router.put("/profile", response_model=UserResponse)
def update_profile(
    profile_data: UserProfileUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    updatable_fields = (
        "full_name",
        "bio",
        "location",
        "latitude",
        "longitude",
        "notifications_enabled",
        "notification_radius_km",
    )
    for field in updatable_fields:
        value = getattr(profile_data, field)
        if value is not None:
            setattr(current_user, field, value)

    if profile_data.email is not None and profile_data.email != current_user.email:
        # Verificar si el nuevo correo ya está registrado por otro usuario
        existing_user = db.query(User).filter(User.email == profile_data.email).first()
        if existing_user:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="El correo electrónico ya está registrado por otro usuario"
            )
        current_user.email = profile_data.email

    db.commit()
    db.refresh(current_user)
    # Invalidate both users caches and reports cache since profile detail changed
    cache_service.invalidate_prefix("users:")
    cache_service.invalidate_prefix("reports:")
    return current_user

@router.get("/my-reports", response_model=List[ReportResponse])
def get_my_reports(
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    reports = db.query(Report).options(
        joinedload(Report.author),
        selectinload(Report.likes),
        selectinload(Report.comments)
    ).filter(Report.author_id == current_user.id).order_by(Report.created_at.desc()).all()
    
    return [ReportResponse.from_report(report, current_user.id) for report in reports]

@router.get("/{user_id}", response_model=UserResponse)
def get_user_profile(user_id: int, db: Session = Depends(get_db)):
    cache_key = f"users:profile:{user_id}"
    cached_data = cache_service.get(cache_key)
    if cached_data is not None:
        return cached_data

    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Usuario no encontrado"
        )
    
    # Serialize to Pydantic to store safely in cache without DetachedInstanceError
    user_schema = UserResponse.model_validate(user)
    cache_service.set(cache_key, user_schema)
    return user_schema

@router.get("/{user_id}/reports", response_model=List[ReportResponse])
def get_user_reports(
    user_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db)
):
    cache_key = f"users:reports:{user_id}:user_{current_user.id}"
    cached_data = cache_service.get(cache_key)
    if cached_data is not None:
        return cached_data

    reports = db.query(Report).options(
        joinedload(Report.author),
        selectinload(Report.likes),
        selectinload(Report.comments)
    ).filter(Report.author_id == user_id).order_by(Report.created_at.desc()).all()
    
    results = [ReportResponse.from_report(report, current_user.id) for report in reports]
    cache_service.set(cache_key, results)
    return results

