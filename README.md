# 🐧 WSL Dev Setup Cheatsheet

My terminal setup for Ubuntu on WSL (also works on plain Ubuntu/Debian): **zsh + Starship + modern CLI tools**.

> Tested on Ubuntu 24.04+ (WSL2). Older releases may not ship `eza` or a recent enough `fzf` in apt.

---

## ⚡ Quick install

```bash
# 1. Base packages + modern CLI tools
sudo apt update && sudo apt upgrade -y
sudo apt install -y build-essential curl wget unzip git zsh starship \
  bat eza fzf ripgrep fd-find zoxide

# 2. Make zsh the default shell
chsh -s "$(which zsh)"

# 3. Aliases + tool init (append to ~/.zshrc)
cat >> ~/.zshrc << 'EOF'

# --- Modern CLI tools ---
alias ls='eza --icons'
alias ll='eza -la --icons --git'
alias cat='batcat --paging=never'
alias fd='fdfind'
eval "$(zoxide init zsh)"
source <(fzf --zsh)

# --- Prompt (keep this LAST) ---
eval "$(starship init zsh)"
EOF

# 4. Reload
exec zsh
```

Then add the [Starship config](#-starship-prompt) and set up [Windows Terminal](#-windows-terminal).

### 🎩 Fedora variant

```bash
sudo dnf install -y zsh eza fzf fd-find zoxide bat
chsh -s "$(which zsh)"

# Starship & lazydocker are not in Fedora repos → install to ~/.local/bin
mkdir -p ~/.local/bin
curl -sS https://starship.rs/install.sh | sh -s -- -y -b ~/.local/bin
```

Differences vs Ubuntu: `bat` and `fd` keep their names (no `batcat`/`fdfind` aliases needed), and `~/.local/bin` must be in `PATH` (`export PATH="$HOME/.local/bin:$PATH"` at the top of `~/.zshrc`).
Nerd Font on Linux desktop: extract it into `~/.local/share/fonts/`, run `fc-cache -f`, then pick it in your terminal's preferences.

---

## 🪟 Windows Terminal

| Setting | Where | Value |
|---|---|---|
| **Nerd Font** (needed for icons) | Install on **Windows** from [nerdfonts.com](https://www.nerdfonts.com/) → Settings → Ubuntu → Appearance → Font face | `JetBrainsMono Nerd Font` |
| **Start in Linux home** instead of `/mnt/c/...` | Settings → Ubuntu → Command line | `wsl.exe -d Ubuntu --cd ~` |
| **Color scheme** (if colors look washed out) | Settings → Ubuntu → Appearance → Color scheme | `One Half Dark` / `Campbell` |

> Fonts installed inside Ubuntu do **not** affect Windows Terminal — it uses Windows fonts.

---

## 🚀 Starship prompt

Single-line prompt, no user/host, shows git branch & status, language versions and slow-command duration.

```
~/projects/my-project/src  main !2 ?1 🐍 v3.12.3 (.venv) 3s ❯
```

Create `~/.config/starship.toml`:

```bash
mkdir -p ~/.config
cat > ~/.config/starship.toml << 'EOF'
add_newline = false
format = "$directory$git_branch$git_state$git_status$nodejs$python$cmd_duration$character"

[directory]
style = "bold cyan"
truncation_length = 0     # 0 = always show the full path
truncate_to_repo = false
read_only = " 🔒"

[git_branch]
format = "[$symbol$branch]($style) "
symbol = " "            # use "on " if you don't have a Nerd Font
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
EOF
```

### Prompt legend

| Symbol | Meaning |
|---|---|
| `!2` | 2 modified files |
| `?1` | 1 untracked file |
| `+3` | 3 staged files |
| `⇡1` / `⇣1` | commits ahead / behind remote |
| `🐍 v3.x` | Python project detected (`pyproject.toml`, `requirements.txt`, `*.py`…) |
| `3s` | last command took > 2s |
| `❯` green / red | last command succeeded / failed |

> 🔍 `starship explain` tells you what every part of the prompt is.

---

## 🧰 CLI tools cheatsheet

| Command | Replaces | Try it |
|---|---|---|
| `ls` / `ll` → **eza** | `ls` | `ll` shows permissions, size and **git status per file** |
| `cat` → **bat** | `cat` | Syntax highlighting, line numbers, git change markers |
| `rg` → **ripgrep** | `grep` | `rg "import"` · `rg "def " -t py` (respects `.gitignore`) |
| `fd` → **fd-find** | `find` | `fd compose` · `fd -e py` |
| `z` → **zoxide** | `cd` | `z myproj` → jumps to `~/projects/my-project` (learns as you `cd`) |
| **fzf** | — | Fuzzy finder, see shortcuts below |

### fzf shortcuts

| Keys | Action |
|---|---|
| `Ctrl + R` | Fuzzy search command history ⭐ |
| `Ctrl + T` | Find a file and paste its path |
| `Alt + C` | Find a folder and `cd` into it |

---

## 🐳 Docker

### Aliases (`~/.zshrc`)

```bash
alias d='docker'
alias dc='docker compose'
alias dcu='docker compose up -d'
alias dcd='docker compose down'
alias dcl='docker compose logs -f'
alias dps='docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
alias lzd='lazydocker'
```

### Running compose containers in the prompt

Shows `🐳 3 up` when you're in a folder with a compose file and its containers are running. Add to `starship.toml` and put `${custom.compose}` after `$git_status` in `format`:

```toml
[custom.compose]
detect_files = ["docker-compose.yml", "docker-compose.yaml", "compose.yml", "compose.yaml"]
command = 'n=$(docker compose ps -q 2>/dev/null | wc -l); [ "$n" -gt 0 ] && echo "$n up"'
shell = ["bash", "--noprofile", "--norc"]
format = "([🐳 $output]($style) )"
style = "bold blue"
```

> Runs `docker compose ps` on each prompt in those folders (~100–300 ms). Add `command_timeout = 1000` at the top if you get timeout warnings.

### lazydocker — Docker Desktop in your terminal

```bash
# Download the Linux_x86_64 tarball from GitHub releases (or via browser if a proxy blocks it)
TAG=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/jesseduffield/lazydocker/releases/latest | sed 's#.*/tag/v##')
curl -fsSL "https://github.com/jesseduffield/lazydocker/releases/download/v${TAG}/lazydocker_${TAG}_Linux_x86_64.tar.gz" \
  | tar -xz -C ~/.local/bin lazydocker
```

| Key | Action |
|---|---|
| `↑` `↓` `←` `→` | Move between panels / containers |
| `[` `]` | Switch tab (logs, stats, config…) |
| `x` | **Menu with every action** |
| `r` / `s` / `d` | Restart / stop / remove |
| `q` | Quit |

---

## 🧯 Troubleshooting

### Prompt still shows `user@host` on two lines
That's zsh's `adam1` theme overriding Starship. Disable it and make sure Starship is initialized **last**:

```bash
sed -i 's/^promptinit/# promptinit/; s/^prompt adam1/# prompt adam1/' ~/.zshrc
sed -i '/starship init zsh/d' ~/.zshrc
printf '\neval "$(starship init zsh)"\n' >> ~/.zshrc
exec zsh
```

> ⚠️ Run `echo '...' >> ~/.zshrc` commands **in the terminal** — don't paste them inside the file.

### Installer scripts fail downloading from GitHub (corporate proxy)
`curl` exit code `22` / `56` from `github.com/.../releases/...` usually means the proxy is blocking or cutting GitHub release downloads. **Prefer apt** (`sudo apt install starship`) — Ubuntu mirrors are rarely blocked.

### SSL certificate errors with `curl` / `npm` / `git`
Corporate proxy doing TLS inspection. Add the company root CA:

```bash
sudo cp company-root-ca.crt /usr/local/share/ca-certificates/
sudo update-ca-certificates
```

### Squares instead of icons
Missing Nerd Font in Windows Terminal (see [Windows Terminal](#-windows-terminal)).

---

## 💡 WSL tips

- **Keep projects in `~/`**, never in `/mnt/c/...` — the Windows filesystem is *very* slow from WSL (git, npm, builds).
- Access Linux files from Windows Explorer: `\\wsl$\Ubuntu\home\<user>`
- **Use VS Code from Windows** with the *WSL* extension: run `code .` from Ubuntu. Better than running Linux GUI editors.
- **Linux GUI apps (WSLg)** work, but Electron apps (Bruno, etc.) can have **click offset issues** with Windows display scaling > 100%. Try `--ozone-platform=wayland` or `--force-device-scale-factor=1`.
- **Reclaim disk space** — the WSL virtual disk grows but never shrinks on its own. In PowerShell:
  ```powershell
  wsl --shutdown
  wsl --manage Ubuntu --set-sparse true
  ```
- **Snap** apps bundle their own libs (big) and keep old revisions. Limit them:
  ```bash
  sudo snap set system refresh.retain=2
  ```
