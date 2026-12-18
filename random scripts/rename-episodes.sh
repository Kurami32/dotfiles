#!/usr/bin/env bash
# rename-episodes.sh
# Usage: ./rename-episodes.sh [options] [directory]
#
# Options:
#   -n, --name   NAME    Series name          (default: "Black Clover")
#   -s, --season NUM     Season number        (default: 1)
#   -l, --label  WORD    Word before season   (default: "Season", e.g. "Temporada")
#   -p, --pad    DIGITS  Episode zero-padding (default: 3)
#       --apply          Actually rename (otherwise dry run)

set -euo pipefail

SERIES="Black Clover"
SEASON=2
LABEL="Temporada"
PAD=2
DIR="."
APPLY=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n|--name)   SERIES="$2"; shift 2 ;;
    -s|--season) SEASON="$2"; shift 2 ;;
    -l|--label)  LABEL="$2";  shift 2 ;;
    -p|--pad)    PAD="$2";    shift 2 ;;
    --apply)     APPLY=1;     shift ;;
    -*)          echo "Unknown option: $1" >&2; exit 1 ;;
    *)           DIR="$1";    shift ;;
  esac
done

SEASON_FMT="$(printf "%02d" "$((10#$SEASON))")"

cd "$DIR"

shopt -s nullglob
for f in *.mp4; do
  if [[ "$f" =~ ^([0-9]+)(\([0-9]+\))?\.mp4$ ]]; then
    num=$((10#${BASH_REMATCH[1]}))
    new="$(printf "%0${PAD}d - %s - %s %s.mp4" "$num" "$SERIES" "$LABEL" "$SEASON_FMT")"

    if [[ -e "$new" ]]; then
      echo "SKIP (target exists): $f -> $new"
      continue
    fi

    if (( APPLY )); then
      mv -n -- "$f" "$new"
      echo "RENAMED: $f -> $new"
    else
      echo "[dry-run] $f -> $new"
    fi
  else
    echo "IGNORED: $f"
  fi
done

(( APPLY )) || echo -e "\nDry run only. Re-run with --apply to rename."
