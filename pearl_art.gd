extends "res://pearl.gd"

const OceanRig=preload("res://pearl_rig.gd")
const OCEAN=preload("res://art/pearl/world.png")
const ABYSS=Color("060f2b")
const AQUA=Color("71faff")
const ORCHID=Color("b68aff")
const WATER_SIZE=[.352,.386,.374,.465,.452,.39,.522,.508]
var merfolk=OceanRig.new()
var crossing=preload("res://pearl_crossing.gd").new()

func landscape(now):
	if not sea:
		super(now)
		return
	var deep=smoothstep(.0,.76,sea.main.born/sea.main.birth) if phase==3 and sea.main.id==Tide.KALEIDO else 0.
	draw_texture_rect_region(OCEAN,Rect2(-28,-28,1496,866),Rect2(0,222+sin(now*.13)*68,1200,695))
	box(-28,-28,1496,866,Color("03112aab").lerp(Color("18062ec2"),deep))
	plasma(27,Vector2(720,405),1490,860,AQUA.lerp(ORCHID,deep))
	for group in 3:
		for j in 10:
			var z=group*2.5+j*.9
			var p=Vector2(fposmod(now*(45.-group*8.)+group*601+j*36.,1810.)-160.,175.+206.*group+sin(now*.83+z)*24.+cos(z*.5)*14.)
			draw_set_transform(p,.13*cos(z+now),Vector2.ONE*(.41+group*.25+.13*cos(z)))
			var tint=Color("020e255a")
			poly([-8,0,1,-4,13,0,1,4],tint)
			poly([-7,0,-15,-4-sin(now*8.+j),-15,4],tint)
	reset_view()
	for i in 78:
		var z=fposmod(841.1*i-now*(19.+i%9*4),920.)
		var p=Vector2(fposmod(i*595.31+sin(now*1.2+i)*17.,1480.),z-45.)
		if i%5: disc(p,1.+i%3*.38,Color(ICE,.18+.13*sin(i+now)))
		else: seawater(p,4.+i%13,ICE,.24)
	for j in 2:
		var curve=PackedVector2Array()
		for i in 66:
			curve.append(Vector2(i*24-40,785+23*sin(i*.21+now*.65+j*4.)+12*sin(i*.28-now+j)))
		curve.append_array(PackedVector2Array([Vector2(1520,870),Vector2(-40,870)]))
		draw_colored_polygon(curve,Color("09153c8c"))
		draw_polyline(curve,Color(AQUA,.28),2.,true)

func seawater(p,r,c,opacity):
	disc(p,r,Color(c,opacity*.15))
	ring(p,r,Color(c,opacity*.85),maxf(1.,r*.034))
	ring(p,r*.86,Color(WHITE,opacity),maxf(1.,r*.057),3.66,4.58)
	ring(p,r*.82,Color(ORCHID,opacity*.72),maxf(1.,r*.067),.56,1.52)
	disc(p-Vector2(.5,.54)*r,r*.09,Color(WHITE,opacity))

func jewel_tip(p,d,r,c):
	draw_set_transform(p,d.angle(),Vector2.ONE*r)
	poly([-1.,0,-.28,-.36,1.,0,-.28,.36],ABYSS)
	poly([-.8,0,-.25,-.29,.87,0,-.25,.29],c)
	poly([-.8,0,-.26,-.25,.87,0],WHITE)
	poly([-.53,0,-.23,.15,.27,0],ORCHID)
	reset_view()

