extends RefCounted
## Local text importer. ZIP entries are read in memory in the publication's spine
## order. Nothing from a book becomes a scene, a resource path, HTML or BBCode.
const MB:=1024*1024
const PLAIN_LIMIT:=16*MB
const ARCHIVE_LIMIT:=64*MB
const SECTION_LIMIT:=12*MB
const MARKUP_LIMIT:=36*MB
const CP1251:="ЂЃ‚ѓ„…†‡€‰Љ‹ЊЌЋЏђ‘’“”•–—�™љ›њќћџ ЎўЈ¤Ґ¦§Ё©Є«¬­®Ї°±Ііґµ¶·ё№є»јЅѕї"
var failure:=""
var title:=""
var author:=""
var archive:=ZIPReader.new()
var compressed:={}
var budget:=MARKUP_LIMIT
var chapters:=PackedStringArray()
var taken:=0

static func decode(data:PackedByteArray)->String:
	var n:=data.size()
	if n<1:return ""
	if n>1 and data.decode_u16(0) in [0xfeff,0xfffe]:
		if data.decode_u16(0)==0xfffe:
			data=data.slice(2,n-(n%2))
			data.bswap16()
		return data.get_string_from_utf16().trim_prefix("\ufeff")
	# Older Russian plain texts and FictionBook editions often use Windows-1251.
	var legacy:=false
	var j:=0
	var count:=0
	while j<mini(16384,n):
		var code:=data[j]
		if code==0:return ""
		if count>0:
			if code<128 or code>191:legacy=true;break
			count-=1
		elif code>=128:
			if code<194 or code>244:legacy=true;break
			count=1 if code<=223 else 2 if code<240 else 3
		j+=1
	if not legacy and (j<n or count==0):return data.get_string_from_utf8().trim_prefix("\ufeff")
	var chars:=PackedInt32Array()
	chars.resize(n)
	for i in n:
		var b:=data[i]
		chars[i]=b if b<128 else CP1251.unicode_at(b-128) if b<192 else 1040+b-192
	return chars.to_byte_array().get_string_from_utf32()

static func plain(s:String)->String:
	return s.replace("\r\n","\n").replace("\r","\n").replace("\t","    ").replace("\u00ad","").replace("\u200b","").strip_edges()

static func short(s:String)->String:
	return plain(s).replace("\n"," ").left(164)

func fail(s:String)->Dictionary:
	failure=s
	return {"error":s}

func content(path:String)->Dictionary:
	var input:=FileAccess.open(path,FileAccess.READ)
	if not input:return fail("Файл не открылся. Проверьте, что он доступен на компьютере.")
	var ext:=path.get_extension().to_lower()
	var size:=input.get_length()
	var limit:=ARCHIVE_LIMIT if ext=="epub" else PLAIN_LIMIT
	if ext not in ["txt","fb2","epub"]:return fail("Выберите книгу в формате TXT, FB2 или EPUB.")
	if size>limit:return fail("Размер файла превышает %d МБ."%int(limit/MB))
	if size<1:return fail("Этот файл пуст.")
	if ext=="epub":
		var ok:=index_zip(input)
		input.close()
		if not ok or archive.open(path)!=OK:return fail("Не удалось прочитать EPUB. Нужна книга без защиты в обычном формате ZIP.")
		epub()
		archive.close()
	else:
		var decoded:=decode(input.get_buffer(size))
		input.close()
		if ext=="fb2":markup(decoded,true)
		else:append(plain(decoded))
	if not failure.is_empty():return fail(failure)
	var full:=plain("\n\n".join(chapters))
	if full.is_empty():return fail("В файле нет доступного текста. Книги из одних изображений пока не поддерживаются.")
	if title.is_empty():title=path.get_file().get_basename().replace("_"," ")
	return {"title":short(title),"author":short(author),"text":full,"id":full.sha256_text().left(24),"format":ext.to_upper()}

func append(s:String)->void:
	var part:=s.strip_edges()
	if part.is_empty():return
	taken+=part.length()
	if taken>8*MB:
		failure="Книга больше восьми миллионов знаков. Выберите отдельный том."
		return
	chapters.append(part)

# Validate the entry count, packed and unpacked sizes before calling ZIPReader.
# Entries stay in memory, including on systems with a writable res:// directory.
func index_zip(input:FileAccess)->bool:
	var n:=input.get_length()
	if n<22:return false
	var start:=maxi(0,n-65557)
	input.seek(start)
	var tail:=input.get_buffer(n-start)
	var pos:=tail.size()-22
	while pos>=0:
		if tail[pos]==80 and tail.decode_u32(pos)==0x06054b50 and tail.decode_u16(pos+20)==tail.size()-pos-22:break
		pos-=1
	if pos<0 or tail.decode_u32(pos+4)!=0:return false
	var num:=tail.decode_u16(pos+10)
	if num>8192 or num<2 or num!=tail.decode_u16(pos+8):return false
	var offset:=tail.decode_u32(pos+16)
	var span:=tail.decode_u32(pos+12)
	if span>5*MB or offset+span!=start+pos:return false
	input.seek(offset)
	var index:=input.get_buffer(span)
	if index.size()!=span:return false
	pos=0
	for i in num:
		if pos+46>span or index.decode_u32(pos)!=0x02014b50:return false
		var bytes:=index.decode_u16(pos+28)
		var stop:=pos+46+bytes+index.decode_u16(pos+30)+index.decode_u16(pos+32)
		if bytes==0 or bytes>1024 or stop>span:return false
		var key:=index.slice(pos+46,pos+46+bytes).get_string_from_utf8()
		if key.is_empty() or compressed.has(key):return false
		var read_size:=index.decode_u32(pos+24)
		if (index.decode_u16(pos+8)&1)!=0:read_size=-1
		if index.decode_u32(pos+20)>offset or index.decode_u32(pos+42)>=offset:return false
		compressed[key]=read_size
		pos=stop
	return pos==span

