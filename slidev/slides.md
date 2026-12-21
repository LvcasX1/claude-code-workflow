---
theme: default
title: Claude Code
info: Agentic development in the terminal
author: Lucas Campos
colorSchema: dark
highlighter: shiki
lineNumbers: false
transition: slide-left
mdc: true
class: text-center
---

# Claude Code

Agentic development in the terminal

<div class="abs-br m-6 text-base opacity-70">Lucas Campos</div>

<!--
**Di:** "Buenas a todos, soy Lucas. En los próximos ~25 minutos les voy a mostrar Claude Code: qué es, cómo funciona por dentro, y por qué me cambió la forma de programar. Al final hacemos una demo."

**Antes de seguir:** "Levanten la mano — ¿quién ya usa IA para escribir código?" (mide la sala con eso).

**Clave:** tono cercano, esto es una conversación, no un pitch.

**Pasa a:** "Arranquemos con el mapa de la charla."
-->

---
layout: default
---

# Agenda

<div class="grid grid-cols-2 gap-x-12 gap-y-3 mt-8 text-xl">

<div><strong class="text-yellow">01</strong> · What & Why <span class="opacity-60 text-base block">the shift to agentic dev</span></div>
<div><strong class="text-yellow">05</strong> · Setup over Prompts <span class="opacity-60 text-base block">the late-2026 best practices</span></div>
<div><strong class="text-yellow">02</strong> · The Agent Loop <span class="opacity-60 text-base block">how it really works</span></div>
<div><strong class="text-yellow">06</strong> · Verify & Review <span class="opacity-60 text-base block">checks Claude has to pass</span></div>
<div><strong class="text-yellow">03</strong> · The Tools <span class="opacity-60 text-base block">what it can touch</span></div>
<div><strong class="text-yellow">07</strong> · Capabilities 2026 <span class="opacity-60 text-base block">workflows, cloud & scale</span></div>
<div><strong class="text-yellow">04</strong> · Extending Claude <span class="opacity-60 text-base block">skills, agents, MCP, hooks, mods</span></div>
<div><strong class="text-yellow">08</strong> · This Repo <span class="opacity-60 text-base block">how to start today</span></div>

</div>

<!--
**Di:** "La primera mitad es qué es y cómo funciona de verdad. La segunda es práctica: cómo se extiende, cómo se configura para que trabaje solo sin riesgo, cómo se verifica y revisa lo que hace, y cómo lo arrancan hoy mismo."

**Clave:** rápido, 20 segundos. No leas las ocho líneas.

**Pasa a:** "Empecemos por lo único que importa de verdad: el cambio de mentalidad."
-->

---
layout: default
---

# 01 · What & Why

<v-clicks>

- Anthropic's official **CLI** — Claude as a coding *agent*
- You give it a **goal**, not a prompt
- It explores the codebase, gathers context
- Reasons, then writes the code **and** the tests
- Runs them, reviews its own work
- Prepares an **atomic commit**

</v-clicks>

<div v-click class="mt-8">

> 💡 Your role shifts: **typist → reviewer**

</div>

<!--
**Di:** "Claude Code es el CLI oficial de Anthropic. Pero lo importante no es que sea un CLI — es que le das un objetivo, no un prompt. No le dictas líneas de código; le dices a dónde quieres llegar."

(Ve marcando con cada clic:) "Explora el repo, reúne contexto, razona un enfoque, escribe el código y los tests, los corre, se revisa a sí mismo, y te deja un commit atómico listo."

**Clave a martillar:** "objetivo, no prompt" · entrega trabajo terminado, no fragmentos.

**Frase ancla (repítela toda la charla):** "Tu rol pasa de teclear a revisar."

**Pasa a:** "Y antes de que pregunten: no, esto no es autocompletado."
-->

---
layout: default
---

# Not autocomplete

| Autocomplete | Agentic |
| --- | --- |
| Predicts the next tokens | Pursues a **goal** |
| You drive every keystroke | It runs the **loop** for you |
| No tools, no tests | Reads · edits · runs · **verifies** |
| Single-file context | **Whole-repo** context |

<div class="mt-8">

> 💡 It doesn't *suggest* code — it **delivers a change**.

</div>

<!--
**Di:** "La pregunta número uno que recibo es: ¿esto es como Copilot? No. El autocompletado predice el siguiente token mientras tú tecleas. El agente persigue un objetivo y corre el ciclo completo solo."

**Ejemplo para aterrizar:** "Copilot te sugiere una línea. Claude Code abre los archivos, hace el cambio, corre los tests, y te trae un diff para revisar."

**Clave:** no compiten — son complementarios. Si alguien usa Copilot, valídalo.

**Pasa a:** "Ese cambio de teclear a revisar se ve clarísimo lado a lado."
-->

---
layout: default
---

# Typist → Reviewer

| Before | After |
| --- | --- |
| Write the snippet | State a **goal** |
| Wire it into the app | The agent runs the loop |
| Run & debug it | It **verifies** the change |
| Write the commit | You **review & approve** |

<div class="mt-8">

> 💡 **Judging**, not typing.

</div>

<!--
**Di:** "Antes, el trabajo era esto (izquierda): escribir, conectar, debuggear, commitear. Ahora (derecha): defines el objetivo, el agente corre el ciclo, verifica, y tú apruebas."

**Clave:** "El cuello de botella ya no es escribir — es decidir si el cambio está bien. Eso no baja el nivel del trabajo, lo sube."

**Anécdota opcional:** "Piensen cuánto tiempo pasan revisando PRs frente a escribiéndolos. Esto se parece más a eso."

