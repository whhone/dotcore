# Agents

Shared coding-agent rules and skills for cross-agent, cross-machine reuse.

- Rules: [AGENTS.md](AGENTS.md)
- Skills: `skills/<name>/SKILL.md`
- Antigravity CLI status line: [agy/statusline.sh](agy/statusline.sh)

## Rules

Each machine keeps its own local rules file and references `~/.core/agents/AGENTS.md`.

- **agy** (`~/.gemini/config/AGENTS.md`, use expanded absolute path):

```markdown
@[dotcore](/home/<user>/.core/agents/AGENTS.md)

# Machine-Local Rules
...
```

- **codex** (`~/.codex/AGENTS.md`):

```markdown
# Global instructions

Before starting any task, read `~/.core/agents/AGENTS.md`
and follow its instructions.

# Machine-Local Rules
...
```

- **claude** (`~/.claude/CLAUDE.md`):

```markdown
@~/.core/agents/AGENTS.md

# Machine-Local Rules
...
```

## Skills

Symlink individual skill directories so shared and machine-local skills can coexist:

```bash
# agy (or register /home/<user>/.core/agents/skills in ~/.gemini/config/skills.json)
ln -s ~/.core/agents/skills/<name> ~/.gemini/config/skills/<name>

# codex (cross-agent standard path; ~/.codex/skills/<name> also works)
ln -s ~/.core/agents/skills/<name> ~/.agents/skills/<name>

# claude
ln -s ~/.core/agents/skills/<name> ~/.claude/skills/<name>
```

## Antigravity CLI Status Line

`agy/statusline.sh` renders a status line for `agy` (requiring `bash` and `jq`).

Point the `statusLine` command in `~/.gemini/antigravity-cli/settings.json` directly to `~/.core/agents/agy/statusline.sh` (see the [status line configuration docs](https://antigravity.google/docs/cli/statusline/#configuration) or the [raw Markdown spec](https://antigravity.google/docs/cli/statusline.md) for the JSON payload schema):

```json
{
  "statusLine": {
    "type": "command",
    "command": "~/.core/agents/agy/statusline.sh"
  }
}
```
