#!/usr/bin/env bash
# setup-terminal.sh — zsh + Starship + modern CLI tools on Fedora or Ubuntu/Debian.
#
# Installs packages from the distro repositories (dnf / apt), plus the things
# they don't have (Starship, lazydocker, Nerd Font) from the bundled packages/
# folder of this repo. It never downloads anything from the web, so it works
# behind restrictive proxies. Safe to re-run: config goes into a marked block /
# file, with backups.
#
# Usage: ./setup-terminal.sh [--dry-run] [--no-chsh] [--no-icons] [--skip-packages] [--no-bundled] [--no-fonts]

set -euo pipefail

DRY_RUN=0
DO_CHSH=1
ICONS=1
DO_PACKAGES=1
DO_BUNDLED=1
DO_FONTS=1
DO_DESKTOP=1
DO_GIT=1

PACKAGES=(zsh git bat eza fzf ripgrep fd-find zoxide git-delta starship lazygit
          zsh-autosuggestions zsh-syntax-highlighting jq duf ncdu)
# Taken from the repos when they have them, otherwise from packages/:
FALLBACK_BUNDLED=(starship lazygit)
REPO_INSTALL=()   # filled by install_packages, so the bundled step knows what dnf/apt will provide
MARK_BEGIN='# >>> my-terminal >>>'
MARK_END='# <<< my-terminal <<<'
ZSHRC="${ZDOTDIR:-$HOME}/.zshrc"
STARSHIP_TOML="${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG_DIR="$REPO_DIR/packages"
BIN_DIR="$HOME/.local/bin"
FONT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/JetBrainsMonoNerdFont"
FONT_FILES=(JetBrainsMonoNerdFont-{Regular,Bold,Italic,BoldItalic}.ttf
            JetBrainsMonoNerdFontMono-{Regular,Bold,Italic,BoldItalic}.ttf OFL.txt)
STAMP=$(date +%Y%m%d-%H%M%S)
# So tools installed into ~/.local/bin are found by this script too.
[[ ":$PATH:" == *":$BIN_DIR:"* ]] || export PATH="$BIN_DIR:$PATH"

# ---------- output helpers ----------
if [[ -t 1 ]]; then
  B=$'\e[1m' G=$'\e[32m' Y=$'\e[33m' R=$'\e[31m' C=$'\e[36m' N=$'\e[0m'
else
  B='' G='' Y='' R='' C='' N=''
fi
step() { printf '\n%s==> %s%s\n' "$B$C" "$*" "$N"; }
ok()   { printf '  %s✓%s %s\n' "$G" "$N" "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '%s✗ %s%s\n' "$R" "$*" "$N" >&2; exit 1; }
run()  { if ((DRY_RUN)); then printf '  [dry-run] %s\n' "$*"; else "$@"; fi; }
run_quiet() {  # output shown only if the command fails (sudo still asks its password via the tty)
  if ((DRY_RUN)); then printf '  [dry-run] %s\n' "$*"; return; fi
  local out
  # No stdin: with the output hidden, a prompt would hang invisibly; this way it fails fast and shows up.
  out=$("$@" </dev/null 2>&1) || { printf '%s\n' "$out" >&2; die "Command failed: $*"; }
}
tilde() { printf '%s' "${1/#$HOME/\~}"; }

usage() {
  cat <<EOF
Usage: $(basename "$0") [options]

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
EOF
}

while (($#)); do
  case $1 in
    -n|--dry-run)     DRY_RUN=1 ;;
    --no-chsh)        DO_CHSH=0 ;;
    --no-icons)       ICONS=0 ;;
    --skip-packages)  DO_PACKAGES=0 ;;
    --no-bundled)     DO_BUNDLED=0 ;;
    --no-fonts)       DO_FONTS=0 ;;
    --no-desktop)     DO_DESKTOP=0 ;;
    --no-git)         DO_GIT=0 ;;
    -h|--help)        usage; exit 0 ;;
    *)                usage >&2; die "Unknown option: $1" ;;
  esac
  shift
