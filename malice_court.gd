extends RefCounted

enum { RED, WHITE, RABBIT, CAT, MOUSE, HARE, HEART }
const NAMES=["红棋勒索","白棋捆绑","白兔","柴郡猫","睡鼠","三月兔","红心皇后"]
const HUES=[Color("ff425f"),Color("9aeeff"),Color("ff8499"),Color("de97ff"),Color("ffe450"),Color("45d9ff"),Color("ff316b")]
const SKILLS=[
	["封盘勒索","后翼弃兵","红线围杀"],
	["镜面贯穿","白棋牢笼","冰刃回马"],
	["倒走的怀表","迟到一刻","秒针巡游"],
	["消失的笑脸","镜像抓痕","猫的恶作剧"],
	["梦游茶会","困意扩散","午夜惊醒"],
	["错位钥孔","钥匙串","三月狂欢"],
	["红心加密","断头台","进程覆写","镜中奇缘"]]
const PAWN_HP=[6300.,5650.,6650.,5840.]
const SUMMON=[.78,.51,.25]
const CORONATION=.055
var king={}
var pawn={}
var queue=[]
var deck=[RABBIT,CAT,MOUSE,HARE]
var waves=0
var summons=[]
var pause_spawn=0.
var switch_in=0.
var switch_left=0.
var previous=-1
var warning=0.
var max_life=64500.
var units_down=0
var traps=[]
var trails=[]
var arrival=1.55
var clock=0.
var hard=true
var last_lock=0.
var fallen=[]

func actor(id,at):
	return {"unit":id,"p":at,"mode":"wait","left":.94,"span":.94,"combo":[],"move":-1,
		"from":at,"goal":at,"aim":Vector2.LEFT,"drift":Vector2.ZERO,"face":-1.,
		"flash":0.,"stun":0.,"age":0.,"dash":false,"touch":false,"freq":0.}

func start(g):
	hard=not g.easy_mode
	king=actor(randi()%2,Vector2(1065,406))
	g.boss=king.p
	g.boss_hp=max_life
	g.old_health=max_life
	g.pilot=g.actor(g.chapter,g.boss)
	deck.shuffle()
	switch_in=randf_range(7.6,10.2)
	g.timers.inv=arrival+.25
	g.audio.cue("alert")

func rejects(source):
	if arrival>0 or (king.unit==HEART and switch_left>1.2): return true
	if switch_left>0: return false
	return (king.unit==RED and source in ["melee","burn"]) or (king.unit==WHITE and source=="gun")

func take_turn(a,mode,seconds):
	a.mode=mode
	a.span=seconds
	a.left=seconds
	a.touch=false

func kill_orders(id):
	traps=traps.filter(func(h):return h.owner!=id)

func shift(g,crown=false):
	previous=king.unit
	king.unit=HEART if crown else 1-previous
	switch_left=2.55 if crown else 1.47
	switch_in=randf_range(7.3,11.7)
	warning=0.
	last_lock=0.
	king.dash=false
	king.move=-1
	king.combo.clear()
	kill_orders(previous)
	king.from=king.p
	king.goal=Vector2(1035,402) if crown else king.p
	take_turn(king,"wait",.52)
	g.audio.cue("chain")
	g.fx("nova",king.p,HUES[king.unit],226,.58)
	if not crown: return
	g.phase=2
	max_life=87500.
	g.boss_hp=max_life
	g.old_health=max_life
	g.stagger=0.
	g.boss_mark={}
	g.burns.clear()
	g.clear_hostile()
	g.timers.broken=0.
	g.timers.inv=maxf(g.cd("inv"),1.95)
	g.timers.note=0.
	g.mobs.clear()
	pawn={}
	traps.clear()
	trails.clear()
	queue.clear()
	waves=0
	pause_spawn=0.
	g.shake=10.
	g.audio.cue("boom")