func paint_cast(a,p,c,u,r):
	# The brightest stroke follows the moment of release, not the telegraph.
	if u>.75: return
	var alpha=1.-smoothstep(.12,.75,u)
	var d=a.axis
	var tip=p+d*r*(.65+u)
	if a.id in [Tide.MER,Tide.KIT]:
		for j in 4:
			seawater(tip+d.orthogonal()*(j-1.5)*u*86.,(9.+j*3.)*alpha,c,alpha*.84)
	elif a.id in [Tide.REINO,Tide.KALEIDO]:
		for j in range(-1,2):
			var path=PackedVector2Array()
			for i in 13:
				var z=i/12.
				var turn=j*sin(z*PI+u*5.)*.64
				path.append(p+d.rotated(turn)*r*(.39+u*2.1)*z)
			draw_polyline(path,Color(c,alpha*.75),2.,true)
			jewel_tip(path[-1],path[-1]-path[-2],14.*alpha,c)
	else:
		for side in [1,-1] if a.id==Tide.HAV else [1]:
			var start=d.angle()+side*(1.69-u*3.)
			for i in 14:
				var s=start+side*(i-8)*.115
				ring(p,r*(1.08+u*.43),Color(c,alpha*i/17.),1.+i*.54,s,s+.135*side)
			plasma(4,tip,92.,66.,Color(WHITE,alpha))

func swimmer(a):
	var id=a.id
	var c=Tide.TINT[id]
	var small=a.minor
	var size=WATER_SIZE[id]*(.76 if small else 1.)
	var beat=a.age
	var p=a.p+Vector2.UP*sin(beat*3.5)*5.
	var warm=a.state=="tell"
	var k=clampf(1.-a.left/a.span,0.,1.)
	var surge=clampf(a.drift.length()/720.,0.,1.)
	var swing=0.
	if warm: swing=-smoothstep(0.,1.,k)*.59
	if a.state in ["dash","cast"]:
		swing=lerpf(-.59,1.,smoothstep(0.,.28,k))*(1.-smoothstep(.32,1.,k))
	var lean=sin(beat*3.)*.042+a.face*(surge*.12+.19*swing)
	if a.state=="dash": lean+=clampf(atan2(-a.axis.y,absf(a.axis.x)),-.78,.78)*-a.face
	if not small and cd("broken"): lean-=.46*a.face
	var radius=size*249.
	if a.born<a.birth:
		crossing.arrive(self,a,p,c,size)
		return
	if (warm or a.state in ["dash","cast"]) and not (a.stun or (not small and cd("broken"))):
		crossing.undertow(self,a,p,c,radius,k)
	if warm and a.dash:
		draw_line(a.from,a.target,Color(c,.16),90.)
		draw_dashed_line(a.from,a.target,Color(WHITE,.89),2.,14.)
		jewel_tip(a.from.lerp(a.target,k),a.axis,20.,c)
		for side in [-1,1]:
			var offset=a.from.direction_to(a.target).orthogonal()*45*side
			draw_line(a.from+offset,a.target+offset,Color(c,.7),1.5)
	if id==Tide.MER:
		for j in 4:
			seawater(p+Vector2.from_angle(beat+j*PI*.5)*radius*.87,6.+j*2.,c,.65)
	plasma(4,p,radius*3.,radius*3.,Color(c,.44))
	var glow=(a.flash if small else cd("flash"))>0
	var pose=1 if warm and k>.1 else (2 if a.state=="dash" or (a.state=="cast" and k<.83) else 0)
	if (small and a.stun) or (not small and cd("broken")): pose=0
	if pose==2: paint_cast(a,p,c,k,radius)
	merfolk.draw(self,id,p,a.face,size,lean,beat,pose,Color(1.4,1.34,1.46) if glow else Color.WHITE,a.drift)
	if warm:
		var q=p+a.axis*radius*.72
		plasma(4,q,102.,102.,Color(c,k))
		disc(q,k*9.,WHITE)
	if small:
		var x=clampf(p.x,93,1347)
		var y=clampf(p.y-radius-26.,57,682)
		if y<p.y and (p.y-radius<86 or (p.x<552. and y<218.)): y=minf(695.,p.y+radius+56.)
		var w=156.
		panel(x-w*.5,y-20,w,27,Color("040b23e8"),c)
		mid(x,y,("援  ·  "+Tide.NAMES[id]) if not warm else a.move,15,c,w-8.)
		bar(x-w*.5,y+7,w,5,a.hp/a.max_hp,c)
	elif warm:
		var y=p.y+radius+12. if p.y+radius<695. else p.y-radius-14.
		var left=clampf(p.x,64.,1376.)-49.
		bar(left,y,98.,4.,k,c)
		feather(Vector2(left+98.*k,y+2.),Vector2.RIGHT,11.,4.,WHITE)


