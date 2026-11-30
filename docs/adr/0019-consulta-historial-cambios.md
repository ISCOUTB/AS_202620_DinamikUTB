---
id: ADR-0019
title: Consulta de historial de cambios
status: Aceptado
date: 2026-11-29
deciders: Equipo de arquitectura DinamikUTB
---

# ADR-0019: Consulta de historial de cambios

## 1. Contexto

Los cambios académicos tenían tablas de historial, pero faltaban endpoints consultables por usuarios autorizados.

## 2. Alternativas

Endpoint por entidad fue seleccionado: requisitos, malla estudiantil y datos del estudiante mantienen su propiedad.

## 3. Decisión

Se exponen consultas paginadas en `/requisitos/{id}/historial`, `/malla/progreso/{codigo}/historial` y `/estudiantes/{codigo}/historial`, protegidas por alcance de coordinador.

## 4. Consecuencias

Q-08 pasa de registro interno a consulta verificable sin exponer otras entidades.

Complementa ADR-0011 y ADR-0014.
