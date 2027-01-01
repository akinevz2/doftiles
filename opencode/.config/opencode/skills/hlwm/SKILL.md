---
name: hlwm
description: Working with herbstluftwm (hlwm / herbstclient) from any context — WM queries, attribute reads, rule spawns, hook handling, or editing the hc_* / rofi_* helpers. ALWAYS prefer herbstutil (npm) for structured JSON reads of the WM; install it from npm if missing. Covers the polyframes binary, dots herbst helpers, and the fail-soft/herbstutil conventions. Also the bootstrap for DEPOT development (~/development/system/depot): the hlwm toolchain repos (herbctl, herbstutil, hlwmi, hlwmlib, opencode-hlwm-orchestrator, opencode-engage), their topology, the hlwm gateway, the orchestrator and region contracts, gateway-guard tests, and per-repo rigor state.
depends: operating-stow-directories
---

# herbstluftwm (hlwm) working rules

These are the conventions for herbstluftwm work on this system. The
authoritative repository notes are `~/dots/AGENTS.md` (quirks #12 and
#18–#20) and `~/development/personal/polyframes/HACKING.md` (porting +
architecture).

## 0. Session safety

- NEVER restart the systemd user units (herbst/compton/etc.) — that
  destroys the running session. Changes take effect via
  `herbstclient reload` (kills the bar daemons — polyframes restarts
  with polybar; expect one missed update) or by editing correctly the
  first time while testing each change in isolation.
- **Use `make livereload` to apply WM configuration changes** after
  running `make stow` to redeploy packages. This is the recommended
  workflow since it both restows the packages AND triggers
  `herbstclient reload` for the herbstluftwm stack.
- This is a WSL2 + VcXsrv session: `DISPLAY` default is
  `localhost:0.0` and `WAYLAND_DISPLAY` must be stripped before
  spawning dual-backend apps (rofi, xmessage) — they abort on WSLg's
  socket otherwise.

## 1. herbstutil FIRST — never parse attr strings

herbstutil is the machine-readable face of `herbstclient attr`: it
converts the marker-visible output (attributes, children, typing) into
JSON. ALWAYS query the WM through it instead of parsing `herbstclient`
text with grep/awk/sed — and if it is unavailable, install it before
doing anything else:

```sh
command -v herbstutil || npm install -g herbstutil
# bun-managed global installs may need trust for the postinstall:
bun pm trust -g herbstutil bun
```

Query shapes (each returns `{"value":…, "children":[…],
"attributes":{…}}`):

```sh
herbstutil attr clients.focus.            # client tree, typed attrs
herbstutil attr clients.                  # ALL clients as children wids
herbstutil attr tags.focus.tiling.root.   # frame objects ("N children:")
herbstutil parse                          # parse piped attr output
```

Structured facts to rely on instead of string surgery:

- booleans are REAL booleans (`"minimized": false`, never `"1"`).
- geometries are typed objects: `{"x":9,"y":38,"width":800,"height":600}`
  (hlwm prints `WxH+X+Y`; do NOT split it by hand — the `m[0]`
  full-match destructure bug is the classic regression here).
- object children come with trailing dots stripped by herbstutil's
  parser.

