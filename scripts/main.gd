extends Node2D
## ABU LENTERA — Reruntuhan Tudor (Godot 4.7)
## ARPG fan non-komersial LOTM: Red Priest Hunter Seq.9 -> Provoker Seq.8 -> Pyromaniac Seq.7.
## Analog kiri floating + tombol kanan, landscape. Mekanik port web v5.

const TW := 64.0
const TH := 32.0
const AMBER := Color(1.0, 0.69, 0.24)
const MINT := Color(0.49, 1.0, 0.83)
const CREAM := Color(1.0, 0.95, 0.84)

var p := PlayerState.new()
var hud: Hud
var world: Dictionary = {}
var enemies: Array = []
var drops: Array = []
var projectiles: Array = []
var traps: Array = []
var fires: Array = []
var particles: Array = []
var floaters: Array = []
var telegraphs: Array = []

var equip := {}
var bag: Array = []
var stash: Array = []
var gold := 40
var potions := 3
var kills := 0
var boss_dead := false
var started := false
var time := 0.0
var shake := 0.0
var hitstop := 0.0
var shop_stock: Array = []
var autotest := false
var screenshot_mode := false
var _dirty := 3  # frame redraw paksa (title/panel/transisi zona)
var _ui_t := 1.0
var explored := {}
var flow := {}
var flow_t := 0.0
var phantoms: Array = []
var keystone := ""  # dekat / sabar (keystone-lite Hunter)
var support := ""  # berantai / cepat / tajam (1 slot TEMBAK)
var flask_kills := 0
var boss_flask_given := false
var _sfx: Array = []
var _sfx_i := 0
var _sfx_cache := {}
# Siklus 3: Kedalaman I-III + Segel (mapping-lite), simpanan, death penalty.
var depth_sel := 1  # pilihan di gerbang
var segel_sel := "besi"  # api / besi
var run_depth := 1
var run_segel := "besi"
var boss_kills := 0
var deaths := 0
const STASH_CAP := 12
const DEPTH_ROMAN := {1: "I", 2: "II", 3: "III"}
var _font: Font
var _shake_off := Vector2.ZERO  # offset shake konstan per frame (bukan acak per entitas)
var _walk_phase := 0.0  # fase jalan pemain dari jarak nyata (analog + WASD)
var _player_moving := false
var _bench := false
var _bench_frames := 0
var _bench_t0 := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	autotest = "--autotest" in args
	screenshot_mode = "--screenshot" in args
	_bench = "--bench" in args
	randomize()
	_font = ThemeDB.fallback_font
	for slot in Loot.SLOTS:
		equip[slot] = {}
	equip["senjata"] = Loot.roll_item(1, "normal")
	equip["perisai"] = Loot.roll_item(1, "normal")
	if not autotest and not screenshot_mode and not _bench:
		_load()
	p.refresh_max(equip)
	p.hp = p.max_hp
	p.sp = p.max_sp
	hud = Hud.new()
	add_child(hud)
	hud.attack_pressed.connect(attack)
	hud.skill_pressed.connect(func(n: int) -> void: use_skill(n))
	hud.potion_pressed.connect(use_potion)
	hud.interact_pressed.connect(interact)
	hud.bag_pressed.connect(func() -> void: bag_panel(false))
	hud.char_pressed.connect(char_panel)
	hud.start_pressed.connect(start_game)
	hud.pause_pressed.connect(pause_panel)
	hud.ui_click.connect(func() -> void: _sfx_play("ui"))
	_init_audio()
	_enter_town()
	hud.show_title(true)
	if autotest:
		call_deferred("_run_autotest")
	if screenshot_mode:
		call_deferred("_run_screenshot")
	if _bench:
		call_deferred("_run_bench")


## Benchmark performa: dungeon III ramai, semua musuh alert, 600 frame proses+draw.
## Jalankan di Xvfb (render sungguhan) atau headless (logika saja); laporkan apa adanya.
func _run_bench() -> void:
	seed(20261220)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	start_game()
	p.seq = 7
	_enter_dungeon(3, "api")
	for e in enemies:
		e.alerted = true
	_bench_t0 = Time.get_ticks_msec()
	_bench_frames = 0


func _run_screenshot() -> void:
	seed(20261220)
	# State segar deterministik (bukan sisa save): Seq.9, Kedalaman I Segel Besi.
	p.seq = 9
	p.level = 1
	p.xp = 0
	p.xp_next = 60
	p.digestion = 12.0
	p.madness = 0.0
	p.passives = {}
	gold = 40
	potions = 3
	boss_kills = 0
	deaths = 0
	depth_sel = 1
	segel_sel = "besi"
	support = ""
	keystone = ""
	bag = []
	stash = []
	equip["senjata"] = Loot.roll_item(1, "normal")
	equip["perisai"] = Loot.roll_item(1, "normal")
	p.refresh_max(equip)
	p.hp = p.max_hp
	p.sp = p.max_sp
	_enter_town()
	for i in 20:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("user://abu-lentera-shot-title.png")
	start_game()
	for i in 6:
		await get_tree().process_frame
	img = get_viewport().get_texture().get_image()
	img.save_png("user://abu-lentera-shot-camp.png")
	depth_panel()
	for i in 6:
		await get_tree().process_frame
	img = get_viewport().get_texture().get_image()
	img.save_png("user://abu-lentera-shot-depth.png")
	hud.close_panel()
	_enter_dungeon(1, "besi")
	var rooms: Array = world["rooms"]
	p.pos = Vector2(rooms[1]["cx"] - 2.8, rooms[1]["cy"] + 0.6)
	p.vision = 6.0
	_reveal(9.5)
	for e in enemies:
		if p.pos.distance_to(e.pos) < 2.6:
			e.pos = p.pos + Vector2(1.9, -1.9 + randf_range(-0.5, 0.5))
	p.face = Vector2(1, 0)
	p.anim = 0.2
	drops.append({"pos": p.pos + Vector2(1.6, 0.8), "item": Loot.roll_item(3, "rare", 1)})
	drops.append({"pos": p.pos + Vector2(2.6, -0.6), "item": Loot.roll_item(3, "unique", 1)})
	traps.append({"pos": p.pos + Vector2(1.2, -1.0), "t": 0.0, "r": 0.75, "life": 20.0})
	p.madness = 58.0
	phantoms.append({"pos": p.pos + Vector2(-2.4, 1.4), "t": 0.4})
	hud.toast("")
	for i in 4:
		await get_tree().process_frame
	img = get_viewport().get_texture().get_image()
	img.save_png("user://abu-lentera-shot.png")
	# Boss Kedalaman III sebagai Pyromaniac (api Seq.7) + stagger bar.
	p.seq = 7
	p.digestion = 0.0
	_enter_dungeon(3, "api")
	p.vision = 6.0
	floaters.clear()
	particles.clear()
	p.madness = 30.0
	var boss: Enemy = null
	for e in enemies:
		if e.boss:
			boss = e
	p.pos = boss.pos + Vector2(-2.6, 1.4)
	p.face = Vector2(1, -0.4).normalized()
	boss.alerted = true
	boss.hp = boss.max_hp * 0.62
	boss.stagger = 64.0
	p.sp = p.max_sp
	p.cds[4] = 0.0
	use_skill(4)
	# QC visual siklus 5: telegraph elips + jalur charge boss tampil di screenshot.
	telegraphs.append({"pos": p.pos + Vector2(1.4, 1.2), "r": 2.2, "t": 0.55, "dur": 1.0, "dmg": 26.0})
	boss.charge_dir = (p.pos - boss.pos).normalized()
	boss.charge_windup = 0.4
	_reveal(9.5)
	hud.set_boss(boss.hp / boss.max_hp, true, boss.stagger / 100.0)
	for i in 4:
		await get_tree().process_frame
	img = get_viewport().get_texture().get_image()
	img.save_png("user://abu-lentera-shot-boss.png")
	# Inventory / Tas dengan banding item (equip selevel, delta masuk akal).
	_enter_town()
	floaters.clear()
	particles.clear()
	hud.toast("")
	for slot in Loot.SLOTS:
		var it := Loot.roll_item(5, "magic", 2)
		it["slot"] = slot
		it["name"] = String(Loot.BASE[slot]["name"])
		equip[slot] = it
	bag = [Loot.roll_item(6, "rare", 3), Loot.roll_item(6, "unique", 3),
		Loot.roll_item(5, "magic", 2), Loot.roll_item(4, "normal", 1)]
	stash = [Loot.roll_item(3, "rare", 1)]
	bag_panel(false)
	for i in 6:
		await get_tree().process_frame
	img = get_viewport().get_texture().get_image()
	img.save_png("user://abu-lentera-shot-inventory.png")
	print("SCREENSHOT ", ProjectSettings.globalize_path("user://abu-lentera-shot.png"), " ", img.get_size())
	get_tree().quit(0)


func start_game() -> void:
	started = true
	hud.started = true
	hud.show_title(false)
	hud.toast("→ Gerbang timur MASUK · tahan ◎ TEMBAK", 3.5)


# ---------- Suara prosedural (tanpa file) ----------
func _init_audio() -> void:
	for i in 8:
		var pl := AudioStreamPlayer.new()
		pl.volume_db = -14.0
		add_child(pl)
		_sfx.append(pl)
	# Cache SFX prosedural ringan: nada + noise, dibuat sekali.
	_sfx_cache["shoot"] = _make_tone(180.0, 0.07, 0.35, -900.0, 0.55)
	_sfx_cache["hit"] = _make_tone(320.0, 0.06, 0.30, -500.0, 0.35)
	_sfx_cache["crit"] = _make_tone(880.0, 0.12, 0.45, 500.0, 0.15)
	_sfx_cache["hurt"] = _make_tone(140.0, 0.14, 0.45, -300.0, 0.30)
	_sfx_cache["trap"] = _make_tone(220.0, 0.14, 0.5, -600.0, 0.65)
	_sfx_cache["provoke"] = _make_tone(260.0, 0.18, 0.45, 420.0, 0.10)
	_sfx_cache["fire"] = _make_tone(120.0, 0.32, 0.5, 260.0, 0.80)
	_sfx_cache["senses"] = _make_tone(520.0, 0.18, 0.4, 700.0, 0.0)
	_sfx_cache["flask"] = _make_tone(380.0, 0.15, 0.45, 500.0, 0.0)
	_sfx_cache["ui"] = _make_tone(640.0, 0.05, 0.25, 120.0, 0.0)
	_sfx_cache["gate"] = _make_tone(196.0, 0.30, 0.5, -60.0, 0.45)
	_sfx_cache["death"] = _make_tone(220.0, 0.55, 0.55, -260.0, 0.25)
	_sfx_cache["level"] = _make_tone(523.0, 0.22, 0.45, 520.0, 0.0)
	_sfx_cache["stagger"] = _make_tone(240.0, 0.30, 0.6, -300.0, 0.40)
	_sfx_cache["boss"] = _make_tone(98.0, 0.45, 0.6, 40.0, 0.35)
	if not autotest:
		var amb := AudioStreamPlayer.new()
		amb.stream = _make_ambient()
		amb.volume_db = -30.0
		add_child(amb)
		amb.play()