func summon(g,id):
	var at=Vector2(788,225 if king.p.y>=399 else 584)
	if at.distance_to(g.pos)<245: at.x=1230 if g.pos.x<900 else 360
	var health=PAWN_HP[id-RABBIT]*(1.38 if g.phase==2 else 1.)
	g.spawn_drone(at,at,"fan",health,0,INF)
	pawn=g.mobs.back()
	pawn.merge(actor(id,at),true)
	pawn.radius=47.
	pawn.module=true
	pawn.pawn=true
	pawn.face=-1. if g.pos.x<=at.x else 1.
	pawn.left=1.02
	pawn.span=pawn.left
	# A new pawn takes the lead. Never overlap its entrance with another wind-up.
	if king.mode=="wait": king.left=maxf(king.left,2.15)
	summons.append(id)
	g.fx("nova",at,HUES[id],148,.53)
	g.audio.cue("equip")

func thresholds(g):
	if pawn and pawn.hp<=0:
		kill_orders(pawn.unit)
		fallen.append({"unit":pawn.unit,"p":pawn.p,"face":pawn.face,"life":.58})
		g.fx("nova",pawn.p,HUES[pawn.unit],140,.34)
		g.audio.cue("remove")
		g.mobs.erase(pawn)
		pawn={}
		units_down+=1
		pause_spawn=1.02
		g.gain_supply(13)
	if g.boss_hp<=0 and (not hard or g.phase==2): return
	if hard and g.phase==1 and g.boss_hp<=max_life*CORONATION+.01:
		shift(g,true)
		return
	while waves<SUMMON.size() and g.boss_hp<=max_life*SUMMON[waves]:
		if g.phase==1: queue.append(deck[waves])
		else:
			deck.shuffle()
			queue.append_array(deck.slice(0,2))
		waves+=1
	if not pawn and queue and pause_spawn<=0 and switch_left<=0: summon(g,queue.pop_front())

func tick(g,dt):
	clock+=dt
	last_lock=maxf(0.,last_lock-dt)
	pause_spawn=maxf(0.,pause_spawn-dt)
	thresholds(g)
	var pace=g.boss_tempo()
	if switch_left>0:
		switch_left=maxf(0.,switch_left-dt)
		king.p=king.from.lerp(king.goal,1.-smoothstep(0.,2.55,switch_left))
	elif not g.cd("broken"):
		if g.phase==1:
			switch_in-=dt
			warning=1.-clampf(switch_in/1.25,0.,1.)
			if switch_in<=0: shift(g)
		if not switch_left: advance(g,king,dt*pace,false)
	if pawn:
		pawn.flash=maxf(0.,pawn.flash-dt)
		pawn.stun=maxf(0.,pawn.stun-dt)
		if not pawn.stun: advance(g,pawn,dt*pace,true)
	g.boss=king.p
	for e in fallen: e.life-=dt
	fallen=fallen.filter(func(e):return e.life>0)
	for e in trails: e.life-=dt
	trails=trails.filter(func(e):return e.life>0)
	process_traps(g,dt*pace)
	for s in g.shots:
		if not s.has("curve"): continue
		if s.get("halt",0.)>s.age and s.age>.32: s.v=Vector2.ZERO
		elif s.v==Vector2.ZERO: s.v=s.course
		elif s.age<1.7: s.v=s.v.rotated(s.curve*dt)

func line(id,from,to,delay,r,dmg,kind="beam",duration=.22):
	traps.append({"owner":id,"p":from,"end":to,"delay":delay,"wait":delay,"r":r,"dmg":dmg,"kind":kind,
		"life":duration,"duration":duration,"active":false,"touch":false})

func bullet(g,id,p,axis,speed,curve=0.,halt=0.):
	g.pellet(p,axis,speed*g.boss_tempo(),104. if g.phase==1 else 126.,id%4)
	var s=g.shots.back()
	s.curve=curve
	s.course=s.v
	s.halt=halt
	s.radius=9.
	s.suit=id

func arc(g,id,p,axis,n,width,speed,twist=0.,halt=0.):
	for i in n:
		var q=(float(i)/maxi(1,n-1)-.5)
		bullet(g,id,p,axis.rotated(q*width),speed*(1.-.11*absf(q)),twist,halt)

