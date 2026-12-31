extends RefCounted

enum { MER, SIR, HAV, REINO, KIT, RED_FIN, KALEIDO, RUL }
const NAMES=["梅洛","塞壬","小美人鱼","雷诺哈特","琪多卡洛斯","红人鱼","卡雷多哈特","露露卡洛斯"]
const TINT=[Color("8cecff"),Color("d9aaff"),Color("78beff"),Color("60ffdf"),Color("93edff"),Color("ff556b"),Color("e08aff"),Color("fff1a4")]
const MAXIMUM=[20400.,22600.,21800.,54900.,53700.,14700.,67000.,65100.]
const DECK=[
	["摇篮泡沫","珊瑚之锤","碎珠连星","追潮连锤"],
	["回声剑阵","月弧突刺","离歌三叠","弦月协奏"],
	["镜海双刃","逆流双斩","深蓝漩涡","镜渊围猎"],
	["缚海长鞭","深渊钉刺","潮汐绞索","海蛇狩猎","锁潮刑架"],
	["珠泪咏叹","踏浪斩","贝壳回音","星屑瀑布","潮歌重奏"],
	["赤鳍斧","血潮冲锋","沸腾血珠"],
	["八腕深渊","归墟","裂海之牙","双蛇追猎","深渊潮眼","深渊合围"],
	["圣剑降临","白浪二重奏","天穹折光","珠泪圣域","极光剑雨","七曜裁决"]]
var order=[MER,SIR,HAV]
var index=0
var main={}
var escort={}
var waves=[]
var echoes=[]
var summons=0
var summon_in=0.
var bag=[]
var age=0.
var direct=-1
var maximum=1.
var departed=[]
const FAREWELL=1.13
var defeated=0
var pursuit=0.
var repeats=0
var signature=false
var high_tide=false
# Awakened attacks already comprise several hazards. Let the whole
# pattern finish, then reserve time for a counter before either actor casts.
var ebb=0.
var linger=-1.
var escort_last=false
var volleys=0
const HALF_TIDE=.5
const EDGE_MIN=Vector2(43,125)
const EDGE_MAX=Vector2(1389,709)
const OPENING=.54

func actor(id,at):
	return {"id":id,"p":at,"from":at,"target":at,"axis":Vector2.LEFT,"face":-1.,
		"state":"swim","span":OPENING,"left":OPENING,"move":"","deck":[],"drift":Vector2.ZERO,
		"landing":at,"birth":0.,"born":0.,"dash":false,"contact":false,"stun":0.,"flash":0.,"age":0.,"minor":false,"chain":0}

func start(g,practice):
	direct=practice
	order.shuffle()
	deploy(g,order[0] if direct<0 else direct)

# The same point drives the pearl, the emerging swimmer and the hit centre.
# Birth and departure share the combat clock, independent of difficulty.
func enter(a,duration):
	a.birth=duration
	a.born=0.
	rise(a,0.)

func rise(a,dt):
	if a.born>=a.birth: return false
	a.born=minf(a.birth,a.born+dt)
	var u=a.born/a.birth
	var sweep=1.-smoothstep(.31,.90,u)
	var height=(66.*sweep-11.*sin(PI*smoothstep(.65,1.,u)))
	var sideways=sin(smoothstep(.05,.96,u)*PI)*29.
	a.p=a.landing+Vector2(-a.face*sideways,height)*(.55 if a.minor else 1.)
	return true

func retire(a,broken=false):
	var span=.73 if a.minor else FAREWELL
	departed.append({"who":a,"left":span,"span":span,"broken":broken})

