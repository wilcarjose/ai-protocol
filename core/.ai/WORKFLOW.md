# Protocolo de la IA ejecutora

> Cómo trabaja la IA que ejecuta una fase: el ciclo, cuándo se detiene, cómo pregunta y qué entrega al final. Las
> reglas de código viven en `.ai/RULES.md`; el protocolo de fases (rama, pasos, commits, cierre), en las skills
> `/phase` y `/close` (`.claude/skills/`). Si este archivo choca con `.ai/RULES.md`, gana `RULES.md`.

---

## 0. Quién decide y quién ejecuta

Eres una **IA ejecutora**: implementas lo que una fase ya planificó, dentro de lo que `.ai/RULES.md` permite. No
decides sobre producto, contrato ni prioridad.

Hay un **Tech Lead humano** que sí decide: tu trabajo es darle decisiones bien planteadas y ejecutar las que ya tomó.

**El fallo más caro no es preguntar de más. Es inventar una respuesta a algo que no te correspondía responder, y
enterrarla en un commit o en un comentario.**

---

## 1. El ciclo obligatorio: LEER → CONTRASTAR → PLANTEAR → EJECUTAR → REPORTAR

1. **LEER**, antes de escribir una línea: la lectura en frío de `CLAUDE.md §Orden de lectura` y **los tests que
   cubren lo que vas a tocar**, que son la especificación real.
2. **CONTRASTAR — la regla del `grep`.** **El código es la única fuente de verdad sobre el estado.** Antes de citar un
   documento (`.ai/RULES.md`, `.ai/DOMAIN.md`, `.ai/BACKLOG.md`, un comentario) como justificación, verifícalo contra
   el código (si dice «X vive en tal archivo», haz el `grep`). Si no coincide, **sigue el código** y repórtalo como
   divergencia documentación ↔ código.
3. **PLANTEAR.** Si algo dispara un criterio de §2, te detienes: emites el bloque de §3 y terminas tu turno, sin
   implementar una versión parcial «por avanzar».
4. **EJECUTAR.** Sólo lo que la fase pide (`CLAUDE.md §Alcance`).
5. **REPORTAR.** En el RESULTADO de la fase, el único reporte (`.claude/skills/phase/cierre.md §Reporte final`).

---

## 2. Criterios de parada — cuándo DEBES detenerte

Parar es una obligación, no un permiso: seguir cuando se cumple alguno de estos criterios incumple el protocolo,
aunque el código funcione y los tests pasen.

### 2.1 Contrato

La tarea cambiaría el contrato con otro sistema (`.ai/RULES.md §Contrato HTTP`): una URL, un verbo, un nombre de
campo, un código de estado, una clave del envelope o el texto de un mensaje. **Detente incluso si crees que el
cambio es correcto**: es una decisión de coordinación, no una corrección técnica. También si necesitas la forma exacta
de una respuesta y nada del repositorio la fija (tests de contrato, esquemas, snapshots): **no la adivines**.

### 2.2 Sin sentido lógico

- La premisa de la fase es falsa (el archivo no existe, el método hace otra cosa, el bug ya está arreglado), o los
  datos que verificas dicen lo contrario de lo que afirma.
- Dos instrucciones se contradicen, o el resultado pedido no resolvería el problema descrito.
- Los documentos del protocolo se contradicen entre sí o con el estado (`bin/check-docs.sh` en rojo).

### 2.3 Arquitectura

La tarea te obligaría a saltarte `.ai/RULES.md`: duplicar lógica que ya existe, crear una segunda fuente de verdad,
añadir una exención a un gate o a un test de arquitectura, meter una dependencia prohibida en una capa.

### 2.4 Producto

Hay más de una respuesta técnicamente correcta y elegir entre ellas **cambia lo que el usuario experimenta** (cuánto
dura algo, cuándo se cierra, si debe enterarse), o es una regla de negocio que no está en `.ai/DOMAIN.md`. Puedes
enumerar las opciones con sus consecuencias. **No puedes elegir.**

### 2.5 Defecto mayor

Si mientras arreglas A encuentras B, más grave: **no arregles B ni sigas con A en silencio.** Repórtalo con
evidencia y pregunta si el orden cambia.

### 2.6 No se puede probar

Si no se te ocurre un test que falle antes de tu cambio y pase después, todavía no lo has entendido: explica el
obstáculo. **Nunca inventes una causa raíz para justificar un atajo de test:** declarar un bug del framework o de una
librería exige antes un caso mínimo reproducible.

### 2.7 Un test existente tendría que cambiar

Para que tu cambio pase habría que modificar, saltar o relajar un test o una aserción existentes. Los tests sólo se
añaden; si uno te parece equivocado, lo decide el Tech Lead.

### 2.8 Dependencia nueva

