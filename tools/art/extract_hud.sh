#!/bin/sh
# Copy the owner's original sprites without resizing or re-encoding them.
# Run from any folder, then reimport the project in Godot.
set -eu
cd "$(dirname "$0")/../.."
extract_hud() {
    pack=$1
    shift
    unzip -o -j "assets/New Sprites/Skyward_Tales_${pack}.zip" "$@" -d assets/ui/hud
}

extract_hud Quest_UI sprites/icons/main_story.png sprites/icons/side_quest.png \
    sprites/icons/track_pin.png sprites/icons/ready_to_turn_in.png sprites/icons/repeatable.png
extract_hud Inventory_UI sprites/icons/bag.png sprites/slots/slot_normal.png sprites/slots/slot_hover.png
extract_hud Dialogue_UI sprites/icons/locked.png
extract_hud Skill_Tree sprites/spells/fireball.png sprites/spells/frost_sigil.png
extract_hud World_Map sprites/markers/compass.png sprites/markers/waystone_open.png \
    sprites/markers/ruined_tower.png sprites/markers/player.png

extract_hud All_Sprites sprites/game_scale/sky_harbor/ui/quests.png \
    sprites/game_scale/sky_harbor/ui/map.png sprites/game_scale/sky_harbor/ui/equipment.png \
    sprites/game_scale/sky_harbor/ui/bestiary.png sprites/game_scale/sky_harbor/ui/inventory.png \
    sprites/game_scale/skyward_hd/ui/medallion_rim.png sprites/game_scale/skyward_hd/ui/inventory_slot.png \
    sprites/game_scale/skyward_hd/ui/health_bar.png sprites/game_scale/skyward_hd/ui/mana_bar.png
extract_hud Inventory_UI sprites/icons/anvil.png
