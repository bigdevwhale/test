extends RefCounted
## What the town remembers about the August film club. Remarks follow the
## reels already found. There are no recordings, so these appear as subtitles.
## [id, condition, who may say it, words]. Who: old, woman, man, adult, any.
const LINES:=[
	["club","opened","old","Кинокружок «Август»? Как же. Простыню натянули, сорок два стула вынесли. А кино так никто и не увидел."],
	["booth","opened","old","Дядя Саша, киномеханик наш. Когда плёнка рвалась, он в будке пел. Мы сидели и ждали, чтоб опять порвалась."],
	["paper","plate","adult","Тот снимок с прудом у нас на холодильнике висел. Мама всё говорила, что край криво обрезали."],
	["cap","plate","any","У мозаики на поляне два круглых окна. Я в нижнем в детстве застрял. Ну, то есть голова застряла."],
	["bucket","echo","any","Мне рассказывали, у трамплинов дядька ведро над головой крутил. Кино, говорит, озвучиваю. Ему даже поверили."],
	["rail","echo","woman","Мы с дочкой тоже так стучим. Два быстро, один потом. Это нас соседка научила, Ася."],
	["lamp","beacon","any","С горы иногда мигает кто-то. Я телефоном обратно мигаю. Вежливо же."],
	["corner","beacon","old","Раньше на углу темень была. А девчонки со смены идут, и в окнах свет по очереди. Так до дома и доводили."],
	["cashier","ticket","woman","Тётя моя в кассе работала, на Письмянке. Одна девушка при ней билет в Казань сдала. Тётя до пенсии гадала, к жениху или нет."],
	["chairs","ticket","old","Мы тогда на этих стульях часа полтора просидели. Ни кино, ни Нины. Зато со всем двором перезнакомились."],
	["tonight","show","any","На Верхнем пруду экран поставили, видели? Говорят, одно место в первом ряду не занимать."],
	["blanket","show","woman","Вы сегодня в кино? Плед возьмите. От пруда к вечеру тянет."],
	["cut","cut0","adult","Хорошее кино. Только конец как будто отрезали. Ну и ладно. Значит, не для нас."],
	["whole","cut1","adult","Мы с причала шли и молчали. Потом муж по перилам постучал. И я постучала."],
	["light","knocked","adult","В том окне на первом этаже опять свет. А я уж привыкла, что темно."],
	["sill","knocked","old","У дяди Саши форточка открыта. Тридцать лет мимо хожу и всё голову поворачиваю."]
]
# Lines whose grammar belongs to one speaker.
const FEMALE:=["whole","light"]
const MALE:=["cap"]
var since:=2

static func allowed(j,need:String)->bool:
	match need:
		"opened":return j.opened or j.begun()
		"show":return j.unlocked() and not j.watched
		"cut0":return j.watched and j.cut==0
		"cut1":return j.watched and j.cut==1
		"knocked":return j.knocked
	return j.at(need)==j.DONE

static func suits(a,line:Array)->bool:
	var man:bool=a.kind in a.MEN
	if line[0] in FEMALE and man or line[0] in MALE and not man:return false
	match line[2]:
		"old":return a.kind in a.OLDER
		"woman":return not man
		"man":return man
		"adult":return a.voice!="youth"
	return true

## Every other conversation at most. Newer events are mentioned first.
func pick(j,a)->Array:
	if since<1:
		since+=1
		return []
	for i in range(LINES.size()-1,-1,-1):
		var line:Array=LINES[i]
		if line[0] in j.heard or not allowed(j,line[1]) or not suits(a,line):continue
		return line
	return []

func told(j,id:String)->void:
	since=0
	if id not in j.heard:j.heard.append(id)
