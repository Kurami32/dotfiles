#!/usr/bin/env bash
#
#   ./dotfiles.sh backup   [--system]   copy files from this machine INTO the repo
#   ./dotfiles.sh restore  [--system]   copy files from the repo ONTO this machine
#   ./dotfiles.sh packages              reinstall packages from packages/*.txt
#
#   --system   also handle the /etc files in SYSTEM_FILES (uses sudo)
#

set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
RESTORE_BACKUP="$HOME/.dotfiles-restore-backup/$STAMP"

# "path relative to $HOME : path relative to the repo"
MANIFEST=(
  # --- plugins/theme are cloned manually ---
  ".zshrc:zsh/.zshrc"
  ".zsh/config:zsh/config"
  ".p10k.zsh:zsh/p10k.zsh"

  # --- gpg agent config and git ---
  ".gnupg/gpg-agent.conf:gnupg/gpg-agent.conf"
  ".gnupg/pinentry-auto:gnupg/pinentry-auto"
  ".gnupg/sshcontrol:gnupg/sshcontrol"
  ".gitconfig:git/.gitconfig"

  # --- ~/.config ---
  ".config/btop/btop.conf:config/btop/btop.conf"
  ".config/btop/themes:config/btop/themes"
  ".config/cava:config/cava"
  ".config/dgop:config/dgop"
  ".config/dms/settings.json:config/dms/settings.json"
  ".config/dms/themes:config/dms/themes"
  ".config/dms/zen.css:config/dms/zen.css"
  ".config/fastfetch:config/fastfetch"
  ".config/gtk-3.0/dank-colors.css:config/gtk-3.0/dank-colors.css"
  ".config/gtk-3.0/gtk.css:config/gtk-3.0/gtk.css"
  ".config/gtk-3.0/settings.ini:config/gtk-3.0/settings.ini"
  ".config/gtk-4.0/dank-colors.css:config/gtk-4.0/dank-colors.css"
  ".config/gtk-4.0/gtk.css:config/gtk-4.0/gtk.css"
  ".config/gtk-4.0/gtk-dark.css:config/gtk-4.0/gtk-dark.css"
  ".config/gtk-4.0/settings.ini:config/gtk-4.0/settings.ini"
  ".config/hypr:config/hyprland/Lua" # old hyprlang
  ".config/kitty:config/kitty"
  ".config/micro/bindings.json:config/micro/bindings.json"
  ".config/pipewire:config/pipewire"
  ".config/qt6ct:config/qt6ct"
  ".config/systemd/user:config/systemd/user"
  ".config/Thunar:config/Thunar"
  ".config/wireplumber:config/wireplumber"
  ".local/share/color-schemes:config/color-schemes"

  # personal scripts -- this is provisional lol, I need to make a proper dir for them
  "Desktop/YT-LDP scripts:random scripts/YT-LDP scripts"
  "Downloads/rename-episodes.sh:random scripts/rename-episodes.sh"
)

# System files: "path" or "path:mode" (default mode 644)
SYSTEM_FILES=(
  /etc/pacman.conf
  /etc/mkinitcpio.conf
  /etc/default/grub
  /etc/snapper/configs/root
  /etc/systemd/system/grub-btrfsd.service
  /etc/systemd/zram-generator.conf
  /etc/xdg/reflector/reflector.conf

  # udev / modules / hooks
  /etc/udev/rules.d/80-nvidia-pm.rules
  /etc/udev/rules.d/99-powercap.rules
  /etc/modprobe.d/nvidia.conf
  /etc/pacman.d/hooks/nvidia.hook

  # systemd overrides
  /etc/systemd/system/reflector.service.d/override.conf
  /etc/systemd/system/bluetooth.service.d/override.conf
  /etc/systemd/journald.conf.d/size.conf

  # misc
  /etc/libinput/local-overrides.quirks
  /etc/docker/daemon.json
)

# Never copied, wherever they appear in a tracked directory.
EXCLUDES=(
  '.git' '*.log' '.dms-backups'
  '*.pem' '*.key' '*.jks' 'id_*' '*.sock' 'Cache' 'GPUCache' '*~' '.env'
  '*.asc' 'private-keys-v1.d' 'gpg-backup'
)

