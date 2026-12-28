extends "res://tests/campaign.gd"

# Use ordinary player actions with scripted controls and no immunity or health overrides.
# Headless runs verify the fights. Movie Maker records the same actions.
var movie=false
var frames=0

class SilverBot extends StoryPilot:
	func pause_flight(): pass
	func progress_path(): return "res://.godot/silver_bot.cfg"

func react():
	var point=g.pos+g.stick*36.
	for w in g.castle.spells:
		if w.wait>.13: continue
		if w.kind=="seal" and w.p.distance_to(point)<w.r+14.: return true
		if w.kind in ["path","cut"] and Geometry2D.get_closest_point_to_segment(point,w.p,w.q).distance_to(point)<w.r+16.: return true
	for m in g.mobs:
		if not m.has("furn"): continue
		if m.state=="drop" and absf(m.p.x-point.x)<48.: return true
		if m.state=="fire" and m.furn==g.Castle.STOVE and Geometry2D.get_closest_point_to_segment(point,m.p,m.p+m.axis*635.).distance_to(point)<38.: return true
	return imminent()

func advance():
	g._process(1./60.)
	frames+=1
	if movie and not frames%2:
		await RenderingServer.frame_post_draw

func resolve_frame():
	await advance()
	while g.screen=="fight" and g.hitstop>0.:
		await advance()

func results():
	print("End frame ",frames,"  ",g.screen,"  ",g.t)
	if movie:
		for i in 148: await advance()

func route_trial(index,form):
	g.block=false
	g.stick=Vector2.ZERO
	seed(112+index)
	g.easy_mode=index%2==0
	g.start_castle()
	var c=g.castle
	var times=[]
	var old=0
	var start=0.
	var sign_y=1.
	if form: equip(form)
	for frame in 14000:
		if c.room!=old or g.screen!="fight":
			print("Room ",old," end frame ",frames)
			times.append([snapped(g.t-start,.1),int(g.hp)])
			old=c.room
			start=g.t
		if g.screen!="fight": break
		if g.pos.y>622.: sign_y=-1.
		if g.pos.y<208.: sign_y=1.
		var target=g.closest_enemy(g.pos)
		if target and target.x>1410: target=null
		if target: g.cursor_at=target
		var move=Vector2(.46*cos(g.t*1.69),sign_y)
		if g.pos.x<188: move.x=.5
		if g.pos.x>630: move.x=-.5
		g.stick=move.normalized()
		if target and g.close_combat():
			g.stick=g.pos.direction_to(target) if target.distance_to(g.pos)>103 else move.normalized()*.36
		var danger=react()
		if danger and not g.cd("hurt") and not g.cd("inv") and g.energy>g.dash_price():
			g.evade(move.normalized())
		g.block=danger and not g.cd("inv") and not g.cd("hurt")
		if g.block and not g.guarding: key(KEY_E)
		if target and not g.block and not g.cd("attack"):
			g.attack(g.can_finish(),false)
		if form and target and frame%33==0 and g.energy>650. and not g.kit.mount_cd[g.kit.form]: key(KEY_4)
		await resolve_frame()
	print("form ",form," difficulty ","easy" if g.easy_mode else "hard"," weapon ",c.first," ",g.screen," furniture ",c.pieces," total ",roundi(g.t)," hp by room ",times)


func danger():
	var dt=.065
	var dest=g.pos+g.stick*dt*392.
	for s in g.shots:
		if not s.hostile: continue
		var v=s.v-g.stick*392.
		if g.pos.distance_to(Geometry2D.get_closest_point_to_segment(g.pos,s.p,s.p+dt*v))<s.get("radius",12.)+10.: return true
	for a in [g.sea.main,g.sea.escort]:
		if not a or not a.dash: continue
		if a.state=="dash" or (a.state=="tell" and a.left<.078):
			if Geometry2D.get_closest_point_to_segment(dest,a.p,a.target).distance_to(dest)<63.: return true
	for w in g.sea.waves:
		if w.wait>dt: continue
		match w.kind:
			"bubble":
				if dest.distance_to(w.p)<w.r+12.: return true
			"blade":
				if Geometry2D.get_closest_point_to_segment(dest,w.p,w.q).distance_to(dest)<w.r+12.: return true
			"ring":
				if absf(w.q.angle_to(dest-w.p))>w.gap-.04 and absf(dest.distance_to(w.p)-w.current)<w.r+61.: return true
			"whip":
				for i in range(1,w.path.size()):
					if Geometry2D.get_closest_point_to_segment(dest,w.path[i-1],w.path[i]).distance_to(dest)<w.r+9.: return true
	return false

func attempt(id,n):
	g.block=false
	g.stick=Vector2.ZERO
	seed(718+n)
	g.start_pearl(id)
	g.easy_mode=false
	equip(2 if id==6 else 1)
	if id==6 and not g.close_combat(): key(KEY_X)
	var upward=-1.
	var lost=0.
	var dash=0
	var parries=0
	for i in 9200:
		if g.screen!="fight": break
		var target=g.sea.escort.p if g.sea.escort else g.boss
		g.cursor_at=target
		var gap=g.pos.distance_to(target)
		if g.pos.y<204.: upward=1.
		if g.pos.y>601.: upward=-1.
		var side=signf(target.x-g.pos.x)*signf(gap-451.)
		g.stick=Vector2(side,upward).normalized()
		if id==6:
			g.stick=g.pos.direction_to(target) if gap>93. else Vector2.ZERO
		var act=not g.cd("inv") and danger()
		if act and g.dash_price()<=g.energy:
			var d=Vector2(side*.5,upward).normalized()
			if id==6 and gap>190.: d=g.pos.direction_to(target)
			g.evade(d)
			dash+=1
		var defend_now=act and not g.cd("inv")
		if defend_now and not g.block:
			key(KEY_E)
			parries+=1
		g.block=defend_now
		if not g.cd("attack") and not g.block: g.attack(g.can_finish(),false)
		if not g.kit.mount_cd[g.kit.form] and g.energy>=880. and not g.block and i>90: key(KEY_4)
		var hp=g.hp
		await resolve_frame()
		lost+=maxf(0.,hp-g.hp)
	print("id=",id," trial=",n," ",g.screen," time=",roundi(g.t)," lost=",lost," parries=",parries," dodges=",dash," summons=",g.sea.summons)
	return not lost and g.screen=="win"


func run():
	movie=OS.has_feature("movie") or "--record" in OS.get_cmdline_user_args()
	g.free()
	g=SilverBot.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=not movie
	g.audio.music_off=false
	g.show_intros=false
	g.checkpoint=12
	if not "--sea" in OS.get_cmdline_user_args():
		await route_trial(5,2)
		check(g.screen=="win" and not g.revived and g.castle.defeated==6,"hard castle route")
		await results()
	if not "--castle" in OS.get_cmdline_user_args():
		for id in [6,7]:
			print("Sea ",id," start frame ",frames)
			var flawless=await attempt(id,2 if id==6 else 0)
			check(flawless,"flawless final form "+str(id))
			await results()
	g.free()
	print("SECRET REEL ",checks," failures ",failures)
	quit(int(failures>0))
