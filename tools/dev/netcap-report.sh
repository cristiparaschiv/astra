#!/bin/bash
# Summarise a network capture of an Astra session (PRD §7.3, success criterion "Privacy"):
# every DNS name asked for, and every outgoing connection (TCP SYN / UDP) with the name it resolved from.
# Usage (in the VM): sudo tools/dev/netcap-report.sh /var/tmp/netcap/idle.pcap
set -euo pipefail
pcap="${1:?pcap file}"
dir=$(dirname "$pcap")
run() { podman run --rm --net=none -v "$dir:/in:ro,z" astra-netcap tcpdump -nn -r "/in/$(basename "$pcap")" "$@" 2>/dev/null; }
echo "Capture: $(run | head -1 | cut -d' ' -f1) → $(run | tail -1 | cut -d' ' -f1), $(run | wc -l) packets"
echo
echo "== DNS names queried (count)"
run 'udp port 53 or tcp port 53' | grep -oE '(A|AAAA|HTTPS|SRV|PTR|TXT)\? [^ ]+' | sort | uniq -c | sort -rn
echo
echo "== Outgoing connections (count, protocol, destination:port)"
# Map IPs to names from DNS answers in the capture
declare -A name
while read -r ip host; do name[$ip]=$host; done < <(run -v 'udp src port 53' 2>/dev/null \
  | grep -oE '[^ ]+\. A [0-9.]+|[^ ]+\. AAAA [0-9a-f:]+' | awk '{print $3, $1}' | sort -u)
# Only packets this computer sends (replies coming in are not "connections").
local=$(ip -o addr show scope global | awk '{print $4}' | cut -d/ -f1 | sed 's/^/src host /' | paste -sd' ' - | sed 's/ src/ or src/g')
{ run "($local) and tcp[13] == 2" | awk '{print "tcp", $5}' || true            # IPv4 SYN
  run "($local) and ip6 and ip6[6] == 6 and ip6[53] == 2" | awk '{print "tcp", $5}' || true   # IPv6 SYN
  run "($local) and udp and not port 53 and not port 5353 and not port 1716 and not port 67 and not port 68 and not port 546 and not port 547" \
    | awk '{print "udp", $5}' || true
} | sed 's/:$//' | sort | uniq -c | sort -rn | while read -r n proto dst; do
    ip=${dst%.*}; port=${dst##*.}
    printf '%5s %s %s:%s  %s\n' "$n" "$proto" "$ip" "$port" "${name[$ip]:-}"
done
echo
echo "== Local-network only (count, kind)"
run 'udp port 5353' | wc -l | xargs printf '%5s mDNS (avahi: local service discovery)\n'
run 'udp port 1716' | wc -l | xargs printf '%5s KDE Connect discovery broadcast (UDP 1716)\n'
run 'udp port 67 or udp port 68 or udp port 546 or udp port 547' | wc -l | xargs printf '%5s DHCP\n'
run 'icmp6 or arp' | wc -l | xargs printf '%5s ARP / IPv6 neighbour discovery\n'
