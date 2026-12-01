extends RefCounted
## Brother Gregor's pea studbook: four genes, dominant and recessive alleles, and a
## deterministic pod that shows all four Punnett corners at once.
##
## Each pea's genotype is one integer. Gene j occupies bits 2j (first allele) and
## 2j+1 (second allele); allele 1 is the dominant one for every gene.
##
##   size   T (large)  / t (small)
##   eyes   E (two)    / e (one eye)
##   glow   L (plain)  / l (glowing; the glowing allele is recessive)
##   spikes S (spiked) / s (smooth)
##
## A pod from parents P and Q holds four children. For each gene the four children
## receive every combination of the parents' alleles (the Punnett square), with the
## allele pairing rotated per gene so the four children are not identical.
##
## The studbook has three beds. Each bed starts from its own seed stock, and the
## current population is the four peas on the bench; breeding replaces them with the
## pod. Presenting a pea that matches the card moves to the next bed.

const BEDS := [
	{
		"name": "The Wink", "mood": "goofy",
		"need": {"small": true, "one_eye": true, "spiked": true},
		"stock": [0x00, 0x04, 0x51, 0x55],
		"line": "Small, one eye, spiked. A rude little pea; I want it for the ledger.",
	},
	{
		"name": "The Lantern", "mood": "awesome",
		"need": {"large": true, "one_eye": true, "glowing": true},
		"stock": [0x00, 0x04, 0x05, 0x51],
		"line": "Large, one eye, glowing. A lighthouse among legumes.",
	},
	{
		"name": "The Pea Warlord", "mood": "badass",
		"need": {"large": true, "spiked": true, "glowing": true},
		"stock": [0x00, 0x05, 0x50, 0x55],
		"line": "Large, spiked, glowing. The bed will kneel.",
	},
]

const NAMES := ["T", "E", "L", "S"]
const TRAITS := ["size", "eyes", "glow", "spikes"]
const MAX_POPULATION := 4

var bed := 0
var population: Array[int] = []
var parents: Array[int] = []
var focus := 0
var finished := false


func _init() -> void:
	reset()


func reset() -> void:
	bed = 0
	finished = false
	parents.clear()
	focus = 0
	load_stock()


func current_bed() -> Dictionary:
	return BEDS[clampi(bed, 0, BEDS.size() - 1)]


func load_stock() -> void:
	population.clear()
	for value in current_bed().stock:
		population.append(int(value))
	parents.clear()
	focus = 0


## The four peas in the pod of two parents, in a fixed order.
static func pod(first: int, second: int) -> Array[int]:
	var out: Array[int] = []
	for i in MAX_POPULATION:
		var child := 0
		for j in TRAITS.size():
			var a := (first >> (2 * j + ((i >> (j % 2)) & 1))) & 1
			var b := (second >> (2 * j + ((i >> ((j + 1) % 2)) & 1))) & 1
			child |= (a << (2 * j)) | (b << (2 * j + 1))
		out.append(child)
	return out


static func any_allele(g: int, gene: int) -> bool:
	return ((g >> (2 * gene + 1)) & 1) != 0 or ((g >> (2 * gene)) & 1) != 0


## The visible physiology of a genotype.
static func pheno(g: int) -> Dictionary:
	var large := any_allele(g, 0)
	var two := any_allele(g, 1)
	var glowing := not any_allele(g, 2)
	var spiked := any_allele(g, 3)
	return {
		"large": large, "small": not large,
		"two_eyes": two, "one_eye": not two,
		"plain": not glowing, "glowing": glowing,
		"smooth": not spiked, "spiked": spiked,
	}


static func geno(g: int) -> String:
	var text := ""
	for j in TRAITS.size():
		var a := (g >> (2 * j)) & 1
		var b := (g >> (2 * j + 1)) & 1
		text += (NAMES[j] if a else NAMES[j].to_lower()) + (NAMES[j] if b else NAMES[j].to_lower())
		if j < TRAITS.size() - 1:
			text += " "
	return text


static func describe(g: int) -> String:
	var p := pheno(g)
	return "%s · %s · %s · %s" % [
		"Large" if p.large else "Small",
		"one eye" if p.one_eye else "two eyes",
		"glowing" if p.glowing else "plain",
		"spiked" if p.spiked else "smooth",
	]


static func need_text(need: Dictionary) -> String:
	var words: Array[String] = []
	if need.get("large", false):
		words.append("large")
	if need.get("small", false):
		words.append("small")
	if need.get("one_eye", false):
		words.append("one eye")
	if need.get("two_eyes", false):
		words.append("two eyes")
	if need.get("glowing", false):
		words.append("glowing")
	if need.get("plain", false):
		words.append("plain")
	if need.get("spiked", false):
		words.append("spiked")
	if need.get("smooth", false):
		words.append("smooth")
	return " · ".join(words)


func matches(g: int) -> bool:
	var p := pheno(g)
	for key: String in current_bed().need:
		if not bool(p.get(key, false)):
			return false
	return true


## What the focused pea is missing, in the card's words.
func missing_of(g: int) -> String:
	var p := pheno(g)
	var want: Array[String] = []
	for key: String in current_bed().need:
		if not bool(p.get(key, false)):
			want.append(key.replace("_", " "))
	if want.is_empty():
		return ""
	return "It needs: " + ", ".join(want) + "."


func focused_pea() -> int:
	return population[clampi(focus, 0, population.size() - 1)]


func toggle_parent(index: int) -> bool:
	if index < 0 or index >= population.size():
		return false
	if index in parents:
		parents.erase(index)
		return false
	if parents.size() >= 2:
		parents.pop_front()
	parents.append(index)
	return true


func breed() -> bool:
	if parents.size() != 2:
		return false
	population = pod(population[parents[0]], population[parents[1]])
	parents.clear()
	focus = 0
	return true


## Present the focused pea. On a match: the bed advances (or the studbook is done).
func present() -> bool:
	if finished or not matches(focused_pea()):
		return false
	bed += 1
	if bed >= BEDS.size():
		finished = true
		return true
	load_stock()
	return true


func fresh() -> void:
	load_stock()


func won() -> bool:
	return finished


# --- Saved progress -----------------------------------------------------------------

func save_state() -> Dictionary:
	return {"bed": bed, "population": population.duplicate(), "focus": focus, "parents": parents.duplicate()}


func load_state(state: Dictionary) -> void:
	bed = clampi(int(state.get("bed", 0)), 0, BEDS.size() - 1)
	population.clear()
	var raw: Variant = state.get("population", [])
	if raw is Array:
		for value in raw:
			population.append(clampi(int(value), 0, 255))
	if population.size() != MAX_POPULATION:
		load_stock()
		return
	parents.clear()
	var parent_raw: Variant = state.get("parents", [])
	if parent_raw is Array:
		for value in parent_raw:
			var index := int(value)
			if index >= 0 and index < population.size() and index not in parents and parents.size() < 2:
				parents.append(index)
	focus = clampi(int(state.get("focus", 0)), 0, population.size() - 1)
