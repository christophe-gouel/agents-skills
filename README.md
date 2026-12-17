# Agent skills for GAMS

Agent skills for working with [GAMS](https://www.gams.com/) models and data. They follow the open agent skills format (a folder with a `SKILL.md` file) and work with Claude Code, Codex, OpenCode, Cursor, and other compatible coding agents.

| Skill                                         | Description                                                                                                                                                                                |
| ---                                           | ---                                                                                                                                                                                        |
| [`run-gams`](run-gams/SKILL.md)               | Run GAMS models (`.gms`) and diagnose the run: compilation, execution, solver, and model-status failures.                                                                                  |
| [`read-gdx-with-r`](read-gdx-with-r/SKILL.md) | Inspect and query GAMS Data Exchange (`.gdx`) files in R using `gamstransfer`: symbol inventories, record previews, filters, aggregates, and stacking records from several scenario files. |

## Installation

Install the skills with the [`skills`](https://github.com/vercel-labs/skills) CLI. It requires Node.js and runs through `npx`, with no separate installation.

Install interactively (the CLI detects your agents and asks which skills to install and where):

```bash
npx skills add christophe-gouel/agents-skills
```

List the available skills without installing:

```bash
npx skills add christophe-gouel/agents-skills --list
```

Install a specific skill:

```bash
npx skills add christophe-gouel/agents-skills --skill run-gams
```

Install all skills globally (user-level instead of project-level) for a given agent, without prompts:

```bash
npx skills add christophe-gouel/agents-skills --skill '*' -g -a claude-code -y
```

Useful options:

| Option                      | Description                                                       |
| ---                         | ---                                                               |
| `-g`, `--global`            | Install to the user directory instead of the current project      |
| `-a`, `--agent <agents...>` | Target specific agents (e.g., `claude-code`, `codex`, `opencode`) |
| `-s`, `--skill <skills...>` | Install specific skills by name                                   |
| `-l`, `--list`              | List available skills without installing                          |
| `-y`, `--yes`               | Skip confirmation prompts                                         |

To manage installed skills:

```bash
npx skills list    # List installed skills
npx skills check   # Check for updates
npx skills update  # Update installed skills
npx skills remove  # Remove installed skills
```

See the [`skills` documentation](https://github.com/vercel-labs/skills) for all options and supported agents.

## Requirements

- `run-gams`: GAMS on the `PATH`, plus `bash`, `awk`, `sed`, and [`rg`](https://github.com/BurntSushi/ripgrep). On Windows, use Git Bash.
- `read-gdx-with-r`: R with the [`gamstransfer`](https://github.com/GAMS-dev/transfer-r) package. `gdxdump` (shipped with GAMS) is used for quick record counts.
