#!/bin/bash
# Render every .puml with a PlantUML API server (POST /api/v1/render). The theme is inlined (the server cannot read local includes).
cd "$(dirname "$0")"; theme=$(cat puml-theme-oriolrius.puml)
for f in architecture attestation outage k8s; do
  for fmt in svg png; do
    src=$(sed "/!include puml-theme-oriolrius.puml/{r puml-theme-oriolrius.puml
d}" $f.puml)
    jq -n --arg s "$src" --arg f $fmt '{source:$s, format:$f}' | curl -fsS -X POST "${PLANTUML_API_BASE:-https://plantuml.joor.net}/api/v1/render" \
      -H 'content-type: application/json' -d @- -o $f.$fmt && echo "$f.$fmt"
  done
done
