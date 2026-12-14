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
        "Read(//tmp/agent/**)", "Edit(//tmp/agent/**)", "Write(//tmp/agent/**)",
    ],
    # Anything that leaves the devbox, deletes, or can run arbitrary commands.
    "ask": [
        "Bash(gh api *)", "Bash(gh pr create *)", "Bash(gh pr merge *)",
        "Bash(gh pr close *)", "Bash(gh pr comment *)", "Bash(gh pr review *)",
        "Bash(gh issue create *)", "Bash(git push *)", "Bash(git commit *)",
        "Bash(rm *)", "Bash(curl *)", "Bash(awk *)",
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
    ],
}

path = pathlib.Path.home() / ".claude" / "settings.json"
cfg = json.loads(path.read_text()) if path.exists() else {}
perms = cfg.setdefault("permissions", {})
for kind, rules in RULES.items():
    perms[kind] = sorted(set(perms.get(kind, [])) | set(rules))
path.write_text(json.dumps(cfg, indent=2) + "\n")
print(f"{path}: " + ", ".join(f"{k} {len(perms[k])}" for k in RULES))
PY

mkdir -p "$HOME/work"
claude_md="$HOME/work/CLAUDE.md"
line='- Put the verb first in kubectl commands, with -n after it: `kubectl get job -n chaos`, not `kubectl -n chaos get job` (the allow rules match from the verb).'
if ! grep -qsF 'Put the verb first in kubectl commands' "$claude_md"; then
  { [ -s "$claude_md" ] || printf '# Devbox agent\n\n'; printf '%s\n' "$line"; } >> "$claude_md"
  echo "$claude_md: added the kubectl rule"
fi
echo "Restart Claude Code (/exit, then claude remote-control in tmux) and check /permissions."
