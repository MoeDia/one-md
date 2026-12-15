# Decisions

## 2026-12-15: claude-sessions purges forked copies too
Forking a session (`/branch`, `--fork-session`) copies its conversation into a new session under the new id, so purging only the original leaves the text behind. The owner chose: purging a session always purges every copy forked from it, and copies of those copies. A copy that is running right now is kept, with a note. Copies are found by the `"via":"fork"` entry Claude Code writes into the copy's transcript (seen in Claude Code 2.1.332).
