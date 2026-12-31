extends RefCounted

# Attack data is also the source of the warnings drawn in the arena.
enum { STATUE, AXE, RAPIER, BUTLER, PINK, MINT }
const NAMES=["恶魔像","拉比林斯 · 巨斧","拉比林斯 · 双剑","执事阿里亚斯","阿丽亚娜","阿里安娜"]
const HUES=[Color("69e1ff"),Color("ffbb79"),Color("ddadff"),Color("65bbff"),Color("ff80cb"),Color("86ffb5")]
const HULL=[15200.,24400.,22600.,14600.,10200.,10200.]
const MOVES=[
	["重剑落印","碎石飞羽","石翼冲城","石翼牢狱","万羽归巢","列柱刑场"],
	["断头台","月轮回斧","逆十字","王庭震地","绞首回廊","斧刃风暴","终夜钟鸣"],
	["穿花双突","镜廊折返","刃雨","月下华尔兹","蔷薇刺阵","镜花葬剑","蔷薇乱舞"],
	["红茶时间","停摆怀表","银盘回旋","逆时夜宴","银器交响","午夜茶会"],
	["桃心重锤","糖果爆裂","糖心烟火","缎带绞剪","恶作剧冲锋"],
	["钥匙串","翠色门扉","千匙回廊","翡翠锁眼","钥孔封印"]]
const TELL=[.87,1.02,.66,.77,.8,.83]
const LIMIT_A=Vector2(110,172)
const LIMIT_B=Vector2(1330,637)
var spells=[]
var ghosts=[]
var main={}
var sister={}
var turn=PINK
var maximum=1.
const SMASH=["重剑落印","断头台","桃心重锤","王庭震地","银冠连断"]
const RUSH=["石翼冲城","穿花双突","镜廊折返","恶作剧冲锋","蔷薇乱舞","镜庭四闪"]
const ROYAL={AXE:"银冠连断",RAPIER:"镜庭四闪"}
var hard=false
var final_round=false
var road=false
var distance=0.
var age=0.
var round_age=0.
var mood=0.
var speed=0.

func fighter(id,p):
	return {"id":id,"p":p,"base":p,"face":-1.,"state":"enter","span":1.25,"left":1.25,
		"from":p,"to":p,"aim":p,"move":"","deck":[],"step":0,"last":"","rounds":0,
		"angle":0.,"stun":0.,"flash":0.,"trail":0.,"contact":false,"rage":false}

func action(a,mode,span):
	a.state=mode
	a.left=span
	a.span=span
	a.from=a.p
	a.contact=false

func clear_cast(id):
	spells=spells.filter(func(w): return w.owner!=id)

func interrupt():
	if not main: return
	clear_cast(main.id)
	main.to=main.p
	action(main,"recover",.88)
	main.step=0
	if sister: turn=sister.id

func shot(g,p,v,kind,c,dmg,r=11.,curve=0.):
	g.projectile("orb",p,v,dmg)
	var s=g.shots.back()
	s.merge({"silver":kind,"hue":c,"radius":r,"bend":curve})
	return s

func fan(g,p,axis,n,width,speed,kind,c,dmg,bend=0.):
	for j in n:
		var k=j/float(maxi(1,n-1))-.5 if n>1 else 0.
		shot(g,p,axis.rotated(k*width)*speed,kind,c,dmg,11.,bend)

func wheel(g,p,n,theta,speed,kind,c,dmg,bend=0.):
	for j in n: shot(g,p,Vector2.from_angle(theta+TAU*j/n)*speed,kind,c,dmg,11.,bend)

func spell(owner,kind,p,q,wait,life,r,c,dmg):
	var w={"owner":owner,"kind":kind,"p":p,"q":q,"wait":wait,"delay":wait,"left":life,
		"life":life,"r":r,"c":c,"damage":dmg,"fired":false,"hit":false,"count":0,"angle":0.}
	spells.append(w)
	return w

func sigil(a,p,delay,r,dmg,shards=0):
	var w=spell(a.id,"seal",p,p,delay,.44,r,HUES[a.id],dmg)
	w.count=shards
	return w

func lance(a,p,q,delay,r,dmg):
	return spell(a.id,"cut",p,q,delay,.27,r,HUES[a.id],dmg)

