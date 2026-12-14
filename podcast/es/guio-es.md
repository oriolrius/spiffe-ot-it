# SPIFFE y SPIRE: identidad de confianza entre OT e IT

LAIA: Hola, bienvenidos. Hoy hablamos de un tema que parece muy de centro de datos, pero que tiene mucho sentido en las plantas industriales: la identidad de los servicios. ¿Cómo sabe un servicio que el otro servicio es quien dice ser? Y lo haremos con SPIFFE y SPIRE. Me acompaña Jordi, arquitecto de seguridad, que ha trabajado muchos años entre el mundo OT y el mundo IT. Hola, Jordi.

JORDI: Hola, Laia. Gracias por invitarme. Y sí, es un tema que en fábrica a menudo no se plantea, hasta que un día hay un problema serio.

LAIA: Empecemos por el principio. ¿Qué es SPIFFE?

JORDI: SPIFFE es un estándar abierto. El nombre viene del inglés, y quiere decir, más o menos, un marco de identidad segura para sistemas en producción, para todo el mundo. Es un proyecto de la Cloud Native Computing Foundation, la misma fundación que cuida Kubernetes. Y la idea es muy fácil de explicar: cada programa que se ejecuta, lo que llamamos un workload, debe tener una identidad propia, verificable, y que se renueva sola.

LAIA: Un workload es un programa, entonces.

JORDI: Es un proceso que hace un trabajo. Puede ser un contenedor en Kubernetes, un servicio en una máquina virtual, o un proceso en un gateway industrial al lado de una línea de producción. Lo que importa es que es software, y que habla con otros programas.

LAIA: ¿Y hoy cómo se identifican, estos programas?

JORDI: Demasiado a menudo, con secretos estáticos. Una contraseña en un fichero de configuración. Una clave de API en una variable de entorno. Un certificado que alguien hizo a mano hace cinco años y que caduca dentro de diez. Y en las plantas es todavía peor: hay usuarios compartidos, la misma contraseña en veinte equipos, y nadie sabe quién la puso.

LAIA: Y el problema es que ese secreto se puede copiar.

JORDI: Exacto. Si alguien copia el secreto, es el servicio. No hay ninguna diferencia. Y como no caduca, lo puede usar durante meses sin que nadie lo vea. SPIFFE cambia la pregunta. No preguntamos: ¿sabes la contraseña? Preguntamos: ¿quién eres, dónde te ejecutas, y lo puede confirmar alguien de confianza?

LAIA: De acuerdo. ¿Cuáles son las piezas del estándar?

JORDI: Hay tres básicas. La primera es el identificador, el SPIFFE ID. Es un texto con forma de dirección. Empieza por spiffe, dos puntos, dos barras, después el dominio de confianza, y después una ruta. Por ejemplo: spiffe, barra, barra, fábrica punto ejemplo, barra, planta de Martorell, barra, línea tres, barra, colector OPC UA.

LAIA: Que se lee casi como una frase.

JORDI: Sí, y eso es bueno. El dominio de confianza, el trust domain, es la frontera de administración: todo lo que hay dentro confía en la misma autoridad. Y la ruta la decidimos nosotros. Podemos poner la planta, la línea, la función del servicio. Lo que no debemos poner nunca es una dirección IP, porque la IP cambia y la identidad no.

LAIA: Segunda pieza.

JORDI: El documento de identidad, que se llama SVID. Los hay de dos tipos. El más habitual es un certificado X.509, como los de cualquier web con candado, pero con el SPIFFE ID escrito dentro. El otro es un token JWT, útil cuando no podemos hacer TLS de punta a punta, por ejemplo cuando hay un balanceador de carga en medio.

LAIA: ¿Y la tercera?

JORDI: La tercera es la Workload API. Es una interfaz local, normalmente un socket en la misma máquina. El servicio pide: ¿quién soy? Y recibe su certificado, su clave privada, y el paquete de certificados de confianza, el trust bundle, para verificar a los demás. Y aquí viene el detalle clave: el servicio no presenta ningún secreto para pedirlo.

LAIA: Espera. Si no presenta ningún secreto, ¿cómo sabe el sistema que es él?

JORDI: Lo mira desde fuera. Esto se llama atestación, y es lo que hace SPIRE.

LAIA: Pues pasemos a SPIRE.

