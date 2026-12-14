# SPIFFE i SPIRE: identitat de confiança entre OT i IT

LAIA: Hola, benvinguts. Avui parlem d'un tema que sembla molt de centre de dades, però que té molt de sentit a les plantes industrials: la identitat dels serveis. Com sap un servei que l'altre servei és qui diu ser? I ho farem amb SPIFFE i SPIRE. Tinc amb mi en Jordi, arquitecte de seguretat, que ha treballat molts anys entre el món OT i el món IT. Hola, Jordi.

JORDI: Hola, Laia. Gràcies per convidar-me. I sí, és un tema que a fàbrica sovint no es planteja, fins que un dia hi ha un problema seriós.

LAIA: Comencem pel principi. Què és SPIFFE?

JORDI: SPIFFE és un estàndard obert. El nom ve de l'anglès, i vol dir, més o menys, un marc d'identitat segura per a sistemes en producció, per a tothom. És un projecte de la Cloud Native Computing Foundation, la mateixa fundació que cuida Kubernetes. I la idea és molt simple de dir: cada programa que corre, el que anomenem un workload, ha de tenir una identitat pròpia, verificable, i que es renova sola.

LAIA: Un workload és un programa, doncs.

JORDI: És un procés que fa una feina. Pot ser un contenidor a Kubernetes, un servei a una màquina virtual, o un procés en un gateway industrial al costat d'una línia de producció. El que importa és que és programari, i que parla amb altres programes.

LAIA: I avui com s'identifiquen, aquests programes?

JORDI: Massa sovint, amb secrets estàtics. Una contrasenya en un fitxer de configuració. Una clau d'API en una variable d'entorn. Un certificat que algú va fer a mà fa cinc anys i que caduca d'aquí a deu. I a les plantes encara és pitjor: hi ha usuaris compartits, la mateixa contrasenya a vint equips, i ningú sap qui la va posar.

LAIA: I el problema és que aquest secret es pot copiar.

JORDI: Exacte. Si algú copia el secret, és el servei. No hi ha cap diferència. I com que no caduca, el pot fer servir mesos sense que ningú ho vegi. SPIFFE canvia la pregunta. No preguntem: saps la contrasenya? Preguntem: qui ets, on corres, i ho pot confirmar algú de confiança?

LAIA: D'acord. Quines són les peces de l'estàndard?

JORDI: N'hi ha tres de bàsiques. La primera és l'identificador, el SPIFFE ID. És un text amb forma d'adreça. Comença per spiffe, dos punts, dues barres, després el domini de confiança, i després un camí. Per exemple: spiffe, barra, barra, fàbrica punt exemple, barra, planta de Martorell, barra, línia tres, barra, col·lector OPC UA.

LAIA: Que es llegeix gairebé com una frase.

JORDI: Sí, i això és bo. El domini de confiança, el trust domain, és la frontera d'administració: tot el que hi ha a dins confia en la mateixa autoritat. I el camí el decidim nosaltres. Podem posar la planta, la línia, la funció del servei. El que no hi hem de posar mai és una adreça IP, perquè la IP canvia i la identitat no.

LAIA: Segona peça.

JORDI: El document d'identitat, que es diu SVID. N'hi ha de dos tipus. El més habitual és un certificat X.509, com els de qualsevol web amb candau, però amb el SPIFFE ID escrit a dins. L'altre és un token JWT, útil quan no podem fer TLS de punta a punta, per exemple quan hi ha un balancejador de càrrega al mig.

LAIA: I la tercera?

JORDI: La tercera és la Workload API. És una interfície local, normalment un socket a la mateixa màquina. El servei hi demana: qui soc? I rep el seu certificat, la seva clau privada, i el paquet de certificats de confiança, el trust bundle, per verificar els altres. I aquí ve el detall clau: el servei no presenta cap secret per demanar-ho.

LAIA: Espera. Si no presenta cap secret, com sap el sistema que és ell?

JORDI: Ho mira des de fora. Això es diu atestació, i és el que fa SPIRE.

LAIA: Doncs passem a SPIRE.

JORDI: SPIRE és la implementació de referència de SPIFFE, també de la mateixa fundació. Té dues parts. Un servidor central, que és l'autoritat que signa les identitats. I un agent a cada màquina, que és el que parla amb els workloads locals.