func rain(a,center,n,dx,delay):
	for k in n:
		var x=center+dx*(k-(n-1)*.5)
		if x<32 or x>1410: continue
		lance(a,Vector2(x,70),Vector2(x,758),delay+absf(k-(n-1)*.5)*.12,23.,177.)

const DEVICES=["crossbow","sun","organ","portcullis","pendulum","shutter","salvo","dial"]
const DEVICE_NAMES=["扇形弩箭","星轮散射","地板剑阵","钥匙暗门","断罪钟摆","错位双闸","蔷薇绞盘","逆转时针"]
var mechanisms=[]
var last_device=-1

func draw_device():
	if not mechanisms:
		mechanisms=range(DEVICES.size())
		mechanisms.shuffle()
		if mechanisms.back()==last_device: mechanisms.reverse()
	last_device=mechanisms.pop_back()
	return last_device

# Each emitter locks its firing direction before the first volley. Rendering
# and collision both use the same sweep, barrel spacing and next firing time.
func salvo(owner,at,axis,delay,c,kind,count,arc,speed,turn,beats,period,damage):
	var w=spell(owner,"salvo",at,at+axis,delay,(beats-1)*period+.23,11.,c,damage)
	w.angle=axis.angle()
	w.merge({"ammo":kind,"barrels":count,"arc":arc,"velocity":speed,"turn":turn,"beats":beats,"period":period})
	return w

func heading(w,beat,j):
	var offset=TAU*j/w.barrels if w.arc>=TAU else w.arc*(float(j)/maxi(w.barrels-1,1)-.5)
	return Vector2.from_angle(w.angle+w.turn*beat+offset)

func volley(g,w):
	var elapsed=w.life-w.left
	while w.count<w.beats and elapsed>=w.period*w.count:
		for i in w.barrels:
			var d=heading(w,w.count,i)
			var s=shot(g,w.p,d*w.velocity,w.ammo,w.c,w.damage,21. if w.ammo=="axe" else 11.)
			if w.ammo in ["axe","plate"]: s.back=.92
			if w.ammo=="petal": s.bend=.17*signf(w.turn)
		w.count+=1
		if w.count>1: g.audio.cue("shot")

func clock_hand(owner,at,theta,delay,c,radius,sweep):
	var w=spell(owner,"dial",at,at,delay,1.68,14.,c,178. if owner>=0 else 128.)
	w.angle=theta
	w.merge({"reach":radius,"sweep":sweep})
	return w

func hand_axis(w,t):
	return Vector2.from_angle(w.angle+w.sweep*smoothstep(0.,1.,t))

func gate(owner,side,opening,delay,c):
	var x=23. if side>0 else 1417.
	var w=spell(owner,"shutter",Vector2(x,opening),Vector2(side,0),delay,.46,12.,c,129.)
	w.angle=0. if side>0 else PI
	return w

func gate_ports(w):
	var pts=[]
	for i in 13:
		var y=118.+i*49.
		if absf(y-w.p.y)>79.: pts.append(Vector2(w.p.x,y))
	return pts

func pendulum_point(w,t):
	var angle=lerpf(1.18,-1.18,smoothstep(0.,1.,t))
	return w.p+Vector2.DOWN.rotated(-angle)*w.reach

func machine_step(g,w):
	var u=clampf(1.-w.left/w.life,0.,1.)
	match w.kind:
		"salvo": volley(g,w)
		"dial":
			var axis=hand_axis(w,u)
			for side in [-1.,1.]:
				var end=w.p+axis*side*w.reach
				var start=w.p+axis*side*62.
				if not w.hit and Geometry2D.get_closest_point_to_segment(g.pos,start,end).distance_to(g.pos)<w.r:
					w.hit=true
					g.hurt(w.damage,true,220,null,w.p-g.pos)
		"pendulum":
			var tip=pendulum_point(w,u)
			if not w.hit and Geometry2D.get_closest_point_to_segment(g.pos,w.q,tip).distance_to(g.pos)<w.r:
				w.hit=true
				g.hurt(w.damage,true,220,null,w.q-tip)
			w.q=tip
			if not w.count and u>=.5:
				w.count=1
				wheel(g,tip,12 if hard else 8,.27,292.,"facet",w.c,114.)
				g.audio.cue("clang")

