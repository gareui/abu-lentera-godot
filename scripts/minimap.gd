class_name Minimap
extends Control
## Minimap fog-of-war: hanya tile yang sudah dijelajahi. Hunter Senses
## menampakkan musuh (titik merah) + loot langka (titik kuning) sesaat.

var world: Dictionary = {}
var player_pos := Vector2.ZERO
var explored: Dictionary = {}
var enemy_dots: Array = []
var loot_dots: Array = []


func _ready() -> void:
	custom_minimum_size = Vector2(140, 105)
	mouse_filter = MOUSE_FILTER_IGNORE


func refresh(w: Dictionary, p: Vector2, exp: Dictionary = {}, foes: Array = [], loot: Array = []) -> void:
	world = w
	player_pos = p
	explored = exp
	enemy_dots = foes
	loot_dots = loot
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.03, 0.05, 0.72))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 0.69, 0.24, 0.5), false, 1.5)
	if world.is_empty():
		return
	var mw := float(world["w"])
	var mh := float(world["h"])
	var sx := size.x / mw
	var sy := size.y / mh
	var walls: Dictionary = world["walls"]
	var in_town: bool = world.get("zone", "") == "town"
	for x in int(mw):
		for y in int(mh):
			if not in_town and not explored.has(Vector2i(x, y)):
				continue
			if not walls.has(Vector2i(x, y)):
				draw_rect(Rect2(x * sx, y * sy, sx + 0.5, sy + 0.5), Color(0.85, 0.72, 0.52, 0.42))
	for d in loot_dots:
		draw_circle(Vector2(d.x * sx, d.y * sy), 3.0, Color(1, 0.89, 0.43))
	for d in enemy_dots:
		draw_circle(Vector2(d.x * sx, d.y * sy), 2.6, Color(1, 0.38, 0.32))
	var gate: Vector2 = world.get("gate", Vector2.ZERO)
	var exit_pos: Vector2 = world.get("exit", Vector2.ZERO)
	var boss: Vector2 = world.get("boss", Vector2.ZERO)
	if gate != Vector2.ZERO:
		draw_circle(Vector2(gate.x * sx, gate.y * sy), 4.0, Color(1, 0.69, 0.24))
	if exit_pos != Vector2.ZERO and (in_town or explored.has(Vector2i(int(exit_pos.x), int(exit_pos.y)))):
		draw_circle(Vector2(exit_pos.x * sx, exit_pos.y * sy), 4.0, Color(0.49, 1, 0.83))
	if boss != Vector2.ZERO and explored.has(Vector2i(int(boss.x), int(boss.y))):
		draw_circle(Vector2(boss.x * sx, boss.y * sy), 4.5, Color(1, 0.35, 0.3))
	draw_circle(Vector2(player_pos.x * sx, player_pos.y * sy), 3.5, Color.WHITE)
