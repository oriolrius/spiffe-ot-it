# SPIFFE and SPIRE: trusted identity between OT and IT

LAIA: Hello, and welcome. Today we talk about a topic that sounds very data centre, but makes a lot of sense in industrial plants: the identity of services. How does one service know that the other service is who it says it is? We will answer that with SPIFFE and SPIRE. With me is Jordi, a security architect who has worked for many years between the OT world and the IT world. Hello, Jordi.

JORDI: Hello, Laia. Thanks for having me. And yes, this is a topic that factories often ignore, until the day there is a serious problem.

LAIA: Let's start at the beginning. What is SPIFFE?

JORDI: SPIFFE is an open standard. The name means Secure Production Identity Framework For Everyone. It is a project of the Cloud Native Computing Foundation, the same foundation that looks after Kubernetes. And the idea is very simple to state: every program that runs, what we call a workload, should have its own identity, one that can be verified, and that renews itself.

LAIA: So a workload is a program.

JORDI: It is a process that does a job. It can be a container in Kubernetes, a service on a virtual machine, or a process on an industrial gateway next to a production line. What matters is that it is software, and that it talks to other programs.

LAIA: And today, how do these programs identify themselves?

JORDI: Far too often, with static secrets. A password in a configuration file. An API key in an environment variable. A certificate that someone made by hand five years ago, which expires ten years from now. And in plants it is even worse: shared users, the same password on twenty devices, and nobody knows who set it.

LAIA: And the problem is that the secret can be copied.

JORDI: Exactly. If someone copies the secret, they are the service. There is no difference. And because it never expires, they can use it for months and nobody notices. SPIFFE changes the question. We do not ask: do you know the password? We ask: who are you, where do you run, and can someone we trust confirm it?

LAIA: All right. What are the pieces of the standard?

JORDI: There are three basic ones. The first is the identifier, the SPIFFE ID. It is a text that looks like an address. It starts with spiffe, colon, slash, slash, then the trust domain, and then a path. For example: spiffe, slash, slash, factory dot example, slash, the Martorell plant, slash, line three, slash, OPC UA collector.

LAIA: It reads almost like a sentence.

JORDI: Yes, and that is a good thing. The trust domain is the administrative boundary: everything inside it trusts the same authority. And we choose the path. We can put in the plant, the line, the job of the service. What we must never put in is an IP address, because the IP changes and the identity does not.

LAIA: Second piece.

JORDI: The identity document, which is called an SVID. There are two kinds. The most common is an X.509 certificate, like the ones on any website with a padlock, but with the SPIFFE ID written inside. The other is a JWT token, which is useful when we cannot do TLS end to end, for example when there is a load balancer in the middle.

LAIA: And the third?

JORDI: The third is the Workload API. It is a local interface, usually a socket on the same machine. The service asks it: who am I? And it gets back its certificate, its private key, and the set of trusted certificates, the trust bundle, to verify the others. And here is the key detail: the service does not present any secret to ask for it.

LAIA: Wait. If it presents no secret, how does the system know it is really that service?

JORDI: It looks at it from the outside. This is called attestation, and it is what SPIRE does.

LAIA: Then let's move on to SPIRE.

JORDI: SPIRE is the reference implementation of SPIFFE, from the same foundation. It has two parts. A central server, which is the authority that signs the identities. And an agent on each machine, which is the one that talks to the local workloads.

LAIA: And how does attestation work?

JORDI: It happens at two levels. First, node attestation. When the agent starts on a new gateway, it must prove to the server that it is a legitimate node. It can do that with a one-time token, with a certificate the device got at the factory, with a TPM chip, or with cloud metadata if it is a virtual machine. If the server accepts it, the agent gets its own identity.

LAIA: And the second level?

JORDI: Workload attestation. When a process asks for an identity through the local socket, the agent asks the operating system who that process is. Which user runs it, which binary it is, which container it runs in, or in Kubernetes, which pod and which service account it has. From that it builds a list of properties, which we call selectors.

LAIA: And these selectors are compared with something.

JORDI: With registration entries. The administrator defines rules on the server, like this one: the process that runs as the collector user, on this specific gateway, gets the identifier of the OPC UA collector of line three. If the selectors match, the agent gives it the certificate. If not, it gets nothing.

LAIA: So there is no password installed on the gateway.

JORDI: None at all. And the certificates are short-lived. By default, one hour. Before they expire, the agent renews them by itself, and the service gets the new one without a restart. If someone steals a certificate, it is useful to them only for a short time.

LAIA: Very good. Now let's take this to a plant. Give me a real example.

JORDI: Picture a company with three plants and a corporate data centre. On each line there are PLCs, the controllers that move the machinery. Next to them there is an industrial gateway, a small computer that reads data from the PLCs over OPC UA or Modbus. The gateway sends the data to an MQTT broker in the plant. And from there, the data goes up to a data platform in the corporate centre, with services on Kubernetes, a time series database, and APIs for maintenance and quality.

