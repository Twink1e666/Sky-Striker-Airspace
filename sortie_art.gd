extends "res://stage_lights.gd"

const VISOR=preload("res://art/story/visor.png")
const JADE_SHEET=preload("res://art/story/jade.png")
const ENGINE=preload("res://art/story/eclipse.png")
const CAM_ART=preload("res://art/story/camellia.png")
const SPEC_ART=preload("res://art/story/spectra.png")
const ALLIES=preload("res://art/story/together.png")
# Neither sheet is a uniform grid. Bind each pose at the breastplate.
const RED_CELS=[Rect2(0,0,500,510),Rect2(636,0,323,511),Rect2(961,46,575,408),
	Rect2(76,516,401,508),Rect2(509,515,528,509),Rect2(1070,517,458,480)]
const RED_PINS=[Vector2(295,198),Vector2(765,217),Vector2(1310,235),Vector2(317,790),Vector2(760,711),Vector2(1306,712)]
const GREEN_CELS=[Rect2(0,0,463,499),Rect2(520,0,397,497),Rect2(926,59,610,371),
	Rect2(28,559,462,448),Rect2(526,500,489,524),Rect2(1067,526,399,430)]
const GREEN_PINS=[Vector2(337,184),Vector2(795,198),Vector2(1341,214),Vector2(343,701),Vector2(755,664),Vector2(1362,667)]
const CORE_RECT=Rect2(2,2,968,1019)
const CORONA=Rect2(986,1,534,529)
const WING_BLADE=Rect2(986,534,547,224)
const RAIL=Rect2(910,777,623,185)
const MANEUVERS={"绯樱":"绯樱 · 三闪","棘冠":"翡翠棘冠","食甚":"双星 · 食甚","刺突":"赤线突刺","追刃":"回身追刃","残光":"残光三连","红莲":"红莲散射","逆袈裟":"逆袈裟","断空":"断空重斩",
	"碧落":"碧落雷种","折光":"折光棱阵","翠羽":"翠羽轮舞","合击":"双刃合击","紫电":"紫电贯地","绞轮":"绞轮",
	"森罗":"森罗连华","剑雨":"翠刃剑雨","断月":"断月","回锋":"回锋","幽狱":"幽狱绞杀",
	"贯星":"贯星突袭","围猎":"星核围猎","扇扫":"七重扇扫","裂界":"裂界封锁",
	"棱光炮":"歼星棱光炮","日冕":"日冕风暴","星轨":"交错星轨","双极":"双极齐射","天坠":"卫星天坠"}

const SILVER_TAILS=[Rect2(325,22,192,222),Rect2(807,85,169,214),Rect2(1310,56,228,136),
	Rect2(282,511,206,192),Rect2(799,526,215,215),Rect2(1325,510,195,179)]
const JADE_TIES=[[Rect2(162,275,109,130),Rect2(388,252,73,115)],
	[Rect2(625,226,92,109),Rect2(858,259,65,111)],[Rect2(1448,188,85,80)],
	[Rect2(166,737,114,85),Rect2(426,700,61,104)],[Rect2(577,717,91,109),Rect2(754,771,92,97)],
	[Rect2(1270,760,105,153)]]

func ace_sprite(id,at,axis,frame,lean,tint,velocity=Vector2.ZERO):
	if id==Stage.AZALEA:
		var pose=1 if frame in [1,5] else (2 if frame in [2,3] else 0)
		az_figure(at,axis,pose,lean,[-.42,-1.,0.,.9,.4,-.8][frame],0.,0.,float(frame==2),tint,tint.a<.6)
		return
	var red=id==Stage.ROZE
	var rect=(RED_CELS if red else GREEN_CELS)[frame]
	var pin=(RED_PINS if red else GREEN_PINS)[frame]
	var size=.353 if red else .40
	var flip=1 if axis.x<=0 else -1
	var angle=clampf(atan2(-axis.y,absf(axis.x)),-1.22,1.22)
	var root=Transform2D((lean+angle*([.13,.28,1.,.53,.74,.14][frame]))*flip,Vector2(flip,1),0.,at)
	var zones=[SILVER_TAILS[frame]] if red else JADE_TIES[frame]
	wind_sprite(root,(30 if red else 40)+frame,VISOR if red else JADE_SHEET,rect,pin,size,tint,zones,root.basis_xform_inv(velocity),25. if red else 17.)
	reset_view()

