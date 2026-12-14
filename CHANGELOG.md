## v0.3.1 (2026-12-14)

### Fix

- **podcast**: native Spanish voices for the Spanish podcast

## v0.3.0 (2026-12-14)

### Feat

- **podcast**: Spanish and English podcast, one tts.py for all languages

## v0.2.0 (2026-12-14)

### Feat

- **k8s**: same IT side on Kubernetes (k0s): SPIRE Helm chart, k8s_psat, ClusterSPIFFEID, CSI driver, scale and cleanup checks

## v0.1.0 (2026-12-14)

### Feat

- **podcast**: Catalan two-voice podcast script and TTS pipeline (local VoiceStudio / OmniVoice) with per-sentence ASR check, pronunciation map and loudness normalisation
- **podcast**: tools to fetch a ChatGPT share page with curl_cffi and extract the messages
- **poc**: Docker PoC of SPIFFE/SPIRE in an OT/IT plant: nested SPIRE server per plant, OPC UA PLC simulator, mosquitto with mTLS and ACL, 12 manual step scripts with checks, full run log (40 checks, 0 failures)
- **diagrams**: architecture, attestation and WAN-outage diagrams in PlantUML (oriolrius theme)
