# Hoja de ruta de {{RELLENAR: nombre del proyecto}}

> **Generado con ai-protocol core @KIT_VERSION@ (`install.sh --workspace`). Este archivo es del proyecto: el kit no lo actualiza.**
> **Para quién:** toda sesión de IA que **planifique** en cualquiera de los repos del proyecto (`/plan-epic`,
> `/plan-phase`, revisar una épica cerrada, copiar un traspaso entre repos), y la persona responsable.
> **Qué es:** la memoria de planificación que cruza los repos: qué hay hecho, qué se decidió y qué viene después.
> Cada repo tiene su protocolo y su memoria en `.ai/`; este documento **no los sustituye**: dice qué planificar y en
> qué orden, y el protocolo dice cómo escribirlo.
> **Regla de oro:** si este documento y el código o el `.ai/` de un repo discrepan, ganan el código y el `.ai/`, y se
> corrige este documento al empezar la sesión.
> **Última actualización:** {{RELLENAR: fecha — qué se hizo y qué sigue}}

## 1. El proyecto

{{RELLENAR: qué es el proyecto, para quién, y los repos que lo forman (api, web, apps…) con una línea cada uno}}

## 2. Estado actual

{{RELLENAR: tabla de épicas por repo (repo, épica, estado, qué dejó) y el siguiente número de épica de cada repo}}

## 3. Decisiones vigentes que no se vuelven a preguntar

{{RELLENAR: una lista corta de lo ya decidido, cada decisión con su fecha}}

## 4. Hoja de ruta

{{RELLENAR: las épicas que vienen, en orden, con lo que depende de qué}}

## Cómo se planifica

1. Reconcilia este documento con `git log` y `.ai/STATE.md` de cada repo; si discrepan, ganan ellos.
2. Planifica la épica en el repo que la ejecuta, con `/plan-epic`. Lo que un repo entrega a otro va como fila de
   traspaso en su `.ai/BACKLOG.md` y una sesión de planificación lo copia a `.ai/handoffs/` del receptor.
3. Un repo no escribe en otro ni cita sus documentos (sólo su código).
4. Al terminar, actualiza §2 a §4 y el registro de sesiones, y commitéalo en el git de esta carpeta.

## Registro de sesiones

| Fecha | Qué se hizo |
|---|---|
