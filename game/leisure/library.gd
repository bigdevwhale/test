extends RefCounted
## Only the cleaned text and reading positions are kept. No original file paths.
const Importer:=preload("res://game/leisure/ebook.gd")
const EXAMPLE:="morning"
const STORY:="""В семь утра город был так тих, что я услышал, как у велосипеда в соседнем дворе щёлкнула подножка.

Дед выкатил его из тени. Ладонью проверил переднюю шину и позвал меня. На багажнике под резинкой лежала маленькая синяя книжка.

— Куда поедем?
— До первой скамейки.

До первой скамейки было шагов сорок. Мы прошли мимо неё. У второй ещё блестели на солнце капли. На третьей сидел кто-то с собакой, и мы опять проехали мимо.

Внизу, за берёзами, открылось озеро. Половина воды ещё лежала в тени. Возле мостика старик в клетчатой рубахе терпеливо освобождал крючок от травы.

Дед спешился. Слышно было, как шины шуршат по мелкому песку. Мы поставили велосипед у дерева и сели там же, прямо на тёплую траву.

— А скамейка? — спросил я.

Он показал на тот берег. Под ивой, у самой воды, стояла наша старая зелёная скамейка.

— Вот теперь её хорошо видно.

Дед протянул мне книжку. Посередине между страницами лежал сухой берёзовый лист. Впервые за всё лето мы никуда не опаздывали."""
var dir:="user://reading/"
var index:=[]
var selected:=EXAMPLE
var pt:=25
var dark:=false
var current:=""
var text:=""
var dirty:=false
var bookmarks:={}
var previous:={}
var place:=0
var io_error:=""

func _init(folder:="user://reading/")->void:
	dir=folder
	index=[{"title":"На том берегу","author":"Рассказ для прогулки","id":EXAMPLE,"format":"Текст"}]
	if not FileAccess.file_exists(dir+"shelf.json"):return
	var f:=FileAccess.open(dir+"shelf.json",FileAccess.READ)
	if not f or f.get_length()>1024*1024:return
	var parser:=JSON.new()
	if parser.parse(f.get_as_text())!=OK or not parser.data is Dictionary:return
	var data:Dictionary=parser.data
	if data.get("books") is Array:
		for b in data.books:
			if not b is Dictionary or not valid_id(b.get("id","")):continue
			if b.get("title") is String and b.get("author") is String and b.get("format") is String and FileAccess.file_exists(path_for(b.id)):
				index.append(b)
	if data.get("positions") is Dictionary:bookmarks=data.positions
	if data.get("steps") is Dictionary:previous=data.steps
	if data.get("selected") is String and has(data.selected):selected=data.selected
	if data.get("size") is float:pt=clampi(int(data.size),19,40)
	if data.get("night") is bool:dark=data.night

static func valid_id(id)->bool:
	return id is String and id.length()==24 and id.is_valid_hex_number(false) and not id.begins_with("-") and not id.begins_with("+")

func path_for(id:String)->String:
	return dir+id+".txt"

func record(id:String)->Dictionary:
	for b:Dictionary in index:
		if b.id==id:return b
	return {}

func has(id:String)->bool:
	return not record(id).is_empty()

func cache(name_:String,s:String)->bool:
	var location:=ProjectSettings.globalize_path(dir)
	if DirAccess.make_dir_recursive_absolute(location)!=OK:return false
	var f:=FileAccess.open(dir+name_+".tmp",FileAccess.WRITE)
	if not f:return false
	f.store_string(s)
	f.flush()
	var ok:=f.get_error()==OK
	f.close()
	return ok and DirAccess.rename_absolute(location.path_join(name_+".tmp"),location.path_join(name_))==OK

func save()->bool:
	var rows:=index.slice(1)
	var data:={"selected":selected,"size":pt,"night":dark,"books":rows,"positions":bookmarks,"steps":previous}
	if not cache("shelf.json",JSON.stringify(data)):
		io_error="Не удалось сохранить закладку на диске"
		return false
	dirty=false
	io_error=""
	return true

func open(id:String)->bool:
	if not has(id):return false
	if current==id and not text.is_empty():return true
	var next:=STORY
	if id!=EXAMPLE:
		if not valid_id(id):return false
		var file:=FileAccess.open(path_for(id),FileAccess.READ)
		if not file or file.get_length()>34*1024*1024:return false
		next=file.get_as_text()
	if next.is_empty():return false
	selected=id
	current=id
	text=next
	place=clampi(int(bookmarks.get(id,0)),0,text.length()-1)
	dirty=true
	return true

func accept(result:Dictionary)->String:
	if result.has("error"):return result.error
	var id:String=result.id
	if not valid_id(id):return "Не удалось открыть книгу"
	if not has(id):
		if index.size()>=201:return "На полке уже 200 книг. Освободите место для новой."
		if not cache(id+".txt",result.text):return "Не удалось сохранить текст на компьютере"
		index.insert(1,{"title":result.title,"author":result.author,"id":id,"format":result.format,"length":result.text.length()})
	if not open(id):return "Не удалось прочитать сохранённый текст"
	if not save():return io_error
	return ""

func forget(id:String)->bool:
	# Called only on explicit second click on 'Remove from shelf'. Never delete
	# an imported file, only our own plain-text cache in the library directory.
	if not valid_id(id) or not has(id):return false
	if DirAccess.remove_absolute(ProjectSettings.globalize_path(path_for(id)))!=OK:return false
	index.erase(record(id))
	bookmarks.erase(id)
	previous.erase(id)
	if selected==id:open(EXAMPLE)
	return save()

func percent(id:String)->float:
	var total:=int(record(id).get("length",STORY.length()))
	return clampf(float(bookmarks.get(id,0))/maxi(total,1),0.,1.)

func move(offset:int,forward:=false)->void:
	var target:=clampi(offset,0,maxi(text.length()-1,0))
	if target==place:return
	if forward and target>place:
		var stack:Array=previous.get(current,[])
		stack.append(place)
		if stack.size()>36:stack.pop_front()
		previous[current]=stack
	place=target
	bookmarks[current]=place
	dirty=true

func back()->int:
	var stack:Array=previous.get(current,[])
	while not stack.is_empty():
		var old:=int(stack.pop_back())
		if old<place and old>=0:return old
	return -1

func jump(pos:int)->void:
	previous.erase(current)
	var k:=clampi(pos,0,text.length()-1)
	if k>0 and text[k-1]!=" " and text[k-1]!="\n":
		var idx:=maxi(text.rfind(" ",k-1),text.rfind("\n",k-1))
		if idx>=0 and idx>=k-80:k=idx+1
	move(k)