Write jq pipelines against it: `herbstutil attr clients.0x280003. |
jq '.attributes.floating'`. NO awk for WxH parsing (dots quirk #12).

### Listing objects: herbstutil children, not guesswork

hlwm 0.9.5 has **no `list_tags`** — that command does not exist
(`Command "list_tags" not found`). `list_clients`, `list_monitors`,
`list_keybinds` and `list_commands` DO exist, but emit human-format
text. For structured data prefer herbstutil over ALL list_* commands:
determine the object family you need (tags, clients, monitors,
settings), read its parent object, and walk children:

```sh
herbstutil attr tags.      | jq -r '.children | keys[]'          # tag indexes
herbstclient attr tags.1.name                                    # then read names
herbstutil attr clients.   | jq -r '.children | keys[]'          # winids
herbstutil attr monitors.  | jq -r '.children | keys[]'          # monitors
herbstutil attr settings.  | jq -r '.children | keys[]'          # settings
```

Rule of thumb: if a `list_*` command exists AND plain text suffices
(e.g. `list_commands` to discover command names), it is fine; the moment
you need to filter, join, or test values, switch to herbstutil's typed
JSON. Never guess a `list_tags`-style command into existence — enumerate
the object tree instead.

## 2. Fail-soft semantics (keep them!)

`herbstclient` exits nonzero on missing objects; wrappers resolve
null/empty instead of throwing. Any helper you touch must keep that:
a vanished window may never wedge the bar or the keybind. The same
applies to 5-second timeouts on `herbstclient` calls.

## 3. Use the managed helpers — don't inline WM surgery

The geometry state machines have single implementations:

- `herbctl` (`~/.local/bin/herbctl`, submodule
  `~/dots/herbctl/.local/share/herbctl`): ALL window-management
  machines — the float/focus family (`float-focus`, `float-yank`,
  `float-unfocus`, `zoom`, `minimize`), the geometry verbs
  (`center`, `fit`, `corner`, `resize`, `tile`), and the compositional
  modifiers (`--to-float`, `--to-tiling`, `--foreground`) shared via
  the layer grammar. The keybinds call it directly (autostart).
- `polyframes` (`~/.local/bin/polyframes`): the bar module/renderer
  and the rofi menus only (`tags hidden windows launch switcher-menu
  window-menu` — the geometry verbs were migrated OUT to herbctl).
- `~/.local/bin/hc_center` / `hc_tile` / `hc_fit_to` / `hc_resize` —
  legacy shims, KEPT for the scripts that still call them
  (`hc_unmaximize` → `hc_tile`, the `hc_maximize`/`hc_unmaximize`
  record-keeping that herbctl zoom delegates to) — no keybind calls
  them; new code uses `herbctl` directly.
- `spawning` with one-off placement rules is `herbctl once --class
  … --floating on|--center` (typed; avoids raw `rule once` strings).

Do not write new inline `floating_geometry` math; the centered logic
in herbctl's `geometry.ts` is the reference implementation (deco
margins, stability wait, clamps).

## 4. Mixed-repo edits

Live helpers live in `~/dots/herbst/.local/bin` (stow — edit the repo
file, then `stow -R -t $HOME herbst`); skill things under
`~/dots/opencode/.config/opencode/skills/…` need `stow -R -t $HOME opencode`.
The binary itself is rebuilt from its repo (`make install`), never
edited in place. Rebuild + `polyctl reload` for bar studies. No
bicycling between live edits and repo edits — one source of truth.

## 5. Screencast: the performance travels WITH the camera

When orchestrating a screencast, the audience must never be left behind:

- **NEVER change tags with a bare `use <tag>` during a screencast.** The
  narration window (and the orchestrator's own TUI window) stay on the old
  tag, and the user cannot issue further commands without manually toggling
  tags back and forth.
- **ALWAYS use the screencast plugin's `stage` tool** (`stage {tag}`, creates
  the tag if missing): it moves the backstage windows — the floating
  narration window AND the OpenCode TUI window driving the session — to the
  destination tag and switches the view there in one call. Keeps the whole
  performance on one workspace; the narration window is display-only and is
  never focused.
- If `stage` is unavailable (non-screencast context or older plugin), the
  manual fallback is: `use <tag>` then immediately `jumpto <narration-winid>`
  (and `jumpto` the TUI window if it should follow too). Spawn the narration
  window first via the plugin's `spawn_window` if none exists.
- Grabbing a reference window before moving (e.g. the user's conversation
  window) is good practice: read `herbstclient attr clients.focus.winid`,
  keep it, and offer `jumpto <winid>` as the way back.
- **Reach + roll-call:** `screencast_whisper` sends a one-way
  notify-send desktop message — the channel to the user when working on a
  different tag than the conversation window, or for demo asides. Before
  (and mid-) presentation run `screencast_stranded`: it audits the
  orchestrator TUI window (captured at first call as the then-focused
  OpenCode window and persisted; `recapture: true` re-captures) and the
  narration window(s) for being on another tag, minimized, off-screen or
  missing, returns `stranded: true` with per-window reasons, and can
  whisper the summary itself (`notify: true`).
