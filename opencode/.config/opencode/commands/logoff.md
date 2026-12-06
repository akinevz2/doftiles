---
description: End the session in order — save the workspace, stop running work, report what is left
---
Prepare the session to be ended. The work is done by one shell command;
your job is to run it, relay its report faithfully, and not overstate the
result.

1. Run `hc_session-logoff $ARGUMENTS` (pass the user's arguments through
   unchanged; with none, run it without arguments).
2. Report what it printed, in its order:
   - the saved workspace snapshot (the file path);
   - the OpenCode sessions: which were interrupted and which were left
     alone;
   - the terminals: for each, its directory and any process still running
     inside it;
   - every other open window, as work there is neither saved nor restored.
3. If processes are running inside terminals and were not ended, ask the
   user whether to end them: only they can decide, since that work is not
   restored later. On a yes, run `hc_session-logoff --terminate` and report
   the outcome.
4. Read the tool's final verdict and reflect it exactly:
   - "THE SESSION CAN NOW BE ENDED FROM YOUR SIDE": tell the user they can
     end the session, and that `hc_context-recall` rebuilds the workspace
     afterwards.
   - "The session should NOT be ended yet": list what is still running and
     say the session is not ready. Do not say it is safe.

Rules: do not close windows, do not end or restart the session, the
window manager or any service yourself, and do not kill a process other
than through the tool's `--terminate` option.
