---
name: my-commit
description: >-
  Stage and commit changes in semantic groups with concise Conventional Commit messages.
  Use when the user asks to commit, organize commits, or clean up a branch before pushing.
---

# Semantic Commit Workflow (`my-commit`)

1. **Inspect working tree:** Check `git status`, `git diff`, and `git diff --cached` before staging.
2. **Stage explicitly, never blindly:** Do not run `git add .` or `git add -A`. Stage explicit file paths by purpose; if one file mixes unrelated changes, split hunks (`git add -p` or `git apply --cached`).
3. **Group into focused, reviewable commits:**
   - Preferred order: `feat` / `fix` -> `test` -> `docs` -> `refactor` -> `chore` (move a prerequisite `refactor` before `feat`/`fix` if it simplifies the diff).
   - Keep each commit small and self-contained. Leave unrelated or untracked scratch files unstaged and mention them.
4. **Write concise Conventional Commit messages:** Use `<type>(<scope>): <summary>` matching the staged diff (omit `<scope>` when broad).
5. **Handle signing safely:** If commit signing is enabled and would block on interactive pinentry, do not hang; print the exact staging and `git commit` commands for the user instead.
6. **Verify:** Run `git status` and `git log -n <count> --stat` after committing.
