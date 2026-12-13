#!/usr/bin/env bash
# Avvia la scena principale come fa il gioco esportato (gli autoload non sono ancora "ready"
# quando la scena entra nell'albero) e fallisce se compaiono errori di script.
# Uso: tools/smoke_main.sh   (dalla radice del progetto)
set -u
log="$(mktemp)"
timeout 60 godot --headless --path . --quit-after 240 > "$log" 2>&1
if grep -q "SCRIPT ERROR" "$log"; then
	grep -A3 "SCRIPT ERROR" "$log" | head -40
	echo "SMOKE: errori all'avvio della scena principale"
	rm -f "$log"
	exit 1
fi
rm -f "$log"
echo "SMOKE: avvio pulito"
