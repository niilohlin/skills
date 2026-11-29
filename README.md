# skills

My agent skills (Claude Code, Codex, T3 Code, ...).

## Install on a machine

```sh
git clone git@github.com:niilohlin/skills.git ~/skills && ~/skills/install.sh
```

Re-run `install.sh` after adding a skill. Updates are just `git pull` (symlinks).
`install.sh --fleet` pushes to every machine now: it pulls and installs here, then
over ssh on the other fleet machines (`mac`, `omarchy`, `dellbox`, see
`manage-fleet/SKILL.md`).

Each skill is linked into every harness, and links to skills that were removed are pruned:

| Harness | Skills | Global instructions (`CLAUDE.md`) |
|---|---|---|
| Claude Code | `~/.claude/skills` | `~/.claude/CLAUDE.md` |
| Codex | `~/.agents/skills` | `~/.codex/AGENTS.md` |
| Antigravity (app and CLI) | `~/.gemini/config/skills` | `~/.gemini/GEMINI.md` |

`install.sh` also links `hooks/` (the comment stripper, check it with
`hooks/test-strip.sh`) into `~/.claude`. The hooks are Claude Code only. A SessionStart hook
in each machine's `~/.claude/settings.json` pulls this repo, so edits pushed from
one machine reach the others on their next session.

## Add a skill

Create `<name>/SKILL.md`:

```markdown
---
name: <name>
description: What it does and when to use it.
---

Instructions.
```
