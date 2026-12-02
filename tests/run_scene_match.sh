#!/bin/bash
# S1 scene-match runner: one Xvfb Godot run per scene id.
# Usage: ./tests/run_scene_match.sh [01 02 ...]  (default: all 14 capturable)
# BLOCKED scenes (08 11 16 17 18 19) have no harness entry on purpose.
cd ~/workspace/battle-royale || exit 1
SCENES="${*:-01 02 03 04 05 06 07 09 10 12 13 14 15 20}"
for s in $SCENES; do
	id=$((10#$s))
	log="/tmp/scene-match-$s.log"
	echo "=== scene $s ==="
	xvfb-run -a ~/godot/godot --rendering-driver opengl3 \
		--path ~/workspace/battle-royale --resolution 1280x720 \
		res://tests/scene_match.tscn -- --scene="$id" >"$log" 2>&1
	echo "exit=$? log=$log"
	grep -E "SCENE_SHOT_SAVED|SCENE_MATCH_ERROR|SCRIPT ERROR" "$log" | head -20
done
