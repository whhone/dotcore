---
name: my-audit
description: >-
  Audit recent coding-agent conversations and interactions over a specified period
  (defaulting to since the last audit if within 2 weeks, otherwise the last 2 weeks),
  identify collaboration bottlenecks and token efficiency waste, and propose
  actionable improvements. Use when the user asks to audit recent work, review
  velocity, save tokens, or invokes my-audit.
---

# Agentic Interaction Audit (`my-audit`)

Analyze recent coding-agent conversations and interactions to pinpoint friction points in human-agent collaboration and propose concrete improvements (better prompts, rule updates, skills, or tool configurations). Do not inspect shell history (for example, `~/.bash_history`) or scan repositories for Git commit history.

## Privacy and Boundary Guards

- **Scope:** Limit inspection strictly to the active coding agent's conversation logs, prompt history, active instruction/rule files (for example, `AGENTS.md`, `CLAUDE.md`), and custom skills.
- **Forbidden Directories:** Never inspect, read, grep, or search sensitive or personal directories (for example, `~/.ssh/`, `~/.gnupg/`, `~/.password-store/`, personal note or mail archives, or any `secrets/` directory).

## Workflow

### 1. Determine Time Window

- If the user specifies a time window (for example, "last 3 days", "since yesterday noon"), parse it into a timestamp/range supported by the local platform.
- If the user asks for "since last audit" or omits the window, find the most recent prior `my-audit` execution in conversation history (excluding sessions that only edited the skill itself):
  - When **explicitly** asked for "since last audit", use that timestamp.
  - When **unspecified**, use that timestamp if it is less than 2 weeks ago; otherwise default to the last 2 weeks.

### 2. Review Collaboration Patterns

Read recent conversation history within the time window (excluding the current audit session) and inspect for:

1. **Prompt Clarity & Iteration Churn:** Requests that required repeated clarifications, corrections, or course reversals due to missing context or constraints.
2. **Rule & Convention Compliance:** Moments where the user repeatedly reminded or corrected the agent about style, workflow, or repository conventions that belong in instruction files.
3. **Tool Execution Friction:** Repeated tool failures, permission denials, environment/sandbox retries, or inefficient multi-step command sequences.
4. **Repetitive Workflows:** Recurring multi-step instructions across sessions that could become a reusable skill or workflow.

### 3. Analyze Token Efficiency

When logs expose token and tool-call metadata, identify the largest avoidable costs:

1. **Token Volume & Context Size:** Total uncached input, cache-read input, and output tokens, plus peak/average context size across main and delegated sessions.
2. **Cache Misses & Re-Ingestion:** Non-compaction turns where cache hits drop sharply while uncached input spikes. Group by preceding event (idle user resumption, mid-session rule/skill edits, background timer/wakeup, or slow tool call) on large contexts.
3. **Context Bloat & Compactions:** Long threads running at high context, compaction frequency, and unrelated follow-ups that would benefit from compacting or starting a fresh session.
4. **Delegation & Model Overhead:** Subagent/delegated calls defaulting to heavy models on narrow read/search/verify tasks, duplicating full system context unnecessarily, or running excessive turns.
5. **Read & Output Bloat:** Full-file reads without line ranges on large files, unredirected verbose build/test logs, and large baseline instruction/skill catalogs.

### 4. Review Existing Rules & Custom Skills

Inspect active instruction files (global, workspace, and machine-local) and custom skills (including `my-audit` itself) for:

1. **Outdated or Inaccurate Guidance:** References to removed files, invalid commands, typos, or stale layouts.
2. **Generalization & Consolidation:** Narrow, duplicated, or misplaced rules that can be merged or moved to the right scope (global vs. workspace vs. machine-local).
3. **Skill Friction:** Gaps, edge cases, or overly specific assumptions observed during the audit window.

### 5. Categorize Bottlenecks

Group findings into clear categories:

- **Context & Prompting Overhead**
- **Missing or Unclear Rules**
- **Tooling & Environment Friction**
- **Skill & Automation Opportunities**
- **Token & Context Waste**

### 6. Deliver the Report

Format the report in Markdown with these sections:

1. **Summary:** Sessions reviewed, primary topics, token breakdown (when available, including delegated share), and overall efficiency.
2. **Conversations Reviewed:** Active sessions (using the agent's native session link format when supported, otherwise session IDs), requested goals, and outcome.
3. **Identified Bottlenecks & Friction Points:** Concrete, evidence-based examples referencing specific sessions, turns, errors, cache misses, or corrections.
4. **Existing Rules & Skills Review:** Outdated, duplicated, or overly narrow rules/skills and cleanup suggestions.
5. **Actionable Proposals:** Prioritized improvements to instruction files, skills, prompt patterns, or agent settings, ordered by expected velocity and token impact.