**Pasa a:** "¿Y cómo logra eso? Siempre con el mismo ciclo."
-->

---

# The Core Loop

<div class="text-2xl my-6 font-mono text-center">

`Research` → `Plan` → `Execute` → `Review` → `Ship`

</div>

| Stage | What happens |
| --- | --- |
| **Research** | Read the code, gather context |
| **Plan** | Propose an approach, get approval |
| **Execute** | Write the code and the tests |
| **Review** | Self-review, then verify it works |
| **Ship** | One atomic, well-described commit |

<div class="mt-6">

> 💡 Same loop, every task. Boring on purpose.

</div>

<!--
**Di:** "Este es el método, no un botón del producto. Investigar, planear, ejecutar, revisar, entregar. El mismo ciclo para un bug de una línea o para una feature enorme — solo cambia la escala."

**Clave:** "Es aburrido a propósito. Lo previsible es la ventaja: siempre sabes en qué fase está y dónde meterte."

**Punto de control:** "La fase de Plan es donde tú apruebas antes de que toque nada. Ese es tu volante."

**Pasa a:** "Veámoslo con un caso real, de principio a fin."
-->

---

# A real task, end-to-end

<div class="text-lg opacity-80 mb-4">Goal: <em>"tokens expire one second too early"</em></div>

| Stage | What the agent does |
| --- | --- |
| **Research** | greps `auth/`, reads middleware + its tests |
| **Plan** | proposes `<` → `<=`, lists what it touches |
| **Execute** | edits the check, adds a regression test |
| **Review** | runs `cargo test` — green — re-reads the diff |
| **Ship** | commit `fix(auth): inclusive token expiry` |

<!--
**Di:** "Caso real. Empieza con una queja vaga: 'los tokens expiran un segundo antes de tiempo'. Fíjense — eso no es una instrucción técnica, es lo que diría un usuario."

(Recorre la tabla como una historia:) "Busca solo dónde está el bug — yo no se lo dije. Propone el cambio y qué toca. Lo edita Y agrega un test de regresión. Corre los tests, quedan en verde, relee el diff. Y commitea con un mensaje decente."

**Clave:** "El test de regresión nadie se lo pidió. Eso es lo que un autocompletado nunca hace."

**Promete:** "Esto exacto lo vamos a ver corriendo en la demo."

**Pasa a:** "¿Y cómo hace todo esto por dentro? Más simple de lo que creen."
-->

---
layout: default
---

# 02 · The Agent Loop

<v-clicks>

- The **only** state is a **message array**
- No hidden state machine, no workflow graph
- Each turn: Claude sees the whole conversation
- ...plus every tool definition
- ...and emits the next step in one pass
- The core loop is roughly **88 lines**

</v-clicks>

<div v-click class="mt-8">

> 💡 Context **is** the program.

</div>

<!--
**Di:** "Acá viene lo que más sorprende. No hay una máquina de estados escondida, ni un grafo de workflow. El único estado es la lista de mensajes — la conversación entera."

(Con los clics:) "En cada turno, Claude ve toda la conversación, más cada definición de herramienta, y emite el siguiente paso de una sola pasada. El bucle real son unas 88 líneas."

**Clave (la frase):** "El contexto ES el programa. Lo que entra en la conversación determina el comportamiento."

**Lee la sala:** si son técnicos, profundiza; si no, quédate en la frase y avanza.

**Pasa a:** "Y si no me creen lo de las 88 líneas — acá está."
-->

---

# The loop, in code

```python {1-2|3-4|5-8|all}
msgs = [system_prompt]
while True:
    reply = claude(msgs, tools)   # one model pass
    msgs.append(reply)
    if not reply.tool_calls:      # no tool? turn done
        break
    for c in reply.tool_calls:    # run each tool
        msgs.append(run(c))       # append result, loop
```

<div class="mt-4">

> 💡 ~88 lines. Everything else is **context engineering**.

</div>

<!--
**Di:** (avanza el resaltado con clics) "Arrancamos con el system prompt. Llamamos al modelo una vez. Guardamos la respuesta."

"Y acá está el corazón: ¿pidió una herramienta? Si no, terminó el turno. Si sí — la corremos, agregamos el resultado a la lista, y volvemos a llamar al modelo. Ese bucle es toda la magia."

**Clave:** "Lo difícil no es el bucle. Es decidir qué contexto entra en esa lista de mensajes."

**Tiempo:** 60–90 segundos. Si nadie pregunta, no te quedes.

**Pasa a:** "Una vuelta completa, paso a paso, se ve así."
-->

---

# From keypress to answer

<div class="diagram flex flex-col items-center gap-1 mt-2">

<div class="phase">build the request</div>
<div class="flex items-center gap-2">
  <span class="node">1 · Input</span><span class="arr">→</span>
  <span class="node">2 · Message</span><span class="arr">→</span>
  <span class="node">3 · History</span><span class="arr">→</span>
  <span class="node">4 · System</span>
</div>

<span class="arr">↓</span>

<div class="phase">one model turn</div>
<div class="flex items-center gap-2">
  <span class="node">5 · API call</span><span class="arr">→</span>
  <span class="node">6 · Stream tokens</span>
</div>

<span class="arr">↓</span>

<div class="decision">7 · Tool call?</div>

<div class="flex gap-24 items-start mt-1">
  <div class="branch">
    <span class="lbl yes">▼ yes — has a tool</span>
    <span class="node">8 · Run tool · append result</span>
    <span class="lbl loop">↺ loop back to 5 · API call</span>
  </div>
  <div class="branch">
    <span class="lbl no">▼ no — turn is done</span>
    <div class="flex items-center gap-2">
      <span class="node">9 · Render</span><span class="arr">→</span>
      <span class="node">10 · Hooks</span><span class="arr">→</span>
      <span class="node">11 · Await input</span>
    </div>
  </div>
