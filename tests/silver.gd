extends "res://tests/campaign.gd"

class CastlePilot extends StoryPilot:
	func progress_path(): return "res://.godot/silver_test.cfg"

func fresh_castle():
	g.free()
	g=CastlePilot.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false

func codes():
	g.secrets=3
	g.prepare()
	g.screen="raid"
	g.show_stage(10)
	check(g.screen=="raid","lock raid")
	g.start_lab(15)
	check(not g.lab,"lock practice")
	for code in ["Labrynth","SilVeR CasTle","silver"]:
		g.prepare()
		g.twins.loaded=true
		g.twins.open()
		g.twins.show_page("secret")
		var field=g.twins.gate.field
		field.text=code+"x"
		g.twins.gate.submit()
		check(g.screen=="twins","bad code rejected")
		field.text=" "+code+" "
		g.twins.gate.submit()
		check(g.castle and not field.visible and g.screen=="fight" and g.secrets==7,"enter "+code)
	fresh_castle()
	check(g.secrets==7,"persist unlocks")
	g.screen="raid"
	key(KEY_UP)
	check(g.focus_stage==10,"keyboard wraps")
	key(KEY_ENTER)
	check(g.castle and g.castle.road,"raid")
	g.prepare()
	check(not g.castle and g.audio.channels[0].stream==g.audio.SCORE[0],"return")

func route():
	var seen={}
	for i in 6:
		g.easy_mode=i%2==0
		g.start_castle()
		g.timers.inv=999.
		var c=g.castle
		var first=c.first
		seen[first]=true
		for j in 7:
			check(c.room==j,"room "+str(j))
			g._process(.015)
			check(g.audio.music_stage==g.phase and g.audio.channels[g.phase-1].stream==g.audio.CASTLE_SCORE[g.phase-1],"music "+str(j))
			if j in [0,3]:
				var distance=c.distance
				var units={}
				var traps={}
				while c.road and g.screen=="fight" and g.t<160:
					step(5)
					for m in g.mobs: units[m.furn]=true
					for w in c.spells: traps[w.kind]=true
				check(units.size()==3 and traps.size()>=3 and c.distance-distance>2000.,"moving gallery with variety")
				continue
			step(99)
			check(g.boss_targetable(),"arrival finished")
			if j==2: check(c.main.id==first,"selected weapon")
			if j==6: check(c.main.id in [c.AXE,c.RAPIER] and c.main.id!=first,"weapon swap")
			if j==5:
				var other=c.sister
				check(c.main.id==c.PINK and other.id==c.MINT,"both maids")
				if i%3==0:
					g.hit_unit(other,1e6)
					step(1)
					check(not c.sister and c.main.id==c.PINK and c.room==5,"mint down")
				elif i%3==1:
					g.hit_unit(other,540.)
					var hp=other.hp
					g.strike(1e6,0,true)
					step(1)
					check(not c.sister and c.main.id==c.MINT and c.room==5 and g.boss_hp==hp,"pink down")
				else: g.hit_unit(other,1e6)
			g.strike(1e6,0,true)
			step(1)
		check(g.screen=="win" and c.defeated==6,"full completion")
		key(KEY_ENTER)
		key(KEY_ENTER)
		check(g.screen=="fight" and g.castle.road,"restart")
		g.hp=0
		step(1)
		check(g.screen=="lose","loss in corridor")
		key(KEY_ESCAPE)
		check(g.screen=="ready" and not g.castle,"return to lobby")
	check(seen.size()==2,"both starts")

func practice():
	for n in range(15,23):
		g.start_lab(n)
		g.console_open=false
		check(g.lab and g.lab_kind()==n,"lab "+str(n))
		g.timers.inv=999.
		var c=g.castle
		var moves={}
		var capped=true
		for i in (2700 if n>=21 else 1800):
			step(1)
			if c.main and c.main.state=="tell": moves[c.main.move]=true
			if c.sister:
				if c.sister.state=="tell": moves[c.sister.move]=true
				if c.main.state in ["tell","dash","fall"] and c.sister.state in ["tell","dash","fall"]: capped=false
		if n>=21:
			check(c.main.id==n-20 and moves.has(c.ROYAL[c.main.id]),"royal opener and matching weapon")
			moves.erase(c.ROYAL[c.main.id])
		if c.main: check(moves.size()==(c.MOVES[c.PINK].size()+c.MOVES[c.MINT].size() if c.sister else c.MOVES[c.main.id].size()),"attacks "+str(n)+" "+str(moves))
		check(capped,"alternating")
		key(KEY_R)
		check(g.lab_kind()==n,"lab reset")
		g.console_open=false

