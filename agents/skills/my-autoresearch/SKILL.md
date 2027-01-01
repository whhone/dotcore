---
name: my-autoresearch
description: >-
  Runs an iterative autoresearch optimization loop (0. clarify objective, metric, and verification,
  1. try one focused idea, 2. verify and keep or discard, 3. reiterate) to improve any measurable
  metric across code, configs, queries, or prompts. Triggered by the /my-autoresearch slash command
  or when asked to run general autoresearch, hill-climb, or iteratively optimize a measurable target.
  Don't use when a more specific project or domain autoresearch skill already matches the request,
  or for one-off tasks without a measurable metric.
---

# General Autoresearch Loop (`/my-autoresearch`)

Use this skill to optimize any measurable target through a disciplined, closed-loop workflow inspired by [karpathy/autoresearch](https://github.com/karpathy/autoresearch):

`0. Define Objective & Verification -> 1. Try an Idea -> 2. Verify (Keep or Discard) -> 3. Reiterate`

> [!TIP]
> If the user asks for an extended, unattended multi-iteration session and has not invoked `/goal`, briefly mention during Step 0 that `/goal` pairs well with `/my-autoresearch`.

## Workspace & Hygiene Invariants (Mandatory)

1. **Clean Working Tree First**: Before running baseline or editing files, check VCS status (`git status --porcelain`, `hg status --pager=never -y`, or `jj status`). If uncommitted changes exist, stop and ask the user how to proceed, because `Discard` reverts working-tree edits back to the last good state.
2. **Zero Scratch Files in the Repository**: Store all run logs (`results.tsv`, `research_notebook.md`, temporary commit descriptions, and patch snapshots) in `<appDataDir>/brain/<conversation-id>/scratch/autoresearch/<run_tag>/` (falling back to `~/.cache/autoresearch/<run_tag>/` if outside a brain-enabled harness). Never create tracking or scratch files inside the repository.
3. **No Reward Hacking**: Never improve a metric by weakening or deleting tests, shrinking benchmark inputs, hardcoding evaluation cases, removing required functionality, or mutating the evaluation script after baseline is locked.

## Workflow

### Step 0: Define Objective, Metric, and Verification (Clarify First)

Inspect the prompt and codebase first to infer concrete defaults, then **clarify any missing or ambiguous parameters with the user before starting the loop** (use `ask_question` with `(Recommended)` first options when structured choices help, or ask concisely in plain text, then end your turn to wait for confirmation):

1. **Objective & Primary Metric**:
   - Exact numeric metric name, unit, optimization direction (`minimize` vs. `maximize`), and optional target goal.
2. **Verification Contract (Two Gates)**:
   - **Metric Command**: Exact deterministic command to build/run and extract the primary metric (plus aggregation strategy such as median of 3 runs when timing or memory jitter is present).
   - **Correctness & Guardrail Gates**: Exact test suite, output-parity check, lint check, or secondary metric bound (for example, keeping latency or accuracy within a fixed threshold of baseline) that every candidate must pass.
3. **Editable Scope & Stopping Condition**:
   - Which files or directories are in-scope to modify (keeping benchmarks and test assertions read-only).
   - Iteration budget or stopping rule (default if unspecified: `5` iterations, keeping sessions bounded to `5` to `8` iterations to avoid context bloat; stop early if the target threshold is met or `3` consecutive iterations fail to improve, and hand off `<run_dir>/results.tsv` to a fresh conversation for additional rounds or post-loop validation).

Once the user confirms the contract, establish **Baseline (`iter=0`)**:

1. **Check In-Flight Work**:
   - Check recent branches or open changes when applicable so the hypothesis backlog avoids duplicating work already in progress.
2. **Select Checkpoint Mode**:
   - **Stacked-Commit Mode** (`git`, `hg`, or `jj`): Each `KEEP` creates a local child commit on top of the previous winning commit.
   - **Patch-Snapshot Mode** (non-VCS directories): Save full copies of in-scope files to `<run_dir>/best_files/`, keeping the working tree at the latest winning state.
3. **Measure Baseline**: Execute both the Metric Command and the Correctness Gate on the unmodified code. Verify the metric parses reliably and all gates pass before changing anything.
4. **Initialize Tracking Files** in `<run_dir>`:
   - `results.tsv` with header `iter\ttimestamp\tcheckpoint\tmetric\tdelta_vs_best\tstatus\tsummary` and row `0` (`BASELINE`).
   - `research_notebook.md` recording the Step 0 contract, baseline measurements, hotspot/profiling observations, and an initial ranked backlog of 3 to 8 concrete ideas.

### Step 1: Try an Idea (`Hypothesize & Edit`)

1. **Inspect History**: Read `<run_dir>/results.tsv` and `<run_dir>/research_notebook.md` so you build on prior signal and never repeat a discarded idea.
2. **Diagnose One Bottleneck**: Examine profiling data, AST/code structure, symbol sizes, or failure traces to form **one focused, single-mechanism hypothesis**. Changing multiple unrelated things at once hides which edit caused the gain or regression.
3. **Log Before Editing**: Append the iteration number, hypothesis, expected mechanism, and target files to `<run_dir>/research_notebook.md`.
4. **Apply Minimal Diff**: Edit only the in-scope files required for this single hypothesis:
   - Before adding a new setting, hook, or cache layer, search in-scope configs for existing packages or hooks managing the same resource so kept changes integrate with rather than duplicate existing mechanisms.
   - Preserve file history (`git mv`, `hg mv`) when moving or renaming files.
   - In literate Org Babel repositories, edit the `.org` source file and batch-tangle it rather than editing generated targets directly.

### Step 2: Verify It (`Keep` or `Discard`)

1. **Run Metric Command**:
   - Measure the candidate metric using the exact command from Step 0 (redirecting verbose build/benchmark logs to `<run_dir>/last_run.log` and reading only the parsed metric and failure tail so raw logs do not bloat context).
   - If compilation or execution crashes due to a minor typo or missing import, attempt at most **2 quick fixes** and re-run. If still broken, record `CRASH` and execute **Branch B (Discard)**.
2. **Check Improvement & Simplicity**:
   - Compare the candidate against the **current best metric** (requiring improvement beyond run-to-run noise on non-deterministic benchmarks).
   - Apply the **Simplicity Check**: If a tiny, borderline improvement requires disproportionately complex or brittle code, treat it as non-improving (`DISCARD`).
3. **Run Correctness & Guardrail Gates** (only when the metric improved):
   - Execute all required tests and guardrails from Step 0.
   - If a gate fails and cannot be fixed cleanly in **1 attempt** (followed by re-running the Metric Command to confirm the win still holds), record `TEST_FAIL` and execute **Branch B (Discard)**.
4. **Branch A: Good (`KEEP`)**:
   - **Stacked-Commit Mode**: Create a child commit on top of the previous winning commit containing only the minimal in-scope files (`git commit` using Conventional Commits, `hg commit -l <run_dir>/.commit_msg.tmp`, or `jj commit`), noting `before -> after` (`delta`) and verification targets in the commit body.
   - **Patch-Snapshot Mode**: Update `<run_dir>/best_files/`.
   - Append a `KEEP` row to `<run_dir>/results.tsv`, update the current best metric, and document *why* the change succeeded in `<run_dir>/research_notebook.md`.
5. **Branch B: Bad (`DISCARD`, `CRASH`, or `TEST_FAIL`)**:
   - **Stacked-Commit Mode**: Revert all tracked edits (`git checkout -- .`, `hg revert --all --no-backup --pager=never -y`, or `jj restore`) and remove only untracked files created during this iteration so VCS status is clean on the latest `KEEP` (or `BASELINE`) commit. Never prune or drop existing commits.
   - **Patch-Snapshot Mode**: Restore `<run_dir>/best_files/`.
   - Verify the workspace matches the last good checkpoint, append the `DISCARD` / `CRASH` / `TEST_FAIL` row to `<run_dir>/results.tsv`, and record what failed and why in `<run_dir>/research_notebook.md` so subsequent iterations learn from the negative result.

### Step 3: Reiterate (`Continue or Wrap Up`)

1. **Check Stopping Conditions & Early ROI Gate**:
   - Stop if the target metric threshold is met, the max iteration budget is reached, `K` consecutive iterations fail to improve without new diagnostic leads, or high-signal ideas are exhausted.
   - **Early ROI Check**: After Iteration 3, if cumulative gain is negligible (`< 0.5%` or within noise) and profiling reveals no clear high-leverage bottleneck within the editable scope, stop early and report low ROI rather than exhausting a large iteration budget.
2. **Compact Context & Phase Isolation**: Every 5 iterations, condense older iteration logs in `<run_dir>/research_notebook.md` into a brief `Key Learnings & Dead Ends` section to keep context sharp. When transitioning from exploration to post-loop refactoring or multi-commit validation (or when context exceeds ~250K tokens), run `/compact` or hand off `<run_dir>/results.tsv` to a clean subagent/fresh session rather than accumulating >300K turns in one thread.
3. **Advance or Curate & Report**:
   - **Continue**: Loop directly back to **Step 1** on top of the current best state without pausing for user input between iterations.
   - **Curate Stack & Wrap Up**: When stopping with multiple kept commits in Stacked-Commit Mode:
     1. **Consolidate & Rank Stack**: Check whether kept commits touch overlapping files or the same subsystem, fold same-theme micro-commits into cohesive disjoint-file commits when clean, and reorder independent commits **best-first** (largest metric improvement and lowest risk closest to the base commit), re-running the verification gate on the final stack head.
     2. **Final Report**: Verify the workspace sits cleanly on the final best state, then present:
        - `BASELINE` vs. final best metric (`absolute delta` and `% improvement`).
        - Ranked table of kept commits (`Commit | Metric Delta | Files | Trade-offs / Risk`) alongside notable discarded hypotheses.
        - Clickable `file://` links to `results.tsv` and `research_notebook.md` in `<run_dir>`.
        - Never push or submit changes to a remote automatically.
