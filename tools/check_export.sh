#!/usr/bin/env bash
# Starts an exported game without a window for a moment, and fails if it prints any error.
# The menu and the lobby load every role and character, so it notices when one is missing.
# Usage: bash tools/check_export.sh <the exported game>
set -u

log=$(mktemp)
timeout 60 "$1" --headless --quit-after 120 >"$log" 2>&1
status=$?
cat "$log"

# Godot also says that the music was still loaded when it closed, which is harmless
errors=$(grep "ERROR:" "$log" | grep -v "still in use at exit")
if [ "$status" -ne 0 ] || [ -n "$errors" ]; then
	echo "The exported game doesn't start cleanly (exit code $status)"
	exit 1
fi
echo "The exported game starts"
