---
id: ADR-0020
title: Estrategia de respaldo de PostgreSQL
status: Aceptado
date: 2026-11-29
deciders: Equipo de arquitectura DinamikUTB
---

# ADR-0020: Estrategia de respaldo de PostgreSQL

## 1. Contexto

El laboratorio mantiene datos en `pgdata`, sin destino externo ni prueba de recuperación documentada.

## 2. Alternativas

- Cron del host: descartado por depender de administración no versionada.
- GitHub Actions: descartado por acceso interno a la base.
- Destino externo: no disponible sin credenciales.
- Sidecar con volumen nombrado: seleccionado.

## 3. Decisión

El compose incluye `backup`, ejecuta `pg_dump -Fc | gzip` cada 24 horas, conserva siete archivos y usa 32 MB de memoria.

## 4. Consecuencias

La solución protege contra borrado lógico dentro del volumen, pero no contra pérdida del servidor completo. Restauración real queda pendiente de ejecución en el laboratorio.
