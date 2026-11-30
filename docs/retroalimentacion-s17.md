# Retroalimentación S17

Estado calificado: pendiente de cierre · rama `s17-cierre`

`HASH_S16`: **TODO[HUMANO: proporcionar hash y fecha/hora de cierre]**

Cabecera: `Recibidas: PENDIENTE · En la matriz: 12 (jurado J: TODO, pares P: TODO, hallazgos internos H: 12)`

| ID | Origen | Fuente | Recomendación (literal) | Clasificación | Justificación técnica | Cambio (commit/PR) | Prueba(s) | ADR | Docs tocados |
|---|---|---|---|---|---|---|---|---|---|
| J-01…J-N | Jurado | I-1 | TODO[HUMANO: formulario literal del jurado] | Pendiente | Falta el insumo I-1. | Pendiente | Pendiente | Pendiente | Pendiente |
| P-01…P-N | Pares | I-2 | TODO[HUMANO: revisiones literales recibidas] | Pendiente | Falta el insumo I-2. | Pendiente | Pendiente | Pendiente | Pendiente |
| H-01 | Hallazgo interno | C-01 | Un coordinador solo escribe/lee estudiantes de su programa | Aceptada | El directorio de coordinación ya existe en `ayuda/`; el backend ahora aplica fallar cerrado en coordinadores sin asignación. | Rama `s17-cierre` | `backend/tests/test_alcance_coordinador.py` | ADR-0017 | Evidencia y deuda técnica |
| H-02 | Hallazgo interno | C-02 | Consultar el historial de cambios | Aceptada | Los modelos conservaban historial pero no existían consultas HTTP completas. | Rama `s17-cierre` | `backend/tests/test_historial.py` | ADR-0019 | Aspectos, calidad, C4 |
| H-03 | Hallazgo interno | C-03 | Alertas tempranas deterministas | Aceptada (backend) | El cálculo se ejecuta en consulta con categorías críticas y anticipación configurable. | Rama `s17-cierre` | Pendiente: ampliar `test_requisitos.py` | ADR-0018 | Aspectos, calidad |
| H-05 | Hallazgo interno | C-05 | Endurecer entradas y valores peligrosos de `/auth` | Aceptada | Se eliminan valores por defecto peligrosos, se valida longitud y dominio institucional. | Rama `s17-cierre` | `backend/tests/test_account_management.py` | ADR-0013 | Evidencia S13 y calidad |
| H-06 | Hallazgo interno | C-06 | Verificar proxy y limitador de login | Aceptada | Uvicorn se configura para confiar únicamente en `FORWARDED_ALLOW_IPS`; la red no es `*`. | Rama `s17-cierre` | Pendiente | Sin ADR | Docker y compose |
| H-07 | Hallazgo interno | C--07 | Respaldo periódico del volumen PostgreSQL | Aceptada | Se implementa sidecar limitado a 32 MB y rotación de siete volúmenes de respaldo. | Rama `s17-cierre` | Validación estática Docker Compose | ADR-0020 | Evidencia y deuda técnica |
| H-08 | Hallazgo interno | C-08 | Quality Gate de SonarCloud | Pendiente | Falta I-7 y el dashboard. | Pendiente | Suite backend/frontend | Sin ADR | README y guía |
| H-10 | Hallazgo interno | C-10 | Interfaz del centro de ayuda | Aceptada | Se agregó servicio, pantalla de estudiante y gestión en Flutter. | Rama `s17-cierre` | `flutter analyze` y suite existente | ADR-0016 | C4 y arc42 05 |
| H-11 | Hallazgo interno | C-11 | Restaurar coherencia de propiedad de datos | Aceptada parcial | Se documenta la realidad y se conserva como deuda porque el refactor transaccional exige cambio amplio. | Rama `s17-cierre` | Pruebas existentes de cuenta y transacción | ADR-0021 | arc42 08/05 y deuda técnica |
| H-12 | Hallazgo interno | C-12 | Definir estado de despliegue del frontend | Aceptada | El equipo indicó GitHub Pages; la decisión se reafirma sin reemplazar ADR-0006. | Rama `s17-cierre` | Validación documental | ADR-0022 | ADR, README, C4, arc42 |

## ADR enlazados

Los ADR nuevos apuntan a las decisiones implementadas en esta entrega:

- ADR-0017: alcance de coordinador por programa.
- ADR-0018: mecanismo determinista de alertas tempranas.
- ADR-0019: consulta de historial.
- ADR-0020: respaldo PostgreSQL.
- ADR-0021: restauración de límites de propiedad de datos.
- ADR-0022: reafirmación de GitHub Pages.