func furniture():
	g.start_castle()
	var c=g.castle
	c.next_enemy=100.
	c.next_trap=100.
	g.timers.inv=0.
	var m=c.summon(g,c.LAMP)
	step(125)
	check(g.hp<1500. and not g.mobs,"drop connects, lamp leaves")
	m=c.summon(g,c.LAMP)
	g.pos.x+=335.
	step(182)
	check(m.state=="watch" and m.used==0 and absf(g.pos.x-m.p.x)<4.,"lamp returns")
	step(58)
	check(m.used==1 and g.shots.any(func(s):return s.silver=="wisp"),"ghost candles")
	g.mobs.clear()
	g.shots.clear()
	g.timers.inv=999.
	m=c.summon(g,c.STOVE)
	step(153)
	check(m.state=="fire" and c.flame_length(m)>550.,"fire stream")
	step(32)
	check(m.state=="fire","fire persists")
	g.mobs.clear()
	m=c.summon(g,c.CLOCK)
	step(123)
	check(g.shots.any(func(s):return s.silver=="bird"),"cuckoo launched")

func danger_levels():
	var records=[]
	for easy in [true,false]:
		g.easy_mode=easy
		seed(1025)
		g.start_castle()
		g.timers.inv=999.
		step(1800)
		records.append(Vector2i(g.castle.wave,g.castle.trap_index))
	check(records[1].x>records[0].x and records[1].y>records[0].y,"denser hard corridor")
	for id in [1,2]:
		g.start_castle()
		var c=g.castle
		c.route[6]=id
		c.enter_room(g,6)
		g.timers.inv=999.
		var peak=-1
		var mirror=false
		var count=0
		for i in 245:
			step(1)
			if c.main.rounds>1: break
			if c.main.state=="tell":
				check(c.main.move==c.ROYAL[id],"weapon specific final attack")
				peak=maxi(peak,c.main.step)
			if c.spells.any(func(w):return w.kind=="mirror"): mirror=true
			if c.main.state=="fall": count+=1
		check(peak==(1 if id==1 else 3),"full sequence")
		check(count>=38 if id==1 else mirror,"second impact or echo")
		c.clear_cast(id)
		c.cast_tell(g,c.main)
		var point=c.main.p
		c.interrupt()
		check(c.main.to==point and not c.spells.any(func(w):return w.owner==id),"no slide or lingering warning after interrupt")

func mechanisms():
	g.easy_mode=false
	g.start_castle()
	var c=g.castle
	g.pos=Vector2(590.,403.)
	for cycle in 4:
		var seen={}
		for i in 8: seen[c.draw_device()]=true
		check(seen.size()==8,"all devices in each rotation")
	for id in 8:
		g.shots.clear()
		c.spells.clear()
		c.corridor(g,1065.,id)
		var w=c.spells[0]
		check(w.kind==c.DEVICES[id] and w.wait>.85,"warn before "+str(id))
		g.hp=g.MAX_HP
		g.timers.clear()
		for j in 160:
			if w.kind=="dial": g.pos=w.p+c.hand_axis(w,0.)*176.
			if w.kind=="pendulum": g.pos=c.pendulum_point(w,.5)
			c.traps_step(g,1./60.)
			if j==48: check(not g.shots and g.hp==g.MAX_HP,"harmless preview")
		if w.kind in ["dial","pendulum"]: check(w.hit and g.hp<g.MAX_HP,"moving contact")
		if w.kind=="shutter":
			check(g.shots.size()>=18 and g.shots[0].v.x*g.shots.back().v.x<0.,"two staggered gates")
			for point in c.gate_ports(w): check(absf(point.y-w.p.y)>79.,"visible gate gap")
		if w.kind=="salvo": check(g.shots.size()==35,"rotating five volley battery")
		if w.kind!="dial": check(g.shots,"trap ammunition")
	c.spells.clear()
	c.clock_hand(-1,g.pos,0.,.96,Color.WHITE,356.,2.67)
	g.hp=g.MAX_HP
	g.timers.clear()
	for j in 180: c.traps_step(g,1./60.)
	check(g.hp==g.MAX_HP,"clock hub safe")
	for id in 6:
		for move in c.SIGNATURES[id]:
			g.shots.clear()
			c.spells.clear()
			var a=c.fighter(id,Vector2(1088,331))
			a.deck=[move]
			c.cast_tell(g,a)
			check(a.move==move and c.spells.size()>=2,"warn complete pattern "+move)
			for j in 180: c.traps_step(g,1./60.)
			check(g.shots.size()>=10 and not c.spells,"complete and expire "+move)
	for id in [c.STATUE,c.RAPIER,c.PINK]:
		var a=c.fighter(id,Vector2(1078,415))
		a.deck=[{0:"石翼冲城",2:"穿花双突",4:"恶作剧冲锋"}[id]]
		c.cast_tell(g,a)
		check(a.span<=.49 and a.to!=a.p,"fast telegraphed dash")
		var aim=a.to
		g.pos+=Vector2(87,31)
		c.actor_step(g,a,.2)
		check(a.to==aim,"dash stays locked")

func run():
	seed(9377)
	fresh_castle()
	codes()
	route()
	g.easy_mode=false
	practice()
	furniture()
	danger_levels()
	mechanisms()
	g.free()
	print("SILVER ",checks," failures ",failures)
	quit(int(failures>0))
