extends RefCounted

const LIGHT=Color("8cfaff")
const RED=Color("ff496a")
const GOLD=Color("ffe8ac")
const TIME_SCALE=.90
const BASE_RATE=.66
const LAYERS=6
const B_MAX_SPEED=1.+.13*LAYERS
const GEM_RELOAD=.60
const SALVO_INTERVAL=.15
const CROSS_DAMAGE=4800.
const CROSS_LIMIT=7500.
const DURATION=1.84
const RECHARGE=50.
const ARC_TIME=10.
const SWEEP_START=.57
const SWEEP_END=1.39
const HALF_ARC=2.14
const Art=preload("res://zero_art.gd")
var art=Art.new()
var active=false
var cooldown=RECHARGE
var shock=0.
var tempo=0
var force_layers=0
var gem_wait=0.
var entry=0
var sweep_damage=0.
var blade_span=.33
var ultimate=0.
var hits=[]
var axis=Vector2.RIGHT
var combo={}
var bolts=[]
var traces=[]
var swing=0.
var blade=0.
var duration=.1
var pose=0
var facing=1.

# Built-in weapon progression is independent of the pilot's double benefit.
func damage_rate():
	return lerpf(BASE_RATE,1.,float(force_layers)/LAYERS)

func speed_rate(rapid=false):
	return lerpf(BASE_RATE,B_MAX_SPEED if rapid else 1.,float(tempo)/LAYERS)

func record_swing(landed):
	tempo=clampi(tempo+(1 if landed else -1),0,LAYERS)

# A wave, fragments and the crystals fired with it share one result. Misses
# are only known after every projectile (including delayed ones) has gone.
func salvo():
	return {"entry":entry,"live":0,"scored":false,"firing":false}

func settle(group,landed):
	if not active or group.entry!=entry or group.scored: return
	if not landed and (group.live>0 or group.firing): return
	group.scored=true
	force_layers=clampi(force_layers+(1 if landed else -2),0,LAYERS)

func retire(s,landed):
	bolts.erase(s)
	s.group.live-=1
	settle(s.group,landed)

func busy():
	return ultimate>0 or not combo.is_empty()

func leave():
	active=false
	tempo=0
	force_layers=0
	entry+=1
	swing=0.
	blade=0.

func transition():
	bolts.clear()
	traces.clear()
	combo.clear()
	blade=0.
	swing=0.
	# No stored damage can transfer to the next enemy.
	ultimate=0.
	hits.clear()

func targets(g):
	var result=[]
	if g.boss_targetable() and g.boss_hp>0: result.append(null)
	for m in g.mobs:
		if m.hp>0 and m.ally<=0: result.append(m)
	return result

func at(g,m):
	return g.boss if m==null else m.p

func radius(g,m):
	if m!=null: return m.get("radius",26.)
	return 97. if g.arena==g.Arena.HAMP else g.fighter_radius()

func deal(g,m,damage,poise,source):
	if m==null:
		var before=g.boss_hp
		g.strike(damage,poise,source=="cross" or (source=="melee" and g.pierce),null,false,source,0)
		if g.boss_hp>=before: return false
		if source=="melee": g.pierce=false
	else:
		var before=m.hp
		g.hit_unit(m,damage,0,CROSS_LIMIT if source=="cross" else INF)
		if m.hp>=before: return false
	return true

func effect(kind,p,q,size,life,color=LIGHT):
	traces.append({"kind":kind,"p":p,"q":q,"r":size,"left":life,"span":life,"c":color,"seed":randf()*TAU})

func gem_origin(g,side):
	var d=Vector2(-facing,0.)
	return g.pos+d*(53.+9.*cos(g.t*4.))+Vector2(0,side*34.+7.*sin(g.t*5.+side))

func volley(g,count,power,group):
	if count==2 and gem_wait>.00001: return
	var spacing=SALVO_INTERVAL if count>2 else .075
	# At full haste a second charge can start while the first is still firing.
	var lag=maxf(0.,gem_wait-GEM_RELOAD+SALVO_INTERVAL) if count>2 else 0.
	gem_wait=lag+(count-1)*spacing+GEM_RELOAD if count>2 else GEM_RELOAD
	group.live+=count
	for j in count:
		var side=1 if j%2 else -1
		var p=gem_origin(g,side)
		var dir=Vector2(-facing*.49,side).normalized().rotated(.33*(j/2.-1.)*side)
		bolts.append({"gem":true,"p":p,"v":dir*440.,"age":-lag-j*spacing,"trail":[p],
			"group":group,"side":side,"damage":93.*power,"r":9.,"c":LIGHT if side>0 else RED})

func wave(p,d,power,group,depth=-1,origin=false):
	group.live+=1
	var r=24. if depth<0 else 83.*pow(.71,depth)
	bolts.append({"gem":false,"p":p,"v":d*(1190. if depth<0 else 905.+depth*98.),
		"group":group,"damage":power,"age":0.,"depth":depth,"origin":origin,"r":r,"c":RED if depth<0 else LIGHT})