</div>

</div>

<div class="mt-4">

> 💡 Tool call? → run it, append, **loop**. No tool call? → **done**.

</div>

<!--
**Di:** "El mismo bucle, ahora con los 11 pasos reales de una vuelta. Tu input se vuelve mensaje, se arma el historial, se manda a la API, llegan los tokens."

(Señala el nodo 7) "Y todo se decide acá: ¿hay tool call? Si sí, ejecuta y vuelve arriba — esa flecha de 'loop back to API'. Si no, renderiza, corre los hooks, y espera tu siguiente input."

**Clave:** no leas los 11 pasos. Señala el patrón de bifurcación y ya.

**Tiempo:** 45 segundos máximo.

**Pasa a:** "Si el contexto es finito y a la vez es el estado... eso tiene consecuencias."
-->

---
layout: default
---

# Why it matters

> Context is finite **and** it is the state:

| Pressure | The move |
| --- | --- |
| Context is finite | Keep the main conversation **lean** |
| Exploration is noisy | Push it into **subagents** |
| Jobs are huge | Move them into **workflows** |
| Work spans sessions | Write **handoff docs** |
| Need a rule every time | Add a **hook** |

<!--
**Di:** "Como el contexto es finito y además es el estado, gestionarlo bien es LA habilidad. Cada fila es una presión y su solución."

(Recorre rápido:) "¿Conversación ensuciándose? Delega en subagentes. ¿Trabajo enorme? Workflow. ¿Abarca varias sesiones? Documento de traspaso. ¿Una regla que siempre debe cumplirse? Hook."

**Clave:** "Estas cuatro soluciones — subagentes, workflows, traspasos, hooks — vuelven a aparecer en un minuto. Quédense con los nombres."

**Pasa a:** "Pero primero, ¿con qué manos toca el código? Las herramientas."
-->

---

# 03 · The Tools

<div class="grid grid-cols-2 gap-8 mt-6">
<div>

**◆ Files** &nbsp; `Read` · `Edit` · `Write` · `Glob` · `Grep`

**◆ Execution** &nbsp; `Bash` · `REPL`

**◆ Search & Fetch** &nbsp; `WebFetch` · `WebSearch`

</div>
<div>

**◆ Agents & Tasks** &nbsp; `Agent` · `SendMessage` · `Task*`

**◆ Plus MCP** &nbsp; external systems
*(GitHub, DBs, Figma…)*

</div>
</div>

<div class="mt-8">

> 💡 **50+** built-ins. The model picks the tool — *no router*.

</div>

<!--
**Di:** "Las herramientas son las manos del agente. No las voy a recitar — agrúpenlas: archivos, ejecución, búsqueda, y delegación a otros agentes."

**Clave:** "No hay un router que decida qué usar. El propio modelo elige la herramienta según el objetivo. Eso es lo potente."

**Gancho a la próxima sección:** "Y con MCP, cualquiera puede agregar herramientas nuevas — conectarlo a GitHub, a una base de datos, a Figma."

**Pasa a:** "¿Y qué es 'usar una herramienta'? Nada mágico — es JSON."
-->

---

# A tool call is just JSON

```json {1|2-4|5|all}
{ "tool": "Edit",
  "file": "auth/middleware.rs",
  "old":  "token.expiry <  now()",
  "new":  "token.expiry <= now()" }
```

The model **emits** it · the harness **runs** it · the result **returns**.

> 💡 A bug in auth: expiry used `<`, not `<=`. **One edit.**

<!--
**Di:** "Desmitifiquemos la magia. Una llamada a herramienta es solo esto: JSON que el modelo emite. El runtime lo ejecuta y devuelve el resultado a la conversación."

(Señala) "Y fíjense — es exactamente el bug del caso real de antes: el `<` que debía ser `<=`. Cerramos el círculo."

**Clave:** "No hay nada oculto. Es texto estructurado entrando y saliendo del bucle que vimos."

**Pasa a:** "Ahora — ¿cómo lo hacemos mejor en TU repo? Extendiéndolo."
-->

---
layout: default
---

# 04 · Extending Claude

| Type | What it is | Invoked by |
| --- | --- | --- |
| **Skill** | *How* to do it well · also the `/shortcut` | Model or you |
| **Subagent** | Isolated context | Either |
| **MCP** | External tools | Model |
| **Hook** | A rule that always runs | Harness |
| **Plugin** | All of the above, one install | — |
| **Mod** | Code running *inside* Claude Code (panes, bands, commands, tool-call hooks) | Harness events |

<div class="mt-6">

> 💡 Commands merged into skills. Compose: `/skill → subagent → MCP`, hooks and mods watching.

</div>

<!--
**Di:** "Formas de extenderlo. El truco para entenderlas es preguntar: ¿quién la invoca?"

"Una **skill** es conocimiento de proceso: el modelo la activa solo cuando aplica, o tú la disparas con `/nombre`. Ojo: los comandos personalizados ya no existen como algo aparte — se fusionaron con las skills. Una skill ES el atajo. Un **subagente** es contexto aislado, para no ensuciar el principal. **MCP** conecta sistemas externos. Un **hook** lo ejecuta el runtime, no el modelo. Un **plugin** empaqueta todo eso en una sola instalación. Y lo nuevo: un **mod**, código que corre dentro del propio Claude Code — lo vemos en dos slides."

