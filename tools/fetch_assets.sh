#!/bin/bash
# Downloads the InfiniteWorlds (GPL-3.0, github.com/tiny-goat/InfiniteWorlds, branch alpha-v)
# graphics used by the Phoenix-style select screens into this theme.
set -e
cd "$(dirname "$0")/.."
R="https://raw.githubusercontent.com/tiny-goat/InfiniteWorlds/alpha-v/Graphics"

fetch() { # fetch <remote path under Graphics/> <local path under Graphics/>
  local url="$R/$(printf '%s' "$1" | sed 's/ /%20/g')"
  mkdir -p "Graphics/$(dirname "$2")"
  curl -sfL -o "Graphics/$2" "$url" || { echo "FAILED $1"; exit 1; }
  echo "ok  Graphics/$2"
}

# Large difficulty ball.
fetch "DifficultyDisplay/LargeBall.png" "DifficultyDisplay/LargeBall.png"
echo "done"
