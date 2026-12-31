extends "res://silver_attacks.gd"

enum { LAMP, STOVE, CLOCK }
const FURNITURE=["龙饰灯","吹火炉","疯时钟"]
const TINT=[Color("55ffe4"),Color("ff983e"),Color("e4a2ff")]
const ROOMS=["月影回廊","石翼门厅","白银舞厅","钟楼回廊","夜宴长桌","双子门扉","王座之间"]
const TRAVEL=[32.,0.,0.,16.,0.,0.,0.]
const DRILLS=[0,1,2,2,4,5,6,6]
var room=0
var route=[]
var direct=-1
var first=AXE
var next_enemy=0.
var next_trap=0.
var wave=0
var trap_index=0
var pieces=0
var defeated=0
var clockwork=[]
var last_kind=-1
var exits=[]
var doors=0.

func start(g,practice):
	hard=not g.easy_mode
	direct=practice
	first=[AXE,RAPIER].pick_random() if direct<0 else (RAPIER if direct in [3,6] else AXE)
	route=[-1,STATUE,first,-1,BUTLER,PINK,RAPIER if first==AXE else AXE]
	enter_room(g,0 if direct<0 else DRILLS[direct])

func enter_room(g,index):
	if main:
		exits.append({"a":main,"left":1.08,"flee":room==2})
		g.audio.cue("chain" if room==2 else "boom")
	for m in g.mobs: m.hp=0.
	g.mobs.clear()
	g.burns.clear()
	g.shots.clear()
	g.payload.fields.clear()
	g.queued_cut.clear()
	g.pending_attack.clear()
	g.cancel_trigger()
	g.hold_time=-1.
	g.lunge=0.
	if g.fusion: g.fusion.transition()
	g.boss_mark={}
	g.stagger=0.
	for key in ["broken","snare","silenced","immune","fragile","flash","jam_break","swing","tether","commandeer","big_hit","note","memory"]:
		g.timers[key]=0.
	g.timers.inv=maxf(g.cd("inv"),.82)
	spells.clear()
	ghosts.clear()
	main={}
	sister={}
	room=index
	round_age=0.
	final_round=room==6
	road=route[room]<0
	g.phase=1 if road else 2
	next_enemy=(.63 if hard else 1.) if road else (4.6 if room==5 else (2.16 if hard else 3.05))
	next_trap=(1.37 if hard else 2.) if road else (2.64 if final_round else (3.52 if hard else 6.45))
	turn=PINK
	if road:
		g.boss=Vector2(3200,410)
		g.boss_hp=1.
		g.old_health=1.
		if room==0: speed=176.
		return
	var id=route[room]
	var center=Vector2(1060. if g.pos.x<730. else 380.,392.)
	if id==PINK: center.y=260.
	main=fighter(id,center)
	main.face=signf(g.pos.x-center.x)
	main.p=center+Vector2(-main.face*136.,-91.)
	maximum=HULL[id]*(1.14 if final_round else 1.)
	g.boss_hp=maximum
	g.old_health=maximum
	g.boss=main.p
	g.pilot=g.actor(g.chapter,g.boss)
	if id==PINK:
		var point=Vector2(center.x+main.face*267.,546.)
		g.spawn_drone(point,point,"fan",HULL[MINT],0,INF)
		sister=g.mobs.back()
		sister.merge(fighter(MINT,point),true)
		sister.face=main.face
		sister.module=true
		sister.radius=52.
	g.audio.cue("silver_bell" if id in [AXE,RAPIER] else "equip")

# Both maids remain attackable. Promote the survivor without resetting HP,
# statuses or marks. Never count a single knockout as clearing the room.
func resolve_duet(g):
	if not sister or (g.boss_hp>0 and sister.hp>0): return
	g.mobs.erase(sister)
	if sister.hp<=0. and g.boss_hp<=0.:
		exits.append({"a":sister,"left":1.08,"flee":false})
		sister={}
		defeated+=1
		return
	var lost=main if g.boss_hp<=0 else sister
	exits.append({"a":lost,"left":1.08,"flee":false})
	clear_cast(lost.id)
	if g.boss_hp<=0:
		main=sister
		g.boss_hp=main.hp
		maximum=main.max_hp
		g.old_health=g.boss_hp
		g.boss=main.p
		g.boss_mark=main
		g.stagger=0.
		g.timers.broken=0.
		for b in g.burns:
			if b.target==null: b.left=0.
			elif is_same(b.target,main): b.target=null
		g.burns=g.burns.filter(func(b):return b.get("left",1.)>0.)
	sister={}
	defeated+=1
	g.audio.cue("chain")