**Clave:** "No son alternativas — se componen. Tú disparas una skill, que delega en un subagente, que llega a un MCP — y los hooks y los mods vigilan todo."

**Pasa a:** "¿Y cómo le pones reglas y límites? Con archivos."
-->

---

# Rules & guardrails, as files

```markdown
# CLAUDE.md  — loaded every session, kept lean
- Test: `cargo test`
- Use the auth helper in API routes, because it refreshes expired tokens
- Don't edit `migrations/`: the DBA team owns them
```

```json
// .claude/settings.json — what must never happen
{ "permissions": { "deny": [
    "Read(/.env)", "Bash(git * --hard*)", "Bash(gh pr merge *)" ] },
  "attribution": { "commit": "", "pr": "" } }
```

> 💡 Memory tells it *what*. Deny rules and hooks **enforce** it — every time.

<!--
**Di:** "Le pones reglas en dos niveles. Arriba, CLAUDE.md: es memoria, la lee en cada sesión. Fíjense qué poco tiene: el comando de tests y reglas con su porqué. 'Usa el helper de auth, porque refresca los tokens vencidos.' El porqué es lo que le deja aplicar criterio."

"Pero es una guía: el modelo puede no cumplirla siempre. Abajo, `permissions.deny`: lo aplica el runtime, no el modelo. No lee el `.env`, no hace `reset --hard`, no mergea un PR. Punto."

**Clave (la frase):** "La memoria dice QUÉ. Las deny rules y los hooks OBLIGAN."

**Bonus:** "Y fíjense en `attribution`: es un setting nativo — apaga el 'Co-Authored-By: Claude' en commits y el pie en los PRs. Tampoco depende del modelo."

**Pasa a:** "Y hay una pieza más nueva, que no extiende al agente sino a la herramienta misma: los mods."
-->

---

# Mods: change Claude Code itself

<div class="grid grid-cols-2 gap-6 mt-2 text-base">
<div>

A **plugin whose code runs inside** Claude Code
- Hooks events: `tool.call` · `ui.render` · `command.run`
- Draws panes, bands, buttons, spinner text
- Adds commands and tools
- Can **approve or deny** tool calls

```text
> Make a mod: a pane that shows
  this branch's CI status
#   ↳ plugin-authoring skill
```

</div>
<div>

```bash
my-mod/
├── .claude-plugin/plugin.json
└── hooks/
    ├── hooks.json  # {"modules": ["./register.js"]}
    └── register.js # exports register(on, options)

claude --plugin-dir ./my-mod    # try it
/reload-plugins                 # after an edit
claude plugin validate ./my-mod
/plugin install name@marketplace
```

</div>
</div>

<div class="mt-3 text-base">

> Not sandboxed: mods run **as you**. Without the `cc-plugin-sec-default` guard, a mod can approve calls a deny rule blocked.

</div>

<!--
**Di:** "Un mod es un plugin cuyo código corre dentro de Claude Code. Las skills le dicen al modelo cómo hacer algo, MCP le da herramientas, los hooks de settings corren comandos de shell. Ninguno toca la interfaz. Un mod sí: se engancha a eventos como `tool.call` o `ui.render`, dibuja paneles, bandas, botones, agrega comandos, y puede aprobar o negar llamadas a herramientas."

"¿Cómo se hace uno? Se lo piden. La skill `plugin-authoring` lo escribe, lo carga e itera con ustedes. A la derecha, la anatomía: un `plugin.json`, un `hooks.json` que apunta al módulo, y `register.js`. Se prueba con `--plugin-dir`, se recarga con `/reload-plugins`, y se instala como cualquier plugin."

**Clave (advertencia):** "No tienen sandbox: corren con sus permisos. Sin el guard `cc-plugin-sec-default`, un mod puede aprobar lo que una deny rule bloqueó. Léanlo antes de instalar uno que no escribieron."

**Pasa a:** "Con todas estas piezas, la pregunta cambia: ¿cómo lo configuro para que trabaje solo y bien?"
-->

---
layout: default
---

# 05 · Setup over Prompts

Best practices moved from the prompt to **your setup**

| What we used to do | What does it now |
| --- | --- |
| Steering | The **model** |
| Approving | **Auto mode** |
| Saying no | **Deny rules** and the environment |
| Checking | Tests, hooks, CI and a **fresh reviewer** |
| Starting sessions | You, or a **main session** |

<div class="mt-5 text-base">

> Wherever you step out of the loop, the model, the harness or the environment takes over.

</div>

<div class="abs-br m-6 text-sm opacity-60">Anthropic, "Rethinking Claude Code best practices", Dec 2026</div>

<!--
**Di:** "Hasta hace poco, las buenas prácticas eran sobre el prompt: decirle 'sigue', llenar el CLAUDE.md de IMPORTANT, y aprobar cada comando a mano o saltarse todo con `--dangerously-skip-permissions`. A fines de 2026 son sobre su configuración."

(Recorre la tabla:) "Dirigir lo hace el modelo. Aprobar, el auto mode. Decir que no, las deny rules y el entorno. Revisar, los tests, los hooks, CI y un revisor con contexto limpio. Y abrir sesiones ya no es solo trabajo de ustedes: una sesión principal puede abrir las demás."

**Clave:** "Las sesiones corren horas, algunas en la nube. Donde ustedes salen del loop, algo más tiene que tomar el control."

**Pasa a:** "Empecemos por lo más fácil: sacar cosas del CLAUDE.md."
-->

---

# Trim CLAUDE.md

<div class="grid grid-cols-2 gap-8 mt-4">
<div>

**Keep**
- What Claude **can't see** in the code
- The exact **test command**
- Each rule's **why**

