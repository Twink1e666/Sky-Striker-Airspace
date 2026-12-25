extends RefCounted

# Independent of the current loadout. Launched waves and blasts can finish after a swap.
const AQUA=Color("5eeaff")
const VOID=Color("ae49ff")
const SPIN=0.69
const SINGULARITY=0.91
const CANNON_RANGE=1910.
const CANNON_RADIUS=92.
var fields=[]
var beam={}
var power_spent=0.

func leave_water(g):
	g.timers.surge=0.
	for target in g.mobs+[g.boss_mark]: target.erase("foam")

func attack_factor(g):
	return 1.+.75*g.cd("surge") if g.kit.form==3 else 1.

func wet(g,target):
	if g.kit.form!=3 or g.t<target.get("foam_ready",0.): return
	target.foam=g.t+g.MARK_TIME
	target.foam_ready=g.t+g.MARK_COOLDOWN

func debris(g,at,origin,ranged,charged=false):
	var n=randi_range(1,3) if ranged else randi_range(5,6)+2*int(charged)
	for i in n:
		var dir=Vector2.from_angle(randf()*TAU)
		g.projectile("chip",at,dir*randf_range(417.,907.),15. if ranged else (63. if charged else 41.))
		var s=g.shots.back()
		s.form=4
		s.skip=origin
		s.limit=randf_range(215.,430.)
		s.twist=randf_range(-12.,12.)

func collide(g,s,at,m):
	var target=m if m!=null else g.boss_mark
	match s.kind:
		"gauntlet": debris(g,at,m,true)
		"breaker":
			for side in [-1,1]:
				g.projectile("ripple",at,s.v.normalized().orthogonal()*side*957.,s.damage*.41)
				var child=g.shots.back()
				child.form=3
				child.skip=m
			g.fx("burst",at,AQUA,95,.29)
		"shot":
			if s.form==3: wet(g,target)
		"laser":
			if s.form==3 and g.kit.form==3 and target.get("foam",0.)>g.t:
				target.erase("foam")
				splash(g,at,s.get("strength",1.))

func splash(g,at,power):
	fields.append({"kind":"water","p":at,"age":0.,"life":SPIN,"turn":randf()*TAU,"hits":[],"boss":false,"power":power})
	g.fx("nova",at,AQUA,198,.43)
	g.audio.cue("splash")
	for m in g.mobs:
		if m.hp<=0 or m.ally>0 or m.p.distance_to(at)>196+m.get("radius",22): continue
		wet(g,m)
		g.hit_unit(m,470.*power,3)
	if g.boss_targetable() and at.distance_to(g.boss)<196+g.fighter_radius() and not g.rejects("gun"):
		wet(g,g.boss_mark)
		g.strike(470.*power,80,false,at.y,false,"gun",3)

func vortex(p,large):
	fields.append({"kind":"void" if large else "dust","p":p,"age":0.,"life":SINGULARITY if large else .61,"turn":randf()*TAU})

func highest(g):
	var at=null
	var top=0.
	if g.boss_targetable() and g.boss_hp>0:
		top=g.boss_hp
		at=g.boss
	for m in g.mobs:
		if m.ally<=0 and m.hp>top:
			top=m.hp
			at=m.p
	return at

func fire(g,origin,axis):
	g.shots.clear()
	g.audio.cue("boom")
	g.shake=12.
	beam={"p":origin,"axis":axis,"age":0.}
	var end=origin+axis*CANNON_RANGE
	power_spent=0.
	var reserve=clampf(g.energy,0.,g.MAX_EN)
	var spent=false
	for m in g.mobs:
		if m.ally>0 or m.hp<=0: continue
		if Geometry2D.get_closest_point_to_segment(m.p,origin,end).distance_to(m.p)>CANNON_RADIUS+m.get("radius",22.): continue
		if m.get("wing",false) or m.get("module",false) or m.role=="pod":
			var mini_boss=m.get("wing",false) or m.get("pawn",false)
			g.hit_unit(m,8200.+(reserve*4. if mini_boss else 0.),2)
			if mini_boss:
				m.stun=maxf(1.65,m.stun)
				spent=true
			vortex(m.p,true)
			beam.collapse=SINGULARITY
		else:
			vortex(m.p,false)
			m.erased=true
			g.hit_unit(m,m.hp+1.,2)
			m.hp=0.
	if spent:
		g.energy=0.
		power_spent=reserve
	if not g.boss_targetable() or g.boss_hp<=0: return
	var point=Geometry2D.get_closest_point_to_segment(g.boss,origin,end)
	if point.distance_to(g.boss)>g.fighter_radius()+CANNON_RADIUS: return
	if g.rejects("gun"): return
	power_spent=reserve
	vortex(g.boss,true)
	beam.collapse=SINGULARITY
	g.strike(10200.+power_spent*5.2,1310,true,g.boss.y,false,"gun",2)
	g.energy=0.

