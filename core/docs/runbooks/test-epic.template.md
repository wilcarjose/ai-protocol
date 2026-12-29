# Runbook de prueba — <NN-slug>

<!-- Plantilla: cópiala a docs/runbooks/<NN-slug>.md (o a la épica) y rellénala. Es el guion que `/test-epic <NN-slug>` lee
     (.claude/skills/test-epic/SKILL.md): una lista numerada, un paso por comprobación, sin casillas de fase. -->

## Entorno

- **Dónde se prueba:** <local | staging | preview | dispositivo>
- **Build / commit:** <hash de main o perfil de build>

## Preparación

<!-- Bloque reutilizable para arrancar en local sin depender de seeders permanentes. Nunca pongas contraseñas ni tokens. -->

- **Arranque local:** <órdenes exactas para servicios/BD, migraciones, servidor y cliente, o «ninguna» en staging>
- **Cuentas y roles:** <cuenta con permisos, cuenta sin permisos / estado vacío, parámetros de dominio o país si aplican — nunca el secreto>
- **Recetas de datos (en tiempo real):** <comandos ejecutables (p. ej. `curl` o CLI del stack) para crear los datos previos de la sesión o de cada bloque>

## Pasos

<!-- `n. <qué se hace> → <qué debe verse>`. Un solo resultado observable por paso. Si el paso es lo que el servidor no pudo
     comprobar («No verificado aquí» en RESULTADOS), dilo en el propio paso. Marca los pasos no obligatorios (p. ej. lector de
     pantalla) como `(opcional — Omitir)`. -->

1. <qué se hace> → <qué debe verse>
   - **Error observado:** <vacío; lo rellena quien prueba si falla: qué vio, mensaje, captura o enlace>
2. <qué se hace> → <qué debe verse>
   - **Error observado:** <…>
3. (opcional — Omitir) <comprobación opcional, p. ej. accesibilidad> → <qué debe verse>
   - **Error observado:** <…>
