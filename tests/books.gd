extends SceneTree
# Offline book fixtures. Every write is confined to the test process' user directory.
const Book:=preload("res://game/leisure/ebook.gd")
const Shelf:=preload("res://game/leisure/library.gd")
var problems:=[]
var checks:=0
var folder:=""

func verify(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		problems.append(msg)
		printerr("BOOK ERROR ",msg)

func write_file(path:String,data:PackedByteArray)->String:
	var f:=FileAccess.open(folder+path,FileAccess.WRITE)
	f.store_buffer(data)
	f.close()
	return folder+path

func epub(path:String,documents:Dictionary)->String:
	var zip:=ZIPPacker.new()
	zip.open(folder+path)
	for doc:String in documents:
		zip.start_file(doc)
		zip.write_file(documents[doc].to_utf8_buffer())
		zip.close_file()
	zip.close()
	return folder+path

func _initialize()->void:
	folder="user://reading_test_%d/"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var utf:="  По улице\r\n\nДорога к реке. Ещё строка…"
	var simple:=Book.new().content(write_file("Книга.txt",utf.to_utf8_buffer()))
	verify(simple.get("title","")=="Книга" and simple.get("text","")=="По улице\n\nДорога к реке. Ещё строка…","TXT UTF-8 CRLF")
	var raw:=PackedByteArray([0xe5,0xf9,0xb8,0x20,0xab,0xc0,0xdf,0xbb])
	verify(Book.decode(raw)=="ещё «АЯ»","CP1251 "+Book.decode(raw))
	var utf16:=("\ufeff"+utf).to_utf16_buffer()
	verify(Book.decode(utf16)==utf,"UTF-16LE")
	utf16.bswap16()
	verify(Book.decode(utf16)==utf,"UTF-16BE")
	var fb:='<?xml version="1.0"?><FictionBook><description><title-info><book-title>Утро у воды</book-title><author><first-name>Анна</first-name><last-name>Рябина</last-name></author><annotation><p>Описание только</p></annotation></title-info></description><body><section><title><p>Озеро</p></title><p>Первая <emphasis>волна</emphasis>.</p><p>Белая &amp; синяя.</p></section></body><binary>secret</binary></FictionBook>'
	var fiction:=Book.new().content(write_file("Сборник.FB2",fb.to_utf8_buffer()))
	print("FB2 ",fiction)
	verify(fiction.get("title")=="Утро у воды" and fiction.get("author")=="Анна Рябина","FB2 metadata")
	verify(fiction.get("text")=="Озеро\nПервая волна.\nБелая & синяя.","FB2 mixed")
	var docs:={"mimetype":"application/epub+zip",
	"META-INF/container.xml":'<container><rootfiles><rootfile full-path="Book/volume.opf"/></rootfiles></container>',
	"Book/volume.opf":'<package><metadata><dc:title>Ручей</dc:title><dc:creator>Лена</dc:creator></metadata><manifest><item id="b" href="Text/02.xhtml" media-type="application/xhtml+xml"/><item id="a" href="Text/01%20bank.xhtml" media-type="application/xhtml+xml"/><item id="c" href="Text/side.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="a"/><itemref idref="c" linear="no"/><itemref idref="b"/></spine></package>',
	"Book/Text/02.xhtml":'<html><head><title>Часть 2</title></head><body><h2>Вторая</h2><p>За мостом<br/>глубже.</p><script>this is not text</script></body></html>',
	"Book/Text/side.xhtml":'<html><body>НЕ ОСНОВНОЙ ТЕКСТ</body></html>',
	"Book/Text/01 bank.xhtml":'<html><body><b>Первая</b><p>Лес &mdash; это <i>море</i>.</p></body></html>'}
	var publication:=Book.new().content(epub("Утро.epub",docs))
	print("EPUB ",publication)
	verify(publication.get("title")=="Ручей" and publication.get("author")=="Лена","EPUB metadata")
	verify(publication.get("text")=="Первая\nЛес — это море.\n\nВторая\nЗа мостом\nглубже.","spine")
	var invalid:=Book.new().content(write_file("сбой.epub",fb.to_utf8_buffer()))
	verify(invalid.has("error"),"malformed ZIP")
	verify(Book.new().content(write_file("text.txt",PackedByteArray())).has("error"),"empty input")
	var lib:=Shelf.new(folder)
	verify(lib.open(Shelf.EXAMPLE) and lib.text.length()>250,"story")
	if not fiction.has("error"):
		verify(lib.accept(fiction)=="","cache")
		verify(lib.accept(fiction)=="" and lib.index.size()==2,"duplicate")
		lib.move(5,true)
		lib.move(14,true)
		lib.pt=31
		lib.dark=true
		verify(lib.save(),"store")
		lib=Shelf.new(folder)
		verify(lib.selected==fiction.id and lib.open(fiction.id) and lib.text==fiction.text,"reload")
		verify(lib.place==14 and lib.back()==5 and lib.pt==31 and lib.dark,"resume")
		verify(not lib.forget("../file") and not lib.forget(Shelf.EXAMPLE),"id guard")
		verify(lib.forget(fiction.id) and lib.index.size()==1 and lib.selected==Shelf.EXAMPLE,"forget")
		verify(FileAccess.file_exists(folder+"Сборник.FB2"),"preserve original")
	var dir:=DirAccess.open(folder)
	for item in dir.get_files():dir.remove(item)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(folder))
	print("Books ",checks," checks, ",problems.size()," problems")
	quit(0 if problems.is_empty() else 1)
