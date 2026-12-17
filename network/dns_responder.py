#!/usr/bin/env python3
"""A tiny authoritative DNS responder used to generate real DNS traffic.

It answers one A record for any name asked, so `dig` produces a genuine DNS query
and a genuine DNS response on the wire. Standard library only.
"""
import socket
import struct
import sys

ANSWER_IP = '93.184.216.34'


def parse_question(data):
    # Header is 12 bytes, then QNAME, QTYPE, QCLASS.
    idx = 12
    labels = []
    while idx < len(data) and data[idx] != 0:
        length = data[idx]
        labels.append(data[idx + 1: idx + 1 + length].decode('latin-1'))
        idx += 1 + length
    idx += 1
    qtype, qclass = struct.unpack('!HH', data[idx: idx + 4])
    question_end = idx + 4
    return labels, qtype, qclass, data[12:question_end]


def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 53
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    sock.bind(('0.0.0.0', port))
    sock.settimeout(30)
    print(f'dns responder listening on udp/{port}', flush=True)
    while True:
        try:
            data, peer = sock.recvfrom(512)
        except socket.timeout:
            break
        if len(data) < 12:
            continue
        labels, qtype, qclass, question = parse_question(data)
        transaction_id = data[:2]
        # Standard response, recursion available, one question, one answer.
        header = transaction_id + struct.pack('!HHHHH', 0x8180, 1, 1, 0, 0)
        answer = (
            b'\xc0\x0c'                      # pointer to the question name
            + struct.pack('!HHIH', 1, 1, 60, 4)  # type A, class IN, ttl, rdlength
            + socket.inet_aton(ANSWER_IP)
        )
        sock.sendto(header + question + answer, peer)
        print('answered %s for %s' % ('.'.join(labels) or '?', peer[0]), flush=True)


if __name__ == '__main__':
    main()