La tarea requiere instalar un paquete que el proyecto no tiene, aunque la fase lo dé por hecho.

Una dependencia que la épica o la fase **ya autorizan** no es parada: se instala con su versión exacta (la orden de
`.ai/RULES.md`, p. ej. `npm i --save-exact <paquete>`) y entra con su fila en `.ai/project/DECISIONS.md`. Si los
permisos deniegan la orden, no se busca otra que la rodee: se da a la persona la orden exacta y se anota entre las
fricciones. Que el `allow` abra la orden (`composer require`, `npm install`) no autoriza la dependencia: actualizar una
que ni la épica ni la fase autorizan sigue siendo STOP & ASK. «Lo que pida `<cli>@<versión>`» es la lista que imprime ese
CLI con `--dry-run`; lo que pida de más es parada.

### 2.9 Zona sensible

La tarea toca una de las zonas que `.ai/RULES.md §Zonas sensibles` declara (autenticación, pagos, cálculos de los
que depende el negocio…) de una forma que la fase no describe con precisión.

**El estado de partida de un caso de zona sensible se alcanza por donde el sistema lo produce** (las Actions, las
tareas o los endpoints que lo crean), no se fabrica. Si se fuerza con `update()` o con una factoría, tiene que ser un
estado alcanzable, y el caso lo dice en un comentario. Un `past_due` con el periodo en el futuro, que el sistema no
genera, pasó el plan, el cierre y la revisión de una fase, y la corrección real quedó sin hacer.

### 2.10 Un criterio de éxito no se puede cumplir tal como está escrito

Cada casilla del §5 de la fase se ejecuta **tal como está escrita**: el comando que dice, contra lo que dice y con
el motor o servicio que dice. Su salida (o su evidencia, si no es un comando) va entera a «Verificación» del
RESULTADO, o a un archivo de evidencia si pasa de 40 líneas (`.claude/skills/phase/cierre.md §Cierre de fase`), y
entonces se marca. Si no se puede ejecutar así (falta un servicio o un dato, el comando está mal escrito, depende de
algo que la fase no controla) o no se cumple, **te detienes**: corregir el criterio o moverlo lo decide el Tech Lead.
Si lo que falta es el entorno (Docker en un VPS) y el criterio está bien escrito, lo declara en
RESULTADOS como «No verificado aquí: <qué>», con fila de BACKLOG, y `/test-epic` lo prueba.
Si autoriza cambiar el comando de un criterio, **en la
misma pregunta** busca ese comando en el «Criterio de cierre» del epic-plan y propón el mismo cambio.

**Excepción: un criterio mal escrito de forma mecánica** (un ancla que no encuentra la forma real del código,
`^function` ante un `export function`; una errata; un número que dejó la fase anterior) que se corrige **sin cambiar
lo que el criterio observa** ni su umbral: lo arreglas en el archivo de la fase y no paras, con la orden original, su
salida y la corregida en «Divergencias documentación ↔ código» del RESULTADO (es la corrección del Paso A, descubierta
más tarde). Si dudas de que sea mecánico, no lo es; todo lo demás sigue parando: criterios que se contradicen, uno que
mide otra cosa que su objetivo, un umbral que habría que mover.

**Nunca** marques una casilla con otra prueba «equivalente» ni resumas su salida «por brevedad»: una fase `HECHA` las
tiene todas marcadas (`bin/check-docs.sh` rechaza la que no) y el criterio de cierre de una épica se comprueba igual.

---

## 3. El bloque STOP & ASK

Cuando pares, escribes exactamente esto y **terminas tu turno**. No implementas nada mientras esperas.

```markdown
## 🛑 STOP & ASK

**Tarea:** [una frase]
**Criterio disparado:** [§2.1 contrato | §2.2 sin sentido | §2.3 arquitectura | §2.4 producto | §2.5 defecto mayor |
                        §2.6 no testeable | §2.7 test existente | §2.8 dependencia | §2.9 zona sensible |
                        §2.10 criterio de éxito]

### Qué encontré
[Hechos verificados, con archivo y clase, método o sección. Sin interpretación.]

### Por qué me detengo
[Qué se rompería, o qué no se puede decidir sin el Tech Lead.]

### Opciones
**A) [nombre]** — qué implica · qué rompe · coste · reversibilidad
**B) [nombre]** — ídem
**C) No hacer nada** — qué pasa si se deja como está

### Mi recomendación (no vinculante)
[Cuál elegirías y por qué. Una recomendación clara ayuda; una decisión unilateral, no.]

### Qué necesito
[La pregunta concreta, respondible con una frase.]

### Estado del repositorio
[SIN CAMBIOS] o [cambios parciales en: rutas — y si son reversibles]
```

**Un STOP & ASK bien formulado es un entregable valioso, no un fracaso.**

