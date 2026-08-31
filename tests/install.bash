#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FIXTURE_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-install-test.XXXXXX")"
FIXTURE_HOME="${FIXTURE_ROOT}/home"
FIXTURE_REPO="${FIXTURE_HOME}/.dotfiles"
FAKE_BIN="${FIXTURE_ROOT}/bin"

cleanup() {
    rm -rf "${FIXTURE_ROOT}"
}
trap cleanup EXIT

mkdir -p "${FIXTURE_REPO}" "${FAKE_BIN}"
cp "${REPO_ROOT}/install" "${FIXTURE_REPO}/install"
cp "${REPO_ROOT}/install.conf.yaml" "${FIXTURE_REPO}/install.conf.yaml"
cp "${REPO_ROOT}/gitignore_global" "${FIXTURE_REPO}/gitignore_global"
cp "${REPO_ROOT}/zshrc" "${FIXTURE_REPO}/zshrc"
cp "${REPO_ROOT}/.zsh_plugins.txt" "${FIXTURE_REPO}/.zsh_plugins.txt"
cp "${REPO_ROOT}/aliases" "${FIXTURE_REPO}/aliases"
cp -R "${REPO_ROOT}/dotbot" "${FIXTURE_REPO}/dotbot"

printf '%s\n' '#!/bin/sh' 'exit 0' > "${FAKE_BIN}/git"
printf '%s\n' \
    '#!/bin/sh' \
    'if [ "$1" = "--prefix" ]; then' \
    '    printf "%s\n" /usr/local' \
    'fi' \
    'exit 0' > "${FAKE_BIN}/brew"
chmod +x "${FAKE_BIN}/git" "${FAKE_BIN}/brew"

printf '%s\n' 'existing zsh configuration' > "${FIXTURE_HOME}/.zshrc"

if ! (
    cd "${FIXTURE_REPO}"
    HOME="${FIXTURE_HOME}" \
        PATH="${FAKE_BIN}:/usr/bin:/bin:/usr/sbin:/sbin" \
        SHELL=/usr/local/bin/zsh \
        /bin/bash ./install
) > "${FIXTURE_ROOT}/install.log" 2>&1; then
    cat "${FIXTURE_ROOT}/install.log" >&2
    exit 1
fi

if [[ ! -d "${FIXTURE_REPO}" || -L "${FIXTURE_REPO}" ]]; then
    printf 'The repository at ~/.dotfiles must remain a real directory.\n' >&2
    exit 1
fi

if [[ ! -L "${FIXTURE_HOME}/.zshrc" ]]; then
    printf '~/.zshrc was not linked.\n' >&2
    exit 1
fi

shopt -s nullglob
BACKUPS=("${FIXTURE_HOME}"/.zshrc.pre-dotfiles-*)
if [[ "${#BACKUPS[@]}" -ne 1 ]]; then
    printf 'Expected one timestamped ~/.zshrc backup, found %s.\n' "${#BACKUPS[@]}" >&2
    exit 1
fi

if ! grep -Fqx 'existing zsh configuration' "${BACKUPS[0]}"; then
    printf 'The ~/.zshrc backup did not preserve its original content.\n' >&2
    exit 1
fi

printf 'Installer preserved the existing file and linked the managed dotfiles.\n'
