<!-- FUNPLAY_MCP_SKILL_BEGIN -->
# Funplay MCP for Godot

- Local MCP endpoint: `http://127.0.0.1:8765/`
- Project skill: `res://.funplay/skills/funplay-godot-project.md`
- Start Godot editor with the Funplay MCP addon enabled before using these tools.
<!-- FUNPLAY_MCP_SKILL_END -->

<!-- AI_COORDINATION_BEGIN -->
## AI coordination (Claude + Codex)

This project is maintained by both Claude and Codex. Shared state lives in files, not conversation memory.

- Canonical current state: `docs/ai/PROJECT_STATE.md`
- Task board: `docs/ai/TASKS.md`; active claim: `docs/ai/CURRENT_TASK.json`
- Test rules: `docs/ai/TEST_PROTOCOL.md` (headless, windowless, silent by default)
- Architecture and parity: `docs/ai/ARCHITECTURE.md`, `docs/ai/SOURCE_PARITY_MATRIX.md`, `docs/ai/ROADMAP.md`
- History: append to `docs/ai/HANDOFF_LOG.md` after meaningful work

Rules:
- Claim a task in `CURRENT_TASK.json` before editing implementation files. Claude and Codex never edit the same task concurrently. Clear or transfer ownership on handoff.
- Mark a feature `VERIFIED` only with direct evidence (compile, automated test log, Funplay runtime inspection, or human playtest).
- Use official Funplay MCP tools; no direct HTTP to the endpoint; never copy auth tokens into files or chat.
- Do not modify `addons/funplay_mcp/` or `reference/arcade/`. Do not discard existing user work.
- Legacy Korean docs (`MIGRATION_STATUS.md`, `FEATURE_MATRIX.md`, `docs/*.md`) are historical evidence; `docs/ai/` is canonical from 2026-10-11.
<!-- AI_COORDINATION_END -->
