class_name BigNum
extends RefCounted
## Grand nombre positif : mantisse `m` dans [1, 10) (ou 0) et exposant `e` (puissance de 10).
## Les opérations renvoient une nouvelle instance, on ne modifie jamais l'original.

const SUFFIXES := ["", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc"]
const LN10 := 2.302585092994046

var m: float = 0.0
var e: int = 0


static func make(mant: float, exp10: int = 0) -> BigNum:
	var n := BigNum.new()
	n.m = mant
	n.e = exp10
	n._normalize()
	return n


static func zero() -> BigNum:
	return BigNum.new()


static func from_float(v: float) -> BigNum:
	return make(v, 0)


## 10^x pour un x réel (x peut être très grand).
static func pow10(x: float) -> BigNum:
	var fl := floorf(x)
	return make(pow(10.0, x - fl), int(fl))


static func from_save(v: Variant) -> BigNum:
	if v is String and "|" in v:
		var parts: PackedStringArray = (v as String).split("|")
		return make(parts[0].to_float(), parts[1].to_int())
	return zero()


func to_save() -> String:
	return "%.12f|%d" % [m, e]


func _normalize() -> void:
	if m <= 0.0 or is_nan(m) or is_inf(m):
		m = 0.0
		e = 0
		return
	if m >= 10.0 or m < 1.0:
		var d := floori(log(m) / LN10)
		m /= pow(10.0, d)
		e += d
	if m >= 10.0:
		m /= 10.0
		e += 1
	elif m < 1.0:
		m *= 10.0
		e -= 1


func is_zero() -> bool:
	return m == 0.0


func copy() -> BigNum:
	var n := BigNum.new()
	n.m = m
	n.e = e
	return n


func add(o: BigNum) -> BigNum:
	if o.m == 0.0:
		return copy()
	if m == 0.0:
		return o.copy()
	var d := e - o.e
	if d > 15:
		return copy()
	if d < -15:
		return o.copy()
	return make(m + o.m * pow(10.0, -d), e)


## Soustraction bornée à zéro.
func sub(o: BigNum) -> BigNum:
	if cmp(o) <= 0:
		return zero()
	var d := e - o.e
	if d > 15:
		return copy()
	return make(m - o.m * pow(10.0, -d), e)


func mul(o: BigNum) -> BigNum:
	return make(m * o.m, e + o.e)


func mul_f(f: float) -> BigNum:
	return make(m * f, e)


func cmp(o: BigNum) -> int:
	if m == 0.0 and o.m == 0.0:
		return 0
	if m == 0.0:
		return -1
	if o.m == 0.0:
		return 1
	if e != o.e:
		return 1 if e > o.e else -1
	if m == o.m:
		return 0
	return 1 if m > o.m else -1


func gte(o: BigNum) -> bool:
	return cmp(o) >= 0


func to_float() -> float:
	if m == 0.0:
		return 0.0
	if e > 300:
		return INF
	return m * pow(10.0, e)


## Affichage compact : 1.23K, 45.6M, 7.89B ... puis notation scientifique.
func format() -> String:
	if m == 0.0:
		return "0"
	if e < 3:
		var v := to_float()
		if v < 10.0:
			return _trim("%.2f" % v)
		if v < 100.0:
			return _trim("%.1f" % v)
		return "%d" % roundi(v)
	var idx := floori(e / 3.0)
	if idx < SUFFIXES.size():
		var v := m * pow(10.0, e - idx * 3)
		var s: String
		if v < 10.0:
			s = _trim("%.2f" % v)
		elif v < 100.0:
			s = _trim("%.1f" % v)
		else:
			s = "%d" % int(v)
		return s + SUFFIXES[idx]
	return "%.2fe%d" % [m, e]


static func _trim(s: String) -> String:
	if "." in s:
		s = s.rstrip("0").rstrip(".")
	return s