func extract(key:String,max_bytes:=SECTION_LIMIT)->String:
	if not failure.is_empty():return ""
	if not compressed.has(key):return ""
	var n:=int(compressed[key])
	if n<0 or n>max_bytes or n>budget:
		failure="Раздел книги защищён или слишком велик для чтения."
		return ""
	budget-=n
	var bytes:=archive.read_file(key)
	if bytes.size()!=n:
		failure="Файл книги повреждён. Не удалось прочитать раздел."
		return ""
	return decode(bytes)

static func xml(s:String)->XMLParser:
	var p:=XMLParser.new()
	if s.strip_edges().is_empty() or p.open_buffer(s.to_utf8_buffer())!=OK:return null
	return p

static func tag(p:XMLParser)->String:
	return p.get_node_name().get_slice(":",p.get_node_name().count(":")).to_lower()

static func attr(p:XMLParser,key:String)->String:
	return p.get_named_attribute_value_safe(key)

func epub()->void:
	var root:=""
	var container:=xml(extract("META-INF/container.xml",MB))
	if not container:return
	while container.read()==OK:
		if container.get_node_type()==XMLParser.NODE_ELEMENT and tag(container)=="rootfile":
			root=attr(container,"full-path")
			break
	if root.is_empty():return
	var package:=xml(extract(root,2*MB))
	if not package:return
	var items:={}
	var spine:=PackedStringArray()
	var field:=""
	while package.read()==OK:
		match package.get_node_type():
			XMLParser.NODE_ELEMENT:
				field=tag(package)
				if field=="item" and attr(package,"media-type") in ["application/xhtml+xml","text/html","application/xml"]:
					var href:=attr(package,"href").get_slice("#",0).uri_decode()
					var key:=root.get_base_dir().path_join(href).simplify_path()
					items[attr(package,"id")]=key
				elif field=="itemref" and attr(package,"linear")!="no":
					spine.append(attr(package,"idref"))
			XMLParser.NODE_ELEMENT_END:field=""
			XMLParser.NODE_TEXT:
				if field=="title" and title.is_empty():title=short(package.get_node_data())
				if field=="creator" and author.is_empty():author=short(package.get_node_data())
	if spine.is_empty():return
	for id in spine:
		if failure!="":return
		if not items.has(id):continue
		var s:=extract(items[id])
		if not s.is_empty():markup(s,false)

static func clean(s:String)->String:
	var result:=s.replace("\r"," ").replace("\t"," ").replace("\n"," ").replace("\u00a0"," ").strip_edges()
	while result.contains("  "):result=result.replace("  "," ")
	return result

func markup(s:String,fb2:bool)->void:
	var entities:={"&nbsp;":" ","&ndash;":"–","&mdash;":"—","&hellip;":"…","&laquo;":"«","&raquo;":"»","&shy;":""}
	for symbol in entities:s=s.replace(symbol,entities[symbol])
	var p:=xml(s)
	if not p:return
	var body:=false
	var info:=false
	var in_author:=false
	var metadata:=""
	var crew:=PackedStringArray()
	var skip:=""
	var row:=PackedStringArray()
	var lines:=PackedStringArray()
	while p.read()==OK:
		match p.get_node_type():
			XMLParser.NODE_ELEMENT:
				var k:=tag(p)
				if skip!="":continue
				if k in ["script","style","binary","svg","nav","audio","video","head","noscript","object"]:
					if not p.is_empty():skip=k
					continue
				if k=="body":
					if fb2 and attr(p,"name")=="notes":break
					body=true
				if fb2 and not body:
					if k=="title-info":info=true
					if info and k=="author" and author=="":in_author=true
					metadata=k
				if body and k in ["br","empty-line","p","div","section","li","v","tr","h1","h2","h3","h4","h5","h6","blockquote"]:
					if not row.is_empty():
						var line:=clean("".join(row))
						if not line.is_empty():lines.append(line)
						row.clear()
					if k=="empty-line":lines.append("")
			XMLParser.NODE_TEXT, XMLParser.NODE_CDATA:
				if skip!="":continue
				var words:=p.get_node_data()
				if body:row.append(words)
				elif fb2 and info:
					if metadata=="book-title":title+=short(words)
					if in_author and metadata in ["first-name","last-name","middle-name","nickname"]:crew.append(short(words))
			XMLParser.NODE_ELEMENT_END:
				var k:=tag(p)
				if skip!="":
					if k==skip:skip=""
					continue
				if k=="body":body=false
				if k=="title-info":info=false
				if in_author and k=="author":
					author=" ".join(crew)
					in_author=false
				metadata=""
				if body and k in ["p","v","li","h1","h2","h3","h4","h5","h6","blockquote","tr"] and not row.is_empty():
					var line:=clean("".join(row))
					if not line.is_empty():lines.append(line)
					row.clear()
	if not row.is_empty():lines.append(clean("".join(row)))
	append("\n".join(lines))