func _make_tone(freq: float, dur: float, vol: float, slide: float, noise_mix: float) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(rate * dur)
	var data := PackedByteArray()
	data.resize(frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(freq * 100.0) + frames
	for i in frames:
		var tt := float(i) / rate
		var f := freq + slide * tt
		var env := 1.0 - float(i) / float(frames)
		var s := sin(TAU * f * tt) * (1.0 - noise_mix) + rng.randf_range(-1.0, 1.0) * noise_mix
		data[i] = int(clampf(128.0 + s * 110.0 * vol * env, 0.0, 255.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	return wav


## Angin pelan 3 dtk loop: noise dihaluskan (lowpass kasar), tanpa file audio.
func _make_ambient() -> AudioStreamWAV:
	var rate := 22050
	var frames := rate * 3
	var data := PackedByteArray()
	data.resize(frames)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261220
	var v := 0.0
	for i in frames:
		v = v * 0.985 + rng.randf_range(-1.0, 1.0) * 0.015
		var swell := 0.7 + 0.3 * sin(TAU * float(i) / float(frames))
		data[i] = int(clampf(128.0 + v * 900.0 * swell, 0.0, 255.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = frames
	return wav


func _sfx_play(name_: String) -> void:
	if autotest or _sfx.is_empty() or not _sfx_cache.has(name_):
		return
	var pl: AudioStreamPlayer = _sfx[_sfx_i % _sfx.size()]
	_sfx_i += 1
	pl.stream = _sfx_cache[name_]
	pl.play()


func _tone(freq: float, dur: float, vol: float = 0.5, slide: float = 0.0) -> void:
	if autotest or _sfx.is_empty():
		return
	var pl: AudioStreamPlayer = _sfx[_sfx_i % _sfx.size()]
	_sfx_i += 1
	pl.stream = _make_tone(freq, dur, vol, slide, 0.12)
	pl.play()


func _loot_sound(rarity: String) -> void:
	match rarity:
		"unique":
			_tone(660, 0.16, 0.6); _tone(990, 0.22, 0.6)
		"rare":
			_tone(880, 0.14, 0.55)
		"magic":
			_tone(620, 0.09, 0.4)
		_:
			_tone(440, 0.06, 0.3)


# ---------- Zona ----------
func _enter_town() -> void:
	_dirty = 3
	world = DungeonGen.build_town()
	p.pos = world["spawn"]
	enemies.clear()
	drops.clear()
	projectiles.clear()
	traps.clear()
	fires.clear()
	telegraphs.clear()
	phantoms.clear()
	explored.clear()
	potions = 3  # flask penuh di perkemahan
	shop_stock.clear()  # stok penjual berputar tiap run
	depth_sel = mini(depth_sel, unlocked_depth())
	hud.set_objective("→ MASUK %s · Segel %s · gerbang timur" % [DEPTH_ROMAN[depth_sel], "Api" if segel_sel == "api" else "Besi"])
	hud.set_boss(0.0, false)
	_save()


func unlocked_depth() -> int:
	# II terbuka setelah boss tumbang sekali; III hanya Pyromaniac Seq.7
	# (api membuka konten) atau boss Kedalaman II tumbang.
	if p.seq <= 7 or boss_kills >= 2:
		return 3
	return 2 if boss_kills >= 1 else 1


func _enter_dungeon(depth: int = 0, segel: String = "") -> void:
	if depth <= 0:
		depth = depth_sel
	if segel == "":
		segel = segel_sel
	_dirty = 3
	depth = clampi(depth, 1, unlocked_depth())
	run_depth = depth
	run_segel = segel
	depth_sel = depth
	segel_sel = segel
	world = DungeonGen.build_dungeon(depth, segel)
	p.pos = world["spawn"]
	boss_dead = false
	boss_flask_given = false
	enemies.clear()
	drops.clear()
	projectiles.clear()
	traps.clear()
	fires.clear()
	telegraphs.clear()
	phantoms.clear()
	explored.clear()
	flow = DungeonGen.flow_field(world, p.pos)
	for sp in world["enemy_spawns"]:
		enemies.append(Enemy.spawn(sp["pos"], sp["elite"], p.level, depth, segel))
	enemies.append(Enemy.spawn_boss(world["boss"], depth))
	p.invuln = 2.0
	_reveal(5.0)
	_update_objective()
	hud.toast("Kedalaman %s · Segel %s · bunuh Roh Ksatria → KELUAR" % [DEPTH_ROMAN[depth], "Api" if segel == "api" else "Besi"], 3.0)
	_sfx_play("gate")


func _solid(x: float, y: float) -> bool:
	return DungeonGen.is_solid(world, x, y)


func _los(a: Vector2, b: Vector2) -> bool:
	return DungeonGen.has_los(world, a, b)


func _reveal(radius: float) -> void:
	var cx := int(floor(p.pos.x))
	var cy := int(floor(p.pos.y))
	var r := int(ceil(radius))
	for x in range(cx - r, cx + r + 1):
		for y in range(cy - r, cy + r + 1):
			if Vector2(x + 0.5, y + 0.5).distance_to(p.pos) <= radius:
				explored[Vector2i(x, y)] = true


func _update_objective() -> void:
	if world.get("zone", "") != "dungeon":
		return
	var left := 0
	for e in enemies:
		if not e.dead and not e.boss:
			left += 1
	hud.set_objective(("%s · boss tumbang → KELUAR" % DEPTH_ROMAN[run_depth]) if boss_dead else "%s · Segel %s · musuh %d → Roh Ksatria" % [DEPTH_ROMAN[run_depth], "Api" if run_segel == "api" else "Besi", left])


func pause_panel() -> void:
	if not started:
		return
	if hud.panel_open:
		hud.close_panel()
		return
	var body := hud.open_panel("JEDA")
	body.add_child(hud.panel_label("Seq.%d %s Lv%d · cerna %d%% · Abu %d%s" % [
		p.seq, p.seq_name(), p.level, int(p.digestion), gold,
		(" · Kedalaman %s Segel %s" % [DEPTH_ROMAN[run_depth], run_segel]) if world.get("zone", "") == "dungeon" else ""], 15, MINT))
	var lanjut := hud.panel_button("Lanjut main")
	lanjut.pressed.connect(func() -> void: hud.close_panel())
	body.add_child(lanjut)
	if world.get("zone", "") == "dungeon":
		var ulang := hud.panel_button("Ulang run %s · Segel %s" % [DEPTH_ROMAN[run_depth], run_segel])
		ulang.pressed.connect(func() -> void:
			hud.close_panel()
			_enter_dungeon())
		body.add_child(ulang)
		var pulang := hud.panel_button("Kembali ke perkemahan")
		pulang.pressed.connect(func() -> void:
			hud.close_panel()
			_enter_town())
		body.add_child(pulang)
	var tas := hud.panel_button("Tas")
	tas.pressed.connect(func() -> void: bag_panel(false))
	body.add_child(tas)
	var chr := hud.panel_button("Karakter / Sequence")
	chr.pressed.connect(func() -> void: char_panel())
	body.add_child(chr)


func _move_entity(pos: Vector2, delta: Vector2) -> Vector2:
	var r := 0.30
	var nx := pos.x + delta.x
	if not (_solid(nx - r, pos.y - r) or _solid(nx + r, pos.y - r) or _solid(nx - r, pos.y + r) or _solid(nx + r, pos.y + r)):
		pos.x = nx
	var ny := pos.y + delta.y
	if not (_solid(pos.x - r, ny - r) or _solid(pos.x + r, ny - r) or _solid(pos.x - r, ny + r) or _solid(pos.x + r, ny + r)):
		pos.y = ny
	return pos


# ---------- Combat ----------
func _nearest_enemy(range_: float) -> Enemy:
	var best: Enemy = null
	var bd := range_
	for e in enemies:
		if e.dead:
			continue
		var d := p.pos.distance_to(e.pos)
		if d < bd and _los(p.pos, e.pos):
			bd = d
			best = e
	return best


func attack() -> void:
	if not started or hud.panel_open or p.atk_cd > 0.0:
		return
	var st := p.compute_stats(equip)
	p.atk_cd = 0.5 / (1.0 + float(st["haste"]) / 100.0) * (0.7 if support == "cepat" else 1.0)
	p.anim = 0.22
	var e := _nearest_enemy(7.5 if p.vision > 0.0 else 6.5)
	var mult := 0.75 if support == "berantai" else 1.0
	if e != null:
		p.face = (e.pos - p.pos).normalized()
		if keystone == "dekat":
			mult *= 1.55 if p.pos.distance_to(e.pos) < 3.0 else 0.7
	var dirs := [p.face]
	if support == "berantai":
		dirs.append(p.face.rotated(0.16))
	for d in dirs:
		projectiles.append({"pos": p.pos + Vector2(0, -0.1), "vel": d * 11.0,
			"mult": mult, "friendly": true, "fire": false, "t": 0.0, "dmg": 0.0})
	_burst(p.pos + p.face * 0.5, Color(1, 0.91, 0.69), 4)
	_sfx_play("shoot")


func use_skill(n: int) -> bool:
	if not started or hud.panel_open:
		return false
	var reason := p.skill_block_reason(n)
	if reason != "":
		hud.toast(reason)
		return false
	if float(p.cds[n]) > 0.0:
		return false
	var s: Dictionary = PlayerState.SKILLS[n]
	p.sp -= float(s["sp"])
	p.cds[n] = float(s["cd"])
	match n:
		1:
			p.add_madness(1)
			traps.append({"pos": p.pos, "t": 0.0,
				"r": 1.15 if keystone == "sabar" else 0.75,
				"life": 30.0 if keystone == "sabar" else 20.0})
			if traps.size() > 3:
				traps.pop_front()
			_burst(p.pos, Color(0.85, 0.79, 0.66), 10)
			hud.toast("Hunter Trap")
		2:
			p.add_madness(2)
			p.vision = 6.0
			_reveal(9.5)
			_acting(1.0)  # Hunter: mengamati lingkungan = acting
			_sfx_play("senses")
			_burst(p.pos, Color(1, 0.91, 0.69), 18)
			hud.toast("Hunter Senses · musuh + loot terlihat")
		3:
			p.add_madness(3)
			var hit := 0
			for e in enemies:
				if not e.dead and p.pos.distance_to(e.pos) < 4.6 and _los(p.pos, e.pos):
					e.weak = 4.0
					e.provoked = 4.0
					e.alerted = true
					if e.boss:
						_add_stagger(e, 38.0)
					hit += 1
					_floater(e.pos + Vector2(0, -0.8), "!", AMBER)
			p.shield = maxf(p.shield, 25.0 + p.level * 5.0)
			_acting(minf(4.0, hit * 1.2))  # Provoker: memprovokasi = acting
			_sfx_play("provoke")
			_burst(p.pos, AMBER, 26)
			hud.toast("Provoke · %d terpancing" % hit)
		4:
			# Hanya bisa sampai sini di Seq.7 (skill_block_reason menjaga Seq.9/8).
			p.add_madness(5)
			var e := _nearest_enemy(7.5)
			var dir := p.face
			if e != null:
				dir = (e.pos - p.pos).normalized()
				p.face = dir
			projectiles.append({"pos": p.pos, "vel": dir * 9.0, "mult": 2.4,
				"friendly": true, "fire": true, "t": 0.0, "dmg": 0.0})
			var center: Vector2 = e.pos if e != null else p.pos + p.face * 3.0
			for i in range(-1, 2):
				fires.append({"pos": center + Vector2(i * 0.8, i * 0.4), "t": 0.0})
			_burst(p.pos, Color(1, 0.6, 0.24), 34)
			_sfx_play("fire")
			shake = 0.22
			hud.toast("Fire Raven · Fire Wall")
	return true


func use_potion() -> void:
	if not started or hud.panel_open:
		return
	if potions <= 0:
		hud.toast("Flask kosong — bunuh musuh untuk isi")
		return
	if p.hp >= p.max_hp:
		return
	potions -= 1
	p.hp = clampf(p.hp + p.max_hp * 0.45, 0.0, p.max_hp)
	_burst(p.pos, Color(1, 0.54, 0.71), 18)
	_sfx_play("flask")
	hud.toast("Flask +45% HP")


func _add_stagger(e: Enemy, amount: float) -> void:
	if not e.boss or e.stunned > 0.0:
		return
	e.stagger = clampf(e.stagger + amount, 0.0, 100.0)
	if e.stagger >= 100.0:
		e.stagger = 0.0
		e.stunned = 3.0
		e.stagger_broken = true  # tahan api boss hilang setelah stagger pertama
		e.charge_t = 0.0
		e.charge_windup = 0.0
		_floater(e.pos + Vector2(0, -1.5), "BERLUTUT +50%", MINT)
		hud.toast("Boss berlutut — serang sekarang!")
		_sfx_play("stagger")


func _hurt_enemy(e: Enemy, mult: float, is_fire: bool = false) -> void:
	if e.dead:
		return
	var st := p.compute_stats(equip)
	var crit := randf() * 100.0 < float(st["crit"]) + (12.0 if support == "tajam" else 0.0)
	var dmg := float(st["dmg"]) * mult * randf_range(0.85, 1.15) * (1.8 if crit else 1.0)
	if is_fire and e.boss and not e.stagger_broken:
		dmg *= 0.7  # Roh Ksatria tahan api 30% sampai stagger pertama
	if e.weak > 0.0:
		dmg *= 1.35
	if e.stunned > 0.0:
		dmg *= 1.5
	e.hp -= dmg
	e.flash = 0.12
	e.provoked = maxf(e.provoked, 3.0)
	e.alerted = true
	_add_stagger(e, 2.0)
	_floater(e.pos + Vector2(0, -0.7), "%d%s" % [int(dmg), "!" if crit else ""],
		Color(1, 0.89, 0.43) if crit else Color.WHITE)
	_burst(e.pos, Color(1, 0.89, 0.43) if crit else Color(1, 0.54, 0.42), 14 if crit else 7)
	hitstop = 0.045 if crit else 0.02
	_sfx_play("crit" if crit else "hit")
	if e.has_affix("Berduri") and p.pos.distance_to(e.pos) < 2.6:
		_damage_player(dmg * 0.15, true)
	if e.hp <= 0.0:
		_kill_enemy(e)


func _kill_enemy(e: Enemy) -> void:
	if e.dead:
		return  # anti dobel-reward (api/trap/proyektil di frame sama)
	e.dead = true
	kills += 1
	flask_kills += 1
	if e.elite or flask_kills >= 6:
		flask_kills = 0
		if potions < 3:
			potions += 1
			_floater(p.pos + Vector2(0, -1.1), "Flask +1", Color(1, 0.6, 0.72))
	_burst(e.pos, Color(0.79, 0.72, 1.0), 60 if e.boss else 18)
	_sfx_play("hit")
	_gain_xp(160 if e.boss else (55 if e.elite else 18))
	var abu_mult := 1.5 if run_segel == "besi" else 1.0  # Segel Besi: Abu naik
	gold += int((150 if e.boss else (randi_range(18, 35) if e.elite else randi_range(2, 9))) * abu_mult * (1.0 + (run_depth - 1) * 0.35))
	if e.elite and not e.boss:
		_acting(4.0)
	if e.has_affix("Meledak"):
		telegraphs.append({"pos": e.pos, "r": 1.7, "t": 0.0, "dur": 1.0, "dmg": 20.0})
		hud.toast("Elite Meledak — menjauh!")
	var chance := 1.0 if e.boss else (0.9 if e.elite else 0.22)
	if randf() < chance:
		var it := Loot.roll_item(p.level + (1 if e.elite else 0), "unique" if e.boss else "", run_depth)
		drops.append({"pos": e.pos + Vector2(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4)), "item": it})
		if String(it["rarity"]) in ["rare", "unique"]:
			_loot_sound(String(it["rarity"]))
	if e.elite and randf() < (0.65 if run_segel == "api" else 0.4):  # Segel Api: support naik
		var keys := Loot.SUPPORTS.keys()
		var k: String = keys[randi() % keys.size()]
		drops.append({"pos": e.pos + Vector2(0.6, 0.3),
			"gem": {"key": "support_" + k, "label": Loot.SUPPORTS[k]["name"]}})
	elif e.elite or randf() < 0.07:
		drops.append({"pos": e.pos + Vector2(0.5, 0), "gem": {"key": "char", "label": "Characteristic Red Priest"}})
	elif randf() < 0.10:
		drops.append({"pos": e.pos + Vector2(-0.5, 0), "gem": {"key": "mat", "label": "Bahan Potion Hunter"}})
	elif randf() < 0.08:
		var g: Array = Loot.AFFIX[randi() % Loot.AFFIX.size()]
		drops.append({"pos": e.pos + Vector2(0, 0.5),
			"gem": {"key": g[0], "label": "Permata " + String(g[1]), "value": int(g[3])}})
	if e.boss:
		boss_dead = true
		boss_kills += 1
		_acting(15.0)
		_sfx_play("boss")
		hud.toast("Boss tumbang! Kedalaman %s terbuka" % DEPTH_ROMAN[mini(3, run_depth + 1)] if run_depth < 3 else "Boss Kedalaman III tumbang!")
		hud.set_boss(0.0, false)
	_update_objective()
	_save()


## Return true bila pemain tumbang (zona berubah ke camp; loop pemanggil harus berhenti).
func _damage_player(amount: float, ignore_resist: bool = false) -> bool:
	if p.invuln > 0.0 or world.get("zone", "") == "town" or not started:
		return false
	var st := p.compute_stats(equip)
	var dmg := maxf(1.0, amount * (1.0 - clampf(float(st["armor"]), 0.0, 60.0) / 130.0)
		* (1.0 if ignore_resist else 1.0 - clampf(float(st["resist"]), 0.0, 60.0) / 100.0))
	if p.shield > 0.0:
		var absorbed := minf(p.shield, dmg)
		p.shield -= absorbed
		dmg -= absorbed
	p.hp -= dmg
	_sfx_play("hurt")
	p.invuln = 0.35
	shake = maxf(shake, 0.15)
	_floater(p.pos + Vector2(0, -0.9), "-%d" % int(dmg), Color(1, 0.45, 0.4))
	if p.hp <= 0.0:
		_die()
		return true
	return false


## Death penalty ringan: -10% Abu yang dibawa, Simpanan + cerna aman.
func _die() -> void:
	var lost := int(gold * 0.1)
	gold -= lost
	deaths += 1
	p.add_madness(10)
	_sfx_play("death")
	_enter_town()
	p.hp = p.max_hp
	p.sp = p.max_sp
	var body := hud.open_panel("TUMBANG")
	body.add_child(hud.panel_label("Abu −%d (10%% dibawa)\nSimpanan aman · cerna %d%% tetap" % [lost, int(p.digestion)], 17, Color(1, 0.6, 0.5)))
	var b := hud.panel_button("KEMBALI · perkemahan")
	b.pressed.connect(func() -> void: hud.close_panel())
	body.add_child(b)
	_save()


## Acting method: cerna dari berperilaku sesuai nama Sequence, bukan XP saja.
## Pacing: ~1 run penuh Kedalaman I ≈ cerna Seq.9 penuh (Lv3);
## run kedua (Seq.8, Provoke) ≈ Seq.7 di tengah-akhir run -> Kedalaman III terbuka.
func _acting(amount: float) -> void:
	if amount <= 0.0 or p.seq <= 7:
		return
	var before := p.digestion
	p.digestion = clampf(p.digestion + amount, 0.0, 100.0)
	if int(before / 25.0) < int(p.digestion / 25.0) and p.digestion < 100.0:
		_floater(p.pos + Vector2(0, -1.2), "cerna %d%%" % int(p.digestion), AMBER)


func _gain_xp(n: int) -> void:
	p.xp += n
	if p.seq > 7:  # Seq.7 puncak: cerna tak naik lagi
		p.digestion = clampf(p.digestion + n * 0.10, 0.0, 100.0)
	var leveled := false
	while p.xp >= p.xp_next:
		p.xp -= p.xp_next
		p.level += 1
		p.xp_next = int(round(p.xp_next * 1.45))
		leveled = true
	if leveled:
		p.refresh_max(equip)
		p.hp = p.max_hp
		p.sp = p.max_sp
		_sfx_play("level")
		hud.toast("Level %d" % p.level)
		if not autotest:
			level_panel()
	elif p.can_advance() and not autotest:
		advance_panel()


# ---------- Interaksi ----------
func _interact_target() -> Dictionary:
	if world.get("zone", "") == "town":
		for npc in world["npcs"]:
			if p.pos.distance_to(npc["pos"]) < 2.0:
				return {"type": npc["type"], "label": npc["label"]}
		if p.pos.distance_to(world["gate"]) < 2.2:
			return {"type": "dungeon", "label": "MASUK"}
	else:
		if p.pos.distance_to(world["exit"]) < 2.0:
			return {"type": "town", "label": "KELUAR"}
	return {}


func interact() -> void:
	if not started or hud.panel_open:
		return
	var t := _interact_target()
	if t.is_empty():
		return
	match String(t["type"]):
		"camp": camp_panel()
		"shop": shop_panel()
		"apoteker": apoteker_panel()
		"dungeon":
			depth_panel()
		"town":
			_enter_town()
			hud.toast("Perkemahan")


func _pickup_drops() -> void:
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		if p.pos.distance_to(d["pos"]) > 0.85:
			continue
		drops.remove_at(i)
		if d.has("gem"):
			var gem: Dictionary = d["gem"]
			if String(gem["key"]).begins_with("support_"):
				bag.append({"id": randi(), "slot": "support", "name": gem["label"],
					"rarity": "rare", "level": p.level, "stats": {}, "affixes": [],
					"sockets": 0, "gem": gem, "value": 40, "side": ""})
				hud.toast(String(gem["label"]) + " · pasang di Tas")
				_loot_sound("rare")
			else:
				match String(gem["key"]):
					"char":
						_acting(18.0)
						gold += 40
						hud.toast("Characteristic Red Priest · cerna +18%" if p.seq > 7 else "Characteristic Red Priest · Abu +40")
						if p.can_advance() and not autotest:
							advance_panel()
					"mat":
						gold += 12
						p.madness = clampf(p.madness - 12.0, 0.0, 100.0)
						hud.toast("Bahan potion Hunter · madness ↓")
					_:
						bag.append({"id": randi(), "slot": "permata", "name": gem["label"],
							"rarity": "magic", "level": p.level, "stats": {}, "affixes": [],
							"sockets": 0, "gem": gem, "value": 25, "side": ""})
						hud.toast(String(gem["label"]))
		else:
			var it: Dictionary = d["item"]
			bag.append(it)
			_loot_sound(String(it["rarity"]))
			hud.toast("%s · %s" % [it["name"], it["rarity"]])
		_save()


# ---------- Panel ----------
func _close_btn(body: VBoxContainer) -> void:
	var b := hud.panel_button("✕ Tutup")
	b.pressed.connect(func() -> void: hud.close_panel())
	body.add_child(b)


## Mapping-lite: pilih Kedalaman I-III, lalu 1 dari 2 Segel, baru masuk.
func depth_panel() -> void:
	depth_sel = mini(depth_sel, unlocked_depth())
	var body := hud.open_panel("RERUNTUHAN TUDOR")
	var unlocked := unlocked_depth()
	for d in [1, 2, 3]:
		var locked: bool = d > unlocked
		var note := "musuh + loot tier %s" % DEPTH_ROMAN[d]
		if d == 2:
			note = "elite lebih banyak" if not locked else "tumbangkan boss I"
		elif d == 3:
			note = "elite 2 affix · boss pola baru" if not locked else "Seq.7 Pyromaniac"
		var b := hud.panel_button("%s Kedalaman %s · %s" % ["●" if depth_sel == d else "○", DEPTH_ROMAN[d], note])
		b.disabled = locked
		var dd: int = d
		b.pressed.connect(func() -> void:
			depth_sel = dd
			_sfx_play("ui")
			depth_panel())
		body.add_child(b)
	body.add_child(hud.panel_label("Segel — pilih 1:", 15, MINT))
	var ba := hud.panel_button("%s ▲ Segel Api · cultist banyak · support ↑" % ("●" if segel_sel == "api" else "○"))
	ba.pressed.connect(func() -> void:
		segel_sel = "api"
		_sfx_play("ui")
		depth_panel())
	body.add_child(ba)
	var bb := hud.panel_button("%s ⬡ Segel Besi · prajurit tebal · Abu ↑" % ("●" if segel_sel == "besi" else "○"))
	bb.pressed.connect(func() -> void:
		segel_sel = "besi"
		_sfx_play("ui")
		depth_panel())
	body.add_child(bb)
	var go := hud.panel_button("MASUK · %s · Segel %s" % [DEPTH_ROMAN[depth_sel], "Api" if segel_sel == "api" else "Besi"])
	go.pressed.connect(func() -> void:
		hud.close_panel()
		_enter_dungeon(depth_sel, segel_sel))
	body.add_child(go)
	_close_btn(body)


func bag_panel(stash_mode: bool) -> void:
	if not started:
		return
	var body := hud.open_panel(("SIMPANAN %d/%d" % [stash.size(), STASH_CAP]) if stash_mode else "TAS")
	var list: Array = stash if stash_mode else bag
	body.add_child(hud.panel_label("Tap item untuk pasang / jual" + (" / ambil" if stash_mode else " / simpan") + ".", 14, MINT))
	if list.is_empty():
		body.add_child(hud.panel_label("(kosong)"))
	for i in list.size():
		var it: Dictionary = list[i]
		var cur: Dictionary = equip.get(it["slot"], {})
		var delta := Loot.item_power(it) - (Loot.item_power(cur) if not cur.is_empty() else 0)
		var arrow := "▲" if delta > 0 else ("▼" if delta < 0 else "=")
		var tier := int(it.get("tier", 1))
		var b := hud.panel_button("%s %s %s · %s · %+d · Abu %d" % [arrow, it["name"], "›".repeat(tier), it["slot"], delta, int(it["value"])])
		b.add_theme_color_override("font_color", Loot.RARITY_COLORS.get(it["rarity"], CREAM))
		var idx := i
		b.pressed.connect(func() -> void: _item_detail(idx, stash_mode))
		body.add_child(b)
	if not stash_mode:
		var sb := hud.panel_button("Simpanan (%d/%d)" % [stash.size(), STASH_CAP])
		sb.pressed.connect(func() -> void: bag_panel(true))
		body.add_child(sb)
	_close_btn(body)


func _item_detail(idx: int, stash_mode: bool) -> void:
	var list: Array = stash if stash_mode else bag
	if idx < 0 or idx >= list.size():
		bag_panel(stash_mode)
		return
	var it: Dictionary = list[idx]
	var body := hud.open_panel(String(it["name"]))
	body.add_child(hud.panel_label("%s · %s · Lv%d · tier %s" % [it["rarity"], it["slot"], int(it["level"]), DEPTH_ROMAN[clampi(int(it.get("tier", 1)), 1, 3)]], 15,
		Loot.RARITY_COLORS.get(it["rarity"], CREAM)))
	if String(it["slot"]) == "support":
		var k := String(it["gem"]["key"]).trim_prefix("support_")
		body.add_child(hud.panel_label(String(Loot.SUPPORTS[k]["desc"]) + "\nTerpasang: " +
			(String(Loot.SUPPORTS[support]["name"]) if support != "" else "—"), 15, MINT))
		if not stash_mode:
			var sb := hud.panel_button("PAKAI ke TEMBAK")
			sb.pressed.connect(func() -> void:
				support = k
				bag.remove_at(idx)
				hud.toast(String(it["name"]) + " terpasang")
				_save()
				bag_panel(false))
			body.add_child(sb)
	elif String(it["slot"]) == "permata":
		body.add_child(hud.panel_label("Pasang ke item terpasang yang punya socket kosong."))
		if not stash_mode:
			var gb := hud.panel_button("Pasang permata ke socket")
			gb.pressed.connect(func() -> void:
				for slot in equip:
					var eq: Dictionary = equip[slot]
					if not eq.is_empty() and int(eq.get("sockets", 0)) > 0 and (eq.get("gem", {}) as Dictionary).is_empty():
						eq["gem"] = it["gem"]
						bag.remove_at(idx)
						p.refresh_max(equip)
						hud.toast("Permata terpasang")
						_save()
						bag_panel(false)
						return
				hud.toast("Tidak ada socket kosong terpasang"))
			body.add_child(gb)
	else:
		# Banding per stat vs terpasang: ▲ hijau / ▼ merah.
		var cur: Dictionary = equip.get(it["slot"], {})
		var keys := {}
		for k in it.get("stats", {}):
			keys[k] = true
		for k in cur.get("stats", {}):
			keys[k] = true
		for k in keys:
			var nv := int(it.get("stats", {}).get(k, 0))
			var ov := int(cur.get("stats", {}).get(k, 0))
			var arrow := "▲" if nv > ov else ("▼" if nv < ov else "=")
			var col := Color(0.45, 1, 0.55) if nv > ov else (Color(1, 0.45, 0.4) if nv < ov else CREAM)
			body.add_child(hud.panel_label("%s %s %d (terpasang %d)" % [
				arrow, Loot.STAT_NAMES.get(k, k), nv, ov], 15, col))
		if String(it.get("side", "")) != "":
			body.add_child(hud.panel_label("Harga: " + String(it["side"]), 14, Color(1, 0.6, 0.4)))
		if not stash_mode:
			var eb := hud.panel_button("PAKAI")
			eb.pressed.connect(func() -> void:
				var old: Dictionary = equip[it["slot"]]
				equip[it["slot"]] = it
				bag.remove_at(idx)
				if not old.is_empty():
					bag.append(old)
				if String(it["rarity"]) == "unique":
					p.add_madness(8)
					hud.toast("Sealed Artifact · gila +8")
				p.refresh_max(equip)
				_save()
				bag_panel(false))
			body.add_child(eb)
			# Crafting Abu: 2 tombol saja.
			if not (it["affixes"] as Array).is_empty():
				var tb := hud.panel_button("Tempa Ulang 1 affix · Abu 30")
				tb.pressed.connect(func() -> void:
					if gold < 30:
						hud.toast("Abu kurang")
						return
					gold -= 30
					Loot.reroll_affix(it)
					_tone(700.0, 0.12, 0.5)
					_save()
					_item_detail(idx, stash_mode))
				body.add_child(tb)
			if String(it["rarity"]) in ["normal", "magic"]:
				var ub := hud.panel_button("Naikkan Rarity · Abu 60")
				ub.pressed.connect(func() -> void:
					if gold < 60:
						hud.toast("Abu kurang")
						return
					gold -= 60
					Loot.upgrade_rarity(it)
					_loot_sound(String(it["rarity"]))
					_save()
					_item_detail(idx, stash_mode))
				body.add_child(ub)
	if stash_mode:
		var tb2 := hud.panel_button("Ambil ke tas")
		tb2.pressed.connect(func() -> void:
			bag.append(it)
			stash.remove_at(idx)
			_save()
			bag_panel(true))
		body.add_child(tb2)
	else:
		var stb := hud.panel_button("Simpan (%d/%d)" % [stash.size(), STASH_CAP])
		stb.disabled = stash.size() >= STASH_CAP
		stb.pressed.connect(func() -> void:
			if stash.size() >= STASH_CAP:
				hud.toast("Simpanan penuh %d/%d" % [stash.size(), STASH_CAP])
				return
			stash.append(it)
			bag.remove_at(idx)
			_save()
			bag_panel(false))
		body.add_child(stb)
		var sell := hud.panel_button("LEBUR · +Abu %d" % int(it["value"]))
		sell.pressed.connect(func() -> void:
			gold += int(it["value"])
			bag.remove_at(idx)
			_tone(500.0, 0.1, 0.4)
			_save()
			bag_panel(false))
		body.add_child(sell)
	var back := hud.panel_button("Kembali")
	back.pressed.connect(func() -> void: bag_panel(stash_mode))
	body.add_child(back)


func char_panel() -> void:
	if not started:
		return
	var st := p.compute_stats(equip)
	var body := hud.open_panel("RED PRIEST · %s · Seq.%d · Lv%d" % [p.seq_name(), p.seq, p.level])
	body.add_child(hud.panel_label("Cerna %d%% · Gila %d%% · ♥ %d/%d · Spirituality %d/%d" % [
		int(p.digestion), int(p.madness), int(p.hp), int(p.max_hp), int(p.sp), int(p.max_sp)]))
	body.add_child(hud.panel_label("Damage %d · Crit %d%% · Armor %d · Resist %d%% · Haste %d%%" % [
		int(st["dmg"]), int(st["crit"]), int(st["armor"]), int(st["resist"]), int(st["haste"])]))
	if p.seq == 9:
		body.add_child(hud.panel_label("Provoke terkunci Seq.8 · Api terkunci Seq.7", 14, AMBER))
	elif p.seq == 8:
		body.add_child(hud.panel_label("Api terkunci Seq.7 Pyromaniac", 14, AMBER))
	body.add_child(hud.panel_label("Kedalaman terbuka: %s · boss tumbang %d" % [DEPTH_ROMAN[unlocked_depth()], boss_kills], 14, MINT))
	body.add_child(hud.panel_label("Support TEMBAK: " +
		(String(Loot.SUPPORTS[support]["name"]) if support != "" else "— (drop elite)"), 14, MINT))
	body.add_child(hud.panel_label("Gaya Hunter (pilih 1):", 14, MINT))
	var k1 := hud.panel_button(("● " if keystone == "dekat" else "○ ") + "Pemburu Dekat — senapan dekat +55%, jauh -30%")
	k1.pressed.connect(func() -> void:
		keystone = "dekat"
		_save()
		char_panel())
	body.add_child(k1)
	var k2 := hud.panel_button(("● " if keystone == "sabar" else "○ ") + "Jebakan Sabar — trap lebih besar + awet")
	k2.pressed.connect(func() -> void:
		keystone = "sabar"
		_save()
		char_panel())
	body.add_child(k2)
	for slot in Loot.SLOTS:
		var it: Dictionary = equip[slot]
		body.add_child(hud.panel_label("%s: %s" % [slot, String(it["name"]) if not it.is_empty() else "—"]))
	if p.can_advance():
		var ab := hud.panel_button("Naik Sequence")
		ab.pressed.connect(func() -> void: advance_panel())
		body.add_child(ab)
	_close_btn(body)


func camp_panel() -> void:
	var body := hud.open_panel("PERKEMAHAN PEMBURU")
	body.add_child(hud.panel_label("Seq.%d %s · cerna %d%% · gila %d%%" % [
		p.seq, p.seq_name(), int(p.digestion), int(p.madness)]))
	var heal := hud.panel_button("♥ Pulih + flask penuh + gila turun")
	heal.pressed.connect(func() -> void:
		p.hp = p.max_hp
		p.sp = p.max_sp
		p.madness = clampf(p.madness - 35.0, 0.0, 100.0)
		potions = 3
		hud.toast("Pulih")
		_save()
		hud.close_panel())
	body.add_child(heal)
	var sb := hud.panel_button("Simpanan (%d/%d) · aman saat tumbang" % [stash.size(), STASH_CAP])
	sb.pressed.connect(func() -> void: bag_panel(true))
	body.add_child(sb)
	var db := hud.panel_button("Kedalaman %s · Segel %s · gerbang timur" % [DEPTH_ROMAN[depth_sel], segel_sel])
	db.pressed.connect(func() -> void: depth_panel())
	body.add_child(db)
	_close_btn(body)


func apoteker_panel() -> void:
	var body := hud.open_panel("APOTEKER")
	body.add_child(hud.panel_label("Abu %d · Flask %d/3 · gila %d%%" % [gold, potions, int(p.madness)]))
	var buy := hud.panel_button("Isi Flask penuh · Abu 25")
	buy.pressed.connect(func() -> void:
		if gold < 25:
			hud.toast("Abu kurang")
			return
		gold -= 25
		potions = 3
		_save()
		apoteker_panel())
	body.add_child(buy)
	var calm := hud.panel_button("Penenang · Abu 15 · gila -40%")
	calm.pressed.connect(func() -> void:
		if gold < 15:
			hud.toast("Abu kurang")
			return
		gold -= 15
		p.madness = clampf(p.madness - 40.0, 0.0, 100.0)
		_save()
		apoteker_panel())
	body.add_child(calm)
	_close_btn(body)


func shop_panel() -> void:
	if shop_stock.is_empty():
		shop_stock = [Loot.roll_item(p.level, "", depth_sel), Loot.roll_item(p.level, "", depth_sel), Loot.roll_item(p.level + 1, "", depth_sel)]
	var body := hud.open_panel("PENJUAL BAHAN BEYONDER")
	body.add_child(hud.panel_label("Abu %d" % gold))
	for i in shop_stock.size():
		var it: Dictionary = shop_stock[i]
		var b := hud.panel_button("%s · %s · Abu %d\n%s" % [it["name"], it["rarity"], int(it["value"]), Loot.stat_text(it)])
		b.add_theme_color_override("font_color", Loot.RARITY_COLORS.get(it["rarity"], CREAM))
		var idx := i
		b.pressed.connect(func() -> void:
			if gold < int(it["value"]):
				hud.toast("Abu kurang")
				return
			gold -= int(it["value"])
			bag.append(it)
			shop_stock.remove_at(idx)
			_save()
			shop_panel())
		body.add_child(b)
	_close_btn(body)


func level_panel() -> void:
	var opts := [
		["kuat", "Latihan Hunter", "+6 Damage"], ["nyawa", "Fisik Hunter", "+35 Nyawa"],
		["kritis", "Hunter Senses", "+6% Crit"], ["cepat", "Provokasi", "+10% Haste"],
		["baja", "Baja Tudor", "+8 Armor"],
	]
	opts.shuffle()
	var body := hud.open_panel("LEVEL %d — pilih 1" % p.level)
	for i in 3:
		var o: Array = opts[i]
		var b := hud.panel_button("%s\n%s" % [o[1], o[2]])
		var key := String(o[0])
		b.pressed.connect(func() -> void:
			p.passives[key] = int(p.passives.get(key, 0)) + 1
			p.refresh_max(equip)
			_save()
			hud.close_panel()
			if p.can_advance():
				advance_panel())
		body.add_child(b)


func advance_panel() -> void:
	if not p.can_advance():
		return
	var next_name := "PROVOKER" if p.seq == 9 else "PYROMANIAC"
	var gain := "Provoke terbuka · +crit" if p.seq == 9 else "Fire Raven + Fire Wall terbuka · +damage"
	var body := hud.open_panel("SEQUENCE %d · %s" % [p.seq - 1, next_name])
	body.add_child(hud.panel_label("Cerna penuh.\n%s · gila reset" % gain))
	var yes := hud.panel_button("Naik Sequence")
	yes.pressed.connect(func() -> void:
		if p.advance():
			p.refresh_max(equip)
			p.hp = p.max_hp
			p.sp = p.max_sp
			hud.toast("Seq.%d %s%s" % [p.seq, p.seq_name(), " · Kedalaman III terbuka!" if p.seq == 7 else ""])
			_sfx_play("level")
			_save()
		hud.close_panel())
	body.add_child(yes)
	var no := hud.panel_button("Nanti")
	no.pressed.connect(func() -> void: hud.close_panel())
	body.add_child(no)


# ---------- Save ----------
func _save() -> void:
	if autotest or screenshot_mode:
		return
	SaveGame.save_data({
		"gold": gold, "potions": potions, "kills": kills,
		"level": p.level, "xp": p.xp, "xp_next": p.xp_next, "seq": p.seq,
		"digestion": p.digestion, "madness": p.madness, "passives": p.passives,
		"equip": equip, "bag": bag, "stash": stash,
		"keystone": keystone, "support": support,
		"depth_sel": depth_sel, "segel_sel": segel_sel,
		"boss_kills": boss_kills, "deaths": deaths,
	})


func _load() -> void:
	var d := SaveGame.load_data()
	if d.is_empty():
		return
	gold = maxi(0, int(d.get("gold", 40)))
	potions = clampi(int(d.get("potions", 3)), 0, 3)
	kills = int(d.get("kills", 0))
	p.level = maxi(1, int(d.get("level", 1)))
	p.xp = maxi(0, int(d.get("xp", 0)))
	p.xp_next = maxi(10, int(d.get("xp_next", 60)))
	p.seq = clampi(int(d.get("seq", 9)), 7, 9)
	p.digestion = clampf(float(d.get("digestion", 0.0)), 0.0, 100.0)
	p.madness = clampf(float(d.get("madness", 0.0)), 0.0, 100.0)
	p.passives = d.get("passives", {})
	var eq: Dictionary = d.get("equip", {})
	for slot in Loot.SLOTS:
		if eq.has(slot) and eq[slot] is Dictionary and not (eq[slot] as Dictionary).is_empty():
			equip[slot] = eq[slot]
	bag = _valid_items(d.get("bag", []))
	stash = _valid_items(d.get("stash", []))
	keystone = String(d.get("keystone", ""))
	if keystone not in ["", "dekat", "sabar"]:
		keystone = ""
	support = String(d.get("support", ""))
	if not Loot.SUPPORTS.has(support):
		support = ""
	depth_sel = clampi(int(d.get("depth_sel", 1)), 1, 3)
	segel_sel = String(d.get("segel_sel", "besi"))
	if segel_sel not in ["api", "besi"]:
		segel_sel = "besi"
	boss_kills = maxi(0, int(d.get("boss_kills", 0)))
	deaths = maxi(0, int(d.get("deaths", 0)))
	depth_sel = mini(depth_sel, unlocked_depth())
	if stash.size() > STASH_CAP:
		stash = stash.slice(0, STASH_CAP)


func _valid_items(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for it in raw:
			if it is Dictionary and it.has("name") and it.has("slot") and it.has("rarity"):
				out.append(it)
	return out


# ---------- Loop ----------
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match (event as InputEventKey).keycode:
			KEY_SPACE, KEY_J: attack()
			KEY_1: use_skill(1)
			KEY_2: use_skill(2)
			KEY_3: use_skill(3)
			KEY_4: use_skill(4)
			KEY_R: use_potion()
			KEY_E: interact()
			KEY_I: bag_panel(false)
			KEY_C: char_panel()
			KEY_ESCAPE, KEY_P: pause_panel()
			KEY_ENTER:
				if not started:
					start_game()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var landscape := get_viewport_rect().size.y <= get_viewport_rect().size.x
	if started and not hud.panel_open and landscape:
		_update(delta)
	_ui_t += delta
	if _ui_t >= 0.08:
		_ui_t = 0.0
		hud.update_stats("PERKEMAHAN" if world.get("zone", "") == "town" else "RERUNTUHAN TUDOR", gold, p, potions)
		var foe_dots: Array = []
		var loot_dots: Array = []
		if p.vision > 0.0:
			for e in enemies:
				if not e.dead and p.pos.distance_to(e.pos) < 10.0:
					foe_dots.append(e.pos)
		for d in drops:
			if d.has("item") and String(d["item"]["rarity"]) in ["rare", "unique"]:
				loot_dots.append(d["pos"])
		hud.minimap.refresh(world, p.pos, explored, foe_dots, loot_dots)
		var t := _interact_target()
		hud.set_interact(String(t.get("label", "")) if started else "")
		if not started:
			queue_redraw()  # camp di balik title: api berkedip 12fps saja
	if (started and not hud.panel_open and landscape) or _dirty > 0:
		_dirty = maxi(0, _dirty - 1)
		queue_redraw()
	if _bench and started:
		p.hp = p.max_hp  # bench: jangan mati (zona berubah, musuh hilang)
		p.invuln = 1.0
		_bench_frames += 1
		if _bench_frames >= 600:
			var ms := float(Time.get_ticks_msec() - _bench_t0)
			print("BENCH frames=600 total_ms=%d avg_frame_ms=%.2f fps=%.1f enemies=%d particles=%d" % [
				int(ms), ms / 600.0, 600000.0 / maxf(ms, 1.0), enemies.size(), particles.size()])
			get_tree().quit(0)


func _update(delta: float) -> void:
	time += delta
	if hitstop > 0.0:
		hitstop -= delta
		return
	shake = maxf(0.0, shake - delta)
	p.atk_cd = maxf(0.0, p.atk_cd - delta)
	p.invuln = maxf(0.0, p.invuln - delta)
	p.anim = maxf(0.0, p.anim - delta)
	for n in p.cds:
		p.cds[n] = maxf(0.0, float(p.cds[n]) - delta)
	p.sp = clampf(p.sp + delta * 4.5, 0.0, p.max_sp)
	p.hp = clampf(p.hp + delta * 0.7, 0.0, p.max_hp)
	p.vision = maxf(0.0, p.vision - delta)
	var in_town: bool = world.get("zone", "") == "town"
	# Madness nyata: turun pelan di dungeon, cepat di perkemahan.
	p.madness = clampf(p.madness - delta * (3.0 if in_town else 0.12), 0.0, 100.0)
	if not in_town and p.madness >= 50.0 and randf() < delta * 0.35:
		_floater(p.pos + Vector2(randf_range(-1.5, 1.5), -1.2),
			["bisikan…", "mereka melihatmu", "berburu…"][randi() % 3], Color(0.79, 0.6, 1.0))
		_tone(90.0, 0.35, 0.25, 60.0)
	if not in_town and p.madness >= 70.0 and randf() < delta * 0.22 and phantoms.size() < 3:
		phantoms.append({"pos": p.pos + Vector2(randf_range(-4, 4), randf_range(-4, 4)), "t": 0.0})
	if p.madness >= 85.0 and randf() < delta * 0.5 and _damage_player(6.0, true):
		return
	for i in range(phantoms.size() - 1, -1, -1):
		phantoms[i]["t"] = float(phantoms[i]["t"]) + delta
		if float(phantoms[i]["t"]) > 2.4:
			phantoms.remove_at(i)
	_reveal(6.5 if p.vision > 0.0 else 4.6)
	flow_t -= delta
	if flow_t <= 0.0 and not in_town:
		flow_t = 0.35
		flow = DungeonGen.flow_field(world, p.pos)
	# Hold-to-fire: tahan TEMBAK / Space.
	if hud.attack_held or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_J):
		attack()
	# Gerak: analog kiri saja + WASD. Magnitude analog = kecepatan (pelan = mengendap).
	var input_vec := hud.analog
	var keys := Vector2(
		(1.0 if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) else 0.0)
		- (1.0 if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) else 0.0),
		(1.0 if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) else 0.0)
		- (1.0 if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) else 0.0))
	if keys != Vector2.ZERO:
		input_vec = keys.normalized()
	_player_moving = false
	if input_vec.length() > 0.12:
		var mag := clampf((input_vec.length() - 0.12) / 0.88, 0.0, 1.0)
		var wdir := Vector2(input_vec.x / 64.0 + input_vec.y / 32.0,
			input_vec.y / 32.0 - input_vec.x / 64.0).normalized()
		var st := p.compute_stats(equip)
		var speed := 3.4 * (1.0 + float(st["speed"]) / 100.0)
		p.face = wdir
		var before := p.pos
		p.pos = _move_entity(p.pos, wdir * speed * delta * mag)
		var moved := before.distance_to(p.pos)
		_player_moving = moved > 0.001
		_walk_phase += moved * 3.4  # langkah mengikuti jarak, bukan jam dinding
	_update_enemies(delta)
	_update_projectiles(delta)
	_update_zones(delta)
	_pickup_drops()
	for i in range(particles.size() - 1, -1, -1):
		var pt: Dictionary = particles[i]
		pt["t"] = float(pt["t"]) + delta
		pt["pos"] = (pt["pos"] as Vector2) + (pt["vel"] as Vector2) * delta
		if float(pt["t"]) > float(pt["life"]):
			particles.remove_at(i)
	for i in range(floaters.size() - 1, -1, -1):
		floaters[i]["t"] = float(floaters[i]["t"]) + delta
		if float(floaters[i]["t"]) > 0.9:
			floaters.remove_at(i)


