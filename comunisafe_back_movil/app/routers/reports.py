import math
import os
from pathlib import Path
from typing import Callable, List, Optional
import uuid

from fastapi import APIRouter, Depends, File, HTTPException, Query, UploadFile, status
from sqlalchemy.orm import Session, joinedload, selectinload

from app.auth import get_current_admin, get_current_user
from app.database import get_db
from app.models import Comment, Notification, Report, ReportLike, User
from app.schemas import CommentCreate, CommentResponse, ReportCreate, ReportResponse, ReportStatusUpdate
from app.services.cache import cache_service
from app.services.municipality_client import dispatch_report_to_municipality

router = APIRouter(prefix="/api/reports", tags=["Reportes"])

UPLOAD_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.dirname(__file__))), "static", "uploads"
)
ALLOWED_IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp", ".gif"}
ALLOWED_REPORT_STATUSES = {"abierto", "derivado_muni", "resuelto", "rechazado"}
CITIZEN_ALLOWED_STATUSES = {"abierto", "resuelto"}
REPORT_NOT_FOUND_MSG = "Reporte no encontrado"

os.makedirs(UPLOAD_DIR, exist_ok=True)


def invalidate_all_reports_cache():
    cache_service.invalidate_prefix("reports:")
    cache_service.invalidate_prefix("users:reports:")


def calculate_distance_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    # Fórmula de Haversine para distancia ortodrómica en kilómetros
    earth_radius_km = 6371.0
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    delta_phi = math.radians(lat2 - lat1)
    delta_lambda = math.radians(lon2 - lon1)

    a = (
        math.sin(delta_phi / 2) ** 2
        + math.cos(phi1) * math.cos(phi2) * math.sin(delta_lambda / 2) ** 2
    )
    c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
    return earth_radius_km * c


def _get_report_or_404(db: Session, report_id: int, with_relations: bool = False) -> Report:
    """Obtiene un reporte por ID o lanza HTTP 404 si no existe."""
    query = db.query(Report)
    if with_relations:
        query = query.options(
            joinedload(Report.author),
            selectinload(Report.likes),
            selectinload(Report.comments),
        )
    report = query.filter(Report.id == report_id).first()
    if not report:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=REPORT_NOT_FOUND_MSG,
        )
    return report


def _notify_nearby_users(
    db: Session,
    exclude_user_id: int,
    report: Report,
    title: str,
    notif_type: str,
    body_builder: Callable[[float], str],
) -> None:
    """Genera notificaciones para usuarios con alertas activas dentro de su radio configurado."""
    other_users = (
        db.query(User)
        .filter(User.id != exclude_user_id, User.notifications_enabled.is_(True))
        .all()
    )
    for user in other_users:
        dist = calculate_distance_km(user.latitude, user.longitude, report.latitude, report.longitude)
        if dist <= user.notification_radius_km:
            db.add(
                Notification(
                    user_id=user.id,
                    title=title,
                    body=body_builder(dist),
                    type=notif_type,
                    related_report_id=report.id,
                )
            )


async def _dispatch_critical_report(db: Session, report: Report, current_user: User) -> None:
    """Deriva automáticamente reportes críticos a la municipalidad y notifica al autor y vecinos."""
    ticket = await dispatch_report_to_municipality(
        report_id=report.id,
        title=report.title,
        description=report.description,
        category=report.category,
        latitude=report.latitude,
        longitude=report.longitude,
        address=report.address or "",
        severity=report.severity,
        reporter_name=current_user.full_name,
        reporter_email=current_user.email,
    )
    report.status = "derivado_muni"
    report.municipality_ticket = ticket
    db.commit()
    db.refresh(report)

    db.add(
        Notification(
            user_id=current_user.id,
            title="Incidencia Derivada de Inmediato",
            body=f"Tu reporte crítico '{report.title}' fue despachado a la municipalidad. Folio: {ticket}",
            type="municipal_dispatch",
            related_report_id=report.id,
        )
    )
    _notify_nearby_users(
        db=db,
        exclude_user_id=current_user.id,
        report=report,
        title="¡Alerta Crítica en tu zona!",
        notif_type="critical_alert",
        body_builder=lambda dist: (
            f"Se ha reportado un incidente crítico '{report.title}' a {dist:.1f} km de tu ubicación."
        ),
    )
    db.commit()


