#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
"$LAB/destroy.sh"
start=$(date +%s)
"$LAB/deploy.sh" 2>&1 | tee "$LAB/rebuild.log"
d=$(( $(date +%s) - start ))
echo "Temps de reconstruction : $((d/60)) min $((d%60)) s" | tee -a "$LAB/rebuild.log"
