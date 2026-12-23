extends RefCounted

# Each glyph is one or more rounded strokes on a 10 x 10 grid.
# Identical labels keep the same silhouette across menus, tabs and notifications.
const SIGNS=[
	[[1,2,8,2,3,7,9,8]],
	[[1,5,5,1,9,5,5,9,1,5,9,5]],
	[[1,8,1,3,5,6,9,3,9,8],[5,0]],
	[[2,1,8,2,3,6,3,9],[8,7]],
	[[2,3,8,3,6,6,9,9,2,8,4,6,2,3]],
	[[1,2,2,6,5,7,7,5,7,2],[9,0]],
	[[1,4,4,3,5,6,7,3,9,4],[8,8]],
	[[3,1,8,2,7,5,3,6,3,9,8,9],[1,3]],
	[[1,7,4,2,9,8,1,7]],
	[[1,4,4,1,7,2,7,4,4,6],[4,9],[9,6]],
	[[2,1,2,6,6,7,8,4,7,1],[5,2],[5,9]],
	[[1,3,8,2,5,6,2,6,3,3],[8,8]],
	[[1,7,2,4,5,3,8,5,8,7,5,9,2,8,1,7],[4,0],[8,0]],
	[[2,2,7,3,4,5,7,7,1,8],[9,2]],
	[[1,1,2,8,8,7],[6,4,9,4]],
	[[1,5,5,2,8,5,5,8,1,5],[9,1]],
	[[2,8,6,9,6,6,3,4,4,1,8,1],[1,2]],
	[[1,4,9,4],[3,2,3,7,7,7,7,4]],
	[[2,3,7,1,5,5,9,7,2,8,5,5,2,3]],
	[[2,4,4,7,7,5],[6,2],[9,1]],
	[[1,8,5,7,6,4,4,2,2,4,3,5],[9,3,9,6],[8,9]],
	[[1,3,9,3,8,7,2,7,1,3],[5,4,5,6]],
	[[1,2,5,4,9,1],[5,4,5,9],[1,7],[9,7]],
	[[1,2,8,2,7,8,1,8],[1,5,4,5]],
	[[1,3,3,1,6,3,3,6,1,3],[7,7,9,6]],
	[[1,3,3,3,3,8,1,8],[6,7,8,2],[9,8]],
]
var glyphs=[]
var host

func _init(ui):
	host=ui
	for symbol in SIGNS:
		var glyph=[]
		for stroke in symbol:
			var points=PackedVector2Array()
			for k in range(0,stroke.size(),2):
				points.append(Vector2(stroke[k]-5,stroke[k+1]-5)*.1)
			glyph.append(points)
		glyphs.append(glyph)

func draw_sign(id,at,size,c,angle=0.,outline=0.):
	# Round caps at pixel scale keep the small strokes and dots legible.
	var width=(.173+outline)*size
	var tr=Transform2D(angle,at).scaled_local(Vector2.ONE*size)
	for stroke in glyphs[id]:
		var prev=tr*stroke[0]
		host.disc(prev,width*.52,c)
		for i in range(1,stroke.size()):
			var point=tr*stroke[i]
			host.draw_line(prev,point,c,width,true)
			host.disc(point,width*.51,c)
			prev=point

func write(x,y,s,size,c,centered=false,limit=1000.):
	var count=s.length()
	if count==0: return
	var step=minf(size*1.04,limit/count)
	var cursor=x-step*count*.5 if centered else x
	for i in count:
		var code=s.unicode_at(i)
		if code!=32:
			var id=(code*19+floori(code/47.)+floori(code/7.))%glyphs.size()
			draw_sign(id,Vector2(cursor+step*.49,y-size*.37+(code%3-1)*.042*size),step*.86,c,(code%9-4)*.037)
		cursor+=step

# Two short strings flanking the channel star, with the thick sticker rim from the card.
func wordmark(at,ratio):
	var mark_center=at+Vector2(178,138)*ratio
	var dark=Color("110d1a")
	var blue=Color("5ccafa")
	var pink=Color("ff65b6")
	host.disc(mark_center,135*ratio,Color.WHITE)
	host.disc(mark_center,127*ratio,dark)
	host.ring(mark_center,108*ratio,blue,14*ratio,PI,TAU)
	host.ring(mark_center,108*ratio,pink,14*ratio,0,PI)
	for side in [-1,1]:
		var pts=PackedVector2Array()
		for v in [Vector2(9,57),Vector2(11,10),Vector2(22,-21),Vector2(51,-53),Vector2(94,-76),Vector2(126,-84),Vector2(174,-79),Vector2(150,-45),Vector2(140,-15),Vector2(140,9),Vector2(117,4),Vector2(96,9),Vector2(74,35),Vector2(56,27),Vector2(39,32),Vector2(27,48),Vector2(25,61)]:
			pts.append(mark_center+Vector2(v.x*side,v.y)*ratio)
		pts.append(pts[0])
		host.draw_polyline(pts,Color.WHITE,31*ratio,true)
		host.draw_polyline(pts,dark,21*ratio,true)
		host.draw_colored_polygon(pts.slice(0,-1),blue if side<0 else pink)
	var unit=97.*ratio
	var center=at+Vector2(786,144)*ratio
	var signs=[0,1,2,3,13,22,1,18]
	for layer in 3:
		var offset=Vector2.DOWN*unit*.1 if layer==1 else Vector2.ZERO
		var ink=[Color.WHITE,Color("151224"),Color("68d6ff")][layer]
		for j in signs.size():
			var point=center+Vector2((j-4 if j<4 else j-3)*unit,unit*.07*sin(j*3.))
			var color=Color("ff7dbd") if layer==2 and j>=4 else ink
			draw_sign(signs[j],point+offset,unit*.94,color,(j%3-1)*.07,[.33,.24,.04][layer])
		var pts=PackedVector2Array()
		for j in 10:
			pts.append(center+offset+Vector2.UP.rotated(j*PI/5.)*unit*[.82,.76,.55][layer]*(1. if j%2==0 else .46))
		host.draw_colored_polygon(pts,Color("ffebc2") if layer==2 else ink)
		pts.append(pts[0])
		host.draw_polyline(pts,Color("ffebc2") if layer==2 else ink,1.,true)