func _path_dir(e: Enemy) -> Vector2:
	# Turuni flow field BFS menuju pemain (mengelilingi dinding).
	var cur := Vector2i(int(floor(e.pos.x)), int(floor(e.pos.y)))
	var best := int(flow.get(cur, 9999))
	var target := Vector2.ZERO
	for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
			Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		var nxt: Vector2i = cur + dir
		var d := int(flow.get(nxt, 9999))
		if d < best and not _solid(nxt.x + 0.5, nxt.y + 0.5):
			best = d
			target = Vector2(nxt.x + 0.5, nxt.y + 0.5)
	if target == Vector2.ZERO:
		return (p.pos - e.pos).normalized()
	return (target - e.pos).normalized()


func _track_enemy_walk(e: Enemy, before: Vector2) -> void:
	var moved := before.distance_to(e.pos)
	e.moving = moved > 0.001
	e.walk_phase += moved * 3.2


func _update_enemies(delta: float) -> void:
	var boss_ref: Enemy = null
	for e in enemies:
		if world.get("zone", "") == "town":
			return  # pemain tumbang di tengah loop: enemies sudah dibersihkan
		if e.dead:
			continue
		e.moving = false
		e.swing_t = maxf(0.0, e.swing_t - delta)
		var pos_before: Vector2 = e.pos
		e.flash = maxf(0.0, e.flash - delta)
		e.cd -= delta
		e.weak = maxf(0.0, e.weak - delta)
		e.provoked = maxf(0.0, e.provoked - delta)
		e.anim += delta
		e.stunned = maxf(0.0, e.stunned - delta)
		if e.boss:
			boss_ref = e
			_update_boss(e, delta)
		var dist := p.pos.distance_to(e.pos)
		var sees := dist < 7.0 and _los(e.pos, p.pos)
		if sees or dist < 1.6 or e.provoked > 0.0:
			e.alerted = true
		if not e.alerted or e.stunned > 0.0:
			continue
		# Affix perilaku terbaca.
		e.special2_cd -= delta
		if e.has_affix("Membara") and e.special2_cd <= 0.0 and dist < 7.0:
			e.special2_cd = 3.0
			telegraphs.append({"pos": p.pos, "r": 1.5, "t": 0.0, "dur": 0.85, "dmg": 16.0})
		if e.has_affix("Pemanggil") and e.special2_cd <= 0.0 and dist < 8.0:
			e.special2_cd = 8.0
			var minions := 0
			for m in enemies:
				if not m.dead and not m.elite:
					minions += 1
			if minions < 14:
				for i in 2:
					var mn := Enemy.spawn(e.pos + Vector2(randf_range(-1, 1), randf_range(-1, 1)), false, p.level, run_depth, run_segel)
					mn.alerted = true
					enemies.append(mn)
				_floater(e.pos + Vector2(0, -1.2), "+2", AMBER)
		var dir: Vector2 = (p.pos - e.pos).normalized() if sees else _path_dir(e)
		e.face = dir
		# Separation: jangan menumpuk jadi satu blob.
		var sep := Vector2.ZERO
		for o in enemies:
			if o != e and not o.dead:
				var od: float = e.pos.distance_to(o.pos)
				if od > 0.01 and od < 0.85:
					sep += (e.pos - o.pos).normalized() * (0.85 - od)
		if e.charge_windup > 0.0:
			# Telegraph jalur: boss diam, arah terkunci, pemain bisa menghindar.
			e.charge_windup -= delta
			e.face = e.charge_dir
			if e.charge_windup <= 0.0:
				e.charge_t = 0.55
				e.swing_t = 0.4
			continue
		if e.charge_t > 0.0:
			e.charge_t -= delta
			e.pos = _move_entity(e.pos, e.charge_dir * 6.5 * delta)
			_track_enemy_walk(e, pos_before)
			if dist < 0.95 and e.cd <= 0.0:
				e.swing_t = 0.3
				_damage_player(e.dmg * 1.4)
				e.cd = 1.2
			continue
		var spd: float = e.speed * (0.75 if e.weak > 0.0 else 1.0)
		if e.ranged:
			if dist > 5.0 or not sees:
				e.pos = _move_entity(e.pos, (dir + sep * 1.6).normalized() * spd * delta)
			elif dist < 3.2:
				e.pos = _move_entity(e.pos, (-dir + sep * 1.6).normalized() * spd * delta)
			if sees and dist < 6.2 and e.cd <= 0.0:
				e.cd = 1.8
				e.swing_t = 0.35
				projectiles.append({"pos": e.pos, "vel": (p.pos - e.pos).normalized() * 6.0,
					"mult": 0.0, "friendly": false, "fire": true, "t": 0.0, "dmg": e.dmg})
		else:
			if dist > 0.85 or not sees:
				e.pos = _move_entity(e.pos, (dir + sep * 1.6).normalized() * spd * delta)
			elif e.cd <= 0.0:
				e.cd = 0.95
				e.swing_t = 0.28
				_damage_player(e.dmg)
		_track_enemy_walk(e, pos_before)
	if boss_ref != null and p.pos.distance_to(boss_ref.pos) < 9.5:
		hud.set_boss(boss_ref.hp / boss_ref.max_hp, true, boss_ref.stagger / 100.0)
	elif not boss_dead:
		hud.set_boss(0.0, false)


