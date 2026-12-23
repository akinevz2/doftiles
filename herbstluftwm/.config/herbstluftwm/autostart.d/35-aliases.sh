# 35-aliases.sh — the WM-command ALIASES (the hc_* names retired from
# .local/bin as scripts, re-added as aliases over ~/.config/herbstluftwm/
# aliases.list — ONE data file, ONE concern).
#
# The registry file is the durable artifact:
#
#   - the HERBCTL command palette (`herbctl open`, the $Mod-c menu)
#     reads aliases.list per run and lists every hc_* name alongside
#     the PATH scripts; launching one runs the mapped command line —
#     discovery and launch live in herbctl, no generated shims;
#   - this fragment compiles the same file into autostart-shell
#     FUNCTIONS (and exports them) so any autostart logic that wants
#     the actions can call them by name.
#
# NOTE: autostart shell functions/aliases do NOT survive into your
# interactive sessions (the `hc` alias lives in the SHELL alias file,
# shell/.config/aliases — a different store). Session-visible aliases
# for these actions belong there, not here.

ALIAS_REGISTRY="$HOME/.config/herbstluftwm/aliases.list"

if [ -f "$ALIAS_REGISTRY" ]; then
    while IFS= read -r raw || [ -n "$raw" ]; do
        raw="${raw#alias }"
        case $raw in
            ''|'#'*|'!'*) continue ;; # exclusions are palette-only data
        esac
        name=${raw%%[=	 ]*}
        cmd=${raw#*[=	 ]}
        # the hc_ prefix + kebab-case naming rule (the hc_* contract)
        case $name in
            hc_[a-z0-9-]*) [ "${name%-*}" = "$name" ] || continue ;;
            *) continue ;;
        esac
        eval "$(printf '%s() { %s "$@"; }' "$name" "$(printf '%q' "$cmd")")"
        export -f "$name" 2>/dev/null || true
    done < "$ALIAS_REGISTRY"
fi
unset ALIAS_REGISTRY raw name cmd