func fade_after_battle(dt):
	if beam:
		beam.age+=dt
		if beam.age>=.59: beam.clear()
	for h in fields: h.age+=dt
	fields=fields.filter(func(h):return h.age<h.life)

func tick(g,dt):
	if beam:
		beam.age+=dt
		if beam.age>.59: beam={}
	for h in fields.duplicate():
		h.age+=dt
		if h.kind=="water": rotate_beams(g,h)
		if h.age<h.life: continue
		fields.erase(h)
		if h.kind!="void": continue
		g.fx("nova",h.p,VOID,247,.44)
		g.audio.cue("impact")
		g.shake=maxf(g.shake,6.)
		for i in 19:
			var axis=Vector2.from_angle(h.turn+TAU*i/19.)
			g.projectile("umbra",h.p+axis*70.,axis*1220.,186.)
			g.shots.back().form=2

# One damage pass per enemy per splash. The rotating spokes are real hitboxes.
func spoke(h,i):
	return Vector2.from_angle(h.turn+i*TAU/9.+h.age*2.65)
func reach(h):
	return 105.+217.*smoothstep(0.,.17,h.age)
func rotate_beams(g,h):
	for i in 9:
		var end=h.p+spoke(h,i)*reach(h)
		for m in g.mobs:
			if m.ally>0 or m.hp<=0 or m in h.hits: continue
			if Geometry2D.get_closest_point_to_segment(m.p,h.p,end).distance_to(m.p)<m.get("radius",22)+8:
				h.hits.append(m)
				g.hit_unit(m,176.*h.power,3)
		if not h.boss and g.boss_targetable() and Geometry2D.get_closest_point_to_segment(g.boss,h.p,end).distance_to(g.boss)<g.fighter_radius()+8:
			h.boss=true
			g.strike(176.*h.power,41,false,g.boss.y,false,"gun",3)

func paint_projectile(g,s):
	g.draw_set_transform(s.p,s.v.angle())
	match s.kind:
		"chip":
			g.plasma(1,Vector2(-10,0),35,9,g.GOLD)
			g.draw_set_transform(s.p,s.twist*s.age+s.v.angle())
			g.poly([-6,0,1,-4,7,-1,1,4],Color("653516"))
			g.poly([-4,-1,1,-4,6,-1,0,1],Color("fff498"))
		"breaker","ripple":
			var big=s.kind=="breaker"
			var k=1. if big else .43
			g.plasma(14,Vector2(-22,0)*k,183*k,246*k,Color("2fa7ff"))
			for j in 3:
				g.draw_arc(Vector2(-96.-j*11.,0)*k,99*k,-1.33,1.33,29,Color(AQUA,.72-j*.19),(7.-j)*k,true)
			g.draw_arc(Vector2(-97,0)*k,100*k,-1.21,1.21,31,g.WHITE,3.*k,true)
			for i in 21:
				var a=fposmod(i*.35+g.t*3.,1.)
				g.disc(Vector2(-a*(48.+i%4*26.),sin(i*7.)*(65.+26.*a))*k,(1.-a)*3.8*k,AQUA)
		"umbra":
			g.plasma(3,Vector2(-56,0),121,13,VOID)
			g.ln(-112,0,5,0,Color("370066"),5)
			g.ln(-101,0,5,0,Color("f9d6ff"),1.6)
	g.reset_view()

