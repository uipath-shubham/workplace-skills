#!/usr/bin/env bash
# Read-only: fetches PR metadata, reviews, conversation comments and all review
# threads (with resolved/outdated state). Never writes to GitHub.
# Usage: fetch_review_data.sh [PR number or URL]   (defaults to current branch's PR)
set -euo pipefail

PR="${1:-}"
OUT="$(mktemp -d -t pr-review-XXXX)"

# PR metadata, review bodies and conversation comments
gh pr view ${PR:+"$PR"} \
  --json number,url,title,author,headRefName,baseRefName,state,reviews,comments \
  > "$OUT/pr.json"

NUMBER="$(gh pr view ${PR:+"$PR"} --json number -q .number)"
URL="$(gh pr view ${PR:+"$PR"} --json url -q .url)"
# https://github.com/OWNER/REPO/pull/N
OWNER="$(echo "$URL" | cut -d/ -f4)"
REPO="$(echo "$URL" | cut -d/ -f5)"

# Review threads (REST doesn't expose isResolved, so use a GraphQL *query*)
gh api graphql --paginate \
  -F owner="$OWNER" -F repo="$REPO" -F number="$NUMBER" \
  -f query='
query($owner: String!, $repo: String!, $number: Int!, $endCursor: String) {
  repository(owner: $owner, name: $repo) {
    pullRequest(number: $number) {
      reviewThreads(first: 100, after: $endCursor) {
        pageInfo { hasNextPage endCursor }
        nodes {
          id
          isResolved
          isOutdated
          path
          line
          originalLine
          comments(first: 100) {
            nodes { author { login } body createdAt url diffHunk }
          }
        }
      }
    }
  }
}' > "$OUT/threads.json"

echo "$OUT"
echo "  pr.json      - metadata, review bodies, conversation comments" >&2
echo "  threads.json - inline review threads (one JSON object per page)" >&2