func paint_pilot(a):
	var hue=TONES[a.id]
	var k=1.-a.left/a.span
	var angle=a.axis.angle()
	var frame=0
	var lean=.045*sin(t*3.4)
	var tint=WHITE
	var p=a.p+Vector2(0,4.*sin(t*4.1+a.id))
	if not a.stun and (a!=pilot or not cd("broken")): pilot_blades(a,p,clampf(k,0.,1.),hue)
	if a.fury:
		plasma(4,p,223,256,Color(hue,.39+.1*sin(13.*t)))
		for i in 3:
			var start=i*TAU/3.+t*3.5
			ring(p,78.+4*sin(t*6.),Color(hue,.75),2.4,start,start+.81)
			var tip=p+Vector2.from_angle(start)*78
			plasma(4,tip,45,36,hue)
	if a.state=="wind":
		if a.move in ["刺突","追刃","合击","逆袈裟","断月","回锋"]:
			draw_line(a.p,a.end,Color(hue,.1+.07*k),108)
			draw_dashed_line(a.p,a.end,Color(hue,.85),2,12.)
			for side in [-1,1]:
				var offset=a.axis.orthogonal()*(54.+29.*(1.-k))*side
				draw_line(a.p+offset,a.end+offset,Color(hue,.43),1.6)
			frame=1 if a.move!="追刃" else 5
			lean=-.26*k
			p-=a.axis*15.*sin(k*PI)
		elif a.move=="断空":
			frame=1
			ring(a.p,242,Color(hue,.72),2,angle-1.52,angle+1.52)
			az_edge(a.p,238,angle-1.52,angle-1.52+3.04*k,hue,.85)
			lean=.24*k
		else:
			frame=4
			lean=-.16*k
		plasma(4,p,214,196,Color(hue,.28+.19*sin(k*PI)))
	elif a.state=="rush":
		frame=2
		lean=-.05
		draw_line(a.origin,a.p,Color(hue,.5),8.,true)
		az_edge(a.p,90,angle-1.8,angle+.74,hue,.85)
	elif a.state=="strike":
		frame=3 if a.move in ["刺突","合击","追刃","逆袈裟","断空","断月","回锋"] else 4
		if frame==3:
			lean=.07+.23*sin(PI*k)
			az_edge(a.p,232 if a.move=="断空" else 132,angle-1.62,angle+1.66*minf(1.,k*2.7),hue,1.-k)
	elif a.state=="volley":
		frame=4
		lean=.09*cos(k*TAU*4.)
	elif a.state=="recover":
		frame=5 if k<.72 else 0
		lean=.24*(1.-k)
		p-=a.axis*14*sin(PI*k)
	if (a==pilot and cd("broken")) or a.stun:
		frame=5
		lean=-.47
		tint=Color("c8bada")
	if (a==pilot and cd("flash")) or a.flash>0: tint=Color(1.85,1.62,1.8)
	if a.move in ["剑雨","森罗","幽狱"] and a.state in ["wind","volley"]:
		var scale_k=k if a.state=="wind" else 1.-k
		for j in 5:
			var rad=t*2.8+j*TAU/5.
			var node=p+Vector2.from_angle(rad)*(33+51*scale_k)
			plasma(4,node,63,49,hue)
			ring(node,7.,Color(WHITE,.92),1.6)
	if a.move in ["绯樱","棘冠"] and a.state in ["wind","strike"]:
		var u=k if a.state=="wind" else 1.-k
		for j in (6 if a.id==Stage.ROZE else 9):
			var d=Vector2.from_angle(TAU*j/(6. if a.id==Stage.ROZE else 9.)+t*1.4)
			var v=d.orthogonal()
			var at=p+d*(72.+27.*u)
			draw_colored_polygon(PackedVector2Array([at-d*24,at+v*9,at+d*(18+20*u),at-v*6]),Color(hue,.69))
			draw_line(at-d*20,at+d*23,WHITE,1.4,true)
	ace_sprite(a.id,p,a.axis,frame,lean,tint,a.drift)
	if frame==4:
		var hand=p+a.axis*68.+Vector2(0,-12)
		plasma(4,hand,108,72,Color(hue,.92))
		ring(hand,12+6*cos(14*t),Color(hue,.87),1.7)

func engine_part(rect,anchor,at,rot,factor,tint=WHITE,face=1.):
	draw_set_transform(at,rot,Vector2(face,1.))
	draw_texture_rect_region(ENGINE,Rect2((rect.position-anchor)*factor,rect.size*factor),rect,tint)
	reset_view()

func spectra_world():
	var death=1.-finale/2.85 if screen=="win" else 0.
	var intro=gate_time/gate_length if phase==1 and gate_time>0 else 0.
	var now=t+gate_length-gate_time+death*3.
	var k=1.-pilot.left/pilot.span
	var charge=k if pilot.state=="wind" else (.9*(1.-k) if pilot.state=="volley" else 0.)
	var center=boss+Vector2(525*smoothstep(.33,1.,intro),death*death*260.)
	spectra_lens(center,1.-gate_time/gate_length if gate_time>0 else 0.,death,charge)
	var core=TONES[6]
	var tint=Color(1.7,1.3,1.5) if cd("flash") else WHITE
	tint.a=1.-smoothstep(.42,.84,death)
	plasma(4,center,1090,883,Color(core,(.35+charge*.27)*tint.a))
	if not death and not intro:
		thrust_wake(center,engine_velocity,core,104.,1.)
		if pilot.state=="wind" and pilot.move=="贯星":
			var normal=center.direction_to(pilot.end).orthogonal()
			draw_line(center,pilot.end,Color(core,.18),178.)
			for side in [-1,1]:
				var offset=normal*89.*side
				draw_line(center+offset,pilot.end+offset,Color(core,.88),2.8,true)
			draw_dashed_line(center,pilot.end,WHITE,2.,19.)
			ring(pilot.end,89.,core,2.)
			ring(pilot.end,89.*(1.-k),WHITE,2.)
	var yaw=cos(engine_turn*PI/.24)
	var face=engine_facing*signf(yaw)
	var turn=sin(engine_turn*PI/.24)
	var spindle=center+Vector2(107.*yaw*engine_facing,-28.)
	if turn>0: plasma(4,center,570,346,Color(core,.8*turn))
	var spin=now*.24+sin(now*1.4)*.21+death*2.9
	for j in 3:
		var radius=258+24*j+16*sin(now*1.7+j)
		for s in 5:
			var begin_angle=TAU*s/5.+spin*(j-1.47)
			ring(spindle,radius,Color(core,(.35+.14*j)*tint.a),2. if j else 4.,begin_angle,begin_angle+.89)
	engine_part(CORONA,Vector2(1247,267),spindle,spin,1.21+.19*charge+.7*intro+death-.14*turn,tint)
	# Satellite fins rotate behind and in front of the body on separate depth passes.
	for layer in 2:
		if layer==1:
			var roll=.032*sin(now*1.84)-charge*.07+death*.54-clampf(engine_velocity.y/2680.,-.25,.25)
			# The atlas rail extends into the otherwise empty lower right of the hull cell.
			var pivot=Vector2(372,508)
			roll*=face
			var profile=face*(1.-.38*turn)
			engine_part(Rect2(CORE_RECT.position,Vector2(968,760)),pivot,center,roll,.536,tint,profile)
			engine_part(Rect2(2,762,856,259),pivot,center,roll,.536,tint,profile)
			ring(center,46+7.*charge,Color(core,.65*tint.a),2.3)
			plasma(4,center,247+charge*230,110+charge*260,Color(core,tint.a))
			plasma(4,center,136+226*charge,30.+42*charge,Color(WHITE,tint.a))
		for j in 6:
			if j<phase+1 and gate_time<=0.: continue
			var theta=now*.57+j*TAU/6.
			if int(cos(theta)>0)!=layer: continue
			var side=-1 if j%2 else 1
			var orbit=fin_socket(j,now)
			orbit.x*=yaw
			var deploy=Vector2((-65-48*(j%3))*face,side*(123+55*(j%3)))
			if pilot.move=="贯星": deploy=pilot.axis*82.+pilot.axis.orthogonal()*(side*(80.+33.*(j%3)))
			if pilot.move=="扇扫": deploy=pilot.axis.rotated((j-3)*.216)*186.
			var offset=orbit.lerp(deploy,charge*.9)
			var point=center+offset*(1.+intro*3.+death*2.2)
			var rot=-.23+.6*sin(theta)+.15*cos(now*3+j)
			if pilot.move in ["棱光炮","贯星","扇扫"]:
				rot=lerp_angle(rot,deploy.angle()+PI if pilot.move=="扇扫" else pilot.axis.angle()+PI,charge)
			var gun=j%2==0
			var rect=RAIL if gun else WING_BLADE
			engine_part(rect,rect.get_center(),point,rot,.245+.047*cos(theta),tint)
			plasma(4,point+Vector2(63,0).rotated(rot),79,39,Color(core,tint.a*(.36+charge*.54)))
	if death>0:
		# Both pilots break the uplink on crossing trajectories before the reactor bursts.
		var point=boss+Vector2(29,0)
		for side in [-1,1]:
			var start=Vector2(0,401+side*346.)
			var axis=start.direction_to(point)
			var pass_progress=smoothstep(.02 if side==1 else .11,.35 if side==1 else .44,death)
			var tail=start.lerp(point,clampf(pass_progress*1.44-.7,0.,1.))
			var tip=start.lerp(point,pass_progress*1.33)
			var fade=1.-smoothstep(.32,.55,death)
			var tint_blade=TONES[0] if side==1 else MINT
			if pass_progress>0 and fade>0:
				draw_line(tail,tip,Color(tint_blade,.39*fade),22,true)
				draw_line(tail,tip,Color(WHITE,fade),4,true)
				plasma(4,tip,245,70,Color(tint_blade,fade))
				if side==1: ace_sprite(Stage.ROZE,tip,axis,2,0.,Color(WHITE,fade))
		for i in 28:
			var f=clampf((death-i*.018)*2.5,0.,1.)
			if f<=0 or f>=1: continue
			var at=center+Vector2.from_angle(i*2.4)*(95+(i%5)*42)*f
			plasma(5,at,245*f,245*f,Color(core,1.-f))
			plasma(4,at,423,87,Color(GOLD,1.-f))
		plasma(4,center,1600,840,Color(WHITE,.84*pow(sin(PI*death),6.)))