LAIA: The typical architecture, with the levels of the Purdue model.

JORDI: Exactly. The low control levels at the bottom. The plant in the middle. An industrial DMZ between OT and IT. And the corporate world at the top. And at every step there is an identity question.

LAIA: And the PLCs, do they get a SPIFFE identity?

JORDI: Here we must be very clear, and this is the most important point of the whole episode. SPIFFE does not directly identify a conventional PLC. A PLC cannot run a SPIRE agent, or talk to the Workload API. What we identify are the workloads that talk to it: the gateway collector, the historian service, the maintenance application.

LAIA: And how do we protect the link between the gateway and the PLC?

JORDI: With whatever the industrial protocol offers. OPC UA, for example, has its own application certificates and its own security modes. On top of that, network segmentation: the PLC should only accept connections from its gateway. Then the gateway becomes the boundary. Below it, classic industrial security. Above it, SPIFFE identity.

LAIA: Got it. And from the gateway upwards?

JORDI: This is where SPIFFE shines. The gateway collector has its short-lived certificate. When it connects to the MQTT broker, they do mutual TLS, what we call mTLS. Both present a certificate, and both verify the other with the trust bundle. The broker knows it is talking to the line three collector in Martorell, and the collector knows it is talking to the real broker, and not to an impostor on the network.

LAIA: And do all brokers understand these certificates?

JORDI: They all understand mutual TLS. But not all of them can read the SPIFFE ID, which sits in a specific field of the certificate. Some only read the common name. In those cases we put a proxy in front, for example Envoy, which does understand it, and which gets its certificates from SPIRE automatically. The service behind it does not even notice.

LAIA: And towards the corporate centre?

JORDI: The same pattern. The service that forwards plant data to the cloud, or to the data centre, authenticates with its SVID. In Kubernetes, the SPIRE agent runs on every node, and every pod gets its identity from its namespace and its service account. There is no more need to hand out database passwords in files.

LAIA: Now, something that often gets mixed up. Identity, authentication, authorization. Are they the same?

JORDI: No, and it is a very common mistake. Identity is who you are: the SPIFFE ID. Authentication is proving it on a specific connection: mutual TLS with the certificate. And authorization is what you are allowed to do: read this MQTT topic, write to this table, or call this API. SPIFFE gives you the first two. You have to decide the third one yourself.

LAIA: With an example.

JORDI: The line three collector can publish to the line three topics, and nothing else. It cannot read the line four topics, and it cannot send commands downwards. The maintenance service can read from every line, but not write. These rules go in the broker, in the proxy, or in a policy engine. And the best part is that the rules talk about identities, not IP addresses.

LAIA: And that is very important in OT, where writing can mean moving a machine.

JORDI: Exactly. Reading data is one thing. Changing a PLC set point is something very different. I would always separate the services that read from the ones that can write, with different identities and very strict rules for the second group.

LAIA: Let's talk about the hard case. What happens when a plant loses its connection to the corporate centre?

JORDI: That question always comes up, and for good reason. Plants cannot stop because a link goes down. If we have a single SPIRE server in the data centre, the plant agent keeps the certificates it already has, and keeps serving them. But it cannot get new ones. When they expire, the services are left without a valid identity.

LAIA: And with one-hour certificates, that is not much margin.

JORDI: Very little. That is why, in industry, the usual design is a SPIRE server in every plant. SPIRE supports this with a nested topology: the plant server gets its authority from the central server, and signs the local identities. If the link goes down, the plant keeps issuing and renewing certificates on its own.

LAIA: Is there another option?

JORDI: Federation. Each plant is its own trust domain, with its own authority. And the corporate centre and the plants exchange their trust bundles. That way, a compromised plant does not compromise the others, and every plant is autonomous. In return, you have to manage those exchanges well. You can also make certificates last a bit longer in the plant, but that is a trade-off: more autonomy, but more useful time if someone steals one.

LAIA: And the services that cross the DMZ between OT and IT?

JORDI: The DMZ is where the two identity worlds meet. I would put very few services there, with very specific identities: the service that replicates data upwards, and nothing else. And always with connections that go from the more protected zone to the less protected one, never the other way round.

LAIA: To finish, practical advice to get started.

JORDI: First: start with the part from the gateway upwards, not with the PLCs. Second: define your SPIFFE ID names well before you deploy, with the plant, the line and the job. Third: design the disconnected case from day one, with a server per plant or with federation. Fourth: keep identity and authorization separate, and write your rules with identities. And fifth: do not forget the usual industrial security on the lower part: segmentation, and the OPC UA certificates.

LAIA: A summary in one sentence?

JORDI: Every service proves who it is with a short, automatic identity, instead of a secret that lasts forever. And the plant can carry on alone when the link goes dark.

LAIA: Perfect. Thank you very much, Jordi.

JORDI: Thank you, Laia. It was a pleasure.

LAIA: And thanks to all of you for listening. See you in the next episode.