done

if [[ $EUID -eq 0 && -n ${SUDO_USER:-} ]]; then
  die "Run it as your user, without sudo — it calls sudo itself (otherwise it configures root's shell)."
fi
SUDO=''
[[ $EUID -ne 0 ]] && SUDO='sudo'

# ---------- distro detection ----------
detect_distro() {
  [[ -r /etc/os-release ]] || die "/etc/os-release not found — unsupported system."
  # shellcheck disable=SC1091
  . /etc/os-release
  case " ${ID:-} ${ID_LIKE:-} " in
    *" fedora "*)                DISTRO=fedora ;;
    *" ubuntu "*|*" debian "*)   DISTRO=debian ;;
    *) die "Unsupported distro: ${PRETTY_NAME:-$ID} (only Fedora and Ubuntu/Debian)." ;;
  esac
  ok "Detected ${PRETTY_NAME:-$ID} → using $([[ $DISTRO == fedora ]] && echo dnf || echo apt)"
  # Needed to unpack and register the bundled font (usually already present).
  if ((DO_BUNDLED && DO_FONTS && ICONS)); then
    if [[ $DISTRO == fedora ]]; then PACKAGES+=(xz fontconfig); else PACKAGES+=(xz-utils fontconfig); fi
  fi
}

pkg_installed() {
  if [[ $DISTRO == fedora ]]; then
    rpm -q "$1" >/dev/null 2>&1
  else
    dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep 'install ok installed' >/dev/null
  fi
}

# Prints the names (space-separated) of the given packages the repositories offer.
# Fedora: ONE dnf call for all of them, since each dnf call may refresh the repo
# metadata (minutes on a stale cache). NB: no `grep -q` in pipes, because with
# pipefail its early exit SIGPIPEs the producer.
pkgs_available() {
  local p
  if [[ $DISTRO == fedora ]]; then
    # Lines look like "ripgrep.x86_64  15.2.0-1.fc44  updates"; the header (localized) has no dot.
    # stdin closed + --assumeno: dnf may ask to import a repo GPG key ("Is this ok [y/N]")
    # and, with its output hidden, would wait forever for an invisible prompt.
    { dnf -q --assumeno list --available "$@" </dev/null 2>/dev/null || true; } |
      awk '$1 ~ /\./ { sub(/\.[^.]+$/, "", $1); printf "%s ", $1 }'
  else
    for p in "$@"; do
      apt-cache policy "$p" 2>/dev/null | grep 'Candidate: [^(]' >/dev/null && printf '%s ' "$p"
    done
    true
  fi
}

