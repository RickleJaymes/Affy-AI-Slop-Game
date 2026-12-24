#!/usr/bin/env python3
"""A home router that speaks UPnP and a STUN server, for testing on one computer.
Usage: fake_router.py <file for the log> [refuse|lease|private]
  refuse   says no to every opening      lease   only wants openings with an end
  private  has a private address itself, like behind a provider's shared one
Logs one line per request it understands. Runs until it is killed."""
import http.server, re, socket, struct, sys, threading

LOG, MODE = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else ""
PUBLIC = "100.70.1.2" if MODE == "private" else "93.184.216.34"
SERVICE = "urn:schemas-upnp-org:service:WANIPConnection:1"
DESCRIPTION = f"""<?xml version="1.0"?><root xmlns="urn:schemas-upnp-org:device-1-0"><specVersion><major>1</major><minor>0</minor></specVersion>
<device><deviceType>urn:schemas-upnp-org:device:InternetGatewayDevice:1</deviceType><friendlyName>Test</friendlyName><UDN>uuid:1</UDN><deviceList><device>
<deviceType>urn:schemas-upnp-org:device:WANDevice:1</deviceType><UDN>uuid:2</UDN><serviceList><service><serviceType>urn:schemas-upnp-org:service:WANCommonInterfaceConfig:1</serviceType><serviceId>urn:upnp-org:serviceId:WANCommonIFC1</serviceId><controlURL>/cif</controlURL><eventSubURL>/evt</eventSubURL><SCPDURL>/cif.xml</SCPDURL></service></serviceList><deviceList><device><deviceType>urn:schemas-upnp-org:device:WANConnectionDevice:1</deviceType><UDN>uuid:3</UDN>
<serviceList><service><serviceType>{SERVICE}</serviceType><serviceId>urn:upnp-org:serviceId:WANIPConn1</serviceId><controlURL>/ctl</controlURL><eventSubURL>/evt</eventSubURL><SCPDURL>/scpd.xml</SCPDURL></service></serviceList>
</device></deviceList></device></deviceList></device></root>"""


def log(line):
    with open(LOG, "a") as f:
        f.write(line + "\n")


class Web(http.server.BaseHTTPRequestHandler):
    def reply(self, code, body):
        data = body.encode()
        self.send_response(code)
        self.send_header("Content-Type", "text/xml")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        self.reply(200, DESCRIPTION)

    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode()
        action = re.search(r"#(\w+)", self.headers.get("SOAPAction", ""))
        action = action.group(1) if action else "?"
        value = lambda name: (re.search(f"<{name}[^>]*>([^<]*)<", body) or [None, ""])[1]
        extra, fault = "", 0
        if action == "GetExternalIPAddress":
            extra = f"<NewExternalIPAddress>{PUBLIC}</NewExternalIPAddress>"
        elif action == "GetStatusInfo":
            extra = "<NewConnectionStatus>Connected</NewConnectionStatus><NewLastConnectionError>ERROR_NONE</NewLastConnectionError><NewUptime>1000</NewUptime>"
        elif action == "AddPortMapping":
            lease = value("NewLeaseDuration")
            fault = 718 if MODE == "refuse" else (402 if MODE == "lease" and lease in ("", "0") else 0)
            log(f"{'no' if fault else 'open'} {value('NewExternalPort')} {value('NewProtocol')} to {value('NewInternalClient')}:{value('NewInternalPort')} lease {lease}")
        elif action == "DeletePortMapping":
            log(f"close {value('NewExternalPort')} {value('NewProtocol')}")
        inner = f'<u:{action}Response xmlns:u="{SERVICE}">{extra}</u:{action}Response>' if not fault else \
            f"<s:Fault><faultcode>s:Client</faultcode><faultstring>UPnPError</faultstring><detail><UPnPError xmlns=\"urn:schemas-upnp-org:control-1-0\"><errorCode>{fault}</errorCode></UPnPError></detail></s:Fault>"
        self.reply(500 if fault else 200, f'<?xml version="1.0"?><s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/"><s:Body>{inner}</s:Body></s:Envelope>')

    def log_message(self, *args):
        pass


def own_ip():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.connect(("192.0.2.1", 9))
    return s.getsockname()[0]


def discovery(web_port):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.bind(("", 1900))
    s.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, socket.inet_aton("239.255.255.250") + socket.inet_aton(own_ip()))
    while True:
        data, who = s.recvfrom(2048)
        if data.startswith(b"M-SEARCH"):
            st = re.search(rb"\nST: *(\S+)", data, re.I).group(1).decode()
            s.sendto((f"HTTP/1.1 200 OK\r\nCACHE-CONTROL: max-age=120\r\nST: {st}\r\nUSN: uuid:1::{st}\r\nEXT:\r\nSERVER: Test UPnP/1.0\r\n"
                      f"LOCATION: http://{own_ip()}:{web_port}/desc.xml\r\n\r\n").encode(), who)


def stun():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("127.0.0.1", 34780))
    while True:
        data, who = s.recvfrom(1024)
        if len(data) >= 20 and data[:2] == b"\x00\x01":
            address = struct.unpack("!I", socket.inet_aton("93.184.216.34"))[0] ^ 0x2112A442
            attribute = struct.pack("!HHBBHI", 0x0020, 8, 0, 1, who[1] ^ 0x2112, address)
            s.sendto(b"\x01\x01" + struct.pack("!H", len(attribute)) + data[4:20] + attribute, who)


web = http.server.ThreadingHTTPServer(("", 0), Web)
threading.Thread(target=discovery, args=(web.server_port,), daemon=True).start()
threading.Thread(target=stun, daemon=True).start()
log("ready")
web.serve_forever()
