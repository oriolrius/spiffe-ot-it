"""OPC UA PLC simulator for line 3 and line 4 (legacy device: no SPIFFE, SecurityPolicy None).
It is only reachable on the 'ot' network: segmentation is its protection."""
import asyncio, math, random, logging
from asyncua import Server, ua

async def main():
    logging.basicConfig(level=logging.WARNING)
    srv = Server(); await srv.init()
    srv.set_endpoint("opc.tcp://0.0.0.0:4840/plc/")
    srv.set_server_name("PLC simulator Martorell")
    srv.set_security_policy([ua.SecurityPolicyType.NoSecurity])
    ns = await srv.register_namespace("urn:fabrica:martorell")
    lines = {}
    for line in ("Linia3", "Linia4"):
        o = await srv.nodes.objects.add_object(ns, line)
        lines[line] = {n: await o.add_variable(ns, n, v) for n, v in
                       (("Temperature", 60.0), ("Speed", 1200.0), ("Counter", 0))}
    print("PLC OPC UA server on opc.tcp://plc:4840/plc/", flush=True)
    t = 0
    async with srv:
        while True:
            t += 1
            for i, (line, v) in enumerate(lines.items()):
                await v["Temperature"].write_value(round(60 + 5 * math.sin(t / 10 + i) + random.random(), 2))
                await v["Speed"].write_value(round(1200 + 30 * math.cos(t / 7 + i), 1))
                await v["Counter"].write_value(t * (i + 1))
            await asyncio.sleep(1)

asyncio.run(main())
