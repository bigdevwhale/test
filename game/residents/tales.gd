extends RefCounted
## Each voice has its own anecdotes. The IDs are shared with the recordings
## so a reply can never switch to another person's voice.
const Person=preload("res://game/residents/person.gd")
const QUESTIONS:={
	"ch_sky":"Сняли на память?", "ch_clock":"А сверить часы?", "ch_snow":"Нашёлся шарф?",
	"ch_fog":"Почему в туман?", "ch_picnic":"И кто выиграл?",
	"ch_accordion":"И как соседи?", "ch_herbs":"Кто это был?", "ch_recipe":"А что не так?",
	"ch_books":"Что там было?", "ch_sleep":"Помогло?", "ch_pic":"Получилось?",
	"ch_dance":"И как вы?", "ch_spice":"Зачем линейка?", "ch_skates":"А до этого?",
	"ch_lift":"Кто-то ответил?", "ch_tyre":"Зачем хранит?", "ch_tea":"И что делали?",
	"ch_goal":"Как так?", "ch_record":"А с другой?", "ch_seat":"И что она?",
	"ch_chess":"Кто оба?", "ch_band":"Что сказал?", "ch_gym":"Много тренировок?",
	"ch_alarm":"Все опоздали?", "ch_gift":"Что выбрали?", "ch_bus":"А если отойти?",
	"ch_puzzle":"Чем запомнилась?", "ch_screen":"Бывает. А что?", "ch_vase":"Почти?",
	"ch_green":"Прижился?", "ch_call":"Что прислала?", "ch_taxi":"Как доехали?",
	"ch_race":"Кто победил?", "ch_star":"А сейчас?", "ch_train":"Зачем?",
	"ch_pie":"Кто там?", "ch_radio":"И как вы?", "ch_birch":"Давно это было?",
	"ch_knit":"Чему научилась?", "cat_clue":"Почему так зовут?", "bun_clue":"Кто же?",
	"boat_clue":"И что вы ей?",
}
const SPECIAL:={"cat_clue":"cat_how","bun_clue":"bun_how","boat_clue":"boat_how"}
const INTERESTS:={
	"read":["books","read","star"], "cup":["cup","tea","pie"], "rest":["books","read","train","seat","lift"],
	"phone":["phone","sleep","call","screen"], "call":["phone","sleep","call","screen"],
	"wait":["wait","bus","seat","train","alarm"], "commute":["tea","taxi","alarm","bus","train"],
	"camera":["photos","pic","granny","star"], "photo":["photos","pic","granny","star"], "selfie":["photos","pic","granny","dance"],
	"bag":["bag","herbs","shop","green"], "vendor":["shop","flowers","herbs","pie","spice"],
	"customer":["shop","bag","spice","pie"], "chess":["chess","puzzle","read"],
	"run":["run","gym","ride","race","gift"], "exercise":["run","gym","ride","race","gift"],
	"skate":["skates","ride","gym"], "bike":["ride","tyre","race"], "angler":["fish","pond"],
	"leash":["pet","dog"], "fetch":["pet","dog"], "feed":["seed","pond"],
	"family":["family","race","gift","recipe","spice","knit"], "ball":["goal","race","gym","run"],
	"play":["family","race","gift","birch"], "stroller":["family","birch","dance"],
	"guitarist":["music","band","accordion"], "audience":["band","radio","record","dance","accordion"],
	"painter":["vase","photos","pic","pond"], "keeper":["green","birch","tea","lift"],
}
const AMBIENT:=["duet_violin","duet_boris","duet_cactus","duet_goals","duet_parcel","duet_garden","duet_boot","duet_photo","duet_keys"]
var heard:={}
var previous:={}
var stories:={}
var specials:={}
var prompts:={}
var responses:={}
var turn:=0
var pending_id:=-1
var pending_key:=""
var pending_until:=.0

