# Ralph — Meta Coding Harness

Ralph is a **meta coding harness** — a structured while-loop that drives an autonomous coding agent (pi) to implement projects from specs. Ralph itself is not the project being built; it is the instrument that builds other projects.

## Quick Start

```bash
# Install Ralph (from ralph project directory)
ralph init --install

# In a new project:
cd ~/Projects/my-project
ralph init --install

# Add specs to specs/ directory
# Then run:
ralph plan    # Refine implementation plan until stable
ralph build   # Work through tasks forever
```

## Commands

| Command | Description |
|---------|-------------|
| `ralph init [--install]` | Bootstrap `.ralph/` in current directory |
| `ralph plan` | Run plan mode — refine IMPLEMENTATION_PLAN until stable |
| `ralph build` | Run build mode — work through tasks forever until Ctrl+C |
| `ralph status` | Print current project state (loop count, tasks, plan hash) |
| `ralph abort` | Signal the running loop to exit gracefully after current iteration |

## How It Works

Ralph has two modes:

**Plan Mode** — Reads specs and existing code, generates tasks in `IMPLEMENTATION_PLAN.md`. Loops until the plan stops changing (stable hash).

**Build Mode** — Picks the highest-priority `TODO` task, runs pi to execute it with TDD (write test first, make it pass, mark done). Loops until Ctrl+C.

## Project Structure

```
.ralph/
├── IMPLEMENTATION_PLAN.md    # Current task list
├── TASKS.md                  # Detailed task tracking
├── PLAN_HASH                 # SHA256 of last stable plan
├── LOOP_COUNT                # Current loop iteration
├── LAST_SESSION_ID           # pi session ID of last iteration
├── .ralphrc                  # Project-specific config
├── hooks/
│   ├── pre-plan.sh
│   ├── post-plan.sh
│   ├── pre-build.sh
│   └── post-build.sh
└── sessions/                # pi session logs

specs/
├── 01-name.md               # Priority-ordered spec files
└── 02-name.md

src/                         # Your source code
```

## Spec Format

See `templates/EXAMPLE.md` for the spec template. Each spec contains:
- YAML frontmatter (title, jtbd, status, priority)
- MUST/SHOULD/COULD requirements (checkboxes for traceability)
- Gherkin-style scenarios
- Edge cases and acceptance criteria
