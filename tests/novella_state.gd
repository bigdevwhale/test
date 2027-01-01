extends SceneTree
## Every play order, first read, final cut and interruption.
const Ledger=preload("res://game/stories/journal.gd")
const S=preload("res://game/ui/summer.gd")
const Save=preload("res://game/leisure/walk_save.gd")
const P=Ledger.Program
var checks:=0
var failed:=0
var branches:=0
var orders:=0

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		if failed<8:push_error(what)
		failed+=1

func _initialize()->void:
	run.call_deferred()

func verify(j:Ledger,id:String,part:int,a:int,b:int)->void:
	check(j.at(id)==part,"phase")
	if part in Ledger.LETTERS:
		var paper:=j.page(id)
		check(paper.size()==3 and paper[1].length()>20,"missing page")
		check(j.read_page(id,a if part==3 else b if part==7 else -1),"page not read")
	else:
		check(j.solved(id) and not j.solved(id),"double completion")

func test_order(order:Array)->void:
	orders+=1
	for branch in 256:
		var j:=Ledger.new()
		var expected:={}
		for i in order.size():
			var id:String=order[i]
			var a:=(branch>>(2*i))&1
			var b:=(branch>>(2*i+1))&1
			j.resume(id)
			for part in range(1,9):
				if branch<4:
					var d:=j.checkpoint()
					j.restore(JSON.parse_string(JSON.stringify(d)))
					check(j.checkpoint()==d,"JSON roundtrip")
				verify(j,id,part,a,b)
			expected[id]=[a,b]
			check(j.decisions()==expected,"player's cut changed")
			check(j.unlocked()==(i==3),"screening gate")
			check(j.readable(id).size()==5,"letters")
		j.restart(order[0])
		check(j.decisions()==expected and j.unlocked(),"replay lost complete film")
		j.resume(order[0])
		for i in range(1,9):verify(j,order[0],i,1,1)
		expected[order[0]]=[1,1]
		check(j.decisions()==expected,"replacement cut")
		branches+=1

func permutations(queue:Array,left:Array)->void:
	if left.is_empty():
		test_order(queue)
		return
	for id:String in left:
		var next:=left.duplicate()
		next.erase(id)
		permutations(queue+[id],next)

func run()->void:
	var j:=Ledger.new()
	for raw in [{},{"active":[],"watched":true},{"plate":null},{"echo":{"step":true,"b":"1","print":7}},{"ticket":{"step":-1}},{"beacon":{"step":INF,"a":NAN}},{"plate":{"step":8,"b":-2}}]:
		j.restore(raw)
		check(j.found()==0 and j.active=="" and not j.watched,"bad state accepted")
	j.restore({"active":"plate","plate":{"step":9}})
	check(j.at("plate")==3 and not j.read_page("plate",2),"missing choice invented")
	j.restore({"active":"echo","echo":{"step":9,"a":1}})
	check(j.at("echo")==7 and not j.read_page("echo",-1),"missing final answer")
	j.restore({})
	j.resume("echo")
	check(j.read_page("echo") and j.solved("echo"),"paper")
	j.resume("beacon")
	j.pause()
	check(j.at("echo")==3 and j.at("beacon")==1,"threads lost")
	var file:="res://build/novellas/state_%s.json"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute("res://build/novellas")
	var legacy:={"stories":{"old":1},"seen":{"Старый снимок":true}}
	check(Save.write(legacy,file)==OK,"legacy write")
	var raw:=Save.read(file)
	raw.novellas=j.checkpoint()
	check(Save.write(raw,file)==OK,"copy on write")
	var other:=Save.read(file)
	j.restore(other.novellas)
	print("Existing ",other.stories," / ",other.seen," / echo ",j.at("echo"))
	check(other.stories.size()==1 and other.stories.old==1,"existing stories lost")
	check(other.seen==legacy.seen,"postcards lost")
	check(j.at("echo")==3,"unread page lost")
	for tail in ["",".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(file+tail))
	for id:String in P.IDS:
		var book:Dictionary=P.CAST[id]
		print(id," title ",S.width(book.name,53,620,true,-1)," description lines ",S.lines_for(book.hook,1250.,30,480,true).size())
		check(S.width(book.name,53,620,true,-1)<754.,"film gate")
		for a in 2:
			for b in 2:
				for part in Ledger.LETTERS:
					var story:=P.page(id,part,a,b)
					check(S.lines_for(story[1],889.,24,450,true).size()*34.44<392.,"letter clipped")
					check(S.width(story[0],39,665,true)<777.,"long title")
				check(S.lines_for(book.ends[b][1],1250.,30,480,true).size()<=3,"ending clipped")
	permutations([],P.IDS)
	print("Story state ",orders," orders, ",branches," endings, ",checks," checks, ",failed," problems")
	quit(1 if failed>0 else 0)
