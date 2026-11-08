---
name: end-session
description: Marca esta sesión como terminada para que el VPS libere su memoria. Se lanza al final de /sync-main, y a mano en una sesión que no acaba ahí (las del kit, una pregunta suelta). No cierra el turno en curso.
argument-hint: "[<motivo>]"
disable-model-invocation: true
---

# /end-session — esta sesión ya terminó

`sh bin/end-session.sh $ARGUMENTS`, suelto y sin tubería. Escribe una marca; no mata el proceso, así que tu respuesta
final llega. En el VPS, el reaper de Remote Control (`rc-reaper.timer`) cierra la sesión cuando el turno termina. Sin las variables de
Claude Code, dice que no hizo nada: no es un error.

Di en una línea que la sesión se cerrará sola y que la siguiente es nueva. No la lances con trabajo a medias ni
mientras esperas al Tech Lead o al límite de uso: sin marca, la sesión se queda abierta.
