# xvfb — package dependency Makefile (the dots/<pkg>/.local/share/<pkg>
# pattern). PRUNED to a FUNCTIONAL dependency (2026-12-10): the walk
# installs the Xvfb BINARY and nothing else — no unit enable, no
# service machinery. The headless provider (xvfb.service on :0) is a
# DELIBERATE service-level operation (make services-headless), never a
# walk side effect: enabling it in the walk conflicts with the
# check-x-server alias and shadows the real display (the 2026-12-01
# outage class). hc_silly-window spawns its own Xvfb directly and
# needs the binary only.

BIN := xvfb
ONDEPLOY ?= $(HOME)/.local/bin/on-deploy

install:
	@$(ONDEPLOY) pkg install $(BIN)
	@command -v Xvfb >/dev/null 2>&1 \
		&& echo "xvfb: Xvfb present (functional dependency — no service touched)" \
		|| { echo "xvfb: Xvfb missing after the install" >&2; exit 1; }

# ── MANUAL headless-provider operations (never run by the walk) ─────
# The stowed xvfb.service is the :0 headless display the nested
# x11vnc/novnc stack attaches to; enable exactly ONE display provider.

UNIT := xvfb.service

start:
	@systemctl --user start $(UNIT)

stop:
	@systemctl --user stop $(UNIT)

enable:
	@systemctl --user enable $(UNIT)

disable:
	@for d in $$HOME/.config/systemd/user/*.wants; do \
		[ -e "$$d/$(UNIT)" ] && rm -f "$$d/$(UNIT)"; \
	done; \
	echo "xvfb: disabled (.wants symlink dropped)"

uninstall:
	@systemctl --user stop $(UNIT) 2>/dev/null; \
	for d in $$HOME/.config/systemd/user/*.wants; do \
		[ -e "$$d/$(UNIT)" ] && rm -f "$$d/$(UNIT)"; \
	done; \
	$(ONDEPLOY) pkg remove $(BIN) && echo "xvfb: package removed (config stays stowed — unstow the xvfb package for that)"

status:
	@$(ONDEPLOY) pkg installed $(BIN) || true
	@printf '  %-12s %s/%s\n' unit "$$(systemctl --user is-active $(UNIT) 2>/dev/null)" "$$(systemctl --user is-enabled $(UNIT) 2>/dev/null)"

.PHONY: install start stop enable disable uninstall status
