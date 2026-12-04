---
name: install-skill
description: "Install a Claude Code .skill file into dotfiles-private or personal-agent-skills. Usage: /install-skill <path-to-file.skill>"
allowed-tools: Bash(mkdir:*), Bash(unzip:*), Read, Write
---

Install a `.skill` file into a dotfiles-managed skills location so it becomes available globally in Claude Code.

## Target directories

- **private**: `~/workspace/github.com/YosukeIida/dotfiles-private/agents/skills/` — for personal/sensitive skills
- **public**: `~/workspace/github.com/YosukeIida/personal-agent-skills/` — for shareable skills (root-level `<skill>/SKILL.md` layout)

## Steps

1. Determine the skill name from the filename (strip `.skill` extension)
2. **Ask the user whether to install into private (dotfiles-private) or public (personal-agent-skills)** before proceeding
3. If the file is in `~/Downloads/`, warn the user that macOS may block terminal access and ask them to move it to `~/Desktop/` or `~/workspace/` first
4. If `<target>/<skill-name>/` already exists, ask the user before overwriting it
5. List the archive with `unzip -Z1 <file>` and extract all of it, so `references/`, `scripts/` and other bundled files come along:
   - every entry starts with `<skill-name>/`: `unzip -o <file> -d <target>`
   - entries sit at the archive root: `mkdir -p <target>/<skill-name>` then `unzip -o <file> -d <target>/<skill-name>`
6. Verify `<target>/<skill-name>/SKILL.md` exists
7. Report the installed path

## Notes

- If the user doesn't provide a path, ask for it
- If `~/Downloads/` access fails with "Operation not permitted", instruct the user to move the file to `~/Desktop/` or `~/workspace/` (macOS privacy restriction)
