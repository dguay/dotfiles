#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-link-test.XXXXXX")"
TEST_HOME="$TEST_ROOT/home"
trap 'rm -rf "$TEST_ROOT"' EXIT

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

assert_link() {
  local target="$TEST_HOME/$1"
  local source="$REPO_ROOT/$2"

  [[ -L "$target" ]] || fail "$target is not a symbolic link"
  [[ "$target" -ef "$source" ]] || fail "$target does not link to $source"
}

mkdir -p "$TEST_HOME"
printf '# existing local shell configuration\n' > "$TEST_HOME/.zshrc"
printf '[user]\n\tname = Private Name\n\temail = private@example.test\n' > "$TEST_HOME/.gitconfig"

HOME="$TEST_HOME" "$REPO_ROOT/link"
HOME="$TEST_HOME" "$REPO_ROOT/link"

assert_link .zshrc zshrc
assert_link .aliases aliases
assert_link .zsh_plugins.txt .zsh_plugins.txt
assert_link .gitconfig gitconfig
assert_link .gitignore_global gitignore_global
assert_link .config/starship.toml starship.toml

[[ "$(<"$TEST_HOME/.zshrc.pre-dotfiles")" == '# existing local shell configuration' ]] ||
  fail 'existing Zsh configuration was not preserved before linking'
[[ -f "$TEST_HOME/.gitconfig.local" ]] || fail 'private Git configuration was not preserved'
[[ "$(git config --file "$TEST_HOME/.gitconfig.local" user.email)" == 'private@example.test' ]] ||
  fail 'private Git identity changed during migration'
[[ "$(HOME="$TEST_HOME" GIT_CONFIG_NOSYSTEM=1 git config user.email)" == 'private@example.test' ]] ||
  fail 'tracked Git configuration does not include the private configuration'

/bin/zsh -n "$TEST_HOME/.zshrc"
if ! env -i HOME="$TEST_HOME" ZDOTDIR="$TEST_HOME" PATH=/usr/bin:/bin TERM=xterm-256color \
  /bin/zsh -i -c exit > "$TEST_ROOT/zsh-startup.log" 2>&1; then
  /bin/cat "$TEST_ROOT/zsh-startup.log" >&2
  fail 'clean interactive Zsh startup failed'
fi
if [[ -s "$TEST_ROOT/zsh-startup.log" ]]; then
  /bin/cat "$TEST_ROOT/zsh-startup.log" >&2
  fail 'clean interactive Zsh startup emitted diagnostics'
fi

printf 'link behavior: PASS\n'