JORDI: SPIRE es la implementación de referencia de SPIFFE, también de la misma fundación. Tiene dos partes. Un servidor central, que es la autoridad que firma las identidades. Y un agente en cada máquina, que es el que habla con los workloads locales.

LAIA: ¿Y la atestación, cómo funciona?

JORDI: Se hace en dos niveles. Primero, la atestación del nodo. Cuando el agente arranca en un gateway nuevo, tiene que demostrar al servidor que es un nodo legítimo. Lo puede hacer con un token de un solo uso, con un certificado que ya lleva el equipo de fábrica, con un chip TPM, o con los datos de la nube si es una máquina virtual. Si el servidor lo acepta, el agente recibe su propia identidad.

LAIA: ¿Y el segundo nivel?

JORDI: La atestación del workload. Cuando un proceso pide una identidad por el socket local, el agente pregunta al sistema operativo quién es ese proceso. Qué usuario lo ejecuta, qué binario es, en qué contenedor corre, o en Kubernetes, qué pod y qué cuenta de servicio tiene. Con eso hace una lista de características, que llamamos selectores.

LAIA: Y estos selectores se comparan con algo.

JORDI: Con las entradas de registro. El administrador define en el servidor reglas del tipo: el proceso que corre como usuario colector, en este gateway concreto, recibe el identificador del colector OPC UA de la línea tres. Si los selectores coinciden, el agente le da el certificado. Si no, no recibe nada.

LAIA: Por lo tanto, no hay ninguna contraseña instalada en el gateway.

JORDI: Ninguna. Y además, los certificados duran poco. Por defecto, una hora. Antes de que caduquen, el agente los renueva solo, y el servicio recibe el nuevo sin reiniciar. Si alguien roba un certificado, le sirve poco tiempo.

LAIA: Muy bien. Ahora llevémoslo a una planta. Ponme un ejemplo real.

JORDI: Imaginemos una empresa con tres plantas y un centro de datos corporativo. En cada línea hay PLC, que son los controladores que mueven la maquinaria. Al lado hay un gateway industrial, un ordenador pequeño, que lee los datos de los PLC por OPC UA o por Modbus. Este gateway envía los datos a un broker MQTT en la planta. Y desde allí, los datos suben a una plataforma de datos en el centro corporativo, con servicios en Kubernetes, una base de datos de series temporales, y APIs para mantenimiento y calidad.

LAIA: La arquitectura típica, con los niveles del modelo Purdue.

JORDI: Exacto. Los niveles bajos, de control, abajo. La planta en medio. Una DMZ industrial entre OT e IT. Y el mundo corporativo arriba. Y en cada salto hay una pregunta de identidad.

LAIA: ¿Y los PLC, tienen identidad SPIFFE?

JORDI: Aquí hay que ser muy claro, y es el punto más importante de todo el episodio. SPIFFE no identifica directamente un PLC convencional. Un PLC no puede ejecutar un agente SPIRE, ni hablar con la Workload API. Lo que identificamos son los workloads que hablan con él: el colector del gateway, el servicio de histórico, la aplicación de mantenimiento.

LAIA: ¿Y cómo se protege el tramo entre el gateway y el PLC?

JORDI: Con lo que ofrezca el protocolo industrial. OPC UA, por ejemplo, tiene sus propios certificados de aplicación y sus modos de seguridad. Además, segmentación de red: el PLC solo debe aceptar conexiones de su gateway. Entonces el gateway hace de frontera. Abajo, seguridad industrial clásica. Arriba, identidad SPIFFE.

LAIA: Entendido. ¿Y del gateway hacia arriba?

JORDI: Aquí SPIFFE brilla. El colector del gateway tiene su certificado de corta duración. Cuando se conecta al broker MQTT, hacen TLS mutuo, lo que llamamos mTLS. Los dos presentan certificado, los dos verifican al otro con el trust bundle. El broker sabe que habla con el colector de la línea tres de Martorell, y el colector sabe que habla con el broker de verdad, y no con un impostor en la red.

LAIA: ¿Y todos los brokers entienden estos certificados?

JORDI: Todos entienden TLS mutuo. Pero no todos saben leer el SPIFFE ID, que va en un campo concreto del certificado. Algunos leen solo el nombre común. En esos casos, ponemos un proxy delante, por ejemplo Envoy, que sí lo entiende, y que recibe los certificados de SPIRE automáticamente. El servicio de detrás ni se entera.

