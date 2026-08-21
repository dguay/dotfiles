# dguay's Dotfiles

Reference: https://driesvints.com/blog/getting-started-with-dotfiles

## Features

* zsh
* [zplug](https://github.com/zplug/zplug)
* [Spaceship zsh theme](https://github.com/denysdovhan/spaceship-zsh-theme)
* [Dotbot](https://github.com/anishathalye/dotbot)
* [Homebrew](https://brew.sh/)
* [Homebrew cask](https://github.com/caskroom/homebrew-cask)

## Get started

Follow these install instructions to setup a new Mac.

1. Update macOS to the latest version with the App Store
2. Install Xcode from the App Store, open it and accept the license agreement
3. Install macOS Command Line Tools by running `xcode-select --install`
4. Copy public and private SSH keys to `~/.ssh` and make sure they're set to `600`
5. Clone this repo to `~/.dotfiles`
6. Append `/usr/local/bin/zsh` to the end of your `/etc/shells` file
7. Run `install` to start the installation
10. Restart your computer to finalize the process

## Refresh configuration links

Run `./link` to link the tracked Zsh, aliases, Antidote, Git, global Git ignore,
and Starship configuration into your home directory. The command only manages
links. It does not install packages, request administrator access, or change
macOS settings, and it is safe to run repeatedly.

On the first run, an existing `~/.gitconfig` moves to `~/.gitconfig.local`.
The tracked Git configuration includes that file so identity, credentials, and
other machine-only values remain private and continue to work.

On a new machine, Antidote does not clone plugins during shell startup. After
installing Antidote, run `antidote load ~/.zsh_plugins.txt` once to create the
static plugin bundle.

### Reconciliation record

The live files were compared with the tracked files before changing the link
set. The reconciliation kept the configuration currently used on this Mac:

| Configuration | Decision |
| --- | --- |
| Zsh | Kept Apple Silicon Homebrew setup, NVM lazy loading and current-version sync, aliases, Starship, completion, zoxide, Antidote, history key bindings, development-tool paths, stale virtualenv cleanup, and local tool environment files. Missing optional tools and files are now skipped during startup. |
| Aliases | The live file was already linked to `aliases`; the tracked file remains unchanged. |
| Antidote plugins | The live file was already linked to `.zsh_plugins.txt`; autosuggestions, history substring search, and fast syntax highlighting remain active. |
| Git | The complete live file moves to `~/.gitconfig.local`, while the tracked file contains only the shared global-ignore setting and local include. |
| Starship | The live prompt configuration is tracked unchanged as `starship.toml`. |

`zshrc_old` contained the retired zplug and Spaceship setup. The current live
configuration uses Antidote and Starship instead. The active plugin behavior is
covered by `.zsh_plugins.txt`, and the remaining old zplug entries were not in
the live configuration, so the obsolete backup was removed.

## Your Own Dotfiles

If you want to start your own dotfiles from this setup, it's pretty easy to do so. First of all you'll need to fork this repo. After that you can tweak it the way you want.

* Go through the [`macos`](./macos) file and adjust the settings to your liking. You can find much more settings at [the original script by Mathias Bynens](https://github.com/mathiasbynens/dotfiles/blob/master/.macos) and [Kevin Suttle's macOS Defaults project](https://github.com/kevinSuttle/MacOS-Defaults).

* Check out the [`Brewfile`](./Brewfile) file and adjust the apps you want to install for your machine. Use [their search page](https://caskroom.github.io/search) to check if the app you want to install is available.

* Check out the [`aliases`](./aliases) file and add your own aliases.

* Check out the [`zsh config`](./zshrc) file and add your plugins.
