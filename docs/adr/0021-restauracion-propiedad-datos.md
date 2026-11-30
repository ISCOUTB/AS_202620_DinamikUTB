---
id: ADR-0021
title: Restauración de límites de propiedad de datos
status: Aceptado
date: 2026-11-29
deciders: Equipo de arquitectura DinamikUTB
---

# ADR-0021: Restauración de límites de propiedad de datos

## 1. Contexto

La arquitectura documentada afirma que no existen escrituras cruzadas, pero `estudiantes/router.py` aún crea usuarios y requisitos.

## 2. Alternativas

- Solo documentar la erosión: seleccionada parcialmente por el alcance de este corte.
- Refactor a servicios: preferida, pero requiere una unidad transaccional adicional y pruebas amplias.
- Capa anticorrupción: descartada por costo operativo.

## 3. Decisión

Se documenta la realidad y se conserva como deuda técnica explícita. Las escrituras existentes siguen en una sola transacción SQLAlchemy.

## 4. Consecuencias

No se pretende afirmar que la propiedad modular ya esté restaurada en toda su extensión.

Complementa ADR-0001; no lo reemplaza.
