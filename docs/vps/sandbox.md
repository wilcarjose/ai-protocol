# El sandbox de Claude Code en este VPS: por qué el kit no lo activa

El kit no activa `sandbox` en `.claude/settings.json`. Las reglas mecánicas (secretos, archivos del kit, «No tocar»,
el tope de la fase) las hacen cumplir los hooks de `bin/hooks/` y el `deny` de cada stack: son barreras contra los
errores de un agente que coopera, no contención de un adversario. Si el operador quiere contención de verdad, el sandbox
es la vía, con estas condiciones medidas en el VPS:

- Hace falta `bwrap` y `socat`, que el VPS no trae, y `kernel.apparmor_restrict_unprivileged_userns=1` bloquea los
  espacios de nombres de usuario sin root y sin un perfil de AppArmor para `bwrap`.
- En Linux, el `localhost` del sandbox es privado: los tests con PostgreSQL por TCP del VPS no lo alcanzan.
- `gh`, npm y Packagist exigen una lista `allowedDomains` y el proxy del sandbox.
- Los worktrees de `/tmp` necesitan `allowWrite`.

Cualquier excepción local de un proyecto va en `.claude/settings.local.json`, no en el `settings.json` del kit.
