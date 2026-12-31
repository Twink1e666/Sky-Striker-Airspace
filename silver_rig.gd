extends RefCounted

const C=preload("res://silver_stage.gd")
const COURT=preload("res://art/silver/court.png")
const LADY=preload("res://art/silver/lady.png")
const STEP=preload("res://art/silver/lady_motion.png")
const TWINS=preload("res://art/silver/maids.png")
const SMALL=preload("res://art/silver/furniture.png")
const SIZE=[.548,.494,.482,.411,.394,.394]
const SHEET=[COURT,LADY,LADY,COURT,TWINS,TWINS]
# Chest anchors and irregular panel boundaries preserve the extended blades.
const ROOTS=[
	[Vector2(244,201),Vector2(753,188),Vector2(1250,236)],
	[Vector2(264,213),Vector2(706,207),Vector2(1264,246),Vector2(261,191),Vector2(837,188),Vector2(1321,199)],
	[Vector2(240,684),Vector2(687,680),Vector2(1211,722),Vector2(242,695),Vector2(822,669),Vector2(1293,690)],
	[Vector2(226,653),Vector2(740,650),Vector2(1280,650)],
	[Vector2(264,192),Vector2(754,209),Vector2(1306,222)],
	[Vector2(262,695),Vector2(657,690),Vector2(1329,704)]]
const X=[[0,500,1010,1536],[0,512,981,1536],[0,490,890,1536],[0,500,1010,1536],[0,517,1012,1536],[0,500,960,1536]]
const CENTERS=[Vector2(260,235),Vector2(778,268),Vector2(1279,238),Vector2(293,778),Vector2(832,799),Vector2(1345,778)]
const NIGHT=Color("161333")
const LACE=Color("fff4ff")

func plate(g,tex,root,rect,tint,etch):
	var pts=PackedVector2Array()
	var uv=PackedVector2Array()
	for v in [rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)]:
		pts.append(v-root)
		uv.append(v/tex.get_size()+Vector2(64 if etch else 56,0))
	g.draw_polygon(pts,PackedColorArray([tint]),uv,tex)

func pose(g,id,k,p,face,lean,size,tint=Color.WHITE,etch=false):
	var root=ROOTS[id][k]
	var back=face if id==C.BUTLER and k<2 else -face
	g.draw_set_transform(p,lean,Vector2(back*size,size))
	var top=472 if id==C.BUTLER else (512 if id in [C.MINT,C.RAPIER] else 0)
	var end=472 if id==C.STATUE else (1024 if top else 512)
	var tex=STEP if k>=3 else SHEET[id]
	var cuts=[0,488,1024,1536] if k>=3 else X[id]
	var left=cuts[k%3]
	var right=cuts[k%3+1]
	if k in [1,2] and id in [C.RAPIER,C.PINK]:
		var split=747 if id==C.RAPIER else 257
		var edge=935 if id==C.RAPIER else 984
		plate(g,tex,root,Rect2(left,top,right-left,split-top),tint,etch)
		left=edge if k==2 else left
		right=edge if k==1 else right
		top=split
	plate(g,tex,root,Rect2(left,top,right-left,end-top),tint,etch)
	g.reset_view()

func shard(g,p,angle,h,c):
	# A nearly vanished petal can collapse to a line at world coordinates.
	if h<.95 or c.a<.008: return
	var d=Vector2.from_angle(angle)*h
	var n=d.orthogonal()*.38
	g.draw_colored_polygon(PackedVector2Array([p-d,p+n,p+d,p-n]),c)
	g.draw_colored_polygon(PackedVector2Array([p-d,p+n,p+d]),Color(LACE,c.a*.69))

# Silver filigree opens around a keyhole. The two halves drift apart as
# individual panes of the stained glass resolve into the actor.
func portal(g,p,u,c,r):
	var alpha=sin(PI*u)
	var hue=Color(c,alpha)
	g.plasma(4,p,r*3.4,r*4.,Color(c,alpha*.33))
	for side in [-1,1]:
		var center=p+Vector2(side*r*pow(u,2.)*.65,0)
		var rot=0. if side>0 else PI
		var rad=r*(.5+smoothstep(0.,.4,u)*.5)
		g.ring(center,rad,hue,2.,rot-1.55,rot+1.55)
		g.ring(center,rad-7.,Color(LACE,alpha*.66),1.,rot-1.52,rot+1.52)
		for k in range(-4,5):
			var angle=rot+k*.37
			var d=Vector2.from_angle(angle)
			shard(g,center+d*rad,angle,16. if not k else 8.,hue)
			if abs(k)<4:
				g.ring(center+d*(rad-23.),17.,Color(c,alpha*.59),1.4,angle-2.,angle+2.)
	if u<.25:
		hue.a*=1.-smoothstep(.14,.25,u)
		var q=p-Vector2(0,17)
		g.disc(q,21.,hue)
		g.poly([p.x-7,p.y-4,p.x+7,p.y-4,p.x+16,p.y+39,p.x-16,p.y+39],hue)
		g.ring(q,27.,hue,1.5)