LAIA: I l'atestació, com funciona?

JORDI: Es fa en dos nivells. Primer, l'atestació del node. Quan l'agent arrenca en un gateway nou, ha de demostrar al servidor que és un node legítim. Ho pot fer amb un token d'un sol ús, amb un certificat que ja porta l'equip de fàbrica, amb un xip TPM, o amb les dades del núvol si és una màquina virtual. Si el servidor ho accepta, l'agent rep la seva pròpia identitat.

LAIA: I el segon nivell?

JORDI: L'atestació del workload. Quan un procés demana una identitat pel socket local, l'agent pregunta al sistema operatiu qui és aquest procés. Quin usuari l'executa, quin binari és, en quin contenidor corre, o a Kubernetes, quin pod i quin compte de servei té. Amb això fa una llista de característiques, que en diem selectors.

LAIA: I aquests selectors es comparen amb alguna cosa.

JORDI: Amb les entrades de registre. L'administrador defineix al servidor regles del tipus: el procés que corre com a usuari col·lector, en aquest gateway concret, rep l'identificador del col·lector OPC UA de la línia tres. Si els selectors coincideixen, l'agent li dona el certificat. Si no, no rep res.

LAIA: Per tant, no hi ha cap contrasenya instal·lada al gateway.

JORDI: Cap. I a més, els certificats duren poc. Per defecte, una hora. Abans que caduquin, l'agent els renova sol, i el servei rep el nou sense reiniciar. Si algú roba un certificat, li serveix poca estona.

LAIA: Molt bé. Ara portem-ho a una planta. Fes-me un exemple real.

JORDI: Imaginem una empresa amb tres plantes i un centre de dades corporatiu. A cada línia hi ha PLC, que són els controladors que mouen la maquinària. Al costat hi ha un gateway industrial, un ordinador petit, que llegeix les dades dels PLC per OPC UA o per Modbus. Aquest gateway envia les dades a un broker MQTT a la planta. I des d'allà, les dades pugen a una plataforma de dades al centre corporatiu, amb serveis a Kubernetes, una base de dades de sèries temporals, i APIs per a manteniment i qualitat.

LAIA: L'arquitectura típica, amb els nivells del model Purdue.

JORDI: Exacte. Els nivells baixos, de control, a baix. La planta al mig. Una DMZ industrial entre OT i IT. I el món corporatiu a dalt. I a cada salt hi ha una pregunta d'identitat.

LAIA: I els PLC, tenen identitat SPIFFE?

JORDI: Aquí cal ser molt clar, i és el punt més important de tot el capítol. SPIFFE no identifica directament un PLC convencional. Un PLC no pot executar un agent SPIRE, ni parlar amb la Workload API. El que identifiquem són els workloads que parlen amb ell: el col·lector del gateway, el servei d'historial, l'aplicació de manteniment.

LAIA: I com es protegeix el tram entre el gateway i el PLC?

JORDI: Amb el que ofereixi el protocol industrial. OPC UA, per exemple, té els seus propis certificats d'aplicació i els seus modes de seguretat. A més, segmentació de xarxa: el PLC només ha d'acceptar connexions del seu gateway. Llavors el gateway fa de frontera. A baix, seguretat industrial clàssica. A dalt, identitat SPIFFE.

LAIA: Entesos. I del gateway cap amunt?

JORDI: Aquí SPIFFE llueix. El col·lector del gateway té el seu certificat de curta durada. Quan es connecta al broker MQTT, fan TLS mutu, el que anomenem mTLS. Tots dos presenten certificat, tots dos verifiquen l'altre amb el trust bundle. El broker sap que parla amb el col·lector de la línia tres de Martorell, i el col·lector sap que parla amb el broker de veritat, i no amb un impostor a la xarxa.

LAIA: I tots els brokers entenen aquests certificats?

JORDI: Tots entenen TLS mutu. Però no tots saben llegir el SPIFFE ID, que va en un camp concret del certificat. Alguns llegeixen només el nom comú. En aquests casos, posem un proxy davant, per exemple Envoy, que sí que l'entén, i que rep els certificats de SPIRE automàticament. El servei de darrere ni se n'assabenta.

LAIA: I cap al centre corporatiu?

