# Evidencia S17

Estado calificado: pendiente de cierre.

`HASH_S16`: TODO[HUMANO: proporcionar hash].

Fecha/hora de cierre: TODO[HUMANO: proporcionar fecha y hora].

## Validación local

- Backend: 164 pruebas antes del cambio; cobertura base 94%.
- Frontend: `flutter analyze` sin problemas y suite ejecutada.
- OpenAPI: exportado después de los cambios de API.
- Docker Compose: configuración estática válida.
- Secretos: pendiente del barrido final sobre `HEAD`.

## Criterios de la ficha

| Criterio | Evidencia |
|---|---|
| Trabajo posterior a S16 | `git log HASH_S16..HEAD` — pendiente de hash |
| Matriz completa | [Matriz S17](retroalimentacion-s17.md) |
| Clasificación completa | [Matriz S17](retroalimentacion-s17.md) |
| Motivo técnico de rechazos/aplazamientos | Aplicable a filas que existan con insumos externos |
| Cambios y commits trazados | Pendiente de hashes finales |
| Pruebas modificadas | `backend/tests/test_alcance_coordinador.py`, `backend/tests/test_historial.py` y suite Flutter |
| ADR enlazados | [Matriz S17](retroalimentacion-s17.md) |
| Diagramas y arc42 coherentes | Pendiente de cierre documental completo |
| Pipeline verde | TODO[HUMANO: URL y fecha del run posterior al último commit] |
| Retrospectiva | [Retrospectiva S17](retrospectiva-s17.md) |

Elementos de la consigna ausentes: I-1, I-2, I-3, I-4, I-5 y confirmación de acceso a SonarCloud.
