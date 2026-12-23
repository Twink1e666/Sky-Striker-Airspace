extends "res://choreography.gd"

const AZ_CARDS=[preload("res://art/story/azalea.png"),preload("res://art/story/temperance.png")]
const AZ_CELS=preload("res://art/azalea_poses.png")
const AZ_KIT=preload("res://art/azalea_armor.png")
const AZ_VIOLET=Color("d6a0ff")
const AZ_PINK=Color("ff609e")
const AZ_EDGE=Color("ff4569")
const AZ_FROST=Color("98ffff")
# Idle, boost, extension. Align on the ribcage so the feet and ponytail can move freely.
const AZ_PIVOTS=[Vector2(218,212),Vector2(672,230),Vector2(1254,220)]
const AZ_GRIPS=[Vector2(145,233),Vector2(754,211),Vector2(1066,180)]
const AZ_ASSETS=[
	Rect2(5,199,501,101),Rect2(519,96,492,341),Rect2(1126,4,338,489),
	Rect2(15,663,495,200),Rect2(516,628,506,266),Rect2(1187,515,164,502)]
const AZ_ANCHORS=[Vector2(438,249),Vector2(900,229),Vector2(1294,228),
	Vector2(99,787),Vector2(591,736),Vector2(1268,596)]

func az_part(root,id,where,angle,scale_xy,tint):
	var rect=AZ_ASSETS[id]
	draw_set_transform_matrix(root*Transform2D(angle,where))
	draw_texture_rect_region(AZ_KIT,Rect2((rect.position-AZ_ANCHORS[id])*scale_xy,rect.size*scale_xy),rect,tint)

func az_pilot(root,pose,helm,tint):
	var region=Rect2(512*pose+2,512*int(helm)+2,508,508)
	var factor=[.35,.38,.35][pose]
	var pivot=AZ_PIVOTS[pose]+Vector2(0,512*int(helm))
	var coil=[Rect2(239,-5,188,166),Rect2(678,63,207,94),Rect2(1279,8,203,164)][pose]
	var ribbons=[Rect2(296,240,159,166),Rect2(790,217,172,117),Rect2(1340,236,175,148)][pose]
	coil.position.y+=512*int(helm)
	ribbons.position.y+=512*int(helm)
	wind_sprite(root,20+pose+int(helm)*3,AZ_CELS,region,pivot,factor,tint,[coil,ribbons],Vector2(-680.,120.) if pose else Vector2.ZERO,22.)
	draw_set_transform_matrix(root)
	return (AZ_GRIPS[pose]-AZ_PIVOTS[pose])*factor

# Two-link arms pivot at the pod and elbow. The grip remains fixed to the blade.
func az_arm(root,shoulder,wrist,bend,tint):
	var d=wrist-shoulder
	var elbow=shoulder.lerp(wrist,.46)+d.normalized().orthogonal()*bend
	var upper=shoulder-elbow
	var lower=elbow-wrist
	az_part(root,4,elbow,upper.angle()-.13,Vector2(upper.length()/392.,.144),tint)
	az_part(root,3,wrist,lower.angle()+.095,Vector2(lower.length()/361.,.16),tint)

