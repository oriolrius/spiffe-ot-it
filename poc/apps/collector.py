"""Edge collector: reads the PLC by OPC UA and publishes to MQTT.
  --mode password : BEFORE  (static user/password on port 1883)
  --mode mtls     : AFTER   (X.509-SVID from SPIRE on port 8883, broker SPIFFE ID checked)"""
import argparse, asyncio, json, os, sys, time
import paho.mqtt.client as mqtt
from asyncua import Client as Opc
sys.path.insert(0, os.path.dirname(__file__)); import spiffe_tls

p = argparse.ArgumentParser()
p.add_argument("--line", default="linia3"); p.add_argument("--mode", choices=["password", "mtls"], required=True)
p.add_argument("--user"); p.add_argument("--password"); p.add_argument("--certdir")
p.add_argument("--broker-id", default="spiffe://fabrica.example/martorell/mqtt-broker")
p.add_argument("--max-conn-age", type=int, default=60, help="reconnect every N s (TLS is checked only at handshake)")
a = p.parse_args()
TOPIC = f"fabrica/martorell/{a.line}/telemetry"
log = lambda *m: print(time.strftime("%H:%M:%S"), *m, flush=True)

def connect():
    c = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, client_id=f"collector-{a.line}", protocol=mqtt.MQTTv5)
    if a.mode == "password":
        c.username_pw_set(a.user, a.password); port = 1883
    else:
        c.tls_set_context(spiffe_tls.client_context(a.certdir)); port = 8883
        s = spiffe_tls.cert_summary(os.path.join(a.certdir, "svid.pem"))
        log(f"my SVID {s['spiffe_id']} serial {s['serial']} expires {s['not_after']}")
    c.connect("broker", port, keepalive=30)
    if a.mode == "mtls":
        peer = spiffe_tls.spiffe_id_of(c.socket().getpeercert(binary_form=True))
        if peer != a.broker_id:
            raise SystemExit(f"broker SPIFFE ID {peer} != {a.broker_id}: refusing")
        log(f"broker is {peer} (checked)")
    c.loop_start(); return c

async def main():
    opc = Opc("opc.tcp://plc:4840/plc/"); await opc.connect()
    ns = await opc.get_namespace_index("urn:fabrica:martorell")
    obj = await opc.nodes.objects.get_child(f"{ns}:{a.line.capitalize()}")
    vars_ = {n: await obj.get_child(f"{ns}:{n}") for n in ("Temperature", "Speed", "Counter")}
    c, since, mtime = None, 0, 0
    while True:
        try:
            cur = os.path.getmtime(os.path.join(a.certdir, "svid.pem")) if a.mode == "mtls" else 0
            if c is None or cur != mtime or time.time() - since > a.max_conn_age:
                if c: c.loop_stop(); c.disconnect()
                c = None; c = connect(); since, mtime = time.time(), cur
                time.sleep(0.5)
            data = {n: await v.read_value() for n, v in vars_.items()}
            info = c.publish(TOPIC, json.dumps(data), qos=1); info.wait_for_publish(5)
            log(f"published {TOPIC} {data}")
        except Exception as e:
            log(f"ERROR {type(e).__name__}: {e}")
            if c:  # stop the old client: paho would reconnect it in the background with the same client id
                c.loop_stop(); c.disconnect()
            c = None
        await asyncio.sleep(3)

asyncio.run(main())