func ally_pass(k):
	var at=Vector2(1430.-k*1140.,181.+sin(PI*k)*220.)
	ace_sprite(Stage.ROZE,at,Vector2.LEFT,2,-.22,WHITE)
	plasma(4,at+Vector2(99,-17),435,49,Color(TONES[0],.8))

# Both pilots converge on the fixed impact point. The outer circle is the blast radius.
func eclipse_warning(h,k,live):
	var p=h.from
	var fade=clampf(h.life/h.duration,0.,1.)
	var r=h.r
	disc(p,r,Color("120724",.61*fade))
	ring(p,r,Color(h.hue,fade),3.)
	ring(p,r*maxf(.02,1.-k),Color(WHITE,.72*fade),1.8)
	for side in 2:
		var hue=TONES[3+side]
		var theta=PI*side-1.1+3.8*k
		var radius=65.*(1.-smoothstep(.26,1.,k))
		var core=p+Vector2.from_angle(theta)*radius
		ring(p,r-6,Color(hue,fade),4.,theta-1.13,theta+.97)
		if live: continue
		for i in 7:
			var a=theta-i*.08
			disc(p+Vector2.from_angle(a)*(radius+i*1.45),8.-i,Color(hue,.63))
		plasma(4,core,81,78,hue)
		disc(core,12.,INK)
		ring(core,12.,hue,2.7)
		ring(core,12.,WHITE,2.,theta+.2,theta+1.82)
	if live: plasma(4,p,r*3.2,r*3.,Color(h.hue,fade))

func draw_hazard(h):
	var c=h.hue
	var live=h.wait<=0
	var k=1.-h.wait/h.delay
	if h.kind=="aid":
		if h.wait<.6 and not live: draw_dashed_line(h.from,h.to,MINT,2.,13.)
		return
	if h.get("binary",false):
		eclipse_warning(h,k,live)
		return
	if h.kind=="seed":
		camellia_bud(h.from,h.r,c,k,t+h.wait,.63 if not live else 1.)
		disc(h.from,h.r,Color(c,.17))
		ring(h.from,h.r,Color(c,.76),2.)
		ring(h.from,h.r*(1.-k),WHITE,2.5)
		plasma(4,h.from,152,138,c)
		return
	var axis=h.from.direction_to(h.to)
	var normal=axis.orthogonal()
	if h.kind in ["petal","thorn","eclipse"]:
		var u=k if not live else 1.-h.life/h.duration
		var center=h.from.lerp(h.to,.12*k if not live else .12+.88*u)
		var edge=center+axis*(37+26*u)
		var width=normal*(10+7*u)
		if h.kind=="eclipse":
			# Segmented conduits feed the two stars, distinct from Camellia's spearheads.
			for j in 5:
				var d=h.from.lerp(h.to,fposmod(j*.2+u*.47,1.))
				var w=normal*(6.+3.*u)
				draw_colored_polygon(PackedVector2Array([d-axis*19,d+w,d+axis*10,d-w]),Color(c,.85))
				draw_line(d-axis*8,d+axis*6,WHITE,2.,true)
			ring(h.to,14.+6.*k,Color(c,.86),2.3)
		else:
			draw_colored_polygon(PackedVector2Array([center-axis*22,center+width,edge,center-width]),Color(c,.87))
			draw_line(center-axis*17,edge,WHITE,2.)
			for side in [-1,1]:
				if h.kind=="petal":
					var tip=center+width*side*1.4
					draw_line(tip,tip+axis*51,c,3.,true)
					for j in 3:
						var v=tip+axis*(29*j-40)+normal*side*(9.+8.*sin(t*6.+j))
						var d=axis.rotated(t*4.+j*1.8)
						var w=d.orthogonal()*4.
						draw_colored_polygon(PackedVector2Array([v-d*12,v+w,v+d*6,v-w]),Color(c,.9))
				else:
					for j in 3:
						var d=center-axis*(j*19)
						var tip=d+side*normal*(33.-j*5.)-axis*26
						draw_colored_polygon(PackedVector2Array([d+axis*9,tip,d-axis*23,d-normal*side*5]),Color(c,.78))
						draw_line(d,tip,Color(WHITE,.79),1.8,true)
	if not live:
		draw_line(h.from,h.to,Color(c,.16+.20*k),h.r*2)
		for side in [-1,1]:
			var shift=normal*side*h.r
			draw_line(h.from+shift,h.to+shift,Color(c,.73),1.7)
		draw_dashed_line(h.from,h.to,Color(WHITE,.68),1.+2.*k,14.)
		plasma(4,h.from,71+83*k,67+71*k,Color(c,.93))
	else:
		var fade=minf(1.,h.life*9.)
		draw_line(h.from,h.to,Color(c,fade*.36),h.r*2.45)
		draw_line(h.from,h.to,Color(c,fade),h.r*2.)
		draw_line(h.from,h.to,Color(WHITE,fade*.92),h.r*1.12)
		draw_set_transform(h.from,axis.angle())
		var distance=h.from.distance_to(h.to)
		plasma(2,Vector2(distance*.5,0),distance,maxf(52,h.r*3.),Color(c,.86*fade))
		reset_view()

