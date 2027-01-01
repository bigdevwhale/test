extends SceneTree
## --headless --path . --script res://tests/car_impact_city.gd -- --city
## In an already loaded suite use tests/car_impact_sites.gd.check(g).

class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour() -> void:
		assembled.emit()

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if "--city" not in OS.get_cmdline_user_args():
		print("Supply -- --city to load the city. Fast test: res://tests/car_impact.gd")
		quit()
		return
	var g := Stage.new()
	g.tour = PackedStringArray(["car_impact_city"])
	root.add_child(g)
	await g.assembled
	g.walker.set_process(false)
	quit(preload("res://tests/car_impact_sites.gd").check(g))
