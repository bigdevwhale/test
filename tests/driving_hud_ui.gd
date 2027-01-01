extends SceneTree
## --headless --script res://tests/driving_hud_ui.gd
const Gauge:=preload("res://game/ui/activity_hud.gd")
const Guide:=preload("res://game/ui/car_guidance.gd")
var checks:=0
var failed:=0
var panel:=Control.new()
var gauge:=Gauge.new()
var guide:=Guide.new()

func _initialize()->void:
	call_deferred("run")

func verify(v:bool,msg:String)->void:
	checks+=1
	if v:return
	failed+=1
	push_error(msg)

func layout(s:Vector2)->void:
	panel.size=s
	gauge.clear()
	gauge.shortcuts([["Q","Занятия"],["I","Истории"],["M","Карта"]],4.)
	for t in 99:gauge.advance(.0333)
	verify(gauge.group!=null and gauge.group.modulate.a>.96,"Walk prompts")
	for t in 35:gauge.advance(.0333)
	verify(not gauge.group,"Expired prompts")
	gauge.shortcuts([["W S","Газ и тормоз"],["A D","Руль"],["C","Выйти"],["P","Управление"]],4.6)
	gauge.show_speed(.0,.0,0)
	var dial:=gauge.counter
	verify(dial.visible and dial.kmh==0 and dial.gear==0,"Neutral on entering")
	var row:=gauge.group
	verify(row.position.y<.2*s.y and row.position.x+row.size.x*row.scale.x<=s.x,"Controls fit above hands")
	gauge.show_speed(20.,902.9,3)
	gauge.advance(.025)
	verify(dial.needle>.5 and dial.needle<70. and dial.kmh==72 and dial.distance=="902 м","Smooth needle")
	for i in 55:gauge.advance(.025)
	verify(absf(dial.needle-72.)<.01 and dial.gear==3,"Steady needle")
	for i in 8:
		gauge.show_speed((72.5+(.04 if i%2 else -.04))/3.6,902.,3)
		verify(dial.kmh==72,"No speed chatter")
	gauge.show_speed(-4.2,1652.,-1,true)
	verify(dial.gear==-1 and dial.kmh==15 and dial.distance=="1,65 км","Reverse direction")
	verify(dial.position.x>.785*s.x and dial.position.x+dial.size.x*dial.scale.x<=s.x,"Cockpit leaves the wheel clear")
	gauge.message("Вы в 119 м от места прогулки     ·     Backspace   Вернуться",1.24,"car")
	verify(not gauge.group.visible and gauge.hint.text.contains("Backspace"),"Priority message")
	for i in 87:gauge.advance(.02)
	verify(not gauge.chip and gauge.group.visible,"Restore control hints")
	gauge.clear()
	gauge.show_speed(5.,40.)
	verify(dial.gear==-2 and dial.kmh==18 and dial.bike.visible,"Bicycle dial")
	gauge.clear()
	verify(not dial.visible and not gauge.group and not gauge.chip,"Reset")
	gauge.shortcuts([["Карась  ·  15 см",""],["E","Отпустить рыбу"],["F","Закончить"]])
	gauge.advance(80.)
	verify(gauge.group.visible and gauge.group.modulate.a==1.,"Fishing still has a persistent prompt")
	gauge.clear()

func directions()->void:
	var route:={"state":"road","turn":.0,"before":40.,"distance":1333.,"walk":114.,"reason":""}
	for turn in [0,1,-1,2,-2]:
		route.turn=PI*.5*turn
		guide.display(route,"Маяк")
		verify(guide.visible and guide.turns==turn and guide.detail.text.contains("пешком"),"Turn "+str(turn))
	route.state="park"
	guide.display(route,"Маяк")
	verify(guide.icon.visible and guide.direction.text.contains("пешком"),"Park")
	route.state="unavailable"
	guide.display(route,"Маяк")
	verify(guide.icon.visible and guide.icon.kind=="map" and guide.detail.text.begins_with("M"),"Unavailable")
	guide.display(route,"")
	verify(not guide.visible,"No destination")

func run()->void:
	root.add_child(panel)
	panel.add_child(gauge)
	gauge.add_child(guide)
	for s in [Vector2(1280,720),Vector2(1440,1080),Vector2(1920,1080),Vector2(2460,1080)]:layout(s)
	directions()
	print("Driving HUD standalone ",checks," checks, ",failed," errors")
	quit(1 if failed>0 else 0)
