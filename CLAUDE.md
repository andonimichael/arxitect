# Arxitect

Arxitect is an agentic coding plugin that enforces best-practice software
design & architecture. It contains skills for auditing your code for API
design, object oriented design, and clean architecture. Additionally, it
contains implementation and code review agents.

## Project Structure

- `plugins/arxitect/` - The installable plugin. Claude Code users get only
  this folder.
  - `.claude-plugin/plugin.json` - Plugin manifest for Claude Code
  - `.cursor-plugin/plugin.json` - Lets the Grok Build (formerly Cursor)
    directory find the plugin, since it doesn't follow symlinks. xAI's plugin
    marketplace reads its version to decide when to update.
  - `README.md` - Short README for Claude Code users and Anthropic's plugin
    directory. No images or install commands for other clients.
  - `agents/` - Agent definitions (orchestrators and reviewers)
  - `hooks/` - Session lifecycle hooks (bootstrap injection)
  - `skills/` - Core skills, each in its own directory with a `SKILL.md`
- `.claude-plugin/marketplace.json` - Claude Code marketplace, points at
  `plugins/arxitect`
- `.cursor-plugin/` - Plugin manifest for Cursor, points into
  `plugins/arxitect`
- `skills`, `agents` - Symlinks into `plugins/arxitect` for Gemini and
  Codex, which read them from the repo root. Edit the real files under
  `plugins/arxitect`.
- `gemini-extension.json`, `GEMINI.md` - Gemini extension, must stay at root
- `.codex/` - Installation instructions for ChatGPT Codex
- `.cursor/` - Installation instructions for Cursor
- `scripts/` - The release script, and `build-claude-directory.sh`, which builds the
  plugin for Anthropic's plugin directory
- `tests/` - Static and dynamic tests

## Development Guidelines

This plugin is pure Markdown and shell scripts with zero runtime dependencies.

### Skills

Each skill lives in `skills/<skill-name>/SKILL.md` with YAML frontmatter
(`name`, `description`). Supporting reference files live alongside the SKILL.md.


### Agents

Orchestrator agents (`architect`, `architecture-review`) delegate to their
corresponding skills. Reviewer agents (`oo-design-reviewer`,
`clean-architecture-reviewer`, `api-design-reviewer`) are spawned by the
architecture-review orchestrator with read-only tools and persistent local
memory. Each agent loads its skill with the Skill tool, because the
directory refuses the `skills` key. `skills/architect/reviewer-memory-guide.md` is
a shared guide for what reviewers should remember across reviews. Each
reviewer skill reads it only when the agent has persistent memory. Keep
non-agent Markdown out of `agents/`: every `.md` there loads as an agent.

Subagent prompt templates (`agent-prompt.md`) live alongside their skill as
a fallback for environments that do not support named agent definitions.

### Anthropic's Plugin Directory

The directory refuses hooks, scripts, and symlinks from organizations that
aren't Verified. Additionally, the plugin tracks the repo root, so we created
a `claude-directory` branch instead of `main`. Each release builds
that branch with `scripts/build-claude-directory.sh`. Never edit `claude-directory` by hand. Every other client installs from `main`.

The directory also refuses frontmatter keys outside a list it doesn't
publish. The build script allows only keys the directory has accepted.

### Commits

Follow Chris Beams' seven rules of a great git commit message:
1. Separate subject from body with a blank line
2. Limit the subject line to 50 characters
3. Capitalize the subject line
4. Do not end the subject line with a period
5. Use the imperative mood in the subject line
6. Wrap the body at 72 characters
7. Use the body to explain what and why vs. how
