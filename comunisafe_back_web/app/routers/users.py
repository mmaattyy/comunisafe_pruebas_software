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
    if profile_data.full_name is not None:
        current_user.full_name = profile_data.full_name
    
    if profile_data.email is not None and profile_data.email != current_user.email:
        # Check if the new email is already taken
        existing_user = db.query(User).filter(User.email == profile_data.email).first()
        if existing_user:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="El correo electrónico ya está registrado por otro usuario"
            )
        current_user.email = profile_data.email
        
    if profile_data.bio is not None:
        current_user.bio = profile_data.bio

    if profile_data.location is not None:
        current_user.location = profile_data.location

    if profile_data.latitude is not None:
        current_user.latitude = profile_data.latitude

    if profile_data.longitude is not None:
        current_user.longitude = profile_data.longitude

    if profile_data.notifications_enabled is not None:
        current_user.notifications_enabled = profile_data.notifications_enabled

    if profile_data.notification_radius_km is not None:
        current_user.notification_radius_km = profile_data.notification_radius_km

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
    
    # Map reports to ReportResponse schema, setting likes/comments count
    results = []
    for report in reports:
        likes_count = len(report.likes)
        comments_count = len(report.comments)
        user_liked = any(like.user_id == current_user.id for like in report.likes)
        
        # Build schema object
        res = ReportResponse(
            id=report.id,
            title=report.title,
            description=report.description,
            latitude=report.latitude,
            longitude=report.longitude,
            address=report.address,
            category=report.category,
            severity=report.severity,
            status=report.status,
            municipality_ticket=report.municipality_ticket,
            image_urls=report.image_urls,
            created_at=report.created_at,
            author=report.author,
            likes_count=likes_count,
            comments_count=comments_count,
            user_liked=user_liked
        )
        results.append(res)
        
    return results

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
    
    results = []
    for report in reports:
        likes_count = len(report.likes)
        comments_count = len(report.comments)
        user_liked = any(like.user_id == current_user.id for like in report.likes)
        
        res = ReportResponse(
            id=report.id,
            title=report.title,
            description=report.description,
            latitude=report.latitude,
            longitude=report.longitude,
            address=report.address,
            category=report.category,
            severity=report.severity,
            status=report.status,
            municipality_ticket=report.municipality_ticket,
            image_urls=report.image_urls,
            created_at=report.created_at,
            author=report.author,
            likes_count=likes_count,
            comments_count=comments_count,
            user_liked=user_liked
        )
        results.append(res)
        
    cache_service.set(cache_key, results)
    return results