func _update_boss(e: Enemy, delta: float) -> void:
	var frac := e.hp / e.max_hp
	if frac < 0.5 and not boss_flask_given:
		boss_flask_given = true
		if potions < 3:
			potions += 1
		_floater(p.pos + Vector2(0, -1.1), "Flask +1", Color(1, 0.6, 0.72))
	if e.stunned > 0.0:
		return
	e.stagger = maxf(0.0, e.stagger - delta * 2.5)
	e.phase = 1 if frac > 0.66 else (2 if frac > 0.33 else 3)
	if e.phase == 3:
		e.speed = 1.75
		e.dmg = 30.0
	e.special_cd -= delta
	if e.special_cd > 0.0 or p.pos.distance_to(e.pos) > 9.0:
		return
	e.special_cd = 4.5 if e.phase < 3 else 3.2
	if e.phase == 2 and not e.summoned:
		e.summoned = true
		for i in (3 if e.depth >= 2 else 2):
			enemies.append(Enemy.spawn(e.pos + Vector2(randf_range(-1.5, 1.5), randf_range(-1.5, 1.5)), false, p.level, run_depth, run_segel))
		hud.toast("Boss memanggil prajurit Tudor!")
	elif e.phase == 3:
		telegraphs.append({"pos": p.pos, "r": 2.2, "t": 0.0, "dur": 1.0, "dmg": 26.0 * (1.0 + (e.depth - 1) * 0.2)})
		if e.depth >= 3:
			telegraphs.append({"pos": p.pos + Vector2(2.2, 0), "r": 1.8, "t": 0.0, "dur": 1.25, "dmg": 24.0})
			telegraphs.append({"pos": p.pos + Vector2(-2.2, 0), "r": 1.8, "t": 0.0, "dur": 1.25, "dmg": 24.0})
		hud.toast("Aura perang — menghindar!")
	else:
		e.charge_dir = (p.pos - e.pos).normalized()
		e.charge_windup = 0.5  # telegraph jalur dulu, baru menerjang
		_floater(e.pos + Vector2(0, -1.4), "!", Color(1, 0.4, 0.35))


