# Path to dotfiles directory.
export DOTFILES="$HOME/.dotfiles"

# 256 colors terminal
export TERM="xterm-256color"

#############################################################
# Env
#############################################################

# Homebrew uses different default prefixes on Intel and Apple Silicon.
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

# Point directly to NVM's current version symlink
export PATH="$HOME/.nvm/versions/node/current/bin:$PATH"

# Codex
export CODEX_HOME="$HOME/.codex"

# NVM lazy loading
export NVM_DIR="$HOME/.nvm"

lazy_load_nvm() {
  unset -f nvm node npm npx yarn pnpm corepack

  local nvm_script="${HOMEBREW_PREFIX:-}/opt/nvm/nvm.sh"
  if [[ ! -s "${nvm_script}" ]]; then
    printf 'nvm is not installed. Run the dotfiles installer first.\n' >&2
    return 127
  fi

  source "${nvm_script}"

  # Set NODE_PATH only after nvm has selected Node.
  export NODE_PATH="$(npm root -g 2>/dev/null)${NODE_PATH:+:$NODE_PATH}"

  "$@"
}

for cmd in nvm node npm npx yarn pnpm corepack; do
  eval "
    $cmd() {
      lazy_load_nvm $cmd \"\$@\"
    }
  "
done

#############################################################
# Aliases
#############################################################

[ -f "$HOME/.aliases" ] && source "$HOME/.aliases"

#############################################################
# Theme
#############################################################

command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"

#############################################################
# Antidote
#############################################################

autoload -Uz compinit
compinit

# zoxide
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"

if [[ -r "${HOMEBREW_PREFIX:-}/opt/antidote/share/antidote/antidote.zsh" ]]; then
  source "${HOMEBREW_PREFIX}/opt/antidote/share/antidote/antidote.zsh"
  antidote load "$HOME/.zsh_plugins.txt"
fi

# accept autosuggestion with TAB (conflict with directory autocomplete)
#bindkey '^I' autosuggest-accept
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down

if [[ -n "${HOMEBREW_PREFIX:-}" ]]; then
  export PATH="${HOMEBREW_PREFIX}/share/android-commandlinetools/platform-tools:${HOMEBREW_PREFIX}/opt/libpq/bin:$PATH"
fi

# Locally installed tools such as uv
[ -f "$HOME/.local/bin/env" ] && source "$HOME/.local/bin/env"
