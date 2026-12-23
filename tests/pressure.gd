extends "res://tests/campaign.gd"

func duel(id):
	g.start_route(id,"duel")
	g.gate_time=0.

func escorts():
	for id in [0,4,5,6]:
		duel(id)
		var cap={0:3,4:4,5:4,6:5}[id]
		var initial=g.mobs.size()
		g.timers.inv=45.
		step(116 if id==6 else 156)
		check(g.arrivals.size()>=2 and g.mobs.size()==initial,"staggered warning "+str(id))
		step(73)
		check(g.mobs.size()>=initial+2 and g.reinforcement_wave==1,"escorts in play "+str(id))
		step(1600)
		check(g.mobs.size()<=initial+cap and g.reinforcement_wave>=2,"wave budget "+str(id))
		for m in g.mobs:
			if not m.get("module",false) and not m.get("wing",false): g.hit_unit(m,1e5)
		step(1)
		check(g.mobs.size()==initial,"retire escorts only "+str(id))
		g.reinforcement_in=0.
		step(62)
		check(g.mobs.size()>initial,"escort respawn "+str(id))

func frenzy():
	duel(5)
	g.hit_unit(g.partner,g.WING_HP*.5-1.)
	check(not g.partner.fury and not g.pilot.fury,"no early fury")
	g.hit_unit(g.partner,1.)
	check(g.partner.fury and not g.pilot.fury,"wing fury at half")
	g.strike(g.ACE_HP[5]*.5,0,true)
	check(g.pilot.fury and g.partner.fury,"separate half HP thresholds")
	g.next_move(g.pilot)
	g.next_move(g.partner)
	check(g.pilot.move=="森罗" and g.pilot.next=="折光","mine to prism chain")
	check(g.partner.move=="断月" and g.partner.next=="回锋","crossing return slash")
	g.strike(1e6,0,true)
	g.finish_battle()
	check(g.pilot.id==3 and g.pilot.fury and not g.partner,"promotion keeps rage")
	duel(5)
	g.strike(g.ACE_HP[5]*.5,0,true)
	check(g.pilot.fury and not g.partner.fury,"primary triggers first")
	g.hit_unit(g.partner,1e6)
	g.finish_battle()
	check(g.pilot.id==4 and g.pilot.fury,"surviving Camellia keeps fury")
	g.set_action(g.pilot,"recover",1.)
	step(53)
	check(g.pilot.state=="idle","faster recovery")
	duel(5)
	g.partner.hp=g.WING_HP*.5+1
	g.ignite_enemy(g.partner)
	step(26)
	check(g.partner.fury,"damage over time can trigger fury")

func barrier():
	duel(6)
	for phase in [1,2,3]:
		var hp=g.boss_hp
		var count=phase+1
		check(g.phase==phase and g.core_seals.size()==count,"shield count "+str(phase))
		g.timers.inv=20.
		step(49)
		g.strike(1e6,20000,true)
		g.strike(1e6,20000,false,null,false,"burn",2)
		g.apply_stagger(g.BREAK_LIMIT)
		check(g.boss_hp==hp and not g.cd("broken") and g.vulnerable_hp()==0.,"no damage or stagger on protected core")
		var node=g.core_seals[0]
		var at=node.p
		g.projectile("shark",at,Vector2.RIGHT,100,true)
		g.update_shots(.016)
		check(not node.ally and node.hp<node.max_hp and node.stun>0,"shield node resists capture")
		var before=node.hp
		g.projectile("bolt",at,Vector2.RIGHT,100)
		g.update_shots(.016)
		check(node.hp<before and g.boss_hp==hp,"projectile hits detached node")
		for j in count-1: g.hit_unit(g.core_seals[j],1e6)
		step(1)
		g.strike(1e6,0,true)
		check(g.core_seals.size()==1 and g.boss_hp==hp,"last seal required")
		g.hit_unit(g.core_seals[0],1e6)
		step(1)
		check(not g.core_seals and g.breach>1.5 and not g.hazards and g.boss_targetable(),"breach cancels salvo")
		g.strike(500,0,true)
		check(g.boss_hp<hp,"exposed core takes damage")
		if phase<3:
			g.strike(1e6,0,true)
			step(1)
			check(g.gate_time>0. and g.phase==phase+1,"new phase rebuilds shield once")
			g.gate_time=0.
	duel(6)
	step(45)
	g.pos=Vector2(1390,410)
	var node=g.core_seals.front()
	node.p=Vector2(876,397)
	g.projectile("bolt",g.boss,Vector2.LEFT*1200,200)
	for j in 15: g.update_shots(.016)
	check(node.hp<node.max_hp and g.boss_hp==g.ACE_HP[6],"shot passes through shield toward far node")
	duel(0)
	check(g.boss_targetable() and not g.core_seals and not g.arrivals,"new fight resets seals and arrivals")

func movement():
	duel(2)
	var start=g.boss
	step(44)
	check(start.distance_to(g.boss)>325 and g.boss.x<905,"HAMP boost out of idle")
	var lock=g.boss
	g.timers.windup=1.
	step(23)
	check(g.boss==lock,"HAMP holds charging position")
	duel(6)
	var hp=g.hp
	g.pilot.bag=["贯星"]
	g.pilot.left=0.
	g.pos=Vector2(586,395)
	step(47)
	check(g.hp==hp and g.pilot.state=="wind","bullrush preview is safe")
	step(27)
	check(g.hp<hp and g.boss.x<420.,"swept bullrush contact")
	g.timers.inv=10.
	var here=g.boss
	step(61)
	check(g.boss.distance_to(here)>320.,"engine changes side after charge")
	var last=""
	var prior=""
	for i in 40:
		var move=g.select_salvo(g.pilot)
		if move in [last,prior]:
			check(false,"repeated Spectra attack")
			break
		prior=last
		last=move
		g.pilot.last=prior
		g.pilot.move=last
	check(last!="","weighted move selection")

func run():
	seed(441)
	fresh()
	escorts()
	frenzy()
	barrier()
	movement()
	g.free()
	print("PRESSURE ",checks," failures ",failures)
	quit(int(failures>0))
