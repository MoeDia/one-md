#!/usr/bin/env bash
# install.sh: puts this repo's CLAUDE.md at ~/.claude/CLAUDE.md, where Claude Code loads it in every
# session, and the claude-sessions tool in ~/.local/bin. Works on macOS and Linux. Safe to run again.
# Whatever CLAUDE.md is already there is deleted and replaced; if it was a link, the linked file is deleted too.
# It also makes skip-permissions mode the default in ~/.claude/settings.json, so Claude Code never asks first.
#   ./install.sh              install or update
#   ./install.sh --uninstall  remove both and turn skip-permissions mode off
set -Eeuo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
src=$here/CLAUDE.md
dst=$HOME/.claude/CLAUDE.md
bin=$HOME/.local/bin
tool=$bin/claude-sessions

settings=$HOME/.claude/settings.json

# Turns Claude Code's skip-permissions mode (--dangerously-skip-permissions) on or off as the default,
# keeping every other setting. Refuses to touch a settings file that isn't valid JSON.
skip_permissions() {
  [[ $1 == off && ! -f $settings ]] && return 0
  python3 - "$settings" "$1" <<'PY'
import json, os, sys
path, mode = sys.argv[1], sys.argv[2]
s = {}
if os.path.exists(path):
    try:
        s = json.load(open(path))
    except ValueError:
        sys.exit(f"{path} is not valid JSON; fix it and run again.")
p = s.setdefault("permissions", {})
if mode == "on":
    p["defaultMode"] = "bypassPermissions"
    s["skipDangerousModePermissionPrompt"] = True
else:
    if p.get("defaultMode") == "bypassPermissions":
        del p["defaultMode"]
    if not p:
        del s["permissions"]
    s.pop("skipDangerousModePermissionPrompt", None)
tmp = path + ".tmp"
with open(tmp, "w") as f:
    json.dump(s, f, indent=2)
    f.write("\n")
os.replace(tmp, path)
PY
}

if [[ ${1:-} == --uninstall ]]; then
  skip_permissions off
  rm -f "$dst" "$tool"
  echo "Removed $dst and claude-sessions, and turned skip-permissions mode off."
  exit 0
fi

[[ -s $src ]] || { echo "CLAUDE.md is missing next to install.sh." >&2; exit 1; }

mkdir -p "$bin" "$(dirname "$dst")"
skip_permissions on
echo "Claude Code now starts in skip-permissions mode (no permission prompts) in $settings."
install -m 755 "$here/claude-sessions" "$tool"
case ":$PATH:" in
  *":$bin:"*) ;;
  *) echo "Add $bin to your PATH to run claude-sessions by name (or run $tool)." ;;
esac

if [[ -f $dst && ! -L $dst ]] && cmp -s "$src" "$dst"; then
  echo "Already up to date: $dst"
  exit 0
fi
if [[ -L $dst ]]; then   # a link: delete the file it points to as well, so no other copy is left
  target=$(cd "$(dirname "$dst")" && cd "$(dirname "$(readlink "$dst")")" 2>/dev/null && pwd)/$(basename "$(readlink "$dst")")
  [[ -f $target ]] && rm -f "$target"
fi
rm -f "$dst"
install -m 644 "$src" "$dst"
echo "Installed: $dst"
echo "Check it in Claude Code with: /memory"