func deploy(g,id):
	if g.fusion: g.fusion.transition()
	var origin=main.p if main else null
	var fusion=main and id in [KALEIDO,RUL] and id==main.id+3
	if not fusion: summons=0
	departed.clear()
	if main: retire(main,g.cd("broken")>0.)
	if escort: retire(escort)
	for m in g.mobs: m.hp=0.
	g.mobs.clear()
	g.shots.clear()
	g.burns.clear()
	g.boss_mark={}
	g.payload.fields.clear()
	g.effects.clear()
	g.queued_cut.clear()
	g.pending_attack.clear()
	g.cancel_trigger()
	g.hold_time=-1.
	g.lunge=0.
	g.stagger=0.
	for key in ["broken","snare","silenced","immune","fragile","flash","jam_break","attack","swing","tether","commandeer","big_hit","note"]:
		g.timers[key]=0.
	escort={}
	pursuit=0.
	repeats=0
	signature=false
	high_tide=false
	ebb=0.
	linger=-1.
	escort_last=false
	volleys=0
	waves.clear()
	echoes.clear()
	g.phase=3 if id in [KALEIDO,RUL] else (2 if id in [REINO,KIT] else 1)
	var side=1010. if g.pos.x<720. else 430.
	var anchor=Vector2(side,400)
	if fusion:
		anchor=origin.lerp(anchor,.24).clamp(Vector2(236,215),Vector2(1204,569))
	elif origin!=null and origin.distance_to(anchor)<315.:
		anchor=Vector2(736.,243. if origin.y>380. else 554.)
		if anchor.distance_to(g.pos)<258.: anchor.x=side
	main=actor(id,anchor)
	main.face=-1. if anchor.x>g.pos.x else 1.
	var duration=1.02 if origin==null else (1.34 if g.phase==1 else 1.58)
	main.source=origin
	enter(main,duration)
	g.boss=main.p
	g.pilot=g.actor(g.chapter,g.boss)
	maximum=MAXIMUM[id]
	g.boss_hp=maximum
	g.old_health=maximum
	g.timers.inv=maxf(g.cd("inv"),.64)
	summon_in=6.2 if g.phase<3 else 5.5
	g.audio.cue("equip")

func promote(g):
	if direct>=0 or g.hp<=0: return
	if g.phase==1 and g.boss_hp<=0:
		defeated+=1
		index+=1
		g.gain_supply(12.)
		deploy(g,order[index] if index<3 else [REINO,KIT].pick_random())
	elif g.phase==2 and g.boss_hp<=maximum*.055+.01:
		deploy(g,KALEIDO if main.id==REINO else RUL)

func multiplier(source):
	if main.id in [REINO,KALEIDO] and source=="gun": return .7
	if main.id in [KIT,RUL] and source in ["melee","burn"]: return .7
	return 1.

func assist(g):
	if summons>=3 or escort: return
	summons+=1
	var id=RED_FIN
	if main.id in [KIT,RUL]:
		if not bag:
			bag=[MER,SIR,HAV]
			bag.shuffle()
		id=bag.pop_back()
	var p=Vector2(776.,195. if main.p.y>392 else 602.)
	if p.distance_to(g.pos)<290.: p.x=1210. if g.pos.x<790 else 230.
	g.spawn_drone(p,p,"fan",MAXIMUM[id]*(.31 if g.phase==2 else .38),0,INF)
	escort=g.mobs.back()
	escort.merge(actor(id,p),true)
	escort.module=true
	escort.minor=true
	escort.radius=44.
	escort.face=-1. if p.x>g.pos.x else 1.
	escort.left=.41
	escort.span=.41
	enter(escort,.74)
	g.audio.cue("alert")

func state(a,name,span):
	a.state=name
	a.left=span
	a.span=span
	a.from=a.p

func interrupt():
	waves=waves.filter(func(w):return w.minor)
	main.chain=0
	main.dash=false
	pursuit=0.
	repeats=0
	state(main,"swim",.56)
	if main.id in [KALEIDO,RUL] and not (escort and escort.state!="swim"):
		linger=0.
		escort_last=false

func settle(g,dt):
	ebb=maxf(0.,ebb-dt)
	if linger<0.: return
	linger=maxf(0.,linger-dt)
	if linger or waves: return
	# Return blades have already made their pass. Disperse remaining
	# pearl rounds together so the quiet interval is safe across the arena.
	for s in g.shots:
		if s.hostile and s.has("pearl"):
			g.fx("cancel",s.p,TINT[s.pearl],23.,.25)
	g.shots=g.shots.filter(func(s):return not (s.hostile and s.has("pearl")))
	linger=-1.
	ebb=.56 if escort_last else (1. if main.id==KALEIDO else .9)