func tide_wave(w):
	var c=Tide.TINT[w.id]
	var live=w.wait<=0.
	var k=clampf(1.-w.wait/w.delay,0.,1.)
	var ink=Color(c,.58+.42*k)
	var path=PackedVector2Array([w.p,w.q])
	match w.kind:
		"bubble":
			seawater(w.p,w.r,c,.94)
			ring(w.p,w.r*k,WHITE,2.)
			if live: ring(w.p,w.r*(2.-w.life/w.span),Color(c,w.life/w.span),5.)
			else:
				for j in 6:
					var d=Vector2.from_angle(t*1.6+j*TAU/6.)
					disc(w.p+d*w.r,3.,c)
		"swell":
			if not live: return
			var rr=maxf(3.,w.current)
			var alpha=clampf(w.life/w.span,0.,1.)
			ring(w.p,rr,Color(ICE,.20*alpha),15.)
			ring(w.p,rr,Color(WHITE,.95*sqrt(alpha)),2.5)
			for i in 10:
				var a=i*TAU/10.+(1.-alpha)*.35
				ring(w.p,rr*.86,Color(MINT,alpha*.76),3.,a,a+.33)
			if w.push: ring(pos,36.+4.*alpha,Color(ICE,.95),2.)
		"ring":
			if not live and w.id in [Tide.KALEIDO,Tide.RUL] and w.delay-w.wait<Tide.PULSE_END:
				if w.has("lead"):
					for side in [-1,1]:
						var axis=w.lead.rotated(side*.34)
						draw_dashed_line(w.p+axis*61.,w.p+axis*401.,Color(MINT,.84),2.,12.)
					for i in 3:
						jewel_tip(w.p+w.lead*(95.+i*76.+fposmod(t*160.,76.)),w.lead,12.,MINT)
				return
			var r=w.current if live else 74.*(1.-k)+4.
			var theta=w.q.angle()
			var lo=theta+w.gap
			var hi=theta+TAU-w.gap
			ring(w.p,r,Color(c,.24),w.r*2.,lo,hi)
			ring(w.p,r,ink,4.,lo,hi)
			if live and r>65.:
				# Distinct surf edges stop precisely at the safe opening.
				for j in 25:
					var angle=lerpf(lo,hi,(j+.5)/25.)
					var d=Vector2.from_angle(angle)
					var p=w.p+d*(r+sin(t*6.+j)*w.r*.38)
					if p.x<0 or p.x>1440 or p.y<0 or p.y>810: continue
					if w.id==Tide.KALEIDO:
						feather(p,d,minf(29.,w.r*1.67),4.,Color(ORCHID,.9))
					else:
						disc(p,4.,Color(ICE,.85))
						ring(p,7.,Color(c,.68),1.1)
			for a in [lo,hi]:
				var d=Vector2.from_angle(a)
				jewel_tip(w.p+d*r,d,16.,MINT)
				draw_line(w.p+d*r,w.p+d*(r+88.),Color(MINT,.6),2.)
		"blade","whip":
			var whip=w.kind=="whip"
			if whip: path=w.path
			if not live:
				draw_polyline(path,Color(c,.12+.09*k),w.r*2.)
				draw_polyline(path,ink,1.6,true)
				if not whip:
					for j in [-1,1]:
						var off=w.p.direction_to(w.q).orthogonal()*w.r*j
						draw_dashed_line(w.p+off,w.q+off,Color(c,.42),1.5,12.)
				for j in 5:
					var pos_in_path=fposmod(j*.2+k*.25,1.)*(path.size()-1)
					var n=int(pos_in_path)
					jewel_tip(path[n].lerp(path[n+1],pos_in_path-n),path[n+1]-path[n],7.+9.*k,c)
			elif whip:
				var drawn=path.slice(0,sea.whip_count(w))
				draw_polyline(drawn,Color(c,.5),w.r*2.,true)
				draw_polyline(drawn,Color("17134f"),w.r*1.5,true)
				draw_polyline(drawn,ORCHID,6.,true)
				for j in range(1,drawn.size(),2):
					disc(drawn[j],5.,AQUA)
					disc(drawn[j],2.,WHITE)
				jewel_tip(drawn[-1],drawn[-1]-drawn[-2],26.,c)
			else:
				var alpha=sqrt(w.life/w.span)
				draw_polyline(path,Color(c,.86*alpha),w.r*2.)
				draw_polyline(path,Color(WHITE,alpha),w.r*.74)
				var d=w.p.direction_to(w.q)
				for i in 8:
					var at=w.p.lerp(w.q,(i+.4)/8.)
					var dir=d.orthogonal()*(1 if i%2 else -1)
					draw_line(at,at+dir*(1.-alpha)*68.,Color(c,alpha),3.)

