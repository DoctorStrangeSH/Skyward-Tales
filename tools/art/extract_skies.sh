#!/bin/sh
# Original illustrations from the owner's bundle, untouched. Run from
# any directory, then reimport the project in Godot.
set -eu
cd "$(dirname "$0")/../.."
pack="assets/New Sprites/Skyward_Tales_All_Sprites.zip"
unzip -jo "$pack" \
    sprites/green_reach/base/cliff_pillar.png \
    sprites/game_scale/skyward_hd/islands/cliff_corner.png \
    sprites/game_scale/skyward_hd/islands/grassy_ledge.png \
    sprites/green_reach/cliff_edges/cliffs/cliff_slope_falling_right.png \
    sprites/green_reach/cliff_edges/cliffs/cliff_slope_rising_right.png \
    sprites/green_reach/market_approach/bridge/wide_rope_bridge.png \
    -d assets/world_hd/cliffs
unzip -jo "$pack" \
    sprites/game_scale/skyward_art/sky/floating_islet.png \
    sprites/game_scale/skyward_hd/islands/waterfall_island.png \
    sprites/game_scale/skyward_hd/airships/passenger_airship.png \
    sprites/green_reach/market_approach/clouds/foreground_cloud_bank.png \
    -d assets/world_hd/sky