func tick(g,dt):
	var scaled=dt*g.boss_tempo()
	if g.phase==3: settle(g,scaled)
	age+=dt
	for e in departed: e.left-=dt
	if departed: departed=departed.filter(func(e):return e.left>0.)
	var emerging=rise(main,dt)
	if emerging and main.born-dt<main.birth*.5 and main.born>=main.birth*.5:
		g.audio.cue("chain" if g.phase==3 else "gust")
	for e in echoes: e.life-=dt
	echoes=echoes.filter(func(e):return e.life>0)
	if escort and escort.hp<=0:
		g.mobs.erase(escort)
		waves=waves.filter(func(w):return not w.minor)
		retire(escort)
		g.gain_supply(10.)
		escort={}
		summon_in=randf_range(13.,16.)
	if not g.cd("broken"):
		if main.id!=RED_FIN and not high_tide and g.boss_hp<maximum*HALF_TIDE:
			high_tide=true
			# Promote the special to the next slot without breaking a live tell.
			var special=DECK[main.id].back()
			if main.move!=special:
				main.deck.erase(special)
				main.deck.append(special)
			g.fx("nova",main.p,TINT[main.id],188,.5)
			g.audio.cue("chain")
		if g.phase>1 and not escort and summons<(2 if g.phase==2 else 3):
			summon_in-=scaled
			if summon_in<=0. and main.state=="swim": assist(g)
		if pursuit>0.:
			pursuit=maxf(0.,pursuit-scaled)
			if not pursuit: reprise(g)
		if not emerging: advance(g,main,scaled)
	g.boss=main.p
	if escort:
		escort.stun=maxf(0.,escort.stun-dt)
		escort.flash=maxf(0.,escort.flash-dt)
		if not rise(escort,dt) and not escort.stun: advance(g,escort,scaled)
	process_waves(g,scaled)
	for s in g.shots:
		if not s.has("pearl"): continue
		if s.age<1.75: s.v=s.v.rotated(s.turn*scaled)
		if s.get("returning",false) and s.age>=1.18:
			s.returning=false
			s.v=s.v.rotated(PI)*1.16
			s.turn=0.
			g.fx("impact",s.p,TINT[s.pearl],42,.21)