func petals(g,p,c,u,side):
	for j in 24:
		var a=2.4*j
		var v=Vector2.from_angle(a)*(24.+(j%6)*25.)*sqrt(u)
		var point=p+v+Vector2(side*u*u*(110.+j*7.),48.*u*u+sin(u*6.+a)*19.)
		shard(g,point,a+u*4.,(5.+j%6)*sin(PI*u),Color(c,sin(PI*u)*.94))

# Each door carries its owner's insignia. This layer sits behind the painted
# body, and never changes a target position or a weapon's collision shape.
func crest(g,id,p,c,k,r):
	if k<.016: return
	var gold=Color("ffdeb0",k)
	g.draw_set_transform(p,0.,Vector2.ONE*r)
	match id:
		C.STATUE:
			for side in [-1,1]:
				for i in 4:
					var x=side*(14.+12.*i)
					g.poly([x,10,x+side*24.,-31+i*7,x+side*13,16+i*4,x,32+i*3],Color(c,k*.67))
					g.ln(x,16,x+side*24.,-31+i*7,gold,1.8)
			g.feather(Vector2.ZERO,Vector2.DOWN,114,10,Color(LACE,k))
			g.ln(-23,-23,23,-23,gold,5.)
		C.AXE,C.RAPIER:
			if id==C.AXE:
				for side in [-1,1]:
					g.poly([0,-35,side*47,-54,side*35,-13,side*44,14,side*10,-1],Color(c,k*.79))
					g.ln(0,-35,side*47,-54,gold,2.)
				g.ln(0,-48,0,50,gold,5.)
			else:
				for side in [-1,1]:
					var v=Vector2(.61*side,-.79)
					g.feather(v*11.,v,121.,5.,Color(c,k))
					g.draw_line(-v*23.+v.orthogonal()*15.,-v*23.-v.orthogonal()*15.,gold,3.)
					g.draw_line(-v*23.,-v*51.,gold,4.)
			for j in range(-2,3):
				var q=Vector2(j*14.,-69.-10.*cos(j*PI))
				g.feather(q,Vector2.UP,19.,4.,gold)
			g.ln(-28,-57,28,-57,gold,3.)
		C.BUTLER:
			g.ring(Vector2.ZERO,43.,gold,3.)
			g.ring(Vector2(0,-53),9.,gold,3.)
			for i in 12:
				var v=Vector2.from_angle(i*PI/6.)
				g.draw_line(v*33,v*40,gold,2.)
			g.draw_line(Vector2.ZERO,Vector2.from_angle(-g.castle.age*7.)*34.,Color(c,k),3.)
			g.draw_line(Vector2.ZERO,Vector2.from_angle(-g.castle.age)*24.,gold,4.)
		C.PINK:
			g.suit(Vector2.ZERO,37.,0,Color(c,k))
			for side in [-1,1]:
				g.draw_arc(Vector2(side*26,-26),26,PI*.94,TAU,18,gold,2.,true)
				g.ln(side*51,-21,0,48,gold,2.)
		C.MINT:
			g.ring(Vector2(0,-24),19.,gold,4.)
			g.ln(0,-4,0,51,Color(c,k),6.)
			for y in [23,38]: g.ln(0,y,18,y,gold,5.)
	g.reset_view()

