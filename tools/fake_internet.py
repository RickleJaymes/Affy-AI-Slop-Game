#!/usr/bin/env python3
"""What the game asks for on the internet, for tests on one computer: STUN servers and a small MQTT message board.
Usage: fake_internet.py <address> <address>      STUN on both (port 3478), the board on the first (port 1883).
Prints what is left on the board. Runs until it is killed."""
import socket, struct, sys, threading

rooms, lock = {}, threading.Lock()


def stun(address):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind((address, 3478))
    while True:
        data, who = s.recvfrom(1024)
        if len(data) >= 20 and data[:2] == b"\x00\x01":
            seen = struct.unpack("!I", socket.inet_aton(who[0]))[0] ^ 0x2112A442
            answer = struct.pack("!HHBBHI", 0x0020, 8, 0, 1, who[1] ^ 0x2112, seen)
            s.sendto(b"\x01\x01" + struct.pack("!H", len(answer)) + data[4:20] + answer, who)


def take(c, n):
    out = b""
    while len(out) < n:
        more = c.recv(n - len(out))
        if not more:
            raise EOFError
        out += more
    return out


def packet(c):
    kind, size, shift = take(c, 1)[0], 0, 0
    while True:
        b = take(c, 1)[0]
        size |= (b & 127) << shift
        shift += 7
        if b < 128:
            return kind, take(c, size)


def length(n):
    out = b""
    while True:
        out += bytes([n & 127 | (128 if n > 127 else 0)])
        n >>= 7
        if n == 0:
            return out


def guest(c):
    try:
        while True:
            kind, body = packet(c)
            if kind == 0x10:
                assert body[:7] == b"\0\4MQTT\4", body
                c.sendall(b"\x20\2\0\0")
            elif kind == 0x82:
                n = struct.unpack("!H", body[2:4])[0]
                with lock:
                    rooms.setdefault(body[4:4 + n], []).append(c)
                c.sendall(b"\x90\3" + body[:2] + b"\0")
            elif kind == 0x30:
                n = struct.unpack("!H", body[:2])[0]
                print("board:", body[2:2 + n].decode(), len(body) - 2 - n, "bytes", flush=True)
                with lock:
                    for other in rooms.get(body[2:2 + n], []):
                        other.sendall(b"\x30" + length(len(body)) + body)
            elif kind == 0xC0:
                c.sendall(b"\xd0\0")
    except (EOFError, OSError):
        with lock:
            for room in rooms.values():
                if c in room:
                    room.remove(c)


for address in sys.argv[1:3]:
    threading.Thread(target=stun, args=(address,), daemon=True).start()
door = socket.create_server((sys.argv[1], 1883))
while True:
    c, _ = door.accept()
    threading.Thread(target=guest, args=(c,), daemon=True).start()
