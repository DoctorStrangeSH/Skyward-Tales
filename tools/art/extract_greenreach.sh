#!/bin/sh
# Copy the owner's original sprites without resizing or re-encoding them.
# Run from any folder, then reimport the project in Godot.
set -eu
cd "$(dirname "$0")/../.."
approach=sprites/green_reach/market_approach
unzip -o -j "assets/New Sprites/Skyward_Tales_All_Sprites.zip" \
    "$approach/market/*.png" "$approach/trail/daisy_tuft.png" \
    "$approach/trail/grassy_lip_a.png" "$approach/trail/grassy_lip_b.png" \
    "$approach/trail/flat_stones.png" "$approach/trail/stepping_stones.png" \
    'sprites/game_scale/sky_harbor/flora/*.png' 'sprites/woodland_guild/ground/clearing_soil_*.png' -d assets/world_hd/greenreach
unzip -o -j "assets/New Sprites/Skyward_Tales_All_Sprites.zip" \
    'sprites/green_reach/base/flowers_*.png' 'sprites/green_reach/base/*rocks.png' \
    'sprites/green_reach/water_and_smoke/chimney_smoke.png' -d assets/world_hd/greenreach
unzip -o -j "assets/New Sprites/Skyward_Tales_All_Sprites.zip" \
    'sprites/game_scale/sky_harbor/road/flowered_bench.png' \
    'sprites/game_scale/sky_harbor/road/flowered_stone_wall.png' \
    'sprites/game_scale/sky_harbor/road/wayshrine.png' \
    'sprites/tower_of_trials/star_observatory/compass_floor_medallion.png' -d assets/world_hd/greenreach
unzip -o -j "assets/New Sprites/Skyward_Tales_All_Sprites.zip" \
    'sprites/hd/greenreach/npc/*.png' -d assets/world_hd/greenreach/npc
unzip -o -j "assets/New Sprites/Skyward_Tales_Copper_Forge.zip" \
    'sprites/interior/anvil_on_stump.png' -d assets/world_hd/greenreach/npc