func window(g,a,p,c,u,leaving=false):
	var alpha=sin(PI*u)
	if alpha<.014: return
	var k=1.-u if leaving else u
	var s=(.74 if a.id in [C.MINT,C.PINK] else 1.)*(.79+.21*alpha)
	var r=112.*s
	var spread=smoothstep(.23,.9,k)
	var back=Color(NIGHT,alpha*.63)
	var light=Color(c,alpha*.91)
	for side in [-1,1]:
		var hinge=p+Vector2(side*(r+spread*23.),0)
		g.draw_set_transform(hinge,0.,Vector2(-side*(1.-.78*spread),1.)*s)
		g.poly([0,127,0,-34,26,-91,77,-141,112,-161,112,127],back)
		g.draw_polyline(PackedVector2Array([Vector2(0,127),Vector2(0,-34),Vector2(26,-91),Vector2(77,-141),Vector2(112,-161),Vector2(112,127),Vector2(0,127)]),light,2.,true)
		for j in 3:
			var x=21.+33.*j
			var y=-69.-28.*j
			g.poly([x,y,x+12.,y+33.,x+12.,78.,x,101.,x-12.,78.,x-12.,y+33.],Color(c,alpha*(.12+.085*j)))
			g.ln(x,y,x-12.,y+33.,light,1.7)
			g.ln(x-12.,y+33.,x-12.,78.,light,1.3)
			shard(g,Vector2(x,53),PI*.5,13.,light)
		g.reset_view()
	var ink=alpha*smoothstep(.14,.27,k)
	var q=p+Vector2(0,-134.*s*spread)
	g.disc(q,54.*s*(1.-.35*spread),Color(NIGHT,ink*.79))
	crest(g,a.id,q,c,ink,s*(1.-.42*spread))

func regalia(g,a,p,c,u):
	var wind=a.state=="tell"
	var k=u if wind else 1.-u
	var axis=Vector2.from_angle(a.angle)
	var v=axis.orthogonal()
	if a.state=="dash":
		for side in [-1,1]:
			var offset=v*side*21.
			g.tracer(a.from+offset,p+offset,39.,Color(c,.9))
			if a.id==C.RAPIER:
				var at=p+axis*73.+offset
				g.feather(at,axis,143.,4.,Color(LACE,.84))
				g.gleam(at+axis*64,33,c,.87)
		return
	if a.state=="fall":
		for j in [-1,0,1]:
			var q=p+Vector2(49*j,43)
			g.tracer(q+Vector2(0,-206.+45.*absf(j)),q,48.,Color(c,.78))
		return
	if a.state not in ["tell","release"]: return
	var strength=smoothstep(0.,.64,k)
	match a.id:
		C.STATUE:
			for side in [-1,1]:
				for j in 5:
					var ray=Vector2(side,0).rotated((-.91+.32*j)*side)
					var q=p+ray*(153.-54.*k)
					g.feather(q,ray.rotated(.41*side),78.-6.*j,11.,Color(c,.73*strength))
			if not wind and a.move in C.SMASH: fracture(g,a.aim,112.,u,c)
		C.AXE:
			if not wind and a.move in C.SMASH:
				fracture(g,a.aim,145.,u,c)
			else:
				for j in [-1,1]:
					var q=p+Vector2(j*(208.-109.*k),-123.)
					g.tensile_chain(q+Vector2(j*42.,-109.),q,c,strength*.79)
					shard(g,q,PI*.5,21.,Color(c,strength))
				crest(g,a.id,p+Vector2(0,-123),c,strength,.56)
		C.RAPIER:
			for side in [-1,1]:
				var q=p+v*side*(103.-68.*k)
				g.tracer(q-axis*144.,q+axis*80.,32.,Color(c,strength))
				g.feather(q+axis*51.,axis,112.,4.,Color(LACE,strength))
				g.gleam(q+axis*112.,31,c,strength)
		C.BUTLER:
			# Four porcelain saucers tilt in perspective as time reverses.
			for i in 4:
				var t0=i*PI*.5+u*1.92*(-1. if wind else 1.)
				var q=p+Vector2(cos(t0)*124.,sin(t0)*91.)
				g.draw_set_transform(q,.41*sin(t0),Vector2(1.,.32))
				g.disc(Vector2.ZERO,24.,Color("0f254d",strength))
				g.ring(Vector2.ZERO,24.,Color(LACE,strength),2.7)
				g.ring(Vector2.ZERO,16.,Color(c,strength),2.)
				g.reset_view()
				g.gleam(q+Vector2(21,-5),17,c,strength)
			if wind: crest(g,a.id,p+Vector2(0,-115),c,strength,.64)
		C.PINK:
			for side in [-1,1]:
				var path=PackedVector2Array()
				for j in 20:
					var f=j/19.
					path.append(p-axis*f*127.+v*side*(36.+sin(7.*f+u*4.)*35.+f*33.))
				g.draw_polyline(path,Color(c,.71*strength),5.,true)
				g.draw_polyline(path,Color(LACE,.86*strength),1.3,true)
				g.suit(path[-1],12.,0,Color(c,strength))
		C.MINT:
			for j in 3:
				var theta=(j-1)*.85+.26*k
				var q=p+Vector2.from_angle(theta*1.26+PI*.5)*(169.-61.*k)
				var d=Vector2.from_angle(theta+PI*.5)
				g.draw_line(p,q,Color(c,.52*strength),1.8,true)
				g.ring(q,10.,Color(LACE,strength),2.)
				g.draw_line(q+d*9.,q+d*41.,Color(c,strength),4.)
				for l in [28,37]: g.draw_line(q+d*l,q+d*l+d.orthogonal()*11.,Color(LACE,strength),2.5)

