extends RefCounted
## Small engraved marks. They are drawn as vectors in white and grey, baked at
## the size they appear on screen and tinted by the caller, so every edge is
## smooth and the modelling survives in any colour.
const HEAD:="<svg xmlns='http://www.w3.org/2000/svg' width='64' height='64' viewBox='0 0 64 64'>"
## The oil monument: five plumes of three steel ribs over the bronze frieze.
const MONUMENT:="""<defs><linearGradient id='f' x1='0' y1='0' x2='1' y2='0'>
<stop offset='0' stop-color='#fff'/><stop offset='1' stop-color='#b9b9b9'/></linearGradient></defs>
<g fill='none' stroke='#8e8e8e' stroke-width='2.5'>
<path d='M30 50C30 32 28.6 20 23.6 9.5'/><path d='M32 50C32 32 30.6 19 26 8'/>
<path d='M34 50C34 32 35.4 20 40.4 9.5'/><path d='M32 50C32 32 33.4 19 38 8'/></g>
<g fill='none' stroke-width='2.35'>
<path stroke='#ffffff' d='M27.4 50C27.4 34 24.4 24 13.6 13.4'/>
<path stroke='#d6d6d6' d='M29.2 50C29.2 32 26.2 21.6 15.2 10.6'/>
<path stroke='#f4f4f4' d='M31 50C31 31 27.6 19.6 17.8 9.6'/>
<path stroke='#c4c4c4' d='M36.6 50C36.6 34 39.6 24 50.4 13.4'/>
<path stroke='#e9e9e9' d='M34.8 50C34.8 32 37.8 21.6 48.8 10.6'/>
<path stroke='#cfcfcf' d='M33 50C33 31 36.4 19.6 46.2 9.6'/></g>
<path stroke='#fff' stroke-width='2.5' d='M29.5 50V5.4'/><path stroke='#e2e2e2' stroke-width='2.6' d='M32 50V2.4'/>
<path stroke='#c6c6c6' stroke-width='2.5' d='M34.5 50V4.4'/>
<rect x='11' y='48.6' width='42' height='6.6' rx='.9' fill='url(#f)'/>
<path d='M14.5 53.4l2.6-3 2.6 3zM22.5 53.4l2.6-3 2.6 3zM30.5 53.4l2.6-3 2.6 3zM38.5 53.4l2.6-3 2.6 3zM46 53.4l2.4-3 2.4 3z' fill='#000' fill-opacity='.3'/>
<rect x='22' y='56.8' width='20' height='1.9' fill='#a8a8a8'/><rect x='17' y='59.6' width='30' height='2.2' rx='.6' fill='#d2d2d2'/>"""
## The brick lighthouse on the lower pond.
const LIGHTHOUSE:="""<defs><linearGradient id='t' x1='0' y1='0' x2='1' y2='0'>
<stop offset='0' stop-color='#fff'/><stop offset='.55' stop-color='#ececec'/><stop offset='1' stop-color='#9d9d9d'/></linearGradient>
<linearGradient id='l' x1='0' y1='0' x2='1' y2='0'><stop offset='0' stop-color='#fff' stop-opacity='0'/><stop offset='1' stop-color='#fff' stop-opacity='.75'/></linearGradient>
<linearGradient id='r' x1='0' y1='0' x2='1' y2='0'><stop offset='0' stop-color='#fff' stop-opacity='.75'/><stop offset='1' stop-color='#fff' stop-opacity='0'/></linearGradient></defs>
<path d='M26 14.6L4 9.6V21.4L26 16.8z' fill='url(#l)'/><path d='M38 14.6L60 9.6V21.4L38 16.8z' fill='url(#r)'/>
<path d='M26.2 24h11.6L41.4 53.6H22.6z' fill='url(#t)'/>
<path d='M25.3 31.4h13.4l.72 6H24.6zM23.9 43.2h16.2l.72 6H23.2z' fill='#000' fill-opacity='.42'/>
<path d='M30.3 53.6v-3.4a1.7 1.7 0 0 1 3.4 0v3.4z' fill='#000' fill-opacity='.6'/>
<path d='M30.9 29.6v-2.1a1.1 1.1 0 0 1 2.2 0v2.1zM30.9 41.8v-2.1a1.1 1.1 0 0 1 2.2 0v2.1z' fill='#000' fill-opacity='.55'/>
<path d='M22.4 21.4h19.2l-1.5 2.9H23.9z' fill='#f4f4f4'/>
<path d='M23 21.4v-3.4h3M41 21.4v-3.4h-3M23 18.2h18' fill='none' stroke='#d8d8d8' stroke-width='.9'/>
<path d='M27 11h10v10.2H27z' fill='#fff' fill-opacity='.3'/><circle cx='32' cy='15.8' r='2.9' fill='#fff'/>
<path d='M27.3 11v10.2M36.7 11v10.2' stroke='#e6e6e6' stroke-width='1.3'/>
<path d='M25 11.3C27.6 9.6 30.4 7.4 32 4.4C33.6 7.4 36.4 9.6 39 11.3z' fill='url(#t)'/><path d='M32 1.6v3.4' stroke='#fff' stroke-width='1.1'/>"""
## One brushed wave, full in its crest and fine at both ends.
const WAVE:="<path fill='#fff' d='M2 33C8 27 13 25.5 18 28.5C23 31.6 27.5 33 33 29.5C38 26.2 43 26 48 29C53 31.8 57 32 62 29C58 34.6 52.4 36.4 46.8 33.6C42 31.2 38.6 31.6 34.4 34.4C28.6 38.2 22.4 37 17 33.4C12 30.2 8 30.6 2 33Z'/>"
## Water on the map: three waves, sturdy enough for a small round sign.
const WATER:="""<g fill='none' stroke='#fff' stroke-linecap='round'>
<path stroke-width='5.4' d='M19 17C24 11.5 29 11.5 34 15.5S44 19.5 50 14'/>
<path stroke-width='6.2' d='M7 33.5C13 26.5 19 26.5 25.5 31.5S38 36.5 44 31.5S53 27.5 57 30'/>
<path stroke-width='5.4' d='M14 50C19 44.5 24 44.5 29 48.5S39 52.5 45 47'/></g>"""
static var baked:Dictionary={}

static func draw(c:CanvasItem,mark:String,centre:Vector2,side:float,col:Color,zoom:=1.)->void:
	# Twice the real pixels: the linear filter then averages four exactly.
	var px:=side*zoom
	if c.is_inside_tree():px*=c.get_viewport().get_final_transform().get_scale().x
	var wide:=clampi(ceili(px)*2,16,1024)
	var id:=[mark,wide]
	if not baked.has(id):
		if baked.size()>60:baked.clear()
		var picture:=Image.new()
		var source:String={"monument":MONUMENT,"lighthouse":LIGHTHOUSE,"wave":WAVE,"water":WATER}[mark]
		if picture.load_svg_from_string(HEAD+source+"</svg>",wide/64.)!=OK:return
		picture.fix_alpha_edges()
		baked[id]=ImageTexture.create_from_image(picture)
	c.draw_texture_rect(baked[id],Rect2(centre-Vector2.ONE*side*.5,Vector2.ONE*side),false,col)
