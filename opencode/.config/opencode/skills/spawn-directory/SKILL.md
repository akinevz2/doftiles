---
name: spawn-directory
description: Spawns an interactive, urgent terminal window in a project directory via herbctl terminal (the terminal verb) for hands-on work (npm publish, debugging, manual edits).
---

# Skill: spawn-directory

## Purpose

Open an interactive bash login shell in a project directory inside a
spawned terminal window, WITH the user's focus bound to it
immediately. Use this whenever the user needs to run interactive
commands (e.g. `npm publish`, manual debugging, authentication
prompts, sudo grants) in a specific directory while the agent session
continues. The machine is the `herbctl terminal` VERB (the old
`launch_alacritty` helper is retired — the verb hoisted it entirely).

## Usage

    herbctl new terminal -d <dir>

or with a command string — URGENT + BIND is the canonical shape: the
window carries the urgent hint AND `--bind` chains it with an
`hc bring` the moment it attaches, so the user's focus lands in the
terminal immediately (no hunting for the window, no relying on the
notification):

    herbctl terminal --urgent --bind -d <dir> "<command>"

Deferred-work sessions the user will visit LATER (npm version bumps,
batch publishes on a named workspace) are the exception — those stay
in the background on their tagspace:

    herbctl terminal --urgent --no-distract -t npm -d <dir>

`-t` creates the tagspace when missing (`ensureTag` — no focus
switch) and lands the window in the background there; the urgent tag
marker surfaces it. Sessions opened this way appear in
`hc_save-context`'s snapshot (`~/.cache/herbstluftwm/context.tsv`)
with their owning tag.

The `cd` is part of the tool's interface: `-d <dir>` (a leading ~ is
expanded) cds into the directory first. With no command string, the
default command is an interactive login shell (`bash -il`) in that
directory — it stays open until the user exits, then the wrapper's
park phase ("press any key to close") runs.

## Delegating work to a model in a visible TUI

When a task should be handed to a **different model** running in its
own visible terminal (not a background subagent), spawn an `opencode
mini` session inside a `herbctl terminal` window. This gives the user
a live TUI they can watch, interact with, and close.

### Steps

1. **Resolve the model ID** — call `tools.opencode.models({ query:
   "..." })` to find the exact `providerID/modelID`. Never guess. Local
   models use their node provider (e.g. `rarebox/unsloth/Qwen4-35B-A3B-GGUF`),
   cloud models use theirs (`amazon-bedrock/...`, `opencode-go/...`).

2. **Choose the working directory** — the `-d` flag sets the terminal
   cwd; `opencode mini` inherits it and scopes file access there.

3. **Construct the command** — the full invocation:

       herbctl terminal --urgent --bind -d <workdir> \
         "opencode mini --model <provider/model> --agent <agent> -p '<prompt>'"

   - `--urgent --bind` — raises the urgent hint + brings focus on attach
   - `-d <workdir>` — the directory the session works in
   - `--model` — the resolved model ID
   - `--agent` — typically `general` for multi-step tasks
   - `-p '<prompt>'` — the initial task description

4. **Place the window** — the spawned terminal tiles into the layout
   (or floats with `--floating`). To move it after the fact:

       herbctl tile <winid>          # tile into the best empty frame
       # or, if it lands in the wrong frame:
       herbstclient jumpto <winid>
       herbstclient shift right      # move to the adjacent frame

   Then jump back to the orchestrator window.

5. **Quote the prompt carefully** — the prompt is single-quoted inside
   the double-quoted command string. Avoid literal single quotes in the
   prompt text; spell out contractions.

### Example — delegate a maintenance pass to Qwen4 on ws-rarebox

```bash
herbctl terminal --urgent --bind -d ~/development/personal/website \
  "opencode mini --model rarebox/unsloth/Qwen4-35B-A3B-GGUF --agent general -p 'Update the project pages in src/content/projects/*.json...'"
```

### What NOT to do

- **Do not use the `delegate-executor` subagent** for visible terminal
  work — subagents run in the background and cannot spawn WM windows.
- **Do not use `opencode run`** when the user wants a visible session —
  `run` is headless (prints output and exits). Use `opencode mini` for
  the interactive TUI.
- **Do not guess model IDs** — always look them up with
  `tools.opencode.models`.

## NEVER write `exec bash -l` in the command string

`herbctl terminal` wraps the command as `bash -ic "pause-on-exit
<cmd>"`. `exec bash -l` replaces the wrapper with a NON-interactive
login bash — it runs ~/.bash_profile and exits, and the terminal closes
with it immediately (no park, no key press). If you want a shell in the
directory, just omit the command string (the -d login-shell default).

## Spawn loop for several directories

Spawn windows for multiple modules in one backgrounded loop, waiting
for the WM rule machinery between spawns. Bind focus on the LAST one
only (the one the user acts on first); earlier windows stay urgent:

    for m in polyframes herbstutil; do
        herbctl terminal --urgent --no-distract -d ~/dots/$m/.local/share/$m &
    done
    herbctl terminal --urgent --bind -d ~/dots/herbctl/.local/share/herbctl
    wait

## Gotchas

- The command runs via `eval` under an interactive bash; quote it as a
  single argument.
- `-d <dir>` is resolved from the tool's interface — the path is
  expanded (~) by the verb itself.
- `--bind` deliberately OVERRIDES the focus=off that `--urgent` arms:
  the window still surfaces the urgent marker, but the post-attach
  binder `herbstclient bring`s it (focus + raise + move to the viewed
  tag).
- A command string that exits immediately (like a lone `exec bash -l`)
  closes the window after the park phase — the wrapper parks for one
  key press ("press any key to close"), then exits.
- The tool spawns through the WM's detached machinery; nothing lingers
  after the user closes the shell.
