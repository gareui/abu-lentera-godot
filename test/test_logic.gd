extends SceneTree
## Test logika murni: godot --headless --path . -s test/test_logic.gd


func _init() -> void:
	var fails: Array[String] = []  # Array: mutasi lambda int tidak terpropagasi
	var check := func(cond: bool, label: String) -> void:
		print(("TEST OK  " if cond else "TEST FAIL ") + label)
		if not cond:
			fails.append(label)

	# Kanon Sequence: api hanya Seq.7.
	var p := PlayerState.new()
	p.seq = 9
	check.call(p.skill_block_reason(4) != "", "Seq.9 Hunter: api terkunci")
	check.call(p.skill_block_reason(3) != "", "Seq.9 Hunter: Provoke terkunci")
	check.call(p.skill_block_reason(1) == "" and p.skill_block_reason(2) == "", "Seq.9: Trap+Senses terbuka")
	p.seq = 8
	check.call(p.skill_block_reason(3) == "", "Seq.8 Provoker: Provoke terbuka")
	check.call(p.skill_block_reason(4) != "", "Seq.8 Provoker: api masih terkunci")
	p.seq = 7
	check.call(p.skill_block_reason(4) == "", "Seq.7 Pyromaniac: api terbuka")

	# Digestion/advance gate level.
	p.seq = 9
	p.level = 2
	p.digestion = 100.0
	check.call(not p.can_advance(), "digestion penuh tapi Lv2: belum bisa naik")
	p.level = 3
	check.call(p.can_advance() and p.advance() and p.seq == 8 and p.digestion == 0.0, "Lv3+digestion: naik ke Provoker")

	# Loot.
	var counts := {}
	for i in 1000:
		var it := Loot.roll_item(2)
		counts[it["rarity"]] = int(counts.get(it["rarity"], 0)) + 1
		if Loot.item_power(it) <= 0:
			check.call(false, "item power > 0")
			break
	print("TEST rarity/1000: ", counts)
	check.call(int(counts.get("unique", 0)) > 0 and int(counts.get("unique", 0)) < 120, "unique langka (~4%)")
	check.call(String(Loot.roll_item(1, "unique")["name"]).begins_with("Sealed Artifact"), "unique = Sealed Artifact")

	# Dungeon: 20x generate, boss selalu terjangkau.
	var reachable := 0
	for trial in 20:
		var d := DungeonGen.build_dungeon()
		var seen := {}
		var queue: Array[Vector2i] = [Vector2i(int(d["spawn"].x), int(d["spawn"].y))]
		seen[queue[0]] = true
		while not queue.is_empty():
			var cur: Vector2i = queue.pop_front()
			for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nxt: Vector2i = cur + dir
				if not seen.has(nxt) and not DungeonGen.is_solid(d, nxt.x + 0.5, nxt.y + 0.5):
					seen[nxt] = true
					queue.append(nxt)
		if seen.has(Vector2i(int(d["boss"].x), int(d["boss"].y))):
			reachable += 1
	check.call(reachable == 20, "dungeon 20/20 boss terjangkau (%d)" % reachable)

	var town := DungeonGen.build_town()
	check.call((town["npcs"] as Array).size() == 3, "perkemahan 3 NPC")
	var boss := Enemy.spawn_boss(Vector2(5, 5))
	check.call(boss.boss and boss.hp == 950.0, "boss Roh Ksatria Tudor 950 HP")

	# LOS + flow field.
	var d2 := DungeonGen.build_dungeon()
	check.call(not DungeonGen.has_los(d2, d2["spawn"], d2["boss"]), "LOS spawn->boss terhalang dinding")
	check.call(DungeonGen.has_los(d2, d2["spawn"], d2["spawn"] + Vector2(0.4, 0)), "LOS dekat terbuka")
	var ff := DungeonGen.flow_field(d2, d2["spawn"])
	check.call(ff.has(Vector2i(int(d2["boss"].x), int(d2["boss"].y))), "flow field mencapai boss")
	# Crafting Abu: reroll 1 affix + naik rarity.
	var it := Loot.roll_item(2, "magic")
	var affix_count: int = (it["affixes"] as Array).size()
	check.call(Loot.reroll_affix(it) and (it["affixes"] as Array).size() == affix_count, "tempa ulang 1 affix")
	check.call(Loot.upgrade_rarity(it) and it["rarity"] == "rare", "naik rarity magic->rare")
	check.call(not Loot.upgrade_rarity(Loot.roll_item(2, "unique")), "unique tidak bisa naik rarity")
	check.call(Enemy.ELITE_AFFIXES.size() == 6 and Enemy.AFFIX_ICON.size() == 6, "pool affix elite 6 + ikon")
	check.call(Loot.SUPPORTS.size() == 3, "support-lite pool 3")

	# Siklus 3: Kedalaman scaling, elite 2 affix di III, loot tier, Segel.
	# Rata-rata 60 spawn: tipe acak bikin 1v1 flaky (cultist III vs penjaga Besi I).
	var hp1 := 0.0
	var hp3 := 0.0
	var affix2_ok := true
	for i in 60:
		hp1 += Enemy.spawn(Vector2(5, 5), true, 3, 1, "besi").max_hp
		var e3 := Enemy.spawn(Vector2(5, 5), true, 3, 3, "api")
		hp3 += e3.max_hp
		affix2_ok = affix2_ok and e3.affix2 != "" and e3.affix2 != e3.affix
	check.call(hp3 > hp1 and affix2_ok,
		"Kedalaman III elite lebih tebal + 2 affix beda (rata2 %.0f>%.0f)" % [hp3 / 60.0, hp1 / 60.0])
	check.call(Enemy.spawn_boss(Vector2(5, 5), 3).max_hp > Enemy.spawn_boss(Vector2(5, 5), 2).max_hp,
		"boss HP naik per Kedalaman (950 -> II -> III)")
	seed(42)
	var sum1 := 0
	var sum3 := 0
	for i in 200:
		sum1 += Loot.item_power(Loot.roll_item(4, "rare", 1))
		sum3 += Loot.item_power(Loot.roll_item(4, "rare", 3))
	check.call(sum3 > sum1, "loot tier III lebih kuat dari tier I (%d>%d)" % [sum3, sum1])
	check.call(int(Loot.roll_item(4, "rare", 3)["tier"]) == 3, "item menyimpan tier kedalaman")
	var spawns1 := 0
	var spawns3 := 0
	for trial in 10:
		spawns1 += (DungeonGen.build_dungeon(1, "besi")["enemy_spawns"] as Array).size()
		spawns3 += (DungeonGen.build_dungeon(3, "api")["enemy_spawns"] as Array).size()
	check.call(spawns3 > spawns1, "Kedalaman III musuh lebih banyak (%d>%d /10 run)" % [spawns3, spawns1])
	var cultists := 0
	for i in 200:
		if Enemy.spawn(Vector2.ZERO, false, 1, 2, "api").kind == "cultist":
			cultists += 1
	check.call(cultists > 70, "Segel Api: cultist lebih sering (%d/200)" % cultists)

	print("TEST %s (%d gagal)" % ["PASS" if fails.is_empty() else "FAIL", fails.size()])
	quit(0 if fails.is_empty() else 1)
