---
title:        Ralph CLI Core
jtbd:         Enable pi agent to drive Ralph workflow
status:       active
priority:     critical
---

## Purpose

Build the core Ralph CLI (`ralph.sh`) as a bash script that implements the init, plan, build, status, and abort commands.

## Requirements

### MUST
- [ ] R1: `ralph init` creates `.ralph/` directory with all subdirectories and files
- [ ] R2: `ralph init --install` symlinks `ralph.sh` to `~/.local/bin/ralph`
- [ ] R3: `ralph status` prints loop count, plan hash, and task counts
- [ ] R4: `ralph abort` prints abort message (stub for signal handling)
- [ ] R5: Help text shown when no command or `--help` given

### SHOULD
- [ ] R6: `ralph init` detects and refuses if `.ralph/` already exists
- [ ] R7: Color output when terminal supports it (tput check)
- [ ] R8: All commands return appropriate exit codes

## Behavior

### Scenario: Initialize new project
**Given** a directory without `.ralph/`
**When** user runs `ralph init`
**Then** `.ralph/` is created with all subdirectories and files

### Scenario: Initialize with install
**Given** `ralph.sh` exists at `~/Projects/ralph/ralph.sh`
**When** user runs `ralph init --install`
**Then** `.ralph/` is created AND `~/.local/bin/ralph` symlinks to `ralph.sh`

### Scenario: Re-initialize existing project
**Given** a directory with `.ralph/`
**When** user runs `ralph init`
**Then** error message shown, no changes made

## Acceptance Criteria
- AC1: Running `ralph init` in an empty directory creates `.ralph/hooks/`, `.ralph/sessions/`, `.ralph/.ralphrc`, `.ralph/PLAN_HASH`, `.ralph/LOOP_COUNT`, `.ralph/LAST_SESSION_ID`, `specs/`, `src/`, `AGENTS.md`
- AC2: Running `ralph init --install` creates working `~/.local/bin/ralph` symlink
- AC3: `ralph status` shows loop count, plan hash, and task counts
- AC4: `ralph --help` shows usage text

## Out of Scope
- pi integration (coming in separate spec)
- Plan hash computation (stub for now)
- Build loop iteration (stub for now)