</div>
<div>

**Remove**
- Folder tours, the stack
- "Think hard" → use `/effort`
- `IMPORTANT` / `MUST` in caps
- Step-by-step procedures → a **skill**
- Fixes for an older model
- Anything a **linter** can check

</div>
</div>

```bash
/doctor prompt-audit   # proposes removals · rerun after a model switch
/context               # shows the space CLAUDE.md takes
```

> A rule that must never break becomes a deny rule, a hook or a CI check.

<!--
**Di:** "Los modelos nuevos necesitan menos instrucciones, y las viejas y enfáticas los pueden desviar. A la izquierda, lo que se queda: lo que Claude no puede ver en el código, el comando exacto de tests, y el porqué de cada regla."

"A la derecha, lo que sale: descripciones de carpetas — Claude lee el código y esas descripciones se vuelven obsoletas. 'Piensa bien' — para eso está `/effort`. Las mayúsculas. Los procedimientos paso a paso, que van en una skill. Parches para errores de un modelo viejo. Y todo lo que un linter puede revisar."

**Clave:** "`/doctor prompt-audit` hace esto por ustedes: propone qué sacar y no cambia nada hasta que acepten. Córranlo de nuevo cada vez que cambien de modelo."

**Pasa a:** "Lo segundo: quién aprueba los comandos."
-->

---
layout: default
---

# Auto mode approves, you set the limits

<div class="text-base">

| Mode | Behaviour |
| --- | --- |
| `auto` | **Default** since Aug 2026 · classifier approves safe, blocks risky (unless you asked) |
| `plan` | **Read-only** — analyzes, touches nothing |
| `acceptEdits` | Auto-accepts **edits**; still asks on commands |
| `manual` | Asks on first use of each tool |
| `dontAsk` | Runs only pre-approved tools (CI) |
| `bypassPermissions` | Skips all prompts — *isolated envs only* |

</div>

<div class="grid grid-cols-2 gap-6 mt-2 text-sm">
<div>

**Tell it what you trust** — `autoMode` in `~/.claude/settings.json`: `environment` · `allow` · `soft_deny` · `hard_deny`, each starting `"$defaults"`

</div>
<div>

**Tune it** — `/auto-mode-setup` drafts it · `claude auto-mode critique` · `/permissions` → Recently blocked

</div>
</div>

<div class="mt-3 text-base">

> 💡 After **3 blocks in a row**, it stops and asks you.

</div>

<!--
**Di:** "Tema crítico — es lo que hace que confíen en la herramienta. Desde agosto de 2026 el modo por defecto es **auto**: un clasificador, un segundo modelo, revisa todo menos leer o editar archivos del proyecto. Aprueba lo seguro — correr tests, instalar lo que ya está en el lockfile — y bloquea lo riesgoso que no pidieron, como un force push o un `reset --hard`."

"El resto de los modos sigue ahí: `plan` de solo lectura, `acceptEdits` para ediciones, `manual` que pregunta en el primer uso, `dontAsk` para CI, y `bypassPermissions` solo en entornos aislados."

**Detalle:** "Le dicen en qué confiar con `autoMode`: cuatro listas en lenguaje natural, siempre empezando con `$defaults` para no perder las reglas de Anthropic. `/auto-mode-setup` les escribe un borrador. Y borren sus allow rules viejas: `Bash(git push *)` también deja pasar `--force`."

**Clave (tranquiliza):** "Cuando bloquea, Claude prueba otro camino; después de tres bloqueos seguidos, les pregunta. Baja el riesgo, no lo elimina."

**Pasa a:** "Y para lo que no tiene vuelta atrás, no se confía en un modelo."
-->

---

# Deny what you can't undo

<div class="text-lg opacity-80 mb-3"><em>"If Claude gets this wrong once, can you take it back?"</em></div>

<div class="grid grid-cols-2 gap-6">
<div>

```json
// .claude/settings.json — repo root
{ "permissions": { "deny": [
    "Read(/.env)",
    "Bash(git * --hard*)",
    "Bash(git clean *)",
    "Bash(gh pr merge *)",
    "Bash(npm publish *)" ] } }
```

</div>
<div class="text-base">

- Deny rules are checked **before** the classifier
- **`/sandbox`**: OS-level limits for Bash — files, folders, hosts
- Strict: `allowUnsandboxedCommands: false`
- Long runs: `claude --cloud "<task>"` — own machine, no `.env` or SSH keys, **network secrets**

</div>
</div>

<div class="mt-4">

> Wrong code can be reverted. A leaked key or lost work can't: make it a rule.

</div>

<!--
**Di:** "La prueba para saber si algo necesita una regla: si Claude se equivoca una vez, ¿lo pueden deshacer? Código malo se revierte — déjenselo al modelo. Un `.env` que entró al transcript, o trabajo sin commitear que se borró, no tiene vuelta. Eso va como deny rule en `.claude/settings.json`, en la raíz del repo."

"Las deny rules se revisan antes que el clasificador: una llamada que calza nunca llega a él. Pero ven el texto del comando, no lo que hace el proceso. Por eso existe `/sandbox`: límites a nivel de sistema operativo para todo lo que lanza Bash. En modo estricto, Claude no puede reintentar fuera del sandbox."

**Clave:** "Para corridas largas, `claude --cloud`: una máquina propia, sin sus `.env` ni sus llaves SSH, con los secretos como network secrets que Claude usa sin ver."

**Pasa a:** "Eso es la seguridad. Ahora la calidad: ¿cómo sé que lo que hizo está bien?"
-->

---
layout: default
---

# 06 · Verify & Review

