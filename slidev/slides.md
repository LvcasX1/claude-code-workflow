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

<div class="grid grid-cols-2 gap-x-12 gap-y-4 mt-10 text-xl">

<div><strong class="text-yellow">01</strong> · What & Why <span class="opacity-60 text-base block">the shift to agentic dev</span></div>
<div><strong class="text-yellow">02</strong> · The Agent Loop <span class="opacity-60 text-base block">how it really works</span></div>
<div><strong class="text-yellow">03</strong> · The Tools <span class="opacity-60 text-base block">what it can touch</span></div>
<div><strong class="text-yellow">04</strong> · Extending Claude <span class="opacity-60 text-base block">skills, agents, MCP, hooks</span></div>
<div><strong class="text-yellow">05</strong> · Capabilities 2026 <span class="opacity-60 text-base block">workflows & scale</span></div>
<div><strong class="text-yellow">06</strong> · This Repo <span class="opacity-60 text-base block">how to start today</span></div>

</div>

<!--
**Di:** "La primera mitad es qué es y cómo funciona de verdad. La segunda es práctica: qué herramientas tiene, cómo se extiende, y cómo lo arrancan hoy mismo."

**Clave:** rápido, 15 segundos. No leas las seis líneas.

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

<div class="mt-8">

> 💡 Commands merged into skills. Compose: `/skill → subagent → MCP`

</div>

<!--
**Di:** "Formas de extenderlo. El truco para entenderlas es preguntar: ¿quién la invoca?"

"Una **skill** es conocimiento de proceso: el modelo la activa solo cuando aplica, o tú la disparas con `/nombre`. Ojo: los comandos personalizados ya no existen como algo aparte — se fusionaron con las skills. Una skill ES el atajo. Un **subagente** es contexto aislado, para no ensuciar el principal. **MCP** conecta sistemas externos. Un **hook** lo ejecuta el runtime, no el modelo. Y un **plugin** empaqueta todo eso en una sola instalación."

**Clave:** "No son alternativas — se componen. Tú disparas una skill, que delega en un subagente, que llega a un MCP — y los hooks vigilan todo."

**Pasa a:** "¿Y cómo le pones reglas y límites? Con archivos."
-->

---

# Rules & guardrails, as files

```markdown
# CLAUDE.md  — loaded every session
- Run `cargo test` before every commit
- Never touch `migrations/` without asking
```

```json
// .claude/settings.json — block dangerous git
{ "hooks": { "PreToolUse": [{ "matcher": "Bash",
    "hooks": [{ "type": "command", "command": "block-git-push.sh" }] }] },
  "attribution": { "commit": "", "pr": "" } }
```

> 💡 Memory tells it *what*. Hooks **enforce** it — every time.

<!--
**Di:** "Le pones reglas en dos niveles. Arriba, CLAUDE.md: es memoria. Preferencias y convenciones que lee en cada sesión — pero es una guía, puede no cumplirla siempre."

"Abajo, los hooks: son determinísticos. Los corre el runtime, no el modelo. Un hook PreToolUse bloquea de verdad un `git push` peligroso antes de que pase."

**Clave (la frase):** "La memoria dice QUÉ. Los hooks OBLIGAN."

**Bonus:** "Y fíjense en `attribution`: es un setting nativo — apaga el 'Co-Authored-By: Claude' en commits y el pie en los PRs. Tampoco depende del modelo."

**Para equipos:** "Esto es clave si tienen reglas estrictas que no son negociables."

**Pasa a:** "Lo cual nos lleva a la pregunta de confianza: ¿cuánta autonomía le doy?"
-->

---
layout: default
---

# Permissions & trust

| Mode | Behaviour |
| --- | --- |
| `manual` | Prompts on first use of each tool (default) |
| `plan` | **Read-only** — analyzes, touches nothing |
| `acceptEdits` | Auto-accepts **edits**; still asks on commands |
| `auto` | A **classifier** approves safe actions, blocks risky |
| `dontAsk` | Runs only pre-approved tools, denies the rest |
| `bypassPermissions` | Skips all prompts — *isolated envs only* |

<div class="mt-5 text-base">

> 💡 `auto` = a safer long-running `--dangerously-skip-permissions` · `claude --permission-mode auto`, or cycle with `Shift+Tab`.

</div>

<!--
**Di:** "Tema crítico — es lo que hace que confíen en la herramienta. Seis modos, de menos a más autonomía."