func fracture(g,p,r,u,c):
	var k=1.-smoothstep(.24,1.,u)
	for i in 11:
		var d=Vector2.from_angle(2.4*i)
		var n=d.orthogonal()
		var a=p+d*.23*r
		var b=p+d*r*(.86+.11*sin(i))*smoothstep(0.,.24,u)
		var path=PackedVector2Array([a,a.lerp(b,.41)+n*12.,a.lerp(b,.62)-n*9.,b])
		g.draw_polyline(path,Color(NIGHT,.84*k),5.,true)
		g.draw_polyline(path,Color(c,.96*k),2.,true)
		g.feather(b+d*u*r*.5,d.rotated(u*3.),28.,5.,Color(c,k))

func exit_pose(g,a,flee,u):
	if u<=.001 or u>=.999: return
	var c=C.HUES[a.id]
	var p=a.p+Vector2(-a.face*207.*u*u,-94.*u) if flee else a.p+Vector2(-a.face*35.*u,45.*u*u)
	var k=(3 if flee else 5) if a.id in [C.AXE,C.RAPIER] else 0
	if flee:
		window(g,a,p,c,u,true)
	elif a.id==C.STATUE:
		fracture(g,a.p,153.,u,c)
	else:
		var q=a.p+Vector2(0,-92.*u)
		crest(g,a.id,q,c,sin(PI*u),1.-.36*u)
		for j in 12:
			var d=Vector2.from_angle(TAU*j/12.+u*.62)
			var at=q+d*(38.+u*159.)+Vector2(0,146.*u*u)
			shard(g,at,j-u*3.,23.*sin(u*PI),Color(c,.8*sin(u*PI)))
	portal(g,p,1.-u,c,115.)
	pose(g,a.id,k,p,a.face,a.face*u*.16,SIZE[a.id],Color(c,1.-smoothstep(.12,.83,u)),true)
	petals(g,p,c,u,-a.face)

func slash(g,p,face,id,u,c):
	if u<=0. or u>=1.: return
	var radius=[148.,162.,135.,89.,132.,100.][id]
	var strength=sin(PI*u)
	g.draw_set_transform(p,0.,Vector2(face,1.))
	for i in (2 if id==C.RAPIER else 1):
		var side=1. if i==0 else -1.
		var r=radius-i*23.
		var tip=lerpf(-1.43,1.44,1.-pow(1.-u,3.))*side
		var last=Vector2.from_angle(tip)*r
		for j in 27:
			var f=(j+1.)/27.
			var v=Vector2.from_angle(tip-2.52*f*side)*(r-f*f*27.)
			var w=(1.-f)*strength
			g.draw_line(last,v,Color(c,w*.51),44.*w+.2)
			g.draw_line(last,v,Color(c,w),17.*w+.2)
			g.draw_line(last,v,Color(LACE,w),6.*w+.2)
			last=v
	g.reset_view()

func lean_to(face,angle):
	return clampf(angle_difference(0. if face>0. else PI,angle)*.52,-.72,.72)
