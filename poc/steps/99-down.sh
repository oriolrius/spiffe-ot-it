#!/bin/bash
. "$(dirname "$0")/lib.sh"
title "99 · Remove everything (no volumes: all state was inside the containers)"
dc down --remove-orphans
rm -f /tmp/spiffe-ot-it-*.pem /tmp/spiffe-ot-it-stolen.tar