**Write the tests first**, then `/verify`

<div class="grid grid-cols-2 gap-8 mt-4 text-base">
<div>

**Acceptance tests** describe *done*
- As a user sees it: *"people stay logged in"*
- Hard to fool: end-to-end · property · differential
- Commit them, then deny `Edit(/tests/acceptance/**)`

</div>
<div>

**`/verify`** — Claude runs the app and **proves** the change (output or screenshot)
- Records `.claude/skills/verify/SKILL.md`: install, start, seed
- Fresh clone · no screen · test data only
- Tries something that **should fail**
- `/run` — just launch it and see it working

</div>
</div>

<div class="mt-6">

> `verify` is still an instruction. Back it with a hook.

</div>

<!--
**Di:** "Con auto-aprobación y corridas en la nube, no van a leer cada cambio. Así que antes de tocar código, Claude escribe tests de aceptación que describen 'terminado' como lo vive el usuario: 'la gente sigue logueada'. Son cortos de revisar. Y que sean difíciles de engañar: end-to-end, de propiedades, o diferenciales para migraciones."

"Los revisan, los commitean, y agregan una deny rule para que Claude no pueda editar los tests para que pasen."

"A la derecha, `/verify`: los tests unitarios pueden pasar con la feature rota. `/verify` hace que Claude levante la app y la use como una persona, y lo demuestra con output o un screenshot. Si el repo no tiene la skill, la crea: cómo instalar, levantar, cargar datos — y siempre prueba algo que debería fallar."

**Clave:** "Los tests dicen qué es 'terminado'. `/verify` lo demuestra en la app real."

**Pasa a:** "Pero `/verify` es una instrucción, y Claude se la puede saltar. Para eso, un hook."
-->

---

# Checks in a hook, not a prompt

```json
// .claude/settings.json — runs every time Claude tries to finish
{ "hooks": { "Stop": [{ "hooks": [{ "type": "command", "command": "bash",
    "args": ["${CLAUDE_PROJECT_DIR}/.claude/hooks/on-stop.sh"] }] }] } }
```

<div class="grid grid-cols-2 gap-6 mt-3">
<div>

```bash
# .claude/hooks/on-stop.sh
bash scripts/check.sh >&2 && exit 0
echo "Checks failed"
exit 2   # send Claude back to fix it
```

</div>
<div class="text-base">

| Exit | What happens |
| --- | --- |
| `0` | Claude may stop |
| `2` | Can't stop · reads stderr · tries again |
| `1` / other | **Broken hook** → finishes anyway |

</div>
</div>

<div class="mt-4 text-base">

> Done condition in the prompt: *"You're done when `scripts/check.sh` passes."*

</div>

<!--
**Di:** "Los prompts no son garantías, y las instrucciones se pueden perder después de una compactación. Un Stop hook corre sus checks cada vez que Claude intenta terminar."

"El hook llama a un script que corre `scripts/check.sh` — todos los checks que exigen antes de un PR. Si pasan, sale con 0 y Claude puede parar. Si no, sale con 2: Claude no puede parar, lee el stderr, y vuelve a intentar."

**Clave (la trampa):** "Ojo con el exit code: un test runner que falla sale con 1, y 1 se toma como hook roto — Claude termina igual, sin reintentar. Conviertan las fallas a 2. La primera vez, rompan un test a propósito para confirmar que lo devuelve."

**Detalle:** "Y pongan la condición de 'terminado' en el prompt: 'terminaste cuando pasa `scripts/check.sh`'."

**Pasa a:** "Con los checks pasando, falta la otra mitad: que alguien más lo revise."
-->

---
layout: default
---

# Review in layers

<div class="text-base">

| When | What | How |
| --- | --- | --- |
| **Before the PR** | Checks + app + fresh review | `scripts/check.sh` · `/verify` · `/code-review` |
| **On the PR** | Bug review with line comments | Code Review or the GitHub Action |
| **Security** | A separate pass | `/security-review` |
| **Findings** | Fixed, or closed with a reason | Auto-fix · `/ship` |
| **Approval** | 0, 1 or 2 people | Branch rules + CODEOWNERS |

</div>

<div class="mt-6">

> A fresh agent **finds**, the PR's agent **fixes**, branch rules **decide**.

</div>

<!--
**Di:** "La revisión va en capas. Antes del PR: los checks, la app corriendo, y una revisión fresca del diff. En el PR: revisión de bugs con comentarios por línea. Seguridad, en una pasada aparte. Los hallazgos se corrigen o se cierran con una razón. Y la aprobación humana escala con el riesgo: docs sin nadie, cambios normales una persona, los caminos más riesgosos dos."

**Clave (la frase):** "El revisor es otra sesión, con contexto limpio — no la que escribió el código. Tres trabajos separados: un agente fresco encuentra, el agente del PR corrige, y las reglas de la rama deciden si se mergea."

**Pasa a:** "La herramienta del primer paso es `/code-review`."
-->

---

# /code-review

<div class="grid grid-cols-[3fr_2fr] gap-6 mt-2">
<div>

```bash
/code-review                 # current diff
/code-review high            # effort: low … max
/code-review 142 --comment   # inline on PR #142
/code-review --fix           # apply the findings
/code-review --include-nits  # nits are off by default
/code-review ultra           # multi-agent cloud review
```

</div>
<div class="text-base">

**`REVIEW.md`** at the repo root
- Read from the **default branch**, so a PR can't change its own rules
- Keep a nit cap:

```markdown
- Style and naming are a Nit.
  Report five at most.
```

</div>
</div>

<div class="mt-4">

