# Zonas sensibles del proyecto

> Además de las que declara `.ai/RULES.md §Zonas sensibles` para cualquier proyecto del stack. Tocar una de ellas de
> una forma que la fase no describe con precisión es motivo de parada (`.ai/WORKFLOW.md §Zona sensible`).

- {{RELLENAR: los cálculos o reglas de los que depende el negocio (puntuaciones, precios, plazos…), o «Ninguna
  más.»}}

<!-- Opcional: las rutas que, si el diff de una fase las toca y el revisor (Sonnet) deja un bloqueante en ellas, repiten
     la revisión en Opus (`bin/review-route.sh`, `.claude/skills/review/SKILL.md` paso 4). Una viñeta por glob (`*` y `**`
     valen cualquier cosa, también «/»); la ruta líder y las encadenadas con «, », « y », « o » o « e » cuentan, el resto
     es prosa. Sin esta sección todo se revisa en Sonnet. Descoméntala y ajústala:

## Rutas

- `app/Services/Auth/**` y `app/Http/Middleware/**`: la autenticación y sus filtros.
- `**/Billing/**`: los pagos y la facturación.
-->