func fighter(g,a):
	var id=a.id
	var c=C.HUES[id]
	var face=a.face
	var u=1.-a.left/a.span
	var rhythm=g.castle.age*3.8+id
	var p=a.p+Vector2(0.,sin(rhythm)*4.)
	var lean=face*.033*sin(rhythm)
	var k=3 if id==C.RAPIER else 0
	var size=SIZE[id]
	var tint=Color.WHITE
	var etch=false
	var sweep=0.
	var lady=id in [C.AXE,C.RAPIER]
	var stunned=a.stun or (is_same(a,g.castle.main) and g.cd("broken"))
	var flash=g.cd("flash") if is_same(a,g.castle.main) else a.flash
	if not stunned: regalia(g,a,p,c,u)
	if stunned:
		k=5 if lady else 0
		lean=-.22*face
		p.y+=6.
		for j in 3:
			var theta=g.castle.age*5.+j*TAU/3.
			shard(g,p+Vector2(cos(theta)*38.,sin(theta)*9.-89.),theta,9.,g.GOLD)
	elif a.state=="enter":
		portal(g,p,u,c,116. if lady else 98.)
		window(g,a,p,c,u)
		if u<=.185: return
		if lady: k=3
		etch=true
		tint=Color(c,smoothstep(.18,.87,u))
		lean-=face*.13*(1.-u)
	elif a.state=="tell":
		k=1
		lean-=face*.17*sin(u*PI*.9)
		if id==C.RAPIER: lean+=lean_to(face,a.angle)*.4
		g.plasma(4,p+Vector2(face*46.,-27.),142.*u,88.*u,Color(c,u*.78))
	elif a.state=="dash":
		k=2
		lean=lean_to(face,a.angle)
		var d=Vector2.from_angle(a.angle)
		for i in [-1,1]:
			var q=p+d.orthogonal()*i*32.
			g.draw_line(q-d*186.,q+d*60.,Color(c,.48),8.)
			g.draw_line(q-d*142.,q+d*88.,Color(LACE,.82),2.)
	elif a.state=="fall":
		k=(4 if lady else 2) if u>.39 else 1
		if u>.8: k=2
		lean+=face*(u-.5)*.52
		sweep=u*.58
	elif a.state=="release":
		k=2
		var smash=a.move in C.SMASH
		if lady and not smash and u<.54: k=4
		lean=face*.17*(1.-u)
		if id==C.RAPIER and a.span<.2: lean=lean_to(face,a.angle)*(1.-u)
		if id not in [C.BUTLER,C.MINT]:
			sweep=.58+.42*u if smash else u
		else: g.plasma(4,p+Vector2(60.*face,-16.),167.,177.,Color(c,.75*(1.-u)))
	elif a.state=="recover":
		if u<.32: k=2
		elif lady: k=3
		lean-=face*.13*sin(PI*u)
	g.plasma(4,p,304.,302.,Color(c,.14 if not a.rage else .29))
	if flash and not etch: tint=Color(1.7,1.38,1.54)
	pose(g,id,k,p,face,lean,size,tint,etch)
	if sweep: slash(g,p,face,id,sweep,c)
	if id==C.BUTLER and a.state in ["drift","tell","release"]:
		for j in 2:
			var theta=rhythm*.76+j*PI
			var pt=p+Vector2(cos(theta)*85.,sin(theta)*31.+12.)
			g.plasma(4,pt,60.,60.,Color(c,.87))
			g.disc(pt,9.,c)
			g.disc(pt-Vector2(2,2),5.,LACE)
			shard(g,pt+Vector2(-5.*cos(theta),-10.),theta*.28-1.56,13.,Color(c,.85))

func furniture(g,m):
	var c=C.TINT[m.furn] if not m.ally else g.MINT
	var fire=m.state=="fire"
	var k=m.furn+int(fire or m.state=="drop")*3
	var size=[.205,.214,.201][m.furn]
	var rot=sin(m.age*3.43)*.068
	if m.state=="prime": rot+=sin(m.age*58.)*.04
	if m.furn==C.STOVE and m.state in ["prime","fire"]:
		rot=lean_to(m.face,m.axis.angle())*1.19
	elif m.state=="rise": rot+=.21
	var tint=Color(1.8,1.49,1.35) if m.flash else Color.WHITE
	if m.stun: tint=Color("8599c5")
	g.plasma(4,m.p,142.,142.,Color(c,.41))
	g.draw_set_transform(m.p,rot,Vector2(-m.face,1.)*size)
	plate(g,SMALL,CENTERS[k],Rect2(k%3*512,512 if k>=3 else 0,512,512),tint,false)
	g.reset_view()
	if m.state=="hang":
		g.draw_line(Vector2(m.p.x,-30),m.p-Vector2(0,42),Color("4f3858"),4.)
		for y in range(1,46,8): g.ring(Vector2(m.p.x,y),3.,LACE,1.)
	if m.hp<m.max_hp or m.ally: g.bar(m.p.x-29,m.p.y+57,58,4,m.hp/m.max_hp,c)
