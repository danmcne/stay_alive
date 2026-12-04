#!/bin/sh
# Check the game's rules in Luanti itself: start a headless server on a fresh
# world with the self-checks on (mods/sa_check), print the results, delete the world.
# The game must be installed in Luanti's games folder (README, "Playing").
#
# Run:  tools/check_game.sh
# Environment: LUANTI (default: minetest, the snap's command), LUANTI_GAMES
# (default: the snap's games folder).
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
LUANTI=${LUANTI:-minetest}
GAMES=${LUANTI_GAMES:-$HOME/snap/minetest/current/games}
if [ ! -e "$GAMES/stay_alive" ]; then
	echo "not installed: $GAMES/stay_alive is missing (README, \"Playing\")"
	exit 2
fi
WORLD="$ROOT/tools/check_world"
rm -rf "$WORLD"
mkdir -p "$WORLD"
# Springs at the test rate (minetest.conf), so the land checked has some.
printf 'stay_alive_check = true\nfixed_map_seed = 1\nstay_alive_springs = 2\n' > "$WORLD/check.conf"
OUT=$(timeout 120 "$LUANTI" --server --world "$WORLD" --gameid stay_alive \
	--config "$WORLD/check.conf" 2>&1) || true
rm -rf "$WORLD"
if echo "$OUT" | grep -q '^\[sa_check\] all passed'; then
	echo "$OUT" | grep '^\[sa_check\]'
else
	echo "$OUT" | grep '^\[sa_check\]' || true
	echo "--- server output (last 30 lines) ---"
	echo "$OUT" | tail -30
	exit 1
fi
