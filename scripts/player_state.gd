class_name PlayerState
extends RefCounted
## State Red Priest: Sequence 9 Hunter -> 8 Provoker -> 7 Pyromaniac.
## KANON LOCK: skill api HANYA terbuka di Sequence 7.

var pos := Vector2(4, 9)
var face := Vector2(1, 0)
var hp := 140.0
var max_hp := 140.0
var sp := 70.0  # spirituality
var max_sp := 70.0
var level := 1
var xp := 0
var xp_next := 60
var seq := 9
var digestion := 0.0  # 0..100
var madness := 0.0  # 0..100
var vision := 0.0  # Hunter Senses aktif (detik)
var shield := 0.0
var invuln := 0.0
var atk_cd := 0.0
var cds := {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}
var passives := {}  # kuat/nyawa/kritis/cepat/baja -> int
var anim := 0.0

# skill: nomor -> {name, seq_required (seq pemain harus <= ini), sp_cost, cd}
const SKILLS := {
	1: {"name": "Hunter Trap", "seq_required": 9, "sp": 8.0, "cd": 5.0},
	2: {"name": "Hunter Senses", "seq_required": 9, "sp": 8.0, "cd": 6.0},
	3: {"name": "Provoke", "seq_required": 8, "sp": 14.0, "cd": 8.0},
	4: {"name": "Fire Raven + Fire Wall", "seq_required": 7, "sp": 22.0, "cd": 7.0},
}


func seq_name() -> String:
	match seq:
		9: return "HUNTER"
		8: return "PROVOKER"
		7: return "PYROMANIAC"
	return "SEQ.%d" % seq


## "" bila boleh cast, selain itu alasan terkunci/kurang (untuk toast).
func skill_block_reason(n: int) -> String:
	var s: Dictionary = SKILLS[n]
	if seq > int(s["seq_required"]):
		return "%s · terkunci Seq.%d" % [s["name"], int(s["seq_required"])]
	if float(cds[n]) > 0.0:
		return ""
	if sp < float(s["sp"]):
		return "Spirituality kurang"
	return ""


func can_advance() -> bool:
	if digestion < 100.0:
		return false
	return (seq == 9 and level >= 3) or (seq == 8 and level >= 6)


func advance() -> bool:
	if not can_advance():
		return false
	seq -= 1
	digestion = 0.0
	madness = 0.0
	if seq == 8:
		passives["kritis"] = int(passives.get("kritis", 0)) + 1
	elif seq == 7:
		passives["kuat"] = int(passives.get("kuat", 0)) + 2
	return true


func compute_stats(equip: Dictionary) -> Dictionary:
	var st := {"dmg": 10.0, "crit": 5.0, "life": 0.0, "armor": 0.0, "resist": 0.0, "speed": 0.0, "haste": 0.0, "mana": 0.0}
	for it in equip.values():
		if (it as Dictionary).is_empty():
			continue
		for k in it.get("stats", {}):
			st[k] = float(st.get(k, 0.0)) + float(it["stats"][k])
		var gem: Dictionary = it.get("gem", {})
		if not gem.is_empty() and gem.has("key") and st.has(gem["key"]):
			st[gem["key"]] = float(st[gem["key"]]) + float(gem.get("value", 0))
	st["dmg"] += level * 2 + int(passives.get("kuat", 0)) * 6
	st["life"] += int(passives.get("nyawa", 0)) * 35
	st["crit"] += int(passives.get("kritis", 0)) * 6 + (10.0 if vision > 0.0 else 0.0)
	st["haste"] += int(passives.get("cepat", 0)) * 10
	st["armor"] += int(passives.get("baja", 0)) * 8
	return st


func refresh_max(equip: Dictionary) -> void:
	var st := compute_stats(equip)
	var oh := max_hp
	var om := max_sp
	max_hp = 140.0 + float(st["life"]) + (level - 1) * 14.0
	max_sp = 60.0 + float(st["mana"]) + (level - 1) * 5.0
	hp = clampf(hp + (max_hp - oh), 1.0, max_hp)
	sp = clampf(sp + (max_sp - om), 0.0, max_sp)


func add_madness(n: float) -> void:
	madness = clampf(madness + n, 0.0, 100.0)
