# SPIFFE / SPIRE entre OT i IT

Projecte d'estudi: què és SPIFFE, com funciona SPIRE i què aporta (i què costa) en una
arquitectura industrial, de la cel·la OT fins al CPD corporatiu.

Les parts:

| Carpeta | Què hi ha | Estat |
|---|---|---|
| [`podcast/`](podcast/README.md) | Podcast en català (12 min, dues veus, VoiceStudio local), guió, eines i procés | ✅ ca · 🔲 es · 🔲 en |
| [`poc/`](poc/README.md) | Prova de concepte amb Docker: SPIRE niat per planta, PLC OPC UA, broker MQTT amb mTLS, atacs, rotació i tall de WAN. Tot a mà, amb la CLI | ✅ provada de punta a punta |
| [`k8s/`](k8s/README.md) | La part IT a Kubernetes (k0s): chart Helm oficial, atestació `k8s_psat`, un sol `ClusterSPIFFEID`, CSI driver, escalat i neteja automàtics. Comparació d'esforç amb la planta | ✅ provada de punta a punta |
| `blog/` | Article per a [oriolrius.blog](https://oriolrius.blog) (en preparació, no publicat aquí) | ✍️ |
| [`diagrams/`](diagrams/) | Diagrames PlantUML (tema oriolrius) renderitzats amb un servidor PlantUML API | ✅ |

## Com començar

```bash
cd poc
./run-all.sh          # ~13 min: tota la demo amb comprovacions ✅/❌
steps/99-down.sh      # ho esborra tot

cd ../k8s
./run-all.sh          # ~8 min: la part Kubernetes
steps/k99-down.sh
```

O pas a pas, llegint cada ordre: [`poc/README.md`](poc/README.md).

## Fonts

- Fil original de ChatGPT (només el resum; l'MP3 i el guió eren a la seva sandbox i no es poden baixar):
  [`podcast/source/chatgpt-thread.md`](podcast/source/chatgpt-thread.md)
- SPIFFE: <https://spiffe.io/docs/latest/spiffe-about/overview/>
- SPIRE: <https://spiffe.io/docs/latest/spire-about/spire-concepts/>
- SPIRE niat: <https://spiffe.io/docs/latest/architecture/nested/readme/>

## Autor

[Oriol Rius](https://oriolrius.cat) · [oriolrius.blog](https://oriolrius.blog).
Projecte personal d'aprenentatge, sense interès comercial.

## Llicència

- Codi (PoC, scripts, eines): [Apache-2.0](LICENSE).
- Continguts (textos, guió del podcast, diagrames): [CC BY 4.0](LICENSE-CONTENT).
- L'àudio del podcast es genera amb pesos d'OmniVoice (CC BY-NC): ús no comercial.
