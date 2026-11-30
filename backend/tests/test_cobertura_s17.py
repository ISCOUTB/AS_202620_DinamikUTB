"""Cubre lo agregado en S17 que no tenía pruebas: alertas, endpoints de historial,
estadísticas, programas, /metrics con token y el handler de errores no controlados."""

import importlib
from dataclasses import replace

from fastapi.testclient import TestClient

from app.ayuda.models import CoordinadorPrograma
from app.curriculo.service import poblar_malla_sistemas
from app.estudiantes import service as estudiantes_service
from app.estudiantes.models import Estudiante
from app.main import app
from app.programas.models import Programa
from app.requisitos import service as requisitos_service
from app.requisitos.models import Requisito, RequisitoPrograma
from tests.conftest import TestingSessionLocal
from tests.helpers import autenticar

main_module = importlib.import_module("app.main")
client = TestClient(app)
CODIGO = "T000123456"
SISTEMAS = "Ingeniería de Sistemas y Computación"


# ---------- alertas tempranas (ADR-0018) ----------


def _escenario_alertas(semestre=9):
    with TestingSessionLocal() as db:
        programa = Programa(
            codigo="IS-01", nombre="Sistemas", facultad="Ing", duracion_semestres=10, activo=True
        )
        db.add(programa)
        db.flush()
        db.add(Estudiante(codigo_estudiantil=CODIGO, nombre="Ana", programa="Sistemas", semestre=semestre))
        casos = [
            ("Inglés B2", "Idiomas", 8, "pendiente"),
            ("Opción de grado", "Academico", 10, "pendiente"),
            ("Paz y salvo", "Administrativo", 10, "pendiente"),  # no crítica
            ("Práctica", "Proyeccion", 12, "pendiente"),  # todavía lejos
            ("Saber Pro", "Evaluacion", 8, "cumplido"),  # ya cumplido
        ]
        for nombre, categoria, recomendado, estado in casos:
            fila = RequisitoPrograma(
                programa_id=programa.id,
                nombre=nombre,
                categoria=categoria,
                semestre_recomendado=recomendado,
            )
            db.add(fila)
            db.flush()
            db.add(Requisito(estudiante_id=CODIGO, nombre=nombre, estado=estado, catalogo_id=fila.id))
        db.add(Requisito(estudiante_id=CODIGO, nombre="Suelto", estado="pendiente"))
        db.commit()


def test_alertas_filtra_por_categoria_semestre_y_estado():
    _escenario_alertas()
    admin = autenticar("administrador")

    r = client.get(f"/requisitos/{CODIGO}/alertas", headers=admin)

    assert r.status_code == 200
    assert [(a["nombre"], a["urgencia"]) for a in r.json()] == [
        ("Inglés B2", "urgente"),
        ("Opción de grado", "proxima"),
    ]


def test_alertas_de_estudiante_inexistente_da_404():
    admin = autenticar("administrador")

    assert client.get("/requisitos/T999999999/alertas", headers=admin).status_code == 404


# ---------- consulta de historial (ADR-0019) ----------


def test_historial_de_requisito_por_endpoint():
    admin = autenticar("administrador")
    with TestingSessionLocal() as db:
        requisito = Requisito(estudiante_id=CODIGO, nombre="Inglés B2", estado="pendiente")
        db.add(requisito)
        db.commit()
        db.refresh(requisito)
        rid = requisito.id
    client.put(f"/requisitos/{rid}/estado", json={"estado": "cumplido"}, headers=admin)

    r = client.get(f"/requisitos/{rid}/historial", headers=admin)

    assert r.status_code == 200
    assert [(f["campo"], f["valor_nuevo"]) for f in r.json()] == [("estado", "cumplido")]
    assert client.get(f"/requisitos/{rid}/historial?desplazamiento=1", headers=admin).json() == []
    assert client.get("/requisitos/99999/historial", headers=admin).status_code == 404


def test_historial_de_requisito_exige_gestion():
    alumno = autenticar("estudiante", CODIGO)

    assert client.get("/requisitos/1/historial", headers=alumno).status_code == 403


def test_historial_de_estudiante_por_endpoint():
    admin = autenticar("administrador")
    with TestingSessionLocal() as db:
        db.add(Estudiante(codigo_estudiantil=CODIGO, nombre="Ana", programa="Sistemas", semestre=3))
        db.commit()
        estudiantes_service.actualizar_datos_estudiante(db, CODIGO, "Ana María", "Sistemas", 4, actor_id=1)

    r = client.get(f"/estudiantes/{CODIGO}/historial", headers=admin)

    assert r.status_code == 200
    assert [f["campo"] for f in r.json()] == ["nombre", "semestre"]
    assert client.get("/estudiantes/T999999999/historial", headers=admin).status_code == 404


def test_historial_de_malla_por_endpoint():
    admin = autenticar("administrador")
    with TestingSessionLocal() as db:
        poblar_malla_sistemas(db)
        db.add(Estudiante(codigo_estudiantil=CODIGO, nombre="Ana", programa=SISTEMAS, semestre=2))
        db.add(Estudiante(codigo_estudiantil="T000777777", nombre="Luis", programa=SISTEMAS, semestre=2))
        db.commit()
    aprobado = client.put(
        f"/malla/progreso/{CODIGO}/CBAS-M01A",
        json={"estado": "aprobado", "fecha_aprobacion": "2025-06-06", "periodo": "2025-1", "nota": 4.0},
        headers=admin,
    )
    assert aprobado.status_code == 200

    con_cambios = client.get(f"/malla/progreso/{CODIGO}/historial", headers=admin)
    sin_cambios = client.get("/malla/progreso/T000777777/historial", headers=admin)
    inexistente = client.get("/malla/progreso/T999999999/historial", headers=admin)

    assert con_cambios.status_code == 200
    assert len(con_cambios.json()) == 4
    assert sin_cambios.status_code == 200
    assert sin_cambios.json() == []
    assert inexistente.status_code == 404