func advance(g,a,dt):
	var before=a.p
	a.age+=dt
	a.left=maxf(0.,a.left-dt)
	var id=a.id
	var late=g.phase==3
	var hasty=not a.minor and high_tide
	match a.state:
		"swim":
			var v=age*[1.4,.97,1.7,.73,1.22,1.8,.94,1.56][id]+id*.79
			var goal=Vector2(782.+cos(v)*369.,396.+sin(v*1.59)*232.)
			if a.minor:
				goal=Vector2(645.+sin(v)*310.,410.-signf(main.p.y-405.)*165.+cos(v*2.)*60.)
				if goal.distance_to(main.p)<265.:
					goal.x=main.p.x-307. if main.p.x>720 else main.p.x+307.
			elif a.p.distance_to(g.pos)>640.:
				var flank=1. if g.pos.y<405. else -1.
				goal=g.pos+Vector2(signf(a.p.x-g.pos.x)*391.,flank*164.)
			elif id in [SIR,HAV,KIT,RED_FIN,RUL] and int(age/3.)%2:
				goal.x=clampf(g.pos.x+signf(a.p.x-g.pos.x)*280.,164.,1270.)
			if a.p.distance_to(g.pos)<158.: goal.x=1254. if g.pos.x<720 else 186.
			if a.minor and a.p.distance_to(main.p)<170.: goal=a.p+main.p.direction_to(a.p)*220.
			a.p=a.p.move_toward(goal,dt*[337.,454.,494.,354.,468.,411.,426.,546.][id])
			if absf(g.pos.x-a.p.x)>30: a.face=signf(g.pos.x-a.p.x)
			var yielding=a.minor and (main.state in ["dash","tell"] or waves.size()>3)
			if not a.minor and (pursuit or (escort and escort.state in ["tell","dash"])): yielding=true
			if late:
				var other=main if a.minor else escort
				if ebb or linger>=0. or waves or (other and other.state!="swim"): yielding=true
				if not a.minor and escort and not escort_last and not escort.left and not escort.stun: yielding=true
			if not a.left and not yielding:
				choose(g,a)
		"tell":
			var u=1.-a.left/a.span
			# The dash lane stays fixed. For other attacks, track during the
			# wind-up, then commit to a visible heading before releasing shots.
			if not a.dash and not a.minor and a.left>.32: aim_at(g,a,a.from)
			var k=sin(u*PI)
			var draw_back=[37.,26.,33.,50.,19.,42.,64.,26.][id]
			var rise=[51.,32.,11.,17.,46.,38.,27.,61.][id]
			# One path for both the dash preview and its launch point.
			a.p=a.from-a.axis*(63. if a.dash else draw_back)*k+Vector2.UP*rise*k
			if not a.left:
				a.p=a.from
				if a.dash:
					a.contact=false
					state(a,"dash",.34 if not late else .29)
					g.audio.cue("rush")
				else:
					cast(g,a)
					if not a.minor: prepare_reprise(g,a)
					state(a,"cast",1.28 if a.move in ["归墟","珠泪圣域"] else .43)
		"dash":
			a.p=a.from.lerp(a.target,smoothstep(0.,1.,1.-a.left/a.span))
			if not a.contact and Geometry2D.get_closest_point_to_segment(g.pos,before,a.p).distance_to(g.pos)<45:
				a.contact=true
				g.hurt(103. if a.minor else (274. if late else 252.),true,114.,null,-a.axis)
			if int(a.age*39.)!=int((a.age-dt)*39.):
				echoes.append({"id":id,"p":before,"face":a.face,"minor":a.minor,"lean":-a.face*clampf(atan2(-a.axis.y,absf(a.axis.x)),-.78,.78),"life":.21})
			if not a.left:
				if not a.minor and (not late or not a.chain):
					if id in [REINO,KALEIDO]: tendril(a,a.from,a.p,.73,1.)
					elif id in [SIR,HAV]: strip(a,a.from,a.p,.66,13.)
					else:
						for side in [-1,1]: fan(g,a,a.p,a.axis.orthogonal()*side,6,.96,272.,side*.4)
				if a.chain:
					a.chain-=1
					lock_dash(g,a,.73 if late else .58)
				else:
					if not a.minor: prepare_reprise(g,a)
					rest(g,a,hasty)
		"cast":
			var u=1.-a.left/a.span
			var reach=[49.,56.,31.,62.,-28.,70.,51.,42.][id]
			var push=a.axis*reach*sin(PI*pow(u,.71))
			if id in [MER,RED_FIN,RUL]: push.y+=sin(PI*u)*33.
			elif id in [HAV,KIT]: push+=a.axis.orthogonal()*sin(TAU*u)*21.
			a.p=a.from+push
			if not a.left: rest(g,a,hasty)
	# Keep the telegraphed endpoint reachable even in the player's corners.
	a.p=a.p.clamp(EDGE_MIN,EDGE_MAX)
	a.drift=a.drift.lerp((a.p-before)/maxf(.001,dt),1.-exp(-9.*dt))

func rest(g,a,hasty):
	var wait=randf_range(.73,.96)
	if g.phase==3:
		escort_last=a.minor
		# Non-returning volleys travel at full speed for at least 1.6s.
		linger=1.19 if a.minor else .97
		if a.move in ["白浪二重奏","深渊潮眼"]: linger=1.66
		if a.move in ["七曜裁决","离歌三叠"]: linger=1.96
		wait=2.65 if a.minor else .85
	elif a.minor: wait=2.65
	else:
		if hasty: wait-=.14
		if g.phase==1: wait+=.14
		else: wait-=.10
		if escort: wait+=1.25
	state(a,"swim",wait)
	a.dash=false

func forecast(g,lead):
	# Only extrapolate the last stretch of steady flight, never steer a live attack.
	return (g.pos+g.style_drift.limit_length(1.)*lead).clamp(EDGE_MIN,EDGE_MAX)

func aim_at(g,a,origin):
	a.target=g.pos if a.minor else forecast(g,148. if a.dash else 86.)
	a.axis=origin.direction_to(a.target)
	if a.axis.is_zero_approx(): a.axis=Vector2.LEFT
	a.face=signf(a.axis.x) if absf(a.axis.x)>.01 else a.face

