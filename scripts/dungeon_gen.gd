class_name DungeonGen
extends RefCounted
## Generator perkemahan + Reruntuhan Tudor — port buildTown/buildDungeon web v5.
## Hasil: {zone,w,h,walls:Dictionary(Vector2i->true),decor,spawn,gate,exit,boss,enemy_spawns,rooms}


static func _key(x: int, y: int) -> Vector2i:
	return Vector2i(x, y)


static func wall_list(walls: Dictionary, w: int, h: int) -> Array:
	var out: Array = []
	for key in walls:
		var t: Vector2i = key
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = t + d
			if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and not walls.has(n):
				out.append(t)
				break
	return out


static func is_solid(data: Dictionary, x: float, y: float) -> bool:
	var tx := int(floor(x))
	var ty := int(floor(y))
	if tx < 0 or ty < 0 or tx >= int(data["w"]) or ty >= int(data["h"]):
		return true
	return (data["walls"] as Dictionary).has(_key(tx, ty))


static func build_town() -> Dictionary:
	var w := 20
	var h := 18
	var walls := {}
	for x in w:
		walls[_key(x, 0)] = true
		walls[_key(x, h - 1)] = true
	for y in h:
		walls[_key(0, y)] = true
		walls[_key(w - 1, y)] = true
	for p in [[3, 3], [4, 3], [3, 4], [15, 3], [16, 3], [15, 4], [8, 14], [9, 14]]:
		walls[_key(p[0], p[1])] = true
	var decor: Array = []
	var kinds := ["fire", "tent", "banner", "stone", "grass"]
	var keep_clear := [Vector2(4, 9), Vector2(18.4, 9), Vector2(6, 5), Vector2(13, 5), Vector2(10, 13)]
	var guard := 0
	while decor.size() < 14 and guard < 200:
		guard += 1
		var dp := Vector2(randf_range(1.5, 18.5), randf_range(1.5, 16.5))
		if walls.has(_key(int(dp.x), int(dp.y))):
			continue
		var blocked := false
		for kc in keep_clear:
			if dp.distance_to(kc) < 1.6:
				blocked = true
		if not blocked:
			decor.append({"pos": dp, "t": kinds[randi() % kinds.size()]})
	return {
		"zone": "town", "w": w, "h": h, "walls": walls, "decor": decor,
		"spawn": Vector2(4, 9), "gate": Vector2(18.4, 9), "exit": Vector2.ZERO,
		"boss": Vector2.ZERO, "enemy_spawns": [], "rooms": [], "wall_list": wall_list(walls, w, h),
		"npcs": [
			{"type": "camp", "pos": Vector2(6, 5), "label": "Perkemahan"},
			{"type": "shop", "pos": Vector2(13, 5), "label": "Penjual Bahan"},
			{"type": "apoteker", "pos": Vector2(10, 13), "label": "Apoteker"},
		],
	}


static func build_dungeon(depth: int = 1, segel: String = "") -> Dictionary:
	var w := 30
	var h := 30
	var walls := {}
	for x in w:
		for y in h:
			walls[_key(x, y)] = true
	var rooms: Array = []
	var tries := 0
	while rooms.size() < 8 and tries < 400:
		tries += 1
		var rw := randi_range(4, 7)
		var rh := randi_range(4, 6)
		var rx := randi_range(1, w - rw - 1)
		var ry := randi_range(1, h - rh - 1)
		var overlap := false
		for r in rooms:
			if rx < r["x"] + r["w"] + 1 and rx + rw + 1 > r["x"] and ry < r["y"] + r["h"] + 1 and ry + rh + 1 > r["y"]:
				overlap = true
				break
		if overlap:
			continue
		rooms.append({"x": rx, "y": ry, "w": rw, "h": rh, "cx": rx + rw / 2.0, "cy": ry + rh / 2.0})
	rooms.sort_custom(func(a, b): return (a["cx"] + a["cy"]) < (b["cx"] + b["cy"]))
	for r in rooms:
		for x in range(r["x"], r["x"] + r["w"]):
			for y in range(r["y"], r["y"] + r["h"]):
				walls.erase(_key(x, y))
	for i in range(1, rooms.size()):
		var x := int(floor(rooms[i - 1]["cx"]))
		var y := int(floor(rooms[i - 1]["cy"]))
		var tx := int(floor(rooms[i]["cx"]))
		var ty := int(floor(rooms[i]["cy"]))
		while x != tx:
			walls.erase(_key(x, y))
			x += signi(tx - x)
		while y != ty:
			walls.erase(_key(x, y))
			y += signi(ty - y)
		walls.erase(_key(x, y))
	var enemy_spawns: Array = []
	for i in range(1, rooms.size() - 1):
		var r: Dictionary = rooms[i]
		var elite_room: bool = i >= rooms.size() - (4 + depth)
		for j in randi_range(3, 5) + (depth - 1):
			enemy_spawns.append({
				"pos": Vector2(r["cx"] + randf_range(-1.5, 1.5), r["cy"] + randf_range(-1.5, 1.5)),
				"elite": elite_room and j == 0,
			})
	var first: Dictionary = rooms[0]
	var last: Dictionary = rooms[rooms.size() - 1]
	var decor: Array = []
	var kinds := ["bone", "rubble", "altar", "banner", "stone"]
	var data := {"w": w, "h": h, "walls": walls}
	for i in 44:
		var dx := randi_range(1, w - 2)
		var dy := randi_range(1, h - 2)
		var dp := Vector2(dx + 0.5, dy + 0.5)
		if not is_solid(data, dp.x, dp.y) and dp.distance_to(Vector2(first["cx"], first["cy"])) > 1.6 \
				and dp.distance_to(Vector2(last["cx"], last["cy"])) > 1.6:
			decor.append({"pos": dp, "t": kinds[randi() % kinds.size()]})
	return {
		"zone": "dungeon", "depth": depth, "segel": segel,
		"w": w, "h": h, "walls": walls, "decor": decor,
		"spawn": Vector2(first["cx"] + 1.3, first["cy"]),
		"gate": Vector2.ZERO, "exit": Vector2(first["cx"], first["cy"]), "wall_list": wall_list(walls, w, h),
		"boss": Vector2(last["cx"], last["cy"]),
		"enemy_spawns": enemy_spawns, "rooms": rooms, "npcs": [],
	}


## Garis pandang: sampling tiap 0.18 tile; dinding menghalangi.
static func has_los(data: Dictionary, a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var steps := maxi(1, int(ceil(d / 0.18)))
	for i in range(1, steps):
		var q := a.lerp(b, float(i) / float(steps))
		if is_solid(data, q.x, q.y):
			return false
	return true


## Flow field BFS dari target: Vector2i -> jarak tile. AI menuruni gradien
## saat tidak ada LOS, jadi musuh mengelilingi dinding, bukan menempel.
static func flow_field(data: Dictionary, target: Vector2) -> Dictionary:
	var dist := {}
	var start := Vector2i(int(floor(target.x)), int(floor(target.y)))
	if is_solid(data, start.x + 0.5, start.y + 0.5):
		return dist
	dist[start] = 0
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nxt: Vector2i = cur + dir
			if not dist.has(nxt) and not is_solid(data, nxt.x + 0.5, nxt.y + 0.5):
				dist[nxt] = int(dist[cur]) + 1
				queue.append(nxt)
	return dist
