#!/bin/bash
# Run the full demo end to end and report. ~12 min (rotation, expiry and outage need real time).
cd "$(dirname "$0")/steps"; total=0
for s in 0*.sh 1*.sh; do bash "$s"; total=$((total+$?)); done
[ $total -eq 0 ] && echo -e "\n\033[1;32mALL STEPS OK\033[0m" || echo -e "\n\033[1;31m$total check(s) failed\033[0m"
exit $total
