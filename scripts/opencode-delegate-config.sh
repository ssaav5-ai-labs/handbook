#!/usr/bin/env sh
# Print a headless ("delegation") variant of an opencode.json: every permission
# rule set to "ask" becomes "deny", so `opencode run` stops and reports instead
# of waiting for a human (ADR-0038). Allow and deny rules are kept as they are.
# On the devbox the repos live in ~/work, not /workspaces, so that folder is
# allowed as an external directory too (set WORK_DIR to override).
#   scripts/opencode-delegate-config.sh opencode.json > ~/.config/opencode-delegate.json
set -eu
WORK_DIR="${WORK_DIR:-$HOME/work}"
jq --arg work "$WORK_DIR/**" '
  if .permission then
    .permission |= walk(if . == "ask" then "deny" else . end)
    | if .permission.external_directory then .permission.external_directory[$work] = "allow" else . end
  else . end' "${1:-opencode.json}"
