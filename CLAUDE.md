# CLAUDE.md

Entry point for Claude in the Stellaria Godot migration (Godot 4.6.3, GDScript). This project is shared with OpenAI Codex; coordinate only through the files below, not conversation memory.

Read before any work, in this order:
1. `docs/ai/PROJECT_STATE.md` — canonical current state
2. `docs/ai/CURRENT_TASK.json` — who owns what right now
3. `docs/ai/TASKS.md` — NOW / NEXT / LATER / BLOCKED / HUMAN VERIFICATION REQUIRED
4. `docs/ai/TEST_PROTOCOL.md` — how to verify (quiet, headless, no audio)
5. `docs/ai/ARCHITECTURE.md`, `docs/ai/SOURCE_PARITY_MATRIX.md`, `docs/ai/ROADMAP.md` as needed

Also follow `AGENTS.md` (shared rules and Funplay section).

Claude's role: large implementation bundles, cross-system architecture, bulk migration, comprehensive code review. Codex verifies; humans judge feel and balance.

Non-negotiables:
- Claim the task in `CURRENT_TASK.json` before editing implementation files; never work on a task Codex holds.
- Use official Funplay MCP tools (`get_project_info` first). Never call the Funplay endpoint over raw HTTP. Never copy auth tokens anywhere.
- Do not edit `addons/funplay_mcp/`, `reference/arcade/`, or `.funplay/`.
- Never mark anything `VERIFIED` without direct evidence. Separate implementation from verification.
- Do not discard user work. No Git repository was detected as of 2026-10-11; check `PROJECT_STATE.md` before assuming one.
- After meaningful work: append to `docs/ai/HANDOFF_LOG.md`, update `PROJECT_STATE.md`, and clear or transfer `CURRENT_TASK.json`.