func corridor(g,x,mode):
	var c=Color("ffba67") if mode%2==0 else Color("c288ff")
	var player=g.pos
	var delay=1.01 if hard else 1.28
	match DEVICES[mode]:
		"pendulum":
			var pivot=Vector2(clampf(player.x+75.,240.,1195.),73.)
			var w=spell(-1,"pendulum",pivot,pivot,delay,1.09,47.,c,192.)
			w.reach=clampf(player.y+12.,277.,614.)
			w.q=pendulum_point(w,0.)
		"shutter":
			var y=clampf(player.y,227.,586.)
			var side=1 if player.x>720. else -1
			var step=79. if y<406. else -79.
			gate(-1,side,y+step,delay,c)
			gate(-1,-side,y-step*.34,delay+.61,Color("ffab72"))
		"salvo":
			var p=Vector2(x,98. if player.y>410. else 709.)
			var turn=.105 if p.y<410. else -.105
			salvo(-1,p,p.direction_to(player).rotated(-turn*2.),delay,c,"petal",7 if hard else 5,1.69,341.,turn,5 if hard else 3,.19,105.)
		"dial":
			var at=Vector2(clampf(player.x+(-169. if player.x>720 else 169.),230.,1210.),407.)
			var side=1. if player.y<407 else -1.
			clock_hand(-1,at,at.angle_to_point(player)-.59*side,delay,c,365.,side*2.08)
		_:
			# Smaller mechanisms move with the gallery, then lock their aim.
			var bottom=mode%2==0
			var origin=Vector2(x,696 if bottom else 101)
			var dir=origin.direction_to(player)
			var w=spell(-1,DEVICES[mode],origin,origin+dir*990.,delay,.61,27.,c,105.)
			w.angle=dir.angle()
			w.count=1 if bottom else -1
			if w.kind=="portcullis":
				w.q=Vector2(x,clampf(player.y+(-105. if player.y>411 else 105.),205.,625.))
			if hard and road and w.kind=="organ":
				var echo=spell(-1,"organ",origin+Vector2(55,0),origin,delay+.42,.41,27.,c,105.)
				echo.count=1

# Opening with one of the suit's signature patterns keeps short fights
# distinct; the rest of the shuffled deck must still play before a repeat.
const SIGNATURES=[
	["石翼牢狱","万羽归巢"],["绞首回廊","斧刃风暴"],["蔷薇刺阵","镜花葬剑"],
	["逆时夜宴","银器交响"],["糖心烟火","缎带绞剪"],["千匙回廊","翡翠锁眼"]]

