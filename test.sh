#!/usr/bin/env bash
# test.sh: checks the file and the installer, in a throw-away home. Exit 0 only if everything passes.
set -Eeuo pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
fails=0
t() { local n=$1; shift; if "$@" >/dev/null 2>&1; then echo "ok   $n"; else echo "FAIL $n"; fails=$((fails + 1)); fi; }
tn() { local n=$1; shift; if "$@" >/dev/null 2>&1; then echo "FAIL $n"; fails=$((fails + 1)); else echo "ok   $n"; fi; }

# The file itself
lines=$(wc -l <"$here/CLAUDE.md")
t "CLAUDE.md is under the 200 lines Claude Code's docs recommend ($lines)" test "$lines" -lt 200
t "it starts with a title" grep -q '^# ' "$here/CLAUDE.md"
tn "no unfinished placeholders" grep -qiE 'TODO|FIXME|XXX|lorem' "$here/CLAUDE.md"
tn "no secrets or keys in it" grep -qE '(sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY)' "$here/CLAUDE.md"
t "every section has content" python3 -c 'import re,sys; t=open(sys.argv[1]).read(); parts=re.split(r"^## .*$",t,flags=re.M)[1:]; sys.exit(0 if parts and all(p.strip() for p in parts) else 1)' "$here/CLAUDE.md"
tn "no personal names or projects in it" grep -qiE '\b(dia|mohamed|eldoush|fluvia|dialpip|extracto|fedokawaii|triad)\b' "$here/CLAUDE.md"
t "every section is described in the README" python3 -c 'import re,sys; s=re.findall(r"^## (.+)$",open(sys.argv[1]).read(),re.M); r=open(sys.argv[2]).read(); sys.exit(0 if s and all(("| "+x+" |") in r for x in s) else 1)' "$here/CLAUDE.md" "$here/README.md"
t "the README names no section the file lacks" python3 -c 'import re,sys; s=set(re.findall(r"^## (.+)$",open(sys.argv[1]).read(),re.M)); r=open(sys.argv[2]).read(); t=r[r.index("| Section"):].split("\n\n")[0]; rows=[l.split("|")[1].strip() for l in t.splitlines()[2:]]; sys.exit(0 if rows and all(x in s for x in rows) else 1)' "$here/CLAUDE.md" "$here/README.md"
if command -v shellcheck >/dev/null; then t "shellcheck" shellcheck -S style "$here/install.sh" "$here/test.sh" "$here/claude-sessions"; fi