"`manual` — el modo por defecto — pregunta en el primer uso de cada herramienta. `plan` es de solo lectura — analiza pero no toca: ideal para empezar o en repos ajenos. `acceptEdits` auto-acepta las ediciones de archivos, pero sigue preguntando por comandos."

"Y el nuevo: **`auto` mode**. Un clasificador revisa cada acción antes de ejecutarla — aprueba las seguras y bloquea las destructivas: borrados masivos, exfiltración de datos, código malicioso. Es la alternativa SEGURA a `--dangerously-skip-permissions`, pensada para tareas largas sin interrupciones. `dontAsk` es para CI: corre solo lo que pre-aprobaste en settings y niega todo lo demás, sin preguntar. Y `bypassPermissions` se salta todo — solo en entornos aislados."

**Detalle:** "Auto mode se activa con `claude --permission-mode auto` o ciclando con Shift+Tab, y se ajusta con `claude auto-mode`."

**Clave (tranquiliza):** "Aun en `auto`, el clasificador frena lo peligroso — y ustedes siguen aprobando los efectos secundarios reales."

**Pasa a:** "Con eso claro, vamos a lo más impresionante que llegó en 2026."
-->

---
layout: default
---

# 05 · Capabilities · 2026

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
claude --bg "<task>"  # whole session, detached
```

| Tool | Scope | Scale |
| --- | --- | --- |
| **Subagent** | Quiet context | ~10 |
| **Agent team** | Debate | 3–5 sessions |
| **Workflow** | Huge + verified | 100s of agents |

<!--
**Di:** "De asistente a 'se conduce solo'. Estos comandos definen la autonomía: `/goal` fija cuándo está terminado, `/loop` repite hasta cumplir una condición, `/schedule` lo corre sin sesión abierta, tipo cron. Y `claude --bg` lanza una sesión entera en segundo plano — `claude agents` las lista."

(Tabla) "Y para escalar: subagentes para tareas paralelas chicas, equipos para debatir una decisión, workflows para lo masivo y verificado."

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
- Small, well-scoped fix → just ask
- Fuzzy design → **plan mode** first
- Big mechanical change → **workflow**
- Risky repo → plan + **hooks**

</div>
<div>

**Watch out**
- Dumping huge context — keep it lean
- Skipping the plan on vague tasks
- Auto-approving in unknown repos
- Not reading the final **diff**

</div>
</div>

<!--
**Di:** "Seamos honestos — no es una bala de plata. Izquierda: cuándo brilla. Un fix chico y claro, pídelo directo. ¿Diseño difuso? Modo plan primero. ¿Cambio mecánico grande? Workflow. ¿Repo delicado? Plan más hooks."

"Derecha: los errores típicos. No le tires un contexto gigante. No te saltes el plan en tareas vagas. No autoapruebes en repos que no conoces."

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

# 06 · This Repo

<div class="grid grid-cols-2 gap-8 mt-4">
<div>

**Understand**
- capabilities
- under-the-hood
- skills

**Set up**
- setup
- creating-agents
- creating-mcp

</div>
<div>

**Run it**
- workflow
- planning
- prompting
- code-review-and-git

**Make it durable**
- session-continuity
- memory-and-rules

</div>
</div>

<div class="mt-6">

> `README` = index · `setup.sh` = guided install

</div>

<!--
**Di:** "Esto se lo llevan a casa. Está organizado en cuatro bloques: entender, configurar, ejecutar, y hacerlo durable. No voy a leer cada archivo."

**Clave:** "El README es el índice — empiecen ahí. Y `setup.sh` les deja todo listo de forma guiada."

**Invita:** "Clónenlo y sigan el orden de arriba a abajo."

**Pasa a:** "Y si quieren empezar AHORA mismo, son tres comandos."
-->

---

# Quick Start

```bash {1-2|4-5|7-9|all}
# 1. Install Claude Code
curl -fsSL https://claude.ai/install.sh | bash

# 2. Add the skills layer
claude plugin install superpowers@claude-plugins-official

# 3. In your project
claude
> /init
```

> 💡 `/init` writes `CLAUDE.md` — then every task follows the loop.

<!--
**Di:** (avanza con clics) "Tres pasos para probarlo esta noche. Uno: instalan. Dos: agregan la capa de skills — planificación, workflows, todo lo que vimos. Tres: dentro del proyecto, `/init` genera el CLAUDE.md con el contexto del repo."

**Clave (cierre):** "A partir de ahí, cada tarea sigue el mismo ciclo que vimos hoy."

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