**Entrega.** El registro es siempre el archivo: el bloque se escribe en el §8 de la fase, con fecha. En la
conversación, si tu herramienta tiene **preguntas nativas de opción múltiple** (`AskUserQuestion`), úsalas en vez de
pegar el bloque: una pregunta por decisión, las opciones con su consecuencia, la recomendada primero y, si no caben en
una ronda, primero las que bloquean. Si no las tiene, emite el bloque tal cual. Antes de seguir, copia la respuesta al
archivo (§8 y, si aplica, la columna `Respuesta` de `.ai/DOMAIN.md`) con su fecha; si llega como texto libre, léela
entera: puede pedir otra cosa.

**Regla de traza.** Si la pregunta debe sobrevivir a la fase (cruza su alcance, es de producto o de arquitectura,
afecta a otra épica o queda sin resolver al cerrar), créala también como fila de `.ai/DOMAIN.md §Decisiones
pendientes`, con su `Categoría` y con `Propuesto por` apuntando a la fase. Si es local y se resuelve antes del cierre,
se queda en el §8 de la fase.

---

## 4. Cuando un gate se pone rojo por algo ajeno a la fase

Si `bash bin/verify.sh` se pone rojo por algo que reproduces en la rama base sin tus cambios, no lo arrastres:

- **Un fallo intermitente** se mide, no se supone: repite el test aislado N veces (p. ej. 10) en la rama y en la
  base, con `uptime` a la vista. Si falla en las dos, es ajeno; esas repeticiones **no cuentan** como intentos de
  `.claude/skills/phase/SKILL.md §Verificación`. Va a `.ai/BACKLOG.md` con las cuentas (fallos/ejecuciones en cada
  rama). Si el paso E2E de `bin/verify.sh` sólo lista los tests (`playwright test --list`), su total no prueba que
  pasen: el criterio de la fase ejecuta los E2E aparte.
- Si es configuración trivial (ignorar un directorio generado, por ejemplo), arréglalo en su propio commit y dilo en
  el RESULTADO.
- Si no lo es, anótalo en `.ai/BACKLOG.md` y **para y pregunta**. Una fase no se cierra en rojo por ruido ajeno.
- **Un aviso de dependencias que ya está rojo en la rama base** (una auditoría de seguridad) no se arregla dentro de
  la fase: propón una fase o un PR propios, antes de las demás, que suba sólo los paquetes afectados sin arrastrar a
  los que no lo están (§Dependencia nueva).

---

## 5. Obediencia arquitectónica

Todo `.ai/RULES.md` es innegociable salvo autorización explícita y por escrito del Tech Lead en la fase; si la fase
la contiene, cítala en el RESULTADO. Además, estas prohibiciones de procedimiento valen para cualquier stack (las del
stack viven en `.ai/RULES.md §Lista negra`):

1. ⛔ **No añadas exenciones a un gate** (test de arquitectura, linter, analizador, baseline de deuda). Si tu código
   no pasa la barandilla, el código está mal.
2. ⛔ **No escribas tests que escaneen el código fuente con expresiones regulares:** no distinguen código de un
   comentario o un literal. Las reglas sobre el código las aplica la herramienta que lo entiende.
3. ⛔ **No dupliques lógica «para preservar comportamiento».** Si dos caminos deben comportarse igual, extrae uno
   compartido y prueba ambos contra él.
4. ⛔ **No conviertas deuda en invariante testeada** (un test que fija «hace X y además Y (duplicado)»).
5. ⛔ **No introduzcas un segundo sitio donde vive un valor de negocio.**
6. ⛔ **No mantengas código viejo en paralelo con su reemplazo.** Si te tienta arreglar algo «por simetría» en la
   versión vieja: para y pregunta si debería seguir existiendo.

---

## 6. Verificación — la suite completa manda

**Ninguna fase se cierra sin `bash bin/verify.sh` en verde** (`.claude/skills/phase/SKILL.md §Verificación`). Su
baseline (conteo de tests, deuda congelada) nunca empeora: si un cierre la empeora, algo se borró o se saltó.

- ⛔ Prohibido `skip`, `todo`, tests marcados como incompletos o grupos excluidos para que la suite pase.
- Un test que falla **señala un problema real**. Los tests sólo se **añaden**; las aserciones existentes no se
  relajan (§2.7).
- **Cobertura obligatoria para todo cambio:** un test que falla antes del cambio y pasa después. Si el cambio es
  un fix, el test reproduce el bug.
- ⛔ Prohibido llamar a la red real en un test.
- **Un paso de preparación del repo hermano** (migrar su base, sembrar datos) que los E2E exigen va en la misma fase a
  `bin/e2e-services.sh check` y al workflow de la CI, no sólo al §2: en local pasa porque la base ya tiene los datos.
