#!/usr/bin/env python3
"""Capture live packets on one interface and write them to a pcapng file.

Runs inside an isolated network namespace on the build machine, where this user
holds CAP_NET_RAW. Uses only the Python standard library: an AF_PACKET raw
socket reads the frames, and this file writes the pcapng container by hand
(Section Header Block, Interface Description Block, one Enhanced Packet Block per
frame) so the result opens in Wireshark and tshark.
"""
import socket
import struct
import sys
import time

LINKTYPE_ETHERNET = 1


def block(block_type, body):
    total = 12 + len(body)
    return struct.pack('<II', block_type, total) + body + struct.pack('<I', total)


def section_header():
    body = struct.pack('<IHHq', 0x1A2B3C4D, 1, 0, -1)
    return block(0x0A0D0D0A, body)


def interface_description(name, snaplen=262144):
    opts = b''
    # if_name option (code 2)
    name_bytes = name.encode() + b'\x00'
    pad = (4 - len(name_bytes) % 4) % 4
    opts += struct.pack('<HH', 2, len(name_bytes)) + name_bytes + b'\x00' * pad
    opts += struct.pack('<HH', 0, 0)
    body = struct.pack('<HHI', LINKTYPE_ETHERNET, 0, snaplen) + opts
    return block(0x00000001, body)


def enhanced_packet(timestamp_us, data, original_len=None):
    if original_len is None:
        original_len = len(data)
    pad = (4 - len(data) % 4) % 4
    ts_high = (timestamp_us >> 32) & 0xFFFFFFFF
    ts_low = timestamp_us & 0xFFFFFFFF
    body = struct.pack('<IIIII', 0, ts_high, ts_low, len(data), original_len)
    body += data + b'\x00' * pad
    return block(0x00000006, body)


def main():
    iface = sys.argv[1]
    out_path = sys.argv[2]
    duration = float(sys.argv[3]) if len(sys.argv) > 3 else 20.0

    sock = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0003))
    sock.bind((iface, 0))
    sock.settimeout(0.5)

    packets = 0
    started = time.time()
    with open(out_path, 'wb') as fh:
        fh.write(section_header())
        fh.write(interface_description(iface))
        while time.time() - started < duration:
            try:
                data, addr = sock.recvfrom(262144)
            except socket.timeout:
                continue
            now_us = int(time.time() * 1_000_000)
            fh.write(enhanced_packet(now_us, data))
            packets += 1
    sock.close()
    print(f'captured {packets} packets on {iface} into {out_path}')


if __name__ == '__main__':
    main()