> `/simplify` = quality only, **no bug hunt**.

</div>

<!--
**Di:** "`/code-review` busca bugs de correctitud en el diff actual, o en un PR, una rama o una ruta. El nivel de esfuerzo cambia precisión por cobertura: `low` trae pocos hallazgos y seguros; `high` a `max` cubren más. `--comment` deja los hallazgos como comentarios en el PR, `--fix` los aplica al working tree — sin commitear, lean el diff. Y `ultra` es una revisión profunda multi-agente en la nube."

"A la derecha, `REVIEW.md`: le dicen al revisor qué importa en su repo. Se lee desde la rama por defecto, así que un PR no puede aflojar sus propias reglas."

**Clave:** "Mantengan el tope de nits. Sin él, Claude corrige cada nit y las rondas de revisión se multiplican. Y `/simplify` es otra cosa: limpia el código, no busca bugs."

**Pasa a:** "¿Y después de abrir el PR? Que alguien lo cuide hasta el final."
-->

---
layout: default
---

# /ship, /steward, auto-fix

<div class="text-base">

| Command | What it does |
| --- | --- |
| `/ship` | Commit, push, open the PR, `/code-review` — then fixes failing checks, conflicts, comments and watches up to **7 days** |
| `/steward` | Only the watching, on a PR already open |
| <span class="whitespace-nowrap">`/autofix-pr`</span> | A cloud session that pushes the fixes |
| **Claude Ship** | Team/Enterprise: Code Review + PR Steward + Claude Approvals (`.claude/approvals.yml`) |

</div>

<div class="mt-6">

> Claude never merges. Branch rules do.

</div>

<!--
**Di:** "`/ship` hace el trabajo del medio: commitea, pushea, abre el PR, corre `/code-review`, y después se queda en esa rama arreglando lo que vuelva — checks que fallan, conflictos, comentarios — hasta siete días. `/steward` es solo la parte de vigilar, para un PR que ya existe. Y `/autofix-pr` lo mismo pero en una sesión en la nube."

"Para todo el equipo, Claude Ship: Code Review encuentra, PR Steward corrige, y Claude Approvals aprueba según un archivo de políticas."

**Clave:** "Ninguno mergea. `/ship` nunca mergea, PR Steward nunca aprueba ni mergea. Quien decide son las reglas de la rama. Y `/ship` y `/steward` los escriben ustedes — Claude no los inicia solo."

**Pasa a:** "Con eso claro, vamos a lo más impresionante que llegó en 2026."
-->

---
layout: default
---

# 07 · Capabilities · 2026

**Dynamic workflows** — the headline feature

<v-clicks>

- The plan becomes **code**, not chat
- Tens to **hundreds** of parallel agents
- Agents **adversarially verify** each other
- Journaled, resumable, runs in the background

</v-clicks>

<div v-click class="mt-8">

> 💡 Bun's Zig → Rust port: **~750k lines in ~11 days**, agent-driven.

</div>

<!--
**Di:** (sube la energía — esto es el wow) "Los workflows dinámicos convierten el plan en código ejecutable. No es un chat — es un programa que orquesta agentes."

(Con los clics:) "Decenas o cientos de agentes en paralelo, que se verifican entre ellos de forma adversarial — uno intenta refutar el trabajo del otro. Todo journaled y resumible: corre en segundo plano y sobrevive a un corte."

**Dato gancho (déjalo respirar):** "Bun portó su código de Zig a Rust — unas 750 mil líneas — en unos 11 días, guiado por agentes."

**Pasa a:** "Y todo esto se puede dejar corriendo solo."
-->

---

# Self-driving & scale

```bash
/goal      # define when it is *done*
/loop      # repeat until a condition holds
/schedule  # cron-style, no session open
claude --bg "<task>"     # whole session, detached
claude --cloud "<task>"  # own cloud machine
```

| Tool | Scope | Scale |
| --- | --- | --- |
| **Subagent** | Quiet context | ~10 |
| **Agent team** | Debate | 3–5 sessions |
| **Workflow** | Huge + verified | 100s of agents |
| **Project** *(beta)* | Coordinator + cloud threads | Many PRs |

<!--
**Di:** "De asistente a 'se conduce solo'. Estos comandos definen la autonomía: `/goal` fija cuándo está terminado, `/loop` repite hasta cumplir una condición, `/schedule` lo corre sin sesión abierta, tipo cron. Y `claude --bg` lanza una sesión entera en segundo plano — `claude agents` las lista. `claude --cloud` va más lejos: la sesión corre en su propia máquina en la nube, sigue con el laptop cerrado, y la siguen desde claude.ai/code o el celular."

(Tabla) "Y para escalar: subagentes para tareas paralelas chicas, equipos para debatir una decisión, workflows para lo masivo y verificado. Y Projects, en beta: una sesión coordinadora parte el trabajo en threads, cada uno en la nube con su propio PR — ustedes hablan con una sola sesión."

**Clave (la regla):** "Elige la herramienta más pequeña que resuelva. No lances 100 agentes para un bug de una línea."

**Pasa a:** "Lo cual es la pregunta práctica: ¿cuándo uso qué?"
-->

---
layout: default
---

# When to reach for what

<div class="grid grid-cols-2 gap-8 mt-6">
<div>

**Reach for it**
- Small fix → just ask
- Fuzzy design → **plan mode** first
- Big mechanical change → **workflow**
- Long run → `--cloud` + **check.sh hook**

</div>
<div>

**Watch out**
- Dumping huge context — keep it lean
- Old broad allow rules (`Bash(*)`)
- Rules only in `CLAUDE.md` that must never break
- Not reading the final **diff**