SECRET_NAMES='(^|/)(id_(rsa|dsa|ecdsa|ed25519)|\.env(\..*)?|\.netrc|\.git-credentials|\.npmrc|\.pypirc|known_hosts|authorized_keys|[^/]*\.(pem|key|p12|pfx|jks|kdbx|asc|gpg))$'
SECRET_PATTERNS=(
  'BEGIN [A-Z ]*PRIVATE KEY'
  'gh[pousr]_[A-Za-z0-9]{20,}'
  'github_pat_[A-Za-z0-9_]{20,}'
  'glpat-[A-Za-z0-9_-]{20,}'
  'AKIA[0-9A-Z]{16}'
  'xox[baprs]-[A-Za-z0-9-]{10,}'
  'AIza[0-9A-Za-z_-]{35}'
  'sk-[A-Za-z0-9_-]{20,}'
  'hooks\.slack\.com/services/[A-Za-z0-9/]+'
  'discord(app)?\.com/api/webhooks/[0-9]+/[A-Za-z0-9_-]+'
  'eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}'
  '[A-Za-z][A-Za-z0-9+.-]*://[^/[:space:]:@]+:[^/[:space:]:@]+@'
  '[Aa]uthorization:[[:space:]]*(Bearer|Basic|token)[[:space:]]+[A-Za-z0-9._~+/=-]{10,}'
)
SECRET_ASSIGN="(password|passwd|secret|token|api[_-]?key|access[_-]?key|auth[_-]?key|private[_-]?key)[\"']?[[:space:]]*[:=][[:space:]]*[\"']?[^\"'[:space:]\${}()<>,;#]{8,}"

