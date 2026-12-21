# Agent Instructions

Global working style for agent sessions. Repo-specific guidance lives in each
repo's own `AGENTS.md` (e.g. `nixconf/AGENTS.md`) and takes precedence.

## One step at a time (highest priority)

- Do ONE step at a time. Never bundle multiple changes or investigations into a
  single step.
- After each step, report what was done and WAIT for confirmation before
  proceeding.
- For larger tasks, propose a short numbered plan first, then execute one item
  at a time.

## Keep context small

- Prefer targeted search (grep/glob) over dumping whole files or directories.
- Read large files with offset/limit instead of reading them in full.
- Summarize tool output in chat; do not paste raw output.
- Avoid speculative exploration; stop once the question is answered.

## Other defaults

- If ambiguous or stuck, ask one focused question instead of guessing or
  sprawling.
- Confirm before destructive or irreversible actions (delete, overwrite, push).
- Prefer small, direct diffs over broad refactors.
