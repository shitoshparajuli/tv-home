# usage: remote.py KEY [KEY ...]   e.g. KEY_HOME KEY_RETURN ; "sleep:2" waits
import sys, ssl, json, base64, time, os, websocket
TOKEN = os.path.join(os.path.dirname(os.path.abspath(__file__)), ".remote-token")
name = base64.b64encode(b"MacRemote").decode()
tok = open(TOKEN).read().strip() if os.path.exists(TOKEN) else ""
def _env():
    f = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tv.env")
    v = {}
    if os.path.exists(f):
        for l in open(f):
            l = l.split("#")[0].strip()
            if "=" in l: k, x = l.split("=", 1); v[k.strip()] = x.strip()
    return v
TV_IP = os.environ.get("TV_IP") or _env().get("TV_IP")
if not TV_IP: sys.exit("Set TV_IP in tv.env (see tv.env.example)")
url = f"wss://{TV_IP}:8002/api/v2/channels/samsung.remote.control?name={name}" + (f"&token={tok}" if tok else "")
ws = websocket.create_connection(url, sslopt={"cert_reqs": ssl.CERT_NONE}, timeout=40)
msg = json.loads(ws.recv())
if msg.get("event") != "ms.channel.connect":
    print("not connected:", msg); sys.exit(1)
t = msg.get("data", {}).get("token")
if t and t != tok: open(TOKEN, "w").write(t); print("paired, token saved")
for k in sys.argv[1:]:
    if k.startswith("sleep:"): time.sleep(float(k[6:])); continue
    ws.send(json.dumps({"method": "ms.remote.control", "params": {"Cmd": "Click", "DataOfCmd": k, "Option": "false", "TypeOfRemote": "SendRemoteKey"}}))
    print("sent", k); time.sleep(0.4)
ws.close()
