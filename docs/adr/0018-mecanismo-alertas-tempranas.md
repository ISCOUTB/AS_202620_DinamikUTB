---
id: ADR-0018
title: Mecanismo determinista de alertas tempranas
status: Aceptado
date: 2026-11-29
deciders: Equipo de arquitectura DinamikUTB
---

# ADR-0018: Mecanismo determinista de alertas tempranas

## 1. Contexto

A-03 y Q-04 requieren alertas tempranas sin introducir componente generativo ni infraestructura adicional.

## 2. Alternativas

- Cálculo en consulta: seleccionada por ser determinista y verificable.
- Trabajo periódico: descartado sin canal de notificación.
- LLM: descartado por ADR-0009.
- Cálculo Flutter: descartado porque viola la autoridad del backend.

## 3. Decisión

`GET /requisitos/{estudiante_id}/alertas` devuelve requisitos críticos no cumplidos desde dos semestres antes del recomendado.

Categorías críticas: `Idiomas`, `Evaluacion`, `Proyeccion` y `Academico`. `Administrativo` queda excluido.

## 4. Consecuencias

El resultado incluye urgencia y elegibilidad por créditos. No crea trabajos periódicos ni envíos automáticos.

Complementa ADR-0009; no lo reemplaza.
