# spiffe-ot-it — agent instructions

Study project: SPIFFE/SPIRE in an OT/IT architecture. Podcast + Docker PoC + blog post.

## Layout

- `podcast/tts.py <ca|es|en>` — one generator for every language. `podcast/<lang>/` — script (`guio-<lang>.md`), `report.json`, MP3 and the sentence
  cache (`cache/`, git-ignored). Catalan done; Spanish and English are future phases.
- `podcast/tools/` — ChatGPT share fetch (`fetch.py`, curl_cffi), extraction (`extract.py`),
  UTMOS score (`score.py`, needs `vclib.py` in `VCLIB_DIR`).
- `poc/` — `compose.yml` (8 "hosts", 4 networks, no volumes), `image/Dockerfile` (one image),
  `conf/`, `apps/` (PLC sim, collector, MQTT probe), `steps/NN-*.sh` (manual runbook, each step
  prints its commands and checks results), `run-all.sh`, `run-all.log` (last full run).
- `k8s/` — same IT side on k0s (one container): `values.yaml` (chart spiffe/spire 0.31.1),
  `manifests/` (namespaces, one ClusterSPIFFEID, broker/ingest/dashboard/intrus), `steps/k0*.sh`,
  `run-all.sh`, `run-all.log`. k0s data in `k8s/.k0s-data` (git-ignored, root-owned: `k99-down.sh` cleans it).
- `diagrams/` — PlantUML + `puml-theme-oriolrius.puml` (extended for sequence participants and
  queues); `./render.sh` renders SVG + PNG through a PlantUML API server (`PLANTUML_API_BASE`, theme inlined).
- `blog/` — post drafts (local only, git-ignored until the author validates them).

## Rules

- PoC stays **manual**: plain CLI (`spire-server`, `spire-agent`, `spiffe-helper`, `mosquitto`),
  no UI, no operator, no Helm. The point is to show the real effort.
- Every PoC claim in the blog must come from `poc/run-all.log` or a step output. Re-run
  `./run-all.sh` after changing anything in `poc/` and keep the log.
- After any edit in `poc/apps` or `poc/conf`, run `chmod -R a+rX poc/apps poc/conf`
  (container users read them through a bind mount).
- Podcast voices: two VoiceStudio profiles (`VOICE_LAIA`, `VOICE_JORDI`) on a local VoiceStudio
  (`VOICESTUDIO_URL`, default port 3900). See `podcast/README.md`.
- Python on the host: always `uv run`.
- Keep one image; run `steps/99-down.sh` after use.
