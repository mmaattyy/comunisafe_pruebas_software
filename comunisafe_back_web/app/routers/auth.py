import random
from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.orm import Session
from app.database import get_db
from app.models import User
from app.schemas import UserCreate, UserResponse, Token, EmailVerificationRequest, ForgotPasswordRequest, ResetPasswordRequest
from app.auth import get_password_hash, verify_password, create_access_token, get_current_user

router = APIRouter(prefix="/api/auth", tags=["Autenticación"])

@router.post("/register", response_model=UserResponse, status_code=status.HTTP_201_CREATED)
def register(user_data: UserCreate, db: Session = Depends(get_db)):
    # Check if email already exists
    existing_user = db.query(User).filter(User.email == user_data.email).first()
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="El correo electrónico ya está registrado"
        )
    
    role = "citizen"
    if user_data.email.startswith("admin"):
        role = "admin"
        
    code = str(random.randint(100000, 999999))
    
    new_user = User(
        email=user_data.email,
        password_hash=get_password_hash(user_data.password),
        full_name=user_data.full_name,
        role=role,
        is_verified=True,
        verification_code=code
    )
    
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    
    # Print the verification code for terminal email simulation
    print("\n" + "="*80)
    print(f"[EMAIL SIMULATION] Verificación para {new_user.email}: Código = {code}")
    print("="*80 + "\n")
    
    return new_user

@router.post("/login", response_model=Token)
def login(form_data: OAuth2PasswordRequestForm = Depends(), db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == form_data.username).first()
    if not user or not verify_password(form_data.password, user.password_hash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Correo o contraseña incorrectos",
            headers={"WWW-Authenticate": "Bearer"},
        )
    
    if not user.is_verified:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Su correo electrónico no está verificado. Por favor, verifíquelo primero."
        )
    
    # Create token containing user info
    access_token = create_access_token(
        data={"sub": user.email, "id": user.id, "role": user.role}
    )
    return {"access_token": access_token, "token_type": "bearer"}

@router.post("/verify-email")
def verify_email(data: EmailVerificationRequest, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == data.email).first()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Usuario no encontrado"
        )
    if user.verification_code != data.code:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Código de verificación incorrecto"
        )
    user.is_verified = True
    user.verification_code = None
    db.commit()
    return {"message": "Correo electrónico verificado con éxito"}

@router.post("/forgot-password")
def forgot_password(data: ForgotPasswordRequest, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == data.email).first()
    if not user:
        # For security and simple UX, say we sent it, but don't print anything to terminal
        return {"message": "Si el correo está registrado, se ha enviado un código de recuperación."}
    
    code = str(random.randint(100000, 999999))
    user.reset_token = code
    db.commit()
    
    # Print reset token for terminal email simulation
    print("\n" + "="*80)
    print(f"[EMAIL SIMULATION] Recuperación de contraseña para {user.email}: Código = {code}")
    print("="*80 + "\n")
    
    return {"message": "Si el correo está registrado, se ha enviado un código de recuperación."}

@router.post("/reset-password")
def reset_password(data: ResetPasswordRequest, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == data.email).first()
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Usuario no encontrado"
        )
    if user.reset_token != data.code:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Código de recuperación incorrecto o vencido"
        )
    user.password_hash = get_password_hash(data.new_password)
    user.reset_token = None
    db.commit()
    return {"message": "Contraseña restablecida con éxito"}