func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["t"] = float(pr["t"]) + delta
		pr["pos"] = (pr["pos"] as Vector2) + (pr["vel"] as Vector2) * delta
		if pr["fire"] and pr["friendly"] and particles.size() < 260:
			# Jejak bara Fire Raven (Seq.7).
			particles.append({"pos": pr["pos"], "vel": Vector2(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4)),
				"t": 0.0, "life": randf_range(0.2, 0.4), "color": Color(1, 0.55, 0.2)})
		var pos: Vector2 = pr["pos"]
		var remove := float(pr["t"]) > 1.4 or _solid(pos.x, pos.y)
		if not remove and pr["friendly"]:
			for e in enemies:
				if not e.dead and e.has_affix("Perisai") and pos.distance_to(e.pos) < 1.9 \
						and p.pos.distance_to(e.pos) > 2.1 and not pr["fire"]:
					_burst(pos, Color(0.6, 0.85, 1.0), 6)
					_floater(e.pos + Vector2(0, -1.0), "PERISAI", Color(0.6, 0.85, 1.0))
					remove = true
					break
			if remove:
				projectiles.remove_at(i)
				continue
			for e in enemies:
				if not e.dead and pos.distance_to(e.pos) < (0.95 if e.boss else 0.55):
					_hurt_enemy(e, float(pr["mult"]), bool(pr["fire"]))
					if pr["fire"]:
						_burst(pos, Color(1, 0.6, 0.24), 26)
						for e2 in enemies:
							if e2 != e and not e2.dead and pos.distance_to(e2.pos) < 1.4:
								_hurt_enemy(e2, float(pr["mult"]) * 0.5, true)
					remove = true
					break
		elif not remove and not pr["friendly"]:
			if pos.distance_to(p.pos) < 0.5:
				if _damage_player(float(pr["dmg"])):
					return
				remove = true
		if remove:
			projectiles.remove_at(i)


func _update_zones(delta: float) -> void:
	for i in range(traps.size() - 1, -1, -1):
		traps[i]["t"] = float(traps[i]["t"]) + delta
		var triggered := false
		for e in enemies:
			if not e.dead and (traps[i]["pos"] as Vector2).distance_to(e.pos) < float(traps[i].get("r", 0.75)):
				_hurt_enemy(e, 1.6)
				_add_stagger(e, 42.0)
				_acting(2.0)  # Hunter: jebakan kena = acting
				e.cd = maxf(e.cd, 1.2)
				_sfx_play("trap")
				_floater(e.pos + Vector2(0, -1.0), "TRAP", Color(0.85, 0.79, 0.66))
				triggered = true
				break
		if triggered or float(traps[i]["t"]) > float(traps[i].get("life", 20.0)):
			traps.remove_at(i)
	for i in range(fires.size() - 1, -1, -1):
		fires[i]["t"] = float(fires[i]["t"]) + delta
		for e in enemies:
			if not e.dead and (fires[i]["pos"] as Vector2).distance_to(e.pos) < 0.85:
				e.hp -= 26.0 * delta * (0.7 if e.boss and not e.stagger_broken else 1.0)
				e.flash = 0.08
				if e.hp <= 0.0:
					_kill_enemy(e)
		if float(fires[i]["t"]) > 3.0:
			fires.remove_at(i)
	for i in range(telegraphs.size() - 1, -1, -1):
		telegraphs[i]["t"] = float(telegraphs[i]["t"]) + delta
		if float(telegraphs[i]["t"]) >= float(telegraphs[i]["dur"]):
			if p.pos.distance_to(telegraphs[i]["pos"]) < float(telegraphs[i]["r"]):
				if _damage_player(float(telegraphs[i]["dmg"])):
					return  # telegraphs dibersihkan _die; jangan remove_at lagi
			_burst(telegraphs[i]["pos"], Color(1, 0.45, 0.35), 30)
			shake = maxf(shake, 0.2)
			telegraphs.remove_at(i)


func _burst(pos: Vector2, color: Color, n: int) -> void:
	for i in n:
		if particles.size() >= 260:  # cap: kerumunan tak menumpuk partikel tanpa batas
			particles.pop_front()
		particles.append({"pos": pos, "vel": Vector2(randf_range(-2, 2), randf_range(-2, 2)),
			"t": 0.0, "life": randf_range(0.25, 0.6), "color": color})


func _floater(pos: Vector2, text: String, color: Color) -> void:
	if floaters.size() >= 24:
		floaters.pop_front()
	floaters.append({"pos": pos, "text": text, "color": color, "t": 0.0})


# ---------- Render isometrik prosedural ----------
func _iso(v: Vector2) -> Vector2:
	return Vector2((v.x - v.y) * TW / 2.0, (v.x + v.y) * TH / 2.0)


func _screen(v: Vector2) -> Vector2:
	var center := get_viewport_rect().size / 2.0
	return center + _iso(v) - _iso(p.pos) + Vector2(0, 30) + _shake_off


func _diamond(center: Vector2, color: Color, scale_: float = 1.0) -> void:
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -TH / 2 * scale_), center + Vector2(TW / 2 * scale_, 0),
		center + Vector2(0, TH / 2 * scale_), center + Vector2(-TW / 2 * scale_, 0)]), color)


func _hash2(x: int, y: int) -> float:
	var v := sin(float(x * 127 + y * 311)) * 43758.5453
	return v - floor(v)


