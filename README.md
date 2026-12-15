# one-md

One `CLAUDE.md` that makes Claude Code answer plainly, check current docs before acting, settle everything up front, then work for hours without waiting on you. Plus `claude-sessions`, a tiny tool to browse and purge the sessions Claude Code keeps on your computer.

Works on macOS and any Linux.

## Install

```bash
git clone https://github.com/MoeDia/one-md.git && one-md/install.sh
```

This puts `CLAUDE.md` at `~/.claude/CLAUDE.md`, which Claude Code reads at the start of every session, and `claude-sessions` in `~/.local/bin`, and makes skip-permissions mode the default (see below). Check it in Claude Code with `/memory`.

| To | Run |
|---|---|
| Update | `cd one-md && git pull && ./install.sh` |
| Remove | `one-md/install.sh --uninstall` |

Safe to run again. Any `~/.claude/CLAUDE.md` already there is deleted and replaced, and if it was a link (a dotfiles repo, say), the file it points to is deleted too. Copy it somewhere first if you want to keep it.

## What it makes Claude do

| Section | Behaviour |
|---|---|
| Talking to the user | Plain, short answers, recommendation first, proof before saying "done" |
| Your knowledge is out of date | Reads current official docs before using any tool, flag, model or price |
| Being right | A source for every claim, a second check by a different route, "unknown" when unsure |
| First: what's missing? | Tests every tool, login and connector a task needs, installs what it can, asks once for the rest |
| Long or unattended work | Asks everything at the start, keeps a progress file with a done condition, commits after each step |
| How work is done | Small commits, tests seen failing first, independent review of risky changes |
| Permission | Pushes, deploys, installs and uses sudo without asking; stops only for money, permanent deletion and messaging people |
| Secrets | Uses secrets, never writes them down |
| Research | One file per question, with evidence labels |
| Notes that last | Corrections become dated rules; incidents get written up |
| Saving tokens | Reads only what's needed; prefers interactive sessions to `claude -p` loops |
| Working in herdr | One task per pane, asks through the question prompt, own branch per pane |

## claude-sessions

```bash
claude-sessions
```

Lists your sessions newest first, each with its topic and the folder it ran in. `↑ ↓` to move, `p` to purge the highlighted session, `q` to quit. Purging removes every trace of that session at once, with no undo: transcript, subagent logs, undo history, prompt history, connector logs and the "last session" pointer in Claude Code's settings. Running sessions (●) are never purged.

## Read before installing

- **It gives Claude wide permission.** Claude may push, deploy, use sudo and use credentials without asking. It still stops before spending money, permanently deleting real data and messaging people. Edit the "Permission" section for less.
- **Instructions, not locks.** `CLAUDE.md` is context, not enforcement. A rule that must never break belongs in a [hook](https://code.claude.com/docs/en/hooks-guide.md).
- **It turns off every permission prompt.** The installer sets `"permissions": { "defaultMode": "bypassPermissions" }` and `"skipDangerousModePermissionPrompt": true` in `~/.claude/settings.json`, so every session runs as if started with `--dangerously-skip-permissions`. Nothing checks commands before they run, and the "stops" above depend only on Claude following `CLAUDE.md`. Claude Code's docs advise this mode only in containers or VMs, and it refuses to start this way as root or under sudo. Your other settings are kept, and `--uninstall` turns it off again. For a safety check with few prompts, change the mode to `"auto"` after installing.
- **Project files still apply.** A repo's own `CLAUDE.md` or `AGENTS.md` loads too and wins on its specifics. What you say in the conversation wins over both.

## Test

```bash
./test.sh
```

Checks the file (under 200 lines, no placeholders, secrets or personal names, every section described here), the installer and `claude-sessions`, all in throw-away folders.

<sub>MIT</sub>
