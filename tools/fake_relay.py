#!/usr/bin/env python3
"""What playit.gg does, on one computer: passes UDP packets on to the game and back, one line for every friend.
Usage: fake_relay.py <port> <file whose second line says where the game is, ip:port>"""
import select, socket, sys

front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
front.bind(("127.0.0.1", int(sys.argv[1])))
lines = {}
while True:
    for s in select.select([front, *lines.values()], [], [])[0]:
        try:
            data, who = s.recvfrom(4096)
        except OSError:
            continue
        if s is not front:
            front.sendto(data, next(k for k, v in lines.items() if v is s))
            continue
        if who not in lines:
            ip, port = open(sys.argv[2]).read().split("\n")[1].split(":")
            lines[who] = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            lines[who].connect((ip, int(port)))
        try:
            lines[who].send(data)
        except OSError:
            pass