func _draw() -> void:
	_shake_off = Vector2(randf_range(-4, 4), randf_range(-3, 3)) if shake > 0.0 else Vector2.ZERO
	var vp := get_viewport_rect().size
	var in_town: bool = world.get("zone", "") == "town"
	# Palet: perkemahan hangat cokelat-amber, reruntuhan dingin biru-abu.
	var bg: Color = Color(0.16, 0.10, 0.07) if in_town else [Color(0.05, 0.06, 0.09), Color(0.07, 0.05, 0.11), Color(0.10, 0.04, 0.06)][run_depth - 1]
	draw_rect(Rect2(Vector2.ZERO, vp), bg)
	if world.is_empty():
		return
	var walls: Dictionary = world["walls"]
	# Lantai
	for x in int(world["w"]):
		for y in int(world["h"]):
			if walls.has(Vector2i(x, y)):
				continue
			var c := _screen(Vector2(x + 0.5, y + 0.5))
			if c.x < -90 or c.y < -90 or c.x > vp.x + 90 or c.y > vp.y + 90:
				continue
			var checker := float((x + y) % 2)
			var base: Color
			if in_town:
				base = Color(0.36, 0.27, 0.18).lerp(Color(0.31, 0.23, 0.15), checker).lightened((_hash2(x * 3, y * 7) - 0.5) * 0.06)
			else:
				var floors: Array = [[Color(0.20, 0.23, 0.29), Color(0.17, 0.20, 0.26)],
					[Color(0.22, 0.19, 0.31), Color(0.18, 0.16, 0.27)],
					[Color(0.27, 0.18, 0.20), Color(0.22, 0.15, 0.18)]][run_depth - 1]
				base = (floors[0] as Color).lerp(floors[1], checker).lightened((_hash2(x * 3, y * 7) - 0.5) * 0.07)
			# Ubin sedikit lebih kecil: celah bg jadi garis nat (hemat 1 draw/ubin).
			_diamond(c, base, 0.965)
			var h := _hash2(x, y)
			if h > 0.82:
				draw_line(c + Vector2(-10, 2), c + Vector2(2, -3), Color(0, 0, 0, 0.35), 1.5)
				draw_line(c + Vector2(2, -3), c + Vector2(12, 3), Color(0, 0, 0, 0.35), 1.5)
			elif in_town and h < 0.10:
				draw_circle(c + Vector2(6, 2), 3.0, Color(0.42, 0.48, 0.28, 0.8))
	# Zona lantai: telegraph, trap, api.
	# Telegraph = elips iso jujur radius dunia (rx 45.25r, ry 22.6r dari proyeksi
	# TW/TH) + isian dalam yang membesar = sisa waktu; tepi berdenyut di 0,25 dtk akhir.
	for tg in telegraphs:
		var c := _screen(tg["pos"])
		var frac := clampf(float(tg["t"]) / float(tg["dur"]), 0.0, 1.0)
		var rx := float(tg["r"]) * 45.25
		var ry := float(tg["r"]) * 22.63
		_ellipse(c, rx, ry, Color(1, 0.3, 0.25, 0.13))
		_ellipse(c, rx * frac, ry * frac, Color(1, 0.32, 0.24, 0.30))
		var urgent := float(tg["dur"]) - float(tg["t"]) < 0.25
		var edge_a := 0.95 if urgent and int(time * 14.0) % 2 == 0 else 0.8
		_ellipse_arc(c, rx, ry, Color(1, 0.42, 0.35, edge_a), 3.5 if urgent else 2.5)
	# Jalur charge boss saat windup: pita merah arah terkunci.
	for e in enemies:
		if e.boss and e.charge_windup > 0.0 and not e.dead:
			var a := _screen(e.pos)
			var tip := _screen(e.pos + e.charge_dir * 3.6)
			var perp := (tip - a).normalized().orthogonal() * 26.0
			draw_colored_polygon(PackedVector2Array([a + perp, tip + perp, tip - perp, a - perp]),
				Color(1, 0.3, 0.24, 0.20))
			draw_line(a, tip, Color(1, 0.42, 0.35, 0.85), 3.0)
	for tr in traps:
		var c := _screen(tr["pos"])
		_diamond(c, Color(0.16, 0.14, 0.12, 0.9), 0.55)
		for k in range(-2, 3):
			draw_line(c + Vector2(k * 7.0, 4), c + Vector2(k * 7.0, -8), Color(0.85, 0.82, 0.74), 2.5)
	for f in fires:
		# Fire Wall (Seq.7 saja): tanah hangus + lidah api berlapis + bara naik.
		var c := _screen(f["pos"])
		var fade := clampf(1.0 - float(f["t"]) / 3.0, 0.25, 1.0)
		_ellipse(c + Vector2(0, 4), 34.0, 15.0, Color(0.08, 0.04, 0.03, 0.55 * fade))
		_ellipse(c + Vector2(0, 2), 28.0, 12.0, Color(1, 0.42, 0.14, 0.35 * fade))
		for k in range(-2, 3):
			var fx := float(k) * 11.0
			var fh := 34.0 + sin(time * 13.0 + c.x * 0.05 + float(k) * 1.7) * 9.0 - absf(float(k)) * 5.0
			var sway := sin(time * 9.0 + float(k) * 2.3) * 4.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(fx - 8, 2),
				c + Vector2(fx + sway, -fh), c + Vector2(fx + 8, 2)]),
				Color(1, 0.48, 0.16, 0.75 * fade))
			draw_colored_polygon(PackedVector2Array([c + Vector2(fx - 4, 0),
				c + Vector2(fx + sway * 0.6, -fh * 0.62), c + Vector2(fx + 4, 0)]),
				Color(1, 0.80, 0.38, 0.9 * fade))
		for k in 3:
			var ey := fmod(time * 34.0 + float(k) * 17.0 + c.x, 44.0)
			draw_circle(c + Vector2(sin(time * 5.0 + k * 2.1) * 12.0, -6.0 - ey),
				2.2, Color(1, 0.62, 0.25, (1.0 - ey / 44.0) * fade))
	# Depth-sort iso: dinding prisma + decor + gerbang + loot + entitas + phantom.
	var ents: Array = []
	for t in world.get("wall_list", []):
		var c := _screen(Vector2(t.x + 0.5, t.y + 0.5))
		if c.x < -110 or c.y < -130 or c.x > vp.x + 110 or c.y > vp.y + 110:
			continue
		ents.append({"depth": float(t.x + t.y), "kind": "wall", "tile": t})
	for d in world["decor"]:
		ents.append({"depth": d["pos"].x + d["pos"].y, "kind": "decor", "d": d})
	if in_town:
		ents.append({"depth": world["gate"].x + world["gate"].y, "kind": "gate",
			"pos": world["gate"], "label": "MASUK " + DEPTH_ROMAN[depth_sel], "color": AMBER})
		for npc in world["npcs"]:
			ents.append({"depth": npc["pos"].x + npc["pos"].y, "kind": "npc", "d": npc})
	else:
		ents.append({"depth": world["exit"].x + world["exit"].y, "kind": "gate",
			"pos": world["exit"], "label": "KELUAR", "color": MINT})
	for d in drops:
		ents.append({"depth": d["pos"].x + d["pos"].y, "kind": "drop", "d": d})
	for e in enemies:
		if e.dead:
			continue
		# Fog: musuh di balik dinding tidak terlihat, kecuali Senses / sangat dekat.
		var dist := p.pos.distance_to(e.pos)
		if not in_town and p.vision <= 0.0 and dist > 2.6 and not _los(p.pos, e.pos):
			continue
		ents.append({"depth": e.pos.x + e.pos.y, "kind": "enemy", "e": e})
	for ph in phantoms:
		ents.append({"depth": ph["pos"].x + ph["pos"].y, "kind": "phantom", "d": ph})
	ents.append({"depth": p.pos.x + p.pos.y, "kind": "player"})
	ents.sort_custom(func(a, b): return a["depth"] < b["depth"])
	for ent in ents:
		match String(ent["kind"]):
			"wall": _draw_wall(ent["tile"], in_town)
			"decor": _draw_decor(ent["d"]["pos"], String(ent["d"]["t"]))
			"gate": _draw_gate(ent["pos"], String(ent["label"]), ent["color"])
			"npc": _draw_npc(ent["d"]["pos"], String(ent["d"]["label"]))
			"drop": _draw_drop(ent["d"])
			"enemy": _draw_enemy(ent["e"])
			"phantom": _draw_phantom(ent["d"])
			"player": _draw_player()
	# Hunter Senses: garis jejak ke musuh terdekat.
	if p.vision > 0.0:
		var pc := _screen(p.pos) + Vector2(0, -40)
		for e in enemies:
			if not e.dead and p.pos.distance_to(e.pos) < 9.0:
				draw_line(pc, _screen(e.pos) + Vector2(0, -40), Color(1, 0.91, 0.69, 0.28), 1.5)
	for pr in projectiles:
		var c := _screen(pr["pos"]) + Vector2(0, -26)
		if pr["fire"] and pr["friendly"]:
			# Fire Raven (Seq.7): gagak api bersayap mengepak, bukan bola polos.
			var sd := _iso(pr["vel"]).normalized()
			var perp := sd.orthogonal()
			var flap := sin(time * 26.0) * 9.0
			draw_circle(c, 13.0, Color(1, 0.45, 0.14, 0.30))
			for sx in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([c + sd * 4.0,
					c + perp * sx * 20.0 - sd * 6.0 + Vector2(0, -flap),
					c - sd * 10.0 + perp * sx * 5.0]), Color(0.85, 0.30, 0.10, 0.92))
			draw_colored_polygon(PackedVector2Array([c + sd * 15.0, c + perp * 5.0 - sd * 6.0,
				c - sd * 14.0, c - perp * 5.0 - sd * 6.0]), Color(1, 0.55, 0.18))
			draw_circle(c + sd * 9.0, 2.0, Color(1, 0.92, 0.55))
		elif pr["fire"]:
			draw_circle(c, 8.0, Color(1, 0.5, 0.16, 0.55))
			draw_circle(c, 4.5, Color(1, 0.78, 0.35))
		else:
			var v: Vector2 = pr["vel"]
			var sd := _iso(v).normalized()
			draw_line(c - sd * 12.0, c, Color(1, 0.91, 0.69, 0.75), 2.5)
			draw_circle(c, 3.0, Color(1, 0.95, 0.8))
	for pt in particles:
		draw_circle(_screen(pt["pos"]) + Vector2(0, -24), 3.0,
			Color(pt["color"], 1.0 - float(pt["t"]) / float(pt["life"])))
	for fl in floaters:
		var c := _screen(fl["pos"]) + Vector2(0, -78 - float(fl["t"]) * 36.0)
		draw_string(_font, c, String(fl["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 17,
			Color(fl["color"], 1.0 - float(fl["t"]) / 0.9))
	# Vignette madness: tepi ungu berdenyut saat gila tinggi.
	if p.madness >= 45.0 and started:
		var a := clampf((p.madness - 45.0) / 55.0, 0.0, 1.0) * (0.16 + 0.07 * sin(time * 3.2))
		var col := Color(0.35, 0.12, 0.55, a)
		draw_rect(Rect2(0, 0, vp.x, 46), col)
		draw_rect(Rect2(0, vp.y - 46, vp.x, 46), col)
		draw_rect(Rect2(0, 0, 46, vp.y), col)
		draw_rect(Rect2(vp.x - 46, 0, 46, vp.y), col)


func _draw_wall(t: Vector2i, in_town: bool) -> void:
	# Prisma iso: atap diamond + muka kiri/kanan beda terang.
	var c := _screen(Vector2(t.x + 0.5, t.y + 0.5))
	var hgt := 34.0 if not in_town else 22.0
	var top := c + Vector2(0, -hgt)
	var left := c + Vector2(-32, 0)
	var right := c + Vector2(32, 0)
	var bottom := c + Vector2(0, 16)
	var face_l := Color(0.30, 0.24, 0.18) if in_town else Color(0.23, 0.27, 0.35)
	var face_r := Color(0.22, 0.17, 0.12) if in_town else Color(0.16, 0.19, 0.26)
	var roof := Color(0.45, 0.34, 0.22) if in_town else Color(0.38, 0.44, 0.54)
	draw_colored_polygon(PackedVector2Array([left + Vector2(0, -hgt), bottom + Vector2(0, -hgt), bottom, left]), face_l)
	draw_colored_polygon(PackedVector2Array([bottom + Vector2(0, -hgt), right + Vector2(0, -hgt), right, bottom]), face_r)
	_diamond(top, roof)
	# garis bata + emblem besi hitam Tudor sesekali
	draw_line(left + Vector2(4, -hgt * 0.55), bottom + Vector2(-2, -hgt * 0.55), Color(0, 0, 0, 0.25), 1.5)
	draw_line(bottom + Vector2(2, -hgt * 0.55), right + Vector2(-4, -hgt * 0.55), Color(0, 0, 0, 0.25), 1.5)
	draw_polyline(PackedVector2Array([left + Vector2(0, -hgt), top + Vector2(0, -16), right + Vector2(0, -hgt)]),
		Color(1, 1, 1, 0.16), 1.5)
	if _hash2(t.x * 5, t.y * 3) > 0.86:
		# Balok silang Tudor di muka dinding.
		draw_line(left + Vector2(6, -hgt + 4), bottom + Vector2(-4, -4), Color(0.16, 0.11, 0.07, 0.55), 3.0)
		draw_line(left + Vector2(6, -4), bottom + Vector2(-4, -hgt + 4), Color(0.16, 0.11, 0.07, 0.55), 3.0)
	elif not in_town and _hash2(t.x, t.y) < 0.08:
		draw_circle(c + Vector2(-8, -hgt * 0.3), 4.0, Color(0.30, 0.42, 0.28, 0.7))
	if not in_town and _hash2(t.x, t.y) > 0.93:
		draw_circle(c + Vector2(0, -hgt * 0.62), 5.0, Color(0.08, 0.08, 0.10))
		draw_arc(c + Vector2(0, -hgt * 0.62), 5.0, 0, TAU, 16, Color(0.65, 0.55, 0.35), 1.5)


func _draw_drop(d: Dictionary) -> void:
	var c := _screen(d["pos"]) + Vector2(0, sin(time * 4.0 + d["pos"].x) * 3.0)
	var col := MINT
	var label := ""
	var beam := false
	if d.has("item"):
		var rar := String(d["item"]["rarity"])
		col = Loot.RARITY_COLORS.get(rar, CREAM)
		beam = rar in ["rare", "unique"]
		label = rar.to_upper() if beam else ""
	else:
		beam = true
		label = "SUPPORT" if String(d["gem"]["key"]).begins_with("support_") else ""
	if beam:
		# Beam cahaya rarity: terlihat dari jauh tanpa membaca label.
		var pulse := 0.55 + 0.3 * sin(time * 5.0)
		draw_line(c + Vector2(0, -118), c, Color(col, 0.20 * pulse), 13.0)
		draw_line(c + Vector2(0, -118), c, Color(col, 0.75 * pulse), 3.5)
		draw_arc(c + Vector2(0, 6), 17.0, 0, TAU, 28, Color(col, 0.8), 2.5)
	draw_circle(c, 12.0, Color(col, 0.28))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(7, 0),
		c + Vector2(0, 9), c + Vector2(-7, 0)]), col)
	if label != "":
		draw_string(_font, c + Vector2(0, -126), label, HORIZONTAL_ALIGNMENT_CENTER, -1, 12, col)


func _draw_phantom(ph: Dictionary) -> void:
	var c := _screen(ph["pos"])
	var a := 0.4 * (1.0 - float(ph["t"]) / 2.4)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-14, 0), c + Vector2(-9, -44),
		c + Vector2(9, -44), c + Vector2(14, 0)]), Color(0.45, 0.3, 0.7, a))
	draw_circle(c + Vector2(0, -54), 11.0, Color(0.6, 0.45, 0.9, a))
	draw_circle(c + Vector2(-4, -55), 2.0, Color(1, 0.4, 0.5, a + 0.2))
	draw_circle(c + Vector2(4, -55), 2.0, Color(1, 0.4, 0.5, a + 0.2))


func _draw_decor(pos: Vector2, kind: String) -> void:
	var c := _screen(pos)
	draw_circle(c + Vector2(0, 3), 15.0, Color(0, 0, 0, 0.30))
	match kind:
		"fire":
			for k in 5:
				var a := float(k) / 5.0 * TAU
				draw_circle(c + Vector2(cos(a) * 13.0, sin(a) * 6.0), 4.5, Color(0.35, 0.30, 0.27))
			draw_line(c + Vector2(-9, 2), c + Vector2(9, -3), Color(0.30, 0.20, 0.12), 5.0)
			draw_line(c + Vector2(9, 2), c + Vector2(-9, -3), Color(0.36, 0.24, 0.14), 5.0)
			var fl := sin(time * 9.0 + pos.x) * 3.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 0), c + Vector2(fl, -30), c + Vector2(10, 0)]),
				Color(1, 0.55, 0.18, 0.85))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(fl * 0.6, -19), c + Vector2(5, 0)]),
				Color(1, 0.85, 0.45, 0.95))
			draw_circle(c + Vector2(0, -12), 42.0, Color(1, 0.65, 0.3, 0.08))
		"tent":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-30, 2), c + Vector2(0, -46), c + Vector2(30, 2)]),
				Color(0.48, 0.36, 0.24))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -46), c + Vector2(30, 2), c + Vector2(8, 2)]),
				Color(0.38, 0.28, 0.18))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 2), c + Vector2(0, -26), c + Vector2(8, 2)]),
				Color(0.16, 0.11, 0.08))
			draw_line(c + Vector2(0, -46), c + Vector2(0, -56), Color(0.3, 0.22, 0.14), 3.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -56), c + Vector2(14, -51), c + Vector2(0, -46)]),
				Color(0.65, 0.22, 0.16))
		"banner":
			draw_line(c, c + Vector2(0, -58), Color(0.32, 0.24, 0.16), 4.0)
			draw_circle(c + Vector2(0, -60), 4.0, AMBER)
			var sway := sin(time * 2.2 + pos.x) * 3.0
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -58), c + Vector2(22 + sway, -54),
				c + Vector2(20 + sway, -28), c + Vector2(0, -32)]), Color(0.52, 0.18, 0.16))
			draw_circle(c + Vector2(10 + sway * 0.6, -43), 5.0, Color(0.10, 0.10, 0.12))
		"altar":
			draw_rect(Rect2(c + Vector2(-22, -16), Vector2(44, 16)), Color(0.34, 0.38, 0.46))
			draw_rect(Rect2(c + Vector2(-26, -22), Vector2(52, 8)), Color(0.44, 0.50, 0.60))
			draw_line(c + Vector2(0, -22), c + Vector2(0, -44), Color(0.55, 0.48, 0.34), 3.0)
			draw_circle(c + Vector2(0, -50), 6.0, Color(1, 0.72, 0.35, 0.9))
			draw_circle(c + Vector2(0, -50), 16.0, Color(1, 0.72, 0.35, 0.14))
		"bone":
			draw_line(c + Vector2(-12, 0), c + Vector2(10, -7), Color(0.86, 0.83, 0.75), 4.0)
			draw_circle(c + Vector2(-13, 0), 4.0, Color(0.86, 0.83, 0.75))
			draw_circle(c + Vector2(11, -7), 4.0, Color(0.86, 0.83, 0.75))
			draw_circle(c + Vector2(4, 3), 6.0, Color(0.80, 0.77, 0.70))
		"grass":
			for i in 4:
				draw_line(c + Vector2(i * 6 - 9, 0), c + Vector2(i * 6 - 13, -15), Color(0.40, 0.52, 0.30), 2.5)
		"rubble":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-16, 2), c + Vector2(-6, -12),
				c + Vector2(6, -8), c + Vector2(16, 2)]), Color(0.36, 0.40, 0.48))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 2), c + Vector2(4, -16),
				c + Vector2(14, 2)]), Color(0.30, 0.34, 0.42))
		_:
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 2), c + Vector2(-7, -13),
				c + Vector2(8, -10), c + Vector2(13, 2)]), Color(0.40, 0.38, 0.36))


func _draw_gate(pos: Vector2, label: String, color: Color) -> void:
	var c := _screen(pos)
	draw_circle(c, 34.0 + sin(time * 3.0) * 3.0, Color(color, 0.14))
	# Tiang gerbang + lintel, bukan lingkaran emoji.
	for sx in [-26.0, 26.0]:
		draw_rect(Rect2(c + Vector2(sx - 4, -62), Vector2(8, 62)), Color(0.30, 0.24, 0.18))
		draw_circle(c + Vector2(sx, -66), 6.0, color)
	draw_rect(Rect2(c + Vector2(-32, -64), Vector2(64, 7)), Color(0.36, 0.28, 0.20))
	draw_arc(c + Vector2(0, 4), 27.0, 0, TAU, 36, Color(color, 0.85), 3.0)
	draw_string(_font, c + Vector2(0, -76), label, HORIZONTAL_ALIGNMENT_CENTER, -1, 17, color)


