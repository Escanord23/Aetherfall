extends Node
## Main: assembles the game and handles area travel.

var world = null
var hud = null
var menu = null
var touch = null

func _ready() -> void:
	world = preload("res://scripts/world/World.gd").new()
	hud = preload("res://scripts/ui/HUD.gd").new()
	menu = preload("res://scripts/ui/Menu.gd").new()
	touch = preload("res://scripts/ui/TouchControls.gd").new()
	add_child(world)
	add_child(hud)
	add_child(menu)
	add_child(touch)
	world.main = self
	world.hud = hud
	world.menu = menu
	menu.world = world
	menu.hud = hud
	menu.touch = touch
	touch.world = world
	# initial load
	var area := str(State.data.get("area", "village"))
	var sp = [float(State.data.get("sx", 400)), float(State.data.get("sy", 330))]
	world.travel_requested.connect(func(to, sp): world.load_area(to, sp))
	world.load_area(area, sp)
	Timeline.sync()

func _on_travel(to: String, sp: Array) -> void:
	# World already emits after commit; just delegate (fade handled in World).
	pass
