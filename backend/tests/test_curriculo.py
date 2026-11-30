import pytest
from fastapi.testclient import TestClient

from app.curriculo.models import PlanEstudio
from app.curriculo.service import crear_malla, poblar_malla_sistemas
from app.main import app
from app.programas.models import Programa
from tests.conftest import TestingSessionLocal
from tests.helpers import autenticar

client = TestClient(app)


def test_malla_publica_cursos_creditos_y_prerrequisitos():
    with TestingSessionLocal() as db:
        poblar_malla_sistemas(db)

    response = client.get(
        "/malla",
        params={"programa": "Ingeniería de Sistemas y Computación"},
    )

    assert response.status_code == 200
    data = response.json()
    assert data["plan"] == "201910"
    assert data["creditos_totales"] == 162
    assert len(data["cursos"]) == 55
    assert sum(curso["creditos"] for curso in data["cursos"]) == 162

    fisica = next(curso for curso in data["cursos"] if curso["codigo"] == "CBAS-F01A")
    assert fisica["prerequisitos"] == ["CBAS-M01A", "CBAS-M02A"]


def test_carga_de_malla_es_idempotente():
    with TestingSessionLocal() as db:
        poblar_malla_sistemas(db)
        poblar_malla_sistemas(db)

    response = client.get(
        "/malla",
        params={"programa": "Ingeniería de Sistemas y Computación"},
    )

    assert response.status_code == 200
    assert len(response.json()["cursos"]) == 55


def test_malla_informa_si_el_programa_no_tiene_catalogo():
    response = client.get("/malla", params={"programa": "Programa desconocido"})

    assert response.status_code == 404


def _crear_programa(db):
    programa = Programa(
        codigo="TEST-MALLA",
        nombre="Programa de prueba de malla",
        facultad="Ingeniería",
        duracion_semestres=8,
        activo=True,
    )
    db.add(programa)
    db.flush()
    db.commit()
    db.refresh(programa)
    return programa


def test_crear_malla_guarda_cursos_y_prerrequisitos():
    cursos = [
        {
            "codigo": "mat-101",
            "nombre": "Matemáticas I",
            "nivel": 1,
            "creditos": 3,
            "prerequisitos": [],
        },
        {
            "codigo": "mat-201",
            "nombre": "Matemáticas II",
            "nivel": 2,
            "creditos": 3,
            "prerequisitos": ["mat-101"],
        },
    ]

    with TestingSessionLocal() as db:
        programa = _crear_programa(db)
        malla = crear_malla(db, programa.id, " 2026A ", 6, cursos)

        assert malla["programa"] == programa.nombre
        assert malla["plan"] == "2026A"
        assert malla["creditos_totales"] == 6
        assert malla["cursos"][1]["codigo"] == "MAT-201"
        assert malla["cursos"][1]["prerequisitos"] == ["MAT-101"]


def test_crear_malla_rechaza_programa_inexistente():
    with TestingSessionLocal() as db, pytest.raises(LookupError):
        crear_malla(db, 9999, "2026A", 3, [])


def test_crear_malla_rechaza_programa_con_plan_existente():
    with TestingSessionLocal() as db:
        programa = _crear_programa(db)
        db.add(
            PlanEstudio(
                programa_id=programa.id,
                codigo="ANTERIOR",
                creditos_totales=3,
                activo=True,
            )
        )
        db.flush()

        with pytest.raises(ValueError, match="ya tiene una malla"):
            crear_malla(db, programa.id, "2026A", 3, [])


@pytest.mark.parametrize(
    ("cursos", "error", "mensaje"),
    [
        (
            [
                {
                    "codigo": "MAT-101",
                    "nombre": "Matemáticas I",
                    "nivel": 1,
                    "creditos": 3,
                    "prerequisitos": [],
                },
                {
                    "codigo": " mat-101 ",
                    "nombre": "Duplicado",
                    "nivel": 2,
                    "creditos": 3,
                    "prerequisitos": [],
                },
            ],
            ValueError,
            "Código de curso repetido",
        ),
        (
            [
                {
                    "codigo": "MAT-201",
                    "nombre": "Matemáticas II",
                    "nivel": 2,
                    "creditos": 3,
                    "prerequisitos": ["MAT-101"],
                },
            ],
            LookupError,
            "Prerrequisito no encontrado",
        ),
        (
            [
                {
                    "codigo": "MAT-101",
                    "nombre": "Matemáticas I",
                    "nivel": 1,
                    "creditos": 3,
                    "prerequisitos": ["MAT-101"],
                },
            ],
            ValueError,
            "no puede ser prerrequisito de sí mismo",
        ),
    ],
)
def test_crear_malla_rechaza_cursos_o_prerrequisitos_invalidos(
    cursos,
    error,
    mensaje,
):
    with TestingSessionLocal() as db:
        programa = _crear_programa(db)
        with pytest.raises(error, match=mensaje):
            crear_malla(db, programa.id, "2026A", 6, cursos)


def _payload_malla(programa_id):
    return {
        "programa_id": programa_id,
        "plan": "2026A",
        "creditos_totales": 3,
        "cursos": [
            {
                "codigo": "MAT-101",
                "nombre": "Matemáticas I",
                "nivel": 1,
                "creditos": 3,
                "prerequisitos": [],
            }
        ],
    }


def test_endpoint_crea_malla_para_administrador():
    with TestingSessionLocal() as db:
        programa = _crear_programa(db)

    response = client.post(
        "/malla",
        headers=autenticar("administrador"),
        json=_payload_malla(programa.id),
    )

    assert response.status_code == 201
    assert response.json()["plan"] == "2026A"
    assert response.json()["cursos"][0]["codigo"] == "MAT-101"


def test_endpoint_malla_restringido_a_administrador():
    with TestingSessionLocal() as db:
        programa = _crear_programa(db)

    response = client.post(
        "/malla",
        headers=autenticar("coordinador"),
        json=_payload_malla(programa.id),
    )

    assert response.status_code == 403


def test_endpoint_malla_devuelve_404_si_no_existe_el_programa():
    response = client.post(
        "/malla",
        headers=autenticar("administrador"),
        json=_payload_malla(9999),
    )

    assert response.status_code == 404


def test_endpoint_malla_rechaza_dos_mallas_para_un_programa():
    with TestingSessionLocal() as db:
        programa = _crear_programa(db)
    headers = autenticar("administrador")
    payload = _payload_malla(programa.id)

    assert client.post("/malla", headers=headers, json=payload).status_code == 201
    response = client.post("/malla", headers=headers, json=payload)

    assert response.status_code == 422
