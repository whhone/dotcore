# Shared Global Rules

Cross-agent, cross-machine guidelines included from each agent's local global rules file. Keep this file free of machine-specific paths, private hosts, or credentials.

## Writing Style

- **No Em-Dashes:** Avoid em dashes (`—`); use parentheses `( )` or commas `,`.
- **No Markdown Horizontal Rules:** Avoid `---` separators in project Markdown files (chat responses may use them).

## Coding

- **Start Simple:** Use the simplest plain construct (e.g., plain functions/classes over registries, metaclasses, or speculative wrappers). Check whether an existing low-usage API can be migrated before adding a new flag or surface.
- **Fail Fast & Keep Control Flow Flat:** Prefer narrow, explicit types over untyped catch-alls. Fail loudly on invalid external inputs instead of silently returning empty defaults, and normalize then validate in a single pass instead of duplicating checks.
- **Never Edit Generated Files:** Edit the source of truth (e.g., `.org` files, schemas) and regenerate rather than modifying tangled or codegen outputs directly.

## Planning

- **One Small Step at a Time:** For multi-phase work, summarize the roadmap briefly, write the detailed plan only for the smallest useful first step, and ask before going further.
- **Highlight Unplanned Production Changes:** If an approved plan turns out to need unlisted production-code changes (e.g., a refactor for a test seam), proceed without asking, but call them out prominently in the final summary with the reason and alternatives.
- **Prefer Root-Cause Fixes over New Rules:** When adjusting agent behavior, prefer in order: (1) fix existing code or architecture so agents follow the right pattern directly, (2) add linting, checking, or testing so violations fail fast, (3) add or update `AGENTS.md` or `SKILL.md` rules only when (1) and (2) are impractical (preferring to generalize an existing rule over adding a narrow one).

## Version Control

- **Use Conventional Commits:** Follow the Conventional Commits specification for commit messages.
- **Scope Changes Cleanly:** Keep diffs minimal and focused on the requested change. Ask before bundling unrelated work (refactors, migrations, benchmarks). When moving, replacing, or broadening a feature, clean up dead code and rename identifiers whose scope changed (or propose it as a follow-up commit).
- **Keep Docs Up to Date:** Update affected `AGENTS.md`, `README.md`, or `README.org` entries when changing documented architecture, routes, commands, or layout.
- **Keep File History:** Preserve history when moving or copying files (e.g., `git mv`, `hg mv`, `hg cp`, or `hg cp --after --at-rev . ${before} ${after}` where supported).

## Tooling & Token Efficiency

- **Targeted Discovery & Reads:** List or search directories instead of guessing unknown filenames. Read line ranges for files over ~300 lines. Never read compiled binaries.