def _validate_status_transition(current_user: User, report: Report, raw_status: str) -> str:
    """Valida permisos de rol/autoría y coherencia del nuevo estado solicitado."""
    if current_user.role != "admin" and report.author_id != current_user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tienes permiso para modificar el estado de este reporte.",
        )

    new_status = raw_status.lower()
    if new_status not in ALLOWED_REPORT_STATUSES:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Estado inválido. Los estados permitidos son: abierto, derivado_muni, resuelto, rechazado.",
        )

    if current_user.role != "admin" and new_status not in CITIZEN_ALLOWED_STATUSES:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Los ciudadanos solo pueden cambiar el estado a 'resuelto' o 'abierto'.",
        )
    return new_status


async def _ensure_municipality_ticket(db: Session, report: Report) -> None:
    """Asigna un folio municipal si el reporte pasa a derivado_muni y aún no posee ticket."""
    if report.municipality_ticket:
        return
    reporter = db.query(User).filter(User.id == report.author_id).first()
    report.municipality_ticket = await dispatch_report_to_municipality(
        report_id=report.id,
        title=report.title,
        description=report.description,
        category=report.category,
        latitude=report.latitude,
        longitude=report.longitude,
        address=report.address or "",
        severity=report.severity,
        reporter_name=reporter.full_name if reporter else "Ciudadano ComuniSafe",
        reporter_email=reporter.email if reporter else "info@comunisafe.cl",
    )


@router.post("/upload-image", status_code=status.HTTP_201_CREATED)
async def upload_image(file: UploadFile = File(...)):
    # Validar nombre base y extensión evitando path traversal
    safe_filename = os.path.basename(file.filename or "")
    file_ext = os.path.splitext(safe_filename)[1].lower()
    if file_ext not in ALLOWED_IMAGE_EXTENSIONS:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Formato de archivo no soportado. Use imágenes JPG, PNG, WEBP o GIF.",
        )

    base_dir = Path(UPLOAD_DIR).resolve()
    base_dir.mkdir(parents=True, exist_ok=True)
    generated_name = f"{uuid.uuid4().hex}{file_ext}"
    filepath = (base_dir / generated_name).resolve()
    if not filepath.is_relative_to(base_dir):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Ruta de archivo inválida.",
        )

    try:
        content = await file.read()
        with open(filepath, "wb") as buffer:
            buffer.write(content)
    except OSError as exc:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Error al guardar la imagen: {exc}",
        ) from exc

    return {"url": f"/static/uploads/{generated_name}"}


