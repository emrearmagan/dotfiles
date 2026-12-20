#!/usr/bin/env bash

# Sync config/agents to every agent: MCP servers and subagents.
#
# Usage:
#   ./setup --tag agents

source "$REPO_ROOT/setup.d/agents/mcp.sh"
source "$REPO_ROOT/setup.d/agents/subagents.sh"