func barrage(g,a,delay,axis):
	var p=a.p
	var q=a.aim
	var c=HUES[a.id]
	var side=1. if q.y<409. else -1.
	var level=int(hard)+int(final_round)
	var extra=1 if hard else 0
	var n=axis.orthogonal()
	var edge=1416. if q.x<720 else 24.
	match a.move:
		"石翼牢狱":
			# Stagger the outside bars before targeting the open central lane.
			for sign_x in [-1.,1.]:
				for i in [2,1]:
					var x=q.x+sign_x*(151.*i)
					if x>35. and x<1405.: lance(a,Vector2(x,90),Vector2(x,726),delay+(2-i)*.29,29.,193.)
			sigil(a,q,delay+.87,99.,182.,10)
			salvo(a.id,p,axis,delay+.12,c,"feather",5+level,1.36,330.,.19,2,.33,127.)
		"万羽归巢":
			for sign_y in [-1.,1.]:
				var at=Vector2(edge,414.+sign_y*293.)
				salvo(a.id,at,at.direction_to(q).rotated(-.24*sign_y),delay,c,"feather",6+extra,1.02,399.,.16*sign_y,3+extra,.235,132.)
		"绞首回廊":
			for j in [-1.,1.]:
				var at=q+n*j*163.
				lance(a,at-axis*1450.,at+axis*1450.,delay,40.,277.)
			salvo(a.id,p,axis.rotated(-.35*side),delay+.06,c,"axe",3+level,1.46,581.,.31*side,3,.35,214.)
			sigil(a,q,delay+.95,123.,279.,10+level*2)
		"斧刃风暴":
			var at=q.clamp(Vector2(225,239),Vector2(1215,575))
			clock_hand(a.id,at,axis.angle()+.65,delay,c,401.,side*2.67)
			salvo(a.id,at,axis,delay+.14,c,"facet",10+level*2,TAU,278.,.16*side,3,.36,144.)
		"蔷薇刺阵":
			for j in [-1.,1.]:
				var at=Vector2(clampf(q.x+j*363.,71.,1369.),410.+j*331.)
				salvo(a.id,at,at.direction_to(q).rotated(.3*j),delay+.1,c,"sword",6+level,1.18,456.,-j*.17,3+extra,.18,135.)
			var d=Vector2(1.,.57*side).normalized()
			lance(a,q-1450.*d,q+1450.*d,delay+.46,22.,208.)
		"镜花葬剑":
			for i in range(-2,3):
				var at=q+Vector2(i*172.,0.)
				var d=Vector2(170.*side,910.)
				lance(a,at-d,at+d,delay+abs(i)*.16,18.,172.)
			salvo(a.id,p,axis,delay+.17,c,"petal",10+level,TAU,317.,-.16*side,4,.22,126.)
		"逆时夜宴":
			var at=q.clamp(Vector2(217.,230.),Vector2(1223.,588.))
			clock_hand(a.id,at,-.78*side,delay,c,316.,-2.55*side)
			salvo(a.id,p,axis.rotated(-.33),delay+.23,c,"plate",4+extra,1.45,338.,.33,3,.38,131.)
		"银器交响":
			for j in [-1.,1.]:
				var at=Vector2(edge,410.+j*232.)
				salvo(a.id,at,at.direction_to(q),delay+.24*(j+1.),c,"cup",7+extra,1.42,407.,.13*j,3,.29,127.)
			lance(a,Vector2(25,q.y),Vector2(1415,q.y),delay+.32,21.,151.)
		"糖心烟火":
			for j in [-1.,1.]:
				var at=Vector2(clampf(q.x+j*274.,56.,1384.),410.+side*269.)
				salvo(a.id,at,at.direction_to(q),delay+.3*(j+1.),c,"candy",9+extra,TAU,297.,.27*j,2,.28,119.)
		"缎带绞剪":
			for j in [-1.,1.]:
				var d=Vector2(1.,j*.51).normalized()
				lance(a,q-1450.*d,q+1450.*d,delay+.21*(j+1.),24.,163.)
			salvo(a.id,p,axis,delay,c,"petal",5+extra,1.37,353.,.21,2,.24,128.)
		"千匙回廊":
			gate(a.id,-a.face,clampf(q.y+side*113.,193.,630.),delay,c)
			salvo(a.id,p,axis.rotated(-.32),delay+.25,c,"key",5+extra,1.16,350.,.22,3,.26,126.)
		"翡翠锁眼":
			var at=q.clamp(Vector2(194,211),Vector2(1246,602))
			for i in 5:
				var start=at+Vector2.from_angle(axis.angle()+TAU*i/6.)*201.
				sigil(a,start,delay+.115*i,64.,145.)
			salvo(a.id,at,axis,delay+.53,c,"key",9+extra,TAU,308.,.28,2,.32,126.)