func az_figure(at,axis,pose,lean,blade,shell,guard,boost,tint,ghost=false):
	var face=1. if axis.x<=0 else -1.
	var tilt=atan2(-axis.y,absf(axis.x))
	var root=Transform2D(lean*face,Vector2(face,1),0.,at)
	var breath=sin(t*4.6)
	var mount=smoothstep(.18,.78,shell)
	var offset=1.-mount
	var armor=Color(tint,tint.a*smoothstep(.08,.38,shell))
	var hilt=Vector2(-53.,37.+breath*5)
	if pose==1: hilt=Vector2(-12,38)
	if pose==2: hilt=Vector2(-81,8)
	var cover=Vector2(70.,7.+breath*4).lerp(Vector2(-70,0).rotated(tilt-lean),guard)
	cover.y-=sin(guard*PI)*54.
	if shell>0 and not ghost:
		# Thruster spurs splay during the approach and tuck back while boosting.
		for side in [-1,1]:
			var anchor=Vector2(side*43+boost*23,37.+side*breath*4)+Vector2(side*75,83)*offset
			var rot=-side*(.27+breath*.055)-boost*1.04
			az_part(root,5,anchor,rot,Vector2(.177,.183),armor)
			draw_set_transform_matrix(root*Transform2D(rot,anchor))
			plasma(4,Vector2(0,7),53.,39.,Color(AZ_PINK,armor.a*.62))
			if boost>.02:
				draw_set_transform_matrix(root*Transform2D(PI*.5+rot,anchor))
				plasma(2,Vector2(106,0),141.,26.,Color(AZ_PINK,armor.a*boost))
		az_arm(root,Vector2(23,-28),cover+Vector2(19,0)+Vector2(83,-65)*offset,-37,armor)
		if guard<.5:
			az_part(root,2,cover+Vector2(92,-21)*offset,.16+guard*.4,Vector2(.266,.276),armor)
		az_arm(root,Vector2(-7,-28),hilt+Vector2(-81,-77)*offset,42,armor)
	var grip=az_pilot(root,pose,shell>=.42,tint)
	if ghost:
		reset_view()
		return
	if shell>0:
		az_part(root,1,hilt+Vector2(-95,46)*offset,blade+offset*.69,Vector2(.344,.301),armor)
		if guard>=.5:
			az_part(root,2,cover,tilt-lean+.1,Vector2(.26,.267),armor)
			draw_set_transform_matrix(root*Transform2D(tilt-lean+.1,cover))
			for y in [-18,0]: plasma(4,Vector2(0,y),53,39,Color(AZ_PINK,guard))
	if shell<.7 or guard<.5:
		var angle=blade if shell<.7 else .43+sin(t*4.)*.055
		if pose==1: angle=-2.68
		az_part(root,0,grip,angle,Vector2.ONE*(.27 if shell>.7 else .316),tint)
	draw_set_transform_matrix(root)
	if boost>0: plasma(4,Vector2(43,6),125,47,Color(AZ_VIOLET,boost*.66))
	reset_view()

# Taper each arc behind the moving edge instead of flashing the whole sector.
func az_edge(center,radius,from_angle,to_angle,hue,strength):
	var last=center+Vector2.from_angle(from_angle)*radius
	for j in range(1,19):
		var k=j/18.
		var direction=Vector2.from_angle(lerpf(from_angle,to_angle,k))
		var point=center+direction*radius
		var a=strength*k
		draw_line(last,point,Color(hue,a*.36),4.+19.*k,true)
		draw_line(last,point,Color(hue,a),3.+6.*k,true)
		draw_line(last,point,Color(WHITE,a),2.,true)
		if j%3==0:
			var mote=point-direction*(27.-12.*k+6.*sin(j+t*13.))
			draw_line(mote,mote+direction.orthogonal()*8.,Color(WHITE,a),1.6,true)
		last=point
	plasma(4,last,97.,81.,Color(hue,strength))

func az_line(path,width,color,u,active,laser=false):
	var a=path[0]
	var b=path[1]
	var axis=a.direction_to(b)
	var n=axis.orthogonal()
	draw_line(a,b,Color(color,.11+.10*u),width*2,true)
	for side in [-1,1]:
		var off=n*side*width
		draw_line(a+off,b+off,Color(color,.68),1.6,true)
	if active:
		if laser:
			draw_set_transform(a,axis.angle())
			plasma(3,Vector2(a.distance_to(b)*.5,0),a.distance_to(b),width*3.6,color)
			reset_view()
			draw_line(a,b,WHITE,2.7,true)
			plasma(4,a,89,78,color)
		else:
			var tip=boss+axis*58
			draw_line(a,tip,Color(AZ_VIOLET,.42),6.,true)
			for i in 5:
				var at=tip+n*(i-2)*13.
				var length=minf(a.distance_to(tip),74.+i*29.)
				draw_line(at-axis*length,at,WHITE if i==2 else AZ_VIOLET,2.,true)
			plasma(4,tip,97,112,AZ_VIOLET)
	else:
		draw_dashed_line(a,b,Color(WHITE,.53),1.55,12.)
		var end=a.lerp(b,u)
		draw_line(a,end,Color(color,.86),3.,true)
		for i in range(0,int(a.distance_to(b)),84):
			var p=a+axis*(i+fmod(t*135.,73.))
			if a.distance_to(p)>a.distance_to(b): continue
			for side in [-1,1]: draw_line(p-axis*9+n*side*8,p,color,2.,true)

