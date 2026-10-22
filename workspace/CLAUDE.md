# {{RELLENAR: nombre del proyecto}} — carpeta de proyecto

Esta carpeta agrupa los repos del proyecto (cada uno con su `CLAUDE.md` y su protocolo: dentro de un repo manda el
suyo). Este archivo sólo añade la memoria de planificación que cruza los repos, que vive aquí, fuera de todos ellos,
en `ROADMAP.md` (con el git de esta carpeta, que ignora los repos).

## Si la sesión planifica

Planificar es: `/plan-epic`, `/plan-phase`, decidir qué épica sigue, revisar una épica cerrada o copiar la entrega de
un repo a otro (`.ai/handoffs/`).

1. **Antes de nada, lee `ROADMAP.md` entero** (desde un repo: `../ROADMAP.md`). Dice qué está hecho, qué se decidió y
   qué toca. `reference/` guarda los documentos de referencia que lo piden.
2. Sigue el procedimiento de `ROADMAP.md §Cómo se planifica`; lo que sea decisión de la persona responsable se le
   pregunta.
3. **Al terminar, actualiza `ROADMAP.md`** (estado, decisiones, hoja de ruta, registro de sesiones) y commitéalo en el
   git de esta carpeta: `git -C <ruta de esta carpeta> add -A && git -C <ruta> commit -m "docs(roadmap): …"`.

## Si la sesión ejecuta una fase (`/phase`, `/close`, `/review`)

No leas `ROADMAP.md`: la fase ya trae lo que necesita. Nada de esto cambia el protocolo del repo.

## Lo que no se hace

- Citar `ROADMAP.md`, `reference/` o este archivo desde un archivo de un repo: son externos a los repos y su chequeo
  «cross-repo» los trataría como rotos. Lo que una fase necesite de aquí se copia a su `.ai/DOMAIN.md`, al epic-plan o
  a la fase.
- Escribir en un repo desde el git de esta carpeta: los ignora (`.gitignore`).
