#!/usr/bin/env bash
# Opens the pull request a bot workflow lands its results through.
#
# The Branch Protection ruleset requires every change to main to arrive by
# pull request with an approval from wjbarton's team, so the bot workflows no
# longer push to main. This commits the given paths to $BRANCH, pushes it and
# opens a PR into main, all as the bot GitHub App ($GH_TOKEN), then writes the
# PR number to $GITHUB_OUTPUT as `pr` for land-bot-pr.yml. The App, not
# github-actions, opens it for two reasons: wjbarton may not approve a PR
# wjbarton opened, and a PR opened with the workflow's own token would not
# start the CodeQL and code quality runs the ruleset waits for.
#
# Rerunnable: when nothing new is staged but an earlier run left an open PR on
# $BRANCH, that PR's number is written instead, so the rerun retries the merge.
#
# Usage: GH_TOKEN=<app token> BRANCH=bot/x TITLE='x: y' [BODY_FILE=f] \
#          open-bot-pr.sh <path>...
set -euo pipefail
: "${GH_TOKEN:?app installation token}" "${BRANCH:?}" "${TITLE:?}"
: "${GITHUB_REPOSITORY:?}" "${GITHUB_OUTPUT:?}"

open_pr() {
  gh pr list --repo "$GITHUB_REPOSITORY" --head "$1" --base main --state open \
    --json number --jq '.[0].number // empty'
}

git add -- "$@"
if git diff --staged --quiet; then
  pr=$(open_pr "$BRANCH")
  if [ -n "$pr" ]; then
    echo "nothing new; PR #$pr from an earlier run is still open, landing that"
  else
    echo "nothing to land"
  fi
  echo "pr=$pr" >> "$GITHUB_OUTPUT"
  exit 0
fi

pr=$(open_pr "$BRANCH")
if [ -n "$pr" ]; then
  echo "::error::PR #$pr on $BRANCH is still open with different content. Merge or close it, then rerun."
  exit 1
fi
# The branch of a merged or closed PR stays behind while the ruleset restricts
# deletions on every branch. Never build on it.
if git ls-remote --exit-code --heads origin "$BRANCH" >/dev/null; then
  BRANCH="$BRANCH-run$GITHUB_RUN_ID"
fi

git config user.name  'bartontech-bot'
git config user.email 'bot@users.noreply.github.com'
git commit --quiet -m "$TITLE"

# actions/checkout leaves the workflow token in an extraheader, which git
# would send ahead of ours. Push as the App instead.
git config --local --unset-all 'http.https://github.com/.extraheader' || true
auth=$(printf 'x-access-token:%s' "$GH_TOKEN" | base64 -w0)
echo "::add-mask::$auth"
git -c "http.https://github.com/.extraheader=AUTHORIZATION: basic $auth" \
  push --quiet origin "HEAD:refs/heads/$BRANCH"

run_url="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
if [ -n "${BODY_FILE:-}" ]; then
  body=$(cat "$BODY_FILE")
else
  body="Opened by the $GITHUB_WORKFLOW workflow ([run]($run_url)). land-bot-pr.yml approves it as wjbarton and merges it if it changes only the paths that workflow writes."
fi
url=$(gh pr create --repo "$GITHUB_REPOSITORY" --base main --head "$BRANCH" \
  --title "$TITLE" --body "$body")
echo "opened $url"
echo "pr=${url##*/}" >> "$GITHUB_OUTPUT"