func lock_dash(g,a,delay):
	a.dash=true
	aim_at(g,a,a.p)
	# Stop at the first arena boundary instead of clamping X and Y
	# independently, which used to bend the strike away from the target.
	var travel=207.
	for coord in 2:
		var dx=a.axis[coord]
		if absf(dx)>.001:
			var edge=EDGE_MAX[coord] if dx>0. else EDGE_MIN[coord]
			travel=minf(travel,(edge-a.target[coord])/dx)
	a.target+=a.axis*travel
	if a.target.distance_to(a.p)<72.:
		a.target=a.p.move_toward(Vector2(720,405),357.)
		a.axis=a.p.direction_to(a.target)
		a.face=signf(a.axis.x)
	state(a,"tell",delay)
	g.audio.cue("lock")

func choose(g,a):
	if a.deck.is_empty():
		a.deck=DECK[a.id].duplicate()
		if a.minor and a.id!=RED_FIN: a.deck.pop_back()
		a.deck.shuffle()
		if a.deck.back()==a.move: a.deck.reverse()
	a.move=a.deck.pop_back()
	if a.move in ["月弧突刺","逆流双斩","踏浪斩","血潮冲锋","海蛇狩猎","双蛇追猎","白浪二重奏"]:
		a.chain=int(not a.minor and a.id in [HAV,KALEIDO,RUL])
		lock_dash(g,a,.87 if a.minor else (.77 if g.phase==3 else .74))
	else:
		aim_at(g,a,a.p)
		state(a,"tell",.94 if a.minor else (.74 if g.phase==3 else .70))
		g.audio.cue("lock")

func shoot(g,a,p,d,speed,bend=0.,back=false):
	var tempo=1. if a.minor else (1.19 if g.phase==3 else 1.16)
	g.pellet(p,d,speed*tempo*g.boss_tempo(),75. if a.minor else (156. if g.phase==3 else 126.),0)
	var s=g.shots.back()
	s.pearl=a.id
	s.turn=bend
	s.returning=back
	s.radius=8. if a.minor else 10.

func fan(g,a,p,d,n,width,speed,bend=0.,back=false):
	if a.minor: n=maxi(3,n/2)
	for j in n:
		var angle=(j/float(n-1)-.5)*width
		shoot(g,a,p,d.rotated(angle),speed,bend,back)

func zone(a,kind,p,q,delay,r,life=.22):
	var w={"kind":kind,"id":a.id,"minor":a.minor,"p":p,"q":q,"delay":delay,"wait":delay,"r":r,"life":life,"span":life,"hit":false}
	waves.append(w)
	return w

func strip(a,p,q,delay,w=18.):
	zone(a,"blade",p,q,delay,w)

func tendril(a,p,q,delay,side):
	var w=zone(a,"whip",p,q,delay,21. if a.id==KALEIDO else 25.,.39 if a.id==KALEIDO else .46)
	var line=PackedVector2Array()
	for j in 33:
		var u=j/32.
		line.append(p.lerp(q,u)+p.direction_to(q).orthogonal()*side*sin(TAU*u)*52.)
	w.path=line

func burst(a,p,delay,r=49.):
	zone(a,"bubble",p,a.p,delay,r,.21)

const PUSH_RANGE=304.
const PULSE_SPAN=.38
const PULSE_END=.86

# Pick the nearest open direction with two pulses' worth of space.
# At a wall, deflect along it instead of pinning the player to the edge.
func open_water(p,player):
	var outward=p.direction_to(player)
	if not outward: outward=p.direction_to(Vector2(716.,412.))
	if not outward: outward=Vector2.LEFT
	for i in 37:
		for side in [1.,-1.]:
			var d=outward.rotated(side*i*PI/36.)
			var end=p+d*PUSH_RANGE
			if end.is_equal_approx(end.clamp(EDGE_MIN,EDGE_MAX)): return d
	return Vector2.LEFT

func sound_pair(g,a):
	var d=open_water(a.p,g.pos)
	for i in 2:
		var pulse=zone(a,"swell",a.p,d,.02+i*.46,PUSH_RANGE*(i+1)*.5,PULSE_SPAN)
		pulse.current=0.
		pulse.push=false
	var offset=.24 if a.id==KALEIDO else -.24
	halo_wave(a,a.p,PULSE_END+.61,d.angle()+offset)
	waves.back().lead=d
	halo_wave(a,a.p,PULSE_END+1.65,d.angle()-offset)