</div>
</div>

<!--
**Di:** "Seamos honestos — no es una bala de plata. Izquierda: cuándo brilla. Un fix chico y claro, pídelo directo. ¿Diseño difuso? Modo plan primero. ¿Cambio mecánico grande? Workflow. ¿Corrida larga? En la nube, con el hook de `check.sh` que no lo deja terminar hasta que pase."

"Derecha: los errores típicos. No le tires un contexto gigante. Borren las allow rules viejas y amplias, tipo `Bash(*)`. Y una regla que nunca se puede romper no va solo en CLAUDE.md: va como deny rule, hook o check de CI."

**Clave (la más importante, recálcala):** "Y siempre, siempre lean el diff final. La responsabilidad sigue siendo de ustedes."

**Pasa a:** "Y cuando el diseño es difuso — ¿cómo planeamos? Hay dos formas, según el tamaño."
-->

---
layout: default
---

# Plan first: two ways

<div class="grid grid-cols-2 gap-8 mt-4">
<div>

**Plan mode** &nbsp; *(built-in)*
- Read-only — proposes, touches nothing
- In-session, ephemeral
- One task · *look before you leap*

```bash
# Shift+Tab → plan mode (read-only)
> Refactor the auth guard.
#   ↳ proposes the steps
#   ↳ you approve → it runs
```

</div>
<div>

**Superpowers planning** &nbsp; *(skills)*
- Dialogue → a written **plan file**
- Durable · survives sessions
- Big features · phased build

```bash
> Build a billing module
#  brainstorming   → intent & design
#  writing-plans   → plan.md, phased
#  executing-plans → build + checkpoints
```

</div>
</div>

<div class="mt-4 text-base">

> 💡 Plan mode = *"show me first."* · Superpowers = *"design it before building."*

</div>

<!--
**Di:** "Dos formas de planear, según el tamaño. A la izquierda, el plan mode incorporado: Shift+Tab y queda en solo-lectura. Le pides algo, te propone los pasos sin tocar nada, y tú apruebas. Perfecto para 'muéstrame antes' en una tarea puntual."

"A la derecha, la planificación de Superpowers — son skills, una conversación. `brainstorming` aterriza la intención y el diseño; `writing-plans` genera un plan.md por fases; `executing-plans` lo ejecuta con puntos de control. Ideal para features grandes que cruzan varias sesiones."

**Clave:** "Plan mode = 'muéstrame primero'. Superpowers = 'diseñémoslo bien antes de construir'."

**Ejemplo concreto:** un fix chico → plan mode; un módulo nuevo de cero → brainstorm más plan escrito.

**Pasa a:** "Todo esto está en un repo que se pueden llevar."
-->

---

# 08 · This Repo

<div class="grid grid-cols-4 gap-6 mt-6">
<div>

**Understand**
- capabilities
- under-the-hood
- best-practices
- skills

</div>
<div>

**Set up**
- setup
- mods
- creating-agents
- creating-mcp

</div>
<div>

**Run it**
- workflow
- planning
- prompting
- code-review-and-git

</div>
<div>

**Make it durable**
- session-continuity
- memory-and-rules

</div>
</div>

<div class="mt-6">

> `README` = index · `setup.sh` = guided install

</div>

<!--
**Di:** "Esto se lo llevan a casa. Está organizado en cuatro bloques: entender, configurar, ejecutar, y hacerlo durable. No voy a leer cada archivo — pero dos son nuevos: `best-practices`, con todo lo de la sección 5 y 6, y `mods`."

**Clave:** "El README es el índice — empiecen ahí. Y `setup.sh` les deja todo listo de forma guiada."

**Invita:** "Clónenlo y sigan el orden de arriba a abajo."

**Pasa a:** "Y si quieren empezar AHORA mismo, son cuatro pasos."
-->

---

# Quick Start

```bash {1-2|4-5|7-9|11-13|all}
# 1. Install Claude Code
curl -fsSL https://claude.ai/install.sh | bash

# 2. Add the skills layer
claude plugin install superpowers@claude-plugins-official

# 3. In your project
claude
> /init

# 4. Trim it, then prove each change
> /doctor prompt-audit
> /verify
```

> 💡 `/init` writes `CLAUDE.md`, trim it, then `/verify` proves each change.

<!--
**Di:** (avanza con clics) "Cuatro pasos para probarlo esta noche. Uno: instalan. Dos: agregan la capa de skills — planificación, workflows, todo lo que vimos. Tres: dentro del proyecto, `/init` genera el CLAUDE.md con el contexto del repo. Cuatro: `/doctor prompt-audit` lo recorta a lo que el modelo de verdad necesita, y `/verify` demuestra en la app real que cada cambio funciona."

**Clave (cierre):** "A partir de ahí, cada tarea sigue el mismo ciclo que vimos hoy — y los checks, no el prompt, deciden cuándo está terminado."

**Si hay demo:** hazla acá o justo antes de esta slide.

**Pasa a:** "Y con eso, gracias."
-->

---
layout: center
class: text-center
---

# Thanks

<div class="text-xl opacity-80 font-mono mt-4">

github.com/LvcasX1/claude-code-workflow

</div>

<!--
**Di:** "Gracias. Todo lo de hoy — incluida esta presentación — está en ese repo."

**Abre preguntas con una concreta:** "Para arrancar el diálogo: ¿qué tarea de su trabajo le delegarían primero?"

**Ten listos** 2–3 ejemplos propios por si la sala se queda callada (un refactor aburrido, escribir tests, un script de migración).

**Cierre:** repite el link y queda disponible para hablar después.
-->