func promote(g):
	if g.hp<=0: return
	if road:
		if round_age>=TRAVEL[room]:
			if direct<0: enter_room(g,room+1)
			else: round_age=0.
		return
	resolve_duet(g)
	if g.boss_hp>0: return
	defeated+=1
	if direct>=0 or final_round: return
	g.gain_supply(14.)
	enter_room(g,room+1)

func summon(g,id):
	var pos=Vector2(1485.,randf_range(184.,633.))
	var target=Vector2(randf_range(845.,1280.),randf_range(203.,614.))
	if id==LAMP:
		pos=Vector2(g.pos.x,-62)
		target=Vector2(pos.x,88)
	elif id==STOVE:
		if hard: target.x=clampf(g.pos.x+randf_range(374.,541.),628.,1255.)
		target.y=clampf(g.pos.y+randf_range(-121.,121.),170.,645.)
	elif id==CLOCK: target.y=220. if g.pos.y>400 else 610.
	if g.pos.distance_to(target)<234. and id!=LAMP: target.x=clampf(g.pos.x-441.,172.,1010.)
	g.spawn_drone(pos,target,"fan",[320.,435.,285.][id],wave,INF)
	var m=g.mobs.back()
	m.merge({"furn":id,"state":"arrive","left":.78,"span":.78,"from":pos,"to":target,
		"age":0.,"axis":Vector2.LEFT,"radius":32.,"used":0,"face":-1.,"fire_cd":0.})
	# The animated furniture replaces the ordinary drone renderer.
	m.flash=0.
	wave+=1
	return m

func service(g,m,dt):
	m.stun=maxf(0.,m.stun-dt)
	m.ally=maxf(0.,m.ally-dt)
	m.age+=dt
	m.fire_cd=maxf(0.,m.fire_cd-dt)
	if m.stun>0: return
	if m.ally>0:
		if not m.fire_cd and g.boss_targetable():
			g.projectile("seek",m.p,m.p.direction_to(g.boss)*866.,90.)
			m.fire_cd=.66
		return
	var id=m.furn
	var c=TINT[id]
	m.left=maxf(0.,m.left-dt)
	var u=1.-m.left/m.span
	match m.state:
		"arrive":
			m.p=m.from.lerp(m.goal,smoothstep(0.,1.,u))
			if m.left: return
			if id==LAMP:
				action(m,"hang",.79)
				g.audio.cue("lock")
			else: action(m,"watch",.42)
		"hang":
			if not m.left: action(m,"drop",.46)
		"drop":
			var old=m.p
			m.p=m.from.lerp(Vector2(m.from.x,742),u*u)
			if Geometry2D.get_closest_point_to_segment(g.pos,old,m.p).distance_to(g.pos)<38. and not g.cd("inv") and not g.cd("eagle"):
				g.hurt(98.,true,220,null,Vector2.UP)
				g.fx("burst",m.p,c,83,.25)
				m.gone=true
				return
			if not m.left:
				m.to=Vector2(g.pos.x,112.)
				action(m,"rise",.66)
		"rise":
			m.p=m.from.lerp(m.to,smoothstep(0.,1.,u))
			m.p.x+=sin(u*PI)*(-85. if m.to.x>720 else 85.)
			if not m.left: action(m,"watch",.43)
		"watch":
			if id==LAMP: m.p.x=move_toward(m.p.x,g.pos.x,dt*171.)
			elif road: m.p.x-=dt*76.
			m.p.y+=cos(m.age*3.)*dt*47.
			if not m.left:
				m.axis=m.p.direction_to(g.pos)
				if m.axis==Vector2.ZERO: m.axis=Vector2.DOWN
				m.face=-1. if m.axis.x<=0 else 1.
				action(m,"prime",[.61,.94,.72][id])
		"prime":
			if not m.left:
				action(m,"fire",[.63,1.48,.55][id])
				m.used+=1
				g.audio.cue(["spell","rush","cuckoo"][id])
				if id==LAMP:
					fan(g,m.p,m.axis,3,1.74,265.,"wisp",c,72.)
				if id==CLOCK:
					var bird=shot(g,m.p+m.axis*32.,m.axis*513.,"bird",c,92.,18.)
					bird.spring=m.p
		"fire":
			if id==STOVE:
				var length=flame_length(m)
				if not m.fire_cd and length>5. and Geometry2D.get_closest_point_to_segment(g.pos,m.p,m.p+m.axis*length).distance_to(g.pos)<26.:
					g.hurt(84.,true,220,null,-m.axis)
					m.fire_cd=.29
			if not m.left:
				if m.used>=2 or m.age>10.: action(m,"leave",.82)
				else: action(m,"watch",.91 if hard else 1.26)
		"leave":
			m.p=m.from+Vector2(-164.,-760.)*u*u
			if not m.left: m.gone=true