func cast_tell(g,a,index=0):
	if index==0:
		if final_round and a.rounds%4==0:
			a.move=ROYAL[a.id]
		else:
			if not a.deck:
				a.deck=MOVES[a.id].duplicate()
				a.deck.shuffle()
				if a.rounds==int(final_round):
					var choice=SIGNATURES[a.id].pick_random()
					a.deck.erase(choice)
					a.deck.append(choice)
				if a.deck.back()==a.last: a.deck.reverse()
			a.move=a.deck.pop_back()
		a.last=a.move
		a.rounds+=1
	a.step=index
	a.aim=g.pos
	a.face=1. if a.p.x<g.pos.x else -1.
	var axis=a.p.direction_to(a.aim)
	if axis==Vector2.ZERO: axis=Vector2(a.face,0)
	a.angle=axis.angle()
	var delay=TELL[a.id] if not index else .49
	if hard and not sister: delay*=.93
	if final_round: delay*=.91
	if a.move in RUSH:
		if index: delay=.32 if hard else .43
		elif a.id==RAPIER: delay=.41 if hard else .52
		else: delay=.48 if hard else .59
		if a.move=="镜庭四闪" and index: delay=.30 if hard else .39
	elif a.move in SMASH:
		delay=(.54 if hard else .70) if a.id==AXE else (.46 if hard else .61)
		if index: delay=.46 if hard else .55
	elif a.move in SIGNATURES[a.id]: delay=.72 if hard else .89
	var p=a.p
	var q=a.aim
	var c=HUES[a.id]
	var dest=q+axis*156.
	for coord in 2:
		if absf(axis[coord])>.001:
			var end=Vector2(1389.,709.)[coord] if axis[coord]>0 else Vector2(43.,125.)[coord]
			var reach=(end-q[coord])/axis[coord]
			if reach<dest.distance_to(q): dest=q+axis*maxf(0.,reach)
	action(a,"tell",delay)
	if a.move in SIGNATURES[a.id]:
		barrage(g,a,delay,axis)
	match a.move:
		"重剑落印","断头台","桃心重锤","王庭震地","银冠连断":
			var axe=a.id==AXE
			a.to=(q-Vector2(a.face*76.,55)).clamp(LIMIT_A,LIMIT_B)
			sigil(a,q,delay+.32,147. if axe else 110.,345. if axe else 224.,12 if axe else 8)
			if a.move=="银冠连断" and index:
				# Second impact breaks the ground on both sides. The open
				# route is perpendicular to the line of secondary impacts.
				var line=axis.orthogonal()
				for side in [-1.,1.]:
					var impact=q+line*side*231.
					if Rect2(0,50,1440,729).has_point(impact): sigil(a,impact,delay+.57,104.,255.,6)
				if hard:
					for side in [-1.,1.]:
						var hose=Vector2(clampf(q.x+side*413.,54.,1386.),88. if q.y>410 else 728.)
						salvo(a.id,hose,hose.direction_to(q),delay+.46,c,"axe",3,.82,489.,side*.29,2,.34,201.)
			if a.move=="重剑落印" and hard:
				for side in [-1.,1.]:
					sigil(a,q+Vector2(side*202.,0.),delay+.69,79.,174.)
			if a.move=="王庭震地":
				for side in [-1,1]:
					for k in [1,2]:
						var target=q+Vector2(side*k*215.,0.)
						if target.x>20 and target.x<1420: sigil(a,target,delay+.36+.21*k,91.,235.)
		"石翼冲城","穿花双突","镜廊折返","恶作剧冲锋","蔷薇乱舞","镜庭四闪":
			a.to=dest
			if a.move=="镜廊折返" and index: a.to=a.anchor
			if a.to.distance_to(a.p)<85.: a.to=(a.p+a.p.direction_to(Vector2(720,410))*417.).clamp(LIMIT_A,LIMIT_B)
			a.angle=a.p.angle_to_point(a.to)
			a.face=1. if a.to.x>a.p.x else -1.
			if not index: a.anchor=p
			var w=spell(a.id,"path",p,a.to,delay,.27,41. if a.id==STATUE else 28.,c,0.)
			w.angle=p.angle_to_point(a.to)
			if final_round and a.move=="镜庭四闪" and index==3:
				var high=1. if q.y<410. else -1.
				gate(a.id,a.face,clampf(q.y+high*86.,200.,620.),delay+.73,c)
			elif a.move=="石翼冲城" and hard:
				for s in [-1.,1.]:
					var u=axis.orthogonal()*s*156.
					lance(a,p+u,a.to+u,delay+.32,17.,156.)
		"列柱刑场","刃雨","翠色门扉":
			rain(a,q.x,7 if a.id==RAPIER else 5,161.,delay+.14)
		"逆十字":
			for side in [-1,1]:
				var d=Vector2(1.,side*.62).normalized()
				lance(a,q-d*1480.,q+d*1480.,delay+.12,42.,305.)
			sigil(a,q,delay+.44,121.,248.,10)
		"终夜钟鸣":
			for k in 5:
				var target=q+Vector2.from_angle(k*TAU/5.+a.angle)*215.
				if Rect2(30,90,1380,640).has_point(target): sigil(a,target,delay+.33+k*.13,94.,233.)
			sigil(a,q,delay+.08,113.,316.,9)
		"月下华尔兹","钥孔封印":
			var normal=axis.orthogonal()
			for i in range(-2,3):
				var at=q+normal*i*134.
				lance(a,at-axis*1100.,at+axis*1100.,delay+.09+absf(i)*.14,19.,167.)
		"红茶时间","午夜茶会":
			for k in (5 if a.move=="午夜茶会" else 3):
				var theta=TAU*k/(5 if a.move=="午夜茶会" else 3)+.65
				var source=(q+Vector2.from_angle(theta)*294.).clamp(Vector2(75,95),Vector2(1360,710))
				var w=spell(a.id,"tea",source,q,delay+.16*k,.48,26.,c,143.)
				w.angle=theta
		"银盘回旋":
			# Box the return path in first, then cut across the old position.
			if hard:
				for side in [-1.,1.]:
					var at=q+Vector2(0,side*134.)
					if at.y>108. and at.y<722.:
						lance(a,Vector2(25,at.y),Vector2(1415,at.y),delay+.31,20.,150.)
				sigil(a,q,delay+.94,103.,166.,7)
		"停摆怀表":
			spell(a.id,"watch",q,p,delay+.51,.67,148.,c,163.)
			if hard: sigil(a,q,delay+1.18,69.,154.)
	g.audio.cue("alert" if a.id in [STATUE,AXE] else "lock")