func draw_pearl_shot(s):
	var c=Tide.TINT[s.pearl]
	var r=s.radius
	var d=s.v.normalized()
	var p=s.p
	draw_line(p,p-d*33.,Color(c,.44),r*.85)
	disc(p,r+1.7,ABYSS)
	if s.pearl in [Tide.MER,Tide.KIT,Tide.RED_FIN]:
		disc(p,r,c)
		disc(p-d*r*.29,r*.55,Color("4d5396"))
		disc(p-Vector2(.24,.45)*r,r*.36,WHITE)
	else:
		jewel_tip(p,d,2.13*r,c)
		ring(p,r*.8,c,1.7)
	if s.get("returning",false): ring(p,r+3.,GOLD,2.,d.angle()-1.55,d.angle()+1.55)

func pursuit_sight():
	# The open arcs track during the wind-up. Once the lane appears,
	# the reticle disappears and only the fixed collision preview remains.
	var q=sea.next_lock(self)
	var c=Tide.TINT[sea.main.id]
	var u=clampf(sea.pursuit/.71,0.,1.)
	var r=29.+43.*u
	for j in 4:
		var a=TAU*j*.25+.8*u
		var n=Vector2.from_angle(a)
		ring(q,r,Color(ABYSS,.68),4.,a-.31,a+.31)
		ring(q,r,Color(c,.92),1.9,a-.31,a+.31)
		draw_line(q+n*(r+3.),q+n*(r+11.),WHITE,2.)
		if sea.repeats>1: ring(q,r+6.,Color(c,.74),1.5,a-.25,a+.25)

func ace_world():
	if not sea:
		super()
		return
	if screen=="win":
		crossing.leave(self,sea.main,1.-finale/1.24,false,true)
		if sea.escort: crossing.leave(self,sea.escort,minf(1.,(1.24-finale)/.77))
		return
	if sea.ebb>0.:
		# Small shoals scatter away from the exposed core during the safe interval.
		var u=1.-clampf(sea.ebb/(.56 if sea.escort_last else (1. if sea.main.id==Tide.KALEIDO else .9)),0.,1.)
		for side in [-1,1]:
			for j in 4:
				var p=sea.main.p+Vector2(side*(63.+174.*u+26*j),67.+18.*sin(j*5.+u*5.)-38.*u)
				crossing.fry(self,p,-.25 if side==1 else PI+.25,.72+.13*j,MINT,t*7.+j,.71*sin(PI*u))
	for e in sea.departed:
		crossing.leave(self,e.who,1.-e.left/e.span,e.broken)
	for e in sea.echoes:
		merfolk.draw(self,e.id,e.p,e.face,WATER_SIZE[e.id]*(.76 if e.minor else 1.),e.lean,sea.age,2,Color(Tide.TINT[e.id],e.life*1.65),Vector2.ZERO,true)
	for w in sea.waves:
		if w.wait>0: tide_wave(w)
	if sea.pursuit>0.: pursuit_sight()
	swimmer(sea.main)
	if sea.escort and sea.escort.hp>0: swimmer(sea.escort)
	for w in sea.waves:
		if w.wait<=0: tide_wave(w)