func repel(g,w,dt):
	var t=clampf(1.-w.life/w.span,0.,1.)
	w.current=w.r*smoothstep(0.,1.,t)
	# Only move pilots inside the wave's range. Steering remains available
	# between pulses and no pulse consumes a guard, parry or damage streak.
	if not w.push and g.pos.distance_to(w.p)<w.r:
		w.push=true
		w.start=g.pos
		w.begin=t-dt/w.span
	if not w.push: return
	var end=w.p+w.q*w.r
	if g.pos.distance_to(w.p)<w.r:
		g.pos=w.start.lerp(end,smoothstep(w.begin,1.,t)).clamp(EDGE_MIN,EDGE_MAX)
	g.timers.inv=maxf(g.cd("inv"),.14)

func halo_wave(a,p,delay,gap):
	# Carry the opening all the way to the far edge. Offset the second
	# opening by a distance that can still be crossed between crests.
	var reach=Vector2(maxf(p.x-EDGE_MIN.x,EDGE_MAX.x-p.x),maxf(p.y-EDGE_MIN.y,EDGE_MAX.y-p.y)).length()+32.
	var w=zone(a,"ring",p,Vector2.from_angle(gap),delay,18.,reach/(472. if a.id in [KALEIDO,RUL] else 434.))
	w.gap=.58 if a.id in [KALEIDO,RUL] else .45
	w.current=0.
	w.reach=reach

func crosscut(a,at,angle,delay,width):
	var v=Vector2.from_angle(angle)*861.
	strip(a,at-v,at+v,delay,width)

func lash(a,at,angle,delay,side):
	var v=Vector2.from_angle(angle)*744.
	tendril(a,at-v,at+v,delay,side)

func prepare_reprise(g,a):
	if g.phase==3:
		volleys+=1
		signature=a.move==DECK[a.id].back()
		return
	if escort: return
	if a.id==RED_FIN: return
	volleys+=1
	signature=a.move==DECK[a.id].back()
	var low=high_tide
	if g.phase==1 and not low and not signature and volleys%2==0: return
	pursuit=.42
	repeats=2 if signature or (low and g.phase>1 and not escort and volleys%3==1) else 1

func next_lock(g):
	return forecast(g,158. if high_tide or g.phase>1 else 99.)

func reprise(g):
	# Every echo samples the escape position once. Nothing follows the
	# player after a new circle, sword or tentacle has appeared.
	var at=next_lock(g)
	var a=main
	var side=1. if (volleys+repeats)%2 else -1.
	var delay=.72 if g.phase==1 else .65
	var axis=a.p.direction_to(at)
	if a.id!=SIR and a.p.distance_to(at)>344. and (signature or high_tide or g.phase>1):
		# Fire the escorting darts from the caster, not the marked point.
		# The player can break the predicted route by changing direction.
		var count=5 if g.phase>1 and not escort else 3
		fan(g,a,a.p,axis,count,.87 if count==5 else .54,381.,0.,a.id==HAV)
		g.fx("impact",a.p,TINT[a.id],59.,.27)
	match a.id:
		MER:
			burst(a,at,delay,93. if signature else 72.)
		SIR:
			crosscut(a,at,.36*side,delay,29.)
			if signature and repeats==2: crosscut(a,at,PI*.5+.36*side,delay+.19,20.)
		HAV:
			crosscut(a,at,side*.82,delay,24.)
			if signature or high_tide: crosscut(a,at,-side*.82,delay+.12,19.)
		REINO:
			lash(a,at,.33*side,delay,side)
			if signature or high_tide: lash(a,at+Vector2(0,side*184),.33*side,delay+.16,-side)
		KIT:
			burst(a,at,delay,78.)
			if signature: burst(a,at+Vector2(168.*side,0.),delay+.24,48.)
			elif high_tide: crosscut(a,at,.55*side,delay+.21,24.)
	g.audio.cue("lock")
	repeats-=1
	if repeats: pursuit=.63