func launch(g,a):
	var axis=Vector2.from_angle(a.angle)
	var c=HUES[a.id]
	var p=a.p
	var plus=2 if final_round or a.rage or hard else 0
	action(a,"release",.47)
	match a.move:
		"石翼冲城","恶作剧冲锋","穿花双突","镜廊折返","蔷薇乱舞","镜庭四闪":
			action(a,"dash",.32 if a.id==STATUE else .235)
			g.audio.cue("rush")
		"重剑落印","断头台","桃心重锤","王庭震地","银冠连断":
			action(a,"fall",.325)
			g.audio.cue("cleave")
		"碎石飞羽":
			for side in [-1,1]:
				var hand=p+Vector2(-18*a.face,side*66.)
				fan(g,hand,hand.direction_to(a.aim),5+plus,1.44,358.,"feather",c,143.,side*.25)
		"月轮回斧":
			for j in [-1,0,1]:
				var disc=shot(g,p,axis.rotated(j*.47)*566.,"axe",c,249.,26.)
				disc.back=.86
		"逆十字","终夜钟鸣":
			fan(g,p,axis,6+plus,1.96,299.,"star",c,146.)
		"刃雨","月下华尔兹":
			fan(g,p,axis,4+plus,1.28,421.,"sword",c,149.)
		"红茶时间","午夜茶会":
			if hard: fan(g,a.p,axis,4,.95,324.,"plate",c,131.)
		"银盘回旋":
			for j in range(-3,4):
				var plate=shot(g,p,axis.rotated(j*.32)*398.,"plate",c,138.,15.)
				plate.back=1.18
		"糖果爆裂":
			for k in 5:
				var candy=shot(g,p,axis.rotated((k-2)*.41)*314.,"candy",c,132.,16.)
				candy.split_at=.65+.09*abs(k-2)
		"钥匙串","钥孔封印":
			fan(g,p,axis,7 if a.move=="钥匙串" else 3,1.52,424.,"key",c,134.)
		"翠色门扉","列柱刑场":
			wheel(g,p,10,a.angle,274.,"star",c,123.)
	if a.state=="release": g.audio.cue("spell")

func recover(a):
	if sister: turn=MINT if a.id==PINK else PINK
	var wait=[1.09,1.03,.57,.89,.79,.79][a.id]
	if a.rage: wait*=.8
	if hard and not sister: wait*=.73
	if final_round: wait*=.75
	if a.move in ROYAL.values(): wait+=.36
	action(a,"recover",wait)
	a.to=Vector2(clampf(a.p.x-a.face*186.,178.,1260.),clampf(a.p.y+(-138. if a.p.y>410. else 138.),195.,615.))

