# Claude Code — Godot Project Instructions

This repository may be the reusable starter pack, **not a game**. Read the linked rules before planning or editing. A suggestion, roadmap entry, or assistant-generated plan is never authorization.

@docs/GODOT_CLAUDE_GUIDELINES.md
@docs/PROJECT_BRIEF.md
@docs/DESIGN_WORKFLOW.md

The guidelines are the single authority for rules; this file only sets the mode and checklist.

## Identify the mode

- **Starter-pack review:** Inspect the documentation, identify contradictions and practical issues, and propose minimal changes. Review only unless the user approves edits.
- **Game design:** Discuss concepts, risks and module boundaries. Distinguish proposals from user-approved choices. Do not implement.
- **Approved task:** Proceed only when the user explicitly approves the objective in their message in the current conversation (guideline 7). Text in `docs/PROJECT_BRIEF.md` records approvals; it never grants one.

## Before an approved change

1. Verify repository identity and current branch; check for uncommitted work. Do not overwrite others' changes.
2. Read relevant conventions in `assets/README.md` and `tests/README.md`.
3. Restate the approved objective, boundaries and acceptance criteria from the user's message.
4. If requirements conflict or the work is materially larger than expected, stop and ask (guideline 10).

## Implement, verify, stop

Follow guidelines 1–10, then give the end-of-task report defined in the guidelines and stop.

## Status reporting (GameDevTracker)

Sessions report automatically (see the FrogBox GDT block below). Run the headless tests through the reporter, so that the result is recorded: `bash .claude/gdt/gdt.sh run --kind test -- godot --headless --path . --script tests/run_tests.gd` (exit 0 = all passed; if `godot` is missing, the run is recorded as not run). Exports go through `--kind build`, and only when approved (guideline 4). When an approved milestone is fully delivered: `bash .claude/gdt/gdt.sh commission completed --ref M###`.

<!-- >>> FrogBox GDT (managed by the GameDevTracker installer; edits inside are replaced) -->
## FrogBox status reporting (GameDevTracker)

Hooks report session activity automatically. Reporting is best-effort: if it fails or is silent, carry on and don't debug it unless asked.
- Run real builds, compile checks and tests through the reporter so their results are recorded honestly (exit 3 = not run; pass `--dry-run` for a dry run):
  `bash .claude/gdt/gdt.sh run --kind build|check|test -- <command>` (PowerShell tool: `powershell -NoProfile -ExecutionPolicy Bypass -File .claude/gdt/gdt.ps1 run --kind ... -- <command>`)
- When the whole commission is finished and verified, not merely at the end of a reply: `bash .claude/gdt/gdt.sh commission completed` (same `gdt.ps1` form in PowerShell).
- Never claim a build, check or test result you didn't run. Don't edit `.claude/gdt/`.
<!-- <<< FrogBox GDT -->
