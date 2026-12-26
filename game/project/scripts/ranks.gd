class_name Ranks
extends RefCounted
## How strong somebody is in the Colosseum, as one number, and who should meet whom. Client and server both use it.
## Everybody fights with lent things, so the number says how well one fights and nothing about what one owns.

const START := 1000.0
const LEAST := 100.0
const NAMES := [[0, "Newcomer", "#A9A3C2"], [950, "Fighter", "#C98652"], [1100, "Gladiator", "#D5DDE8"], [1250, "Champion", "#FFC861"], [1400, "Legend", "#FF7A6B"]]
const NEW := 10 ## matches in which the number moves quickly
const FAST := 48.0
const SLOW := 24.0

static func name_of(rate: float) -> Array: ## [what one is called, colour]
	var out: Array = NAMES[0]
	for n in NAMES: if rate >= n[0]: out = n
	return [out[1], out[2]]

## How likely the first one wins.
static func chance(a: float, b: float) -> float: return 1.0 / (1.0 + pow(10.0, (b - a) / 400.0))

## What a match changes for each of them. list: [{rate, games, place}]. weight: Callable(i, j) from 0.0 to 1.0, how much these
## two count for each other (less when they meet all day long).
static func change(list: Array, weight: Callable) -> Array:
	var out := []
	for i in list.size():
		var sum := 0.0
		for j in list.size():
			if i == j: continue
			var got := 0.5 if list[i].place == list[j].place else float(list[i].place < list[j].place)
			sum += (got - chance(list[i].rate, list[j].rate)) * weight.call(i, j)
		out.append(sum * (FAST if list[i].games < NEW else SLOW) / sqrt(maxf(1.0, list.size() - 1.0))) # many opponents at once say more than one, but not that much more
	return out

## May these two meet after having waited this long? It begins with equals and gets less picky.
static func fits(a: float, b: float, waited: float) -> bool: return absf(a - b) <= 80.0 + 12.0 * waited
