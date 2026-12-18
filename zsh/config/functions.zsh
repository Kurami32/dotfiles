zshreload() {
  local f
  for f in ~/.zshrc ~/.zsh/config/*.zsh; do
    zsh -n "$f" || return 1
  done
  source ~/.zshrc
}

mkcd() { mkdir -p "$1" && cd "$1" || return; }

# Update system + AUR, then plugins/theme
update() {
  yay -Syu
  zshup
}

# pull every plugin/theme
zshup() {
  local d
  for d in ~/.zsh/plugins/*(N/) ~/.zsh/themes/*(N/); do
    echo "${d:t}"
    git -C "$d" pull --ff-only --quiet
  done
  if [[ -x ~/.zsh/plugins/fzf/install ]]; then
    ~/.zsh/plugins/fzf/install --bin
  fi
}

# general cleanup of pacman/yay/logs and cache of npm and go
clean() {
  yes | yay -Scc
  yes | sudo pacman -Scc
  sudo journalctl --vacuum-time=7d
  npm cache clean --force
  rm -rf ~/.npm/_logs ~/.npm/_npx
  go clean -cache -testcache -modcache
  homeclean
  cacherm
}

# small auto-generated leftovers in $HOME
homeclean() {
  rm -f ~/.ssh/known_hosts.old ~/.wget-hsts ~/.zcompdump*
  rm -rf ~/.nv/ComputeCache
}

cacherm() {
  local d
  for d in /var/tmp /tmp /var/lib/systemd/coredump ~/.cache; do
    sudo find "$d" -xdev -mindepth 1 -delete 2>/dev/null
  done
  sudo find /var/cache -xdev -mindepth 1 -not -path '/var/cache/pacman*' -delete 2>/dev/null
}

# just a report of stale app dirs, broken symlinks, or launchers with no reference
staleconf() {
  local d n f e
  local -a w
  echo "-- config/data dirs with no matching package or command --"
  for d in ~/.config/*(N/^@) ~/.local/share/*(N/^@); do
    n=${d:t:l}
    case $n in
      gtk-*|menus|environment.d|xdg|pulse|applications|icons|mime|fonts|themes|trash|keyrings|color-schemes|io.ente.auth) continue ;;
    esac
    command -v "$n" &>/dev/null && continue
    pacman -Qsq "^$n" &>/dev/null && continue
    echo "$d"
  done
  echo "-- broken symlinks --"
  find ~ -xdev -xtype l -not -path "$HOME/.cache/*" -not -path "$HOME/Projects/*" -not -name lock 2>/dev/null
  echo "-- launchers whose program is missing --"
  for f in ~/.local/share/applications/*.desktop(N); do
    grep -qE '^(NoDisplay|Hidden)=true' "$f" && continue
    w=(${(z)"$(sed -n 's/^Exec=//p' "$f" | head -1)"})
    e=${(Q)w[1]}
    [[ -z $e ]] && continue
    command -v "$e" &>/dev/null || echo "$f"
  done
}

# archive extraction helper
extract() {
  local file="$1"
  if [[ -z "$file" ]]; then
    echo "Usage: extract <file>"
    return 1
  fi
  case "$file" in
    *.tar)           tar -xvf "$file" ;;
    *.tar.gz|*.tgz)  tar -xzvf "$file" ;;
    *.tar.xz|*.txz|*.tar.lzma) tar -xJvf "$file" ;;
    *.tar.bz2|*.tbz|*.tbz2) tar -xjvf "$file" ;;
    *.tar.zst)       tar --zstd -xvf "$file" ;;
    *.tar.lrz)       lrzuntar "$file" ;;
    *.lzma)          xz -d "$file" ;;
    *.zip|*.jar)     UNZIP_DISABLE_ZIPBOMB_DETECTION=TRUE unzip "$file" ;;
    *.rar)           unrar x "$file" ;;
    *.7z)            7z x "$file" ;;
    *.deb)           ar x "$file" ;;
    *.gz)            gunzip "$file" ;;
    *.bz2)           bunzip2 "$file" ;;
    *.xz)            unxz "$file" ;;
    *.zst)           zstd -d "$file" ;;
    *.Z)             uncompress "$file" ;;
    *)               echo "Unsupported format: $file" ;;
  esac
}

# remove orphan packages
orphans() {
  local -a o
  o=(${(f)"$(pacman -Qdtq)"})
  (( ${#o} )) || { echo "No orphans"; return; }
  printf '%s\n' $o
  sudo pacman -Rns $o
}

# installed packages by size
pkgsize() {
  LC_ALL=C pacman -Qi | awk '
    /^Name/ { n = $3 }
    /^Installed Size/ {
      s = $4
      if ($5 == "MiB") s *= 1024
      else if ($5 == "GiB") s *= 1048576
      else if ($5 == "B") s /= 1024
      printf "%10.0f KiB  %s\n", s, n
    }' | sort -n | tail -${1:-30}
}

# why is a package installed
why() {
  pacman -Qi "${1:?Usage: why <package>}" | grep -E '^(Name|Install Reason|Required By|Optional For)' || return 1
  echo "-- reverse deps --"
  pactree -r "$1"
}

rmpkg() {
  (( $# )) || { echo "Usage: rmpkg <pkg...>"; return 1; }
  local p
  for p in "$@"; do
    pacman -Qi "$p" | grep -E '^(Install Reason|Required By|Optional For)' || return 1
  done
  sudo pacman -Rcns "$@" && orphans
}

# install date, name and version of the packages, oldest first
_pkgdates() {
  (( $# )) || return
  local color=0
  [[ -t 1 ]] && color=1
  LC_ALL=C pacman -Qi "$@" | awk '
    /^Name/ { n = $3 }
    /^Version/ { v = $3 }
    /^Install Date/ {
      s = $0; sub(/^[^:]*: */, "", s)
      cmd = "date -d \"" s "\" \"+%F %H:%M\""
      cmd | getline d; close(cmd)
      print d "\t" n "\t" v
    }' | sort | awk -F'\t' -v color=$color '
    BEGIN {
      e = sprintf("%c", 27); r = e "[0m"
      cd = e "[38;5;250m"; cn = e "[1;32m"; cv = e "[33m"; ch = e "[1m"
      if (!color) { r = ""; cd = ""; cn = ""; cv = ""; ch = "" }
      else printf "%s%-16s  %-35s  %s%s\n", ch, "Install date", "Package", "Version", r
    }
    { printf "%s%s%s  %s%-35s%s  %s%s%s\n", cd, $1, r, cn, $2, r, cv, $3, r }'
}

explicit() { _pkgdates ${(f)"$(pacman -Qetq)"}; }
optdeps()  { _pkgdates ${(f)"$(pacman -Qdttq)"}; }
aur()      { _pkgdates ${(f)"$(pacman -Qmq)"}; }

# prune snapper snapshots
snapclean() {
  local before after
  before=$(sudo snapper -c root list | tail -n +3 | wc -l)
  sudo snapper -c root cleanup number
  sudo snapper -c root cleanup timeline
  sudo snapper -c root cleanup empty-pre-post
  after=$(sudo snapper -c root list | tail -n +3 | wc -l)
  echo "snapshots: $before -> $after"
}
