# PoC: SPIFFE/SPIRE en una planta industrial, fet a mà

Objectiu: veure **amb fets** què resol SPIFFE entre OT i IT, quant costa fer-ho sense cap eina
que ho faciliti, i on són els límits.

- SPIRE **1.16.1**, spiffe-helper **0.12.4**, mosquitto 2.0 (Debian trixie), Python asyncua + paho-mqtt.
- Una sola imatge (`image/Dockerfile`, 518 MB). Cap volum: tot l'estat viu dins els contenidors.
- **Sense UI, sense operador de Kubernetes, sense Helm**: només `spire-server`, `spire-agent`,
  `spiffe-helper`, `openssl` i fitxers de configuració. Cada pas imprimeix l'ordre que executa.

![Arquitectura](../diagrams/architecture.svg)

## Topologia

| Contenidor = host | Xarxes | Paper |
|---|---|---|
| `spire-central` | it, wan | CPD: SPIRE server, **CA arrel** del trust domain `fabrica.example` |
| `historian` | it, wan | Servei IT que llegeix dades de planta (agent → CPD) |
| `spire-plant` | wan, plant | Planta: **SPIRE server niat** (CA intermèdia) + el seu agent *upstream* |
| `broker` | plant, wan | Mosquitto. mTLS al 8883, ACL per CN |
| `gateway-l3` | plant, ot | Gateway línia 3: agent → **servidor de planta** |
| `gateway-l4` | plant, ot, wan | Gateway línia 4: agent → **CPD directament** (sense servidor local) |
| `plc` | ot | PLC simulat, OPC UA sense seguretat (dispositiu *legacy*) |
| `attacker` | plant | Portàtil connectat a la xarxa de planta |

Els workloads són usuaris Unix: `collector` (1001), `intruder` (1002), `historian` (1003).
L'atestador `unix` de SPIRE identifica el procés pel seu uid (i el binari).

## Executar

```bash
./run-all.sh                 # tot, ~13 min (rotació, caducitat i tall necessiten temps real)
bash steps/03-plant-nested-server.sh   # o pas a pas
bash steps/99-down.sh        # esborra-ho tot
```

Darrera execució completa: [`run-all.log`](run-all.log).

## Els passos

| Pas | Què es fa a mà | Què demostra |
|---|---|---|
| 00 | Arrencar hosts; broker *legacy* amb usuari/contrasenya compartits | L'atacant no arriba al PLC (segmentació) |
| 01 | Collector amb contrasenya en un fitxer | **El problema**: amb la contrasenya robada l'atacant llegeix i injecta dades |
| 02 | SPIRE server al CPD | Trust bundle = CA arrel |
| 03 | Token d'un sol ús + còpia manual del bundle + entrada `-downstream` + servidor de planta | SPIRE niat: CA intermèdia de planta signada pel CPD |
| 04 | 4 agents: token + bundle + config per a cadascun | Atestació de node |
| 05 | 4 entrades de registre (selectors → SPIFFE ID, TTL curts) | La política d'identitat |
| 06 | spiffe-helper al broker + listener mTLS | El broker té identitat i recàrrega amb SIGHUP |
| 07 | spiffe-helper + collectors en mTLS; s'esborra el fitxer de contrasenya | Dades de planta a IT sense cap secret estàtic |
| 08 | Es tanca el port antic | Atacs refusats; **autenticació ≠ autorització** (ACL) |
| 09 | Res: esperar | Rotació automàtica de collector i broker |
| 10 | root copia l'SVID del gateway | **Límit honest**: l'SVID robat funciona fins que caduca (≤ TTL) |
| 11 | `docker network disconnect wan …` | Planta autònoma (línia 3) vs. línia 4 que perd la identitat; recuperació sola |

## Ordres clau (el que faria un operador)

