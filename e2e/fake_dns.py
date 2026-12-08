#!/usr/bin/env python3
"""Tiny DNS sink: answers every query with NXDOMAIN instantly, so any hostname the app tries to reach
(e.g. production Cloud Functions) fails fast instead of hanging on a DNS timeout. UDP :5354."""
import socket
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
s.bind(('0.0.0.0', 5354))
while True:
    data, addr = s.recvfrom(512)
    if len(data) < 12:
        continue
    flags = b'\x81\x83'  # response, recursion desired+available, RCODE=3 NXDOMAIN
    s.sendto(data[:2] + flags + data[4:6] + b'\x00\x00\x00\x00\x00\x00' + data[12:], addr)