func landscape(now):
	if not run_kind or screen not in ["fight","pause","lose","win"]:
		super(now)
		return
	if chapter==Stage.SPECTRA:
		backdrop(SPEC_ART,44,Color("c733ac") if phase<3 else Color("ff4935"))
	else:
		super(route_clock+maxf(0.,now-t))
	route_depth(now)

func make_contact():
	var k=clampf(1.-gate_time/gate_length,0.,1.)
	var settle=smoothstep(.035,.68,k)
	var brake=1.-settle
	var pulse=sin(PI*k)
	var hue=TONES[chapter]
	var at=boss
	match chapter:
		Stage.ROZE:
			var q=boss+Vector2(576,-284)
			at=q.lerp(boss,smoothstep(.075,.44,k))+Vector2(-58,37)*sin(PI*smoothstep(.2,.76,k))
			for j in 3:
				var p=at+Vector2(0,(j-1)*16)
				tracer(q+Vector2(0,54*j),p,42,Color(hue,pulse))
			petal_flight(at,Vector2(-1,.32).normalized(),hue,k,413.,24)
			ace_sprite(chapter,at,Vector2(-1,brake*.49).normalized(),2 if k<.42 else (3 if k<.65 else 0),-.21*brake,WHITE)
			gleam(at+Vector2(-79,18),97,hue,maxf(0.,1.-absf(.45-k)*6.))
		Stage.CAMELLIA:
			at+=Vector2(45.*brake,-279.*brake)
			camellia_bud(at,245.,hue,1.-settle,k*1.18,pulse*.95)
			for i in 8:
				var d=Vector2.from_angle(i*TAU/8.+k*1.18)
				tracer(at+d*344.,at+d*(92.+151.*brake),59,Color(hue,pulse))
			ace_sprite(chapter,at,Vector2.LEFT,4 if k<.55 else 0,.17*brake,WHITE)
			gleam(at+Vector2(-53,-11),87.,hue,pulse)
		Stage.PAIR:
			var q=partner.p+Vector2(364,553)*brake
			at=pilot.p+Vector2(469,-641)*brake
			linked_axes(q,at,k,pulse)
			for a in [partner,pilot]:
				var v=q if a==partner else at
				var offset=Vector2(351.,407. if a==partner else -407.)
				tracer(v+offset,v,104.,Color(TONES[a.id],pulse))
				ace_sprite(a.id,v,Vector2(-1,-signf(offset.y)*brake).normalized(),2 if k<.54 else 0,-.21*brake,WHITE)
				gleam(v,104.,TONES[a.id],maxf(0.,1.-absf(.43-k)*7.))
		Stage.AZALEA:
			# The actual approach starts at az_origin after this lock releases.
			var coil=1.-smoothstep(.76,1.,k)
			at+=Vector2(-321.,101.)*coil+Vector2(398.,-386.)*brake
			for side in [-1,1]:
				var offset=Vector2(4.,side*21.)
				tracer(at+Vector2(308.,-118.+side*49.),at+offset,49.,Color(AZ_VIOLET,pulse))
			iris_plates(at,k,AZ_VIOLET)
			az_figure(at,az_aim,1,-.18,.6,0.,0.,1.,Color(WHITE,settle))
		Stage.ZEKE:
			if not enraged:
				at+=Vector2(126,-541)*brake
			else:
				var tear=smoothstep(.32,.68,k)
				for side in [-1,1]:
					var q=at+Vector2(-625,side*442)
					var end=at.lerp(q,tear)
					tensile_chain(end,q,GOLD,pulse)
					gleam(end,72.,RED,pulse)
				at+=Vector2(sin(k*89.)*12,cos(k*116.)*8)*pulse
			steel_wings(at,k,enraged)
			zeke_sprite(at,z_axis,mode,WHITE,brake*.44+.16*pulse)
			if enraged: gleam(at,154.,RED,.52*pulse*pulse)
		Stage.HAMP:
			at+=Vector2(493*brake,-127*brake+48*pulse)
			for side in [-1,1]:
				var q=at+Vector2(111.,side*69.)
				tracer(q+Vector2(491,side*70.),q,138.,Color(GOLD,.86))
				var socket=at+Vector2(-54,side*133)
				draw_set_transform(socket+Vector2(41,side*395)*brake,brake*side*.63)
				part(4,Vector2.ZERO,202.,Color(WHITE,1.-smoothstep(.50,.71,k)))
				reset_view()
			draw_hamp(at,-.23*brake+.087*pulse,.369,WHITE)
			heavy_vents(at,k,GOLD)

