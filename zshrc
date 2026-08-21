# Path to dotfiles directory.
export DOTFILES="$HOME/.dotfiles"

# 256 colors terminal
export TERM="xterm-256color"

# Native Apple Silicon Homebrew. Keep this before /usr/local so migrated Intel
# Homebrew tools do not shadow arm64 formulae.
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

#############################################################
# Env
#############################################################

export NVM_DIR="$HOME/.nvm"

# nvm does not maintain versions/node/current. Keep it synchronized with the
# default alias without sourcing nvm.sh during shell startup.
__nvm_sync_current() {
  local vdir="$NVM_DIR/versions/node"
  [[ -d $vdir ]] || return 0

  local target="" i=0
  [[ -f $NVM_DIR/alias/default ]] && target=$(<"$NVM_DIR/alias/default")
  target=${target//[[:space:]]/}
  while [[ -n $target && $i -lt 5 && -f $NVM_DIR/alias/$target ]]; do
    target=$(<"$NVM_DIR/alias/$target")
    target=${target//[[:space:]]/}
    (( i++ ))
  done

  local resolved=""
  if [[ $target == v[0-9]* && -d $vdir/$target ]]; then
    resolved=$target
  else
    local pat='^v[0-9]'
    [[ $target == [0-9]* ]] && pat="^v${target}(\.|$)"
    resolved=$(ls -1 "$vdir" 2>/dev/null | grep -E "$pat" | sort -V | tail -1)
  fi
  [[ -n $resolved && -d $vdir/$resolved ]] || return 0

  [[ $(readlink "$vdir/current" 2>/dev/null) == "$vdir/$resolved" ]] && return 0
  ln -sfn "$vdir/$resolved" "$vdir/current"
}
__nvm_sync_current

export PATH="$HOME/.nvm/versions/node/current/bin:$PATH"

lazy_load_nvm() {
  unset -f nvm node npm npx yarn pnpm corepack

  if (( $+commands[brew] )); then
    local nvm_script="$(brew --prefix nvm)/nvm.sh"
    [[ -s $nvm_script ]] && source "$nvm_script"
  fi

  if (( $+commands[npm] )); then
    export NODE_PATH="$(npm root -g 2>/dev/null)${NODE_PATH:+:$NODE_PATH}"
  fi

  "$@"
  local rc=$?
  __nvm_sync_current
  return $rc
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

[[ -r "$HOME/.aliases" ]] && source "$HOME/.aliases"

#############################################################
# Prompt and navigation
#############################################################

(( $+commands[starship] )) && eval "$(starship init zsh)"

autoload -Uz compinit
compinit

(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"

if (( $+commands[brew] )); then
  antidote_script="$(brew --prefix)/opt/antidote/share/antidote/antidote.zsh"
  if [[ -r $antidote_script ]]; then
    source "$antidote_script"
    # Antidote clones missing bundles. Only refresh an existing static bundle
    # during startup; first-time plugin installation remains an explicit step.
    [[ -r "$HOME/.zsh_plugins.zsh" ]] && antidote load "$HOME/.zsh_plugins.txt"
  fi
  unset antidote_script
fi

bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down

export ANDROID_SDK_ROOT="/opt/homebrew/share/android-commandlinetools"
export ANDROID_HOME="$ANDROID_SDK_ROOT"
export PATH="$ANDROID_SDK_ROOT/platform-tools:$ANDROID_SDK_ROOT/cmdline-tools/latest/bin:/opt/homebrew/opt/openjdk@17/bin:$PATH"
export PATH="/opt/homebrew/opt/libpq/bin:$PATH"

# Clean up a stale inherited virtualenv from the retired the-reel project.
if [[ "${VIRTUAL_ENV:-}" == "$HOME/git/the-reel/.venv" ]]; then
  unset VIRTUAL_ENV VIRTUAL_ENV_PROMPT _OLD_VIRTUAL_PATH _OLD_VIRTUAL_PYTHONHOME
  path=(${path:#$HOME/git/the-reel/.venv/bin})
  export PATH
fi

export PATH="$HOME/.local/bin:$PATH"
[[ -r "$HOME/.local/bin/env" ]] && source "$HOME/.local/bin/env"
[[ -r "$HOME/.railway/env" ]] && source "$HOME/.railway/env"

[[ -s "$HOME/.bun/_bun" ]] && source "$HOME/.bun/_bun"
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
