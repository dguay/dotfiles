#!/usr/bin/env bash

set -euo pipefail

repo_root="$(git rev-parse --show-toplevel)"
fixture_root="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-submodule-test.XXXXXX")"
trap 'rm -rf "$fixture_root"' EXIT

mkdir -p "$fixture_root/home"

candidate_tree="$(git -C "$repo_root" write-tree)"
candidate_commit="$({
  export GIT_AUTHOR_NAME="Submodule integrity test"
  export GIT_AUTHOR_EMAIL="test@example.invalid"
  export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME"
  export GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
  printf '%s\n' "Test candidate repository state" |
    git -C "$repo_root" commit-tree "$candidate_tree" -p HEAD
})"

git init --bare --quiet "$fixture_root/upstream.git"
git -C "$repo_root" push --quiet \
  "$fixture_root/upstream.git" \
  "$candidate_commit:refs/heads/main"
git --git-dir="$fixture_root/upstream.git" symbolic-ref HEAD refs/heads/main

HOME="$fixture_root/home" git clone --no-local --quiet \
  "$fixture_root/upstream.git" \
  "$fixture_root/clone"

declared_submodules="$({
  git config -f "$fixture_root/clone/.gitmodules" \
    --get-regexp '^submodule\..*\.path$' || true
} | awk '{print $2}')"
if [[ "$declared_submodules" != "dotbot" ]]; then
  printf 'Expected dotbot to be the only declared submodule, found: %s\n' \
    "${declared_submodules:-none}" >&2
  exit 1
fi

gitlinks="$(git -C "$fixture_root/clone" ls-files --stage |
  awk '$1 == "160000" {print $4}')"
if [[ "$gitlinks" != "dotbot" ]]; then
  printf 'Expected dotbot to be the only gitlink, found: %s\n' \
    "${gitlinks:-none}" >&2
  exit 1
fi

if ! git -C "$fixture_root/clone" ls-files \
  'iterm2color/schemes/*.itermcolors' | grep -q .; then
  printf '%s\n' 'Expected the tracked iTerm color-scheme collection to remain' >&2
  exit 1
fi

HOME="$fixture_root/home" git -C "$fixture_root/clone" \
  submodule update --init --recursive
HOME="$fixture_root/home" git -C "$fixture_root/clone" \
  submodule status --recursive >/dev/null