func broken_link():
	if not departed: return
	var elapsed=t-departed.at+(1.24-finale if screen=="win" else 0.)
	var k=clampf(elapsed/.78,0.,1.)
	if k>=1.: return
	var a=departed.p
	var b=departed.end
	var c=TONES[departed.id]
	for side in [a,b]:
		var q=side.lerp((a+b)*.5,pow(1.-k,3.))
		draw_line(side,q,Color(c,.86*(1.-k)),2.3,true)
		gleam(q,49,c,1.-k)
	var p=a+Vector2(51*k,201*k*k)
	ace_sprite(departed.id,p,departed.axis,5,.51*k,Color(WHITE,1.-smoothstep(.12,.8,k)))
	petal_flight(p,Vector2.DOWN,c,k,169.,9,true)

func ace_world():
	if chapter==Stage.SPECTRA:
		spectra_world()
		if screen!="win" and gate_time<=0: draw_seals()
		if assist>0: ally_pass(1.-assist)
	elif screen=="win":
		var k=1.-finale/1.24
		var away=Vector2(1 if boss.x>720 else -1,-.66).normalized()
		var at=boss+away*k*k*1160
		if pilot.id==Stage.ROZE:
			petal_flight(boss,-away,TONES[0],k,323.,24)
			tracer(boss,at,91,Color(TONES[0],sin(k*PI)))
		else:
			if chapter==Stage.PAIR: broken_link()
			var c=TONES[pilot.id]
			at=boss+Vector2(77.*k,483.*k*k)
			away=pilot.axis
			if pilot.id==Stage.CAMELLIA:
				camellia_bud(boss,89.+158.*k,c,k,k*1.39,sin(k*PI))
			else: iris_plates(boss,k,c,true)
			petal_flight(boss,Vector2.DOWN,c,k,319.,21,true)
		ace_sprite(pilot.id,at,away,5 if k<.27 or pilot.id!=Stage.ROZE else 2,-.12,Color(WHITE,1.-smoothstep(.45,.93,k)))
		plasma(4,at,221,71,Color(TONES[pilot.id],1.-k))
		return
	else:
		if chapter==Stage.PAIR: broken_link()
		for e in echoes: ace_sprite(e.id,e.p,e.axis,2,0.,Color(TONES[e.id],e.life*2.))
		if partner:
			var synced=pilot.move=="合击" and pilot.state=="wind"
			if synced: linked_axes(pilot.p,partner.p,1.-pilot.left/pilot.span,.97)
			else: draw_dashed_line(pilot.p,partner.p,Color(WHITE,.15),2.,10.)
			paint_pilot(partner)
		paint_pilot(pilot)
	if screen!="win":
		for order in arrivals:
			var side=1 if order.p.x<720 else -1
			for i in 3:
				arrow(order.p.x+side*(10+i*14),order.p.y,side,Color(GOLD,.73+.25*sin(t*13.-i)))
		for h in hazards: draw_hazard(h)
		if pilot.move=="天坠" and pilot.state=="wind":
			for i in 8:
				var x=86+i*179
				if hazards.any(func(h): return h.from.x==x): continue
				for y in [228,656]:
					draw_line(Vector2(x-56,y),Vector2(x+56,y),MINT,2.)
					arrow(x-69,y,1,MINT)
					arrow(x+69,y,-1,MINT)

func zeke_world():
	if screen!="win": steel_combat()
	elif finale>0: steel_wings(boss,1.-finale/1.24,true)
	if enraged and screen!="win":
		box(0,0,1440,810,Color("4509283b"))
		for j in 3:
			var r=152+fposmod(t*43.+j*29,87)
			var angle=t*2.+j*TAU/3.
			ring(boss,r,Color("ff2d6d",.55*(239.-r)/87.),3.,angle,angle+1.5)
	super()
	if enraged and screen!="win": plasma(4,boss,263,47,Color("ff3059",.61+.27*sin(t*9.)))

func hud():
	super()
	if run_kind and arena==Arena.ZEKE and phase==1:
		var gate=166+1108*.6
		box(gate-2,766,4,16,WHITE)
		poly([gate-5,762,gate+5,762,gate,767],GOLD)

func front_hud():
	if not run_kind or arena!=Arena.SWARM:
		super()
		return
	panel(320,734,800,53,PANEL,TONES[chapter])
	if cd("radio")>0:
		mid(720,768,radio_line,18,ICE,775)
		box(333,782,769*cd("radio")/4.,2,TONES[chapter])
		return
	label(341,769,"道中   %02d / %02d     "%[wave_index+1,SECTORS[chapter].size()]+SECTORS[chapter][wave_index],18)
	for j in SECTORS[chapter].size():
		var w=280./SECTORS[chapter].size()
		var k=1. if j<wave_index else (1.-float(wave_alive)/wave_size if j==wave_index else 0.)
		bar(665+w*j,758,w-5,8,k,TONES[chapter])
	label(975,769,"敌机   × %02d"%wave_alive,17,ICE)

func ace_bar(x,w,a,ratio):
	var tint=TONES[a.id]
	panel(x,729,w,63,PANEL,tint)
	label(x+17,756,"终极闪术兵器 · 斯佩克特拉" if a.id==Stage.SPECTRA else TARGETS[a.id],19)
	if core_seals:
		label(x+285,756,"先击毁能量无人机，解除护盾",17,SEAL_TINT)
		label(x+756,756,"剩余 ×%d"%core_seals.size(),17,WHITE)
	elif w>700:
		if chapter==Stage.SPECTRA: label(x+287,756,"双座联动    /    0%d"%phase,16,AZ_VIOLET)
		else: label(x+250,756,CALLSIGNS[a.id],16,tint)
		if breach>0: label(x+699,756,"破盾硬直   /   %.1f s"%breach,17,MINT)
		else: bar(x+703,744,298,9,cd("broken")/break_duration() if cd("broken") else stagger/BREAK_LIMIT,GOLD)
	if chapter==Stage.SPECTRA and not core_seals and breach<=0:
		label(x+1008,756,"可攻击",14,MINT)
	if a.fury: label(x+170,756,"狂暴",16,RED)
	var move_x=x+884 if core_seals else x+w*.45
	if cd("broken") and a==pilot: label(move_x,756,"失衡",16,GOLD)
	elif a.state in ["wind","volley","rush"]: label(move_x,756,MANEUVERS.get(a.move,""),17,tint)
	label(x+w-97,757,"%.1f %%"%(100.*ratio),18)
	if a==pilot:
		var top=WING_HP if a.id==Stage.AZALEA else ACE_HP[chapter]
		boss_meter(x+17,768,w-34,12,ratio,Color("6484ac") if core_seals else tint,top)
	else: bar(x+17,768,w-34,12,ratio,tint)
	if chapter==Stage.PAIR and not a.fury: box(x+w*.5-2,765,4,18,WHITE)
	for j in range(1,10): box(x+16+(w-34)*.1*j,768,2,12,Color("431525a8"))

