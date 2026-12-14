# Part Kubernetes: el mateix, amb k0s i el chart oficial

La PoC de planta (`../poc`) ho fa tot a mà. Aquí fem **el mateix** en un clúster Kubernetes
(k0s d'un sol node dins un contenidor), per mesurar quanta feina desapareix.

- k0s **v1.37.4**, chart Helm `spiffe/spire` **0.31.1** (SPIRE 1.16.0) de
  [helm-charts-hardened](https://github.com/spiffe/helm-charts-hardened).
- Mateix trust domain (`fabrica.example`), mateixa imatge de la PoC, mateix `mqtt_probe.py`.

![Part Kubernetes](../diagrams/k8s.svg)

## Executar

```bash
./run-all.sh          # ~8 min, comprovacions ✅/❌ (darrera execució: run-all.log)
steps/k99-down.sh     # esborra el clúster
```

## Passos

| Pas | Què es fa | Què demostra |
|---|---|---|
| k00 | k0s en un contenidor; s'hi carrega la imatge de la PoC | Clúster d'1 node |
| k01 | `helm install spire-crds` + `helm install spire -f values.yaml` | Servidor, agents (DaemonSet), CSI driver i controller manager. Atestació de node **k8s_psat**: cap *join token*, cap bundle copiat |
| k02 | 2 namespaces + **1 `ClusterSPIFFEID`** | Tota la política d'identitat en un objecte |
| k03 | Desplegament normal de broker, ingest, dashboard i intrus | Les entrades apareixen soles (una per pod) |
| k04 | mTLS, ACL, pod fora de la política | Dades fluint; dashboard no pot publicar; intrus `no identity issued` |
| k05 | `kubectl scale` 1 → 5 → 1 | 5 entrades creades i després esborrades automàticament |
| k06 | Res: esperar | Rotació (TTL 2 min al `ClusterSPIFFEID`) |

## Comparació d'esforç (mesurat en les dues PoC)

| Tasca | Planta (a mà) | Kubernetes |
|---|---|---|
| Instal·lar servidor i agents | binaris, configs i arrencada per host | 2 ordres `helm` + `values.yaml` |
| Atestació de node | 1 *join token* + 1 bundle copiat + 1 config per agent (×5) | 0: `k8s_psat` |
| Nodes nous | repetir-ho tot | el DaemonSet hi posa l'agent |
| Registre de workloads | 1 `entry create` per workload (×5) | 1 `ClusterSPIFFEID` per a tot el namespace |
| Escalar a 5 rèpliques | 5 entrades més (o selectors genèrics) | 0: automàtic |
| Esborrar workloads | esborrar entrades a mà | automàtic |
| Socket Workload API al procés | permisos i camins per host | CSI driver (volum `csi.spiffe.io`) |
| Nom per a l'ACL del broker (CN) | `-dns` alineat a mà amb l'ACL | plantilla: CN = nom del ServiceAccount |

## Què no desapareix

- Operar una PKI: aquí `persistence: emptyDir` (lab). En producció: PVC o base de dades, HA del
  servidor, còpies de seguretat i rotació de la CA.
- L'autorització: l'ACL del broker continua sent nostra.
- Mosquitto continua sense llegir la URI SAN.
- El tram OT (PLC) i el cas de planta desconnectada: calen igualment servidors per planta
  (chart `spire-nested`) o federació (`ClusterFederatedTrustDomain`).

## Trampes trobades

1. **className**: amb el chart 0.31, el controller manager **ignora** els `ClusterSPIFFEID`
   sense `spec.className` (`watchClassless: false`). Aquí `className: fabrica`.
2. **k0s**: el kubelet viu a `/var/lib/k0s/kubelet`. El CSI driver no arrenca fins que es posa
   `spiffe-csi-driver.kubeletPath` (els pods queden en `ContainerCreating` amb
   `driver name csi.spiffe.io not found`).
3. **k0s no té StorageClass per defecte**: el PVC del servidor queda `Pending`.
4. Lab: el disc de l'equip de proves és al 94 %, el kubelet desallotjava pods (`DiskPressure`).
   S'han baixat els llindars d'evicció només per a aquest laboratori.