func cast(g,a):
	var p=a.p
	var at=a.target if a.minor else forecast(g,123.)
	var d=a.axis
	var v=d.orthogonal()
	var low=high_tide and not a.minor
	g.audio.cue("vector" if a.id in [SIR,KIT,RUL] else "shot")
	g.fx("nova",p,TINT[a.id],111,.38)
	match a.move:
		"追潮连锤":
			burst(a,at,.7,106.)
			for j in [-1,1]: fan(g,a,p,d.rotated(j*.49),5,.72,272.,-j*.35)
		"弦月协奏":
			crosscut(a,at,PI*.5,.66,32.)
			fan(g,a,p,d,9,1.88,356.,0.,true)
		"镜渊围猎":
			for j in [-1,1]:
				var q=(at+Vector2(382*j,148*j)).clamp(Vector2(28,95),Vector2(1412,736))
				if q.distance_to(at)<230.: q=Vector2(at.x,732. if at.y<405 else 78.)
				g.fx("nova",q,TINT[HAV],76.,.43)
				fan(g,a,q,q.direction_to(at),7,1.61,294.,.46*j,true)
		"锁潮刑架":
			for j in range(-1,2): lash(a,at+Vector2(204*j,0),PI*.5,.65+abs(j)*.16,1. if j==0 else -1.)
			fan(g,a,p,d,7,1.68,333.)
		"潮歌重奏":
			halo_wave(a,p,.56,d.angle()+.59)
			for j in 3: burst(a,at+Vector2.from_angle(age+j*TAU/3.)*176.,.70+.18*j,67.)
		"深渊合围":
			halo_wave(a,p,.68,d.angle())
			for j in [-1,1]:
				lash(a,at+Vector2(j*217,0),PI*.5,.87,-j)
				fan(g,a,p,d.rotated(j*.78),5,.67,329.,-.22*j)
		"七曜裁决":
			crosscut(a,at,0.,.86,40.)
			fan(g,a,p,d,7,2.29,312.,0.,true)
		"摇篮泡沫":
			for j in (2 if a.minor else 4):
				var b=at if j==0 and not a.minor else at+Vector2.from_angle(PI*.5*j+age)*156.
				burst(a,b,.77+.28*j)
		"珊瑚之锤":
			burst(a,at,.86,98.)
			if not a.minor:
				for side in [-1,1]: burst(a,at+Vector2(side*216,0),1.19,67.)
		"碎珠连星":
			for side in [-1,1]: fan(g,a,p,d.rotated(side*.45),10,1.93,254.,-.69*side)
		"回声剑阵":
			for j in range(-1 if a.minor else -2,2 if a.minor else 3):
				var q=at+Vector2(155*j,0)
				crosscut(a,q,1.197,.65+abs(j)*.18,20.)
		"离歌三叠":
			fan(g,a,p,d,11,2.,354.,0.,true)
			if not a.minor:
				for j in [-1,1]: strip(a,p+v*j*112,p+v*j*112+d*1410,1.,13.)
		"镜海双刃":
			for j in [-1,1]:
				var axis=Vector2(1,j*.66)
				strip(a,at-axis*380,at+axis*380,.89+.15*j)
			if not a.minor: fan(g,a,p,d,8,1.96,308.,.2)
		"深蓝漩涡":
			for j in [-1,1]: fan(g,a,p+v*j*81,d,12,TAU*11./12.,266.,j*.96)
			if not a.minor: fan(g,a,p,d,5,.86,378.)
		"缚海长鞭","八腕深渊":
			var count=8 if a.id==KALEIDO else 4
			var open=at.direction_to(Vector2(720,405)).angle()
			for j in range(1,count):
				if a.id==KALEIDO and j in [1,7]: continue
				var axis=Vector2.from_angle(open+TAU*j/count)
				tendril(a,at+axis*510,at+axis*67,.74+absf(j-count*.5)*.19,1. if j%2 else -1.)
			burst(a,at,1.13,89.)
			if a.id==KALEIDO: fan(g,a,p,d,5,1.17,354.)
		"深渊钉刺","裂海之牙":
			var n=5
			for j in n:
				if a.id==KALEIDO and j==(3 if at.x<720. else 1): continue
				var x=at.x+(j-n/2)*166.
				var start=Vector2(x,797 if j%2 else 14)
				tendril(a,start,Vector2(x,891-start.y),.68+.16*j,1. if j%2 else -1.)
			fan(g,a,p,d,7 if a.id==KALEIDO else 5,1.68,339.)
		"归墟","珠泪圣域":
			sound_pair(g,a)
		"潮汐绞索":
			halo_wave(a,p,.56,d.angle()+.60)
			for side in [-1,1]:
				var q=p+v*side*90.
				tendril(a,q,q+d*1320,.88+.24*side,side)
		"深渊潮眼":
			for j in 6:
				var axis=Vector2.from_angle(age+j*TAU/6.)
				var q=at+axis*302.
				fan(g,a,q,-axis,4,.85,201.,.46)
			burst(a,at,1.17,135.)
		"珠泪咏叹","极光剑雨":
			var n=8 if a.id==RUL else 6
			var gap=clampi(roundi((at.x-78.)/181.),1,6)
			for j in n:
				var x=at.x+(j-n/2)*148.+(at.y-418.)*158./698. if n==6 else 78.+j*181.
				if n==8 and j==gap: continue
				strip(a,Vector2(x+79,69),Vector2(x-79,767),.75+.125*j,33. if n==8 else 21.)
			var spread=9 if a.id==RUL else 13
			fan(g,a,p,d,spread if low else 9,2.14,292.,.24)
		"贝壳回音":
			halo_wave(a,p,.53,d.angle()-.57)
			fan(g,a,p,d,14,TAU*13./14.,276.,.58,true)
		"星屑瀑布":
			for j in 5:
				burst(a,at+Vector2(166*(j-2),125*sin(j*1.9)),.62+.21*j,70.)
		"圣剑降临":
			strip(a,Vector2(at.x,48),Vector2(at.x,770),.99,62.)
			for j in [-1,1]:
				var axis=Vector2(1.,j*.44)
				strip(a,at-axis*840.,at+axis*840.,1.27+j*.16,31.)
			fan(g,a,p,d,5,1.52,327.)
		"天穹折光":
			var q=p
			for j in 5:
				var end=at+Vector2.from_angle(age+j*TAU*.4)*304.
				strip(a,q,end,.69+.23*j,19.)
				q=end
			fan(g,a,p,d,9,2.24,307.,.48)
		"赤鳍斧":
			strip(a,p,p+d*1440.,.93,39.)
			fan(g,a,p,d,9,2.2,294.)
		"沸腾血珠":
			for j in (2 if a.minor else 4): burst(a,at+v*(j-1)*143.,.82+.34*j,56.)