func ace_hud():
	if not pilot: return
	if partner:
		ace_bar(144,569,pilot,boss_hp/ACE_HP[chapter])
		ace_bar(727,569,partner,maxf(0.,partner.hp)/WING_HP)
	else:
		var top=WING_HP if pilot.id==Stage.AZALEA else ACE_HP[chapter]
		ace_bar(144,1152,pilot,boss_hp/top)

# The entry plate uses the same silhouette as the pilot's signature cast.
func squadron_seal(p,c,u,progress):
	if u<.01: return
	var ink=Color(c,.85*u)
	var shine=Color(WHITE,.81*u)
	var spin=.55*(1.-smoothstep(.04,.47,progress))
	for side in [-1,1]:
		var theta=.3+side*PI*.5+spin
		ring(p,53.,Color(c,.44*u),1.5,theta-1.19,theta+1.19)
		feather(p+Vector2.from_angle(theta+1.27)*53.,Vector2.from_angle(theta+2.84),12.,3.,shine)
	plasma(4,p,191.,109.,Color(c,.34*u))
	match chapter:
		Stage.ROZE:
			var d=Vector2(.66,-.75).rotated(-spin)
			feather(p,d,113,5.,ink)
			feather(p-d*23,d.orthogonal(),42.,4.,shine)
			for side in [-1,1]:
				var n=d.orthogonal()*side
				feather(p+n*19.,d.rotated(side*.29),47.,6.,ink)
		Stage.ZEKE:
			for side in [-1,1]:
				for j in 3:
					var q=p+Vector2((22.-4.*j)*side,j*13.-8.)
					feather(q,Vector2(side,-.71-spin).normalized(),57.-j*14.,5.,ink)
			feather(p,Vector2.DOWN,54.,5.,shine)
		Stage.HAMP:
			for j in 3:
				var q=p+Vector2(0,j*18.-13.)
				for side in [-1,1]:
					var n=Vector2(side,-.46-spin)
					draw_line(q,q+n*(36.-j*5.),ink if j else shine,6.-j,true)
		Stage.AZALEA:
			for i in 8:
				var v=Vector2.from_angle(i*PI*.25+spin)
				feather(p+v*29.,v.rotated(.63),36.,6.,ink)
			ring(p,12.,shine,2.)
		Stage.CAMELLIA:
			camellia_bud(p,44.,c,.88,spin,u)
			feather(p,Vector2.UP,22.,6.,shine)

func arrival_banner():
	var elapsed_gate=gate_length-gate_time
	var u=smoothstep(0.,.28,elapsed_gate)*smoothstep(0.,.32,gate_time)
	var c=TONES[chapter]
	var nameplate=TARGETS[chapter]
	var caption=CALLSIGNS[chapter]+"   /   HOSTILE"
	if chapter==Stage.SPECTRA:
		nameplate="终极闪术兵器  ·  斯佩克特拉"
		caption="SPECTRA    /    TWIN NEURAL LINK"
		if phase>1:
			c=Color("d881ff") if phase==2 else Color("ff9461")
			caption="SPECTRA    /    PHASE 0%d"%phase
			nameplate="斯佩克特拉  ·  共振" if phase==2 else "斯佩克特拉  ·  日冕超载"
	elif chapter==Stage.ZEKE and enraged:
		nameplate="泽克  ·  失控"
		caption="OVERRIDE    /    神经控制权丧失"
		c=RED
		for i in 8:
			var a=Vector2.from_angle(i*TAU/8.+.14*sin(real_t))
			draw_line(boss,boss+a*1350,Color(c,.23*u),3.)
		plasma(4,boss,680*u,506*u,Color(c,.28*u))
	var dx=112*(1.-u)
	var expanded=chapter in [Stage.SPECTRA,Stage.PAIR] or (chapter==Stage.ZEKE and enraged)
	if expanded:
		poly([0,0,641,0,437,810,0,810],Color("06102e",u*.75))
		headline(56,94,"0%d     /     "%(chapter+1)+("FINAL CONTACT" if chapter==6 else "SIGNAL DETECTED"),20,Color(c,u))
		ln(56,118,523,118,Color(c,u*.58),1.)
	else:
		poly([0,147,330,147,310,201,0,201],Color("06102e",.74*u))
		label(55-dx,183,"0%d    /    "%(chapter+1)+TITLES[chapter],20,Color(ICE,u))
	box(44,724,196,44,Color("06102e",.63*u))
	label(55,753,"单击或按 Enter 跳过",16,Color(ICE,u))
	if chapter==Stage.SPECTRA and phase>1:
		# Reveal one lit blade socket per shield drone during redeployment.
		for i in core_seals.size():
			var p=Vector2(81.-dx+71.*i,422)
			var a=u*smoothstep(.12+i*.12,.42+i*.12,elapsed_gate)
			var v=Vector2.from_angle(-1.15)
			feather(p,v,85.,15.,Color(c,a))
			feather(p,v,48.,6.,Color(WHITE,a))
			gleam(p,55.,c,a*.75)
		label(55-dx,516,"能量无人机   × %d"%core_seals.size(),20,Color(ICE,u))
	elif chapter in [Stage.SPECTRA,Stage.PAIR]:
		story_panel(AZ_CARDS[0],61-dx,229,373,116,18,Vector2(401,118),2.42,u)
		story_panel(CAM_ART,284-dx,229,373,116,18,Vector2(413,0),2.40,u)
		for j in 2:
			var x=68+j*224-dx
			ln(x,489,x+201,489,Color(TONES[3+j],u),3.)
			label(x,517,["阿泽莉亚","卡米丽娅"][j],18,Color(WHITE,u))
	elif chapter==Stage.ZEKE and enraged:
		story_panel(ROZE_ART,57-dx,342,372,177,25,Vector2(454,167),1.84,u)
		ln(57-dx,549,374-dx,549,Color(c,u),2.)

	draw_set_transform(Vector2(-dx,-81))
	poly([0,281,681,281,630,435,0,435],Color("090c24",.92*u))
	box(55,305,43,3,Color(c,u))
	label(111,314,caption,17,Color(c,u))
	label(55,396,nameplate,39,Color(WHITE,u))
	if not expanded:
		squadron_seal(Vector2(541,358),c,u,elapsed_gate/gate_length)
		box(0,432,630.*elapsed_gate/gate_length,3,Color(c,u*.82))
	reset_view()
	if gate_text==TARGETS[chapter]: return
	box(0,640,1440,62,Color("080d24",.86*u))
	mid(720,680,gate_text,22,Color(WHITE,u),1300)
	box(0,700,1440*elapsed_gate/gate_length,2,Color(c,u))