func process_traps(g,dt):
	for h in traps:
		h.wait-=dt
		if h.wait>0: continue
		if not h.active:
			h.active=true
			if not g.cd("court_sound"):
				g.audio.cue("vector" if h.kind in ["beam","thread","key"] else "impact")
				g.timers.court_sound=.13
			if h.kind in ["dream","dial","mirror","portal"]:
				var n=9 if g.phase==2 else 6
				var axis=h.p.direction_to(h.end)
				if axis==Vector2.ZERO: axis=Vector2.LEFT
				match h.kind:
					"dream": arc(g,h.owner,h.p,axis,n,TAU*(n-1.)/n,213.,.48)
					"dial": arc(g,h.owner,h.p,axis,n+3,TAU*(n+2.)/(n+3.),315.,0.,.96)
					"mirror": arc(g,h.owner,h.p,axis,n-1,1.22,343.,.17)
					"portal": arc(g,h.owner,h.p,axis,n-2,1.,381.,-.21)
			g.fx("impact",h.p,HUES[h.owner],57,.18)
		h.life-=dt
		if h.touch: continue
		var near=Geometry2D.get_closest_point_to_segment(g.pos,h.p,h.end) if h.kind in ["beam","thread","key","claw"] else h.p
		if near.distance_to(g.pos)<=h.r:
			h.touch=true
			g.hurt(h.dmg,true,98.)
	traps=traps.filter(func(h):return h.life>0)

func advance(g,a,dt,minor):
	var frenzy=g.phase==2
	var before=a.p
	var id=a.unit
	a.age+=dt
	a.left-=dt
	var gap=g.pos-a.p
	if a.mode=="wait":
		if absf(gap.x)>30.: a.face=signf(gap.x)
		var anchor=Vector2(995.+156.*cos(clock*.8),391.+163.*sin(clock*1.18))
		var travel=207.
		if minor:
			var cycle=clock*1.34
			match id:
				RABBIT:
					# Three quick hops per clock revolution with a still beat at each landing.
					var jump=a.age*1.37
					var angle=(floorf(jump)+smoothstep(.18,.87,fposmod(jump,1.)))*TAU/7.
					anchor=Vector2(681.+247.*cos(angle),395.+197.*sin(angle))
					anchor.y-=47.*sin(PI*fposmod(jump,1.))
					travel=491.
				CAT:
					anchor=Vector2(693.+301.*sin(cycle),396.+174.*sin(cycle*2.))
					travel=398.
				MOUSE:
					anchor=Vector2(736.+155.*sin(cycle*.57),391.+141.*cos(cycle))
					travel=170.
				HARE:
					anchor=Vector2(729.+265.*cos(cycle),430.+219.*sin(cycle*1.6))
					travel=364.
			if anchor.distance_to(king.p)<245.: anchor.x=maxf(236.,king.p.x-255.)
			if a.age<.48: travel=0.
		elif id==HEART:
			anchor=Vector2(995.+207.*sin(clock*.88),382.+173.*sin(clock*1.44))
			travel=311.
		if gap.length()<194.: anchor.x=1200. if g.pos.x<795 else 312.
		a.p=a.p.move_toward(anchor,dt*travel)
		if a.left<=0 and (minor or not warning):
			if not a.combo:
				a.combo=range(SKILLS[id].size())
				a.combo.shuffle()
				if a.combo.back()==a.move: a.combo.reverse()
			a.move=a.combo.pop_back()
			a.aim=a.p.direction_to(g.pos)
			if a.aim.is_zero_approx(): a.aim=Vector2.LEFT
			a.from=a.p
			a.goal=g.pos
			a.dash=(id==WHITE and a.move!=1) or (id==CAT and a.move==0) or (id==HARE and a.move==2) or (id==RABBIT and a.move==1)
			var prep=(.87 if minor else .96) if not frenzy else (.69 if minor else .84)
			if a.dash:
				a.goal=(g.pos+a.aim*175).clamp(Vector2(82,146),Vector2(1360,665))
			take_turn(a,"tell",prep)
			g.audio.cue("lock")
	elif a.mode=="tell":
		var windup=sin(PI*(1.-a.left/a.span))
		a.p=a.from-a.aim*22.*windup
		if id==RABBIT: a.p.y+=23.*windup
		if id in [MOUSE,HEART]: a.p.y-=44.*windup
		if id==HARE: a.p+=a.aim.orthogonal()*36.*windup
		if a.left<=0:
			a.p=a.from
			release(g,a)
			take_turn(a,"cast",.31 if a.dash else .55)
	elif a.mode=="cast":
		if a.dash:
			a.p=a.from.lerp(a.goal,smoothstep(0.,1.,1.-a.left/a.span))
			if a.freq<=0:
				trails.append({"p":before,"unit":id,"face":a.face,"life":.22})
				a.freq=.034
			a.freq-=dt
			if not a.touch and Geometry2D.get_closest_point_to_segment(g.pos,before,a.p).distance_to(g.pos)<51:
				g.hurt(240. if frenzy else 180.)
				a.touch=true
		else:
			var motion=1.-clampf(a.left/a.span,0.,1.)
			var recoil=64.*cos(PI*motion)
			if id==MOUSE: a.p.y+=dt*(56.-recoil)
			elif id==RABBIT: a.p.y-=dt*(59.+recoil)
			elif id==HEART: a.p.y+=dt*recoil*3.2
			else: a.p-=a.aim*dt*(55.+recoil)
		if a.left<=0:
			if a.dash and (frenzy or id==WHITE):
				line(id,a.goal,a.from,.57,16.,149.,"thread")
			var rest=randf_range(.63,1.02) if minor else randf_range(.78,1.13)
			if frenzy: rest*=.71
			if not minor and pawn: rest+=1.72
			take_turn(a,"wait",rest)
	a.p=a.p.clamp(Vector2(82,136),Vector2(1360,666))
	a.drift=a.drift.lerp((a.p-before)/maxf(.001,dt),1.-exp(-dt*12.))

