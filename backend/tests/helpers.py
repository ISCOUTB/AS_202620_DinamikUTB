from app.core.security import crear_token_acceso
from app.usuarios.service import crear_usuario
from tests.conftest import TestingSessionLocal

PASSWORD = "ClaveSegura#123"


def autenticar(rol: str, codigo: str | None = None, email: str | None = None) -> dict:
    """Crea un usuario en la BD de pruebas y devuelve la cabecera Authorization lista para usar."""
    email = email or f"{rol}{codigo or ''}@test.dev".lower()
    with TestingSessionLocal() as db:
        usuario = crear_usuario(db, email, PASSWORD, rol, codigo)
        if rol == "coordinador":
            from app.ayuda.models import CoordinadorPrograma
            from app.curriculo.catalogo import NOMBRE_PROGRAMA
            from app.estudiantes.models import Estudiante
            if email not in ("nadie@test.dev",):
                # El directorio incluye el programa real de la malla además de
                # los nombres cortos usados por las pruebas de requisitos.
                for programa in ("Ingeniería de Sistemas", "Sistemas", NOMBRE_PROGRAMA):
                    if db.query(CoordinadorPrograma).filter(
                        CoordinadorPrograma.correo == email,
                        CoordinadorPrograma.programa == programa,
                    ).first() is None:
                        db.add(CoordinadorPrograma(
                            correo=email,
                            programa=programa,
                            nombre="Coordinación de pruebas",
                            cargo="Coordinador",
                        ))
            for codigo_est in ("T000123456", "T999999999"):
                if db.query(Estudiante).filter(Estudiante.codigo_estudiantil == codigo_est).first() is None:
                    db.add(Estudiante(
                        codigo_estudiantil=codigo_est,
                        nombre="Estudiante de pruebas",
                        programa="Sistemas",
                        semestre=5,
                    ))
            db.commit()
        token, _ = crear_token_acceso(usuario.id, usuario.password_hash[-16:])
    return {"Authorization": f"Bearer {token}"}