func actor_step(g,a,dt):
	a.left=maxf(0.,a.left-dt)
	a.flash=maxf(0.,a.flash-dt)
	var u=1.-a.left/a.span
	var old=a.p
	match a.state:
		"enter":
			a.p=a.base+Vector2(-a.face*136.,-91.)*(1.-smoothstep(.08,.96,u))
			if u>=1.: action(a,"drift",.29 if hard else .52)
		"drift":
			a.face=1. if a.p.x<g.pos.x else -1.
			var start=1040. if g.pos.x<710. else 400.
			if sister: start=1030. if a.id==PINK else 595.
			var lane=(257. if a.id==PINK else 550.) if sister else 383.
			var fly=Vector2(start+145.*cos(round_age*1.37+a.id),lane+sin(round_age*1.91+a.id)*(62. if sister else 166.))
			var drift_speed=437. if a.id==RAPIER else 248.
			if sister:
				# Yield the crossing lane to the active maid, even on the wind-up.
				var partner=sister if a.id==PINK else main
				var anchor=partner.to if partner.state in ["tell","dash","fall"] and partner.move in ["桃心重锤","恶作剧冲锋"] else partner.p
				if anchor.distance_to(a.p)<240.:
					var away=anchor.direction_to(a.p)
					if not away: away=Vector2.UP if a.id==PINK else Vector2.DOWN
					fly=(anchor+away*279.).clamp(LIMIT_A,LIMIT_B)
					drift_speed=365.
			a.p=a.p.move_toward(fly,dt*drift_speed)
			if not a.left and (not sister or turn==a.id): cast_tell(g,a)
		"tell":
			if a.move in SMASH:
				a.p=a.from.lerp(Vector2(a.to.x,maxf(132.,a.to.y-204.)),smoothstep(0.,.89,u))
			elif a.move not in RUSH:
				a.p=a.from-Vector2(a.face*18.,21.)*sin(PI*u)
			if not a.left: launch(g,a)
		"fall","dash":
			var drop=a.state=="fall"
			a.p=a.from.lerp(a.to,u*u if drop else smoothstep(0.,1.,u))
			a.trail-=dt
			if a.trail<=0.:
				a.trail=.038
				ghosts.append({"id":a.id,"p":old,"face":a.face,"left":.19,"angle":a.angle})
			if not drop and not a.contact and Geometry2D.get_closest_point_to_segment(g.pos,old,a.p).distance_to(g.pos)<(41. if a.id==STATUE else 28.):
				a.contact=true
				g.hurt(236. if a.id==STATUE else 175.,true,220,null,a.from-a.to)
			if not a.left:
				if a.id==RAPIER and final_round and hard and a.step%2==1:
					# Only the second and fourth launch points produce echoes.
					# Their aim is fixed before the next dash starts.
					var mirror=spell(a.id,"mirror",a.from,g.pos,.71,.27,28.,HUES[a.id],143.)
					mirror.angle=a.angle
				if drop:
					g.shake=7.
					g.audio.cue("boom")
					if a.move=="银冠连断" and not a.step:
						cast_tell(g,a,1)
					else: action(a,"release",.36)
				elif a.id==RAPIER and a.step<(3 if a.move=="镜庭四闪" else (2 if a.move=="蔷薇乱舞" else 1)):
					if a.move=="镜庭四闪":
						# The flurry radiates from the old position, away from the landing.
						wheel(g,a.from,7,a.angle+.31,271.,"petal",HUES[a.id],134.,.32 if a.step%2 else -.32)
					if a.move=="蔷薇乱舞": wheel(g,a.p,7,a.angle,254.,"petal",HUES[a.id],125.)
					cast_tell(g,a,a.step+1)
				else:
					if a.id==STATUE or a.id==PINK:
						wheel(g,a.p,10,a.angle,296.,"star",HUES[a.id],134.)
					if hard and final_round and a.id==RAPIER:
						# The finishing cross is locked on landing. A sidestep
						# between the two blades beats both without a dash.
						for side in [-1.,1.]:
							var blade=Vector2(.57*side,1.).normalized()
							lance(a,g.pos-blade*938.,g.pos+blade*938.,.65+.12*side,23.,192.)
					if a.move=="镜庭四闪":
						var direction=a.p.direction_to(g.pos)
						if direction: fan(g,a.p,direction,5,1.65,360.,"sword",HUES[a.id],149.)
					action(a,"release",.19)
		"release":
			if not a.left: recover(a)
		"recover":
			a.p=a.from.lerp(a.to,smoothstep(.25,1.,u))
			if not a.left: action(a,"drift",.21 if final_round else (.33 if hard and not sister else .54))