func burst(g,s,m,p):
	if s.gem:
		effect("flare",p,Vector2.ZERO,61.,.26,s.c)
		for other in targets(g):
			if not is_same(other,m) and p.distance_to(at(g,other))<56.+radius(g,other):
				deal(g,other,s.damage*.6,6.,"gun")
	else:
		effect("flare",p,Vector2.ZERO,s.r*.96,.18,s.c)
		if s.depth>=0 and s.depth<3:
			var offset=randf()*TAU
			for i in 3:
				var d=Vector2.from_angle(offset+i*TAU/3.+randf_range(-.72,.72))
				wave(p,d,s.damage*.62,s.group,s.depth+1,m)

func flight(g,s,dt):
	var travel=dt
	if s.age<0.:
		if not active or s.group.entry!=entry:
			retire(s,false)
			return
		s.p=gem_origin(g,s.side)
		s.trail[0]=s.p
		travel=maxf(0.,s.age+dt)
	s.age+=dt
	if travel<=.00001: return
	if s.gem:
		var goal=g.wind_target(s.p)
		if goal!=null and s.age>.062:
			var dir=s.p.direction_to(goal)
			s.v=s.v.lerp(dir*1000.,1.-exp(-travel*19.))
		s.trail.append(s.p)
		if s.trail.size()>10: s.trail.pop_front()
	var last=s.p
	s.p+=travel*s.v
	for m in targets(g):
		if not s.gem and is_same(m,s.origin): continue
		var p=at(g,m)
		var touch=Geometry2D.get_closest_point_to_segment(p,last,s.p)
		if p.distance_to(touch)>radius(g,m)+s.r: continue
		var landed=deal(g,m,s.damage,10 if s.gem else 24,"gun")
		if landed: burst(g,s,m,p)
		retire(s,landed)
		return
	if s.age>3. or (not s.gem and not Rect2(0,0,1440,810).grow(s.r).has_point(s.p)):
		retire(s,false)

func swing_pose(index,time):
	pose=index
	swing=time
	duration=time

func cut(g,d,reach,damage,poise,echo=false,heavy=false):
	var landed=[]
	var scale=(1.96 if g.cd("blaze") else 1.)*(1.3 if g.cd("base") else 1.)
	var direction=1. if pose==3 else -1.
	effect("arc",g.pos,d,reach*direction,.22 if not heavy else .35,RED if pose==4 else LIGHT)
	for m in targets(g):
		var p=at(g,m)
		var delta=p-g.pos
		var r=radius(g,m)
		if delta.length()>reach+r or (delta.length()>r and delta.normalized().dot(d)<.24): continue
		if not deal(g,m,damage*scale,poise,"melee"): continue
		landed.append(m)
		effect("flare",p,Vector2.ZERO,55. if not heavy else 90.,.22,GOLD)
		if echo:
			var offset=Vector2.from_angle(randf()*TAU)*randf_range(43.,87.)
			effect("echo",p+offset,p-offset,12.,.23,RED if offset.y<0 else LIGHT)
			deal(g,m,damage*scale*.47,15.,"melee")
	if landed:
		g.energy+=39. if heavy else 19.
		g.gain_supply(3. if heavy else 1.)
		g.audio.cue("impact")
		g.camera_impulse(d,5. if heavy else 2.)
		if heavy: g.audio.cue("thud")
	return landed

func lightning(g,main,rate):
	shock=ARC_TIME
	var p=at(g,main)
	effect("flare",p,Vector2.ZERO,235.,.62)
	g.shake=9.
	g.hitstop=.063
	g.audio.cue("boom")
	if main==null: g.apply_stagger(338.)
	elif not main.get("module",false) and not main.get("wing",false): main.stun=2.4
	for m in targets(g):
		var q=at(g,m)
		if is_same(main,m) or q.distance_to(p)>388.+radius(g,m): continue
		deal(g,m,1610.*rate,335.,"melee")
		if m!=null and not m.get("module",false) and not m.get("wing",false): m.stun=maxf(m.get("stun",0.),2.4)
		effect("bolt",p,q,10.,.43)
		effect("flare",q,Vector2.ZERO,89.,.34,RED)
	for i in 7:
		var d=Vector2.from_angle(TAU*i/7.+randf()*.5)
		effect("bolt",p,p+d*randf_range(140.,241.),6.,.32)