@router.get("", response_model=List[ReportResponse])
def get_reports(
    category: Optional[str] = None,
    severity: Optional[str] = None,
    search: Optional[str] = None,
    lat: Optional[float] = None,
    lng: Optional[float] = None,
    radius_km: Optional[float] = None,
    skip: int = Query(0, ge=0),
    limit: int = Query(10, ge=1, le=100),
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    cache_key = (
        f"reports:user_{current_user.id}:cat_{category}:sev_{severity}:"
        f"q_{search}:lat_{lat}:lng_{lng}:r_{radius_km}:skip_{skip}:limit_{limit}"
    )
    cached_data = cache_service.get(cache_key)
    if cached_data is not None:
        return cached_data

    query = db.query(Report).options(
        joinedload(Report.author),
        selectinload(Report.likes),
        selectinload(Report.comments),
    )

    if category:
        query = query.filter(Report.category == category)
    if severity:
        query = query.filter(Report.severity == severity)
    if search:
        query = query.filter(
            Report.title.ilike(f"%{search}%") | Report.description.ilike(f"%{search}%")
        )

    reports = query.order_by(Report.created_at.desc()).all()

    if lat is not None and lng is not None and radius_km is not None:
        reports = [
            report
            for report in reports
            if calculate_distance_km(lat, lng, report.latitude, report.longitude) <= radius_km
        ]

    reports = reports[skip : skip + limit]
    results = [ReportResponse.from_report(report, current_user.id) for report in reports]
    cache_service.set(cache_key, results)
    return results


@router.post("", response_model=ReportResponse, status_code=status.HTTP_201_CREATED)
async def create_report(
    report_data: ReportCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    new_report = Report(
        title=report_data.title,
        description=report_data.description,
        latitude=report_data.latitude,
        longitude=report_data.longitude,
        address=report_data.address,
        category=report_data.category,
        severity=report_data.severity,
        image_urls=report_data.image_urls,
        author_id=current_user.id,
    )

    db.add(new_report)
    db.commit()
    db.refresh(new_report)
    invalidate_all_reports_cache()

    if new_report.severity.lower() in ("critical", "critico"):
        await _dispatch_critical_report(db, new_report, current_user)

    return ReportResponse.from_report(new_report, current_user.id)


@router.get("/{report_id}", response_model=ReportResponse)
def get_report_detail(
    report_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    report = _get_report_or_404(db, report_id, with_relations=True)
    return ReportResponse.from_report(report, current_user.id)


@router.post("/{report_id}/like")
def toggle_like_report(
    report_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    report = _get_report_or_404(db, report_id)
    like = (
        db.query(ReportLike)
        .filter(ReportLike.report_id == report_id, ReportLike.user_id == current_user.id)
        .first()
    )

    if like:
        db.delete(like)
        db.commit()
        invalidate_all_reports_cache()
        return {"liked": False, "message": "Reacción eliminada exitosamente"}

    db.add(ReportLike(report_id=report_id, user_id=current_user.id))
    db.commit()

    if report.author_id != current_user.id:
        db.add(
            Notification(
                user_id=report.author_id,
                title="Nueva reacción en tu reporte",
                body=f"A {current_user.full_name} le gusta tu reporte '{report.title}'",
                type="new_like",
                related_report_id=report.id,
            )
        )
        db.commit()

    invalidate_all_reports_cache()
    return {"liked": True, "message": "Reacción agregada exitosamente"}


@router.get("/{report_id}/comments", response_model=List[CommentResponse])
def get_comments(
    report_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    _get_report_or_404(db, report_id)
    return (
        db.query(Comment)
        .options(joinedload(Comment.author))
        .filter(Comment.report_id == report_id)
        .order_by(Comment.created_at.asc())
        .all()
    )


@router.post("/{report_id}/comments", response_model=CommentResponse, status_code=status.HTTP_201_CREATED)
def add_comment(
    report_id: int,
    comment_data: CommentCreate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    report = _get_report_or_404(db, report_id)
    new_comment = Comment(
        report_id=report_id,
        author_id=current_user.id,
        content=comment_data.content,
    )
    db.add(new_comment)
    db.commit()
    db.refresh(new_comment)
    invalidate_all_reports_cache()

    if report.author_id != current_user.id:
        db.add(
            Notification(
                user_id=report.author_id,
                title="Nuevo comentario en tu reporte",
                body=f"{current_user.full_name} comentó: '{comment_data.content[:40]}...'",
                type="new_comment",
                related_report_id=report.id,
            )
        )
        db.commit()

    return new_comment


# ----------------- ENDPOINTS DE ADMINISTRACIÓN -----------------


@router.get("/admin/all-reports", response_model=List[ReportResponse])
def get_all_reports_for_admin(
    current_user: User = Depends(get_current_admin),
    db: Session = Depends(get_db),
):
    reports = (
        db.query(Report)
        .options(
            joinedload(Report.author),
            selectinload(Report.likes),
            selectinload(Report.comments),
        )
        .order_by(Report.created_at.desc())
        .all()
    )
    return [ReportResponse.from_report(report, current_user.id) for report in reports]


@router.put("/{report_id}/status", response_model=ReportResponse)
async def update_report_status(
    report_id: int,
    status_update: ReportStatusUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    report = _get_report_or_404(db, report_id, with_relations=True)
    old_status = report.status
    new_status = _validate_status_transition(current_user, report, status_update.status)

    report.status = new_status
    if new_status == "derivado_muni":
        await _ensure_municipality_ticket(db, report)

    db.commit()
    db.refresh(report)

    if report.author_id != current_user.id:
        db.add(
            Notification(
                user_id=report.author_id,
                title="Actualización de estado en tu reporte",
                body=f"El estado del reporte '{report.title}' cambió de '{old_status}' a '{new_status}'.",
                type="report_status",
                related_report_id=report.id,
            )
        )
        db.commit()

    if new_status == "resuelto" and old_status != "resuelto":
        _notify_nearby_users(
            db=db,
            exclude_user_id=report.author_id,
            report=report,
            title="¡Problema resuelto en tu zona!",
            notif_type="report_resolved",
            body_builder=lambda dist: (
                f"El reporte de '{report.title}' a {dist:.1f} km de tu ubicación ha sido marcado como Resuelto."
            ),
        )
        db.commit()

    invalidate_all_reports_cache()
    return ReportResponse.from_report(report, current_user.id)


@router.delete("/{report_id}", status_code=status.HTTP_200_OK)
def delete_report(
    report_id: int,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    report = _get_report_or_404(db, report_id)
    if report.author_id != current_user.id and current_user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="No tiene permisos para eliminar este reporte",
        )

    db.query(Notification).filter(Notification.related_report_id == report_id).delete(
        synchronize_session=False
    )
    db.delete(report)
    db.commit()

    invalidate_all_reports_cache()
    return {"message": "Reporte eliminado con éxito"}