func setup(lines:Dictionary,recent:Array=[])->void:
	reset()
	previous.clear()
	specials.clear()
	prompts.clear()
	heard.clear()
	turn=0
	stories.clear()
	responses.clear()
	for voice:String in lines:
		var list:Array[String]=[]
		for k:String in lines[voice]:
			if k.begins_with("ch_") and not k.ends_with("2"):
				if k not in QUESTIONS or lines[voice].has(k+"2"):list.append(k)
		if not list.is_empty():stories[voice]=list
		for other:String in lines:
			if voice==other:continue
			for scene:String in AMBIENT:
				if lines[voice].has(scene) and lines[voice].has(scene+"3") and lines[other].has(scene+"2"):
					responses.get_or_add(voice+"/"+other,[]).append(scene)

	# Only conversation starters survive a new walk. Do not retain an
	# unfinished question, a character ID or a pointer to a previous cast.
	for id in recent:
		if not id is String or id.length()>64 or heard.has(id):continue
		if id.get_slice_count("/")!=2 or id.get_slice("/",1) not in stories.get(id.get_slice("/",0),[]):continue
		turn+=1
		heard[id]=turn

func reset()->void:
	pending_id=-1
	pending_key=""
	pending_until=.0

func continuing(a:Person,now:float)->bool:
	return a.uid==pending_id and now<pending_until

func cue(a:Person,now:float)->String:
	if continuing(a,now):return QUESTIONS[pending_key]
	return "Поболтать"

func eligible(a:Person)->bool:
	# Leave the road and active vehicles clear. These people still respond
	# to the short V greeting and a request for directions.
	return a and not a.young and not a.off and a.role not in ["bike","cross","skate"] and stories.has(a.voice)

func suitable(key:String,p,a:Person,interests:Array)->float:
	var matches:=key.trim_prefix("ch_") in interests
	match key:
		"ch_am":return .83 if p.hour>=5. and p.hour<10.5 else -1.
		"ch_pm":return .83 if p.hour>=17.5 and p.hour<22.5 else -1.
		"ch_rain":return 1.41 if p.models.rain>.29 else -1.
		"ch_cold","ch_snow":return 1.41 if p.models.winter>.53 else -1.
		"ch_sky":return .83 if p.hour>=6. and p.hour<19. and p.models.rain<.12 else -1.
		"ch_hot":return .62 if p.models.cool<.12 and p.models.rain<.08 and p.hour>=11. and p.hour<17. else -1.
		"ch_pond":return 1. if a.xz.distance_squared_to(Vector2(593.,66.))<85.*85. or a.role=="angler" else -1.
		"ch_chess","ch_fish","ch_cup","ch_pet","ch_dog","ch_seed","ch_music","ch_family","ch_ride","ch_run","ch_read","ch_wait","ch_granny":
			return 1.68 if matches else -1.
		"ch_skates":matches=matches or p.models.winter>.37
		"ch_star":matches=matches or p.hour>=19.
	return 1.47 if matches else (.73 if key in QUESTIONS else .24)

func choose(p,a:Person,secrets)->String:
	if not eligible(a):return ""
	if continuing(a,p.local_seconds):return SPECIAL.get(pending_key,pending_key+"2")
	var special:String=secrets.line(p,a)
	if special!="" and not specials.has(str(a.uid)+special):return special
	var interests:Array=INTERESTS.get(a.role,[])
	var best:=-INF
	var choice:=""
	for key:String in stories[a.voice]:
		var affinity:=suitable(key,p,a,interests)
		if affinity<.0:continue
		# Distinct people with the same voice favour different topics. Play
		# unheard material before revisiting even a high-affinity anecdote.
		var style:=fposmod((key.hash()%1009)*(.001+.113*a.beat)+a.uid*.618,1.)
		var score:=affinity+style*.92
		var last:int=heard.get(a.voice+"/"+key,0)
		if last>0:score-=4.+maxf(.0,7.-(turn-last))
		if a.uid in previous and previous[a.uid]==key:score-=20.
		if score>best:
			best=score
			choice=key
	return choice

func remember(a:Person,key:String,now:float,length:float)->void:
	turn+=1
	if key.begins_with("ch_") and not key.ends_with("2"):
		previous[a.uid]=key
		var id:=a.voice+"/"+key
		# Reinsertion moves a repeated anecdote to the end of the ordered
		# save list. Its size stays bounded by the number of recordings.
		heard.erase(id)
		heard[id]=turn
	elif key.ends_with("_known") or key.ends_with("_clue"):specials[str(a.uid)+key]=true
	reset()
	if key in QUESTIONS:
		pending_id=a.uid
		pending_key=key
		pending_until=now+length+10.

func exchange(a:Person,b:Person,now:float)->String:
	var list:Array=responses.get(a.voice+"/"+b.voice,[])
	for key:String in list:
		if now>=float(prompts.get(key,-1.)):return key
	return ""
