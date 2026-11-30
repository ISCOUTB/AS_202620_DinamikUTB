from fastapi.testclient import TestClient

from app.ayuda.models import CoordinadorPrograma
from app.estudiantes.models import Estudiante
from app.main import app
from app.usuarios.models import Usuario
from app.usuarios.roles import Rol
from tests.conftest import TestingSessionLocal

client = TestClient(app)


def _coordinador(db, email="coord-a@utb.edu.co"):
    usuario = db.query(Usuario).filter(Usuario.email == email).first()
    if usuario is None:
        usuario = Usuario(
            email=email,
            password_hash="hash",
            rol=Rol.COORDINADOR.value,
            activo=True,
        )
        db.add(usuario)
        db.flush()
    db.query(CoordinadorPrograma).filter(CoordinadorPrograma.correo == email).delete()
    db.add(CoordinadorPrograma(
        correo=email,
        programa="Ingenieria de Sistemas",
        nombre="Coordinador A",
        cargo="Coordinador",
    ))
    db.commit()
    return usuario


def test_coordinador_no_puede_consultar_estudiante_de_otro_programa():
    with TestingSessionLocal() as db:
        coord = _coordinador(db)
        estudiante = db.query(Estudiante).filter(Estudiante.codigo_estudiantil == "202020").first()
        if estudiante is None:
            estudiante = Estudiante(
                codigo_estudiantil="202020",
                nombre="Estudiante Otro",
                programa="Administracion de Empresas",
                semestre=3,
            )
            db.add(estudiante)
            db.commit()
        from app.core.security import crear_token_acceso
        token, _ = crear_token_acceso(coord.id, coord.password_hash[-16:])
        cabecera = {"Authorization": f"Bearer {token}"}
    respuesta = client.get(
        "/estudiantes/202020",
        headers=cabecera,
    )
    assert respuesta.status_code == 404


def test_coordinador_sin_directorio_no_ve_estudiantes():
    with TestingSessionLocal() as db:
        coord = db.query(Usuario).filter(Usuario.email == "coord-sin-directorio@utb.edu.co").first()
        if coord is None:
            coord = Usuario(
                email="coord-sin-directorio@utb.edu.co",
                password_hash="hash",
                rol=Rol.COORDINADOR.value,
                activo=True,
            )
            db.add(coord)
            db.commit()
        db.query(CoordinadorPrograma).filter(CoordinadorPrograma.correo == coord.email).delete()
        db.commit()
        from app.core.security import crear_token_acceso
        token, _ = crear_token_acceso(coord.id, coord.password_hash[-16:])
        cabecera = {"Authorization": f"Bearer {token}"}
    respuesta = client.get(
        "/estudiantes",
        headers=cabecera,
    )
    assert respuesta.status_code == 200
    assert respuesta.json() == []
