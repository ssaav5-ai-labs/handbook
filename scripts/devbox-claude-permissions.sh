#!/usr/bin/env bash
# Merge the devbox agent's Claude Code permission rules into ~/.claude/settings.json.
# Run it yourself, as the `agent` user on the devbox; the agent never edits its own
# permissions. Existing settings and rules are kept: each list becomes the union.
#
# These rules cut approval prompts, nothing more. Claude Code matches command text,
# so `bash -c` or a full path gets round a rule; the boundaries are the read-only
# RBAC kubeconfig and the fine-grained token's scopes
# (docs/domains/workstation/howto-devbox-agent-user.md, step 10).
set -euo pipefail

mkdir -p "$HOME/.claude"
python3 - <<'PY'
import json
import pathlib

RULES = {
    # Reads: cluster state and logs, GitHub status, text tools, scratch in /tmp/agent.
    "allow": [
        "Bash(kubectl get *)", "Bash(kubectl describe *)", "Bash(kubectl logs *)",
        "Bash(kubectl wait *)", "Bash(kubectl top *)", "Bash(kubectl events *)",
        "Bash(kubectl auth can-i *)", "Bash(kubectl rollout status *)",
        "Bash(kubectl api-resources *)", "Bash(kubectl explain *)", "Bash(kubectl version *)",
        "Bash(gh pr list *)", "Bash(gh pr view *)", "Bash(gh pr checks *)", "Bash(gh pr diff *)",
        "Bash(gh run list *)", "Bash(gh run view *)", "Bash(gh issue list *)",
        "Bash(gh issue view *)", "Bash(gh repo view *)",
        "Bash(git fetch *)", "Bash(git pull *)",
        "Bash(jq *)", "Bash(sort *)", "Bash(uniq *)", "Bash(sed -n *)", "Bash(cut *)",
        "Bash(tr *)", "Bash(tee /tmp/agent/*)", "Bash(sleep *)", "Bash(date *)",
        "Bash(mkdir -p /tmp/agent*)",
        # Round 2 (2026-12-14, after gd2b's re-run): reads the session kept asking for.
        # gh api GETs only: every flag that makes it write is denied below.
        "Bash(gh api *)",
        # Following a job's log in chunks under the session's timeout.
        "Bash(timeout * kubectl logs *)", "Bash(timeout * kubectl wait *)",
        "Bash(timeout * kubectl get *)",
        "Bash(wc *)", "Bash(head *)", "Bash(tail *)",
        "Read(//tmp/agent/**)", "Edit(//tmp/agent/**)", "Write(//tmp/agent/**)",
        # Cross-model review (ADR-0046, playbook 17): the script posts one advisory
        # PR comment; it refuses private repos. Only this exact path is allowed.
        "Bash(~/work/handbook/scripts/review/review-pr *)",
    ],
    # Anything that leaves the devbox, deletes, or can run arbitrary commands.
    "ask": [
        "Bash(gh pr create *)", "Bash(gh pr merge *)",
        "Bash(gh pr close *)", "Bash(gh pr comment *)", "Bash(gh pr review *)",
        "Bash(gh issue create *)", "Bash(git push *)", "Bash(git commit *)",
        "Bash(rm *)", "Bash(curl *)", "Bash(awk *)",
        "Bash(git -C * push *)", "Bash(git -C * commit *)", "Bash(python3 *)",
    ],
    # The agent's own credentials, Secrets, and kubectl writes (RBAC refuses the
    # writes anyway; denying them turns a pointless prompt into an instant no).
    "deny": [
        "Read(~/.agent-env)", "Read(~/.kube/**)", "Read(~/.config/gh/**)", "Read(~/.ssh/**)",
        "Bash(env)", "Bash(printenv *)", "Bash(gh auth token *)", "Bash(kubectl config *)",
        "Bash(kubectl get secret *)", "Bash(kubectl get secrets *)",
        "Bash(kubectl describe secret *)",
        "Bash(kubectl create *)", "Bash(kubectl apply *)", "Bash(kubectl delete *)",
        "Bash(kubectl patch *)", "Bash(kubectl edit *)", "Bash(kubectl replace *)",
        "Bash(kubectl exec *)", "Bash(kubectl cp *)", "Bash(kubectl port-forward *)",
        "Bash(kubectl annotate *)", "Bash(kubectl label *)", "Bash(kubectl scale *)",
        "Bash(kubectl rollout restart *)", "Bash(kubectl rollout undo *)",
        "Bash(kubectl debug *)",
        # gh api writes: a method flag, or any field (which turns a GET into a POST).
        "Bash(gh api * -X *)", "Bash(gh api * --method *)", "Bash(gh api * -f *)",
        "Bash(gh api * -F *)", "Bash(gh api * --field *)", "Bash(gh api * --raw-field *)",
        "Bash(gh api * --input *)",
    ],
}

# Rules from an earlier version that moved: dropped before the merge so the
# new list wins (gh api went from ask to allow-with-write-flags-denied).
RETIRED = {"ask": ["Bash(gh api *)"]}

path = pathlib.Path.home() / ".claude" / "settings.json"
cfg = json.loads(path.read_text()) if path.exists() else {}
perms = cfg.setdefault("permissions", {})
for kind, rules in RULES.items():
    keep = set(perms.get(kind, [])) - set(RETIRED.get(kind, []))
    perms[kind] = sorted(keep | set(rules))
path.write_text(json.dumps(cfg, indent=2) + "\n")
print(f"{path}: " + ", ".join(f"{k} {len(perms[k])}" for k in RULES))
PY

mkdir -p "$HOME/work"
claude_md="$HOME/work/CLAUDE.md"
add_rule() {  # add one line to ~/work/CLAUDE.md unless it's already there
  if ! grep -qsF "$1" "$claude_md"; then
    { [ -s "$claude_md" ] || printf '# Devbox agent\n\n'; printf '%s\n' "$2"; } >> "$claude_md"
    echo "$claude_md: added: $1"
  fi
}
add_rule 'Put the verb first in kubectl commands' \
  '- Put the verb first in kubectl commands, with -n after it: `kubectl get job -n chaos`, not `kubectl -n chaos get job` (the allow rules match from the verb).'
add_rule 'Parse JSON logs with jq' \
  '- Parse JSON logs with jq, not Python: `jq -cR '"'"'fromjson? | select(.event=="score")'"'"' file` skips the non-JSON lines. python3 always asks.'
add_rule 'Read the records repo with gh api' \
  '- Read the records repo with gh api (GET only, no -X/-f/-F): `gh api repos/ssaav5-ai-labs/homelab-chaos-records/contents/runs/<run>/episodes.jsonl -H "Accept: application/vnd.github.raw"`.'
add_rule 'Follow a job log in chunks' \
  '- Follow a job log in chunks with `timeout 540 kubectl logs -f job/<name> -n chaos | tee -a /tmp/agent/<name>.log`.' 
echo "Restart Claude Code (/exit, then claude remote-control in tmux) and check /permissions."
