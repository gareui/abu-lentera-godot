class_name Loot
extends RefCounted
## Loot rarity/affix — port mekanik web v5 (abu-lentera/game.js rollItem).

const SLOTS: Array[String] = ["senjata", "perisai", "helm", "zirah", "sepatu", "cincin"]
const BASE := {
	"senjata": {"name": "Senapan Hunter", "dmg": 13},
	"perisai": {"name": "Perisai Tudor", "armor": 8},
	"helm": {"name": "Helm Pemburu", "armor": 4},
	"zirah": {"name": "Zirah Perang", "armor": 10},
	"sepatu": {"name": "Sepatu Reruntuhan", "speed": 4},
	"cincin": {"name": "Cincin Perang", "crit": 3},
}
# [key, label, min, max]
const AFFIX := [
	["dmg", "Damage", 4, 14], ["crit", "Crit %", 2, 9], ["life", "Nyawa", 10, 45],
	["armor", "Armor", 3, 14], ["resist", "Resist %", 3, 12], ["speed", "Gerak %", 2, 8],
	["haste", "Haste %", 3, 12], ["mana", "Spirituality", 8, 30],
]
const STAT_NAMES := {
	"dmg": "Damage", "crit": "Crit %", "life": "Nyawa", "armor": "Armor",
	"resist": "Resist %", "speed": "Gerak %", "haste": "Haste %", "mana": "Spirituality",
}
const RARITY_COLORS := {
	"normal": Color(0.93, 0.93, 0.93), "magic": Color(0.49, 0.71, 1.0),
	"rare": Color(1.0, 0.89, 0.43), "unique": Color(1.0, 0.60, 0.24),
}

static var _next_id: int = 1


static func roll_item(level: int = 1, force_rarity: String = "", depth: int = 1) -> Dictionary:
	var r := randf()
	var rarity := force_rarity
	if rarity == "":
		rarity = "unique" if r < 0.04 else ("rare" if r < 0.24 else ("magic" if r < 0.62 else "normal"))
	var slot: String = SLOTS[randi() % SLOTS.size()]
	var base: Dictionary = BASE[slot]
	var n := 0
	match rarity:
		"magic": n = randi_range(1, 2)
		"rare": n = randi_range(3, 4)
		"unique": n = 4
	var pool := AFFIX.duplicate()
	var affixes: Array = []
	for i in n:
		var a: Array = pool.pop_at(randi() % pool.size())
		affixes.append({
			"key": a[0], "label": a[1],
			"value": int(round(randf_range(float(a[2]), float(a[3])) * (1.0 + level * 0.12) * (1.0 + (depth - 1) * 0.35))),
		})
	var stats := {}
	for k in base:
		if base[k] is int or base[k] is float:
			var mult := 1.7 if rarity == "unique" else (1.3 if rarity == "rare" else 1.0)
			stats[k] = int(round(float(base[k]) * (1.0 + level * 0.15) * mult))
	for a in affixes:
		stats[a["key"]] = int(stats.get(a["key"], 0)) + int(a["value"])
	_next_id += 1
	return {
		"id": _next_id, "slot": slot,
		"name": ("Sealed Artifact · " if rarity == "unique" else "") + String(base["name"]),
		"side": "madness + saat dipakai" if rarity == "unique" else "",
		"rarity": rarity, "level": level, "stats": stats, "affixes": affixes,
		"sockets": 1 if (rarity == "rare" or rarity == "unique") else 0,
		"tier": depth,
		"gem": {}, "value": int(round((8 + level * 5 + affixes.size() * 14 + (120 if rarity == "unique" else 0)) * (1.0 + (depth - 1) * 0.4))),
	}


static func item_power(it: Dictionary) -> int:
	var total := 0
	for v in it.get("stats", {}).values():
		total += int(v)
	if not (it.get("gem", {}) as Dictionary).is_empty():
		total += 18
	return total


static func stat_text(it: Dictionary) -> String:
	var lines: Array[String] = []
	for k in it.get("stats", {}):
		lines.append("+%d %s" % [int(it["stats"][k]), STAT_NAMES.get(k, k)])
	if int(it.get("sockets", 0)) > 0:
		var gem: Dictionary = it.get("gem", {})
		lines.append("socket: " + (String(gem.get("label", "")) if not gem.is_empty() else "kosong"))
	if String(it.get("side", "")) != "":
		lines.append("⚠ " + String(it["side"]))
	return "\n".join(lines)


const SUPPORTS := {
	"berantai": {"name": "Support Berantai", "desc": "TEMBAK +1 peluru, damage -25%"},
	"cepat": {"name": "Support Cepat", "desc": "TEMBAK 30% lebih cepat"},
	"tajam": {"name": "Support Tajam", "desc": "+12% Crit"},
}


## Tempa Ulang: reroll SATU affix (yang pertama) — crafting terarah ala Diablo.
static func reroll_affix(it: Dictionary) -> bool:
	var affixes: Array = it.get("affixes", [])
	if affixes.is_empty():
		return false
	var used := {}
	for i in range(1, affixes.size()):
		used[affixes[i]["key"]] = true
	var pool: Array = []
	for a in AFFIX:
		if not used.has(a[0]):
			pool.append(a)
	var a: Array = pool[randi() % pool.size()]
	var old: Dictionary = affixes[0]
	var stats: Dictionary = it["stats"]
	stats[old["key"]] = int(stats.get(old["key"], 0)) - int(old["value"])
	if int(stats[old["key"]]) <= 0:
		stats.erase(old["key"])
	var val := int(round(randf_range(float(a[2]), float(a[3])) * (1.0 + int(it["level"]) * 0.12)))
	affixes[0] = {"key": a[0], "label": a[1], "value": val}
	stats[a[0]] = int(stats.get(a[0], 0)) + val
	it["value"] = int(it["value"]) + 6
	return true


## Naikkan Rarity: normal->magic->rare (+1 affix). Unique tidak bisa.
static func upgrade_rarity(it: Dictionary) -> bool:
	var order := ["normal", "magic", "rare"]
	var idx := order.find(String(it["rarity"]))
	if idx < 0 or idx >= 2:
		return false
	it["rarity"] = order[idx + 1]
	var used := {}
	for af in it["affixes"]:
		used[af["key"]] = true
	var pool: Array = []
	for a in AFFIX:
		if not used.has(a[0]):
			pool.append(a)
	var a: Array = pool[randi() % pool.size()]
	var val := int(round(randf_range(float(a[2]), float(a[3])) * (1.0 + int(it["level"]) * 0.12)))
	(it["affixes"] as Array).append({"key": a[0], "label": a[1], "value": val})
	var stats: Dictionary = it["stats"]
	stats[a[0]] = int(stats.get(a[0], 0)) + val
	if String(it["rarity"]) == "rare":
		it["sockets"] = maxi(1, int(it.get("sockets", 0)))
	it["value"] = int(it["value"]) + 30
	return true
