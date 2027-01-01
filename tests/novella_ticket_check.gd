extends SceneTree
const Lock=preload("res://game/stories/ticket/instrument.gd")
const Play=preload("res://tests/novella_ticket.gd")
var count:=0
var passed:=true

func _initialize()->void:run.call_deferred()

func watch()->void:
	count+=1

func run()->void:
	for index in 3:
		var lock:=Lock.new()
		root.add_child(lock)
		lock.setup(null,index)
		lock.solved.connect(watch)
		var sim:=Play.new()
		var result:=sim.exercise(lock,index)
		if not result or count!=index+1:passed=false
		print("Puzzle ",index," solution ",result," progress ",lock.numbers," ",lock.lead.percentage," ",lock.selected)
		lock.finish()
		lock.free()
		var incomplete:=Lock.new()
		root.add_child(incomplete)
		incomplete.solved.connect(watch)
		incomplete.setup(null,index)
		sim.pose(incomplete,index)
		if incomplete.complete or count!=index+1:passed=false
		incomplete.finish()
		incomplete.free()
		await process_frame
	await create_timer(.2).timeout
	print("Ticket ",count," solves, passed ",passed)
	quit(0 if passed else 1)