func release(g,a):
	var id=a.unit
	var p=a.p
	var at=g.pos
	var axis=a.aim
	var offset=axis.orthogonal()
	var extra=2 if g.phase==2 else 0
	var b=a.move
	g.audio.cue("rush" if a.dash else "shot")
	g.fx("nova",p,HUES[id],98,.31)
	match id:
		RED:
			if b==0:
				# Files close inwards, leaving an escape route along the diagonals.
				for j in range(-2,3):
					var x=clampf(at.x+j*149.,28.,1412.)
					line(id,Vector2(x,65),Vector2(x,768),.64+(.22*(2-abs(j))),15.,148.)
			elif b==1:
				for side in [-1,1]:
					arc(g,id,p,axis.rotated(.61*side),8,1.29,296.,-.73*side)
				line(id,p,p+axis*1510.,.91,22.,195.)
			else:
				for side in [-1,1]:
					var d=Vector2(.85,side*.5)
					line(id,at-d*1000,at+d*1000,.77,21.,195.,"thread")
				arc(g,id,p,axis,7,1.6,310.)
		WHITE:
			if b==1:
				for i in 4:
					var y=clampf(at.y+(i-1.5)*116,96,713)
					line(id,Vector2(22,y),Vector2(1425,y),.76+absf(1.5-i)*.19,15.,144.)
				arc(g,id,p,axis,5,1.25,258.)
			elif b==0:
				for j in [-1,1]:
					var q=p+offset*j*115
					line(id,q,q+axis*1440,.57,13.,173.)
			else:
				arc(g,id,p,axis,13,TAU*12./13.,232.,.57)
				line(id,a.goal,a.goal-axis*1750.,.84,35.,204.)
		RABBIT:
			if b==0:
				line(id,at,p,.84,52.,152.,"dial")
				for j in [-1,1]:
					line(id,at+offset*j*196.,at,1.37,44.,152.,"dial")
			elif b==1:
				for j in 4: line(id,p.lerp(a.goal,.22*j),at,.74+j*.23,32.,119.,"dial")
			else:
				arc(g,id,p,axis,11+extra,2.47,336.,0.,1.24)
				for j in 3+extra:
					var d=axis.rotated((j-1-extra*.5)*.41)
					line(id,p,p+d*1300.,.64+j*.21,11.,161.,"thread")
		CAT:
			if b==0:
				for side in [-1,1]:
					line(id,(p+offset*side*161).clamp(Vector2(85,140),Vector2(1350,652)),at,.63,27.,132.,"mirror")
			elif b==1:
				for i in 2+extra:
					var d=Vector2.from_angle(.72+i*PI*.5)
					var q=at+d.orthogonal()*(0. if i<2 else 97.)
					line(id,q-d*259,q+d*259,.55+i*.28,31.,166.,"claw")
			else:
				for i in 3+extra:
					var q=at+Vector2.from_angle(i*TAU/(3+extra)+clock)*248.
					line(id,q.clamp(Vector2(86,151),Vector2(1345,648)),at,.69+.24*i,37.,135.,"mirror")
				trails.append({"p":p,"unit":id,"face":a.face,"life":.39})
				a.p=Vector2(1440-p.x,810-p.y)
				g.fx("scramble",a.p,HUES[id],118,.47)
		MOUSE:
			if b==0:
				var nodes=[]
				for j in 3: nodes.append(at+Vector2.from_angle(-PI/2+TAU*j/3.)*211.)
				for j in 3:
					line(id,nodes[j],nodes[(j+1)%3],.96,14.,163.,"thread",.65)
					line(id,nodes[j],at,1.54,40.,148.,"dream")
			elif b==1:
				for i in 4+extra:
					line(id,(at+Vector2(randf_range(-219,219),randf_range(-180,180))).clamp(Vector2(58,126),Vector2(1368,688)),p,.88+.33*i,58.,138.,"dream")
			else:
				for i in [-1,0,1]:
					arc(g,id,p,axis.rotated(i*.64),5+extra,.82,237.+26*i,.43*i,1.08)
				line(id,at,p,1.23,102.,180.,"dream")
		HARE:
			if b==0:
				for i in 3+extra:
					var q=Vector2(74 if i%2==0 else 1366,171+111*i)
					line(id,q,at,.58+.29*i,25.,149.,"portal")
					line(id,q,q+q.direction_to(at)*1680.,.91+.29*i,13.,171.,"key")
			elif b==1:
				for i in range(-2,3):
					var q=at+Vector2(i*152.,0.)
					line(id,q+Vector2(112,-588),q-Vector2(112,-588),.53+.19*(i+2),18.,163.,"key")
			else:
				for j in [-1,1]:
					line(id,p+offset*j*189.,a.goal,.71,29.,151.,"portal")
				arc(g,id,p,axis,7+extra,2.4,292.)
		HEART:
			if b==0:
				# Parametric heart expands as a single burst. Gaps at the lobes.
				for i in 42:
					if i%14<2: continue
					var u=i*TAU/42.
					var d=Vector2(16.*sin(u)*sin(u)*sin(u),-13*cos(u)+5*cos(2*u)+2*cos(3*u)+cos(4*u))
					bullet(g,id,p,d.normalized(),110.+d.length()*11.)
				line(id,p,p+axis*1600.,1.1,31.,202.)
			elif b==1:
				for j in 7:
					var q=Vector2(clampf(at.x-424.+j*147.,35,1400),0)
					line(id,q,q+Vector2(0,812),.63+j*.17,22.,193.)
				for j in [-1,1]:
					var q=at+Vector2(0,j*111.)
					line(id,Vector2(0,q.y),Vector2(1440,q.y),1.35,18.,171.,"thread")
			elif b==2:
				for j in 3:
					var d=axis.rotated((j-1)*.74)
					arc(g,id,p,d,8,1.31,256.+j*35.,-.54+j*.54,.84)
				line(id,at,p,.82,85.,174.,"dream")
			else:
				for j in 5:
					var d=Vector2.from_angle(j*TAU/5.+clock)
					var q=at+d*267.
					line(id,q,q-d*847.,.84+j*.21,14.,146.,"thread")
				arc(g,id,p,axis,9,1.51,334.)
