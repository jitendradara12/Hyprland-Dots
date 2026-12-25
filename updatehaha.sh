#!/usr/bin/env bash
set -euo pipefail

# Update this personal checkout from upstream without pushing or stashing.
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
upstream=jakoolit/development

branch=$(git branch --show-current)
if [[ $branch != main ]]; then
  printf 'Switch to main before updating (currently %s).\n' "${branch:-detached HEAD}" >&2
  exit 1
fi

changes=$(git status --porcelain --untracked-files=normal)
if [[ -n $changes ]] || git rev-parse --verify -q MERGE_HEAD >/dev/null; then
  printf 'Finish pending work before updating. Run git status for details.\n%s\n' "$changes" >&2
  exit 1
fi

if ! git remote get-url jakoolit >/dev/null 2>&1; then
  git remote add jakoolit https://github.com/LinuxBeginnings/Hyprland-Dots.git
fi
git fetch --prune jakoolit '+refs/heads/development:refs/remotes/jakoolit/development'

if ! git merge-base HEAD "$upstream" >/dev/null; then
  if [[ $(git rev-parse --is-shallow-repository) == true ]]; then
    git fetch --deepen=500 jakoolit development
  fi
  if ! git merge-base HEAD "$upstream" >/dev/null; then
    printf 'No common history with %s. Check the remote and clone depth.\n' "$upstream" >&2
    exit 1
  fi
fi

if git merge-base --is-ancestor "$upstream" HEAD; then
  printf 'Already up to date with %s.\n' "$upstream"
  exit 0
fi

if git merge --no-ff --no-overwrite-ignore -m "Merge $upstream into main" "$upstream"; then
  printf 'Updated to include %s.\n' "$(git rev-parse --short "$upstream")"
else
  result=$?
  if git rev-parse --verify -q MERGE_HEAD >/dev/null; then
    git diff --name-only --diff-filter=U >&2
    printf 'Resolve and stage conflicts, then run git merge --continue, or git merge --abort to cancel.\n' >&2
  fi
  exit "$result"
fi
