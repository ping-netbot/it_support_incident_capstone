#!/bin/bash
# Produces network/wireshark_capture.pcapng from real traffic.
#
# What this does, and why it is shaped this way:
#   * The build machine runs this user without CAP_NET_RAW and without sudo, so
#     it cannot capture on its physical interface.
#   * It can create a private network namespace (unshare -Urn), and inside that
#     namespace the user is root, so capture is allowed there.
#   * Inside the namespace a veth pair joins two namespaces: 10.9.9.1 on the
#     capture side and 10.9.9.2 on the far side, where a small DNS responder
#     listens on udp/53.
#   * capture_packets.py reads frames from veth0 with an AF_PACKET socket and
#     writes a pcapng file. ping and dig then generate the ICMP and DNS traffic.
#
# Result: a genuine capture of genuine packets (ARP, ICMP echo request/reply,
# DNS query/response). It is a lab segment, not the office LAN; see
# network/README.md for how to take the office version on your own machine.
set -e
PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$PROJECT_DIR/network/wireshark_capture.pcapng"

ip link set lo up
ip link add veth0 type veth peer name veth1
ip link set veth0 up
ip addr add 10.9.9.1/24 dev veth0

unshare -n -- bash -c 'sleep 60' &
CHILD=$!
sleep 1
ip link set veth1 netns $CHILD

nsenter -t $CHILD -n -- bash -c "
  ip link set lo up
  ip link set veth1 up
  ip addr add 10.9.9.2/24 dev veth1
  python3 '$PROJECT_DIR/network/dns_responder.py' 53 > /tmp/dns_responder.log 2>&1 &
  sleep 45
" &
sleep 3

python3 "$PROJECT_DIR/network/capture_packets.py" veth0 "$OUT" 14 &
CAP=$!
sleep 2
echo '--- ping 10.9.9.2 ---'
ping -c 4 -W 2 10.9.9.2
echo '--- dig @10.9.9.2 example.com A ---'
dig @10.9.9.2 example.com A +time=3 +tries=1 | grep -E 'ANSWER SECTION|example.com|Query time|SERVER' 
wait $CAP
echo "capture written to $OUT"
