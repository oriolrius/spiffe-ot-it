"""One-shot MQTT test client. Exit 0 = the action worked, 1 = refused/failed.
  mqtt_probe.py --mode password --user U --password P --pub TOPIC MSG
  mqtt_probe.py --mode mtls --certdir DIR --sub TOPIC
  mqtt_probe.py --mode notls-cert --pub TOPIC MSG     (TLS without a client certificate)"""
import argparse, os, ssl, sys, time, threading
import paho.mqtt.client as mqtt
sys.path.insert(0, os.path.dirname(__file__)); import spiffe_tls

p = argparse.ArgumentParser()
p.add_argument("--mode", choices=["password", "mtls", "notls-cert"], required=True)
p.add_argument("--host", default="broker"); p.add_argument("--user"); p.add_argument("--password"); p.add_argument("--certdir")
p.add_argument("--pub", nargs=2, metavar=("TOPIC", "MSG")); p.add_argument("--sub"); p.add_argument("--timeout", type=float, default=8)
a = p.parse_args()
c = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2, client_id=f"probe-{os.getpid()}", protocol=mqtt.MQTTv5)
port = 1883
if a.mode == "password": c.username_pw_set(a.user, a.password)
elif a.mode == "mtls": c.tls_set_context(spiffe_tls.client_context(a.certdir)); port = 8883
else:
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_CLIENT); ctx.check_hostname = False; ctx.verify_mode = ssl.CERT_NONE
    c.tls_set_context(ctx); port = 8883
done, result = threading.Event(), {"ok": False, "msg": "timeout"}
def on_connect(cl, u, f, rc, pr):
    if rc.is_failure: result.update(msg=f"CONNACK refused: {rc}"); done.set(); return
    if a.pub: cl.publish(a.pub[0], a.pub[1], qos=1)
    if a.sub: cl.subscribe(a.sub, qos=1)
def on_publish(cl, u, mid, rc, pr):
    result.update(ok=not rc.is_failure, msg=f"PUBACK {rc}"); done.set()
def on_subscribe(cl, u, mid, rcs, pr):
    if rcs[0].is_failure: result.update(msg=f"SUBACK {rcs[0]}"); done.set()
def on_message(cl, u, m):
    result.update(ok=True, msg=f"received {m.topic} {m.payload.decode()[:120]}"); done.set()
def on_disconnect(cl, u, f, rc, pr):
    # TLS 1.3: the server checks the client certificate after the client finished the handshake,
    # so a refused certificate shows up as a disconnect, not as a connect error.
    if not done.is_set(): result.update(msg=f"connection closed by the broker ({rc})"); done.set()
c.on_connect, c.on_publish, c.on_subscribe, c.on_message, c.on_disconnect = on_connect, on_publish, on_subscribe, on_message, on_disconnect
try:
    c.connect(a.host, port, keepalive=10); c.loop_start(); done.wait(a.timeout); c.loop_stop()
except Exception as e:
    result.update(msg=f"{type(e).__name__}: {e}")
print(("OK   " if result["ok"] else "FAIL ") + result["msg"]); sys.exit(0 if result["ok"] else 1)