func pearl_resist(id):
	if id in [Tide.REINO,Tide.KALEIDO]: return "远程伤害 −30%"
	if id in [Tide.KIT,Tide.RUL]: return "近战伤害 −30%"
	return ["远离即将破裂的泡沫","留意折返的剑光","避开双刃交点","避开赤鳍斧"][mini(id,3)]

func ace_hud():
	if not sea:
		super()
		return
	if screen=="win": return
	var a=sea.main
	var id=a.id
	var c=Tide.TINT[id]
	panel(144,730,1152,63,Color("06152af6"),c)
	var stage=["人鱼   %d / 3"%(sea.index+1),"首领","觉醒"][phase-1] if not lab else "训练"
	label(171,758,stage,17,c)
	label(287,758,Tide.NAMES[id],21,WHITE)
	mid(575,758,pearl_resist(id),17,GOLD,266)
	var info="珍珠世界"
	if a.born<a.birth: info="潮汐觉醒" if phase==3 else "珠泪汇聚"
	elif sea.pursuit>0.: info="追击  × %d"%sea.repeats
	elif a.state=="tell": info=a.move
	elif sea.escort: info="支援  ·  "+Tide.NAMES[sea.escort.id]
	if sea.waves.any(func(w): return w.kind=="swell"): info="声波推离  ·  沿绿线避潮"
	elif sea.ebb>0.: info="退潮  ·  反击"
	elif sea.high_tide: info="急潮  /  "+info if info!="珍珠世界" else "急潮"
	if cd("broken"): info="失衡"
	mid(843,758,info,17,c,232)
	bar(976,748,188,8,cd("broken")/break_duration() if cd("broken") else stagger/BREAK_LIMIT,GOLD)
	mid(1230,759,"%.1f %%"%(100.*boss_hp/sea.maximum),19)
	boss_meter(166,766,1108,13,boss_hp/sea.maximum,c,sea.maximum)
	if id!=Tide.RED_FIN:
		var mark=166.+1108.*Tide.HALF_TIDE
		box(mark-1,766,2,13,GOLD if sea.high_tide else Color(WHITE,.85))
		poly([mark-5,781,mark+5,781,mark,787],GOLD)
	if phase==2 and not lab: box(226,765,3,15,GOLD)


func intro():
	if not sea:
		super()
		return
	var win=screen=="win"
	var id=sea.main.id
	var c=Tide.TINT[id] if win else RED
	reset_view()
	box(0,0,1440,810,Color("031228dc"))
	panel(296,151,848,516,Color("051734ec"),c)
	mid(720,223,"壹世坏-珍珠世界     /     "+("EASY" if easy_mode else "HARD"),22,c)
	seawater(Vector2(720,303),37.,c,.94)
	jewel_tip(Vector2(720,303),Vector2.UP,29.,c)
	mid(720,423,"潮平珠明" if win else "沉入深海",52,WHITE)
	mid(720,489,"%s      /      精英击破   %d  ·  3      /      %.1f 秒"%[Tide.NAMES[id],sea.defeated,t],21,ICE)
	for b in [RETREAT,RETRY]:
		var hot=b.has_point(get_local_mouse_position())
		panel(b.position.x,b.position.y,b.size.x,b.size.y,c if hot else NAVY,c)
		mid(b.get_center().x,b.position.y+40,"ESC    大厅" if b==RETREAT else "ENTER    再次挑战",20,INK if hot else WHITE)
