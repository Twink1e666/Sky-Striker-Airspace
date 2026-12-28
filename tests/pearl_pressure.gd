extends "res://tests/pearl.gd"

const DUELS=[0,1,2,3,4,6,7]

func corners():
	g.start_pearl(1)
	var ocean=g.sea
	var a=ocean.main
	for x in [43.,1389.]:
		for y in [125.,709.]:
			g.pos=Vector2(x,y)
			a.p=Vector2(715.,405.)
			ocean.lock_dash(g,a,.68)
			var hit=Geometry2D.get_closest_point_to_segment(g.pos,a.from,a.target)
			check(hit.distance_to(g.pos)<.01,"dash reaches "+str(g.pos))
			var fixed=a.target
			g.pos=Vector2(720,190)
			ocean.advance(g,a,.25)
			check(fixed==a.target,"no steering after dash tell")
	g.style_drift=Vector2.DOWN
	check(ocean.forecast(g,124.).y>g.pos.y,"anticipate movement")
	ocean.halo_wave(a,Vector2(1140,355),.1,0.)
	var w=ocean.waves.back()
	g.pos=Vector2(69,355)
	g.timers.inv=0.
	for i in 240:
		ocean.process_waves(g,1./60.)
	check(w.hit and g.hp<g.MAX_HP,"wave reaches the far wall")
	g.hp=g.MAX_HP
	g.timers.hurt=0.
	ocean.halo_wave(a,Vector2(1140,355),.1,PI)
	for i in 240:
		ocean.process_waves(g,1./60.)
	check(g.hp==g.MAX_HP,"visible opening remains safe")

func echoes():
	for id in DUELS:
		g.start_pearl(id)
		var ocean=g.sea
		var a=ocean.main
		g.timers.inv=999.
		g.boss_hp=ocean.maximum*.5
		step(1)
		check(not ocean.high_tide,"calm at half life")
		g.boss_hp-=1.
		step(1)
		check(ocean.high_tide and a.deck.back()==ocean.DECK[id].back(),"half-life special "+str(id))
		step(ceili(a.birth*60.)+81)
		if g.phase==3:
			check(ocean.signature and not ocean.repeats and not ocean.pursuit and g.laser_charging(),"one awakened pattern "+str(id))
		else: check(ocean.signature and ocean.repeats==2 and g.laser_charging(),"double pursuit "+str(id))
		g.pos=Vector2(654,365)
		step(30)
		if g.phase==3: check(not ocean.repeats and not ocean.pursuit,"no extra crosscut")
		else: check(ocean.repeats==1 and ocean.pursuit>0.,"follow-up armed")
		var w=ocean.waves.back()
		var p=w.p
		var q=w.q
		g.pos=Vector2(113,198)
		step(6)
		check(w.p==p and w.q==q,"telegraph stays fixed")
		g.apply_stagger(g.BREAK_LIMIT)
		check(g.cd("broken")>0. and not ocean.pursuit and not ocean.waves,"break cancels follow-ups")
		step(46)
		check(not ocean.waves and not ocean.repeats,"no delayed hits while broken")
		ocean.deploy(g,id)
		check(not ocean.high_tide and not ocean.pursuit and not ocean.volleys,"clean handoff")

func handoffs():
	for id in [0,1,2,3,4]:
		g.start_pearl(id)
		var ocean=g.sea
		var first=ocean.main
		var start=g.pos
		g.stick=Vector2.UP
		step(12)
		g.stick=Vector2.ZERO
		check(g.pos.y<start.y and g.t>0.,"player can move during appearance")
		check(first.born<first.birth and g.boss==first.p,"pearl tracks the hit centre")
		var hp=g.boss_hp
		g.strike(100.,0,true)
		check(g.boss_hp<hp,"active target while emerging")
		step(51)
		check(first.born==first.birth and not first.move and not ocean.waves,"forms before attacking")
		if id>2:
			ocean.assist(g)
			var small=ocean.escort
			step(24)
			check(small.born<small.birth and not small.move,"summon wait")
			step(24)
			check(small.born==small.birth and small.birth<first.birth,"shorter escort entrance")
			g.hit_unit(small,1e6)
			step(1)
			check(ocean.departed.size()==1 and not g.mobs and not ocean.escort,"exit is visual only")
		var id_next=id+3 if id>2 else id+1
		ocean.deploy(g,id_next)
		check(ocean.departed[0].who==first and ocean.main.source==first.p,"link the two swimmers")
		step(31)
		check(ocean.departed and ocean.main.born<ocean.main.birth,"overlapping handoff")
		step(70)
		check(not ocean.departed and ocean.main.born==ocean.main.birth,"no lingering exit")
		check(ocean.main.move=="" and not g.shots and not ocean.waves,"grace before the first tell")

