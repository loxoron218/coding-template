# Coding Template

A modern project template for building applications with pi AI assistance.

## Quick Start

Download and initialize the template:

```bash
curl -L https://raw.githubusercontent.com/loxoron218/coding-template/refs/heads/main/start.sh -o start.sh && chmod +x start.sh && ./start.sh
```

This script will:

- Clone the template repository
- Move pi configuration to your home directory
- Initialize a Rust project
- Install the lean pi extensions user-wide

## Features

- **pi Integration**: Pre-configured AI coding assistant with lean token-efficient extensions (see `my-lean-pi-setup`)
- **REA reverse engineering** (`rea-agents@latest` local MCP `rea`): inspect binaries, apps, and runtime behavior with evidence, via `pi/mcp.json`
- **Ponytail** (`@dietrichgebert/ponytail@latest`, default `full`): always-on lazy-senior-dev ruleset (`/ponytail lite|full|ultra|off`, `/ponytail-review`, `/ponytail-audit`, `/ponytail-gain`, `/ponytail-debt`). The template `AGENTS.md` carries the same spirit project-side.
- **Rust Tooling**: Pre-configured clippy, rustfmt, and lints for code quality and formatting
- **Slash Commands** (`pi/prompts/`):
  - `uncommitted-review`: General code quality review with focus on maintainability
  - `benchmaxx*`: Iterative Rust benchmarking prompts (pass focus after the command, e.g. `/benchmaxx the dynamic range scanning code`)
- **Active Development Skills** (`pi/skills/`):
  - `m10-performance`: Systematic performance optimization techniques
  - `sql-optimization-patterns`: Database query optimization strategies
- **Inactive Skills** (`docs/unused-skills/`): code-review-excellence, frontend-design, gtk-ui-ux-engineer, karpathy-guidelines, performance-optimization, rust-best-practices, senior-rust-practices, skill-creator

## Documentation

Additional documentation is available in the `docs/` directory:

- **AGENTS.md**: Agent configuration plus style, error handling, concurrency, tracing, and testing conventions
- **docs/templates/AGENTS.md**: Agent configuration templates
- **docs/templates/CLAUDE.md**: Claude AI integration templates
- **docs/unused-skills/**: Skills that are available but not currently active

## Configuration Files

### pi Configuration (`pi/`)

`start.sh` copies project `pi/` into your home directory (`~/.pi/agent/`) and removes the project copy (prompts/skills follow the template; `settings.json`/`mcp.json` are only installed when missing, so re-running keeps your favorites, scoped models, and extra MCP servers):

- MCP server connections (`pi/mcp.json`): `rea` (`npx -y rea-agents@latest mcp`) for reverse engineering
- Prompt templates (`pi/prompts/`) and skills (`pi/skills/`)
- Extensions from `pi/settings.json` (lean set from `my-lean-pi-setup` plus `@dietrichgebert/ponytail@latest`)

### Zed Integration (`zed/`, `.zed/`)

`start.sh` copies the versioned `zed/` sources into every new project and installs the user-wide pieces (same never-overwrite policy as pi `settings.json`/`mcp.json`):

- Project-local `.zed/tasks.json` (always refreshed, verbatim copy): `pi` (interactive bash with `ZED_PI_AUTOSTART=1`) and `linter` (runs the script by its absolute path).
- `zed/cargo-all-subfolders.sh` (always refreshed, verbatim copy): runs `cargo upgrade && cargo update && cargo collate && cargo clippy --all-targets --all-features && cargo fmt --all` in every `Cargo.toml` dir (maxdepth 3, excluding `target/`).
- `~/.config/zed/tasks.json` / `~/.config/zed/keymap.json` / `~/.config/zed/cargo-all-subfolders.sh` (only when missing): global tasks plus `ctrl-t` (new center terminal), `ctrl-shift-t` (spawn `pi`), `ctrl-shift-v` (spawn `linter`). Existing files are kept, so customized bindings, extra tasks, or a customized script are never wiped.

### Rust Tooling

The template includes pre-configured Rust development tools:

- **clippy.toml**: Configures the Rust linter with sensible defaults:
  - Enforces consistent formatting for format arguments
  - Limits excessive nesting to 3 levels
  - Restricts absolute paths to 1 segment

- **rustfmt.toml**: Configures the Rust code formatter:
  - Organizes imports with `One` granularity
  - Uses 2024 style edition
  - Enables unstable features

- **lints.toml**: Configures project-wide lints for additional code quality rules
- **cargo-edit** (`cargo upgrade --incompatible && cargo update`): upgrades `Cargo.toml` reqs to latest, including breaking majors

## Project Structure

```
.
├── .zed/tasks.json                                   # project-local Zed tasks: pi + linter (refreshed by start.sh)
├── zed/                                              # versioned Zed sources (copied to new projects by start.sh)
│   ├── tasks.json                                    # canonical tasks (also installed to ~/.config/zed when missing)
│   ├── keymap.json                                   # ctrl-t / ctrl-shift-t / ctrl-shift-v (installed when missing)
│   └── cargo-all-subfolders.sh                       # multi-workspace linter (also installed to ~/.config/zed when missing)
├── pi/                                               # pi AI assistant configuration (copied to ~/.pi/agent by start.sh)
│   ├── prompts/                                      # Slash command implementations
│   │   ├── benchmaxx*.md                             # Iterative Rust benchmarking prompts
│   │   └── uncommitted-review.md                     # General code quality review
│   ├── skills/                                       # Active development skills
│   │   ├── m10-performance/                          # Performance optimization skill
│   │   │   ├── patterns/
│   │   │   │   └── optimization-guide.md
│   │   │   └── SKILL.md
│   │   └── sql-optimization-patterns/
│   │       └── SKILL.md                              # SQL query optimization
│   ├── settings.json                                 # pi extensions
│   └── mcp.json                                      # MCP servers (rea)
├── AGENTS.md                                         # Agent configuration, coding standards and conventions
├── clippy.toml                                       # Rust linter configuration
├── docs/                                             # Documentation
│   ├── resources/                                    # Coding references
│   │   ├── rust-performance-optimization.md          # Rust performance optimization guide
│   │   └── writing-a-good-claude.md                  # Guide on how to write AGENTS.md file
│   ├── templates/                                    # Template documentation
│   │   ├── AGENTS.md                                 # Agent configuration templates
│   │   └── CLAUDE.md                                 # Claude AI integration templates
│   └── unused-skills/                                # Inactive/skipped skills
│       ├── code-review-excellence/
│       ├── frontend-design/
│       ├── gtk-ui-ux-engineer/
│       ├── karpathy-guidelines/
│       ├── performance-optimization/
│       ├── rust-best-practices/
│       ├── senior-rust-practices/
│       └── skill-creator/
├── LICENSE                                           # Project license
├── lints.toml                                        # Rust lints configuration
├── README.md                                         # This file
├── rustfmt.toml                                      # Rust formatter configuration
├── start.sh                                          # Setup script
```

## License

See the [LICENSE](LICENSE) file for details.
