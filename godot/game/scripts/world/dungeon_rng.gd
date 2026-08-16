extends RefCounted

## Deterministyczna losowosc generatora lochow.
##
## Dlaczego wlasny PRNG zamiast RandomNumberGenerator: uklad lochu ma byc
## identyczny na kazdej maszynie i po kazdej aktualizacji Godota, bo w save
## trzymamy tylko seed. Xorshift64* jest trywialny i daje te same liczby
## wszedzie, wiec `layout_seed` zawsze odtworzy ten sam loch.
##
## Stan trzymamy w jednoelementowej tablicy, zeby przekazywac go przez
## referencje bez tworzenia obiektu na kazde losowanie.

const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
## Te dwie stale maja ustawiony najstarszy bit. Zapis szesnastkowy wywoluje
## w Godot 4.7 blad konwersji do signed int64, dlatego uzywamy rownowaznych
## wartosci ze znakiem. Arytmetyka int64 zachowuje ten sam wzorzec bitow.
const SEED_MIX_A: int = -7046029254386353131 # 0x9E3779B97F4A7C15
const SEED_MIX_B: int = -4658895280553007687 # 0xBF58476D1CE4E5B9
const XORSHIFT_MULTIPLIER: int = 2685821657736338717 # 0x2545F4914F6CDD1D


static func state(layout_seed: int, salt: int) -> Array:
	var value := layout_seed * SEED_MIX_A + salt * SEED_MIX_B
	if value == 0:
		value = XORSHIFT_MULTIPLIER
	return [value]


static func next(rng: Array) -> int:
	var x: int = rng[0]
	x ^= x >> 12
	x ^= x << 25
	x ^= x >> 27
	rng[0] = x
	return x * XORSHIFT_MULTIPLIER


## Zakres domkniety obustronnie. absi() jest konieczne, bo % w GDScript
## obcina w strone zera i dla ujemnych zwraca ujemna reszte.
static func range_int(rng: Array, low: int, high: int) -> int:
	if high <= low:
		return low
	var span := high - low + 1
	return low + absi(next(rng) % span)


static func turn(rng: Array, dir: Vector2i) -> Vector2i:
	return Vector2i(dir.y, -dir.x) if range_int(rng, 0, 1) == 0 else Vector2i(-dir.y, dir.x)


## Fisher-Yates na kopii, zeby sprawdzic wszystkie cztery kierunki w losowej
## kolejnosci, gdy pierwszy wybor sie nie miesci.
static func shuffled_dirs(rng: Array) -> Array:
	var pool := DIRS.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j := range_int(rng, 0, i)
		var swap = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	return pool
