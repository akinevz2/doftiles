---
name: sniffing
description: >
  Workspace-focus discipline for agents: whenever an agent uses the hlwm
  `use` instruction to focus a workspace (tag) other than the one its own
  client lives on, it must immediately spawn a "sniffing..." notification
  (no timeout, no action handler) so the human knows an agent is browsing
  their other workspace — and it must return focus to its own client's
  workspace before the turn completes, dismissing the notification then.
  Load this skill before issuing any herbstclient `use` command.
---

# Skill: sniffing — agent workspace-focus discipline

Any agent that switches the hlwm view with `herbstclient use <tag>` while
its own client sits on a different tag is **sniffing** — browsing a
workspace that belongs to the human or to another agent. The human must
see it happening, and the agent must not leave focus behind.

## The discipline (in order)

1. **Record the home tag** before switching:

   ```sh
   home=$(herbstclient attr tags.focus.name)
   ```

2. **Spawn the sniffing notification** immediately after the `use`:

   ```sh
   notif_id=$(dunstify -p -t 0 "sniffing...")
   ```

   - `-p` prints the notification id (save it)
   - `-t 0`: **no timeout** — it stays until explicitly dismissed
   - **no action handlers**: it is a presence marker, not a button

3. **Do the work on the visited workspace** — read-only sniffing is the
   point; mutating another workspace from here is out of scope and out
   of manners.

4. **Return focus to the home tag before the turn completes** — work
   finished, a question handed back to the user, or the loop otherwise
   wrapping up:

   ```sh
   herbstclient use "$home"
   ```

   The user's next input lands in the right window. If the turn is
   interrupted, still return focus — best-effort counts.

5. **Dismiss the notification** after returning focus:

   ```sh
   dunstctl close-all
   ```

   (caveat: this dismisses other pending notifications too — acceptable
   for the discipline; if dunst gains per-id close support, prefer
   `dunstctl close "$notif_id"`.)

## Why

- The notification is the human's only signal that some agent is looking
  around outside the workspace they are looking at — without it, focus
  changes are silent and unsettling.
- The agent that switched is the only party that knows it did; the skill
  makes returning focus part of the turn, not an afterthought.
- Engage's companion TUI has its own presence watcher (show/dismiss on
  project-tag focus) — this skill covers the agent's own client window,
  which no other component watches.

## Notes

- If the agent's client lives on the SAME tag it is switching to, no
  notification is needed (that is not sniffing).
- Parallel agents each spawn their own notification; the dismissal step
  is shared and closes all — spawn late, dismiss early, keep the overlap
  small.
- The engage monitor routine and the turn-end focus hooks handle the
  companion windows; this skill is about the agent's `use` calls alone.