func flame_length(m):
	return 630.*smoothstep(0.,.23,m.span-m.left)*smoothstep(0.,.17,m.left)

func tick(g,dt):
	age+=dt
	round_age+=dt
	speed=move_toward(speed,176. if road else 12.,dt*143.)
	distance+=dt*speed
	doors=move_toward(doors,1. if room in [2,6] else 0.,dt*1.09)
	mood=move_toward(mood,0. if road else 1.,dt*.82)
	for e in exits: e.left-=dt
	exits=exits.filter(func(e):return e.left>0.)
	var scaled=dt*g.boss_tempo()
	if main:
		var occupied=g.cd("broken")>0. or main.stun>0.
		main.stun=maxf(0.,main.stun-dt)
		if not occupied and g.boss_hp>0:
			if not main.rage and g.boss_hp<maximum*.44:
				main.rage=true
				var special=MOVES[main.id].back()
				if main.move!=special:
					main.deck.erase(special)
					main.deck.append(special)
			actor_step(g,main,scaled)
		g.boss=main.p
		if sister and sister.hp>0:
			if sister.stun and sister.state in ["tell","dash","fall"]:
				clear_cast(sister.id)
				sister.to=sister.p
				action(sister,"recover",.65)
				turn=main.id
			sister.stun=maxf(0.,sister.stun-dt)
			if not sister.stun: actor_step(g,sister,scaled)
	for m in g.mobs.duplicate():
		if not m.has("furn"): continue
		m.flash=maxf(0.,m.flash-dt)
		if m.hp>0: service(g,m,scaled)
		if m.get("gone",false) or m.hp<=0:
			if m.hp<=0 and not m.get("gone",false):
				pieces+=1
				g.gain_supply(2.)
				g.fx("burst",m.p,TINT[m.furn],72,.3)
			m.hp=0.
			g.mobs.erase(m)
	var limit=(6 if hard else 4) if road else (1 if sister else (3 if hard else 2))
	next_enemy-=scaled
	if next_enemy<=0. and g.mobs.size()-int(not sister.is_empty())<limit and (not road or TRAVEL[room]-round_age>2.):
		if not clockwork:
			clockwork=[LAMP,STOVE,CLOCK]
			clockwork.shuffle()
			if clockwork.back()==last_kind: clockwork.reverse()
		last_kind=clockwork.pop_back()
		summon(g,last_kind)
		if road:
			next_enemy=randf_range(1.21,1.62) if hard else randf_range(1.94,2.37)
		elif sister: next_enemy=5.62
		elif hard: next_enemy=randf_range(2.68,3.53) if final_round else randf_range(3.35,4.13)
		else: next_enemy=randf_range(4.58,5.54)
	next_trap-=scaled
	if next_trap<=0. and not sister and (not road or TRAVEL[room]-round_age>2.):
		corridor(g,clampf(g.pos.x+randf_range(423.,820.),612.,1356.),draw_device())
		trap_index+=1
		if road:
			next_trap=randf_range(1.39,1.83) if hard else randf_range(1.98,2.74)
		elif final_round: next_trap=3.36 if hard else 5.25
		else: next_trap=5.2 if hard else 7.9
	traps_step(g,scaled)