const SEAL_TINT=Color("6aebff")

func draw_seals():
	if not core_seals:
		if breach>0:
			if breach>1.32:
				var fade=(breach-1.32)/.33
				var size=529.-95.*fade
				plasma(23,boss,size,size,Color(SEAL_TINT,fade*fade))
			ring(boss,131.,MINT,3.4,-PI*.5,TAU*breach/1.65-PI*.5)
			plasma(4,boss,273,72,Color(MINT,.72))
		return
	for node in core_seals:
		draw_line(boss,node.p,Color(SEAL_TINT,.34),1.9,true)
		var flow=node.p.lerp(boss,fposmod(.74*t+node.slot*.41,1.))
		plasma(4,flow,46,31,SEAL_TINT)
	plasma(23,boss,434.,434.,Color(SEAL_TINT,.95))
	for node in core_seals:
		var p=node.p
		var c=GOLD if node.stun else SEAL_TINT
		var fan=(node.slot+node.salvos)%2==1
		if node.warn:
			if fan:
				for side in [-1,1]:
					for i in [0,2]:
						draw_dashed_line(p,p+node.vector.rotated(side*(.175+.142*i))*280.,Color(c,.72),1.6,9.)
			else:
				draw_line(p,p+node.vector*1680.,Color(TONES[6],.27),24.)
				draw_dashed_line(p,p+node.vector*1680.,Color(WHITE,.83),1.7,14.)
		var rect=WING_BLADE if node.slot%2 else RAIL
		var tilt=node.vector.angle()+PI
		if not node.warn: tilt+=.13*sin(t*4.+node.slot)
		var launch=smoothstep(0.,.38,node.age)
		var theta=(t+gate_length-node.age)*.57+node.slot*TAU/6.
		tilt=lerp_angle(-.23+.6*sin(theta)+.15*cos((t+gate_length-node.age)*3+node.slot),tilt,launch)
		var zoom=lerpf(.245+.047*cos(theta),.217,launch)
		plasma(4,p,204,94,Color(c,.44))
		engine_part(rect,rect.get_center(),p,tilt,zoom,Color(1.9,1.8,2.) if node.flash else WHITE)
		if node.warn:
			var k=clampf(1.-node.fire/.68,0.,1.)
			plasma(4,p+node.vector*42.,57.+69.*k,50.+84.*k,TONES[6])
		for side in [-1,1]:
			var a=side*PI*.5+t*1.2
			ring(p,47.,c,2.,a,a+1.17)
		if node.age<.36: continue
		box(p.x-46,p.y-62,92,11,INK)
		box(p.x-44,p.y-60,88*clampf(node.hp/node.max_hp,0,1),7,c)
		for j in 3: box(p.x-22+22*j,p.y-60,2,7,INK)


# Player-only strips. Pins are the centre of mass, not the bounding-box centre.
const RED_SUPPORT=preload("res://art/roze_support.png")
const BLACK_SUPPORT=preload("res://art/zeke_support.png")
const ROZE_PIN=[Vector2(255,203),Vector2(792,195),Vector2(1274,232),
	Vector2(246,747),Vector2(734,739),Vector2(1271,742)]
const TAIL_ZONE=[Rect2(9,4,230,209),Rect2(532,60,221,164),Rect2(1049,39,229,155),
	Rect2(97,514,151,196),Rect2(502,555,202,202),Rect2(1085,553,192,213)]
const ZEKE_PIN=[Vector2(279,216),Vector2(750,230),Vector2(1274,235),Vector2(232,733),Vector2(739,732)]
const ZEKE_CELS=[Rect2(2,2,508,507),Rect2(516,2,448,507),Rect2(980,2,555,507),
	Rect2(2,514,505,508),Rect2(511,514,516,508)]
const BIT_RECT=Rect2(1146,666,289,198)
const MAGENTA=Color("ff389c")

func attack_pose(armor,u,guard,rush,charge):
	if rush: return 2
	if guard or roze.launch>0: return 4 if armor else 5
	if charge: return 1
	if u<1:
		if armor and not melee and u>.5: return 4 if u<.87 else 0
		var reverse=swing_dir>0
		if u<.24: return 3 if reverse else 1
		if u<.48: return 2
		if u<.82: return (1 if armor else 4) if reverse else 3
		return 0
	if roze.entry>.22: return 4 if armor else 2
	if slipstream.length()>230 and slipstream.dot(aim())>95: return 2
	return 0

