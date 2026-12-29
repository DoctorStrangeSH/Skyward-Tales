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