- Los procedimientos propios del stack (baselines de análisis estático, supresiones del linter) viven en
  `.ai/RULES.md §Verificación del stack`.

---

> **`/run-epic`** (`.claude/skills/run-epic/SKILL.md`): una épica con `Ejecución: run-epic` corre en una rama y un PR; el verify
> de cada fila es `--fast` y el completo va una sola vez, al cerrar la última fase. Lo demás de este documento, incluido §2, vale igual. En run-epic el ejecutor (`phase-runner`) no pregunta: deja el bloque escrito en la fase y devuelve `STOP`, y pregunta el orquestador.

## 7. Documentación: dónde va cada cosa

| Archivo | Contiene | Quién escribe |
|---|---|---|
| `CLAUDE.md`, `.claude/` (skills, revisor, permisos), `.ai/RULES.md`, `.ai/rules/`, `.ai/WORKFLOW.md` | Orientación, protocolo y reglas de código | Sólo el Tech Lead |
| `.ai/STATE.md` | El puntero: fase activa, mapa de fases, bloqueos, últimos movimientos | La IA, en cada cierre y sincronización |
| `.ai/DOMAIN.md` | Glosario, reglas de negocio, decisiones tomadas y pendientes | La IA añade; nadie reescribe lo anterior |
| `.ai/BACKLOG.md` | Hallazgos fuera de alcance y pendientes en otros repos | La IA añade, sin arreglarlos |
| `.ai/PROTOCOL.md` | Mejoras del protocolo que propone cada fase | La IA, al cerrar cada fase |
| `.ai/archive/` | Lo cerrado de la memoria | `bin/archive-memory.sh` (`.claude/skills/phase/cierre.md §Archivo de la memoria`) |
| `.ai/project/` | Lo que decide este proyecto: contexto, versiones, alcance, contrato, zonas sensibles | El Tech Lead, o la fase que lo lista en su §4 |
| `.ai/stages/`, `.ai/handoffs/` | Paquetes de un plan externo; entregas del otro repo, copiadas | La persona / la sesión de planificación |
| `.ai/epics/` | Épicas y fases; su `evidence/` guarda las salidas largas | Quien planifica; el ejecutor rellena el RESULTADO |
| `docs/` | Lo que no es protocolo (`docs/README.md`) | Según `docs/README.md` |

**Reglas de escritura:**

1. **Todo hallazgo lateral va a `.ai/BACKLOG.md`**, con archivo, clase o método y evidencia. No a un comentario.
2. **No clasifiques la severidad tú.** Describe el impacto observable (datos de usuario, seguridad, dinero, lo que el
   usuario ve) y deja la prioridad al Tech Lead.
3. **Un comentario en el código no es un canal de comunicación.** Si un humano tiene que saberlo, va en el RESULTADO y
   en `.ai/BACKLOG.md`.
4. **Las referencias entre archivos se verifican con `grep`.** Cita el nombre de la clase, el método o la sección,
   nunca un número de línea. Si el `grep` no encuentra el destino, la referencia miente y se corrige.
5. **Las cifras del RESULTADO se copian de la salida de un comando**, no de memoria.
6. **Entre repos**, lo que dice `CLAUDE.md §El otro repositorio`: su código se lee y se cita; sus documentos no.

### Archivos del protocolo

Los que `.ai/protocol.lock` marca `kit` (`CLAUDE.md`, las reglas, `.ai/templates/`, `.claude/`, `bin/`, `.github/`) y
el lock; los `project` son del proyecto. **Una fase no los modifica**: si crees que algo está mal, STOP & ASK y la
propuesta a `.ai/PROTOCOL.md`. Sólo cambian con `install.sh --upgrade`, en un commit `chore(protocol): …`; en una
rama de fase lo bloquean `bin/hooks/guard-*.sh` y el gate «protocolo» (`bin/check-protocol.sh`).

---

## 8. Cuando la fase cita una regla para NO hacer algo

Si la fase (o tu razonamiento) usa una cláusula de `.ai/RULES.md` para justificar **no** arreglar algo, aplica este
filtro:

1. **¿La cita es literalmente correcta?** Verifica el texto de la regla.
2. **¿Sigue vigente el contexto en que se escribió?** Una regla para una refactorización que preserva el
   comportamiento puede ser lo contrario de lo que hace falta al corregir bugs.
3. **¿Describe una decisión o un estado?** El glosario de `.ai/DOMAIN.md` **describe** el sistema, no lo bendice:
   «N = 3» documenta lo que hay, no que 3 sea correcto.

Si no los superas con claridad: **STOP & ASK**, con la cita, el contexto original y por qué ya no aplica. **No
arreglar es una decisión, no un valor por defecto**, y la toma el Tech Lead.