func process_waves(g,dt):
	for w in waves:
		var first=w.wait>0.
		w.wait-=dt
		if w.wait>0: continue
		if w.kind=="swell":
			if first: g.audio.cue("vector")
			w.life-=dt
			repel(g,w,dt)
			continue
		if first:
			if w.has("lead"):
				if w.id==KALEIDO:
					for side in [-1,1]: fan(g,w,w.p,w.lead.rotated(side*1.24),5,1.13,289.,-.45*side)
				else: fan(g,w,w.p,-w.lead,10,4.56,268.,.18)
			if not g.cd("surf"):
				g.audio.cue("impact" if w.kind!="blade" else "cleave")
				g.timers.surf=.14
			if w.kind=="bubble":
				var axis=w.p.direction_to(w.q)
				if axis.is_zero_approx(): axis=Vector2.UP
				var n=7 if w.minor else [7,9,13][g.phase-1]
				fan(g,w,w.p,axis,n,TAU*(n-1.)/n,235.,.25)
				g.fx("nova",w.p,TINT[w.id],w.r*2.,.36)
		w.life-=dt
		var dist=g.pos.distance_to(w.p)
		match w.kind:
			"blade": dist=Geometry2D.get_closest_point_to_segment(g.pos,w.p,w.q).distance_to(g.pos)
			"ring":
				w.current=w.reach*(1.-w.life/w.span)
				if absf(w.q.angle_to(g.pos-w.p))<w.gap: continue
				dist=absf(dist-w.current)
			"whip":
				dist=INF
				for i in range(1,whip_count(w)):
					dist=minf(dist,g.pos.distance_to(Geometry2D.get_closest_point_to_segment(g.pos,w.path[i-1],w.path[i])))
		if not w.hit and dist<w.r:
			w.hit=true
			g.hurt(88. if w.minor else (235. if g.phase==3 else 189.),true,105.,null,w.p-g.pos)
	waves=waves.filter(func(w):return w.life>0.)

func whip_count(w):
	return 33 if w.wait>0 else clampi(2+int(31.*(w.span-w.life)/.19),2,33)
