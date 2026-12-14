#!/bin/bash
# Kubernetes part end to end (~8 min). Keep a log: ./run-all.sh 2>&1 | tee run-all.log
cd "$(dirname "$0")/steps"; total=0
for s in k0*.sh; do bash "$s"; total=$((total+$?)); done
[ $total -eq 0 ] && echo -e "\n\033[1;32mALL STEPS OK\033[0m" || echo -e "\n\033[1;31m$total check(s) failed\033[0m"
exit $total