func az_signal():
	var progress=clampf(1.-az_support/AZ_SIGNAL,0.,1.)
	for unit in az_inbound:
		var at=Vector2(720.+unit.side*672.,unit.goal.y)
		var color=DRONE_TINT[unit.role]
		draw_set_transform(at,0,Vector2(unit.side,1))
		for i in 3:
			var x=19.-i*14.-progress*11.
			var c=Color(color,.94-.23*i)
			ln(x,-14,x-12,0,c,3)
			ln(x-12,0,x,14,c,3)
		ring(Vector2.ZERO,36.-progress*12.,color,2.,-1.42,1.42)
		plasma(4,Vector2.ZERO,82,60,Color(color,.38+.36*progress))
		reset_view()

func az_flow(active,u):
	# Both emitters and the visible lines pivot about the locked shot origins.
	for j in 2:
		var at=az_paths[j][0]
		var side=1 if j else -1
		var color=AZ_PINK if j else GOLD
		var sweep=lerpf(-.69,.69,clampf((az_volley-1.)/(8. if phase==2 else 5.),0.,1.))
		var aim_angle=az_aim.angle()+sweep*side
		draw_line(boss,at,Color(color,.36),2.,true)
		draw_set_transform(at,aim_angle)
		for i in 3:
			var angle=i*TAU/3.+t*side*4.
			ring(Vector2.ZERO,17+2*sin(t*11),color,2.7,angle,angle+1.58)
		if not active:
			draw_dashed_line(Vector2(23,0),Vector2(144,0),color,1.8,9.)
		else:
			plasma(2,Vector2(23,0),72.,21.,color)
		plasma(4,Vector2.ZERO,68+19*u,60.,color)
		disc(Vector2.ZERO,5.,WHITE)
		reset_view()

func az_gate(active,u):
	if az_volley>=az_paths.size(): return
	var at=az_paths[az_volley][0]
	var axis=at.direction_to(az_paths[az_volley][1])
	var width=az_gap_half()
	var color=AZ_PINK if az_volley%2==0 else GOLD
	var k=clampf((az_length-az_left-(az_volley-1)*.39)/.39,0.,1.) if active else u
	for y in range(128,712,32):
		if absf(y-at.y)<width: continue
		var p=Vector2(at.x,y)
		plasma(4,p,47,38,Color(color,.52+k*.48))
		draw_line(p,p+axis*(6.+16.*k),color,2.,true)
	for side in [-1,1]:
		var edge=at+Vector2.DOWN*side*(width-13)
		draw_line(edge,edge+axis*122,Color(AZ_FROST,.71),2.,true)
		draw_line(edge,edge-Vector2.DOWN*side*16,AZ_FROST,3.,true)
		for i in 3:
			var p=at+axis*(31.*i+24.*k)
			draw_line(p+Vector2.DOWN*side*9,p+axis*10,AZ_FROST,2.6,true)

func az_mirrors(active,u):
	for j in 2:
		var path=az_paths[j]
		var axis=path[0].direction_to(path[1])
		var elapsed=az_length-az_left-j*AZ_CLONE_DELAY
		var hue=AZ_VIOLET if j else AZ_PINK
		if not active or elapsed<0:
			var fade=1. if active or not j else .58
			draw_line(path[0],path[1],Color(hue,.16*fade),AZ_CLONE_HALF*2.,true)
			for side in [-1,1]:
				var offset=axis.orthogonal()*side*AZ_CLONE_HALF
				draw_dashed_line(path[0]+offset,path[1]+offset,Color(hue,fade),2.,15.)
			var k=clampf(1.+elapsed/AZ_CLONE_DELAY,0.,1.) if active else u
			var at=path[0]+axis*37.
			var tilt=atan2(-axis.y,absf(axis.x))*.85
			az_figure(at,axis,1,tilt,0.,1.,0.,0.,Color(hue,fade*(.4+.45*k)),true)
			draw_line(path[0],path[0].lerp(path[1],k),Color(WHITE,fade*.6),1.6,true)
			plasma(4,at,85.,52.,hue)
		elif elapsed<AZ_CLONE_TIME+.1:
			var tip=az_clone_segment(j)
			var alpha=1.-smoothstep(AZ_CLONE_TIME,AZ_CLONE_TIME+.1,elapsed)
			draw_line(path[0],tip,Color(hue,.32*alpha),AZ_CLONE_HALF*1.7,true)
			draw_line(path[0],tip,Color(WHITE,.85*alpha),2.6,true)
			az_figure(tip,axis,1,atan2(-axis.y,absf(axis.x))*.85,0.,1.,0.,0.,Color(hue,.95*alpha),true)
			az_edge(tip,52.,axis.angle()-1.39,axis.angle()+1.39,hue,alpha)

