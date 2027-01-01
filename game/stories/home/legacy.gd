extends RefCounted
## The fourth loose end always unlocks the same night, wherever the walk started.
## None of the clues depends on the player having visited another district.
const P=preload("res://game/stories/program.gd")
const NAME:="Август. Место № 43"
const NOTE:="Будешь в Лениногорске, найди нашу плёнку.\nТам дед стучит в окно. Я всё слышала.\nИ всё равно ушла.\n\nВырежи последние семь секунд. Прошу тебя."
const FIRST:="«Там дед стучит в окно. Я всё слышала. И всё равно ушла. Вырежи последние семь секунд»."
const PLACES:={
	"plate":"У железного моста",
	"echo":"Мостик у родника",
	"beacon":"Сосны у ротонды",
	"ticket":"У входа на станцию"
}
const NAMES:={
	"plate":"Снимок у пруда",
	"echo":"Запись у «Пушки»",
	"beacon":"Фонарь на горе",
	"ticket":"Мамин чемодан"
}
const CRUMBS:={
	"plate":"Мама видела этот конец всего один раз и больше не смогла. Уходящую её снял дед. А Лида в это время снимала его.",
	"echo":"Дед так забирал маму из садика, а мама меня. Два раза быстро и ещё раз. Можно домой.",
	"beacon":"В самую первую смену огни зажгли для мамы. Дед попросил. Она думала, что идёт до угла одна.",
	"ticket":"Мама сдала билет ради одного зрителя. Корешок № 43 — дедов. А во дворе было всего сорок два стула."
}
const PIECES:={
	"plate":"Есть второй ракурс. Из комнаты.",
	"echo":"Три удара. Можно домой.",
	"beacon":"Семь огней провожали маму.",
	"ticket":"№ 43 сидел у окна."
}
const LATE:=[
	"Мама прислала снимок кухонного стола. Семь секунд плёнки обёрнуты вокруг солонки. «С утра раз пять посмотрела. Сходи к его окну. Постучи за меня».",
	"«Ты оставила бы этот кусок?» Мама молчала так долго, что я проверил связь. «Оставила бы. Сходи к его окну. Постучи за меня»."
]
const LIDA:="Я знала, что вы постучите. Ключ его подошёл. Замок он так и не сменил. Возьмите с подоконника снимки, это Ася для Нины передала."
const LAST:="Мама поставила снимок на кухонный стол. «Вот он какой. А я уж забыла, как он улыбается». И постучала по столу. Два быстро, один потом."
const SILL:="Окно деда"
const SILL_LABEL:="Август · "+SILL
# The back of the ticket. Who they are to one another, but not what they did.
const WHO:=[
	["Нина Сафина","мама. Тем летом её ждали в Казани"],
	["Александр Сафин","дед, киномеханик. Для всех — дядя Саша"],
	["Лида Сафина","мамина двоюродная сестра, из кинокружка"],
	["Ринат Юсупов","оператор кружка, друг Лиды"],
	["Ася и Ильдар","шестиклассница и её папа-тренер"],
	["Насима","соседка со второй смены, у неё сын"],
	["Вера","соседка с пятого этажа"]
]
const PIER:="Кинопроектор на причале"
const LABEL:="Август · "+PIER

static func next(d)->String:
	var j=d.journal
	if j.active!="":return j.active
	if j.unlocked():return "show"
	var least:=INF
	var closest:="plate"
	var here:=Town.v2(d.host.walker.position)
	for id:String in P.IDS:
		var step:int=j.at(id)
		if step==j.DONE:continue
		var distance:=here.distance_to(d.location(id).at)-(5000. if step>0 else .0)
		if distance<least:
			least=distance
			closest=id
	return closest
