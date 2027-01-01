extends RefCounted
## Model-specific tuning in world units. Geometry belongs to Vehicles, the
## licence plate and paint to the actual car picked on the street.
const Vehicles = preload("res://game/vehicles.gd")
# Display name, class, full-throttle force scale, top speed (m/s),
# steering response, tyre grip, body roll, engine pitch, paint for preview.
const CARS := {
	0: ["Ритм", "Седан",      1.00,29.63,1.00,1.00,1.00,1.00,"254966"],
	1: ["Волна", "Универсал",   .95,29.10, .95, .98,1.09, .96,"558275"],
	3: ["Барс", "Внедорожник",  .93,28.30, .89, .98,1.16, .87,"d1b883"],
	4: ["Искра", "Хэтчбек",    1.07,29.30,1.13,1.04, .94,1.09,"cc5442"],
	35:["Этюд", "Ретро-седан",  .79,25.30, .92, .91,1.17, .92,"8ab9be"],
	36:["Утёс", "Пикап",        .90,27.80, .84, .96,1.19, .79,"a15535"],
	37:["Стриж", "Спорткупе",  1.38,37.50,1.18,1.12, .70,1.16,"d9a335"],
	38:["Простор", "Минивэн",   .83,26.80, .85, .95,1.21, .89,"cfdae3"],
	39:["Гранит", "Кроссовер", 1.14,32.20, .98,1.02,1.07, .94,"697d98"]
}

# Curb masses in kg for the fictional bodies, including a driver. A bus
# has its own mass and yaw inertia even though it isn't in the garage.
const MASS := {0:1360.,1:1485.,2:11200.,3:1890.,4:1110.,35:1240.,36:2040.,37:1420.,38:1810.,39:1700.}

static func mass_for(id:int) -> float:
	return MASS.get(id,1360.)

var group := 0
var thrust := 1.
var top := 29.63
var rack := 1.
var traction := 1.
var roll := 1.
var note := 1.
var size := Vector4(2.168,.887,1.323,.309)
var offroad := .0

func set_group(id:int) -> void:
	var model:Array = CARS[id]
	group = id
	size = Vehicles.measure(id)
	thrust = model[2]
	top = model[3]
	rack = model[4]
	traction = model[5]
	roll = model[6]
	note = model[7]
	offroad = .72 if id in [3,36] else .49 if id==39 else .0

static func title(id:int) -> String:
	return "Автобус № 5" if id==2 else CARS[id][1]+" «"+CARS[id][0]+"»"

static func paint(id:int) -> Color:
	return Color(Color(CARS[id][8]).srgb_to_linear(),float((12+id*13)%64))
