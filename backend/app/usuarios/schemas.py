from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field, StringConstraints

_EMAIL_PATTERN = r"^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$"

Email = Annotated[
    str,
    StringConstraints(strip_whitespace=True, to_lower=True, min_length=6, max_length=254, pattern=_EMAIL_PATTERN),
]
Password = Annotated[str, StringConstraints(min_length=12, max_length=128)]


class LoginIn(BaseModel):
    model_config = ConfigDict(extra="forbid")

    email: Email
    password: Password


class TokenOut(BaseModel):
    access_token: str
    token_type: str = "bearer"
    expires_in: int


class UsuarioOut(BaseModel):
    """Datos mínimos del usuario autenticado."""

    model_config = ConfigDict(from_attributes=True)

    id: int
    email: str
    rol: str
    codigo_estudiantil: str | None = None
    nombre: str | None = None
    programa: str | None = None
    semestre: int | None = None


class PerfilUpdateIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    nombre: Annotated[str, StringConstraints(strip_whitespace=True, min_length=2, max_length=160)]
    programa: Annotated[str, StringConstraints(strip_whitespace=True, min_length=3, max_length=120)]
    semestre: int = Field(ge=1, le=12)


class PasswordChangeIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    current_password: Annotated[str, StringConstraints(max_length=128)]
    new_password: Annotated[str, StringConstraints(min_length=12, max_length=128)]


class PasswordRecoverIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    email: Email


class PasswordResetIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    token: Annotated[str, StringConstraints(min_length=20, max_length=200)]
    new_password: Annotated[str, StringConstraints(min_length=12, max_length=128)]


class AdminUserCreateIn(BaseModel):
    model_config = ConfigDict(extra="forbid")
    email: Email
    password: Annotated[str, StringConstraints(min_length=12, max_length=128)]