func pressure():
	# Measure actual hits, including normal post-hit invulnerability. Top
	# up HP so the whole observation window uses the same combat state.
	for easy in [true,false]:
		g.easy_mode=easy
		for id in DUELS:
			seed(3341+id*17)
			g.start_pearl(id)
			g.pos=Vector2(51,690)
			var hits=0
			var actions=0
			var ocean=g.sea
			for i in (1800 if g.phase==3 else 720):
				var before=ocean.main.state
				step(1)
				if before!="tell" and ocean.main.state=="tell": actions+=1
				if g.hp<g.MAX_HP:
					hits+=1
					g.hp=g.MAX_HP
			var label="%s easy=%s"%[ocean.NAMES[id],easy]
			check(hits>=3,"pressure at bottom left "+label)
			check(actions>=4,"action rate "+label)
			if g.phase>1:
				check(ocean.escort and ocean.escort.move!="","active escort "+label)
				check(ocean.escort.max_hp<ocean.MAXIMUM[ocean.escort.id]*.4,"summon weaker than lead")
				if ocean.escort.id!=5:
					check(ocean.escort.move!=ocean.DECK[ocean.escort.id].back(),"no elite combo from summon")

func counter_windows():
	for id in [6,7]:
		g.start_pearl(id)
		g.timers.inv=999.
		var sea=g.sea
		g.boss_hp=.3*sea.maximum
		var windows=0
		var clear=true
		var last=0.
		var shared=false
		for i in 2100:
			step(1)
			if sea.ebb>0.:
				if not last and not sea.escort_last:
					windows+=1
					clear=clear and sea.ebb>=.89
				clear=clear and not sea.waves and not g.shots and not sea.pursuit and sea.main.state=="swim"
				if sea.escort:
					shared=true
					clear=clear and sea.escort.state=="swim"
			if sea.waves.any(func(w):return w.minor) and sea.waves.any(func(w):return not w.minor): clear=false
			last=sea.ebb
		check(clear and shared and windows>=4,"counter windows even with escort "+str(id))
		sea.deploy(g,id)
		check(not sea.ebb and sea.linger<0.,"ebb resets")
		sea.main.move="归墟" if id==6 else "珠泪圣域"
		sea.cast(g,sea.main)
		var rings=sea.waves.filter(func(w):return w.kind=="ring")
		check(rings.size()==2 and absf(rings[0].q.angle_to(rings[1].q))<rings[0].gap+rings[1].gap,"overlap of both safe openings")

func close_water():
	for id in [6,7]:
		g.start_pearl(id)
		var sea=g.sea
		for p in [Vector2(700,401),Vector2(53,130),Vector2(1387,700),Vector2(716,128)]:
			for hz in [30,60,120]:
				sea.waves.clear()
				g.shots.clear()
				g.timers.clear()
				g.hp=g.MAX_HP
				g.pos=p if p.x==700. else p-Vector2(0,3)
				sea.main.p=p
				sea.main.move="归墟" if id==6 else "珠泪圣域"
				sea.cast(g,sea.main)
				var pulses=sea.waves.filter(func(w):return w.kind=="swell")
				check(pulses.size()==2 and not g.shots,"sound before bullets")
				var safe=true
				for i in hz:
					g.timers.inv=maxf(0.,g.cd("inv")-1./hz)
					var last=g.pos
					sea.process_waves(g,1./hz)
					if g.pos!=last:
						if not g.cd("inv") or g.pos.distance_to(last)>49.: safe=false
						g.hurt(500.)
					if g.shots or g.hp<g.MAX_HP: safe=false
				check(safe and pulses[0].push and pulses[1].push and g.pos.distance_to(p)>303.,"two smooth protected pushes")
				check(g.pos==g.pos.clamp(sea.EDGE_MIN,sea.EDGE_MAX) and sea.waves[0].wait>.39,"space and time to react")
				g.timers.inv=0.
				for i in hz*4: sea.process_waves(g,1./hz)
				check(g.hp==g.MAX_HP and g.shots,"common ring opening aligned")
		sea.waves.clear()
		g.pos=Vector2(98,305)
		sea.main.p=Vector2(900,305)
		sea.cast(g,sea.main)
		for i in 60: sea.process_waves(g,1./60.)
		check(g.pos==Vector2(98,305) and not g.cd("inv"),"distant pilots retain control")
		sea.interrupt()
		check(not sea.waves,"interrupt cancels delayed attack")

func run():
	seed(2041)
	restart()
	g.easy_mode=false
	corners()
	echoes()
	handoffs()
	counter_windows()
	close_water()
	pressure()
	g.free()
	print("PEARL PRESSURE ",checks," failures ",failures)
	quit(int(failures>0))
