---
id: ADR-0017
title: Alcance de coordinador por programa
status: Aceptado
date: 2026-11-29
deciders: Equipo de arquitectura DinamikUTB
---

# ADR-0017: Alcance de coordinador por programa

## 1. Contexto y descripción del problema

La lectura y escritura académica permitía a cualquier usuario con rol coordinador acceder a estudiantes de otros programas. Esto contradice Q-02 y el aislamiento ya definido para `ayuda/`.

## 2. Factores de decisión

| Factor | Descripción |
| :--- | :--- |
| Seguridad | El coordinador solo gestiona estudiantes de los programas que posee el directorio. |
| Fallar cerrado | Sin fila en `CoordinadoresPrograma`, no hay alcance. |
| Consistencia | La misma función protege lecturas, escritos, listados y reportes. |

## 3. Alternativas consideradas

### 3.1 Columna programa en Usuario
Descartada: erosiona la separación entre seguridad y dominio académico.

### 3.2 Directorio en ayuda enlazado por correo
Seleccionada: reutiliza `CoordinadorPrograma` y evita un módulo nuevo.

### 3.3 Filtrar solo en Flutter
Descartada: el frontend no es frontera de confianza.

## 4. Decisión

`puede_gestionar_estudiante` verifica administrador, coordinación y pertenencia al programa. Las consultas fuera de alcance usan 404 y las acciones sin permisos usan 403.

## 5. Consecuencias

Listados, estadísticas, CSV, requisitos, malla y actualización administrativa quedan filtrados por el directorio.

## 6. Trazabilidad

| Elemento | Referencia |
| :--- | :--- |
| Código | `backend/app/ayuda/service.py`, `backend/app/usuarios/dependencies.py` |
| Pruebas | `backend/tests/test_alcance_coordinador.py` |
| Contrato | `docs/api/openapi.json` |

Complementa ADR-0015 y ADR-0016; no los reemplaza.
