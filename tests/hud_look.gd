extends SceneTree
## Godot --path . --single-threaded-scene --script res://tests/hud_look.gd -- --city
## Captures only: the corner map, a conversation, prompts and the night and snow
## versions. Nothing is written to the player's save.
class Stage:
	extends "res://game/main.gd"
	signal assembled
	func run_tour()->void:assembled.emit()

var g:Stage

func _initialize()->void:
	call_deferred("run")

func run()->void:
	g=Stage.new()
	g.tour=PackedStringArray(["hud"])
	root.add_child(g)
	await g.assembled
	var qa=preload("res://tests/residents.gd").new()
	qa.g=g
	qa.w=g.walker
	qa.p=g.people
	qa.hud=g.hud
	qa.visible=true
	qa.screen_prefix="res://build/hud_"
	g.hud.black.hide()
	g.walker.set_process(false)
	g.pause(false)
	g.hud.root.show()
	qa.p.level=2
	for row in [["day",16.7,1,1],["night",22.5,1,1],["snow",13.,3,1]]:
		if OS.has_environment("LN_HUD") and OS.get_environment("LN_HUD")!=row[0]:continue
		qa.sky(row[1],row[2],row[3])
		var who=qa.find_neighbour()
		if not who:
			qa.snap(Vector2(291.96,299.04))
			g.people.social.tips.waypoint("Монумент нефти",Vector2(330.,262.))
			await qa.show(row[0]+"_walk",40)
			continue
		qa.step(5)
		qa.key(KEY_V)
		qa.step(60)
		qa.look(qa.p.social.head(who))
		qa.key(KEY_X)
		qa.step(12)
		await qa.show(row[0]+"_talk",16)
		qa.step(190)
		await qa.show(row[0]+"_keys",12)
	qa.sky(16.7)
	qa.snap(Vector2(296.,303.))
	qa.key(KEY_Q)
	await qa.show("wheel",20)
	qa.key(KEY_Q)
	g.people.social.tips.waypoint("Колесо обозрения",Vector2(38,-235))
	g.outing.choose("car")
	for i in 12:
		g.outing.movement(.033)
		g.outing.update(.033)
	await qa.show("car",16)
	print("HUD captures ",qa.pictures)
	quit(qa.problems)
