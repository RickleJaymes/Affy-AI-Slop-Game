#!/usr/bin/env bash
# Playing with a friend when no router lets anybody in: builds a small internet out of network namespaces.
#   host - eero - provider's shared router - internet - friend's router - friend
# Needs root, iproute2 and nftables. Usage: tools/shut_test.sh shared|sloppy|shifty|open [command to start the game...]
#   shared  every router keeps strangers out, and gives a line the same port for everybody: they meet halfway
#   sloppy  the friend's router answers strangers instead of ignoring them
#   shifty  both providers hand out another port for everybody: can't work, and has to say so
#   open    the host opened the port by hand, and nobody can reach the meeting point
set -u
mode=$1; shift
here=$(cd "$(dirname "$0")" && pwd)
[ $# -gt 0 ] || { cd "$here/.."; set -- "${GODOT:-godot}" --path .; }
command -v ip >/dev/null && command -v nft >/dev/null && [ "$(id -u)" = 0 ] || { echo "  info skipped: needs root, ip and nft"; exit 0; }
TMP=$(mktemp -d); N=s$$; host=; net=
trap '[ -n "$host" ] && kill $host 2>/dev/null; [ -n "$net" ] && kill $net 2>/dev/null; sleep 0.3; for n in net cg ee ho rt fr; do ip netns del $N$n 2>/dev/null; done; rm -rf "$TMP"' EXIT
in_() { local n=$1; shift; ip netns exec "$N$n" "$@"; }
wire() { # from to address-from address-to number: a cable with an address at both ends
  ip link add "$N$5a" type veth peer name "$N$5b"
  ip link set "$N$5a" netns "$N$1" name "to_$2"; ip link set "$N$5b" netns "$N$2" name "to_$1"
  ip -n "$N$1" addr add "10.0.0.0/32" dev "to_$2" 2>/dev/null; ip -n "$N$1" addr flush dev "to_$2"
  ip -n "$N$1" addr add "$3/24" dev "to_$2"; ip -n "$N$2" addr add "$4/24" dev "to_$1"
  ip -n "$N$1" link set "to_$2" up; ip -n "$N$2" link set "to_$1" up
}
for n in net cg ee ho rt fr; do ip netns add $N$n; ip -n $N$n link set lo up; in_ $n sysctl -qw net.ipv4.ip_forward=1; done
wire net cg 11.0.1.1 11.0.1.2 1
wire cg ee 100.64.0.1 100.64.0.2 2
wire ee ho 192.168.4.1 192.168.4.20 3
wire net rt 11.0.2.1 11.0.2.2 4
wire rt fr 192.168.1.1 192.168.1.30 5
ip -n ${N}net addr add 11.0.9.1/32 dev lo; ip -n ${N}net addr add 11.0.9.2/32 dev lo
for r in "cg 11.0.1.1" "ee 100.64.0.1" "ho 192.168.4.1" "rt 11.0.2.1" "fr 192.168.1.1"; do set -- $r "$@"; ip -n $N$1 route add default via $2; shift 2; done
wall() { # router, interface to the outside, how it hands out ports: nobody comes in who wasn't called
  in_ $1 nft -f - <<R
table ip nat { chain post { type nat hook postrouting priority 100; oifname "$2" meta l4proto { tcp, udp } masquerade $3; }; }
table inet wall { chain forward { type filter hook forward priority 0; policy accept; iifname "$2" ct state established,related accept; iifname "$2" drop; }; chain input { type filter hook input priority 0; policy accept; iifname "$2" ct state established,related accept; iifname "$2" drop; }; }
R
}
ports="to :40000-50000"; [ $mode != shifty ] || ports="to :40000-50000 fully-random"
wall cg to_net "$ports"; wall ee to_cg ""; wall rt to_net "$ports"
[ $mode != sloppy ] || in_ rt nft flush chain inet wall input
if [ $mode = open ]; then
  in_ cg nft 'table ip in { chain pre { type nat hook prerouting priority -100; iifname "to_net" udp dport 27800 dnat to 100.64.0.2; }; }'
  in_ ee nft 'table ip in { chain pre { type nat hook prerouting priority -100; iifname "to_cg" udp dport 27800 dnat to 192.168.4.20; }; }'
  for r in cg ee; do in_ $r nft insert rule inet wall forward udp dport 27800 accept; done
fi
ping_() { in_ "$1" python3 -c "import socket; socket.create_connection(('11.0.9.1', 1883), 3)" 2>/dev/null; }
in_ net python3 -I "$here/fake_internet.py" 11.0.9.1 11.0.9.2 >"$TMP/net" 2>&1 & net=$!
up=; for i in 1 2 3 4 5 6 7 8 9 10; do ping_ ho && ping_ fr && { up=1; break; }; sleep 0.3; done
[ -n "$up" ] || { echo "  FAIL the pretend internet did not come up"; cat "$TMP/net"; exit 1; }
export NET_TEST_INTERNET=11.0.9.1,11.0.9.2 NET_TEST_MODE=$mode
XDG_DATA_HOME="$TMP/a" timeout 100 ip netns exec ${N}ho "$@" --headless -- "--net-test=host:$TMP/code" >"$TMP/host" 2>&1 & host=$!
XDG_DATA_HOME="$TMP/b" timeout 90 ip netns exec ${N}fr "$@" --headless -- "--net-test=join:$TMP/code:shut" >"$TMP/join" 2>&1
code=$?
cat "$TMP/join"; echo "-- the host:"; cat "$TMP/host"
echo "  info on the board: $(grep -c ^board "$TMP/net") messages"
[ $code -eq 0 ] && grep -q "^  ok" "$TMP/join" && ! grep -qE "SCRIPT ERROR|^  FAIL" "$TMP/join" "$TMP/host"
