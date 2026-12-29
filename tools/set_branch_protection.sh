#!/bin/bash
# Configure GitHub branch protection for main. Requires repo admin rights (`gh auth login`).
# Usage: ./tools/set_branch_protection.sh <owner>/<repo>
# Every check listed here must already run on PRs, or PRs wait for it indefinitely.
set -euo pipefail
if [ $# -lt 1 ] || [ -z "${1:-}" ]; then
  echo "Usage: $0 <owner>/<repo>" >&2
  exit 2
fi
repo="$1"
checks=(
  "ros (colcon build + test)"    # .github/workflows/ci.yml
)
json_checks=$(printf '"%s",' "${checks[@]}"); json_checks="[${json_checks%,}]"
gh api -X PUT "repos/${repo}/branches/main/protection" --input - <<JSON
{
  "required_status_checks": {"strict": false, "contexts": ${json_checks}},
  "enforce_admins": false,
  "required_pull_request_reviews": {"required_approving_review_count": 1, "dismiss_stale_reviews": false,
                                    "require_code_owner_reviews": false},
  "restrictions": null,
  "allow_force_pushes": false,
  "allow_deletions": false,
  "required_linear_history": true
}
JSON
echo "main protected on ${repo}: 1 review, checks: ${checks[*]}"
