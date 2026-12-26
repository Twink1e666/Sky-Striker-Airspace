extends RefCounted
# Support persists through a stage, even while Raye is flying.
const NAMES={0:"露世",2:"泽克"}
const HUES={0:"ff759e",2:"ff4ab2"}
const MOUNTS={0:"蜂群护盾",2:"禁限解放"}
const RECALL=60.
const ZEKE_START_CD=15.
var called=false
var cooldown=0.
var mounts={0:0.,2:0.}
var links=1
var entry=0.
var entry_axis=Vector2.RIGHT
var launch=0.
var barrier=0.
var sealed=[]
var ward=false
var ward_time=0.
var extra=0
var cursor=0
var fusion=0.
var disabled=0.
var linked=0.
var hub=Vector2.ZERO
var barrel=Vector2.RIGHT
var dash_attack={}
var flash=[0.,0.,0.]
var bees=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]

func enter(g,zeke):
	leave()
	entry=.52
	entry_axis=g.aim()
	if zeke:
		links-=1
		mounts[2]=maxf(mounts[2],ZEKE_START_CD)
	else:
		called=true
		cooldown=RECALL
		links+=1
	bees.fill(g.pos)

func tick(dt):
	cooldown=maxf(0.,cooldown-dt)
	for f in mounts: mounts[f]=maxf(0.,mounts[f]-dt)
	entry=maxf(0.,entry-dt)
	launch=maxf(0.,launch-dt)
	if linked>0:
		linked=maxf(0.,linked-dt)
	else:
		disabled=maxf(0.,disabled-dt)
	barrier=maxf(0.,barrier-300.*dt)

# A launched drone order survives changing the pilot. Upgrade effects do not.
func flight_order():
	return fusion>0 or disabled>=9.54

func leave():
	sealed.clear()
	flash.fill(0.)
	launch=0.
	entry=0.
	ward=false
	ward_time=0.
	extra=0
	dash_attack={}

func mount(g):
	var f=g.kit.form
	if mounts[f]>0: return
	if f==0:
		barrier=1500.
		mounts[f]=50.
		g.say("蜂群护盾  ·  1500 / 5 秒")
	else:
		if sealed.size()==3: return
		var free=[0,1,2]
		for i in sealed: free.erase(i)
		sealed.append(free.pick_random())
		if sealed.back()==g.anchor_slot: g.timers.tether=0.
		mounts[f]=45.
		ward=sealed.size()==3
		if ward:
			fusion=3.
			hub=g.pos-g.aim()*97.
			g.audio.cue("lock")
		g.say("封锁 %d  /  "%(sealed.back()+1)+["同步增幅","三段闪避","歼星炮蓄能"][sealed.size()-1])
	launch=.45
	g.summary.mounts+=1
	g.audio.cue("chain")
	g.fx("nova",g.pos,Color(HUES[f]),150,.45)

func absorb(g,dmg):
	if barrier>0:
		var spent=minf(barrier,dmg)
		barrier-=spent
		dmg-=spent
	if ward and dmg>0:
		ward=false
		ward_time=20.
		g.fx("nova",g.pos,Color(HUES[2]),124,.36)
		g.audio.cue("parry")
		dmg=0.
	if dmg<=0:
		g.last_loss=0.
		g.timers.inv=maxf(.23,g.cd("inv"))
	return dmg

func boost():
	return 1.55 if sealed else 1.

func beam(g,i,at,amount):
	flash[i]=.17
	g.ray_flash(bees[i],at,Color("ff5aa4"))
	g.effects.back().r=.65 if amount>100 else .26
	for m in g.mobs:
		if m.p==at and m.hp>0 and m.ally<=0:
			g.hit_unit(m,amount)
			return
	if g.boss_targetable() and at==g.boss: g.strike(amount,10,false,at.y,false,"gun")

func assist(g,axis):
	if g.kit.form!=2 or fusion or disabled: return
	if bees[0]==Vector2.ZERO: advance(g,0.)
	var i=cursor%3
	cursor+=1
	flash[i]=.14
	var at=g.closest_enemy(g.pos,axis)
	if at==null: at=g.closest_enemy(g.pos)
	if cursor%2==0 and at!=null: beam(g,i,at,65*boost())
	else:
		g.projectile("seek",bees[i],axis*876,48*boost())
		g.shots.back().split=true
		g.shots.back().escort=true