# ---------- 1. packages ----------
install_packages() {
  step "Packages (from $([[ $DISTRO == fedora ]] && echo 'dnf' || echo 'apt') repositories only)"
  if ((!DO_PACKAGES)); then warn "Skipped (--skip-packages)"; return; fi
  [[ -n $SUDO ]] && ! command -v sudo >/dev/null && die "sudo is required to install packages."

  local pkg not_installed=() to_install=() missing=() available
  for pkg in "${PACKAGES[@]}"; do
    if pkg_installed "$pkg"; then
      ok "$pkg already installed"
    elif in_list "$pkg" "${FALLBACK_BUNDLED[@]}" && command -v "$pkg" >/dev/null; then
      ok "$pkg already installed ($(tilde "$(command -v "$pkg")"))"   # e.g. the bundled copy
    else
      not_installed+=("$pkg")
    fi
  done
  ((${#not_installed[@]})) || return 0

  if [[ $DISTRO == debian ]]; then
    printf '  … updating apt package lists\n'
    run_quiet $SUDO apt-get update
  else
    printf '  … checking the repositories for: %s\n' "${not_installed[*]}"
    printf '    (dnf may refresh its metadata first — this can take a minute or two)\n'
  fi
  available=" $(pkgs_available "${not_installed[@]}") "

  for pkg in "${not_installed[@]}"; do
    if [[ $available == *" $pkg "* ]]; then
      to_install+=("$pkg")
    elif in_list "$pkg" "${FALLBACK_BUNDLED[@]}" && ((DO_BUNDLED)) && [[ -f $PKG_DIR/$pkg-x86_64-linux.tar.gz ]]; then
      ok "$pkg not in repos → using the bundled copy (next step)"
    else
      missing+=("$pkg")
    fi
  done

  REPO_INSTALL=("${to_install[@]}")
  if ((${#to_install[@]})); then
    printf '  → installing: %s\n' "${to_install[*]}"
    if [[ $DISTRO == fedora ]]; then
      run_quiet $SUDO dnf install -y -q "${to_install[@]}"
    else
      run_quiet $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${to_install[@]}"
    fi
    ((DRY_RUN)) || ok "installed: ${to_install[*]}"
  fi
  for pkg in "${missing[@]}"; do
    warn "$pkg is not available in your repositories — skipped (its config is only enabled if it's installed)"
  done
}

# ---------- 2. bundled packages (packages/ folder, offline) ----------
in_list() { local x=$1 y; shift; for y in "$@"; do [[ $y == "$x" ]] && return 0; done; return 1; }
bundle_version() { awk -v n="$1" '$1 == n {print $2}' "$PKG_DIR/VERSIONS" 2>/dev/null || true; }
same_file() { [[ -f $1 && -f $2 && "$(sha256sum <"$1")" == "$(sha256sum <"$2")" ]]; }

install_bundled() {
  step "Bundled packages (from $(tilde "$PKG_DIR"), no download)"
  if ((!DO_BUNDLED)); then warn "Skipped (--no-bundled)"; return; fi
  if [[ ! -f $PKG_DIR/SHA256SUMS ]]; then
    warn "packages/SHA256SUMS not found — nothing bundled (run packages/update-packages.sh)"; return
  fi
  # Refuse to install anything if a file is corrupted or was tampered with.
  local out
  out=$(cd "$PKG_DIR" && sha256sum -c SHA256SUMS 2>&1) ||
    { printf '%s\n' "$out" >&2; die "Bundled packages failed the checksum check (packages/SHA256SUMS)."; }
  ok "checksums verified (packages/SHA256SUMS)"

  if [[ $(uname -m) == x86_64 ]]; then
    install_bin starship   starship-x86_64-linux.tar.gz   starship
    install_bin lazydocker lazydocker-x86_64-linux.tar.gz lazydocker
    install_bin lazygit    lazygit-x86_64-linux.tar.gz    lazygit
  else
    warn "bundled binaries are x86_64 only — this machine is $(uname -m), skipped"
  fi

  if ((!ICONS || !DO_FONTS)); then
    warn "Nerd Font skipped ($( ((ICONS)) && echo --no-fonts || echo --no-icons ))"
  else
    install_fonts
  fi
}

install_bin() {  # name archive member-in-archive
  local name=$1 archive=$PKG_DIR/$2 member=$3 target=$BIN_DIR/$1 ver current tmp
  ver=$(bundle_version "$name")
  current=$(command -v "$name" || true)
  if ((${#REPO_INSTALL[@]})) && in_list "$name" "${REPO_INSTALL[@]}"; then
    ok "$name: comes from the repositories (previous step), bundled $ver not needed"
    return
  fi
  if [[ -n $current && $current != "$target" ]]; then
    ok "$name: using the one already at $(tilde "$current") (bundled $ver not needed)"
    return
  fi
  tmp=$(mktemp -d)
  tar -xzf "$archive" -C "$tmp" "$member"
  if same_file "$tmp/$member" "$target"; then
    ok "$name $ver already installed ($(tilde "$target"))"
  elif ((DRY_RUN)); then
    printf '  [dry-run] would install %s %s → %s\n' "$name" "$ver" "$(tilde "$target")"
  else
    mkdir -p "$BIN_DIR"
    install -m 0755 "$tmp/$member" "$target"
    ok "installed $name $ver → $(tilde "$target")"
  fi
  rm -rf "$tmp"
}

install_fonts() {
  local ver tmp f changed=0
  ver=$(bundle_version nerd-font)
  if ! command -v xz >/dev/null; then
    warn "xz not installed — can't unpack the Nerd Font, skipped"; return
  fi
  tmp=$(mktemp -d)
  tar -xJf "$PKG_DIR/JetBrainsMono-NerdFont.tar.xz" -C "$tmp" "${FONT_FILES[@]}"
  for f in "${FONT_FILES[@]}"; do
    same_file "$tmp/$f" "$FONT_DIR/$f" || changed=1
  done

  if ((!changed)); then
    ok "JetBrainsMono Nerd Font $ver already installed ($(tilde "$FONT_DIR"))"
  elif ((DRY_RUN)); then
    printf '  [dry-run] would install JetBrainsMono Nerd Font %s → %s\n' "$ver" "$(tilde "$FONT_DIR")"
  else
    mkdir -p "$FONT_DIR"
    cp "${FONT_FILES[@]/#/$tmp/}" "$FONT_DIR/"
    ok "installed JetBrainsMono Nerd Font $ver → $(tilde "$FONT_DIR") ($((${#FONT_FILES[@]} - 1)) fonts)"
    if command -v fc-cache >/dev/null; then
      fc-cache -f "$FONT_DIR" >/dev/null 2>&1 && ok "font cache refreshed (fc-cache)"
    else
      warn "fc-cache not found (fontconfig) — the font is copied but not registered yet"
    fi
  fi
  rm -rf "$tmp"

  if grep -qi microsoft /proc/sys/kernel/osrelease 2>/dev/null; then
    warn "WSL: Windows Terminal only uses fonts installed on Windows. Open the folder with"
    warn "  explorer.exe \"\$(wslpath -w $(tilde "$FONT_DIR"))\"   → select the .ttf files → right-click → Install"
    warn "  then Settings → Ubuntu → Appearance → Font face: JetBrainsMono Nerd Font"
  else
    ok "pick \"JetBrainsMono Nerd Font\" in your terminal's font settings"
  fi
}

# ---------- 3. ~/.zshrc ----------
zshrc_block() {
  local icons=''
  ((ICONS)) && icons=' --icons'
  cat <<EOF
$MARK_BEGIN
# Managed by setup-terminal.sh — re-run the script to update; edits inside this block are overwritten.

# --- PATH ---
[[ ":\$PATH:" == *":\$HOME/.local/bin:"* ]] || export PATH="\$HOME/.local/bin:\$PATH"

# --- History ---
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt share_history hist_ignore_all_dups inc_append_history

# --- Completion & keys ---
# docker-ce puts its zsh completion in the Debian path, which Fedora's zsh doesn't search.
[[ -d /usr/share/zsh/vendor-completions ]] && fpath=(/usr/share/zsh/vendor-completions \$fpath)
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
  alias ls='eza$icons'
  alias ll='eza -la$icons --git'
fi
if command -v batcat >/dev/null && ! command -v bat >/dev/null; then
  alias bat='batcat'                         # Debian/Ubuntu package name (cat stays the real cat)
fi
if command -v fdfind >/dev/null && ! command -v fd >/dev/null; then
  alias fd='fdfind'                          # Debian/Ubuntu package name
fi
command -v zoxide >/dev/null && eval "\$(zoxide init zsh)"
if command -v fzf >/dev/null; then
  if fzf --zsh >/dev/null 2>&1; then
    source <(fzf --zsh)
  else                                       # fzf < 0.48 (e.g. Ubuntu 24.04)
    for f in /usr/share/doc/fzf/examples/key-bindings.zsh /usr/share/fzf/shell/key-bindings.zsh; do
      [[ -r \$f ]] && { source "\$f"; break; }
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
  while ((\$#)); do
    case \$1 in
      -j|--json)  json=1 ;;
      --level)    json=1; level=\$2; shift ;;
      --level=*)  json=1; level=\${1#*=} ;;
      --extra)    json=1; extra=1 ;;
      -f|--follow) follow=1; args+=(\$1) ;;
      *)          args+=(\$1) ;;
    esac
    shift
  done
  if ((json)) && command -v jq >/dev/null; then
    [[ -t 1 ]] && color=1
    local -a jqcmd=(jq -Rr --unbuffered --arg level "\$level" --arg extra \$extra --arg color \$color
                    -f "\${XDG_CONFIG_HOME:-\$HOME/.config}/my-terminal/dlog.jq")
    if ((follow)) || [[ ! -t 1 ]]; then
      docker logs "\${args[@]}" 2>&1 | "\${jqcmd[@]}"
    else
      docker logs "\${args[@]}" 2>&1 | "\${jqcmd[@]}" | less -RFX
    fi
    return
  fi
  command -v bat >/dev/null || b=batcat      # Debian/Ubuntu name
  command -v \$b >/dev/null || { docker logs "\${args[@]}"; return; }
  if ((follow)); then
    docker logs "\${args[@]}" 2>&1 | \$b -l log --paging=never
  else
    docker logs "\${args[@]}" 2>&1 | \$b -l log
  fi
}
_dlog() {  # Tab: options + container names
  _arguments '(-f --follow)'{-f,--follow}'[stream live]' '(-j --json)'{-j,--json}'[JSON logs, one line per entry]' \\
             '--level[only entries of this level (implies -j)]:level:(debug info warning error critical)' \\
             '--extra[also show the remaining JSON fields (implies -j)]' \\
             '--tail[number of lines]:lines' '--since[since, e.g. 10m or 2h]:time' '*:container:->container'
  if [[ \$state == container ]]; then
    local -a containers
    containers=(\${(f)"\$(docker ps -a --format '{{.Names}}' 2>/dev/null)"})
    _describe container containers
  fi
}
compdef _dlog dlog

# --- Prompt ---
command -v starship >/dev/null && eval "\$(starship init zsh)"

# --- Plugins: suggestions from history (→ accepts) and command coloring ---
# zsh-syntax-highlighting must be sourced LAST, after every widget/key binding.
[[ -r /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]] &&
  source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
[[ -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] &&
  source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
$MARK_END
EOF
}

# Writes $2 (temp file) to $1 if it differs, backing up the old version.
apply_file() {
  local target=$1 new=$2 label
  label=$(tilde "$target")
  # Plain bash comparison: cmp/diff (diffutils) aren't in minimal images.
  if [[ -f $target && "$(<"$new")" == "$(<"$target")" ]]; then
    ok "$label already up to date"
  elif ((DRY_RUN)); then
    if [[ -f $target ]]; then
      printf '  [dry-run] would update %s (backup → %s.bak.%s)\n' "$label" "$label" "$STAMP"
      command -v diff >/dev/null && diff -u "$target" "$new" | sed -n '3,$p' | sed 's/^/      /' || true
    else
      printf '  [dry-run] would create %s\n' "$label"
    fi
  else
    if [[ -f $target ]]; then
      cp -p "$target" "$target.bak.$STAMP"
      cat "$new" >"$target"
      ok "updated $label (backup: $(tilde "$target.bak.$STAMP"))"
    else
      mkdir -p "$(dirname "$target")"
      cat "$new" >"$target"
      ok "created $label"
    fi
  fi
  rm -f "$new"
}

configure_zshrc() {
  step "zsh config ($(tilde "$ZSHRC"))"
  local tmp
  tmp=$(mktemp)
  if [[ -f $ZSHRC ]]; then
    # Drop the previous managed block and trailing blank lines; disable the adam1
    # prompt theme, which overrides Starship.
    awk -v b="$MARK_BEGIN" -v e="$MARK_END" '
      $0 == b { skip = 1; next }
      $0 == e { skip = 0; next }
      skip    { next }
      /^[[:space:]]*(promptinit|prompt adam1)([[:space:]]|$)/ { $0 = "# " $0 "  # disabled by setup-terminal.sh" }
      $0 == "" { blank++; next }
      { while (blank > 0) { print ""; blank-- } print }
    ' "$ZSHRC" >"$tmp"
    [[ -s $tmp ]] && printf '\n' >>"$tmp"
  fi
  zshrc_block >>"$tmp"
  apply_file "$ZSHRC" "$tmp"

  # Formatter used by `dlog -j` (kept as a file: jq code is unreadable inside a heredoc).
  tmp=$(mktemp)
  cat "$REPO_DIR/config/dlog.jq" >"$tmp"
  apply_file "${XDG_CONFIG_HOME:-$HOME/.config}/my-terminal/dlog.jq" "$tmp"
}

# ---------- 4. starship.toml ----------
starship_toml() {
  local branch_symbol=' ' node_symbol=' '
  ((ICONS)) || { branch_symbol='on '; node_symbol='node '; }
  cat <<EOF
# Managed by setup-terminal.sh — re-run the script to regenerate (a backup is kept).
add_newline = false
command_timeout = 1000
format = "\$hostname\$directory\$git_branch\$git_state\$git_status\${custom.compose}\$nodejs\$python\$cmd_duration\$character"

[hostname]
ssh_only = false          # always show it, not only over SSH
format = "[\$ssh_symbol\$hostname](\$style) "
style = "bold green"

[directory]
style = "bold cyan"
truncation_length = 1     # only the current folder, not the full path
truncate_to_repo = false
read_only = " 🔒"

[git_branch]
format = "[\$symbol\$branch](\$style) "
symbol = "$branch_symbol"
style = "bold purple"

[git_status]
format = '([\$all_status\$ahead_behind](\$style) )'
style = "bold red"
modified = "!\${count}"
untracked = "?\${count}"
staged = "+\${count}"

[git_state]
style = "bold yellow"

[nodejs]
format = "[\$symbol(\$version)](\$style) "
symbol = "$node_symbol"
style = "bold green"

[python]
format = '[\$symbol(\$version )(\(\$virtualenv\) )](\$style)'
style = "bold yellow"

[cmd_duration]
min_time = 2000
format = "[\$duration](\$style) "
style = "bold yellow"

[character]
success_symbol = "[❯](bold green)"
error_symbol = "[❯](bold red)"

# Running containers of the compose project in the current folder: "🐳 3 up"
[custom.compose]
detect_files = ["docker-compose.yml", "docker-compose.yaml", "compose.yml", "compose.yaml"]
command = 'n=\$(docker compose ps -q 2>/dev/null | wc -l); [ "\$n" -gt 0 ] && echo "\$n up"'
shell = ["bash", "--noprofile", "--norc"]
format = "([🐳 \$output](\$style) )"
style = "bold blue"
EOF
}

configure_starship() {
  step "Starship prompt ($(tilde "$STARSHIP_TOML"))"
  local tmp
  tmp=$(mktemp)
  starship_toml >"$tmp"
  apply_file "$STARSHIP_TOML" "$tmp"
  command -v starship >/dev/null || ((DRY_RUN)) ||
    warn "starship is not installed — the config is ready for when it is (the prompt stays as is meanwhile)"
}

# ---------- 5. login shell ----------
change_shell() {
  step "Login shell"
  if ((!DO_CHSH)); then warn "Skipped (--no-chsh)"; return; fi
  local zsh_path current
  zsh_path=$(command -v zsh || true)
  if [[ -z $zsh_path ]]; then
    ((DRY_RUN)) && { printf '  [dry-run] would run: chsh -s /usr/bin/zsh\n'; return; }
    warn "zsh is not installed — can't change the shell"; return
  fi
  current=$(getent passwd "$(id -un)" | cut -d: -f7)
  if [[ $current == "$zsh_path" || $(basename "$current") == zsh ]]; then
    ok "already zsh ($current)"
  elif command -v chsh >/dev/null; then
    # Not fatal: chsh asks for your password and a typo shouldn't abort the whole setup.
    if run chsh -s "$zsh_path"; then
      ((DRY_RUN)) || ok "login shell → $zsh_path (log out and back in to apply)"
    else
      warn "chsh failed — run it yourself later: chsh -s $zsh_path"
    fi
  else
    warn "chsh not found — run: sudo usermod -s $zsh_path $(id -un)"
  fi
}

# ---------- 6. git: delta as pager ----------
configure_git() {
  step "Git config (~/.gitconfig + lazygit)"
  if ((!DO_GIT)); then warn "Skipped (--no-git)"; return; fi
  if ! command -v git >/dev/null; then warn "git not installed — skipped"; return; fi
  if ! command -v delta >/dev/null && ! { ((${#REPO_INSTALL[@]})) && in_list git-delta "${REPO_INSTALL[@]}"; }; then
    warn "delta not installed — git keeps its default pager"; return
  fi

  # zdiff3 conflict markers need git >= 2.35 (Ubuntu 22.04 has 2.34): fall back to diff3.
  local conflict=zdiff3 gitver
  gitver=$(git version | awk '{print $3}')
  [[ $(printf '%s\n' 2.35 "$gitver" | sort -V | head -1) == 2.35 ]] || conflict=diff3

  local -a settings=(
    core.pager             delta                 # git diff/show/log -p/blame go through delta
    interactive.diffFilter "delta --color-only"  # also git add -p
    delta.navigate         true                  # n / N jump between files
    delta.line-numbers     true
    merge.conflictStyle    "$conflict"           # conflicts also show the common ancestor
  )
  local i key want have changed=0 kept=0
  for ((i = 0; i < ${#settings[@]}; i += 2)); do
    key=${settings[i]} want=${settings[i+1]}
    have=$(git config --global --get "$key" || true)
    if [[ $have == "$want" ]]; then
      continue
    elif [[ -n $have ]]; then
      warn "$key is already '$have' — left as is (to use mine: git config --global $key '$want')"; kept=1
    else
      if ((!changed && !DRY_RUN)) && [[ -f $HOME/.gitconfig ]]; then
        cp -p "$HOME/.gitconfig" "$HOME/.gitconfig.bak.$STAMP"
        ok "backup: $(tilde "$HOME/.gitconfig.bak.$STAMP")"
      fi
      run git config --global "$key" "$want"
      ((DRY_RUN)) || ok "$key = $want"
      changed=1
    fi
  done
  ((changed || kept)) || ok "delta already configured as git's pager"
  configure_lazygit
}

# lazygit shows git's raw diff unless told otherwise: make it use delta too.
LAZYGIT_MARK='# Managed by setup-terminal.sh'
lazygit_config() {
  cat <<'EOF'
# Managed by setup-terminal.sh — re-run the script to regenerate (a backup is kept).
# Delete the first line if you want to customize this file: the script then leaves it alone.
git:
  diffRenderers:            # press | in lazygit to cycle between them
    - name: delta           # side by side only when the diff panel is wide enough
      command: delta --{{colorScheme}} --paging=never {{if gt .width 160}}--side-by-side{{end}}
    - name: git default
      type: rawGit
EOF
}

configure_lazygit() {
  local target="${XDG_CONFIG_HOME:-$HOME/.config}/lazygit/config.yml" tmp
  if ! command -v lazygit >/dev/null && ! { ((${#REPO_INSTALL[@]})) && in_list lazygit "${REPO_INSTALL[@]}"; } &&
     ! [[ -f $PKG_DIR/lazygit-x86_64-linux.tar.gz ]]; then
    return
  fi
  # lazygit creates an empty config.yml on first launch: that one isn't "yours".
  if [[ -f $target ]] && grep -q '[^[:space:]]' "$target" && [[ $(head -1 "$target") != "$LAZYGIT_MARK"* ]]; then
    warn "$(tilde "$target") is your own file — left as is (see the README to add delta to it)"
    return
  fi
  tmp=$(mktemp)
  lazygit_config >"$tmp"
  apply_file "$target" "$tmp"
}

# ---------- 7. desktop settings (GNOME) ----------
configure_desktop() {
  step "Desktop settings"
  if ((!DO_DESKTOP)); then warn "Skipped (--no-desktop)"; return; fi
  if [[ ${XDG_CURRENT_DESKTOP:-} != *GNOME* ]] || ! command -v gsettings >/dev/null; then
    ok "not a GNOME session — nothing to change"; return
  fi
  # Middle click pastes the PRIMARY selection (last selected text). Recent GNOME
  # versions turn it off by default.
  local schema=org.gnome.desktop.interface key=gtk-enable-primary-paste current
  if ! current=$(gsettings get "$schema" "$key" 2>/dev/null); then
    warn "$key doesn't exist in this GNOME version — skipped"; return
  fi
  if [[ $current == true ]]; then
    ok "middle-click paste already enabled"
  elif run gsettings set "$schema" "$key" true; then
    ((DRY_RUN)) || ok "middle-click paste enabled ($key: false → true)"
  else
    warn "couldn't change it (no desktop session?) — run: gsettings set $schema $key true"
  fi
}

# ---------- summary ----------
summary() {
  step "Summary"
  local tool bin
  for tool in zsh starship eza bat fzf rg fd zoxide jq duf ncdu git delta lazygit lazydocker; do
    bin=$tool
    [[ $tool == bat ]] && ! command -v bat >/dev/null && command -v batcat >/dev/null && bin=batcat
    [[ $tool == fd ]] && ! command -v fd >/dev/null && command -v fdfind >/dev/null && bin=fdfind
    if command -v "$bin" >/dev/null; then
      local v
      v=$("$bin" --version 2>/dev/null | grep -m1 -E "[0-9]+\.[0-9]+" || true)
      [[ $tool == lazygit ]] && v=$(grep -o "version=[^,]*" <<<"$v" | head -1)   # its --version is one long line
      [[ -n $v ]] || v=$("$bin" --version 2>/dev/null | head -1 || true)   # e.g. duf: "duf (built from source)"
      printf '  %s✓%s %-10s %s\n' "$G" "$N" "$tool" "$v"
    else
      printf '  %s✗%s %-10s not installed\n' "$Y" "$N" "$tool"
    fi
  done
  if [[ -f $FONT_DIR/JetBrainsMonoNerdFont-Regular.ttf ]]; then
    printf '  %s✓%s %-10s JetBrainsMono Nerd Font %s\n' "$G" "$N" "font" "$(bundle_version nerd-font)"
  else
    printf '  %s✗%s %-10s JetBrainsMono Nerd Font not installed\n' "$Y" "$N" "font"
  fi
  if ((DRY_RUN)); then
    printf '\n%sDry run — nothing was changed.%s\n' "$B" "$N"
  else
    printf '\n%sDone.%s Open a new terminal or run: %sexec zsh%s\n' "$B" "$N" "$B" "$N"
    ((ICONS)) && printf 'Icons need your terminal to use a Nerd Font: select "JetBrainsMono Nerd Font" (or re-run with --no-icons).\n'
  fi
}

step "Detecting system"
detect_distro
install_packages
install_bundled
configure_zshrc
configure_starship
change_shell
configure_git
configure_desktop
summary