func az_warning():
	if az_state not in ["wind","active"]: return
	var active=az_state=="active"
	var u=az_progress()
	var hot=AZ_EDGE.lerp(GOLD,smoothstep(.62,1.,u)) if not active else AZ_PINK
	match az_move:
		"lotus": az_flow(active,u)
		"gate": az_gate(active,u)
		"echo": az_mirrors(active,u)
		"chain","rush","shield":
			az_line(az_paths[0],AZ_LANE,hot,u,active)
		"prism":
			for path in az_paths:
				az_line(path,AZ_BEAM,hot,u,active,true)
				plasma(4,path[0],49+56*u,49+56*u,hot)
				ring(path[0],22.-9.*u,hot,2.)
		"orbit":
			var r=(AZ_INNER+AZ_OUTER)*.5
			ring(boss,r,Color(hot,.14+.06*u),AZ_OUTER-AZ_INNER)
			ring(boss,AZ_INNER,AZ_FROST,2.4)
			ring(boss,AZ_OUTER,hot,2.7)
			for i in 8:
				var angle=TAU*i/8.+t*.52
				ring(boss,AZ_OUTER-6,hot,4.,angle,angle+.73*u)
			if active:
				for i in 3:
					var angle=i*TAU/3.+TAU*u
					az_edge(boss,AZ_OUTER-14,angle-1.52,angle+.29,AZ_VIOLET,1.)
					az_edge(boss,AZ_INNER+13,angle-1.14,angle-.04,AZ_PINK,.8)
		"cut":
			var a=az_aim.angle()-AZ_HALF
			var b=a+2*AZ_HALF
			ring(boss,AZ_CUT*.5,Color(hot,.2),AZ_CUT,a,b)
			ring(boss,AZ_CUT,hot,2.5,a,b)
			for angle in [a,b]:
				draw_line(boss,boss+Vector2.from_angle(angle)*AZ_CUT,hot,1.7,true)
			if active:
				var sweep=smoothstep(0.,.76,u)
				var head=lerpf(b,a,sweep) if az_aim.x<=0 else lerpf(a,b,sweep)
				var tail=lerpf(b,a,maxf(0.,sweep-.81)) if az_aim.x<=0 else lerpf(a,b,maxf(0.,sweep-.81))
				az_edge(boss,AZ_CUT-9,tail,head,AZ_VIOLET,1.-smoothstep(.73,1.,u))
				ring(boss,AZ_CUT,Color(WHITE,.72),2.,a,b)
			else: ring(boss,AZ_CUT-5,GOLD,4.,a,a+u*(b-a))
		"fan":
			if not active:
				for path in az_paths:
					draw_dashed_line(path[0],path[1],Color(hot,.84),2.,13.)
					plasma(4,path[0].lerp(path[1],.31),46*u,34*u,hot)

func az_dock(u):
	for j in 2:
		var k=clampf((u-.14*j)*1.23,0.,1.)
		var r=lerpf(171.,58.,smoothstep(0.,.9,k))
		for i in 6:
			var a=i*PI/3.+k*(2. if j==0 else -2.)
			ring(boss,r,Color(AZ_PINK if j else AZ_FROST,sin(k*PI)),2.8,a,a+.79)
	plasma(4,boss,313,188,Color(AZ_FROST,sin(u*PI)*.65))
	if u>.69:
		var a=sin((u-.69)*PI/.31)
		plasma(4,boss,417,64,Color(WHITE,a))
		ring(boss,65.+(u-.69)*300.,Color(AZ_PINK,a),2.6)

