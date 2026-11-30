# Retrospectiva S17

## Qué funcionó

La separación modular permitió implementar aislamiento y consultas sin crear un servicio nuevo; las pruebas existentes preservaron la atomicidad de datos.

## Qué no funcionó

La revisión documental llegó tarde respecto a código, quedaron números de pruebas inconsistentes y el Quality Gate de SonarCloud no tenía un cierre verificable.

## Qué haríamos distinto

Mediríamos y cerraríamos el pipeline en cada cambio, y congelaríamos una lista de insumos externos antes de abrir la rama calificada.

## Lecciones por integrante

- Juan José Vargas: validar externamente hashes e identificadores sugeridos por IA antes de documentarlos. **Validado por: TODO[HUMANO: Juan José Vargas]**
- Luis Daniel Padilla: observar escenarios concretos como `/health`, `/metrics` y la degradación 503 del SMTP. **Validado por: TODO[HUMANO: Luis Daniel Padilla]**
- Gillianis Pérez: probar el aislamiento por programa como invariante backend y no solo como filtro visual. **Validado por: TODO[HUMANO: Gillianis Pérez]**
- Esteban Ramírez: auditar dependencias y cerrar el lock con hashes antes del corte final. **Validado por: TODO[HUMANO: Esteban Ramírez]**
