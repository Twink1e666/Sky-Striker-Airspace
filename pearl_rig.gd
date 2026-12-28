extends RefCounted
# Authored animation cells. The origin of each pose follows the sternum,
# so a raised hammer or a wide kick never changes the damage centre.
enum { MER, SIR, HAV, REINO, KIT, RED, KALEIDO, RUL }
const ECHO=preload("res://art/pearl/echo.png")
const HUNT=preload("res://art/pearl/hunters.png")
const TYRANT=preload("res://art/pearl/tyrant.png")
const DUET=preload("res://art/pearl/duet.png")
const SHEETS=[ECHO,ECHO,HUNT,TYRANT,DUET,HUNT,TYRANT,DUET]
const FRAMES=[
	[0,511,992,1536,0,512],
	[0,510,950,1536,512,1024],
	[0,516,955,1536,0,509],
	[0,510,979,1536,0,508],
	[0,496,936,1536,0,502],
	[0,518,950,1536,510,1024],
	[0,500,965,1536,509,1024],
	[0,506,936,1536,504,1024]]
const ROOTS=[
	[Vector2(219,198),Vector2(748,222),Vector2(1310,242)],
	[Vector2(248,718),Vector2(691,724),Vector2(1306,737)],
	[Vector2(220,197),Vector2(693,201),Vector2(1253,220)],
	[Vector2(224,186),Vector2(681,190),Vector2(1287,206)],
	[Vector2(250,188),Vector2(694,192),Vector2(1226,229)],
	[Vector2(249,711),Vector2(656,711),Vector2(1320,721)],
	[Vector2(240,743),Vector2(722,733),Vector2(1247,765)],
	[Vector2(228,711),Vector2(667,723),Vector2(1276,731)]]
# The edge follows the gap between the raised blade and the extended
# blade in the neighbouring pose. Bounds vary along the height of a row.
func divider(id,y):
	match id:
		REINO: return 986.-smoothstep(111.,227.,y)*56.+smoothstep(280.,335.,y)*37.
		SIR: return 960.-smoothstep(625.,683.,y)*26.+smoothstep(731.,790.,y)*19.
		RUL: return 959.-smoothstep(598.,625.,y)*28.+smoothstep(657.,777.,y)*25.
	return FRAMES[id][2]

var meshes={}
func bind(id,pose):
	var pins=ROOTS[id]
	var pin=pins[pose]
	var cuts=FRAMES[id]
	var data={"uv":PackedVector2Array(),"foam":PackedVector2Array(),"faces":PackedInt32Array(),"points":PackedVector2Array(),"joints":[]}
	var cols=34
	var rows=34
	for y in rows+1:
		var py=lerpf(cuts[4]+.5,cuts[5]-.5,y/float(rows))
		var left=divider(id,py) if pose==2 else cuts[pose]
		var right=divider(id,py) if pose==1 else cuts[pose+1]
		for x in cols+1:
			var px=lerpf(left+.5,right-.5,x/float(cols))
			var uv=Vector2(px,py)/SHEETS[id].get_size()
			# Separate range in energy.gdshader keeps soft alpha off projectile trails.
			data.uv.append(Vector2(56.+uv.x,uv.y))
			data.foam.append(Vector2(58.+uv.x,uv.y))
			var p=Vector2(px,py)-pin
			var n=data.points.size()
			data.points.append(p)
			var hair=smoothstep(48.,217.,p.x)*(1.-smoothstep(0.,128.,p.y))
			var hem=smoothstep(45.,226.,p.y)*smoothstep(33.,195.,absf(p.x))
			if id==KALEIDO: hem=smoothstep(41.,184.,p.y)
			var fringe=maxf(hair,hem)
			if fringe>0.001: data.joints.append(Vector3(n,fringe,p.x*.012+p.y*.008))
			if x<cols and y<rows:
				var k=n+cols+1
				data.faces.append_array(PackedInt32Array([n,n+1,k,k,n+1,k+1]))
	return data

func draw(g,id,p,face,size,lean,clock,pose,tint,flow=Vector2.ZERO,still=false,reveal=1.):
	if size<.001: return
	var key=id*3+pose
	if not meshes.has(key): meshes[key]=bind(id,pose)
	var rig=meshes[key]
	var vertices=rig.points
	if not still:
		vertices=vertices.duplicate()
		var wake=flow.limit_length(800.)/800.
		for joint in rig.joints:
			var phase=clock*3.9-joint.z
			var flutter=sin(phase)*.64+sin(phase*1.76+id)*.31
			vertices[int(joint.x)]+=Vector2(6.*cos(phase)+12.*face*wake.x,14.*flutter-12.*wake.y)*joint.y
	g.draw_set_transform(p,lean,Vector2(-face,1.)*size)
	var coords=rig.uv
	if reveal<1.:
		coords=rig.foam
		tint.a=clampf(reveal,0.,1.)
	RenderingServer.canvas_item_add_triangle_array(g.get_canvas_item(),rig.faces,vertices,PackedColorArray([tint]),coords,PackedInt32Array(),PackedFloat32Array(),SHEETS[id].get_rid())
	g.reset_view()
