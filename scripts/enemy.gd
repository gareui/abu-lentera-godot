class_name Enemy
extends RefCounted
## Musuh/elite/boss Reruntuhan Tudor — data + factory (AI di main.gd).

var pos := Vector2.ZERO
var name := "Musuh"
var hp := 50.0
var max_hp := 50.0
var dmg := 10.0
var speed := 1.6
var color := Color(0.55, 0.48, 0.41)
var ranged := false
var elite := false
var boss := false
var affix := ""  # elite: Cepat/Berduri/Membara/Perisai/Pemanggil/Meledak ; boss: Raja
var affix2 := ""  # Kedalaman III: affix elite kedua
var depth := 1
var stagger_broken := false  # boss: tahan api hilang setelah stagger pertama
var cd := 0.5
var flash := 0.0
var anim := 0.0
var weak := 0.0  # Provoke: damage masuk naik
var provoked := 0.0
var dead := false
var phase := 1
var special_cd := 4.0
var summoned := false
var charge_t := 0.0
var charge_windup := 0.0  # boss: telegraph jalur sebelum menerjang (bisa dihindari)
var charge_dir := Vector2.ZERO
var walk_phase := 0.0  # maju hanya saat benar-benar berpindah (bukan bob idle)
var moving := false
var swing_t := 0.0  # animasi serang (ayunan senjata/cakar/cast)
var kind := "penjaga"  # penjaga/prajurit/cultist/monster/boss -> siluet beda
var alerted := false
var stagger := 0.0  # boss: penuh -> berlutut
var stunned := 0.0
var special2_cd := 3.0  # mortar Membara / summon Pemanggil
var face := Vector2(-1, 0)

const TYPES := [
	{"name": "Penjaga Reruntuhan", "kind": "penjaga", "hp": 68.0, "dmg": 9.0, "sp": 1.35, "color": Color(0.42, 0.46, 0.52), "ranged": false},
	{"name": "Prajurit Tudor Bangkit", "kind": "prajurit", "hp": 52.0, "dmg": 12.0, "sp": 1.9, "color": Color(0.50, 0.44, 0.36), "ranged": false},
	{"name": "Cultist Api", "kind": "cultist", "hp": 48.0, "dmg": 11.0, "sp": 1.35, "color": Color(0.55, 0.24, 0.28), "ranged": true},
	{"name": "Monster Seq. Rendah", "kind": "monster", "hp": 46.0, "dmg": 13.0, "sp": 2.2, "color": Color(0.36, 0.44, 0.34), "ranged": false},
]
# 1 affix elite = 1 perilaku terbaca (riset PoE/Diablo), bukan angka tersembunyi.
const ELITE_AFFIXES := ["Cepat", "Berduri", "Membara", "Perisai", "Pemanggil", "Meledak"]
const AFFIX_ICON := {"Cepat": "»", "Berduri": "✕", "Membara": "◎", "Perisai": "⬡", "Pemanggil": "+", "Meledak": "✺"}


static func spawn(at: Vector2, is_elite: bool, player_level: int, depth: int = 1, segel: String = "") -> Enemy:
	var t: Dictionary = TYPES[randi() % TYPES.size()]
	# Segel Api: cultist lebih sering. Segel Besi: prajurit/penjaga lebih sering.
	if segel == "api" and randf() < 0.45:
		t = TYPES[2]
	elif segel == "besi" and randf() < 0.45:
		t = TYPES[randi() % 2]
	var e := Enemy.new()
	e.pos = at
	e.name = t["name"]
	e.kind = t["kind"]
	e.elite = is_elite
	e.ranged = t["ranged"]
	e.color = t["color"]
	e.depth = depth
	var scale := (3.2 if is_elite else 1.0) * (1.0 + player_level * 0.12) * (1.0 + (depth - 1) * 0.45)
	if segel == "besi" and String(t["kind"]) in ["prajurit", "penjaga"]:
		scale *= 1.35  # Segel Besi: barisan besi lebih tebal
	e.max_hp = float(t["hp"]) * scale
	e.hp = e.max_hp
	e.dmg = float(t["dmg"]) * (1.6 if is_elite else 1.0) * (1.0 + (depth - 1) * 0.22)
	e.speed = float(t["sp"])
	if is_elite:
		e.affix = ELITE_AFFIXES[randi() % ELITE_AFFIXES.size()]
		if depth >= 3:
			var pool := ELITE_AFFIXES.duplicate()
			pool.erase(e.affix)
			e.affix2 = pool[randi() % pool.size()]
		if e.affix == "Cepat" or e.affix2 == "Cepat":
			e.speed *= 1.45
	e.cd = randf_range(0.2, 1.0)
	e.anim = randf_range(0.0, 6.0)
	return e


func has_affix(a: String) -> bool:
	return affix == a or affix2 == a


static func spawn_boss(at: Vector2, depth: int = 1) -> Enemy:
	var e := Enemy.new()
	e.pos = at
	e.name = "Roh Ksatria Tudor"
	e.boss = true
	e.elite = true
	e.affix = "Raja"
	e.kind = "boss"
	e.depth = depth
	e.max_hp = 950.0 * (1.0 + (depth - 1) * 0.38)
	e.hp = e.max_hp
	e.dmg = 24.0 * (1.0 + (depth - 1) * 0.18)
	e.speed = 1.25
	e.color = Color(0.43, 0.23, 0.16)
	e.cd = 1.0
	return e