func roze_body(at,bank,u,guard,dash,charge):
	var armor=kit.form==2
	var rush=dash or not roze.dash_attack.is_empty()
	var frame=attack_pose(armor,u,guard,rush,charge)
	var pin=ZEKE_PIN[frame] if armor else ROZE_PIN[frame]
	var src=ZEKE_CELS[frame] if armor else Rect2((frame%3)*512,int(frame>=3)*512,512,512)
	var zoom=.341 if armor else .295
	var jet_color=GOLD if armor else MAGENTA
	var tilt=bank-.18*charge
	if u<1 and not rush:
		tilt+=swing_dir*.25*sin(TAU*u)
		at.x+=19.*sin(PI*u)
	if frame==4 and armor: at.x-=11.*sin(PI*maxf(0.,u-.5)*2.)
	var enter=roze.entry/.52
	if enter>0:
		tilt-=.28*enter
		at.x-=52.*enter*enter
	var base=pose_basis*Transform2D(tilt,at)
	var hot=Color("ff9da1") if cd("impact_red") and not wound_guarded and int(t*18)%2 else Color.WHITE
	var tex=BLACK_SUPPORT if armor else RED_SUPPORT
	var dst=Rect2(src.position-pin,src.size)
	if rush or enter>.62:
		var direction=dash_dir if dash else pose_basis.x
		for i in [3,2,1]:
			draw_set_transform(base.origin-direction*27.*i,base.get_rotation(),base.get_scale()*zoom)
			draw_texture_rect_region(tex,dst,src,Color(MAGENTA,.33-i*.083))
	if armor:
		# The vent moves with the skirts as they sweep back into boost position.
		var vent=[Vector2(-20,29),Vector2(-24,25),Vector2(-35,12),Vector2(-19,25),Vector2(-16,27)][frame]
		draw_set_transform_matrix(base*Transform2D(-.27 if frame==2 else -1.28,vent))
		jet(Vector2.ZERO,GOLD,94. if rush else 32.+6.*sin(t*7.),10.,t)
		draw_set_transform_matrix(base.scaled_local(Vector2.ONE*zoom))
		draw_texture_rect_region(tex,dst,src,hot)
		draw_set_transform_matrix(base)
		plasma(4,vent,41+12.*sin(t*7.),26,GOLD)
		if frame==4 and u<1: plasma(4,Vector2(95,-18),95,43,MAGENTA)
	else:
		var air=base.basis_xform_inv(slipstream*1.26-tip_lag*.26)
		wind_sprite(base,60+frame,tex,src,pin,zoom,hot,[TAIL_ZONE[frame]],air,19.)
	if charge>0 or rush:
		draw_set_transform_matrix(base)
		var tip=Vector2(83,-7) if frame==2 else (Vector2(36,-74) if armor else Vector2(-70,-15))
		plasma(4,tip,92 if rush else 71*charge,54,jet_color)
		if rush: plasma(1,Vector2(1,-4),253,22,MAGENTA)
		if charge: ring(Vector2.ZERO,83 if armor else 73,MAGENTA,2,-PI/2,-PI/2+TAU*charge)
	pose_transform()

func escort_art(i,now):
	var at=support.bees[i]
	if at==Vector2.ZERO: return
	var pulse=support.flash[i]/.17
	var a=aim().angle()+.08*sin(6.*now+i)
	if support.dash_attack: a=support.dash_attack.axis.angle()
	if support.fusion: a=support.barrel.angle()+(i-1)*.43*support.fusion
	if support.disabled:
		var remain=support.disabled
		if remain<9.54 and remain>.6: return
		if remain>9.54: a+=(10.-remain)*10.
		else: a+=remain*5.
	if not kit.form: a=(at-pos).angle()
	var opacity=1.
	if support.disabled: opacity=maxf(smoothstep(9.54,9.94,support.disabled),1.-smoothstep(.24,.6,support.disabled))
	draw_set_transform(at,a,Vector2.ONE*(.35+.65*opacity))
	jet(Vector2(-9,0),GOLD,24.+pulse*25.,5.,now)
	var zoom=.155+.014*sin(i+now*4.)
	draw_texture_rect_region(BLACK_SUPPORT,Rect2((BIT_RECT.position-Vector2(1314,764))*zoom,BIT_RECT.size*zoom),BIT_RECT,Color(WHITE,opacity))
	plasma(4,Vector2(6,0),15.+pulse*50.,12.+pulse*27.,MAGENTA)
	if pulse>0: plasma(1,Vector2(24,0),65.*pulse,11.,GOLD)
	reset_view()

func fighter(now):
	if fusion:
		fusion.art.paint(self,fusion,now)
		if fusion.active: return
	super(now)
	if support and (support.flight_order() or (roze and (kit.form==2 or roze.launch>0))): draw_escorts(now)
	if not roze: return
	if roze.entry>0:
		var u=1.-roze.entry/.52
		var glow=Color(MAGENTA,sin(PI*u))
		draw_set_transform(pos,roze.entry_axis.angle())
		plasma(1,Vector2(-70,0),436*(1.-u),42,glow)
		for i in 3:
			var angle=i*TAU/3.+u*1.45
			draw_arc(Vector2.ZERO,125.-55.*u,angle,angle+1.52,18,glow,2.,true)
		reset_view()
	if roze.barrier>0 or roze.ward:
		var c=Color("ff72bc") if roze.ward else Color("ffd669",.38+.6*roze.barrier/1500.)
		plasma(23,pos,212,212,c)
		if roze.barrier: ring(pos,98,c,2,-PI/2,-PI/2+TAU*roze.barrier/1500.)

func draw_escorts(now):
	for i in 3: escort_art(i,now)
	if support.fusion:
		var k=1.-support.fusion/3.
		var at=support.hub
		var dir=support.barrel
		draw_dashed_line(at,at+dir*1750.,Color("ec8fff8a"),1.7,15.)
		for j in 3:
			var a=TAU*j/3.+now*4.
			ring(at,105.-k*58.,payload.VOID,3.,a,a+1.67)
		for j in 51:
			var u=fposmod(j*.35+now*.92,1.)
			disc(at+Vector2.from_angle(j*2.4+u)*((1.-u)*116.),1.+u*3.,Color(payload.VOID,u))
		plasma(4,at,156.*k,156.*k,payload.VOID)
		disc(at,26.*k,INK)
		ring(at,31.,WHITE,2.2,-PI/2,-PI/2+k*TAU)
		mid(at.x,at.y+6,"%.1f"%support.fusion,15)
		var target=payload.highest(self)
		if target!=null:
			for j in 4:
				var a=now*2.+j*PI*.5
				ring(target,94.-k*42.,Color("e198ff"),3.,a,a+.77)