func zeke_shot(g,axis,power,heavy,charged):
	g.volley_axis=axis
	g.swing_axis=axis
	g.swing_dir=-g.swing_dir
	g.spinning=false
	g.double_cut=false
	g.motion_length=.39 if not charged else .57
	g.timers.attack=g.motion_length
	g.timers.swing=g.motion_length
	g.timers.volley=.22
	g.swing_reach=170.
	if charged:
		g.timers.inv=maxf(.37,g.cd("inv"))
		dash_attack={"axis":axis,"left":.32,"full":float(charged)>=1.1,"hits":[],"boss":false,"paid":false,"damage":(1080 if float(charged)>=1.1 else 725)*power}
		g.lunge=0.
		g.audio.cue("rush")
	else:
		g.ranged_shot("scarlet",g.pos,axis*1120,(180 if heavy else 135)*power)
		g.shots.back().reward={"amount":20}
		for j in [-1,0,1]:
			g.projectile("seek",g.pos,axis.rotated(.29*j)*870,48*power)
			g.shots.back().escort=true
		g.audio.cue("cleave")

func split_wave(g,s,at,origin=null):
	for i in 8:
		g.ranged_shot("scarlet",at,Vector2.from_angle(i*TAU/8.+s.v.angle())*715,s.damage*.085)
		g.shots.back().form=s.form
		g.shots.back().shard=true
		g.shots.back().origin_unit=origin
	g.fx("detonation",at,Color(HUES[2]),128,.31)

func charge_hit(g,m,at):
	var d=dash_attack
	if m==null: g.strike(d.damage,139,false,at.y,false,"melee")
	else: g.hit_unit(m,d.damage)
	g.fx("cleave",at,Color(HUES[2]),180,.24)
	g.effects.back().angle=d.axis.angle()
	if not d.paid:
		d.paid=true
		g.energy+=250.*g.HIT_REGEN
		if d.full and not fusion and not disabled:
			for i in 3: beam(g,i,at,234.*boost())
			g.audio.cue("impact")

func advance(g,dt):
	if ward_time>0:
		ward_time=maxf(0.,ward_time-dt)
		ward=ward_time==0.
	if g.kit.form!=2 and launch<=0 and not flight_order(): return
	var axis=dash_attack.axis if dash_attack else g.aim()
	if fusion:
		var target=g.payload.highest(g)
		var bearing=g.pos.direction_to(target) if target!=null else axis
		if bearing.is_zero_approx(): bearing=axis
		var home=g.pos-bearing*116.
		# Don't hide the whole charging ring when fighting at a wall.
		hub=home.clamp(Vector2(61.,102.),Vector2(1379.,703.))
		if target!=null and hub.distance_to(target)<9.: hub=home
		barrel=hub.direction_to(target) if target!=null else bearing
		fusion=maxf(0.,fusion-dt)
		if fusion<=.00001:
			fusion=0.
			disabled=10.
			g.payload.fire(g,hub,barrel)
			linked=g.payload.beam.get("collapse",0.)
	var charging=clampf(g.hold_time/1.1,0.,1.)
	var spread=sin(PI*launch/.45)
	for i in 3:
		flash[i]=maxf(0.,flash[i]-dt)
		var a=(i-1)*(.97+.48*charging+.43*spread)+.12*sin(g.t*3.+i)
		var goal=g.pos+Vector2(-119*cos(a),104*sin(a)).rotated(axis.angle())
		if dash_attack: goal=g.pos-axis*(127+i*35)+axis.orthogonal()*((i-1)*54)
		if g.kit.form==0: goal=g.pos+Vector2.from_angle(i*TAU/3.+launch*3.)*94.
		if fusion:
			goal=hub+Vector2.from_angle(i*TAU/3.+fusion*4.)*(10.+69.*smoothstep(.3,3.,fusion))
		elif linked>0: goal=hub+Vector2.from_angle(i*TAU/3.+linked*3.)*23.
		elif disabled>.6: goal=hub+Vector2.from_angle(i*TAU/3.+.6)*103.
		bees[i]=goal if bees[i]==Vector2.ZERO else bees[i].lerp(goal,1.-exp(-dt*14.))
	if not dash_attack: return
	var d=dash_attack
	var start=g.pos
	g.pos=(start+d.axis*minf(dt,d.left)*1630.).clamp(Vector2(43,125),Vector2(g.FIELD_RIGHT,709))
	for m in g.mobs:
		if m.hp<=0 or m.ally>0 or m in d.hits: continue
		if Geometry2D.get_closest_point_to_segment(m.p,start,g.pos).distance_to(m.p)<65+m.get("radius",22):
			d.hits.append(m)
			charge_hit(g,m,m.p)
	if not d.boss and g.boss_targetable() and Geometry2D.get_closest_point_to_segment(g.boss,start,g.pos).distance_to(g.boss)<65+g.fighter_radius():
		d.boss=true
		charge_hit(g,null,g.boss)
	d.left-=dt
	if d.left<=0: dash_attack={}
