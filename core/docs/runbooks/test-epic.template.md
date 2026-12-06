# Runbook de prueba — <NN-slug>

<!-- Plantilla: cópiala a docs/runbooks/<NN-slug>.md (o a la épica) y rellénala. Es el guion que `/test-epic <NN-slug>` lee
     (.claude/skills/test-epic/SKILL.md): una lista numerada, un paso por comprobación, sin casillas de fase. -->

## Entorno

- **Dónde se prueba:** <local | staging | preview | dispositivo>
- **Build / commit:** <hash de main o perfil de build>
- **Datos y cuentas:** <usuario de prueba, semillas, dónde están las credenciales (nunca el secreto)>
- **Preparación:** <órdenes exactas para levantarlo, o «ninguna»>

## Pasos

<!-- `n. <qué se hace> → <qué debe verse>`. Un solo resultado observable por paso. Si el paso es lo que el servidor no pudo
     comprobar («No verificado aquí» en RESULTADOS), dilo en el propio paso. -->

1. <qué se hace> → <qué debe verse>
   - **Error observado:** <vacío; lo rellena quien prueba si falla: qué vio, mensaje, captura o enlace>
2. <qué se hace> → <qué debe verse>
   - **Error observado:** <…>