func _draw_npc(pos: Vector2, label: String) -> void:
	var c := _screen(pos)
	var robe := Color(0.45, 0.36, 0.26)
	if label.begins_with("Penjual"):
		robe = Color(0.30, 0.42, 0.40)
	elif label.begins_with("Apoteker"):
		robe = Color(0.42, 0.30, 0.48)
	draw_circle(c + Vector2(0, 3), 16.0, Color(0, 0, 0, 0.35))
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-14, 0), c + Vector2(-10, -42), c + Vector2(10, -42), c + Vector2(14, 0)]), robe)
	draw_rect(Rect2(c + Vector2(-10, -30), Vector2(20, 5)), Color(0.22, 0.16, 0.11))
	draw_circle(c + Vector2(0, -52), 11.0, Color(0.92, 0.76, 0.62))
	draw_arc(c + Vector2(0, -54), 12.0, PI, TAU, 18, Color(0.28, 0.20, 0.14), 6.0)
	draw_string(_font, c + Vector2(0, -72), label, HORIZONTAL_ALIGNMENT_CENTER, -1, 13, CREAM)


func _draw_player() -> void:
	var c := _screen(p.pos)
	var moving := _player_moving
	var bob := -absf(sin(_walk_phase)) * 2.6 if moving else sin(time * 2.0) * 0.8
	var step := sin(_walk_phase) * 7.0 if moving else 0.0
	var lean := _iso(p.face).normalized().x * 2.5 if moving else 0.0
	var coat := sin(_walk_phase) * 3.0 if moving else sin(time * 2.0) * 1.0
	draw_circle(c + Vector2(0, -26), 72.0, Color(1, 0.72, 0.35, 0.10))
	draw_circle(c + Vector2(0, 4), 19.0, Color(0, 0, 0, 0.45))
	draw_arc(c + Vector2(0, 4), 19.0, 0, TAU, 32, Color(AMBER, 0.65), 2.0)
	var blink := p.invuln > 0.0 and int(time * 16.0) % 2 == 0
	var alpha := 0.45 if blink else 1.0
	# Kaki melangkah + mantel Hunter.
	draw_line(c + Vector2(-6, -14), c + Vector2(-7 + step, 1), Color(0.16, 0.13, 0.12, alpha), 6.0)
	draw_line(c + Vector2(6, -14), c + Vector2(7 - step, 1), Color(0.16, 0.13, 0.12, alpha), 6.0)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-17 - coat, -6 + bob), c + Vector2(-12 + lean, -48 + bob),
		c + Vector2(12 + lean, -48 + bob), c + Vector2(17 - coat, -6 + bob)]), Color(0.23, 0.17, 0.24, alpha))
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-12, -48 + bob), c + Vector2(0, -40 + bob), c + Vector2(12, -48 + bob),
		c + Vector2(9, -20 + bob), c + Vector2(-9, -20 + bob)]), Color(0.30, 0.22, 0.30, alpha))
	draw_rect(Rect2(c + Vector2(-11, -50 + bob), Vector2(22, 8)), Color(0.68, 0.22, 0.16, alpha))
	draw_circle(c + Vector2(0, -60 + bob), 12.0, Color(0.94, 0.78, 0.64, alpha))
	# Topi pemburu: brim lebar + mahkota.
	_ellipse(c + Vector2(0, -68 + bob), 19.0, 6.0, Color(0.20, 0.15, 0.11, alpha))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -68 + bob), c + Vector2(-9, -80 + bob),
		c + Vector2(9, -80 + bob), c + Vector2(11, -68 + bob)]), Color(0.26, 0.19, 0.13, alpha))
	draw_rect(Rect2(c + Vector2(-11, -71 + bob), Vector2(22, 4)), Color(0.68, 0.22, 0.16, alpha))
	# Senapan dengan recoil saat menembak.
	var fdir := _iso(p.face).normalized()
	var recoil := p.anim * 26.0
	var hand := c + Vector2(fdir.x * 13.0, -38.0 + bob + fdir.y * 6.0) - fdir * recoil
	draw_line(hand - fdir * 8.0, hand + fdir * 34.0, Color(0.35, 0.24, 0.15), 6.0)
	draw_line(hand + fdir * 16.0, hand + fdir * 38.0, Color(0.14, 0.13, 0.14), 4.0)
	if p.anim > 0.12:
		var mz := hand + fdir * 42.0
		draw_colored_polygon(PackedVector2Array([mz, mz + fdir * 16.0 + Vector2(0, -6),
			mz + fdir * 22.0, mz + fdir * 16.0 + Vector2(0, 6)]), Color(1, 0.82, 0.40, 0.95))
	# Lentera berayun di tangan kiri.
	var swing := sin(time * 3.4) * 4.0
	var lp := c + Vector2(-20 + swing * 0.4, -24 + bob + absf(swing) * 0.3)
	draw_line(c + Vector2(-12, -40 + bob), lp + Vector2(0, -8), Color(0.3, 0.24, 0.16), 3.0)
	draw_rect(Rect2(lp + Vector2(-6, -8), Vector2(12, 15)), Color(0.22, 0.17, 0.12))
	draw_circle(lp, 4.5, Color(1, 0.80, 0.42))
	draw_circle(lp, 13.0, Color(1, 0.72, 0.35, 0.18))
	if p.seq <= 7:
		for k in 3:
			var ea := time * 2.4 + float(k) * TAU / 3.0
			draw_circle(lp + Vector2(cos(ea) * 12.0, -8.0 - fmod(time * 14.0 + k * 7.0, 18.0)),
				2.0, Color(1, 0.55, 0.2, 0.8))
	if p.shield > 0.0:
		draw_arc(c + Vector2(0, -36), 36.0, 0, TAU, 36, Color(AMBER, 0.7), 3.0)
	if p.vision > 0.0:
		draw_arc(c + Vector2(0, -36), 48.0, 0, TAU, 40, Color(1, 0.91, 0.69, 0.5), 2.0)


func _ellipse_arc(center: Vector2, rx: float, ry: float, color: Color, width: float = 2.5) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		var a := float(i) / 40.0 * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, color, width)


func _ellipse(center: Vector2, rx: float, ry: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := float(i) / 24.0 * TAU
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)


func _draw_enemy(e: Enemy) -> void:
	var c := _screen(e.pos)
	var s := 1.8 if e.boss else (1.3 if e.elite else 1.0)
	var fdir := _iso(e.face).normalized() if e.face != Vector2.ZERO else Vector2(-1, 0)
	var side := 1.0 if fdir.x >= 0.0 else -1.0
	# Jalan = bob dari jarak nyata; diam = napas pelan. Serang = lunge ke arah hadap.
	var bob := -absf(sin(e.walk_phase)) * 2.4 * s if e.moving else sin(time * 2.0 + e.anim) * 0.8 * s
	if e.charge_windup > 0.0:
		bob += sin(time * 30.0) * 1.2  # boss bergetar menahan terjangan
	var swing := sin(clampf(e.swing_t / 0.3, 0.0, 1.0) * PI)
	draw_circle(c + Vector2(0, 4), 17.0 * s, Color(0, 0, 0, 0.42))
	c += fdir * swing * (10.0 if e.boss else 7.0)
	var flash := e.flash > 0.0
	var col := Color.WHITE if flash else e.color
	var dark := col.darkened(0.35)
	if swing > 0.15:
		# Busur ayunan senjata/cakar di depan badan.
		var arc_c := c + Vector2(fdir.x * 20.0 * s, -34.0 * s + bob)
		draw_arc(arc_c, 17.0 * s, -0.9 if side > 0 else PI - 0.9, 0.9 if side > 0 else PI + 0.9,
			14, Color(1, 0.92, 0.78, 0.55 * swing), 3.0)
	if e.has_affix("Perisai"):
		draw_arc(c + Vector2(0, -30 * s), 44.0 * s, 0, TAU, 36, Color(0.6, 0.85, 1.0, 0.55), 3.0)
		draw_circle(c + Vector2(0, -30 * s), 44.0 * s, Color(0.6, 0.85, 1.0, 0.07))
	match e.kind:
		"monster":
			# Bungkuk, lengan panjang bercakar, mata merah.
			draw_colored_polygon(PackedVector2Array([c + Vector2(-16 * s, bob), c + Vector2(-13 * s, -34 * s + bob),
				c + Vector2(10 * s, -44 * s + bob), c + Vector2(17 * s, bob)]), col)
			for sx in [-1.0, 1.0]:
				draw_line(c + Vector2(sx * 13 * s, -30 * s + bob), c + Vector2(sx * 22 * s, -4 + bob), dark, 6.0 * s)
				for k in 3:
					draw_line(c + Vector2(sx * 22 * s, -4 + bob),
						c + Vector2(sx * (26 + k * 3) * s, 2 + k * 2), Color(0.88, 0.85, 0.76), 2.0)
			draw_circle(c + Vector2(side * 6 * s, -48 * s + bob), 10.0 * s, dark)
			draw_circle(c + Vector2(side * 3 * s, -50 * s + bob), 2.2, Color(1, 0.3, 0.25))
			draw_circle(c + Vector2(side * 9 * s, -50 * s + bob), 2.2, Color(1, 0.3, 0.25))
			for k in 4:
				draw_line(c + Vector2((-9 + k * 6) * s, -42 * s + bob),
					c + Vector2((-11 + k * 6) * s, -54 * s + bob), dark, 3.5)
		"cultist":
			# Hood runcing + tongkat.
			draw_colored_polygon(PackedVector2Array([c + Vector2(-15 * s, bob), c + Vector2(-10 * s, -44 * s + bob),
				c + Vector2(10 * s, -44 * s + bob), c + Vector2(15 * s, bob)]), col)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-11 * s, -44 * s + bob),
				c + Vector2(0, -72 * s + bob), c + Vector2(11 * s, -44 * s + bob)]), dark)
			draw_circle(c + Vector2(0, -50 * s + bob), 7.5 * s, Color(0.10, 0.07, 0.09) if not flash else Color.WHITE)
			draw_circle(c + Vector2(-3 * s, -51 * s + bob), 1.8, Color(1, 0.62, 0.3))
			draw_circle(c + Vector2(3 * s, -51 * s + bob), 1.8, Color(1, 0.62, 0.3))
			draw_line(c + Vector2(side * 15 * s, 0), c + Vector2(side * 17 * s, -58 * s + bob),
				Color(0.32, 0.23, 0.15), 4.0)
			draw_circle(c + Vector2(side * 17 * s, -62 * s + bob), 5.0, Color(1, 0.55, 0.22, 0.9))
		"penjaga":
			# Perisai besar di depan + helm kubah.
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13 * s, bob), c + Vector2(-10 * s, -42 * s + bob),
				c + Vector2(10 * s, -42 * s + bob), c + Vector2(13 * s, bob)]), col)
			draw_circle(c + Vector2(0, -52 * s + bob), 10.5 * s, Color(0.80, 0.68, 0.56) if not flash else Color.WHITE)
			draw_arc(c + Vector2(0, -54 * s + bob), 11.5 * s, PI, TAU, 18, Color(0.55, 0.60, 0.68), 7.0 * s)
			var sh := c + Vector2(side * 15 * s, -26 * s + bob)
			draw_colored_polygon(PackedVector2Array([sh + Vector2(-11 * s, -20 * s), sh + Vector2(11 * s, -20 * s),
				sh + Vector2(9 * s, 12 * s), sh + Vector2(0, 22 * s), sh + Vector2(-9 * s, 12 * s)]),
				Color(0.48, 0.54, 0.64) if not flash else Color.WHITE)
			draw_circle(sh, 4.5 * s, Color(0.72, 0.58, 0.34))
		"boss":
			# Zirah penuh, plume, pedang besar + perisai lambang.
			var aura := Color(1, 0.45, 0.3, 0.10 + 0.05 * sin(time * 3.0)) if e.phase == 3 else Color(0.6, 0.5, 0.9, 0.07)
			draw_circle(c + Vector2(0, -36), 52.0, aura)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -52 + bob), c + Vector2(16, -52 + bob),
				c + Vector2(24, 2), c + Vector2(-24, 2)]), Color(0.30, 0.10, 0.12))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-20, bob), c + Vector2(-15, -52 + bob),
				c + Vector2(15, -52 + bob), c + Vector2(20, bob)]), col)
			draw_rect(Rect2(c + Vector2(-15, -52 + bob), Vector2(30, 12)), Color(0.58, 0.62, 0.70))
			draw_rect(Rect2(c + Vector2(-15, -34 + bob), Vector2(30, 6)), Color(0.72, 0.58, 0.34))
			draw_circle(c + Vector2(0, -64 + bob), 13.0, Color(0.62, 0.66, 0.74))
			draw_rect(Rect2(c + Vector2(-3, -64 + bob), Vector2(6, 14)), Color(0.30, 0.32, 0.38))
			draw_circle(c + Vector2(-5, -66 + bob), 2.2, Color(1, 0.45, 0.3))
			draw_circle(c + Vector2(5, -66 + bob), 2.2, Color(1, 0.45, 0.3))
			for k in range(-2, 3):
				draw_line(c + Vector2(k * 5, -76 + bob), c + Vector2(k * 7, -94 + bob),
					Color(0.68, 0.22, 0.16), 4.5)
			var hand := c + Vector2(side * 20, -40 + bob)
			draw_line(hand, hand + Vector2(side * 30, -34), Color(0.78, 0.82, 0.88), 6.0)
			draw_line(hand + Vector2(side * 4, -8), hand + Vector2(side * 4, 8), Color(0.72, 0.58, 0.34), 4.0)
			var sh2 := c + Vector2(-side * 22, -28 + bob)
			draw_colored_polygon(PackedVector2Array([sh2 + Vector2(-13, -22), sh2 + Vector2(13, -22),
				sh2 + Vector2(10, 14), sh2 + Vector2(0, 26), sh2 + Vector2(-10, 14)]), Color(0.40, 0.44, 0.54))
			draw_circle(sh2, 6.0, Color(0.10, 0.10, 0.12))
			if e.stunned > 0.0:
				draw_string(_font, c + Vector2(0, -108), "BERLUTUT", HORIZONTAL_ALIGNMENT_CENTER, -1, 15, MINT)
		_:  # prajurit: helm runcing + tombak
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13 * s, bob), c + Vector2(-10 * s, -42 * s + bob),
				c + Vector2(10 * s, -42 * s + bob), c + Vector2(13 * s, bob)]), col)
			draw_rect(Rect2(c + Vector2(-10 * s, -44 * s + bob), Vector2(20 * s, 9 * s)), Color(0.52, 0.56, 0.64))
			draw_circle(c + Vector2(0, -52 * s + bob), 10.0 * s, Color(0.78, 0.70, 0.60) if not flash else Color.WHITE)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-11 * s, -56 * s + bob),
				c + Vector2(0, -76 * s + bob), c + Vector2(11 * s, -56 * s + bob)]), Color(0.58, 0.62, 0.70))
			draw_line(c + Vector2(side * 16 * s, 2), c + Vector2(side * 19 * s, -66 * s + bob),
				Color(0.36, 0.27, 0.17), 4.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(side * 15 * s, -64 * s + bob),
				c + Vector2(side * 19 * s, -80 * s + bob), c + Vector2(side * 23 * s, -64 * s + bob)]),
				Color(0.80, 0.84, 0.90))
	if e.elite and not e.boss:
		draw_arc(c + Vector2(0, -30 * s), 30.0 * s, 0, TAU, 32, Color(AMBER, 0.45), 2.5)
	if p.vision > 0.0 and not e.boss:
		draw_circle(c + Vector2(0, -88.0 * s), 3.0, Color(1, 0.45, 0.4, 0.9))
	var w := 96.0 if e.boss else 44.0
	var bar_y := c.y - (118.0 if e.boss else 84.0 * s)
	if e.boss or e.elite or e.hp < e.max_hp:
		draw_rect(Rect2(c.x - w / 2, bar_y, w, 5), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(c.x - w / 2, bar_y, w * clampf(e.hp / e.max_hp, 0.0, 1.0), 5),
			AMBER if e.elite else Color(1, 0.42, 0.37))
	if e.boss:
		draw_rect(Rect2(c.x - w / 2, bar_y + 6, w, 4), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(c.x - w / 2, bar_y + 6, w * clampf(e.stagger / 100.0, 0.0, 1.0), 4), MINT)
	if e.elite and not e.boss:
		var affix_label := String(Enemy.AFFIX_ICON.get(e.affix, "")) + " " + e.affix
		if e.affix2 != "":
			affix_label += " · " + String(Enemy.AFFIX_ICON.get(e.affix2, "")) + " " + e.affix2
		draw_string(_font, c + Vector2(0, bar_y - 6), affix_label,
			HORIZONTAL_ALIGNMENT_CENTER, -1, 13, Color(1, 0.89, 0.43))


