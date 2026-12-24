## The code friends type in to join: the host's address and port in eight characters, "K7QF-2M9X".
## 32 bits address, 4 bits port, 4 bits checksum, so a typing mistake is noticed at once.
class_name JoinCode

const LETTERS := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"      ## without I, L, O and U, which look like others
const FIRST_PORT := 27800
const PORTS := 16
const LENGTH := 8


## "" if `ip` isn't an IPv4 address or the port has no place in a code.
static func make(ip: String, port: int) -> String:
	var number := ip_to_int(ip)
	var slot := port - FIRST_PORT
	if number < 0 or slot < 0 or slot >= PORTS:
		return ""
	var bits := (number << 8) | (slot << 4) | _check(number, slot)
	bits = _stir(bits)
	var code := ""
	for i in LENGTH:
		code = LETTERS[(bits >> (5 * i)) & 31] + code
	return code.insert(4, "-")


## What somebody typed: a code, an address, or address:port. Empty if it is none of them,
## else {"ip": String, "port": int, "code": String}.
static func read(text: String) -> Dictionary:
	var typed := text.strip_edges()
	var ip := typed.get_slice(":", 0)
	if typed.count(".") == 3 or typed == "localhost":
		var port := typed.get_slice(":", 1).to_int() if ":" in typed else FIRST_PORT
		if (ip_to_int(ip) < 0 and ip != "localhost") or port < 1 or port > 65535:
			return {}
		return {"ip": "127.0.0.1" if ip == "localhost" else ip, "port": port, "code": ""}
	var clean := tidy(typed)
	if clean.length() != LENGTH:
		return {}
	var bits := 0
	for letter in clean:
		bits = (bits << 5) | LETTERS.find(letter)
	bits = _stir(bits)
	var number := bits >> 8
	var slot := (bits >> 4) & 15
	if _check(number, slot) != bits & 15:
		return {}
	return {"ip": int_to_ip(number), "port": FIRST_PORT + slot, "code": clean.insert(4, "-")}


## Capitals only, look-alikes sorted out, everything else dropped.
static func tidy(text: String) -> String:
	var out := ""
	for c in text.to_upper().replace("O", "0").replace("I", "1").replace("L", "1"):
		if c in LETTERS:
			out += c
	return out


static func ip_to_int(ip: String) -> int:
	var parts := ip.split(".")
	if parts.size() != 4:
		return -1
	var number := 0
	for p in parts:
		if not p.is_valid_int() or p.to_int() < 0 or p.to_int() > 255:
			return -1
		number = (number << 8) | p.to_int()
	return number


static func int_to_ip(number: int) -> String:
	return "%d.%d.%d.%d" % [(number >> 24) & 255, (number >> 16) & 255, (number >> 8) & 255, number & 255]


## Addresses that only mean something inside a house, or behind a provider's own router.
static func is_private(ip: String) -> bool:
	var n := ip_to_int(ip)
	if n < 0:
		return true
	for block: Array in [["0.0.0.0", 8], ["10.0.0.0", 8], ["100.64.0.0", 10], ["127.0.0.0", 8], ["169.254.0.0", 16], ["172.16.0.0", 12], ["192.168.0.0", 16]]:
		if n >> (32 - block[1]) == ip_to_int(block[0]) >> (32 - block[1]):
			return true
	return false


static func _check(number: int, slot: int) -> int:
	var sum := slot * 7 + 5
	for i in 8:
		sum = (sum * 3 + ((number >> (4 * i)) & 15) + (sum >> 4)) & 255
	return (sum ^ (sum >> 4)) & 15


## Makes neighbouring addresses look different and keeps the plain address out of sight. Its own inverse.
static func _stir(bits: int) -> int:
	return bits ^ 0x5B3A96C7D2
