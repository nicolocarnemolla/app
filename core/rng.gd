extends Node
## Autoload "RNG": unico generatore casuale della run, con seed salvabile (bug riproducibili, run giornaliere).

var run_seed: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


## Inizia una nuova run. Con seed 0 ne viene scelto uno casuale.
func start_run(seed_value: int = 0) -> void:
	if seed_value == 0:
		var seeder: RandomNumberGenerator = RandomNumberGenerator.new()
		seeder.randomize()
		seed_value = seeder.randi()
	run_seed = seed_value
	_rng.seed = seed_value
	print("[RNG] seed della run: %d" % run_seed)


func next_float() -> float:
	return _rng.randf()


func range_f(from: float, to: float) -> float:
	return _rng.randf_range(from, to)


func range_i(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


func chance(probability: float) -> bool:
	return _rng.randf() < probability


func direction() -> Vector2:
	return Vector2.RIGHT.rotated(_rng.randf() * TAU)


## Generatore separato e deterministico per un contenuto (stanza, piano): non dipende
## da quanti numeri casuali ha già consumato il gameplay.
func derived(salt: int) -> RandomNumberGenerator:
	var derived_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	derived_rng.seed = hash([run_seed, salt])
	return derived_rng


## Riparte da un seed noto senza cambiare il seed della run (es. all'ingresso di una stanza).
func reseed(value: int) -> void:
	_rng.seed = hash([run_seed, value])


## Stato interno, da salvare nel RunState per riprendere la sequenza.
func get_state() -> int:
	return _rng.state


func set_state(state: int) -> void:
	_rng.state = state