LAIA: ¿Y hacia el centro corporativo?

JORDI: El mismo patrón. El servicio que reenvía los datos de la planta a la nube, o al centro de datos, se autentica con su SVID. En Kubernetes, el agente SPIRE corre en cada nodo, y cada pod recibe su identidad según su espacio de nombres y su cuenta de servicio. Ya no hace falta repartir contraseñas de base de datos con ficheros.

LAIA: Ahora, una cosa que a menudo se mezcla. Identidad, autenticación, autorización. ¿Son lo mismo?

JORDI: No, y es un error muy común. La identidad es quién eres: el SPIFFE ID. La autenticación es demostrarlo en una conexión concreta: el TLS mutuo con el certificado. Y la autorización es qué puedes hacer: leer este tema MQTT, escribir en esta tabla, o llamar a esta API. SPIFFE te da las dos primeras. La tercera la tienes que decidir tú.

LAIA: Con un ejemplo.

JORDI: El colector de la línea tres puede publicar en los temas de la línea tres, y nada más. No puede leer los de la línea cuatro, ni puede enviar órdenes hacia abajo. El servicio de mantenimiento puede leer de todas las líneas, pero no escribir. Estas reglas van en el broker, en el proxy, o en un motor de políticas. Y lo mejor es que las reglas hablan de identidades, no de direcciones IP.

LAIA: Y esto es muy importante en OT, donde escribir puede querer decir mover una máquina.

JORDI: Exactamente. Leer datos es una cosa. Cambiar una consigna de un PLC es otra muy distinta. Yo separaría siempre los servicios que leen de los que pueden escribir, con identidades distintas y reglas muy estrictas para los segundos.

LAIA: Hablemos del caso difícil. ¿Qué pasa cuando una planta pierde la conexión con el centro corporativo?

JORDI: Es la pregunta que siempre sale, y con razón. Las plantas no pueden parar porque cae el enlace. Si tenemos un único servidor SPIRE en el centro de datos, el agente de la planta guarda los certificados que ya tiene, y los sigue sirviendo. Pero no puede obtener nuevos. Cuando llega la caducidad, los servicios se quedan sin identidad válida.

LAIA: Y con certificados de una hora, esto es poco margen.

JORDI: Muy poco. Por eso, en la industria, el diseño habitual es poner un servidor SPIRE en cada planta. SPIRE lo permite con una topología anidada: el servidor de la planta recibe su autoridad del servidor central, y firma las identidades locales. Si el enlace cae, la planta sigue emitiendo y renovando certificados sola.

LAIA: ¿Y hay otra opción?

JORDI: La federación. Cada planta es su propio dominio de confianza, con su propia autoridad. Y el centro corporativo y las plantas se intercambian los paquetes de confianza. Así, una planta comprometida no compromete a las demás, y cada planta es autónoma. A cambio, hay que gestionar bien estos intercambios. También se puede alargar un poco la duración de los certificados en la planta, pero eso es un compromiso: más autonomía, pero más tiempo útil si alguien roba uno.

LAIA: ¿Y los servicios que cruzan la DMZ entre OT e IT?

JORDI: La DMZ es el lugar donde las dos identidades se encuentran. Yo pondría pocos servicios, con identidades muy concretas: el servicio que replica datos hacia arriba, y nada más. Y siempre con conexiones que salen de la zona más protegida hacia la menos protegida, no al revés.

LAIA: Para acabar, recomendaciones prácticas para empezar.

JORDI: Primera: empieza por el tramo del gateway hacia arriba, no por los PLC. Segunda: define bien los nombres de los SPIFFE ID antes de desplegar, con la planta, la línea y la función. Tercera: diseña el caso de desconexión desde el primer día, con un servidor por planta o con federación. Cuarta: separa identidad y autorización, y escribe las reglas con identidades. Y quinta: no olvides la seguridad industrial de siempre en el tramo bajo: segmentación, y los certificados propios de OPC UA.

LAIA: ¿Un resumen en una frase?

JORDI: Que cada servicio demuestre quién es con una identidad corta y automática, en lugar de un secreto que dura para siempre. Y que la planta pueda seguir sola cuando se apaga el enlace.

LAIA: Perfecto. Muchas gracias, Jordi.

JORDI: A ti, Laia. Ha sido un placer.

LAIA: Y a vosotros, gracias por escucharnos. Hasta el próximo episodio.