# claude-sessions, on a made-up session folder
c=$(mktemp -d)
mkdir -p "$c/projects/-p" "$c/projects/-p/s1" "$c/sessions" "$c/file-history/s1" "$c/session-env/s1"
printf '%s\n' '{"cwd":"/p"}' '{"type":"ai-title","aiTitle":"Fix the login page"}' >"$c/projects/-p/s1.jsonl"
printf '%s\n' '{"cwd":"/p"}' >"$c/projects/-p/s2.jsonl"
printf '%s\n' '{"cwd":"/p"}' >"$c/projects/-p/s3.jsonl"
printf '%s\n' '{"display":"first prompt of s2","sessionId":"s2"}' '{"display":"s3 prompt","sessionId":"s3"}' >"$c/history.jsonl"
echo "{\"pid\":$$,\"sessionId\":\"s3\"}" >"$c/sessions/1.json"
cs() { HOME=$c CLAUDE_CONFIG_DIR=$c "$here/claude-sessions" "$@"; }   # fake home: real caches untouched
printf '{\n  "projects": {\n    "/p": {\n      "lastSessionId": "s1",\n      "x": 1\n    }\n  }\n}\n' >"$c/.claude.json"
mkdir -p "$c/backups" "$c/Library/Caches/claude-cli-nodejs/-p/mcp-logs-x" "$c/.cache/claude-cli-nodejs/-p/mcp-logs-y"
cp "$c/.claude.json" "$c/backups/.claude.json.backup.1"
echo '{"debug":"a","sessionId":"s1"}' >"$c/Library/Caches/claude-cli-nodejs/-p/mcp-logs-x/run1.jsonl"
printf '%s\n' '{"debug":"b","sessionId":"s1"}' '{"debug":"c","sessionId":"s2"}' >"$c/.cache/claude-cli-nodejs/-p/mcp-logs-y/run2.jsonl"
t "sessions: lists all three" bash -c "[ \"\$(HOME=$c CLAUDE_CONFIG_DIR=$c '$here/claude-sessions' --list | wc -l)\" -eq 3 ]"
t "sessions: shows Claude's title" bash -c "HOME=$c CLAUDE_CONFIG_DIR=$c '$here/claude-sessions' --list | grep -q 'Fix the login page'"
t "sessions: falls back to the first prompt" bash -c "HOME=$c CLAUDE_CONFIG_DIR=$c '$here/claude-sessions' --list | grep -q 'first prompt of s2'"
t "sessions: shows the folder" bash -c "HOME=$c CLAUDE_CONFIG_DIR=$c '$here/claude-sessions' --list | grep -q '/p\$'"
printf '{"cwd":"%s/proj"}\n' "$c" >"$c/projects/-p/s4.jsonl"
t "sessions: shows the home folder as ~" bash -c "HOME=$c CLAUDE_CONFIG_DIR=$c '$here/claude-sessions' --list | grep -q ' ~/proj\$'"
rm -f "$c/projects/-p/s4.jsonl"
t "sessions: purges one" cs --purge s1
tn "sessions: refuses a running one" cs --purge s3
tn "sessions: refuses an unknown id" cs --purge nope
t "sessions: running session kept" test -f "$c/projects/-p/s3.jsonl"
t "sessions: its prompt history kept" grep -q s3 "$c/history.jsonl"
t "sessions: the other one kept" test -f "$c/projects/-p/s2.jsonl"
tn "sessions: purged transcript gone" test -e "$c/projects/-p/s1.jsonl"
tn "sessions: its other traces gone" bash -c "ls -d $c/projects/-p/s1 $c/file-history/s1 $c/session-env/s1 2>/dev/null | grep -q ."
tn "sessions: its last-session pointer cleared" grep -q '"s1"' "$c/.claude.json"
t "sessions: settings file still valid JSON" python3 -c 'import json,sys; json.load(open(sys.argv[1]))' "$c/.claude.json"
tn "sessions: and in the settings backups" grep -q '"s1"' "$c/backups/.claude.json.backup.1"
tn "sessions: its connector log deleted" test -e "$c/Library/Caches/claude-cli-nodejs/-p/mcp-logs-x/run1.jsonl"
tn "sessions: its lines gone from a shared log" grep -q '"s1"' "$c/.cache/claude-cli-nodejs/-p/mcp-logs-y/run2.jsonl"
t "sessions: other sessions' log lines kept" grep -q '"s2"' "$c/.cache/claude-cli-nodejs/-p/mcp-logs-y/run2.jsonl"
# the session's temp folder
mkdir -p "$c/tmp/-p/s7/tasks" "$c/tmp/-p/s2" "$c/debug"; touch "$c/debug/s7.txt"; printf '%s\n' '{"cwd":"/p"}' >"$c/projects/-p/s7.jsonl"
cst() { HOME=$c CLAUDE_CONFIG_DIR=$c CLAUDE_CODE_TMPDIR=$c/tmp "$here/claude-sessions" "$@"; }
t "sessions: purges one with a temp folder" cst --purge s7
tn "sessions: its temp folder gone" test -e "$c/tmp/-p/s7"
t "sessions: other temp folders kept" test -d "$c/tmp/-p/s2"
tn "sessions: its debug log gone" test -e "$c/debug/s7.txt"
# a leftover running marker whose process number now belongs to another program
printf '%s\n' '{"cwd":"/p"}' >"$c/projects/-p/s5.jsonl"
echo "{\"pid\":$$,\"sessionId\":\"s5\",\"procStart\":\"Mon Jan  1 00:00:00 2001\"}" >"$c/sessions/2.json"; touch "$c/sessions/2.abc.key"
t "sessions: a stale running marker doesn't block purging" cs --purge s5
tn "sessions: the stale marker is removed" bash -c "ls $c/sessions/2.json $c/sessions/2.abc.key 2>/dev/null | grep -q ."
t "sessions: a real running marker kept" test -f "$c/sessions/1.json"
# a new session with no transcript yet
mkdir -p "$c/session-env/s6"; echo '{"display":"brand new one","project":"/q","sessionId":"s6"}' >>"$c/history.jsonl"
t "sessions: lists a session with no transcript" bash -c "HOME=$c CLAUDE_CONFIG_DIR=$c '$here/claude-sessions' --list | grep -q 'brand new one.*/q\$'"
t "sessions: purges a session with no transcript" cs --purge s6
tn "sessions: its traces gone" bash -c "ls -d $c/session-env/s6 2>/dev/null | grep -q . || grep -q s6 $c/history.jsonl"
# copies made by forking: purged with the original, unless running
fork() { printf '{"cwd":"/p"}\n{"type":"derived-from","v":1,"sessionId":"%s","sessions":[{"type":"claude_code_session","id":"%s","via":"%s"}]}\n' "$1" "$2" "$3"; }
fork s8 s0 subprocess >"$c/projects/-p/s8.jsonl"; fork s9 s8 fork >"$c/projects/-p/s9.jsonl"; fork s10 s9 fork >"$c/projects/-p/s10.jsonl"
fork s11 s8 subprocess >"$c/projects/-p/s11.jsonl"; fork s3 s8 fork >>"$c/projects/-p/s3.jsonl"
t "sessions: purges a forked session" cs --purge s8
tn "sessions: its copies gone, copies of copies too" bash -c "ls $c/projects/-p/s8.jsonl $c/projects/-p/s9.jsonl $c/projects/-p/s10.jsonl 2>/dev/null | grep -q ."
t "sessions: a session it only started is kept" test -f "$c/projects/-p/s11.jsonl"
t "sessions: a running copy is kept" test -f "$c/projects/-p/s3.jsonl"
# a last-session pointer to a session that no longer exists (written back by a running Claude Code)
printf '{"projects":{"/p":{"lastSessionId": "gone1"},"/q":{"lastSessionId": "s2"}}}\n' >"$c/.claude.json"
cs --list >/dev/null
tn "sessions: a pointer to a purged session is cleared" grep -q gone1 "$c/.claude.json"
t "sessions: a pointer to a live session is kept" grep -q '"s2"' "$c/.claude.json"
# sessions in both the default folder and CLAUDE_CONFIG_DIR
mkdir -p "$c/.claude/projects/-r"; printf '%s\n' '{"cwd":"/r"}' '{"aiTitle":"from the default folder"}' >"$c/.claude/projects/-r/s13.jsonl"
t "sessions: lists sessions from both folders" bash -c "HOME=$c CLAUDE_CONFIG_DIR=$c '$here/claude-sessions' --list | grep -q 'from the default folder'"
t "sessions: purges one from the default folder" cs --purge s13
tn "sessions: and it is gone" test -e "$c/.claude/projects/-r/s13.jsonl"
if command -v script >/dev/null && script -q /dev/null true </dev/null >/dev/null 2>&1; then   # macOS-style script(1)
  touch -t 203001010000 "$c/projects/-p/s2.jsonl"   # newest, so it's the highlighted top row
  (sleep 1; printf 'p'; sleep 0.5; printf 'q') | HOME=$c CLAUDE_CONFIG_DIR=$c TERM=xterm script -q /dev/null "$here/claude-sessions" >/dev/null 2>&1
  tn "sessions: p in the app purges the highlighted one" test -e "$c/projects/-p/s2.jsonl"
