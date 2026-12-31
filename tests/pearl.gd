extends "res://tests/campaign.gd"

class PearlPilot extends StoryPilot:
	func progress_path(): return "res://.godot/pearl_test.cfg"

func restart():
	g.free()
	g=PearlPilot.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false

func codes():
	g.secrets=0
	g.prepare()
	g.screen="raid"
	for i in [8,9]:
		g.show_stage(i)
		check(g.screen=="raid","locked challenge")
	g.start_lab(7)
	check(not g.lab,"locked training")
	for code in ["Tearlaments","tEar","crYMe"]:
		g.prepare()
		g.twins.loaded=true
		g.twins.open()
		g.twins.show_page("secret")
		var entry=g.twins.gate
		entry.field.text=code+"x"
		entry.submit()
		check(g.screen=="twins","no loose match")
		entry.field.text=code
		entry.submit()
		check(g.screen=="fight" and g.sea and g.secrets==2 and not entry.field.visible,"accept "+code)
		step(1)
		check(g.t>0. and g.sea.age>0., "immediate control")
		check(g.audio.channels[0].stream==g.audio.PEARL_SCORE[0],"pearl music")
	restart()
	check(g.secrets==2,"save across restart")
	g.open_malice()
	restart()
	check(g.secrets==3,"both unlocks")
	g.screen="raid"
	g.show_stage(8)
	check(g.court and not g.sea,"malice raid")
	g.prepare()
	check(g.audio.channels[0].stream==g.audio.SCORE[0],"restore music")

func route():
	var branches={}
	var orders={}
	for i in 12:
		g.easy_mode=i%2==0
		g.prepare()
		g.screen="raid"
		g.show_stage(9)
		var ocean=g.sea
		var ids=[]
		for j in 3:
			var id=ocean.main.id
			check(id<3 and not ids.has(id),"three unique elites")
			ids.append(id)
			check(g.cd("inv")>0. and ocean.main.left>0., "safe handoff")
			g.strike(1e6,0,true)
			step(1)
		orders[str(ids)]=1
		var first=ocean.main.id
		check(first in [3,4] and ocean.defeated==3 and g.phase==2 and g.cd("inv")>0,"arrival")
		check(g.boss_hp==[54900.,53700.][first-3],"first boss health")
		branches[first]=1
		g.strike(1e6,0,true)
		step(1)
		check(g.boss_hp==[67000.,65100.][first-3],"awakened boss health")
		check(ocean.main.id==first+3 and g.phase==3 and g.boss_hp==ocean.maximum,"transform even on lethal blow")
		g.strike(1e6,0,true)
		step(1)
		check(g.screen=="win","win")
	check(branches.size()==2 and orders.size()>1,"seeded random route variations")
	g.finale=0
	key(KEY_ENTER)
	check(g.sea and g.sea.index==0 and g.phase==1,"retry")
	g.hp=0
	step(1)
	check(g.screen=="lose","lose")
	key(KEY_ESCAPE)
	check(g.screen=="ready" and not g.sea,"leave")

func opponents():
	for kind in range(5,15):
		g.start_lab(kind)
		check(g.lab and g.lab_kind()==kind,"lab %d"%kind)
		g.console_open=false
		step(30)
		key(KEY_R)
		check(g.lab_kind()==kind and g.screen=="fight","reset training")
	for easy in [true,false]:
		for id in 8:
			g.easy_mode=easy
			g.start_pearl(id)
			g.timers.inv=999.
			var ocean=g.sea
			for src in ["gun","melee"]:
				var hp=g.boss_hp
				g.strike(100.,0,true,null,false,src)
				var loss=hp-g.boss_hp
				check(loss>0,"damage on "+src)
				if id in [3,4,6,7]:
					var resist=(id in [3,6])==(src=="gun")
					var expected=116.*(1.2 if easy else 1.)*(.7 if resist else 1.)
					check(absf(loss-expected)<.01,"resistance %d %s %s"%[id,src,loss])
			g._process(.01)
			check(g.audio.music_stage==g.phase and g.audio.channels[g.phase-1].stream==g.audio.PEARL_SCORE[g.phase-1],"correct stage music")
			var seen={}
			# The awakened deck alternates with the escort. Allow a complete
			# cycle with both swimmers present, including the guaranteed ebb.
			for i in (3900 if g.phase==3 else 1500):
				step(1)
				if ocean.main.state=="tell": seen[ocean.main.move]=true
			check(seen.size()==ocean.DECK[id].size(),"complete deck "+str(id))
			if g.phase>1:
				check(ocean.escort and ocean.escort.minor,"has support")
				var ids=[]
				for n in 3:
					var unit=ocean.escort
					ids.append(unit.id)
					check(unit.max_hp<ocean.MAXIMUM[unit.id]*.5,"weakened support")
					g.hit_unit(unit,1e6)
					step(1)
					check(not ocean.escort and not g.mobs,"cleanup support")
					ocean.assist(g)
				ids.sort()
				check(ids==([5,5,5] if id in [3,6] else [0,1,2]),"branch-specific summons")

func run():
	seed(423)
	restart()
	codes()
	route()
	opponents()
	g.free()
	print("PEARL ",checks," failures ",failures)
	quit(int(failures>0))