func attack(g,d,heavy,charged,instant,power):
	if busy(): return
	axis=d
	if absf(d.x)>.02: facing=signf(d.x)
	g.swing_axis=d
	var group=salvo()
	var rate=damage_rate()
	var speed=speed_rate(g.melee and not heavy)
	power*=rate
	if instant: wave(g.pos+d*45.,d,845.*power,group,0)
	if heavy and charged:
		if g.melee:
			combo={"weight":true,"left":.34/speed,"power":power,"speed":speed,"rate":rate}
			swing_pose(2,.34/speed)
			g.timers.attack=.89/speed
			g.audio.cue("rush")
		else:
			group.firing=true
			combo={"weight":false,"left":0.,"n":0,"power":power,"connected":false,"speed":speed,"group":group}
			volley(g,6,power,group)
			g.timers.attack=.68/speed
			advance_combo(g,0.)
		return
	var delay=(.38 if heavy else (.266 if g.melee else .217))/speed
	g.timers.attack=delay
	swing_pose(5 if heavy else (4 if pose==3 else 3),delay)
	g.audio.cue("cleave" if heavy else "cut")
	if g.melee:
		var contacts=cut(g,d,202. if heavy else 168.,(627. if heavy else 385.)*power,48.,true,heavy)
		record_swing(not contacts.is_empty())
	else:
		var contacts=cut(g,d,151.,(418. if heavy else 214.)*power,26.)
		record_swing(not contacts.is_empty())
		wave(g.pos+d*29.,d,(556. if heavy else 333.)*power,group)
		volley(g,2,power,group)

func advance_combo(g,dt):
	combo.left-=dt
	if combo.left>0.: return
	if combo.weight:
		blade_span=.33/combo.speed
		blade=blade_span
		swing_pose(4,.49/combo.speed)
		g.audio.cue("cleave")
		var victims=cut(g,axis,307.,2310.*combo.power,155.,false,true)
		record_swing(not victims.is_empty())
		if victims and shock<=0.: lightning(g,victims.front(),combo.rate)
		combo={}
		return
	var n=combo.n
	swing_pose(5 if n==5 else 3+n%2,.121/combo.speed)
	if n%2==0: g.audio.cue("cut")
	if not n or combo.connected:
		var damage=465. if not n else (1110. if n==5 else 754.)
		var hit=cut(g,axis,230.,damage*combo.power,53.,false,n==5)
		if not n:
			combo.connected=not hit.is_empty()
			record_swing(combo.connected)
			if combo.connected: g.shake=maxf(g.shake,3.)
	else:
		effect("arc",g.pos,axis,147.*(-1 if n%2 else 1),.16)
		wave(g.pos+axis*28.,axis.rotated(.037*sin(n*3.8)),373.*combo.power,combo.group)
	combo.n+=1
	combo.left+=.095/combo.speed
	if combo.n>=6:
		combo.group.firing=false
		settle(combo.group,false)
		combo={}

func mount(g):
	if cooldown>0. or busy() or g.cd("stun"):
		if cooldown>0.: g.say("交闪零式  /  %.1f s"%cooldown)
		return
	g.cancel_trigger()
	g.hold_time=-1.
	g.pending_attack.clear()
	g.chain=""
	g.summary.mounts+=1
	g.timers.attack=DURATION
	g.timers.inv=maxf(g.cd("inv"),DURATION+.16)
	g.audio.cue("chain")
	cooldown=RECHARGE
	ultimate=DURATION
	sweep_damage=CROSS_DAMAGE*damage_rate()
	hits.clear()
	axis=g.aim()
	facing=1. if axis.x>=0 else -1.

func sweep_angle(elapsed):
	return lerpf(-HALF_ARC,HALF_ARC,smoothstep(SWEEP_START,SWEEP_END,elapsed))*facing

func sweep(g,dt):
	var elapsed=DURATION-ultimate
	ultimate=maxf(0.,ultimate-dt)
	var now=DURATION-ultimate
	if elapsed<SWEEP_START and now>=SWEEP_START:
		g.audio.cue("cleave")
		g.shake=6.
	if now<SWEEP_START or elapsed>SWEEP_END: return
	g.clear_hostile()
	var front=sweep_angle(now)*facing
	for m in targets(g):
		if hits.any(func(v):return is_same(v,m)): continue
		var offset=at(g,m)-g.pos
		var angle=axis.angle_to(offset)*facing
		var width=asin(minf(1.,(radius(g,m)+55.)/maxf(1.,offset.length())))
		if offset.length()>146. and (angle < -HALF_ARC-width or angle>front+width): continue
		hits.append(m)
		if deal(g,m,sweep_damage,485.,"cross"):
			effect("flare",at(g,m),Vector2.ZERO,181.,.44,GOLD)
			g.audio.cue("boom")
			g.shake=9.

func tick(g,dt):
	cooldown=maxf(0.,cooldown-dt)
	shock=maxf(0.,shock-dt)
	blade=maxf(0.,blade-dt)
	swing=maxf(0.,swing-dt)
	gem_wait=maxf(0.,gem_wait-dt)
	for x in traces: x.left-=dt
	traces=traces.filter(func(x):return x.left>0.)
	if active:
		if ultimate: sweep(g,dt)
		elif combo: advance_combo(g,dt)
		elif not swing and absf(g.aim().x)>.05: facing=signf(g.aim().x)
	for s in bolts.duplicate(): flight(g,s,dt)