func discharge(g,w):
	var axis=w.p.direction_to(w.q)
	var c=w.c
	match w.kind:
		"shutter":
			for at in gate_ports(w):
				shot(g,at,w.q*(421. if hard else 351.),"key",c,w.damage,w.r)
		"crossbow":
			fan(g,w.p,axis,5,1.31,401. if hard else 368.,"feather",c,w.damage)
		"sun":
			wheel(g,w.p,16,w.angle,324. if hard else 287.,"star",c,w.damage,.29)
		"organ":
			for j in range(-2,3):
				var x=w.p.x+j*110.
				shot(g,Vector2(x,w.p.y),Vector2.UP*(452. if hard else 396.),"sword",c,w.damage,14.)
		"portcullis":
			for j in 9:
				var p=Vector2(w.p.x,134.+68.*j)
				if absf(p.y-w.q.y)>78.: shot(g,p,Vector2.LEFT*(371. if hard else 311.),"key",c,w.damage)
		"mirror":
			if axis==Vector2.ZERO: axis=Vector2.from_angle(w.angle)
			fan(g,w.p,axis,5,1.5,370.,"sword",c,w.damage)
		"tea":
			fan(g,w.p,axis,3,.77,344.,"cup",c,w.damage)
		"watch":
			for j in 12:
				var d=Vector2.from_angle(TAU*j/12.)
				var hand=shot(g,w.p+d*w.r,-d*298.,"sword",c,w.damage)
				hand.freeze=.32
		"seal":
			if w.count: wheel(g,w.p,w.count,w.angle,295.,"facet",c,136.)
	if w.kind!="path": g.audio.cue("clang" if w.kind=="cut" else "shot")

func traps_step(g,dt):
	for w in spells:
		if w.wait>0.:
			w.wait=maxf(0.,w.wait-dt)
			if w.owner<0 and w.kind in ["crossbow","sun","organ","portcullis"] and w.wait>.68:
				var shift=Vector2.LEFT*dt*speed
				w.p+=shift
				w.q+=shift
				if w.kind=="crossbow": w.q=w.p+w.p.direction_to(g.pos)*990.
			if w.wait>0.: continue
		if not w.fired:
			w.fired=true
			discharge(g,w)
		w.left-=dt
		machine_step(g,w)
		if w.hit: continue
		var contact=false
		if w.kind=="seal":
			contact=w.p.distance_to(g.pos)<w.r and w.left>w.life*.41
		elif w.kind=="cut":
			contact=Geometry2D.get_closest_point_to_segment(g.pos,w.p,w.q).distance_to(g.pos)<w.r
		if contact:
			w.hit=true
			g.hurt(w.damage,true,220,null,w.p-g.pos)
	spells=spells.filter(func(w):return w.left>0.)
	for v in ghosts: v.left-=dt
	ghosts=ghosts.filter(func(v):return v.left>0.)
	for s in g.shots.duplicate():
		if not s.has("silver") or s.age>6.: continue
		if s.bend and s.age<1.23: s.v=s.v.rotated(s.bend*dt)
		if s.silver=="wisp" and s.age<.64:
			var delta=s.v.angle_to(g.pos-s.p)
			s.v=s.v.rotated(clampf(delta,-dt*3.2,dt*3.2))
		if s.has("back") and s.age>=s.back:
			s.erase("back")
			s.v=-s.v*1.13
			g.fx("impact",s.p,s.hue,38,.18)
		if s.has("freeze"):
			# Store a tiny, nonzero velocity for the swept collision check.
			if s.age<s.freeze: s.v=s.v.normalized()*.02
			else:
				s.v=s.v.normalized()*298.
				s.erase("freeze")
		if s.has("split_at") and s.age>=s.split_at:
			g.fx("impact",s.p,s.hue,48,.21)
			wheel(g,s.p,5,s.v.angle(),238.,"facet",s.hue,105.)
			s.age=10.
