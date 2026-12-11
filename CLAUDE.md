# CLAUDE.md

Entry point for Claude in the Stellaria Godot migration (Godot 4.6.3, GDScript). This project is shared with OpenAI Codex; coordinate only through the files below, not conversation memory.

**Update 2026-12-11 (user decision):** Codex is no longer used. Claude does all implementation, verification, visual checks and asset work alone, so the Codex ownership, hand-off and model-assignment rules below no longer apply (a Codex claim left in `CURRENT_TASK.json` is stale). C++ (GDExtension) may replace hot code paths for optimisation. The mobile conversion plan and its decisions are in `docs/ai/MOBILE_PLAN.md`; keep `HANDOFF_LOG.md` and `PROJECT_STATE.md` up to date as the project record.

Read before any work, in this order:
1. `docs/ai/PROJECT_STATE.md` — canonical current state
2. `docs/ai/CURRENT_TASK.json` — who owns what right now
3. `docs/ai/TASKS.md` — NOW / NEXT / LATER / BLOCKED / HUMAN VERIFICATION REQUIRED
4. `docs/ai/TEST_PROTOCOL.md` — how to verify (quiet, headless, no audio)
5. `docs/ai/MASTER_PLAN.md` — detailed scope, dependencies, model/effort assignments and acceptance gates (required)
6. `docs/ai/ARCHITECTURE.md`, `docs/ai/SOURCE_PARITY_MATRIX.md`, `docs/ai/ROADMAP.md` as needed

Also follow `AGENTS.md` (shared rules and Funplay section).

Claude Opus is the default implementer, source auditor and task-level reviewer for token efficiency. Use a fresh review context when practical. Codex Sol supports routine regression. Codex Astra High is reserved for P3-03, P5-02 and P6-03 unless the user approves extra usage. Humans judge feel and balance.

Non-negotiables:
- Claim the task in `CURRENT_TASK.json` before editing implementation files; never work on a task Codex holds.
- Use official Funplay MCP tools (`get_project_info` first). Never call the Funplay endpoint over raw HTTP. Never copy auth tokens anywhere.
- Do not edit `addons/funplay_mcp/`, `reference/arcade/`, or `.funplay/`.
- Never mark anything `VERIFIED` without direct evidence. Separate implementation from verification.
- Do not discard user work. A local Git baseline was created on 2026-10-11; inspect the current working tree and `PROJECT_STATE.md`. Claude commits locally at sensible checkpoints on its own judgment (user decision 2026-10-12); never push.
- Announce task ID, implementation model/effort and verification model/effort before each bundle. Confirm actual model availability; never pretend a model switch occurred.
- Before implementation, inspect the latest handoff and the previous agent's actual changes and evidence. Every final task report must state in Korean: work performed, exact completion boundary, remaining or unverified scope, changed files and evidence, overall queue progress, the next task/model, and what the user must do.
- After meaningful work: append to `docs/ai/HANDOFF_LOG.md`, update `PROJECT_STATE.md`, and clear or transfer `CURRENT_TASK.json`.