# ---------- Autotest headless ----------
func _run_autotest() -> void:
	var fails: Array[String] = []
	var check := func(cond: bool, label: String) -> void:
		print(("AUTOTEST OK  " if cond else "AUTOTEST FAIL ") + label)
		if not cond:
			fails.append(label)
	start_game()
	p.seq = 9
	p.sp = p.max_sp
	check.call(not use_skill(4), "api terkunci di Seq.9 Hunter")
	check.call(not use_skill(3), "Provoke terkunci di Seq.9")
	check.call(use_skill(1), "Hunter Trap bisa di Seq.9")
	check.call(use_skill(2), "Hunter Senses bisa di Seq.9")
	_enter_dungeon()
	var boss: Enemy = null
	var elite_count := 0
	for e in enemies:
		if e.boss:
			boss = e
		elif e.elite:
			elite_count += 1
	check.call(enemies.size() >= 10, "dungeon spawn musuh (%d)" % enemies.size())
	check.call(boss != null, "boss Roh Ksatria Tudor ada")
	check.call(elite_count >= 1, "elite ada (%d)" % elite_count)
	# Konektivitas: BFS dari spawn ke boss.
	var seen := {}
	var queue: Array[Vector2i] = [Vector2i(int(p.pos.x), int(p.pos.y))]
	seen[queue[0]] = true
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt: Vector2i = cur + d
			if not seen.has(nxt) and not _solid(nxt.x + 0.5, nxt.y + 0.5):
				seen[nxt] = true
				queue.append(nxt)
	check.call(seen.has(Vector2i(int(world["boss"].x), int(world["boss"].y))), "boss terjangkau dari spawn (BFS)")
	p.seq = 8
	p.sp = p.max_sp
	p.cds[3] = 0.0
	check.call(use_skill(3), "Provoke terbuka di Seq.8")
	check.call(not use_skill(4), "api MASIH terkunci di Seq.8 Provoker")
	p.seq = 7
	p.sp = p.max_sp
	p.cds[4] = 0.0
	var proj_before := projectiles.size()
	check.call(use_skill(4) and projectiles.size() > proj_before, "Fire Raven terbuka di Seq.7 Pyromaniac")
	check.call(fires.size() == 3, "Fire Wall 3 titik")
	_hurt_enemy(boss, 9999.0)
	check.call(boss.dead and boss_dead, "boss bisa mati")
	var has_unique := false
	for d in drops:
		if d.has("item") and String(d["item"]["rarity"]) == "unique":
			has_unique = true
	check.call(has_unique, "boss drop Sealed Artifact (unique)")
	var rarities_ok := true
	for i in 300:
		var it := Loot.roll_item(3)
		if not Loot.RARITY_COLORS.has(it["rarity"]):
			rarities_ok = false
		if it["rarity"] == "normal" and not (it["affixes"] as Array).is_empty():
			rarities_ok = false
		if it["rarity"] == "unique" and (it["affixes"] as Array).size() != 4:
			rarities_ok = false
	check.call(rarities_ok, "loot 300 roll: rarity/affix valid")
	# --- Siklus 2: LOS, pathfinding, flask, stagger, pause/reset, hold, analog ---
	_enter_dungeon()
	p.seq = 9
	p.pos = world["spawn"]
	var boss2: Enemy = null
	var elite2: Enemy = null
	for e in enemies:
		if e.boss:
			boss2 = e
		elif e.elite and elite2 == null:
			elite2 = e
	check.call(not _los(p.pos, boss2.pos), "LOS: boss di balik dinding tidak terlihat")
	check.call(flow.has(Vector2i(int(boss2.pos.x), int(boss2.pos.y))), "flow field BFS mencapai boss")
	# Musuh alerted di balik dinding bergerak mengikuti path (jarak flow turun).
	var walker: Enemy = null
	for e in enemies:
		if not e.boss and not _los(p.pos, e.pos) and p.pos.distance_to(e.pos) < 9.0:
			walker = e
			break
	if walker != null:
		walker.alerted = true
		var d0 := int(flow.get(Vector2i(int(walker.pos.x), int(walker.pos.y)), 999))
		for i in 90:
			_update_enemies(1.0 / 30.0)
		var d1 := int(flow.get(Vector2i(int(walker.pos.x), int(walker.pos.y)), 999))
		check.call(d1 < d0, "AI pathfinding mengelilingi dinding (%d->%d)" % [d0, d1])
	else:
		check.call(true, "AI pathfinding (skip: tak ada musuh balik dinding dekat)")
	potions = 1
	flask_kills = 0
	_kill_enemy(elite2)
	check.call(potions == 2, "flask +1 dari elite kill")
	_add_stagger(boss2, 60.0)
	traps.append({"pos": boss2.pos, "t": 0.0, "r": 0.75, "life": 20.0})
	_update_zones(0.016)
	check.call(boss2.stunned > 0.0, "boss stagger penuh (Provoke/trap) -> berlutut")
	pause_panel()
	check.call(hud.panel_open, "panel pause terbuka")
	hud.close_panel()
	_enter_dungeon()
	check.call(not boss_dead and enemies.any(func(e): return e.boss and not e.dead),
		"reset run: boss hidup lagi")
	# Hold-to-fire + analog magnitude.
	p.pos = Vector2(world["rooms"][0]["cx"], world["rooms"][0]["cy"])
	hitstop = 0.0
	hud.attack_held = true
	p.atk_cd = 0.0
	var proj0 := projectiles.size()
	_update(0.016)
	hud.attack_held = false
	check.call(projectiles.size() > proj0, "hold-to-fire menembak")
	hitstop = 0.0
	hud.analog = Vector2(0.35, 0)
	var start_pos := p.pos
	_update(0.1)
	var slow := p.pos.distance_to(start_pos)
	p.pos = start_pos
	hud.analog = Vector2(1, 0)
	_update(0.1)
	var fast := p.pos.distance_to(start_pos)
	hud.analog = Vector2.ZERO
	check.call(fast > slow * 1.8, "analog magnitude: pelan %.2f vs penuh %.2f" % [slow, fast])
	check.call(Enemy.ELITE_AFFIXES.size() == 6, "elite 1 affix perilaku (pool 6)")
	# --- Siklus 3 playthrough: camp -> Kedalaman I Segel Besi -> boss -> KELUAR -> run 2 ---
	p.seq = 9
	p.level = 1
	p.xp = 0
	p.xp_next = 60
	p.digestion = 0.0
	boss_kills = 0
	deaths = 0
	gold = 200
	stash = [Loot.roll_item(2, "rare", 1)]
	bag = []
	_enter_town()
	check.call(world["zone"] == "town" and unlocked_depth() == 1, "camp: hanya Kedalaman I terbuka awal")
	depth_panel()
	check.call(hud.panel_open, "gerbang: panel Kedalaman+Segel terbuka")
	hud.close_panel()
	_enter_dungeon(1, "besi")
	var boss3: Enemy = null
	for e in enemies:
		if e.boss:
			boss3 = e
	check.call(run_depth == 1 and run_segel == "besi" and boss3 != null and boss3.max_hp == 950.0,
		"run1 Kedalaman I Segel Besi, boss 950 HP")
	var foes := enemies.duplicate()
	for e in foes:
		if not e.boss and not e.dead:
			_kill_enemy(e)
	check.call(p.digestion > 35.0, "pacing: bersihkan dungeon cerna naik (%.0f%%)" % p.digestion)
	_hurt_enemy(boss3, 9999.0)
	check.call(boss_dead and boss_kills == 1 and unlocked_depth() == 2,
		"boss I tumbang -> Kedalaman II terbuka")
	p.pos = world["exit"]
	interact()
	check.call(world["zone"] == "town", "KELUAR -> perkemahan")
	_enter_dungeon(2, "api")
	var boss4: Enemy = null
	for e in enemies:
		if e.boss:
			boss4 = e
	check.call(run_depth == 2 and run_segel == "api" and boss4.max_hp > 950.0,
		"run2 Kedalaman II Segel Api, boss lebih tebal (%.0f HP)" % boss4.max_hp)
	check.call(not use_skill(4), "run2 Seq.9: api tetap terkunci (kanon)")
	# Death penalty ringan + simpanan aman.
	gold = 200
	var stash_before := stash.size()
	p.hp = 1.0
	p.invuln = 0.0
	p.shield = 0.0
	_damage_player(9999.0)
	check.call(world["zone"] == "town" and gold == 180 and stash.size() == stash_before and deaths == 1,
		"tumbang: -10%% Abu (200->180), simpanan aman, bangun di camp")
	check.call(hud.panel_open, "layar TUMBANG tampil")
	hud.close_panel()
	check.call(STASH_CAP == 12, "simpanan maks 12 slot")
	# Pacing digestion: 1 run penuh ~650 XP + acting elite/boss/trap/provoke = cerna penuh.
	p.seq = 9
	p.digestion = 0.0
	_gain_xp(650)
	_acting(4.0 * 3 + 15.0 + 8.0)
	check.call(p.digestion >= 99.0, "pacing cerna Seq.9 penuh dalam ~1 run (%.0f%%)" % p.digestion)
	# Seq.7 membuka Kedalaman III; elite 2 affix; api baru terbuka.
	p.seq = 8
	boss_kills = 1
	check.call(unlocked_depth() == 2, "Seq.8: Kedalaman III masih terkunci")
	p.seq = 7
	check.call(unlocked_depth() == 3, "Seq.7 Pyromaniac: Kedalaman III terbuka")
	_enter_dungeon(3, "api")
	var elite_2affix := true
	var boss5: Enemy = null
	for e in enemies:
		if e.boss:
			boss5 = e
		elif e.elite and e.affix2 == "":
			elite_2affix = false
	check.call(elite_2affix and boss5.max_hp > 1250.0,
		"Kedalaman III: elite 2 affix, boss %.0f HP" % boss5.max_hp)
	p.sp = p.max_sp
	p.cds[4] = 0.0
	check.call(use_skill(4), "Kedalaman III Seq.7: Fire Raven/Wall terbuka")
	# --- Siklus 4 bug sweep ---
	p.seq = 9
	boss_kills = 0
	depth_sel = 3
	depth_panel()
	check.call(depth_sel == 1, "depth_sel III dari save lama ter-clamp ke I (Seq.9)")
	hud.close_panel()
	_enter_dungeon(3, "api")
	check.call(run_depth == 1, "masuk Kedalaman III terkunci -> I (tanpa bypass)")
	bag = []
	drops = [{"pos": p.pos, "gem": {"key": "support_cepat", "label": "Support Cepat"}}]
	_pickup_drops()
	check.call(bag.size() == 1 and String(bag[0]["slot"]) == "support", "support gem masuk tas tepat 1x (tak dobel permata)")
	var victim: Enemy = enemies[0]
	var gold0 := gold
	_kill_enemy(victim)
	var gold1 := gold
	_kill_enemy(victim)
	check.call(gold == gold1 and gold1 >= gold0, "kill dobel tak memberi reward dobel")
	p.seq = 7
	p.digestion = 0.0
	_gain_xp(200)
	check.call(p.digestion == 0.0, "Seq.7: cerna tak naik lagi dari XP")
	_enter_town()
	var test_path := "user://abu-lentera-save-test.json"
	SaveGame.save_data({"seq": 7, "gold": 123}, test_path)
	var loaded := SaveGame.load_data(test_path)
	check.call(int(loaded.get("seq", 0)) == 7 and int(loaded.get("gold", 0)) == 123, "save/load roundtrip (file tes, save asli utuh)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	# --- Siklus 5: telegraph charge boss, cap partikel, animasi jalan/serang ---
	p.seq = 7
	boss_kills = 2
	_enter_dungeon(3, "api")
	var boss6: Enemy = null
	for e in enemies:
		if e.boss:
			boss6 = e
	boss6.alerted = true
	boss6.phase = 1
	boss6.hp = boss6.max_hp
	boss6.special_cd = 0.0
	boss6.stunned = 0.0
	p.pos = boss6.pos + Vector2(-3.0, 0)
	_update_boss(boss6, 0.016)
	check.call(boss6.charge_windup > 0.0 and boss6.charge_t == 0.0,
		"boss charge: telegraph windup dulu, belum menerjang")
	var boss_pos0 := boss6.pos
	_update_enemies(0.1)
	check.call(boss6.pos == boss_pos0 and boss6.charge_windup > 0.0,
		"boss diam selama windup (jalur bisa dihindari)")
	_add_stagger(boss6, 100.0)
	check.call(boss6.stunned > 0.0 and boss6.charge_windup == 0.0,
		"stagger membatalkan charge boss")
	particles.clear()
	for i in 40:
		_burst(p.pos, Color.WHITE, 20)
	check.call(particles.size() <= 260, "partikel ter-cap 260 (%d)" % particles.size())
	floaters.clear()
	for i in 40:
		_floater(p.pos, "x", Color.WHITE)
	check.call(floaters.size() <= 24, "floater ter-cap 24 (%d)" % floaters.size())
	# Fase jalan pemain maju dari analog; musuh melee mengayun saat menyerang.
	_enter_town()
	start_game()
	hitstop = 0.0
	var phase0 := _walk_phase
	hud.analog = Vector2(1, 0)
	_update(0.1)
	hud.analog = Vector2.ZERO
	check.call(_walk_phase > phase0 and _player_moving, "fase jalan pemain dari gerak nyata")
	_enter_dungeon(1, "besi")
	var melee: Enemy = null
	for e in enemies:
		if not e.boss and not e.ranged:
			melee = e
			break
	melee.alerted = true
	melee.cd = 0.0
	melee.pos = p.pos + Vector2(0.7, 0)
	p.invuln = 0.0
	_update_enemies(0.016)
	check.call(melee.swing_t > 0.0, "musuh melee: animasi ayunan saat menyerang")
	_enter_town()
	check.call(world["zone"] == "town", "kembali ke perkemahan")
	print("AUTOTEST %s (%d gagal)" % ["PASS" if fails.is_empty() else "FAIL", fails.size()])
	get_tree().quit(0 if fails.is_empty() else 1)