# ---------- estadísticas y listado ----------


def test_estadisticas_y_listado_para_administrador():
    admin = autenticar("administrador")
    with TestingSessionLocal() as db:
        db.add_all(
            [
                Estudiante(codigo_estudiantil="T000111111", nombre="Ana", programa="Sistemas", semestre=8),
                Estudiante(codigo_estudiantil="T000222222", nombre="Luis", programa="Industrial", semestre=3),
                Requisito(estudiante_id="T000111111", nombre="A", estado="cumplido"),
                Requisito(estudiante_id="T000111111", nombre="B", estado="pendiente"),
                Requisito(estudiante_id="T000222222", nombre="A", estado="cumplido"),
            ]
        )
        db.commit()

    r = client.get("/estudiantes/estadisticas/resumen", headers=admin).json()

    assert r["total_estudiantes"] == 2
    assert r["estudiantes_proximos_grado"] == 1
    assert r["estados_requisitos"] == {"cumplido": 2, "pendiente": 1}
    assert r["porcentaje_cumplimiento"] == 66.7
    assert r["por_semestre"] == {"3": 1, "8": 1}
    filtrado = client.get(
        "/estudiantes",
        params={"buscar": "ana", "programa": "Sistemas", "semestre": 8},
        headers=admin,
    ).json()
    assert [e["nombre"] for e in filtrado] == ["Ana"]
    assert client.get("/estudiantes", params={"activo": "true"}, headers=admin).status_code == 200


def test_coordinador_ve_solo_su_programa_en_estadisticas_y_listado():
    correo = "coord.s17@test.dev"
    programa = "Programa Aislamiento S17"
    coord = autenticar("coordinador", email=correo)
    with TestingSessionLocal() as db:
        # El helper siembra un directorio genérico; este escenario necesita uno
        # exclusivo para comprobar el filtro por programa.
        db.query(CoordinadorPrograma).filter(CoordinadorPrograma.correo == correo).delete(
            synchronize_session=False
        )
        db.add_all([
            Estudiante(codigo_estudiantil="T000333333", nombre="Ana", programa=programa, semestre=7),
            Estudiante(codigo_estudiantil="T000444444", nombre="Luis", programa=programa, semestre=4),
            CoordinadorPrograma(
                correo=correo,
                programa=programa,
                nombre="Coordinación S17",
                cargo="Coordinador",
            ),
        ])
        db.commit()

    r = client.get("/estudiantes/estadisticas/resumen", headers=coord).json()

    assert r["total_estudiantes"] == 2
    assert r["por_programa"] == {programa: 2}
    assert len(client.get("/estudiantes", headers=coord).json()) == 2


def test_coordinador_sin_directorio_no_ve_estadisticas():
    sin_directorio = autenticar("coordinador", email="nadie@test.dev")

    r = client.get("/estudiantes/estadisticas/resumen", headers=sin_directorio).json()

    assert r["total_estudiantes"] == 0
    assert r["porcentaje_cumplimiento"] == 0.0


# ---------- programas ----------


def test_programas_crear_listar_y_actualizar():
    admin = autenticar("administrador")
    cuerpo = {
        "codigo": "II-01",
        "nombre": "Ingeniería Industrial",
        "facultad": "Ingeniería",
        "duracion_semestres": 10,
    }

    assert client.post("/programas", json=cuerpo, headers=admin).status_code == 201
    assert client.post("/programas", json=cuerpo, headers=admin).status_code == 409
    publicos = client.get("/programas").json()
    assert [p["nombre"] for p in publicos] == ["Ingeniería Industrial"]
    assert len(client.get("/programas/administracion", headers=admin).json()) == 1

    cambio = {**cuerpo, "nombre": "Ingeniería Industrial y Logística", "activo": True}
    assert client.put(f"/programas/{publicos[0]['id']}", json=cambio, headers=admin).status_code == 200
    assert client.put("/programas/99999", json=cambio, headers=admin).status_code == 404


# ---------- /metrics y errores no controlados ----------


def test_metrics_exige_token_cuando_esta_configurado(monkeypatch):
    monkeypatch.setattr(
        main_module, "settings", replace(main_module.settings, metrics_token="tok-123")
    )

    assert client.get("/metrics").status_code == 401
    assert client.get("/metrics", headers={"Authorization": "Bearer otro"}).status_code == 401
    assert client.get("/metrics", headers={"Authorization": "Bearer tok-123"}).status_code == 200


def test_metrics_en_produccion_sin_token_responde_404(monkeypatch):
    monkeypatch.setattr(
        main_module,
        "settings",
        replace(main_module.settings, app_env="production", metrics_token=None),
    )

    assert client.get("/metrics").status_code == 404


def test_error_no_controlado_responde_500_generico(monkeypatch):
    admin = autenticar("administrador")

    def explotar(*_args, **_kwargs):
        raise RuntimeError("detalle interno que no debe filtrarse")

    monkeypatch.setattr(requisitos_service, "obtener_requisitos_por_estudiante", explotar)
    seguro = TestClient(app, raise_server_exceptions=False)

    r = seguro.get(f"/requisitos/{CODIGO}", headers=admin)

    assert r.status_code == 500
    assert r.json() == {"detail": "Error interno del servidor"}
    assert "detalle interno" not in r.text