SCAN_IGNORE=( 'RofiEmoji.sh' 'p10k.zsh' 'dotfiles.sh' '*.svg' '*.frag' '*.vert' '*.theme' )

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m  %s\n' "$*" >&2; }
die()  { printf '\033[1;31mxx\033[0m  %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" &>/dev/null; }

usage() {
  sed -n '2,/^$/{/^#/p}' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
  exit 1
}

write_out() {
  local out=$1; shift
  mkdir -p "$(dirname "$out")"
  if "$@" >"$out.tmp" 2>/dev/null; then
    mv "$out.tmp" "$out"
  else
    rm -f "$out.tmp"
    warn "could not generate ${out#"$REPO"/} ($1 failed or is missing)"
  fi
}

sync_one() {
  local from=$1 to=$2 label=$3 x
  local -a opts=(-ai --mkpath)
  for x in "${EXCLUDES[@]}"; do opts+=(--exclude="$x"); done

  if [[ -d $from ]]; then
    from+="/"; to+="/"
    [[ $MODE == backup ]] && opts+=(--delete)
  fi
  if [[ $MODE == restore && -e ${to%/} ]]; then
    opts+=(--backup --backup-dir="$RESTORE_BACKUP/$label")
  fi
  rsync "${opts[@]}" "$from" "$to" || warn "rsync failed for $label"
}

sync_manifest() {
  local entry src dst from to
  for entry in "${MANIFEST[@]}"; do
    src=${entry%%:*}
    dst=${entry#*:}
    if [[ $MODE == backup ]]; then from="$HOME/$src"; to="$REPO/$dst"
    else                           from="$REPO/$dst";  to="$HOME/$src"; fi
    if [[ ! -e $from && ! -L $from ]]; then
      warn "skipped (not found): ${from/#$HOME/\~}"
      continue
    fi
    sync_one "$from" "$to" "$src"
  done
}

backup_extras() {
  log "package lists and enabled services"
  write_out "$REPO/packages/pacman.txt"          pacman -Qqen
  write_out "$REPO/packages/aur.txt"             pacman -Qqem
  write_out "$REPO/packages/system-services.txt" bash -c "systemctl list-unit-files --state=enabled --no-legend | awk '{print \$1}'"
  write_out "$REPO/packages/user-services.txt"   bash -c "systemctl --user list-unit-files --state=enabled --no-legend | awk '{print \$1}'"
}

backup_system() {
  local entry f out
  log "system files (sudo)"
  for entry in "${SYSTEM_FILES[@]}"; do
    f=${entry%%:*}
    if ! sudo test -f "$f"; then warn "skipped (not found): $f"; continue; fi
    out="$REPO/system$f"
    write_out "$out" sudo cat "$f"
  done
}

restore_system() {
  local entry f mode src
  log "system files (sudo)"
  for entry in "${SYSTEM_FILES[@]}"; do
    f=${entry%%:*}
    mode=644
    [[ $entry == *:* ]] && mode=${entry#*:}
    src="$REPO/system$f"
    [[ -f $src ]] || { warn "skipped (not in repo): $f"; continue; }
    if sudo test -f "$f"; then
      sudo mkdir -p "$RESTORE_BACKUP/system"
      sudo cp --parents -a "$f" "$RESTORE_BACKUP/system/"
    fi
    if [[ $f == /etc/sudoers.d/* ]] && ! sudo visudo -cf "$src" &>/dev/null; then
      warn "skipped (invalid sudoers file): $f"
      continue
    fi
    sudo install -Dm"$mode" "$src" "$f"
  done
  warn "system files restored: rebuild/refresh as needed (mkinitcpio -P, grub-mkconfig -o /boot/grub/grub.cfg, daemon-reload)"
}

scan_secrets() {
  local x names hits found=0 joined
  local -a gopts=(-rInE --exclude-dir=.git)
  for x in "${SCAN_IGNORE[@]}"; do gopts+=(--exclude="$x"); done
  joined=$(IFS='|'; echo "${SECRET_PATTERNS[*]}")
  # files that should never be here (by name)
  names=$(cd "$REPO" && find . -path ./.git -prune -o -type f -print | sed 's|^\./||' | grep -E "$SECRET_NAMES" || true)
  if [[ -n $names ]]; then
    warn "files that should not be in a public repo:"
    printf '%s\n' "$names" | sed 's/^/     /' >&2
    found=1
  fi
  # known token formats and name=value
  hits=$({ grep "${gopts[@]}" -e "$joined" "$REPO"
           grep "${gopts[@]}" -i -e "$SECRET_ASSIGN" "$REPO"; } 2>/dev/null \
         | grep -v 'scan:ignore' | cut -d: -f1,2 | sed "s|^$REPO/||" | sort -u)
  if [[ -n $hits ]]; then
    warn "possible secrets (file:line):"
    printf '%s\n' "$hits" | sed 's/^/     /' >&2
    found=1
  fi
  (( found )) && warn "possible secrets found, do NOT push until you check"
  return $found
}

cmd_packages() {
  local -a pk
  if [[ -s $REPO/packages/pacman.txt ]]; then
    mapfile -t pk <"$REPO/packages/pacman.txt"
    sudo pacman -S --needed "${pk[@]}"
  fi
  if [[ -s $REPO/packages/aur.txt ]]; then
    have yay || die "yay is not installed, install it"
    mapfile -t pk <"$REPO/packages/aur.txt"
    yay -S --needed "${pk[@]}"
  fi
}

MODE=${1:-}
[[ $# -gt 0 ]] && shift
SYSTEM=0
for a in "$@"; do
  case $a in
    --system)     SYSTEM=1 ;;
    *)            usage ;;
  esac
done

case $MODE in
  backup|restore) have rsync || die "rsync is required (sudo pacman -S rsync)" ;;
esac

case $MODE in
  backup)
    sync_manifest
    backup_extras
    (( SYSTEM )) && backup_system
    scan_secrets
    log "done"
    ;;
  restore)
    log "replaced files are saved in ${RESTORE_BACKUP/#$HOME/\~}"
    sync_manifest
    [[ -d $HOME/.gnupg ]] && chmod 700 "$HOME/.gnupg"
    warn "GPG: import your key first (gpg --import secret-keys.asc), then: gpgconf --kill gpg-agent"
    (( SYSTEM )) && restore_system
    log "Done! reboot so settings apply."
    ;;
  packages)
    cmd_packages
    ;;
  *)
    usage
    ;;
esac