```bash
# Node: token d'un sol ús al servidor, i a l'equip: bundle copiat a mà + agent
spire-server token generate -spiffeID spiffe://fabrica.example/node/martorell/gateway-l3 -ttl 600
spire-server bundle show > bundle.pem          # → USB / aprovisionament → gateway
spire-agent run -config agent.conf -joinToken <token>

# SPIRE niat: el CPD autoritza el servidor de planta a ser CA
spire-server entry create -parentID spiffe://fabrica.example/node/martorell/spire-upstream \
  -spiffeID spiffe://fabrica.example/martorell/spire-server -selector unix:uid:0 -downstream

# Workload: quin procés rep quina identitat
spire-server entry create -parentID spiffe://fabrica.example/node/martorell/gateway-l3 \
  -spiffeID spiffe://fabrica.example/martorell/linia3/collector-opcua \
  -selector unix:uid:1001 -dns linia3-collector -x509SVIDTTL 120

# Al gateway, com l'usuari del workload: SVID en fitxers + rotació
spiffe-helper -config helper.conf
```

## Resultats (darrera execució)

Vegeu [`run-all.log`](run-all.log). Resum:

- Abans: amb la contrasenya compartida, l'atacant **llegeix** i **injecta** dades de la línia 3.
- Després: port antic tancat; TLS sense certificat refusat; un procés d'un altre uid al mateix
  gateway rep `PermissionDenied: no identity issued`; el collector de línia 3 no pot escriure a
  línia 4 i l'historian no pot publicar (`PUBACK Not authorized`).
- Rotació: l'SVID del collector (TTL 120 s) i el del broker (300 s) canvien sols; mosquitto
  serveix el certificat nou després del SIGHUP de spiffe-helper; les dades no s'aturen.
- SVID robat: funciona mentre és vàlid (≤ 120 s), després el broker el refusa.
- Tall de WAN (200 s): línia 3 rota i publica (CA de planta); línia 4 perd l'SVID i deixa de
  publicar; en tornar l'enllaç es recupera sense intervenció.

## Trobades i trampes (reals, d'aquesta PoC)

1. **`CAP_SYS_PTRACE`**: l'atestador `unix` amb `discover_workload_path` llegeix
   `/proc/<pid>/exe` d'altres usuaris. Dins Docker, root no pot sense aquesta capacitat:
   `workload attestation failed … readlink /proc/545/exe: permission denied`.
2. **Mosquitto no entén SPIFFE ID** (URI SAN). Fa servir el CN com a usuari
   (`use_identity_as_username`). SPIRE posa el primer `-dns` de l'entrada al CN. L'ACL depèn
   doncs d'un nom que hem de mantenir a mà i alineat amb les entrades. Alternativa: un proxy
   que validi la URI SAN (Envoy amb SDS de SPIRE, ghostunnel `--allow-uri`).
3. **TLS 1.3**: el client acaba el *handshake* abans que el servidor validi el certificat del
   client. Un certificat refusat apareix com una **desconnexió**, no com un error de connexió.
   El collector creu que ha connectat i falla en publicar.
4. **mTLS només es valida en el handshake**: una connexió oberta sobreviu a la caducitat del
   certificat. Calen reconnexions periòdiques (aquí `--max-conn-age 60`).
5. **paho + reconnexió**: si es descarta un client sense `loop_stop()/disconnect()`, continua
   reconnectant en segon pla amb el mateix `client_id` i els dos clients es fan fora l'un a
   l'altre. (Error nostre, corregit a `apps/collector.py`.)
6. El trust bundle s'ha de **copiar a mà** a cada node per primer cop (o `insecure_bootstrap`,
   que no s'hauria de fer). Els *join tokens* són d'un sol ús i caduquen (10 min aquí).
7. L'autonomia d'una planta niada té límit: la vida de la seva CA intermèdia (`ca_ttl 12h`).
   Un tall més llarg que això atura la planta igual.

## Esforç manual comptat

Per 1 CPD + 1 planta + 4 hosts amb agent + 4 workloads:

- 5 *join tokens* (un per agent, inclòs l'upstream), 5 còpies de bundle, 5 configs d'agent.
- 5 entrades de registre (1 `-downstream` + 4 workloads).
- 4 configs de spiffe-helper, 1 llistat ACL alineat amb els `-dns`, canvis al broker i a l'app.
- Escalat lineal: 20 plantes × 30 gateways = 600 nodes i com a mínim 600 entrades a mantenir,
  sense comptar renovacions de CA, monitoratge, alta disponibilitat i còpies de seguretat del
  datastore. Per això existeixen els atestadors automàtics (TPM, x509pop, núvol, k8s) i eines
  per gestionar entrades.
