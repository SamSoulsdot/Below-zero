class_name FragileZones
extends RefCounted
## Geologia fragile (GDD §5.10, P-20): zone in cui scavare può provocare crolli.
##
## Funzione pura di `(seed, cella)`: non entra nei dati del chunk e non cambia con i
## modifiche del giocatore. Le zone di stabilità sono blocchi di `ZONE_SIZE`×`ZONE_SIZE`
## celle (≤16 celle, TD §9.4). Nessuna zona fragile attorno al punto di partenza né,
## nei livelli con un pozzo, attorno al pozzo (un crollo non deve seppellirlo).

const ZONE_SIZE: int = 4
const NOISE_SCALE: int = 18
## Soglia del rumore (0..255) oltre la quale una zona è fragile (provvisorio, B-12).
const THRESHOLD: int = 172
## Raggio (celle) attorno alla partenza senza geologia fragile.
const SAFE_RADIUS: int = 14
## Raggio (celle) attorno al pozzo senza geologia fragile. Si applica al centro della
## zona: ogni cella a meno di `SHAFT_SAFE_RADIUS - 3` dal pozzo è quindi non fragile.
const SHAFT_SAFE_RADIUS: int = 9
const SALT: int = 0x100A


## Blocco di stabilità che contiene la cella.
static func zone_of(cell: Vector2i) -> Vector2i:
	return Vector2i(
		(cell.x - posmod(cell.x, ZONE_SIZE)) / ZONE_SIZE,
		(cell.y - posmod(cell.y, ZONE_SIZE)) / ZONE_SIZE,
	)


## Cella centrale (approssimata) di una zona.
static func zone_center(zone: Vector2i) -> Vector2i:
	return zone * ZONE_SIZE + Vector2i(ZONE_SIZE / 2, ZONE_SIZE / 2)


## True se la zona che contiene la cella è fragile.
static func is_fragile(layout: WorldLayout, cell: Vector2i) -> bool:
	var zone: Vector2i = zone_of(cell)
	var center: Vector2i = zone_center(zone)
	var offset: Vector2i = center - layout.spawn_cell
	if offset.x * offset.x + offset.y * offset.y <= SAFE_RADIUS * SAFE_RADIUS:
		return false
	if layout.has_shaft():
		var from_shaft: Vector2i = center - layout.shaft_cell
		if (
			from_shaft.x * from_shaft.x + from_shaft.y * from_shaft.y
			<= (SHAFT_SAFE_RADIUS * SHAFT_SAFE_RADIUS)
		):
			return false
	return ValueNoise.sample(layout.world_seed + SALT, center.x, center.y, NOISE_SCALE) > THRESHOLD