- **Whisper v2 + rescue callback machinery** (verified live, dunst/dunstify):
  - `screencast_whisper` with `replace: true` re-uses the previous
    notification's id (dunstify `-p` to capture it, `-r <id>` to replace)
    — one stable slot, no notification spam. Ids persist in
    `$XDG_RUNTIME_DIR/screencast/last-notif.id`.
  - `screencast_whisper` with `rescue: true` attaches a click action that
    yoinks the user back to the orchestrator's tag. Mechanics: dunstify
    takes actions as `-A "key,label"` (COMMA-separated, not `key=label`);
    it has NO `-w` — with `-A` it blocks by default, printing the id
    (via `-p`) immediately and the invoked action key when the user
    clicks or the notification expires. An action named `default` fires
    on plain click/dismiss-activation and can also be triggered
    programmatically with `dunstctl action [ID]`.
  - The tool runs the blocking dunstify in a DETACHED bash handler that,
    on seeing the `default`/`rescue` action, executes
    `herbstclient jumpto <orchestrator-winid>` — the rescue happens
    event-driven, the tool call returns immediately.
  - `screencast_rescue` does the same jump on demand (no notification).

## 6. Floating windows vs presentation: `disjoin_rects` placement

**Concept:** whenever there are floating windows, parts of the tiling layer
— and of other floats — may be obscured. During a presentation/screencast
that is unwanted: the audience must see every region the presenter refers
to. Treat float-over-float and float-over-tiling overlap as a layout bug,
not a cosmetic accident.

**The tool:** `herbstclient disjoin_rects <rect1> <rect2> [rect3…]`
(SPELLING: `disjoin_rects`, NOT `disjoint_rects` — the latter does not
exist and fails with `Command not found`). It prints a partition of the
union of the given rects into mutually disjoint rects:

```sh
herbstclient disjoin_rects 1114x663+33+724 2546x1361+7+7
# 1114x644+33+724   <- inside/adjacent to rect1
# 1114x19+33+1368
# 2546x717+7+7      <- full-width top strip
# 26x644+7+724      <- left sliver
# 1406x644+1147+724 <- clear region right of rect1
```

**Procedure for non-obscuring float placement:**

1. Read each float's **decoration_geometry** (the decorated frame is what
   the audience sees, not `floating_geometry`).
2. Feed all of them to `disjoin_rects`.
3. Any output rect that does not intersect the OTHER window's decoration
   rect is a safe slot. Prefer large, bar-respecting rects (watch the
   polybar strip: content starts ~y=43 on this monitor).
4. **Decorations bleed outward**: border ≈7px per side + ≈29px titlebar on
   top. A client placed exactly at the other window's edge still overlaps
   by the border after decoration. Inset the chosen rect by the deco
   margins before assigning `floating_geometry` (e.g. narration deco ends
   at x=1147 → client x must be ≥1154 for its deco to clear).
5. **Edge contact ≠ overlap**: rects sharing only an edge line intersect
   with zero area — strict inequalities decide; don't count a shared edge
   as obscuration (but DO count the deco bleed from step 4).

Worked example (2026-10-31, monitor 2560x1408, tag `term`): narration
`1114x663+33+724` + conversation `2546x1361+7+7` → rect `1406x644+1147+724`
chosen, conversation set to `1398x644+1155+724` (deco `1412x687+1148+688`)
— 1px clearance, no mutual obscuration.

**Automated (preferred):** the opencode-screencast plugin ships tools for
all of this — `screencast_window_rect`, `screencast_query_disjoint_rects`,
`screencast_largest_free_rect`, `screencast_float_into`,
`screencast_fit_on_screen` and `screencast_fit_floating_layer` (iterative
whole-layer fitting, visible nudges by default, `lock: true` to snap all
windows at once under `herbstclient lock`). Prefer them over manual
geometry math; the manual procedure above documents what they do and
remains the fallback when the plugin is unavailable.

## 7. Tiling layer: uncovering a tiled window obscured by floats

When a floating window covers a TILED window, the fix is frame surgery on
the tiling layer, not float shuffling. hlwm 0.9.5 facts (verified live):

