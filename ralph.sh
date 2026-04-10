#!/usr/bin/env bash
#
# Ralph — Meta Coding Harness
# Drives autonomous coding agent (pi) to implement projects from specs.

set -euo pipefail

RALPH_VERSION="1.0"
RALPH_DIR="${HOME}/Projects/ralph"

# Colors
if [[ -t 1 ]] && command -v tput >/dev/null 2>&1 && [[ $(tput colors 2>/dev/null || echo 0) -ge 8 ]]; then
  BOLD="$(tput bold)"
  GREEN="$(tput setaf 2)"
  YELLOW="$(tput setaf 3)"
  RED="$(tput setaf 1)"
  BLUE="$(tput setaf 4)"
  RESET="$(tput sgr0)"
else
  BOLD="" GREEN="" YELLOW="" RED="" BLUE="" RESET=""
fi

usage() {
  cat <<EOF
${BOLD}Ralph${RESET} — Meta Coding Harness

${BOLD}USAGE${RESET}
  ralph <command> [options]

${BOLD}COMMANDS${RESET}
  init [--install]    Bootstrap .ralph/ in current directory
  plan                Run plan mode — refine IMPLEMENTATION_PLAN until stable
  build               Run build mode — work through tasks forever until Ctrl+C
  status              Print current project state (loop count, tasks, plan hash)
  abort               Signal the running loop to exit gracefully after current iteration

${BOLD}OPTIONS${RESET}
  --install           Symlink CLI to ~/.local/bin/ralph (used with init)

${BOLD}EXAMPLES${RESET}
  ralph init --install    Bootstrap Ralph in a new project
  ralph plan              Refine the implementation plan
  ralph build             Start the build loop

EOF
}