func paint(g):
	for h in fields:
		if h.age<=0: continue
		var k=h.age/h.life
		if h.kind=="water":
			var a=sin(PI*k)
			g.plasma(5,h.p,488*sqrt(k),488*sqrt(k),Color(AQUA,1.-k))
			g.plasma(4,h.p,320,246,Color(AQUA,a))
			for j in 37:
				var d=Vector2.from_angle(j*2.4+h.turn)
				var tip=h.p+d*(1.-pow(1.-k,4.))*(115.+fmod(j*97.9,148.))
				g.draw_line(tip-d*37.*(1.-k),tip,Color(AQUA,1.-k),3.,true)
				g.disc(tip,4.*(1.-k),g.WHITE)
			for i in 9:
				g.draw_set_transform(h.p,spoke(h,i).angle())
				var w=reach(h)
				g.plasma(3,Vector2(w*.5,0),w,22.*a,Color(AQUA,a))
				g.ln(0,0,w,0,Color(g.WHITE,a),3.)
				g.plasma(4,Vector2(w,0),41,16,Color(AQUA,a))
			g.reset_view()
			for i in 4:
				g.ring(h.p,8.+k*(120.+i*22.),Color(AQUA,(1.-k)*.75),3.,k*7.+i*1.57,k*7.+i*1.57+1.24)
			g.spray(h.p,AQUA,235,k,41)
		else:
			var big=h.kind=="void"
			var r=(114. if big else 43.)*sin(PI*pow(k,.79))
			g.plasma(4,h.p,r*4.,r*4.,VOID)
			g.plasma(25,h.p,r*4.,r*4.,VOID)
			g.ring(h.p,r,Color("ffbaff"),2.6)
			for j in 4:
				g.draw_set_transform(h.p,-.42,Vector2(1,.36+.07*j))
				var a=k*8+j*1.56
				g.draw_arc(Vector2.ZERO,r*(1.2+j*.2),a,a+1.32,27,Color("e18eff"),4.,true)
			g.reset_view()
			for i in (75 if big else 38):
				var u=fposmod(i*.226,1.)
				var p=h.p+Vector2.from_angle(i*2.4+7.*k)*(r+u*(140. if big else 73.)*(1.-k))
				g.draw_rect(Rect2(p,Vector2.ONE*(2+i%6)),Color([VOID,Color("20112d"),Color("e2a8ff")][i%3],1.-k*k))
	if not beam: return
	var q=beam.age/.59
	var strength=smoothstep(0.,.08,q)*(1.-smoothstep(.47,1.,q))
	if strength<.002: return
	g.draw_set_transform(beam.p,beam.axis.angle())
	var w=CANNON_RADIUS*strength
	g.plasma(2,Vector2(905,0),1810.,w*3.75,Color(VOID,strength*.64))
	for i in [-1,1]:
		g.ln(0,i*w,1860,i*w,Color("f3c4ff"),5.*strength)
	g.ln(0,0,1860,0,Color("6514b0",strength),maxf(1.,w*1.94))
	g.plasma(26,Vector2(930,0),1860.,w*2.64,Color(VOID,strength))
	for i in 6:
		var path=PackedVector2Array()
		for j in 66:
			path.append(Vector2(j*25,w*sin(i*1.04+q*13.+j*.19)*(.63+.28*sin(j*.31))))
		g.draw_polyline(path,Color(VOID,strength*.8),3.,true)
	for i in 122:
		var x=fposmod(i*397.+q*1434.,1470.)
		var y=(w+5.+34.*sin(i*49.+13.*q))*(1 if i%2 else -1)
		g.ln(x,y,x+6.+i%32,y,Color([VOID,Color("291045"),g.WHITE][i%3],strength),2.+i%4)
	g.reset_view()
	g.plasma(25,beam.p,w*4.2,w*4.2,Color(VOID,strength))
	g.draw_set_transform(beam.p,beam.axis.angle(),Vector2(.5,1.))
	for i in 3:
		var start=q*9.+TAU*i/3.
		g.draw_arc(Vector2.ZERO,w*1.18,start,start+1.68,29,Color("f4c8ff",strength),5.,true)
	g.reset_view()