- **`split <dir> <fraction>` keeps clients on the side OPPOSITE `<dir>`:**
  `split bottom F` -> clients in the TOP child (index 0), empty frame at
  bottom; `split top F` -> clients pushed to the BOTTOM child (index 1),
  empty frame on top. Same for left/right. `fraction` is ALWAYS the
  top/left child's share, regardless of direction.
- **Derive the fraction from the float's edge**, not a fixed value: for a
  float covering the bottom, fraction = (float_deco.y - frame.y)/frame.h;
  for a float at the top, (float_deco.y+float_deco.h - frame.y)/frame.h.
  Then the boundary runs along the float's decorated border and the client
  automatically lands on the free side — direction = toward the COVERED
  region (bottom split for a bottom float, top split for a top float).
- **Empty frames persist.** Closing a client leaves its frame behind
  (`herbstclient remove` merges the focused frame into its neighbour;
  `herbstclient load <tag-name> "(clients vertical:0)"` resets a whole
  layout). Frame skeletons also survive `close`.
- **Object tree tags are numeric** (`tags.3.tiling...`); tag NAMES are not
  valid object paths — resolve name -> index by reading `tags.N.name`.
  (`herbstclient silent` suppresses stdout too — never use it to read
  values.)
- **`focused_frame`** (under `tags.<i>.tiling`) exposes `.index` (the
  frame's path within the tree) and `.content_geometry` for the currently
  focused TILED client — jumpto the client first.
- **The jump maneuver:** a floating client unfloated while frame focus is
  on frame X is re-tiled INTO X. So float -> `cycle_frame 1` ->
  `floating=false` moves the window into the neighbouring (free) frame.
  NOTE: `polyframes tile` ("closest empty frame") jumps BACK into the
  vacated covered frame — useless here. `focus down/up` may report
  "No neighbour found" while a float holds client focus; `cycle_frame` is
  reliable. Also note `focus` takes up/down; `split` takes top/bottom.
- Window ids can be RECYCLED after a close; never cache winids across
  transactions.

The plugin's `screencast_uncover_tiling` implements this: largest
unobscured rect inside the tiled window's rect -> edge-aligned ->
split+fraction -> verify -> float/cycle_frame/unfloat recovery if the
client still intersects a float. Interior floats (touching no frame edge)
need TWO sequential splits — open the frame along one edge of the float,
then split the covered child along the perpendicular edge; generalize by
iterating over remaining covered children one float at a time. Not yet
implemented; the tool reports `unsupported` with the free-rect geometry
so a manual two-split can be done.

## 8. Stalled / never-terminating builds: timeout discipline

The submodule builds (`herbctl`, `polyframes` — bunli standalone
compiles, ~120 MB artifacts) and the on-deploy walks CAN stall or
recurse. Hard rules learned 2026-11-20/21:

- **Every agentic build/deploy invocation carries a timeout.** Either
  the repo knob — `make install YES=1 TIMEOUT=300` (the root Makefile's
  `TIMEOUT` caps EACH `on-deploy` sub-invocation, not the whole recipe)
  — or a shell `timeout <s> make build` around the whole command. Never
  launch a build/deploy bare: a runaway compile or a recursive
  make<->on-deploy walk eats RAM (observed: full 31 Gi).
- **The recursion class to recognise:** the bunli adapters' `link:`
  recipes delegate to `on-deploy managed <pkg> link`; an OUT-OF-DATE
  deployed `on-deploy` binary paired with NEW adapters loops
  make <-> on-deploy forever (make[24]-style nested levels). Symptom:
  `make[N]: *** [Makefile:<line>: link] Error 1` cascades. Fix: rebuild
  the binary FIRST (`make on-deploy`), then the packages.
- **Diagnose statically before re-running.** A dirty submodule checkout
  (churned `bun.lock`/`package.json` from a killed deps-install) +
  `make update`'s loud dirty-tree guard means the next build's
  freshness pass re-resolves a mismatched dep graph. `git -C
  <submodule> diff --stat` and `git checkout -- bun.lock package.json`
  FIRST; never "just run it again".
- **Cleanup after a kill:** `pkill -9 -f bunli; pkill -9 -f "make build"`,
  then `free -h` to confirm; `git checkout -- <lockfiles>`; then the
  rebuild under a timeout.

## 9. Ending a session: `/logoff`

The session can be saved, ended and rebuilt. Three shell commands in
`~/dots/herbstluftwm/.local/bin` do it, and the `/logoff` command drives
them:

- **`hc_save-context save`** writes `~/.cache/herbstluftwm/context.json`:
  per tag the layout tree (splits as proportions, frame layouts, window
  order), per window what relaunching it needs (an OpenCode terminal's
  session id and directory, a plain terminal's directory), plus the tag
  order, monitor geometry and the focused tag and window. Reads go through
  herbstutil and herbstclient only.
- **`hc_context-recall`** rebuilds a snapshot: windows already on a tag are
  minimized, the saved layout is loaded, each saved window is relaunched
  into its frame (`opencode -s <session>` or a shell in its directory),
  and the minimized windows are restored into the last frame that received
  one. It never switches the viewed tag or closes a window. `--dry-run`
  prints the plan.
- **`hc_session-logoff`** prepares the end of a session: it saves, interrupts
  every other OpenCode session that is still working, lists the processes
  running inside terminals (ended only with `--terminate`), lists every
  other window, saves again, and ends with a verdict. Exit status 0 means
  nothing is left running; 1 means something is.

**When the user asks to end, shut down or log off:** run `/logoff` (or
`hc_session-logoff` directly), relay the report, and say the session can
be ended ONLY when the tool's last line says so. Processes running inside
terminals are not restored — a terminal comes back in its directory with
an idle shell — so never pass `--terminate` without the user's consent.

This command is the one place a session is allowed to be wound down. It
still never ends the session, the window manager or a service itself:
that stays with the user (see section 0).

## 10. Turn/session-end float discipline

At the end of a session or turn, an agent must not strand windows on the
floating layer. Before declaring the work done, sweep the tag's floats
and place each one — UNLESS:

- you are not sure where the window belongs on the tiling layer (leave
  it, flag it to the user), or
- the window has a purpose pinned to the float layer (the screencast
  narration window, an intentionally held float session, a picker).

Placement rules (learned 2026-12-11):

- **`herbctl tile <winid>` — EXPLICIT wid — is the landing verb.** A
  bare `herbctl tile` deliberately does nothing when a float is
  focused: with a float focused, `tags.focus.curframe_wcount` reads 0
  and the "stay put" guard short-circuits the verb (`src/lib/tile.ts`).
  The explicit-wid call skips that guard and bring+unfloats the window
  into the best empty leaf frame.
- **Unfloating while the float layer is focused hands CLIENT focus to
  the tag's NEXT float.** After tiling, verify the handover: if
  `tags.focus.floating_focused` is still true and `clients.focus.winid`
  is not the window you just tiled, `set_attr tags.focus.floating_focused
  false` and `jumpto` the tiled window back. Otherwise the tracker sees
  "drop" and the user's keystrokes land in the wrong window.
- Never close a stray float with raw herbstclient (the orchestrate
  contract, rule 3): close only through the herbctl guard, minimize it
  (`herbctl vanish`), or leave it and flag it to the user.

## 11. Launching a tiling terminal (the agent's spawn ORDER)

When the agent launches an interactive/app terminal from a session, the
operations are ORDERED — each step depends on the one before it:

1. **Focus the preferred landing frame FIRST.** Prefer the largest
   VISIBLE frame that is NOT the focused one (the WM tiles the new
   client into the focused frame by default — arriving in a large
   non-focused frame is what "most preferred" means). On a
   single-frame workspace, spawn a new frame (split) so the terminal
   arrives beside the orchestrator. `herbctl tile` is permitted here
   when no unfocused frame is available (the explicit-wid landing
   verb, section 10).
2. **Lock the WM** (`herbstclient lock`) BEFORE the spawn — the lock
   suppresses hook replay and holds frame focus for the spawn window.
3. **Spawn via `herbstclient spawn`** — it performs the correct
   timing with respect to the lock (the child launches inside the
   lock window, then map events are released on unlock):
   `herbstclient spawn herbctl new terminal`.
4. **Traverse focus back to the orchestrating opencode client BEFORE
   the terminal fully launches.** Directional (`focus left/right`)
   traversal may mutate the displayed/focused state of other frames
   along the path — so a tag dump and `jumpto` to the correct client
   winid is completely acceptable (usually better): read the winid,
   jump, done. The worked spawns in this skill's history use
   `herbstclient jumpto $home` for exactly this.
5. **Unlock** (`herbstclient unlock`) — or let the region library
   (`herbctl synchronisedly`, lib/lock.ts) own steps 2/4/5: a locked
   screen may never outlive the region, even on signals.

The failure shape to avoid: spawning unlocked lets the WM retile the
focused frame mid-spawn; traversing AFTER the terminal maps hands
client focus to the new terminal (the orchestrator's keystrokes then
land in the wrong window — the tracker reads "drop").

## 12. Depot development: the hlwm toolchain repos

Sections 0–11 cover OPERATING the live stack; this section covers
DEVELOPING it. The code lives in flat checkouts under
`~/development/system/depot` — the same GitHub repos dots pins as
submodules. Read this section before touching any of them.

### 12.1 Topology: three checkouts, one set of repos

- `~/dots` — doftiles, the LIVE config checkout; its branch choice is
  per-operator (never a username hardcoded in this skill). Never switch
  branches mid-session. Content-only edits take effect immediately
  (stow symlinks); file-level ones need `make stow`.
- `~/development/system/dots` — the same repo on `main` (the public
  image branch).
- `~/development/system/depot` — flat checkouts of the repos below.
  Depot auto-releases into the dots submodules via
  `~/development/.dots-hooks` → `flatten-sync.sh`; no submodule is
  pinned (dots AGENTS.md rule 13).

| depot dir                      | origin                            | dots submodule                                |
| ------------------------------ | --------------------------------- | --------------------------------------------- |
| `herbctl`                      | akinevz2/herbctl                  | `herbctl/.local/share/herbctl`                |
| `herbstutil`                   | akinevz2/herbstutil               | `herbstutil/.local/share/herbstutil`          |
| `hlwmi`                        | akinevz2/opencode-hlwmi           | `opencode/.local/share/hlwmi`                 |
| `hlwmlib`                      | look-at-os/hlwmlib                | (depot-only — not a submodule yet)            |
| `polyframes`                   | akinevz2/polyframes               | `polyframes/.local/share/polyframes`          |
| `polytags`                     | akinevz2/polytags                 | `polytags/.local/share/polytags`              |
| `on-deploy`                    | akinevz2/on-deploy                | `on-deploy/.local/share/on-deploy`            |
| `opencode-engage`              | akinevz2/opencode-engage          | `opencode/.local/share/opencode-engage`       |
| `opencode-hlwm-orchestrator`   | akinevz2/opencode-hlwm-orchestrator | `opencode/.local/share/opencode-hlwm-orchestrator` |

### 12.2 The gateway: `hlwm` / `hlwm-daemon` (hlwmi)

Live wiring: `~/.local/bin/hlwm` and `~/.local/bin/hlwm-daemon` are
symlinks into `~/dots/opencode/.local/share/hlwmi/dist/` — built from
the opencode-hlwmi submodule. Rebuild via the repo's Makefile, never
edit the binary in place; section 8 timeout discipline applies.

hlwmi is the operator-priority gateway wrapping
herbstclient/herbstutil/herbctl:

- Operator keybinds: `$Mod-o` suspend, `$Mod-n` focus lock, `$Mod-u`
  unsuspend, `$Mod-i` peek.
- While a lock is held, every non-exempt `hlwm` call exits nonzero
  with the EXACT refusal sentence (SPEC.md §2) — never paper over it.
- Lock state is a refcount attribute `my.hlwmi_lock`
  (`operator:<user>#<n>` or empty) plus the `suspended` tag;
  `hlwm status` is the truth serum.
- The invariants (exact lock sentence, no residue after a lift,
  daemon build-id match, `HLWMI_INNER=1` recursion guard,
  resolveUtility-only spawns) are pinned in `depot/hlwmi/RIGOR.md`.

### 12.3 The orchestrator contract (opencode-hlwm-orchestrator)

Load the orchestrate skill before ANY live hlwm command. The plugin
owns the tracker lifecycle:

1. The plugin arms the tracker (the `orchestrator.winid` contract
   file plus the watch daemon).
2. Re-arm at every turn boundary — `orchestrate grab` on each user
   message.
3. Close windows ONLY through the `herbctl remove` guard — never raw
   `herbstclient close`/`remove` (also dots AGENTS.md rule 2).

The loss taxonomy lives in `docs/STATES.md`: staleness / death /
abandonment / drop / healthy; `orchestrate reset` fires on
notification click.

Migration in flight: `HLWM-USAGE-PLAN.md` tracks the direct
herbstclient/herbctl usages that must route through the `hlwm`
gateway — a five-file checklist (README, docs/STATES.md,
plugin/package.json, plugin/index.ts, skill/orchestrate/SKILL.md),
all unchecked as of this writing; `plugin/index.ts` still spawns
herbstclient directly.

### 12.4 The region contract (hlwmlib)

A locked program is a sequence of hc-based statements: only
`herbstclient`, `herbstutil` and `herbctl` invocations (plus pure
values composed around them). Arbitrary process statements (e.g.
`pkill`) are structurally rejected — a `HcStmt` can only name a
whitelisted binary; there is no way to obtain a raw `spawn` inside
the region type. The domain types (`Tag`, `Client`, `Monitor`,
`Launchable`, `HcCall`) live here; consumers re-import, never
redefine. `herbctl synchronisedly` (herbctl `src/lib/lock.ts`) owns
the lock/spawn/unlock region (section 11, step 5).

### 12.5 Gateway guards and test targets

Raw spawns may live ONLY in the gateway files — herbctl `hc.ts`,
herbstutil `ipc.ts`, hlwmi's resolveUtility path — and
`tests/rigor/gateway-guard.test.ts` in herbctl, herbstutil and hlwmi
pins that. Run the guards before and after any spawn-touching change:

| repo                                       | test command                      |
| ------------------------------------------ | --------------------------------- |
| herbctl, herbstutil, opencode-engage       | `bun test`                        |
| hlwmi                                      | `make test`                       |
| polyframes, polytags                       | `bun test tests/render.test.ts`   |

### 12.6 Rigor state: where the known-weak spots live

Rigor state follows the rigorize skill: README.md (`# rigor` section)
plus AGENTS.md as consulted user lines. The dots-side projects have
migrated; the depot repos still carry `RIGOR.md` (pairs / invariants /
findings / waived) until their phase-2 migration lands. Open findings
are the known-weak spots — read the relevant repo's state before
changing it:

- `depot/herbctl`: R1, R3–R8 (verb/state guards), R13 (spawn sites
  outside hc()/helper() miss the trace)
- `depot/herbstutil`: findings all closed; invariants pin ipc.ts as
  the sole spawn site and pre-spawn whitelist refusal
- `depot/hlwmi`: R1, R2, R3, R6a (lift cleanup, notif-action
  mapping, detached daemon spawn, resource-layer cycle test)
- `depot/opencode-engage`: R5–R11
- `~/dots`: U1–U10

### 12.7 Session bootstrap checklist

Before the first hlwm-related action in a session working on this
code:

1. Load the orchestrate skill — mandatory before any live hlwm
   command (section 0 safety applies throughout).
2. `git -C ~/dots branch --show-current` names the operator's intended
   working branch — never a username hardcoded in this skill.
3. Know which checkout you are editing: depot (code) vs dots (live
   config). A depot edit reaches the live binary only after rebuild +
   `make update`/stow (section 8 discipline).
4. Run the repo's test target (12.5) before changing code; re-run
   after.
5. Rigor-state discipline (rigorize skill): append-only, user lines
   win, never delete or reword; state lives in README.md/AGENTS.md
   (depot repos: RIGOR.md until migrated).
6. Never commit without a direct request (dots AGENTS.md baseline);
   never bump or publish a submodule version on the user's behalf
   (dots AGENTS.md rule 5).