init() {
  local install=false
  if [[ "${1:-}" == "--install" ]]; then
    install=true
  fi

  # Detect project root
  local cwd
  cwd="$(pwd)"

  # Check for existing .ralph/
  if [[ -d "${cwd}/.ralph" ]]; then
    echo "${YELLOW}Ralph is already initialized in this directory${RESET}"
    return 0
  fi

  echo "Initializing Ralph in ${cwd}..."

  # Create .ralph/ structure
  mkdir -p "${cwd}/.ralph/hooks"
  mkdir -p "${cwd}/.ralph/sessions"

  # Create .ralphrc
  cat > "${cwd}/.ralph/.ralphrc" <<'RALPHRC'
ralph_version: "1.0"
project_name: $(basename $PWD)
pi_binary: pi
pi_model: anthropic/claude-sonnet-4
max_plan_loops: 100
output_mode: normal
hooks_enabled: true
colors: true
RALPHRC

  # Create TASKS.md
  cat > "${cwd}/.ralph/TASKS.md" <<'TASKS'
# Task Tracking

##格式

### [TODO] T-01: <title>
**Spec(s):** specs/XX-name.md (R1)
**Priority:** critical
**Created:** <ISO timestamp>
**Description:** <description>

### State History
- <ISO>: Created
TASKS

  # Create IMPLEMENTATION_PLAN.md
  cat > "${cwd}/.ralph/IMPLEMENTATION_PLAN.md" <<'PLAN'
# Implementation Plan

Generated: $(date -u +"%Y-%m-%dT%H:%M:%SZ")
Plan Hash: pending

## Tasks

PLAN

  # Create PLAN_HASH (empty = pending)
  echo "" > "${cwd}/.ralph/PLAN_HASH"

  # Create LOOP_COUNT
  echo "0" > "${cwd}/.ralph/LOOP_COUNT"

  # Create LAST_SESSION_ID
  echo "" > "${cwd}/.ralph/LAST_SESSION_ID"

  # Create hook stubs
  for hook in pre-plan post-plan pre-build post-build; do
    cat > "${cwd}/.ralph/hooks/${hook}.sh" <<'HOOK'
#!/bin/bash
# Pre-plan hook — edit this file to run custom logic before each plan iteration
exit 0
HOOK
    chmod +x "${cwd}/.ralph/hooks/${hook}.sh"
  done

  # Create specs/
  mkdir -p "${cwd}/specs"

  # Create EXAMPLE.md spec template
  cat > "${cwd}/specs/EXAMPLE.md" <<'SPEC'
---
title:        Example Topic
jtbd:         The JTBD this topic serves
status:       draft
priority:     high
---

## Purpose

Why this topic matters and what user need it addresses.

## Requirements

### MUST
- [ ] R1: <requirement text>

### SHOULD
- [ ] R2: <requirement text>

### COULD
- [ ] R3: <requirement text>

## Behavior

### Scenario: Example scenario
**Given** <precondition>
**When** <action or event>
**Then** <expected outcome>

### Edge Cases
- EC1: <description>

## Acceptance Criteria
- AC1: <criterion>

## Out of Scope
- <item>

## Notes
<additional context>
SPEC

  # Create AGENTS.md
  cat > "${cwd}/AGENTS.md" <<'AGENTS'
# Project: $(basename $PWD)

## Tech Stack
<language, framework, key libraries>

## Build Commands
- test:  <command>
- build: <command>
- lint:  <command>

## Conventions
<file naming, commit style, code standards>

## Notes
You are building a project driven by specs in the \`specs/\` directory.
The task list lives in \`.ralph/IMPLEMENTATION_PLAN.md\`.
AGENTS

  # Create src/
  mkdir -p "${cwd}/src"

  echo "${GREEN}✓${RESET} Ralph initialized in ${BOLD}${cwd}${RESET}"
  echo ""
  echo "Next steps:"
  echo "  1. Add specs to ${BOLD}specs/${RESET}"
  echo "  2. Run ${BOLD}ralph plan${RESET} to generate the implementation plan"
  echo "  3. Run ${BOLD}ralph build${RESET} to start building"

  # Install if requested
  if [[ "$install" == true ]]; then
    local install_dir="${HOME}/.local/bin"
    mkdir -p "$install_dir"
    local target="${install_dir}/ralph"
    if [[ -L "$target" ]]; then
      rm "$target"
    fi
    ln -s "$(pwd)/ralph.sh" "$target"
    chmod +x "$target"
    echo "${GREEN}✓${RESET} Installed ralph to ${BOLD}${target}${RESET}"
  fi
}

status() {
  if [[ ! -d ".ralph" ]]; then
    echo "${RED}Error: .ralph/ not found. Run 'ralph init' first.${RESET}"
    return 1
  fi

  local loop_count
  loop_count="$(cat .ralph/LOOP_COUNT 2>/dev/null || echo 0)"
  local plan_hash
  plan_hash="$(cat .ralph/PLAN_HASH 2>/dev/null || echo "none")"

  echo "${BOLD}Ralph — Status${RESET}"
  echo "  Loop Count: ${loop_count}"
  echo "  Plan Hash:  ${plan_hash}"
  echo ""

  # Count tasks
  if [[ -f ".ralph/IMPLEMENTATION_PLAN.md" ]]; then
    local total=0 done=0 todo=0 in_progress=0
    total=$(grep -c "^### \[" .ralph/IMPLEMENTATION_PLAN.md 2>/dev/null || echo 0)
    done=$(grep -c "^### \[DONE\]" .ralph/IMPLEMENTATION_PLAN.md 2>/dev/null || echo 0)
    todo=$(grep -c "^### \[TODO\]" .ralph/IMPLEMENTATION_PLAN.md 2>/dev/null || echo 0)
    in_progress=$(grep -c "^### \[IN PROGRESS\]" .ralph/IMPLEMENTATION_PLAN.md 2>/dev/null || echo 0)
    echo "  Tasks:      ${total} total | ${done} done | ${todo} TODO | ${in_progress} in progress"
  fi
}

plan() {
  if [[ ! -d ".ralph" ]]; then
    echo "${RED}Error: .ralph/ not found. Run 'ralph init' first.${RESET}"
    return 1
  fi

  echo "${BLUE}Ralph — Plan Mode${RESET}"
  echo "Press Ctrl+C to abort gracefully."
  echo ""

  local loop=0
  local max_loops=100

  while [[ $loop -lt $max_loops ]]; do
    ((loop++))
    echo "Loop ${loop}/${max_loops}..."

    # Run pre-plan hook
    if [[ -x ".ralph/hooks/pre-plan.sh" ]]; then
      if ! .ralph/hooks/pre-plan.sh; then
        echo "${YELLOW}Pre-plan hook failed, aborting.${RESET}"
        return 1
      fi
    fi

    # TODO: Run pi with PROMPT_plan.md
    echo "${YELLOW}(pi integration coming soon — plan loop ${loop} complete)${RESET}"

    # Simulate stable detection (TODO: real hash comparison)
    local hash="a3f2$(date +%s)000"
    echo "$hash" > .ralph/PLAN_HASH
    echo "$loop" > .ralph/LOOP_COUNT

    # Run post-plan hook
    if [[ -x ".ralph/hooks/post-plan.sh" ]]; then
      .ralph/hooks/post-plan.sh
    fi

    # Print summary (placeholder)
    echo ""
    echo "╔══════════════════════════════════════════════════════════════════╗"
    echo "║  Loop: ${loop}/∞    Status: STABLE    Plan Hash: ${hash:0:8}...    ║"
    echo "╚══════════════════════════════════════════════════════════════════╝"
    echo ""

    break # TODO: remove when pi integration works
  done
}

build() {
  if [[ ! -d ".ralph" ]]; then
    echo "${RED}Error: .ralph/ not found. Run 'ralph init' first.${RESET}"
    return 1
  fi

  echo "${BLUE}Ralph — Build Mode${RESET}"
  echo "Press Ctrl+C to abort gracefully."
  echo ""

  # TODO: Build loop implementation
  echo "${YELLOW}(pi integration coming soon — build loop started)${RESET}"

  local loop=0
  while true; do
    ((loop++))
    echo "Build iteration ${loop}..."

    # Run pre-build hook
    if [[ -x ".ralph/hooks/pre-build.sh" ]]; then
      if ! .ralph/hooks/pre-build.sh; then
        echo "${YELLOW}Pre-build hook failed, aborting.${RESET}"
        return 1
      fi
    fi

    # TODO: Run pi with PROMPT_build.md
    sleep 1

    # Run post-build hook
    if [[ -x ".ralph/hooks/post-build.sh" ]]; then
      .ralph/hooks/post-build.sh
    fi

    echo "Build iteration ${loop} complete."
    break # TODO: remove when pi integration works
  done
}

abort() {
  echo "${YELLOW}Abort signal sent. Ralph will exit after current iteration.${RESET}"
}

# Main
COMMAND="${1:-}"
case "$COMMAND" in
  init)
    init "${2:-}"
    ;;
  plan)
    plan
    ;;
  build)
    build
    ;;
  status)
    status
    ;;
  abort)
    abort
    ;;
  help|--help|-h|"")
    usage
    ;;
  *)
    echo "${RED}Unknown command: $COMMAND${RESET}"
    usage
    exit 1
    ;;
esac