JORDI: El mateix patró. El servei que reenvia les dades de la planta al núvol, o al centre de dades, s'autentica amb el seu SVID. A Kubernetes, l'agent SPIRE corre a cada node, i cada pod rep la seva identitat segons el seu espai de noms i el seu compte de servei. Ja no cal repartir contrasenyes de base de dades amb fitxers.

LAIA: Ara, una cosa que sovint es barreja. Identitat, autenticació, autorització. Són el mateix?

JORDI: No, i és un error molt comú. La identitat és qui ets: el SPIFFE ID. L'autenticació és demostrar-ho en una connexió concreta: el TLS mutu amb el certificat. I l'autorització és què pots fer: llegir aquest tema MQTT, escriure en aquesta taula, o cridar aquesta API. SPIFFE et dona les dues primeres. La tercera l'has de decidir tu.

LAIA: Amb un exemple.

JORDI: El col·lector de la línia tres pot publicar als temes de la línia tres, i prou. No pot llegir els de la línia quatre, ni pot enviar ordres cap avall. El servei de manteniment pot llegir de totes les línies, però no escriure. Aquestes regles van al broker, al proxy, o en un motor de polítiques. I el millor és que les regles parlen d'identitats, no d'adreces IP.

LAIA: I això és molt important a OT, on escriure pot voler dir moure una màquina.

JORDI: Exactament. Llegir dades és una cosa. Canviar una consigna d'un PLC és una altra de molt diferent. Jo separaria sempre els serveis que llegeixen dels que poden escriure, amb identitats diferents i regles molt estrictes per als segons.

LAIA: Parlem del cas difícil. Què passa quan una planta perd la connexió amb el centre corporatiu?

JORDI: És la pregunta que sempre surt, i amb raó. Les plantes no poden parar perquè cau l'enllaç. Si tenim un únic servidor SPIRE al centre de dades, l'agent de la planta guarda els certificats que ja té, i els continua servint. Però no en pot obtenir de nous. Quan arriba la caducitat, els serveis es queden sense identitat vàlida.

LAIA: I amb certificats d'una hora, això és poc marge.

JORDI: Molt poc. Per això, a la indústria, el disseny habitual és posar un servidor SPIRE a cada planta. SPIRE ho permet amb una topologia niada: el servidor de la planta rep la seva autoritat del servidor central, i signa les identitats locals. Si l'enllaç cau, la planta continua emetent i renovant certificats sola.

LAIA: I hi ha una altra opció?

JORDI: La federació. Cada planta és el seu propi domini de confiança, amb la seva pròpia autoritat. I el centre corporatiu i les plantes s'intercanvien els paquets de confiança. Així, una planta compromesa no compromet les altres, i cada planta és autònoma. A canvi, cal gestionar bé aquests intercanvis. També es pot allargar una mica la durada dels certificats a la planta, però això és un compromís: més autonomia, però més temps útil si algú en roba un.

LAIA: I els serveis que travessen la DMZ entre OT i IT?

JORDI: La DMZ és el lloc on les dues identitats es troben. Jo hi posaria pocs serveis, amb identitats molt concretes: el servei que replica dades cap amunt, i prou. I sempre amb connexions que surten de la zona més protegida cap a la menys protegida, no al revés.

LAIA: Per acabar, recomanacions pràctiques per començar.

JORDI: Primera: comença pel tram del gateway cap amunt, no pels PLC. Segona: defineix bé els noms dels SPIFFE ID abans de desplegar, amb la planta, la línia i la funció. Tercera: dissenya el cas de desconnexió des del primer dia, amb un servidor per planta o amb federació. Quarta: separa identitat i autorització, i escriu les regles amb identitats. I cinquena: no oblidis la seguretat industrial de sempre al tram baix: segmentació, i els certificats propis d'OPC UA.

LAIA: Un resum en una frase?

JORDI: Que cada servei demostri qui és amb una identitat curta i automàtica, en lloc d'un secret que dura per sempre. I que la planta pugui continuar sola quan s'apaga l'enllaç.

LAIA: Perfecte. Moltes gràcies, Jordi.

JORDI: A tu, Laia. Ha estat un plaer.

LAIA: I a vosaltres, gràcies per escoltar-nos. Fins al proper episodi.
