# structured-spec

opencode **v2** plugin (`@opencode/plugin`, `@opencode/cli` 2.x). keeps a per-session list of atomic notes; the model must consult
the list after receiving a complete user request and verify its response against
every note before finishing.

- tools: `add-rigorously`, `invalidate-rigorously`, `consult-specification`,
  `sync-specification`
- notes can also arrive in the user's message as a fenced block:

      ```notes
      - never touch the migrations directory
      - every public function gets a test
      ```

- `invalidate-rigorously` amends the list. `drop` removes the matching note
  text outright (the fact was wrong); `overrule` deactivates the matching
  notes but keeps their text for reference (the fact is superseded);
  `notes` adds replacements in the same call. matching is by the exact note
  text as `consult-specification` shows it. re-adding an overruled note's
  text re-activates it.
- `sync-specification` synchronises the session list with the active
  project's `AGENTS.md` store (resolved once at setup from the plugin
  context's project directory). `direction: "push"` serialises the list
  into the file's marked section (an exact mirror; refused while the list
  is empty so the store cannot be wiped); `direction: "pull"` deserialises
  the section into the list (for texts present in both, the file's
  active/overruled state wins; notes only the file has are added). the
  section is delimited by `<!-- structured-spec:start -->` /
  `<!-- structured-spec:end -->` markers; a note line is `- [ ] text`
  (active) or `- [x] text` (overruled), and a bare `- text` bullet is read
  as active, so hand edits survive. a missing `AGENTS.md` or section is an
  empty store, not an error.
- tooling: bun (runtime, test runner) + tsc (typecheck only). no build step.

## status

implemented and live (2026-11-28):

- the plugin is wired into the `plugins` array of `opencode.jsonc` — its tools
  (`add-rigorously`, `invalidate-rigorously`, `consult-specification`,
  `sync-specification`) load in every opencode session.
- `bun run check` passes: `tsc --noEmit` clean + `bun test` 24/24
  (`test/absorb.test.ts`, `test/decode.test.ts`, `test/section.test.ts`).
- step 2 is done as well: `skill/rigorize/SKILL.md` is installed globally
  (the `rigorize` skill).
- the agent files below remain as the implementation record:

1. `agent/01-plugin.md`  (implement the plugin)
2. `agent/02-global-skill.md`  (install `skill/rigorize/SKILL.md` globally, verbatim)

# rigor

## pairs
- add-tool <-> addNotes: src/shell/tools.ts, src/core/notes.ts
- prompt-hook <-> addEach: src/shell/hooks.ts, src/core/notes.ts
- reject <-> drain/consult: src/shell/hooks.ts, src/shell/tools.ts, src/shell/store.ts
- amend overrule/drop/add <-> rendered totals: src/shell/tools.ts
- sync push/pull <-> section parse/render/splice: src/shell/sync.ts, src/shell/agents.ts, src/core/section.ts
## invariants
- an entry path that mutates notes must be atomic (all-or-first-error); a partial
  mutation must not be reported as success.
- a rejection must survive until the model has seen it (consult drains only after
  delivery, not before).
- a push must never write an empty list over the store (the tool refuses first).
- a push changes only the marker span's content; every byte of AGENTS.md outside
  the span passes through untouched (splice, never a whole-file rewrite).
## findings
- [ ] P1 | src/shell/tools.ts:108-127 | amendContent applies overrule+drop BEFORE the
      add validates; on add error the first two mutations stay applied while the
      response renders only the error — partial amend, non-atomic, contradicts
      addNotes' ATOMIC doctrine | guard: none
- [ ] P2 | src/shell/tools.ts:87-89 | consult DRAINS pending rejections on read; a
      second consult (or an add success that re-renders) loses the rejection report
      — destructive read, rejection may never reach the model | guard: none
- [ ] P3 | src/shell/hooks.ts:14 | prompt hook uses NON-atomic addEach (partial
      writes accepted, wide notes silently kept off) while the add tool uses atomic
      store.add — two stacks for one entry path | guard: none
## waived