fi
tn "sessions: refuses an unknown option" cs --nope
rm -rf "$c"

# The installer, in a throw-away home
h=$(mktemp -d); trap 'rm -rf "$h"' EXIT
run() { HOME=$h "$here/install.sh" "$@"; }
t "installs into an empty home" run
t "the installed file is identical" cmp -s "$here/CLAUDE.md" "$h/.claude/CLAUDE.md"
t "claude-sessions installed and runnable" test -x "$h/.local/bin/claude-sessions"
perm() { python3 -c 'import json,sys; s=json.load(open(sys.argv[1])); sys.exit(0 if s.get("permissions",{}).get("defaultMode")=="bypassPermissions" and s.get("skipDangerousModePermissionPrompt") is True else 1)' "$h/.claude/settings.json"; }
t "sets skip-permissions as the default mode" perm
printf '{"model":"x","permissions":{"allow":["Bash(ls)"],"defaultMode":"default"}}' >"$h/.claude/settings.json"
t "on top of existing settings" run
t "and switches an existing mode" perm
t "keeps the other settings" python3 -c 'import json,sys; s=json.load(open(sys.argv[1])); sys.exit(0 if s["model"]=="x" and s["permissions"]["allow"]==["Bash(ls)"] else 1)' "$h/.claude/settings.json"
echo '{broken' >"$h/.claude/settings.json"
tn "refuses to overwrite a broken settings file" run
t "and leaves it as it was" grep -qx '{broken' "$h/.claude/settings.json"
rm -f "$h/.claude/settings.json"; HOME=$h "$here/install.sh" >/dev/null
t "running again changes nothing" bash -c "HOME=$h '$here/install.sh' | grep -q 'Already up to date'"
echo "my own rules" >"$h/.claude/CLAUDE.md"
t "replaces a different file" run
t "with ours" cmp -s "$here/CLAUDE.md" "$h/.claude/CLAUDE.md"
tn "and keeps no copy of the old one" bash -c "ls -A $h/.claude | grep -vE '^(CLAUDE.md|settings.json)$' | grep -q ."
echo "linked rules" >"$h/elsewhere"; rm -f "$h/.claude/CLAUDE.md"; ln -s "$h/elsewhere" "$h/.claude/CLAUDE.md"
t "replaces a link too" run
tn "with a real file" test -L "$h/.claude/CLAUDE.md"
tn "and deletes the file it pointed to" test -e "$h/elsewhere"
mkdir -p "$h/dots"; echo "relative" >"$h/dots/rules.md"; rm -f "$h/.claude/CLAUDE.md"; ln -s ../dots/rules.md "$h/.claude/CLAUDE.md"
t "replaces a relative link" run
tn "and deletes its file too" test -e "$h/dots/rules.md"
t "uninstall runs" run --uninstall
tn "uninstall removes CLAUDE.md" test -e "$h/.claude/CLAUDE.md"
tn "uninstall removes claude-sessions" test -e "$h/.local/bin/claude-sessions"
tn "uninstall turns skip-permissions off again" grep -qE 'bypassPermissions|skipDangerous' "$h/.claude/settings.json"
t "uninstall with nothing there is fine" run --uninstall
mv "$here/CLAUDE.md" "$h/hidden"; tn "refuses when CLAUDE.md is missing" run; mv "$h/hidden" "$here/CLAUDE.md"

echo; if ((fails)); then echo "$fails failed"; exit 1; fi; echo "All passed."
