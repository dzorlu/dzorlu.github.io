#!/usr/bin/env bash
# Git pre-push hook: refuses a push to gh-pages whose home page drops a post.
# A push is refused when the new index.html is missing
#   - any posts/ link on the gh-pages home page being replaced, or
#   - any path listed in posts/external.yml on main.
# Install: cp scripts/check-home-listing.sh .git/hooks/pre-push && chmod +x .git/hooks/pre-push
# To remove a post on purpose: git push --no-verify (or quarto publish after
# temporarily removing the hook).
set -euo pipefail

links() { # <commit>: sorted posts/ links on that commit's index.html
  git show "$1:index.html" 2>/dev/null |
    grep -o 'href="[^"]*posts/[^"]*"' |
    sed -e 's/^href="//' -e 's/"$//' -e 's#^\./##' | sort -u || true
}

zero=0000000000000000000000000000000000000000
fail=0
while read -r _local_ref local_sha remote_ref remote_sha; do
  [ "$remote_ref" = refs/heads/gh-pages ] || continue
  [ "$local_sha" = "$zero" ] && continue
  new=$(links "$local_sha")

  expected=$(git show main:posts/external.yml 2>/dev/null |
    sed -n 's/^ *path: *//p' | tr -d '"' || true)
  if [ "$remote_sha" != "$zero" ] && git cat-file -e "$remote_sha" 2>/dev/null; then
    expected=$(printf '%s\n%s\n' "$expected" "$(links "$remote_sha")")
  fi

  missing=$(comm -23 <(printf '%s\n' "$expected" | grep . | sort -u) \
                     <(printf '%s\n' "$new"))
  if [ -n "$missing" ]; then
    echo "pre-push: refusing gh-pages push; the new home page drops these posts:" >&2
    printf '  %s\n' $missing >&2
    echo "Render the whole site from a clean checkout of main, then publish." >&2
    echo "If dropping them is intended: git push --no-verify." >&2
    fail=1
  fi
done
exit $fail