func az_world():
	var u=az_progress()
	var shell=0. if phase==1 else (u if az_state=="equip" else 1.)
	var hue=AZ_VIOLET.lerp(AZ_PINK,shell)
	box(-20,-20,1480,850,Color("240d40",.23+shell*.13))
	# Faint circuit traces in the sky echo the two card backgrounds.
	for i in 15:
		var a=Vector2(fposmod(249.*i-t*(9.+i),1860.)-192,108+fmod(i*131.,672))
		var b=a+Vector2(90,0)
		var c=b+Vector2(40,-40)
		draw_polyline(PackedVector2Array([a,b,c,c+Vector2(93,0)]),Color(hue,.135),1.4,true)
		box(a.x-3,a.y-3,6,6,Color(hue,.29))
	if screen=="win":
		var v=1.-finale/1.24
		if v>=1.: return
		az_figure(boss+Vector2(0,103*v*v),az_aim,0,.45*v,.4,1.-smoothstep(.09,.58,v),0.,0.,Color(1,1,1,1.-smoothstep(.3,.66,v)))
		for i in 12:
			var d=Vector2.from_angle(i*2.4)
			var k=clampf((v-i*.017)*1.59,0.,1.)
			plasma(5,boss+d*k*146,104*k,104*k,Color(hue,1.-k))
		plasma(4,boss,325,209,Color(WHITE,sin(PI*v)))
		return
	az_signal()
	az_warning()
	for e in az_echoes:
		az_figure(e.p,e.axis,1,0.,0.,shell,0.,0.,Color(hue,.39*e.life/.19),true)
	var face=1 if az_aim.x<=0 else -1
	var angle=atan2(-az_aim.y,absf(az_aim.x))
	var at=boss+Vector2(0,sin(t*3.6)*4.)
	var pose=0
	var lean=sin(t*3.)*.04
	var blade=lerpf(.6,-.29,shell)+sin(t*3.6)*.061
	var guard=0.
	var boost=0.
	if az_state=="arrival":
		pose=1 if u<.66 else 0
		boost=1.-u
		lean=-.18*boost
		ring(boss,109.-46*u,Color(AZ_VIOLET,1.-u),2.)
	elif az_state=="equip":
		az_dock(u)
		blade+=.42*sin(PI*u)
	elif cd("broken"):
		lean=.42
		blade=-.83
		at.y+=8.
		for i in 3:
			var a=t*3.+TAU*i/3.
			ring(at+Vector2(0,-72),27,GOLD,2.6,a,a+1.3)
	elif az_state=="step" or (az_state=="active" and az_move in ["chain","rush","shield"]):
		var moving=az_end-az_origin
		if absf(moving.x)>2: face=1 if moving.x<=0 else -1
		pose=1
		lean=atan2(-moving.y,absf(moving.x))*.75
		boost=1.
		if az_state=="active" and az_move=="shield": guard=1.
	elif az_state=="wind":
		var wind=smoothstep(0.,.72,u)
		lean=-.22*wind
		blade=lerpf(blade,angle+1.39,wind)
		if az_move=="shield": guard=wind
		if az_move in ["prism","gate","lotus"]:
			blade=-.84*wind
			guard=wind
		var point=boss+az_aim*78.
		plasma(4,point,65.*u,65.*u,hue)
		ring(point,24.-13.*u,Color(WHITE,.86),2.,-PI*.5,-PI*.5+TAU*u)
	elif az_state=="active":
		pose=2
		lean=clampf(angle,-.6,.6)+.12
		blade=angle-lean+lerpf(1.25,-.98,smoothstep(0.,.71,u))
		if az_move=="orbit":
			blade=TAU*u
			lean=.17*sin(TAU*u)
		if az_move in ["prism","gate","lotus"]:
			pose=0
			lean=-.14+.046*sin(t*21.)
			guard=1.
			blade=-.76+sin(u*TAU)*.18
		if az_move=="echo":
			pose=1
			lean=.1*sin(TAU*u)
			boost=.5*sin(PI*u)
	elif az_state=="recover":
		if az_move in ["shield","prism","gate","lotus"]: guard=1.-smoothstep(0.,.48,u)
		lean=.32*(1.-u)
		blade=lerpf(-.8,blade,smoothstep(0.,.75,u))
	var tint=Color(1.9,1.56,1.97) if cd("flash") else Color.WHITE
	var axis=Vector2(-face*maxf(.001,absf(az_aim.x)),az_aim.y)
	az_figure(at,axis,pose,lean,blade,shell,guard,boost,tint)
	if az_state=="equip" and u>.65:
		plasma(4,boss,335,76,Color(WHITE,sin((u-.65)*PI/.35)))
