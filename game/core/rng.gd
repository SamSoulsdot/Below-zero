class_name Rng
extends RefCounted
## Hash e numeri pseudo-casuali **a soli interi** (TECHNICAL_DESIGN §6.2).
##
## Tutte le funzioni sono pure: stesso input, stesso output su qualsiasi
## piattaforma (nessun float, nessuno stato globale). Usate dalla generazione
## del mondo, che non deve dipendere dall'ordine di visita dei chunk.

const MASK32: int = 0xFFFFFFFF


## Rimescola un intero a 32 bit (finalizzatore in stile murmur/xorshift-multiply).
static func mix32(value: int) -> int:
	var h: int = value & MASK32
	h ^= h >> 16
	h = (h * 0x7FEB352D) & MASK32
	h ^= h >> 15
	h = (h * 0x846CA68B) & MASK32
	h ^= h >> 16
	return h


## Hash a 32 bit di `(seed, a)`.
static func hash1(seed_value: int, a: int) -> int:
	return mix32(mix32(seed_value) ^ (a * 0x9E3779B1))


## Hash a 32 bit di `(seed, a, b)`.
static func hash2(seed_value: int, a: int, b: int) -> int:
	return mix32(hash1(seed_value, a) ^ (b * 0x85EBCA77))


## Hash a 32 bit di `(seed, a, b, c)`.
static func hash3(seed_value: int, a: int, b: int, c: int) -> int:
	return mix32(hash2(seed_value, a, b) ^ (c * 0xC2B2AE3D))
