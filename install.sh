#!/usr/bin/env bash
# install.sh: puts this repo's CLAUDE.md at ~/.claude/CLAUDE.md, where Claude Code loads it in every
# session, and the claude-sessions tool in ~/.local/bin. Works on macOS and Linux. Safe to run again.
# Whatever CLAUDE.md is already there is deleted and replaced; if it was a link, the linked file is deleted too.
#   ./install.sh              install or update
#   ./install.sh --uninstall  remove both
set -Eeuo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
src=$here/CLAUDE.md
dst=$HOME/.claude/CLAUDE.md
bin=$HOME/.local/bin
tool=$bin/claude-sessions

if [[ ${1:-} == --uninstall ]]; then
  rm -f "$dst" "$tool"
  echo "Removed $dst and claude-sessions."
  exit 0
fi

[[ -s $src ]] || { echo "CLAUDE.md is missing next to install.sh." >&2; exit 1; }

mkdir -p "$bin" "$(dirname "$dst")"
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
