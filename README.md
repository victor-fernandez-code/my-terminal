# 🐚 my-terminal

My terminal setup in a single script: **zsh + Starship + modern CLI tools** (bat, eza, fzf, ripgrep, fd, zoxide, jq, duf, ncdu, delta, lazygit, lazydocker), **suggestions and syntax highlighting while you type**, **+ JetBrainsMono Nerd Font**, for **Fedora** and **Ubuntu/Debian**.

`setup-terminal.sh` detects the distro and installs:

- what the distro has from its **own repositories** (`dnf` / `apt`), and
- what it doesn't have (Starship, lazydocker, the Nerd Font, lazygit on Ubuntu) from the **[`packages/`](packages/) folder of this repo**, which keeps the official release files with verified checksums.

It **never downloads anything from the web** (no `curl | sh`, no GitHub releases), so it works behind corporate proxies and in restricted networks. Setting up a new machine is just `git clone` + `./setup-terminal.sh`.

- [Quick start](#-quick-start)
- [What gets installed](#-what-gets-installed)
- [What gets configured](#%EF%B8%8F-what-gets-configured)
- [Example output](#-example-output)
- [Using the tools](#-using-the-tools)
- [Updating the bundled packages](#-updating-the-bundled-packages)
- [Troubleshooting](#-troubleshooting)

---

## ⚡ Quick start

```bash
git clone https://github.com/victor-fernandez-code/my-terminal.git
cd my-terminal

./setup-terminal.sh --dry-run   # 1. preview: shows what it would do, changes nothing
./setup-terminal.sh             # 2. apply (asks for your sudo password for dnf/apt, and your password for chsh)
exec zsh                        # 3. load the new config
```

Then **select "JetBrainsMono Nerd Font"** in your terminal's font settings so the icons render (on WSL, [see here](#squares--instead-of-icons)).

Run it **as your normal user, not with `sudo`**: it calls `sudo` itself for the package step, and everything else goes into your `$HOME`.

It's **safe to re-run**. Files that are already up to date aren't touched, and changed files get a backup first.

### Options

```text
$ ./setup-terminal.sh --help
Usage: setup-terminal.sh [options]

Sets up zsh + Starship + bat, eza, fzf, ripgrep, fd, zoxide, lazydocker and
the JetBrainsMono Nerd Font, using dnf (Fedora) / apt (Ubuntu/Debian) and the
bundled packages/ folder. Nothing is downloaded from the web.

Options:
  -n, --dry-run        Show what would be done, change nothing
      --no-chsh        Don't change the login shell to zsh
      --no-icons       Config without Nerd Font glyphs (and don't install the font)
      --skip-packages  Don't install dnf/apt packages (no sudo needed)
      --no-bundled     Don't install anything from packages/
      --no-fonts       Don't install the bundled Nerd Font
      --no-desktop     Don't change desktop settings (GNOME middle-click paste)
      --no-git         Don't touch ~/.gitconfig / lazygit's config (delta as pager)
  -h, --help           Show this help
```

| Example | When to use it |
|---|---|
| `./setup-terminal.sh -n` | See what would change (shows a diff of `~/.zshrc` and `starship.toml`) |
| `./setup-terminal.sh --skip-packages` | **No `sudo`, or no network at all**: installs only the bundled packages + config, all into `$HOME` |
| `./setup-terminal.sh --no-icons` | A terminal where you can't change the font: plain-text prompt, no font install |
| `./setup-terminal.sh --no-chsh` | Keep bash as the login shell (e.g. a shared server) |
| `./setup-terminal.sh --no-fonts` | Remote server over SSH: the font belongs on the machine you SSH *from* |
| `./setup-terminal.sh --no-desktop` | Leave GNOME's settings alone (keep middle-click paste as it is) |
| `./setup-terminal.sh --no-git` | Install delta/lazygit but don't touch `~/.gitconfig` or lazygit's config |

---

## 📦 What gets installed

### From the distro repositories (`dnf install` / `apt-get install`)

Packages that are already installed are skipped.

| Tool | Package | Replaces | What for |
|---|---|---|---|
| **zsh** | `zsh` | bash | The shell |
| **git** | `git` | — | Needed for the git info in the prompt and in `ll` |
| **bat** | `bat` | — | `cat` with syntax highlighting, line numbers, git change markers (`cat` itself is left untouched) |
| **eza** | `eza` | `ls` | Colors, icons and git status per file |
| **fzf** | `fzf` | — | Fuzzy finder for history, files and folders |
| **ripgrep** | `ripgrep` | `grep` | Very fast recursive search that respects `.gitignore` |
| **fd** | `fd-find` | `find` | Simple, fast file search |
| **zoxide** | `zoxide` | `cd` | `z <part of a name>` jumps to directories you've visited |
| **delta** | `git-delta` | git's pager | Readable `git diff`/`show`/`log -p`: syntax highlighting, word-level changes, line numbers |
| **lazygit** | `lazygit` | — | Git in a TUI (`lg`): stage lines, commit, rebase, resolve conflicts. Not in Ubuntu 24.04 → bundled |
| **zsh-autosuggestions** | `zsh-autosuggestions` | — | Suggests the rest of the command in gray from your history; `→` accepts it |
| **zsh-syntax-highlighting** | `zsh-syntax-highlighting` | — | Colors the command line as you type: green = the command exists, red = typo |
| **jq** | `jq` | — | JSON processor; powers `dlog -j` |
| **duf** | `duf` | `df` | Free space per disk/filesystem as a colored table |
| **ncdu** | `ncdu` | `du` | Interactive "what's eating my disk" explorer |
| xz, fontconfig | `xz` / `xz-utils`, `fontconfig` | — | To unpack and register the font (normally already present) |

For `starship` and `lazygit` the script asks the repositories first, and only falls back to the bundled copies if the distro doesn't have them.

If your repository is missing a package (e.g. `eza` on Ubuntu 22.04), the script reports it with `!` and moves on, and that tool's alias is simply not created.

### From `packages/` (bundled in this repo, installed without network)

| Tool | Version | Installed to | What for |
|---|---|---|---|
| **Starship** | v1.27.0 | `~/.local/bin/starship` | The prompt (not in the Fedora 44 / Ubuntu 24.04 repos) |
| **lazydocker** | v0.25.2 | `~/.local/bin/lazydocker` | Docker "Desktop" in the terminal (`lzd`) |
| **lazygit** | v0.66.3 | `~/.local/bin/lazygit` | Only where the repos don't have it (Ubuntu 24.04). On Fedora it comes from dnf |
| **JetBrainsMono Nerd Font** | v3.5.1 | `~/.local/share/fonts/JetBrainsMonoNerdFont/` | The terminal font with icons (Regular/Bold/Italic/BoldItalic, normal + `Mono`) |

How it works:
- **No root needed.** Everything goes into your `$HOME`.
- **Checksums first.** Before installing, it checks every file against [`packages/SHA256SUMS`](packages/SHA256SUMS) and **stops** if anything doesn't match, i.e. a corrupted or tampered file.
- **Existing installs are respected.** If the tool is already installed somewhere else (e.g. `/usr/bin/starship` from a distro package), it uses that one and installs nothing. If `~/.local/bin/<tool>` exists but differs from the bundled version, it replaces it so the machine matches the repo.
- **x86_64 only.** On other architectures the binaries are skipped (the font installs anyway).

```text
packages/
├── starship-x86_64-linux.tar.gz      # official starship-x86_64-unknown-linux-musl.tar.gz (static, any glibc)
├── lazydocker-x86_64-linux.tar.gz    # official lazydocker_<ver>_Linux_x86_64.tar.gz
├── lazygit-x86_64-linux.tar.gz       # official lazygit_<ver>_linux_x86_64.tar.gz
├── JetBrainsMono-NerdFont.tar.xz     # official JetBrainsMono.tar.xz from nerd-fonts
├── LICENSE-starship                  # ISC (lazydocker/lazygit MIT and font OFL ship inside their archives)
├── SHA256SUMS                        # checked by setup-terminal.sh before installing
├── VERSIONS                          # version + upstream URL of each file
└── update-packages.sh                # re-downloads them (on a machine with internet)
```

### Distro differences (handled automatically)

| | Fedora | Ubuntu / Debian |
|---|---|---|
| Package manager | `dnf` | `apt-get` |
| bat command | `bat` | `batcat` → aliased as `bat` |
| fd command | `fd` | `fdfind` → aliased as `fd` |
| fzf key bindings | `fzf --zsh` (fzf ≥ 0.48) | Ubuntu 24.04 ships fzf 0.44, so it loads `/usr/share/doc/fzf/examples/key-bindings.zsh` instead |
| Versions tested | Fedora 44: eza 0.23, bat 0.26, fzf 0.75, rg 15.2, fd 10.5, zoxide 0.9.8 | Ubuntu 24.04: eza 0.18, bat 0.24, fzf 0.44, rg 14.1, fd 9.0, zoxide 0.9.3 |

---

## ⚙️ What gets configured

| Step | File | What it does |
|---|---|---|
| 1 | `~/.local/bin/`, `~/.local/share/fonts/` | Bundled binaries and font (see above), plus `fc-cache -f` to register the font |
| 2 | `~/.zshrc` | Adds a **managed block** between `# >>> my-terminal >>>` and `# <<< my-terminal <<<` at the end of the file. Re-running replaces that block and leaves the rest of the file alone. Also installs `~/.config/my-terminal/dlog.jq`, the formatter behind `dlog -j` |
| 3 | `~/.zshrc` | Comments out `promptinit` / `prompt adam1` (the default zsh theme on some distros, which overrides Starship) |
| 4 | `~/.config/starship.toml` | Writes the prompt config |
| 5 | login shell | `chsh -s $(which zsh)` if you aren't on zsh already (skip with `--no-chsh`). If it fails, e.g. a wrong password, it warns and carries on |
| 6 | `~/.gitconfig`, `~/.config/lazygit/config.yml` | Sets **delta** as git's pager plus `merge.conflictStyle zdiff3`, and makes **lazygit** use delta too ([details](#git-lg-lazygit-and-delta)). Only keys / files you haven't set up yourself. Skip with `--no-git` |
| 7 | GNOME settings | **Only on GNOME**: turns on middle-click paste (`gsettings set org.gnome.desktop.interface gtk-enable-primary-paste true`), which recent GNOME versions ship turned off. Skip with `--no-desktop` |

**Backups**: before changing an existing file it saves a copy as `<file>.bak.YYYYMMDD-HHMMSS`, e.g. `~/.zshrc.bak.20261128-232643`.

### The block added to `~/.zshrc`

Every alias/init only runs **if the tool is installed**, so the same `.zshrc` works on any machine.

```zsh
# >>> my-terminal >>>
# Managed by setup-terminal.sh — re-run the script to update; edits inside this block are overwritten.

# --- PATH ---
[[ ":$PATH:" == *":$HOME/.local/bin:"* ]] || export PATH="$HOME/.local/bin:$PATH"

# --- History ---
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt share_history hist_ignore_all_dups inc_append_history

# --- Completion & keys ---
# docker-ce puts its zsh completion in the Debian path, which Fedora's zsh doesn't search.
[[ -d /usr/share/zsh/vendor-completions ]] && fpath=(/usr/share/zsh/vendor-completions $fpath)
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

bindkey -e
# zsh doesn't bind these by default (unbound keys print junk like ";5C").
# Sequences vary by terminal, so the common variants are all covered.
bindkey '^[[1;5C' forward-word         # Ctrl+→
bindkey '^[[1;5D' backward-word        # Ctrl+←
bindkey '^[[1;3C' forward-word         # Alt+→
bindkey '^[[1;3D' backward-word        # Alt+←
bindkey '^[[H'    beginning-of-line    # Home
bindkey '^[OH'    beginning-of-line
bindkey '^[[1~'   beginning-of-line
bindkey '^[[F'    end-of-line          # End
bindkey '^[OF'    end-of-line
bindkey '^[[4~'   end-of-line
bindkey '^[[3~'   delete-char          # Delete
bindkey '^[[3;5~' kill-word            # Ctrl+Delete

# --- Modern CLI tools (each alias only if the tool is installed) ---
if command -v eza >/dev/null; then
  alias ls='eza --icons'
  alias ll='eza -la --icons --git'
fi
if command -v batcat >/dev/null && ! command -v bat >/dev/null; then
  alias bat='batcat'                         # Debian/Ubuntu package name (cat stays the real cat)
fi
if command -v fdfind >/dev/null && ! command -v fd >/dev/null; then
  alias fd='fdfind'                          # Debian/Ubuntu package name
fi
command -v zoxide >/dev/null && eval "$(zoxide init zsh)"
if command -v fzf >/dev/null; then
  if fzf --zsh >/dev/null 2>&1; then
    source <(fzf --zsh)
  else                                       # fzf < 0.48 (e.g. Ubuntu 24.04)
    for f in /usr/share/doc/fzf/examples/key-bindings.zsh /usr/share/fzf/shell/key-bindings.zsh; do
      [[ -r $f ]] && { source "$f"; break; }
    done
  fi
fi

# --- Git ---
command -v lazygit >/dev/null && alias lg='lazygit'

# --- Docker ---
alias d='docker'
alias dc='docker compose'
alias dcu='docker compose up -d'
alias dcd='docker compose down'
alias dcl='docker compose logs -f'
alias dps='docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
command -v lazydocker >/dev/null && alias lzd='lazydocker'
# dlog [-f] [-j [--level L] [--extra]] [docker logs options] <container>
#   logs (stdout + stderr) colored by bat; with -j, JSON logs as one readable line per entry (jq).
#   -f/--follow streams live without the pager (the pager would wait forever).
dlog() {
  local b=bat json=0 level='' extra=0 follow=0 color=0
  local -a args
  while (($#)); do
    case $1 in
      -j|--json)  json=1 ;;
      --level)    json=1; level=$2; shift ;;
      --level=*)  json=1; level=${1#*=} ;;
      --extra)    json=1; extra=1 ;;
      -f|--follow) follow=1; args+=($1) ;;
      *)          args+=($1) ;;
    esac
    shift
  done
  if ((json)) && command -v jq >/dev/null; then
    [[ -t 1 ]] && color=1
    local -a jqcmd=(jq -Rr --unbuffered --arg level "$level" --arg extra $extra --arg color $color
                    -f "${XDG_CONFIG_HOME:-$HOME/.config}/my-terminal/dlog.jq")
    if ((follow)) || [[ ! -t 1 ]]; then
      docker logs "${args[@]}" 2>&1 | "${jqcmd[@]}"
    else
      docker logs "${args[@]}" 2>&1 | "${jqcmd[@]}" | less -RFX
    fi
    return
  fi
  command -v bat >/dev/null || b=batcat      # Debian/Ubuntu name
  command -v $b >/dev/null || { docker logs "${args[@]}"; return; }
  if ((follow)); then
    docker logs "${args[@]}" 2>&1 | $b -l log --paging=never
  else
    docker logs "${args[@]}" 2>&1 | $b -l log
  fi
}
_dlog() {  # Tab: options + container names
  _arguments '(-f --follow)'{-f,--follow}'[stream live]' '(-j --json)'{-j,--json}'[JSON logs, one line per entry]' \
             '--level[only entries of this level (implies -j)]:level:(debug info warning error critical)' \
             '--extra[also show the remaining JSON fields (implies -j)]' \
             '--tail[number of lines]:lines' '--since[since, e.g. 10m or 2h]:time' '*:container:->container'
  if [[ $state == container ]]; then
    local -a containers
    containers=(${(f)"$(docker ps -a --format '{{.Names}}' 2>/dev/null)"})
    _describe container containers
  fi
}
compdef _dlog dlog

# --- Prompt ---
command -v starship >/dev/null && eval "$(starship init zsh)"

# --- Plugins: suggestions from history (→ accepts) and command coloring ---
# zsh-syntax-highlighting must be sourced LAST, after every widget/key binding.
[[ -r /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
  source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
  source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
# <<< my-terminal <<<
```

> [!TIP]
> Put your own customizations **outside** the block (above it), because the script overwrites anything inside the block. The block always goes **at the end** so that Starship initializes last.

With `--no-icons`, `ls`/`ll` drop the `--icons` flag.

### `~/.config/starship.toml`

Single-line prompt: **hostname** + **current folder only** + git branch & status + running compose containers + Node/Python versions + duration of slow commands.

```toml
# Managed by setup-terminal.sh — re-run the script to regenerate (a backup is kept).
add_newline = false
command_timeout = 1000
format = "$hostname$directory$git_branch$git_state$git_status${custom.compose}$nodejs$python$cmd_duration$character"

[hostname]
ssh_only = false          # always show it, not only over SSH
format = "[$ssh_symbol$hostname]($style) "
style = "bold green"

[directory]
style = "bold cyan"
truncation_length = 1     # only the current folder, not the full path
truncate_to_repo = false
read_only = " 🔒"

[git_branch]
format = "[$symbol$branch]($style) "
symbol = " "             # Nerd Font glyph; "on " with --no-icons
style = "bold purple"

[git_status]
format = '([$all_status$ahead_behind]($style) )'
style = "bold red"
modified = "!${count}"
untracked = "?${count}"
staged = "+${count}"

[git_state]
style = "bold yellow"

[nodejs]
format = "[$symbol($version)]($style) "
symbol = " "             # Nerd Font glyph; "node " with --no-icons
style = "bold green"

[python]
format = '[$symbol($version )(\($virtualenv\) )]($style)'
style = "bold yellow"

[cmd_duration]
min_time = 2000
format = "[$duration]($style) "
style = "bold yellow"

[character]
success_symbol = "[❯](bold green)"
error_symbol = "[❯](bold red)"

# Running containers of the compose project in the current folder: "🐳 3 up"
[custom.compose]
detect_files = ["docker-compose.yml", "docker-compose.yaml", "compose.yml", "compose.yaml"]
command = 'n=$(docker compose ps -q 2>/dev/null | wc -l); [ "$n" -gt 0 ] && echo "$n up"'
shell = ["bash", "--noprofile", "--norc"]
format = "([🐳 $output]($style) )"
style = "bold blue"
```

---

## 🖥 Example output

The script outputs below are from real test runs (clean Fedora 44 / Ubuntu 24.04 containers and my machine). Only the user name and the host name were adjusted. The prompt, `ll` and `dps` samples further down are illustrative.

### First run on a clean Fedora 44

```text
$ ./setup-terminal.sh

==> Detecting system
  ✓ Detected Fedora Linux 44 → using dnf

==> Packages (from dnf repositories only)
  ✓ xz already installed
  … checking the repositories for: zsh git bat eza fzf ripgrep fd-find zoxide git-delta starship lazygit zsh-autosuggestions zsh-syntax-highlighting jq duf ncdu fontconfig
    (dnf may refresh its metadata first — this can take a minute or two)
  ✓ starship not in repos → using the bundled copy (next step)
  → installing: zsh git bat eza fzf ripgrep fd-find zoxide git-delta lazygit zsh-autosuggestions zsh-syntax-highlighting jq duf ncdu fontconfig
  ✓ installed: zsh git bat eza fzf ripgrep fd-find zoxide git-delta lazygit zsh-autosuggestions zsh-syntax-highlighting jq duf ncdu fontconfig

==> Bundled packages (from ~/my-terminal/packages, no download)
  ✓ checksums verified (packages/SHA256SUMS)
  ✓ installed starship v1.27.0 → ~/.local/bin/starship
  ✓ installed lazydocker v0.25.2 → ~/.local/bin/lazydocker
  ✓ lazygit: comes from the repositories (previous step), bundled v0.66.3 not needed
  ✓ installed JetBrainsMono Nerd Font v3.5.1 → ~/.local/share/fonts/JetBrainsMonoNerdFont (8 fonts)
  ✓ font cache refreshed (fc-cache)
  ✓ pick "JetBrainsMono Nerd Font" in your terminal's font settings

==> zsh config (~/.zshrc)
  ✓ updated ~/.zshrc (backup: ~/.zshrc.bak.20261128-222736)
  ✓ created ~/.config/my-terminal/dlog.jq

==> Starship prompt (~/.config/starship.toml)
  ✓ created ~/.config/starship.toml

==> Login shell
Password:
Shell changed.
  ✓ login shell → /usr/bin/zsh (log out and back in to apply)

==> Git config (~/.gitconfig + lazygit)
  ✓ core.pager = delta
  ✓ interactive.diffFilter = delta --color-only
  ✓ delta.navigate = true
  ✓ delta.line-numbers = true
  ✓ merge.conflictStyle = zdiff3
  ✓ created ~/.config/lazygit/config.yml

==> Desktop settings
  ✓ middle-click paste enabled (gtk-enable-primary-paste: false → true)

==> Summary
  ✓ zsh        zsh 5.9 (x86_64-redhat-linux-gnu)
  ✓ starship   starship 1.27.0
  ✓ eza        v0.23.5 [+git]
  ✓ bat        bat 0.26.1
  ✓ fzf        0.75.0 (Fedora)
  ✓ rg         ripgrep 15.2.0
  ✓ fd         fd 10.5.2
  ✓ zoxide     zoxide 0.9.8
  ✓ jq         jq-1.8.1
  ✓ duf        duf (built from source)
  ✓ ncdu       ncdu 2.11.1
  ✓ git        git version 2.56.1
  ✓ delta      delta 0.20.1
  ✓ lazygit    version=0.66.3
  ✓ lazydocker Version: 0.25.2
  ✓ font       JetBrainsMono Nerd Font v3.5.1

Done. Open a new terminal or run: exec zsh
Icons need your terminal to use a Nerd Font: select "JetBrainsMono Nerd Font" (or re-run with --no-icons).
```

### First run on Ubuntu 24.04

```text
$ ./setup-terminal.sh

==> Detecting system
  ✓ Detected Ubuntu 24.04.5 LTS → using apt

==> Packages (from apt repositories only)
  … updating apt package lists
  ✓ starship not in repos → using the bundled copy (next step)
  ✓ lazygit not in repos → using the bundled copy (next step)
  → installing: zsh git bat eza fzf ripgrep fd-find zoxide git-delta zsh-autosuggestions zsh-syntax-highlighting jq duf ncdu xz-utils fontconfig
  ✓ installed: zsh git bat eza fzf ripgrep fd-find zoxide git-delta zsh-autosuggestions zsh-syntax-highlighting jq duf ncdu xz-utils fontconfig

==> Bundled packages (from ~/my-terminal/packages, no download)
  ✓ checksums verified (packages/SHA256SUMS)
  ✓ installed starship v1.27.0 → ~/.local/bin/starship
  ✓ installed lazydocker v0.25.2 → ~/.local/bin/lazydocker
  ✓ installed lazygit v0.66.3 → ~/.local/bin/lazygit
  ✓ installed JetBrainsMono Nerd Font v3.5.1 → ~/.local/share/fonts/JetBrainsMonoNerdFont (8 fonts)
  ✓ font cache refreshed (fc-cache)
  ✓ pick "JetBrainsMono Nerd Font" in your terminal's font settings

==> zsh config (~/.zshrc)
  ✓ created ~/.zshrc
  ✓ created ~/.config/my-terminal/dlog.jq

==> Starship prompt (~/.config/starship.toml)
  ✓ created ~/.config/starship.toml

==> Login shell
Password: chsh: PAM: Authentication failure
  ! chsh failed — run it yourself later: chsh -s /usr/bin/zsh

==> Git config (~/.gitconfig + lazygit)
  ✓ core.pager = delta
  ✓ interactive.diffFilter = delta --color-only
  ✓ delta.navigate = true
  ✓ delta.line-numbers = true
  ✓ merge.conflictStyle = zdiff3
  ✓ created ~/.config/lazygit/config.yml

==> Desktop settings
  ✓ not a GNOME session — nothing to change

==> Summary
  ✓ zsh        zsh 5.9 (x86_64-ubuntu-linux-gnu)
  ✓ starship   starship 1.27.0
  ✓ eza        v0.18.2 [+git]
  ✓ bat        bat 0.24.0
  ✓ fzf        0.44.1 (debian)
  ✓ rg         ripgrep 14.1.0
  ✓ fd         fdfind 9.0.0
  ✓ zoxide     zoxide 0.9.3
  ✓ jq         jq-1.7
  ✓ duf        duf (built from source)
  ✓ ncdu       ncdu 1.19
  ✓ git        git version 2.43.0
  ✓ delta      delta 0.16.5
  ✓ lazygit    version=0.66.3
  ✓ lazydocker Version: 0.25.2
  ✓ font       JetBrainsMono Nerd Font v3.5.1

Done. Open a new terminal or run: exec zsh
Icons need your terminal to use a Nerd Font: select "JetBrainsMono Nerd Font" (or re-run with --no-icons).
```

(This run shows the `chsh` failure path: a wrong password only produces a warning.)

### Without network or sudo (`--skip-packages`)

Tested in a container with `--network=none`:

```text
$ ./setup-terminal.sh --skip-packages --no-chsh
...
==> Packages (from dnf repositories only)
  ! Skipped (--skip-packages)

==> Bundled packages (from ~/my-terminal/packages, no download)
  ✓ checksums verified (packages/SHA256SUMS)
  ✓ installed starship v1.27.0 → ~/.local/bin/starship
  ✓ installed lazydocker v0.25.2 → ~/.local/bin/lazydocker
  ✓ installed lazygit v0.66.3 → ~/.local/bin/lazygit
  ✓ installed JetBrainsMono Nerd Font v3.5.1 → ~/.local/share/fonts/JetBrainsMonoNerdFont (8 fonts)
  ! fc-cache not found (fontconfig) — the font is copied but not registered yet
...
```

### A bundled file doesn't match its checksum

Nothing is installed:

```text
==> Bundled packages (from ~/my-terminal/packages, no download)
starship-x86_64-linux.tar.gz: FAILED
lazydocker-x86_64-linux.tar.gz: OK
lazygit-x86_64-linux.tar.gz: OK
JetBrainsMono-NerdFont.tar.xz: OK
sha256sum: WARNING: 1 computed checksum did NOT match
✗ Bundled packages failed the checksum check (packages/SHA256SUMS).
```

### Dry run on a machine that's already set up

Everything from the previous runs is installed, and the new packages from the latest version of the script (the zsh plugins, duf, ncdu) aren't yet. lazygit came from dnf, so the bundled copy isn't used:

```text
$ ./setup-terminal.sh --dry-run


==> Detecting system
  ✓ Detected Fedora Linux 44 (Workstation Edition) → using dnf

==> Packages (from dnf repositories only)
  ✓ zsh already installed
  ✓ git already installed
  ✓ bat already installed
  ✓ eza already installed
  ✓ fzf already installed
  ✓ ripgrep already installed
  ✓ fd-find already installed
  ✓ zoxide already installed
  ✓ git-delta already installed
  ✓ starship already installed (~/.local/bin/starship)
  ✓ lazygit already installed
  ✓ jq already installed
  ✓ xz already installed
  ✓ fontconfig already installed
  … checking the repositories for: zsh-autosuggestions zsh-syntax-highlighting duf ncdu
    (dnf may refresh its metadata first — this can take a minute or two)
  → installing: zsh-autosuggestions zsh-syntax-highlighting duf ncdu
  [dry-run] sudo dnf install -y -q zsh-autosuggestions zsh-syntax-highlighting duf ncdu

==> Bundled packages (from ~/projects/my-terminal/packages, no download)
  ✓ checksums verified (packages/SHA256SUMS)
  ✓ starship v1.27.0 already installed (~/.local/bin/starship)
  ✓ lazydocker v0.25.2 already installed (~/.local/bin/lazydocker)
  ✓ lazygit: using the one already at /usr/bin/lazygit (bundled v0.66.3 not needed)
  ✓ JetBrainsMono Nerd Font v3.5.1 already installed (~/.local/share/fonts/JetBrainsMonoNerdFont)
  ✓ pick "JetBrainsMono Nerd Font" in your terminal's font settings

==> zsh config (~/.zshrc)
  [dry-run] would update ~/.zshrc (backup → ~/.zshrc.bak.20261129-005649)
      ...diff of the managed block...
  [dry-run] would create ~/.config/my-terminal/dlog.jq

==> Starship prompt (~/.config/starship.toml)
  ✓ ~/.config/starship.toml already up to date

==> Login shell
  ✓ already zsh (/usr/bin/zsh)

==> Git config (~/.gitconfig + lazygit)
  ✓ delta already configured as git's pager
  ✓ ~/.config/lazygit/config.yml already up to date

==> Desktop settings
  ✓ middle-click paste already enabled

==> Summary
  ✓ zsh        zsh 5.9 (x86_64-redhat-linux-gnu)
  ✓ starship   starship 1.27.0
  ✓ eza        v0.23.5 [+git]
  ✓ bat        bat 0.26.1
  ✓ fzf        0.75.0 (Fedora)
  ✓ rg         ripgrep 15.2.0
  ✓ fd         fd 10.5.2
  ✓ zoxide     zoxide 0.9.8
  ✓ jq         jq-1.8.1
  ✗ duf        not installed
  ✗ ncdu       not installed
  ✓ git        git version 2.56.0
  ✓ delta      delta 0.20.1
  ✓ lazygit    version=0.66.3
  ✓ lazydocker Version: 0.25.2
  ✓ font       JetBrainsMono Nerd Font v3.5.1

Dry run — nothing was changed.
```

### Re-running (nothing to do)

```text
$ ./setup-terminal.sh
...
==> Bundled packages (from ~/my-terminal/packages, no download)
  ✓ checksums verified (packages/SHA256SUMS)
  ✓ starship v1.27.0 already installed (~/.local/bin/starship)
  ✓ lazydocker v0.25.2 already installed (~/.local/bin/lazydocker)
  ✓ lazygit: using the one already at /usr/bin/lazygit (bundled v0.66.3 not needed)
  ✓ JetBrainsMono Nerd Font v3.5.1 already installed (~/.local/share/fonts/JetBrainsMonoNerdFont)

==> zsh config (~/.zshrc)
  ✓ ~/.zshrc already up to date
  ✓ ~/.config/my-terminal/dlog.jq already up to date

==> Starship prompt (~/.config/starship.toml)
  ✓ ~/.config/starship.toml already up to date
...
==> Git config (~/.gitconfig + lazygit)
  ✓ delta already configured as git's pager
  ✓ ~/.config/lazygit/config.yml already up to date
```

### The prompt

```text
fedora my-terminal  main ?1 ❯                  # clean command, 1 untracked file
fedora packages  main !1?1 3s ❯                # 1 modified, 1 untracked, last command took 3s and failed (red ❯)
fedora api  main 🐳 3 up 🐍 v3.12.3 (.venv) ❯    # compose project with 3 containers up, Python venv active
🌐 prod-web-01 ~ ❯                                # over SSH: the 🌐 marks a remote host
```

| Part | Meaning |
|---|---|
| `fedora` | Hostname (green), always shown; prefixed with `🌐` in SSH sessions |
| `my-terminal` | Current folder only (cyan), `~` in your home; ` 🔒` if read-only |
| `!2` | 2 modified files |
| `?1` | 1 untracked file |
| `+3` | 3 staged files |
| `⇡1` / `⇣1` | commits ahead / behind the remote |
| `🐳 3 up` | 3 running containers of the `compose.yml` in this folder |
| `🐍 v3.x (.venv)` | Python project detected, with the active virtualenv |
| `3s` | last command took > 2 s |
| `❯` green / red | last command succeeded / failed |

> 🔍 `starship explain` tells you what each part of the prompt is.

---

## 🧰 Using the tools

### File listing, viewing and search

| Command | Example | Output |
|---|---|---|
| `ls` → **eza** | `ls` | Colors and icons per file type |
| `ll` → **eza** | `ll` | Permissions, size, date and **git status per file** (see below) |
| **bat** | `bat setup-terminal.sh` · `bat -p file` | Syntax highlighting, line numbers, git `+`/`~` markers, pager for long files (`-p` = plain: colors only, no line numbers) |
| `rg` → **ripgrep** | `rg "pipefail"` · `rg "def " -t py` · `rg -i todo` | Matching lines with file:line, skipping `.gitignore`d files |
| `fd` → **fd** | `fd compose` · `fd -e sh` · `fd -H .env` | Paths whose name matches (`-H` includes hidden files) |
| `z` → **zoxide** | `z term` · `zi` (interactive) | Jumps to the most-used dir matching `term` |

```text
$ ll
drwxr-xr-x@    - -I .git
.rw-r--r--@  11k -- LICENSE
drwxr-xr-x@    - -N packages
.rw-r--r--@  19k -M README.md            ← git column: M = modified, N = new, I = ignored
.rwxr-xr-x@  17k -N setup-terminal.sh

$ rg -n "pipefail" setup-terminal.sh
12:set -euo pipefail

$ fd -e sh
packages/update-packages.sh
setup-terminal.sh

$ z term          # after you've cd'd into ~/projects/my-terminal at least once
~/projects/my-terminal
```

> `cat` is **not** aliased: it stays the real `cat`, plain output without line numbers that's good for copying. Use `bat` when you want readability.

### fzf shortcuts

| Keys | Action |
|---|---|
| `Ctrl + R` | Fuzzy search through command history ⭐ |
| `Ctrl + T` | Find a file and paste its path into the command line |
| `Alt + C` | Find a folder and `cd` into it |
| `vim **<Tab>` | Fuzzy completion of paths in any command (fzf ≥ 0.48) |

### Docker aliases

| Alias | Command |
|---|---|
| `d` | `docker` |
| `dc` | `docker compose` |
| `dcu` | `docker compose up -d` |
| `dcd` | `docker compose down` |
| `dcl` | `docker compose logs -f` |
| `dps` | `docker ps` as a table: name, status, ports |
| `dlog` | `docker logs` colored with bat, or JSON logs as readable lines with `-j` ([see below](#dlog-readable-container-logs)) |
| `lzd` | `lazydocker` |

```text
$ dps
NAMES        STATUS          PORTS
api-db-1     Up 2 hours      0.0.0.0:5432->5432/tcp
api-web-1    Up 2 hours      0.0.0.0:8000->8000/tcp
```

`Tab` completes container names and options for `docker` itself too (`docker logs api-<Tab>`), because the zsh block loads docker-ce's completion.

### `dlog`: readable container logs

```bash
dlog api-web-1                 # whole log in the pager: /error to search, q to quit
dlog --tail 50 api-web-1       # only the last 50 lines
dlog --since 10m api-web-1     # last 10 minutes
dlog -f --tail 20 api-web-1    # live (follow) until Ctrl+C, without the pager
dlog -f api-<Tab>              # Tab completes container names and options

# JSON logs (one JSON object per line, like uvicorn/structlog/most services):
dlog -j api-web-1              # one readable line per entry, level colored
dlog --level error api-web-1   # only errors (implies -j); also warning, info, debug, critical
dlog -j --extra api-web-1      # also show the remaining fields (trace_id, service.*…)
dlog -f -j --tail 20 api-web-1 # live, formatted
```

It's `docker logs <args> 2>&1 | bat -l log`, and every argument goes straight to `docker logs`. It exists because of two pitfalls:

- **`docker logs x | bat` shows nothing colored.** `docker logs` replays each line on the stream the app wrote it to, and most apps (uvicorn, Python `logging`, Node…) log to **stderr**. A pipe only carries stdout, so you need `2>&1`.
- **`-f` + the pager never shows anything.** The pager waits for the input to end, and with `-f` it never does. `dlog` adds `--paging=never` by itself when it sees `-f`/`--follow`.

To filter instead: `docker logs api-web-1 2>&1 | rg -i error`.

**JSON mode (`-j`)**: each JSON entry becomes `time LEVEL logger: message`, with the level colored (INFO green, WARNING yellow, ERROR red) and the less useful fields hidden unless you pass `--extra`. Lines that aren't JSON are printed unchanged, and multi-line messages such as tracebacks keep their line breaks. It understands the usual field names (`timestamp`/`time`/`ts`, `level`/`levelname`/`severity`, `logger`/`name`, `message`/`msg`):

```text
$ dlog -j --tail 3 api-web-1
2026-11-28T22:15:15.470978Z INFO  app.auth: login accepted
2026-11-28T22:15:15.856802Z INFO  uvicorn.error: Application startup complete.
2026-11-28T22:15:15.858597Z INFO  uvicorn.error: Uvicorn running on http://0.0.0.0:8000 (Press CTRL+C to quit)

$ dlog --level error api-web-1
2026-11-26T19:13:27.322934Z ERROR strawberry.execution: Query cost 106500 exceeds maximum allowed 100000.
```

Without `-f` the output goes to `less` (`q` to quit, `/` to search), and short output is printed directly. The formatter is [`config/dlog.jq`](config/dlog.jq), installed to `~/.config/my-terminal/dlog.jq`, and it also works on its own: `jq -Rr --arg level '' --arg extra 0 --arg color 1 -f ~/.config/my-terminal/dlog.jq some.log`.

### lazydocker (`lzd`)

| Key | Action |
|---|---|
| `↑` `↓` `←` `→` | Move between panels / containers |
| `[` `]` | Switch tab (logs, stats, config…) |
| `x` | **Menu with every action** |
| `r` / `s` / `d` | Restart / stop / remove |
| `q` | Quit |

### Git: `lg` (lazygit) and delta

**lazygit**: run `lg` inside any repo. It's by the same author as lazydocker and works the same way: panels, arrows, and `x` for the menu of every action.

| Key | Action |
|---|---|
| `↑` `↓` / `←` `→` | Move inside a panel / switch panels (Status, Files, Branches, Commits, Stash) |
| `space` | **Stage / unstage** the file. Press `enter` on a file to stage **single lines or hunks** |
| `c` | Commit (opens the message box) |
| `P` / `p` | Push / pull |
| `n` (Branches) | New branch; `space` checks it out |
| `s` / `r` / `e` (Commits) | Squash into the commit below / reword / edit (interactive rebase, visually) |
| `z` | Undo the last action (uses the reflog) |
| `x` | **Menu with every action** · `?` all keys · `q` quit |

On a merge conflict, open the file with `enter`, then `space` picks the hunk under the cursor (ours/theirs) and `b` keeps both.

**delta** has no command of its own. The script sets it as **git's pager** (`~/.gitconfig`), so `git diff`, `git show`, `git log -p`, `git blame` and `git add -p` are shown through it automatically:

- Syntax highlighting of each file's language (the same engine as bat)
- Changes highlighted **within the line** (word level), not just whole lines in red/green
- Line numbers; `n` / `N` jump to the next / previous file in long diffs
- Two columns on demand: `git -c delta.side-by-side=true diff` (just once) or `git config --global delta.side-by-side true` (always; cramped in narrow terminals)

```text
$ git diff                                  # same command as always, now readable
$ git -c delta.side-by-side=true diff       # two columns, just this once
$ git log -p --follow setup-terminal.sh     # history of a file, with highlighted diffs
```

**Inside lazygit, too.** By default lazygit shows git's plain red/green diff. The script writes `~/.config/lazygit/config.yml` so its diff panel uses delta as well, with **two renderers you cycle with `|`**:

```yaml
# Managed by setup-terminal.sh — re-run the script to regenerate (a backup is kept).
# Delete the first line if you want to customize this file: the script then leaves it alone.
git:
  diffRenderers:            # press | in lazygit to cycle between them
    - name: delta           # side by side only when the diff panel is wide enough
      command: delta --{{colorScheme}} --paging=never {{if gt .width 160}}--side-by-side{{end}}
    - name: git default
      type: rawGit
```

- `--{{colorScheme}}`: lazygit passes `--dark` or `--light` according to your terminal background.
- `{{if gt .width 160}}--side-by-side{{end}}`: two columns **only** when the diff panel is wider than 160 columns (a maximized window); otherwise a single column.
- `|` switches to git's raw diff and back.
- If you already have your own `config.yml`, the script leaves it alone. Add the `git.diffRenderers` block above to it yourself (details in [lazygit's docs](https://github.com/jesseduffield/lazygit/blob/master/docs/Custom_DiffRenderers.md)).

What delta's output looks like (here without colors; in the terminal the code is highlighted and the changed part of each line stands out):

```text
Δ a.py
────────────────────────────────────────────
─────┐
• 1: │
─────┘
  1 ⋮    │def f(x):
  2 ⋮    │    return x + 1
    ⋮  1 │def f(x, y=2):
    ⋮  2 │    return x + y
```

The script also sets `merge.conflictStyle zdiff3`, so conflict markers include the **common ancestor**. You can see what both sides changed *from*:

```text
<<<<<<< HEAD
Y
||||||| 34bdc3f      ← what the line was before both changes
b
=======
X
>>>>>>> x
```

> Your own `~/.gitconfig` settings win. If one of those keys is already set to something else (e.g. `core.pager = less`), the script leaves it, warns, and tells you the command to switch. It backs up `~/.gitconfig` before changing anything.

### Typing: suggestions and coloring

- **Suggestions (zsh-autosuggestions)**: as you type, the rest of a matching command from your history appears **in gray** after the cursor.
  - `→` or `End`: accept the whole suggestion
  - `Ctrl+→`: accept just the next word
  - Keep typing to ignore it
- **Coloring (zsh-syntax-highlighting)**: the command turns **green** if it exists and **red** if it doesn't (a typo like `gti`), *before* you press Enter. Strings, paths and options get their own colors.

```text
$ echo ho▌la-mundo        ← "la-mundo" in gray: you ran `echo hola-mundo` before; → accepts it
$ gti status             ← "gti" in red: no such command
```

If the gray suggestion is hard to see with your terminal's theme, add `ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=244'` (a lighter gray) to `~/.zshrc` **above** the managed block.

### Disk space: `duf` and `ncdu`

```bash
duf              # every mounted disk: size, used, free, % as a colored table
duf /home        # just the filesystem that contains /home
ncdu ~           # walk your home folder sorted by size: ↑↓ move, → enter, ← back, d delete, q quit
ncdu -x /        # whole root filesystem without crossing into other mounts
```

`df` and `du` are untouched (no aliases), just like `cat`. On **WSL**, `ncdu ~` is the quickest way to find what's bloating the virtual disk.

### zsh basics included

- **History**: 10,000 entries, shared between open terminals, no duplicates.
- **Completion**: `Tab` opens a menu you can move through with the arrow keys, and matching is case-insensitive (`cd doc<Tab>` → `Documents`).
- **Keys**: emacs mode plus the keys zsh leaves unbound by default (without them, `Ctrl+→` prints `;5C`):

| Keys | Action |
|---|---|
| `Ctrl+→` / `Ctrl+←` (or `Alt+→` / `Alt+←`) | Jump one word forward / back |
| `Home` / `End` (or `Ctrl+A` / `Ctrl+E`) | Start / end of the line |
| `Delete` / `Ctrl+Delete` | Delete the character / the word under the cursor |
| `Ctrl+W` | Delete the word before the cursor |
| `Ctrl+U` | Delete the whole line |

### Middle-click paste (GNOME)

On GNOME the script turns on middle-click paste, which recent versions ship turned off. Linux has **two clipboards**:

| | Filled by… | Pasted with… |
|---|---|---|
| **Primary selection** | Just **selecting** text with the mouse | **Middle click** |
| **Clipboard** | `Ctrl+C` / `Ctrl+Shift+C` in the terminal / "Copy" | `Ctrl+V` / `Ctrl+Shift+V` in the terminal |

So: select text here, middle-click there, with no copying needed. Middle click pastes the last thing you **selected**, not what you copied with `Ctrl+C`, and GNOME has no setting to change that. GTK apps such as Ptyxis follow the setting. Firefox has its own (`middlemouse.paste` in `about:config`), and Chrome/Electron apps may not follow it.

---

## 🔄 Updating the bundled packages

Run this on a machine **with** internet access. It downloads the latest official releases, checks each against the checksum the project publishes, and rewrites `packages/` (`SHA256SUMS`, `VERSIONS`):

```bash
packages/update-packages.sh                          # latest versions
STARSHIP_VERSION=v1.27.0 packages/update-packages.sh # pin one (also LAZYDOCKER_VERSION, LAZYGIT_VERSION, NERDFONTS_VERSION)
git add packages && git commit -m "Update bundled packages"
```

```text
$ packages/update-packages.sh
==> starship v1.27.0
  ✓ starship.tar.gz verified (10c8eb4cb3b761d9bf59ea828444c2dab36c900b7d69a69e08814b286969df89)
==> lazydocker v0.25.2
  ✓ lazydocker.tar.gz verified (0d9dbfc26068b218e7ed84b104748cadc6e3cf733c0afd35465306fb39b9523c)
==> lazygit v0.66.3
  ✓ lazygit.tar.gz verified (0a23f429a95f0d09db298b3c291536d818de066aa5a85c255806f0490ff6656b)
==> JetBrainsMono Nerd Font v3.5.1
  ✓ font.tar.xz verified (04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf)

# name        version   source (generated by update-packages.sh on 2026-11-29)
starship      v1.27.0   https://github.com/starship/starship/releases/download/v1.27.0/starship-x86_64-unknown-linux-musl.tar.gz
lazydocker    v0.25.2   https://github.com/jesseduffield/lazydocker/releases/download/v0.25.2/lazydocker_0.25.2_Linux_x86_64.tar.gz
lazygit       v0.66.3   https://github.com/jesseduffield/lazygit/releases/download/v0.66.3/lazygit_0.66.3_linux_x86_64.tar.gz
nerd-font     v3.5.1    https://github.com/ryanoasis/nerd-fonts/releases/download/v3.5.1/JetBrainsMono.tar.xz

Done. Review with 'git status' and commit packages/.
```

Then on each machine: `git pull && ./setup-terminal.sh`. Re-running replaces the binaries in `~/.local/bin` with the new versions.

Each update adds about 24 MB to the git history. To add another tool that isn't in dnf/apt, add it to `update-packages.sh` (download + checksum) and to `install_bundled` in `setup-terminal.sh`.

---

## 🧯 Troubleshooting

### Squares `□` instead of icons
The terminal isn't using the Nerd Font. The script installs it, but **you have to select it** in your terminal's font settings: **JetBrainsMono Nerd Font**. Use **JetBrainsMono Nerd Font Mono** if your terminal wants strictly monospaced fonts.

- **Linux desktop** (GNOME Terminal, Ptyxis, Konsole…): Preferences → Profile → Font. If it isn't listed yet, run `fc-cache -f` or log out and back in.
- **WSL / Windows Terminal**: Windows Terminal only uses fonts **installed on Windows**. The script prints the command to open the folder:
  ```bash
  explorer.exe "$(wslpath -w ~/.local/share/fonts/JetBrainsMonoNerdFont)"
  ```
  Select the `.ttf` files → right-click → **Install**, then go to Settings → Ubuntu → Appearance → Font face → `JetBrainsMono Nerd Font`.
- **Over SSH**: the font has to be on the machine you connect **from**, not on the server.
- Can't change the font? Re-run with `./setup-terminal.sh --no-icons --skip-packages`.

### The prompt doesn't change
- `command -v starship` prints nothing → open a new terminal (`~/.local/bin` is added to `PATH` by the zsh block), or check the `Bundled packages` step in the script output.
- It still shows `user@host` on two lines → re-run the script, which disables `promptinit`/`adam1`. If you initialize Starship elsewhere in your `.zshrc`, remove that line: the managed block already does it, and it does it last.

### `!` package not available
That package isn't in your configured repositories, so the script skips it and doesn't set its alias. Check with `dnf info <pkg>` / `apt-cache policy <pkg>`. On Ubuntu, `eza` and recent tools are in **universe** (`sudo add-apt-repository universe`).

### `✗ Bundled packages failed the checksum check`
A file in `packages/` doesn't match `SHA256SUMS`. Check `git status` / `git diff --stat packages/`, then restore it with `git checkout -- packages/` (or clone again if the download came out truncated). Don't edit `SHA256SUMS` by hand: regenerate everything with `packages/update-packages.sh`.

### A key prints junk (`;5C`, `~`, `[H`…) instead of acting
That key's escape sequence isn't bound. Press `Ctrl+V` and then the key to see the sequence your terminal sends, e.g. `^[[1;5C`. Then add a `bindkey '<sequence>' <action>` line **above** the managed block in `~/.zshrc` (or add it to the script's block so every machine gets it).

### `Tab` doesn't complete docker containers
Open a new terminal, since completions load on shell startup. If it still fails, delete the stale cache with `rm ~/.zcompdump*` and open another one. The completion file comes with `docker-ce-cli` (`/usr/share/zsh/vendor-completions/_docker`). Fedora's own `docker`/`moby-engine` packages put it elsewhere, and the zsh block doesn't handle that case.

### Middle click doesn't paste
Check with `gsettings get org.gnome.desktop.interface gtk-enable-primary-paste`, which must say `true`. Also make sure you *selected* something first (see [Middle-click paste](#middle-click-paste-gnome)). In browsers it's a per-app setting.

### `apt` / `dnf` fails behind a proxy
Configure the proxy for the package manager, not just the shell:
- apt: `/etc/apt/apt.conf.d/95proxy` → `Acquire::http::Proxy "http://proxy:8080";`
- dnf: `/etc/dnf/dnf.conf` → `proxy=http://proxy:8080`

If the proxy does TLS inspection (SSL errors in `apt`, `git`, `npm`…), install the company's root CA:

```bash
# Ubuntu/Debian
sudo cp company-root-ca.crt /usr/local/share/ca-certificates/ && sudo update-ca-certificates
# Fedora
sudo cp company-root-ca.crt /etc/pki/ca-trust/source/anchors/ && sudo update-ca-trust
```

Without any access to the repositories, `./setup-terminal.sh --skip-packages` still installs Starship, lazydocker, the font and the config.

### Undo
```bash
# Restore the previous config from the most recent backups
cp ~/.zshrc.bak.<timestamp> ~/.zshrc
cp ~/.config/starship.toml.bak.<timestamp> ~/.config/starship.toml
# or just delete the managed block in ~/.zshrc (from "# >>> my-terminal >>>" to "# <<< my-terminal <<<")

rm -f ~/.local/bin/{starship,lazydocker,lazygit}                  # bundled binaries
rm -r ~/.local/share/fonts/JetBrainsMonoNerdFont && fc-cache -f   # bundled font
chsh -s /bin/bash                                                 # back to bash
gsettings reset org.gnome.desktop.interface gtk-enable-primary-paste   # GNOME default for middle click
for k in core.pager interactive.diffFilter delta.navigate delta.line-numbers merge.conflictStyle; do
  git config --global --unset "$k"                                  # git back to its default pager
done                                                              # (or restore ~/.gitconfig.bak.<timestamp>)
rm ~/.config/lazygit/config.yml                                   # lazygit back to git's plain diff
sudo dnf remove bat eza fzf ripgrep fd-find zoxide git-delta lazygit \
  zsh-autosuggestions zsh-syntax-highlighting jq duf ncdu       # Fedora (or: sudo apt remove ...)
rm -r ~/.config/my-terminal                                       # dlog's formatter
```

---

Tested on **Fedora 44** and **Ubuntu 24.04** (clean containers, as root and as a user with `sudo`, also with no network). The script needs `bash`, coreutils, `tar`, `awk` and the distro's package manager.

### Licenses
Bundled third-party software keeps its own license: Starship, ISC ([`packages/LICENSE-starship`](packages/LICENSE-starship)); lazydocker and lazygit, MIT (`LICENSE` inside their archives); JetBrainsMono Nerd Font, SIL OFL 1.1 (`OFL.txt` inside the archive, also installed next to the fonts).
