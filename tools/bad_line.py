#!/usr/bin/env python3
"""A bad internet connection between two games on one computer: delays, shuffles and loses packets.
Usage: bad_line.py <file with the host's address> <file to write the own address to>
Waits for the first file, whose second line is ip:port. 40 +/- 15 ms each way, 3% lost. Runs until it is killed."""
import heapq, os, random, select, socket, sys, time

while not os.path.exists(sys.argv[1]):
    time.sleep(0.1)
ip, port = open(sys.argv[1]).read().split("\n")[1].split(":")
host = (ip, int(port))
front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
front.bind(("127.0.0.1", 0))
backs = {}              # guest's address -> socket that speaks to the host for it
with open(sys.argv[2] + ".tmp", "w") as f:
    f.write("127.0.0.1:%d" % front.getsockname()[1])
os.rename(sys.argv[2] + ".tmp", sys.argv[2])
queue, count = [], 0
while True:
    wait = max(queue[0][0] - time.time(), 0) if queue else 1
    for s in select.select([front, *backs.values()], [], [], wait)[0]:
        try:
            data, who = s.recvfrom(65535)
        except OSError:
            continue
        if s is front:
            if who not in backs:
                backs[who] = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            out, to = backs[who], host
        else:
            out, to = front, next(g for g, b in backs.items() if b is s)
        if random.random() > 0.03:
            count += 1
            heapq.heappush(queue, (time.time() + random.uniform(0.025, 0.055), count, out, data, to))
    while queue and queue[0][0] <= time.time():
        _, _, out, data, to = heapq.heappop(queue)
        try:
            out.sendto(data, to)
        except OSError:
            pass
