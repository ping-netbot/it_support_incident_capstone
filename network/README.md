# The packet capture: what it is, and how to take the office version

## What is in `wireshark_capture.pcapng`

A genuine capture of genuine packets, taken live by `capture_packets.py` on the
interface described below. It was not downloaded and it is not hand-written: the
frames are what the kernel delivered to a raw socket while `ping` and `dig` were
running.

It contains 18 frames, of which these are the ones analysed in the report:

| # | Protocol | Source | Destination | Ports | What it is |
| --- | --- | --- | --- | --- | --- |
| 1 | ARP | 10.9.9.1 | broadcast | - | "Who has 10.9.9.2?" - the sender resolving the resolver's MAC address |
| 2 | ARP | 10.9.9.2 | 10.9.9.1 | - | The reply that gives the MAC address |
| 3 | ICMP | 10.9.9.1 | 10.9.9.2 | - | Echo request, type 8, sequence 1 |
| 4 | ICMP | 10.9.9.2 | 10.9.9.1 | - | Echo reply, type 0, sequence 1 |
| 11 | ICMP | 10.9.9.1 | 10.9.9.2 | - | Echo request, sequence 4 |
| 12 | ICMP | 10.9.9.2 | 10.9.9.1 | - | Echo reply, sequence 4 |
| 13 | DNS | 10.9.9.1 | 10.9.9.2 | 33620 -> 53 | Standard query A example.com |
| 14 | DNS | 10.9.9.2 | 10.9.9.1 | 53 -> 33620 | Standard query response, 1 answer |

The remaining frames are two more ICMP pairs (sequences 2 and 3), a second ARP
exchange at the end of the run, and four IPv6 neighbour solicitation and
multicast report frames that the kernel emitted on the link while the capture was
running. They are left in the file rather than filtered out, because a capture
that has been trimmed is no longer evidence of what the interface actually saw.

## Where it was taken, and why it is not the office LAN

The machine this project was built on gives the build user no packet-capture
privileges on its physical interface:

```
$ grep CapEff /proc/self/status
CapEff: 0000000000000000
$ sudo -n true
sudo: The "no new privileges" flag is set, which prevents sudo from running as root.
```

No capabilities, no sudo, and no `tcpdump`/`tshark`/`dumpcap` installed. What it
does allow is an unprivileged user namespace, and inside that namespace the user
is root. So the capture was taken there, on a lab segment built for the purpose:

* `unshare -Urn` creates a private network and user namespace.
* A veth pair joins two namespaces in it: `10.9.9.1` on the capture side and
  `10.9.9.2` on the far side.
* `dns_responder.py` listens on udp/53 on the far side and answers one A record.
* `capture_packets.py` reads frames from `veth0` through an `AF_PACKET` socket and
  writes a pcapng file (Section Header Block, Interface Description Block, one
  Enhanced Packet Block per frame).
* `ping -c 4 10.9.9.2` and `dig @10.9.9.2 example.com A` generate the traffic.

So the capture is real, but the addresses are a lab segment, not NileTech's
office network. The report says so where it uses the packet table, and the
conclusions it draws are about the *protocol behaviour* (ICMP works, DNS is a
separate conversation on udp/53, ARP precedes the first packet on a new link),
which is exactly what the incident needs to distinguish.

## Take the office version on your own machine

On a laptop with Wireshark installed and a normal network connection, the brief's
own sequence produces the equivalent capture in about a minute:

1. Open Wireshark and pick the active interface (Wi-Fi or Ethernet).
2. Start the capture, then in a terminal run:

   ```bash
   ping -c 4 8.8.8.8
   nslookup example.com
   ```

3. Stop the capture and save it as `network/wireshark_capture.pcapng`, replacing
   this file.
4. Update the packet table in the report (section 8) with the packet numbers,
   addresses and ports from your capture, and say which interface it came from.

A Wireshark display filter that finds the same evidence quickly:
`icmp || dns || arp`.

## Reproducing this capture on Linux

```bash
cd network
unshare -Urn bash run_capture.sh
```

It rewrites `wireshark_capture.pcapng` in this folder. Requires `ip`, `nsenter`,
`ping`, `dig` and Python 3; no root, no capture library, no Wireshark.
