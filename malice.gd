extends "res://sortie_art.gd"
const Court=preload("res://malice_court.gd")
const INTRUSION=preload("res://art/malice/intrusion.png")
const SHEETS=[preload("res://art/malice/mirror.png"),preload("res://art/malice/pocket.png"),
	preload("res://art/malice/teatime.png"),preload("res://art/malice/heart.png")]
const GLITCH_RED=Color("ff294d")
const GILT=Color("ffd387")
const RETRY=Rect2(754,566,322,62)
const RETREAT=Rect2(365,566,304,62)
var court=null
var boot_age=0.
var boot_beats=0

func begin(use_preview=false):
	court=null
	super(use_preview)

func unlock_secret(bit):
	if not secrets & bit:
		secrets|=bit
		save_log()

func open_malice():
	unlock_secret(1)
	twins.close()
	screen="intrusion"
	boot_age=0.
	boot_beats=0

func start_malice():
	run_kind=""
	partner={}
	gate_time=0.
	hazards.clear()
	echoes.clear()
	epilogue=0.
	enraged=false
	begin()
	kit.sortie=true
	arena=Arena.ACE
	phase=1
	mode=0
	plating=0
	chapter=Stage.CAMELLIA
	timers.note=0.
	court=Court.new()
	court.start(self)

func _process(dt):
	super(dt)
	if screen=="intrusion":
		boot_age+=minf(.06,dt)
		var beats=[.73,1.37,2.59,3.46]
		if boot_beats<beats.size() and boot_age>=beats[boot_beats]:
			audio.cue(["alert","lock","clang","boom"][boot_beats])
			boot_beats+=1
		if boot_age>=4.18: start_malice()

func _input(event):
	var key=event.keycode if event is InputEventKey and event.pressed and not event.echo else 0
	var click=event is InputEventMouseButton and event.button_index==1 and event.pressed
	if screen=="intrusion":
		if key==KEY_ESCAPE:
			twins.open()
			twins.show_page("home")
		elif boot_age>1. and (key in [KEY_ENTER,KEY_KP_ENTER] or click): start_malice()
		return
	if court and screen in ["win","lose"]:
		if finale>0:
			if key or click: finale=0.
			return
		if key in [KEY_ENTER,KEY_KP_ENTER] or (click and RETRY.has_point(event.position)):
			start_malice()
		elif key in [KEY_ESCAPE,KEY_BACKSPACE] or (click and RETREAT.has_point(event.position)): prepare()
		return
	if court and screen=="fight" and court.arrival>0:
		if event is InputEventMouseMotion: cursor_at=event.position
		if click or key in [KEY_ENTER,KEY_KP_ENTER]: court.arrival=0.
		if key not in [KEY_M,KEY_N,KEY_ESCAPE,KEY_TAB]: return
	super(event)

func encounter_help():
	if not court: return super()
	if phase==2: return "双卒轮流出招，金边标示出招方。击破一名后皇后提速，全灭解除 78% 减伤。"
	return "远程打红棋，近战打白棋。单机造成 15% 或多机合计 30% 伤害时换装，换装时均可攻击。"

func clean_flight():
	return (court!=null or run_kind!="") and not lab and lesson<0

func easy_boss():
	return not court.hard if court else super()

func fighter_radius():
	return (81. if phase==2 else 65.) if court else super()

func vulnerable_hp():
	if court and phase==1: return maxf(0.,boss_hp-court.max_life*Court.CORONATION)
	return super()

func rejects(source):
	return court!=null and court.rejects(source)

func strike(dmg,poise,ignore=false,hit_y=null,fire_hit=false,source="spell",shooter=-1):
	if not court:
		super(dmg,poise,ignore,hit_y,fire_hit,source,shooter)
		return
	if rejects(source):
		if court.last_lock<=0:
			court.last_lock=.39
			fx("impact",boss, Court.HUES[court.king.unit],93,.19)
		return
	if court.guarded():
		dmg*=.22
		poise*=.35
	var before=boss_hp
	super(dmg,poise,ignore,hit_y,fire_hit,source,shooter)
	if before>boss_hp:
		court.king.flash=.07
		var form=kit.form if shooter<0 else shooter
		if form==0 and zero_active(): form=5
		court.register_hit(form,before-boss_hp)

func mode_multiplier(f,source):
	if court: return 1.36 if court.switch_left>0 else 1.
	return super(f,source)

func laser_charging():
	if not court: return super()
	return court.traps.any(func(h): return h.owner==court.king.unit and h.kind in ["thread","beam"] and h.wait>0.)

func disrupt():
	if not court: return super()
	court.kill_orders(court.king.unit)
	court.take_turn(court.king,"wait",.76)
	court.king.dash=false

func simulate(dt):
	if court and court.arrival>0:
		court.arrival=maxf(0.,court.arrival-dt)
		return
	super(dt)

func encounter(dt,rushing,firing,pulsing,returning_fire):
	if not court:
		super(dt,rushing,firing,pulsing,returning_fire)
		return
	tactics_step(dt)
	court.tick(self,dt)
	update_shots(dt)
	court.thresholds(self)
	finish_battle()

func _draw():
	if screen=="intrusion":
		reset_view()
		material.set_shader_parameter("clock",real_t)
		intrusion()
		return
	super()
	if court and screen=="fight" and court.arrival>0:
		reset_view()
		var a=1.-court.arrival/1.55
		var c=Court.HUES[court.king.unit]
		var alpha=minf(1.,court.arrival*4.)
		var x=114.-153.*pow(1.-a,4.)
		draw_set_transform(Vector2(x,0))
		poly([-148,275,670,275,592,491,-148,491],Color("0d091e",alpha*.89))
		ln(-148,275,670,275,Color(c,.81*alpha),2.)
		ln(592,491,670,275,Color(GILT,alpha),2.)
		label(6,327,"M  ∀  L  I  C  E     /     "+("HARD" if court.hard else "EASY"),19,Color(GILT,alpha))
		label(4,399,"码丽丝   ·   镜中奇境",44,Color(WHITE,alpha))
		label(6,454,"红棋免疫近战   ◆   白棋免疫远程   ◆   优先击破兵卒",18,Color(c,alpha))
		reset_view()

func intro():
	if not court:
		super()
		return
	var win=screen=="win"
	var c=GILT if win else GLITCH_RED
	reset_view()
	box(0,0,1440,810,Color("080519c9"))
	panel(298,141,844,540,Color("140e26f6"),c)
	mid(720,215,"M  ∀  L  I  C  E    /    "+("HARD" if court.hard else "EASY"),21,c)
	suit(Vector2(720,291),35.,Court.HEART,c)
	mid(720,405,("红心解密" if phase==2 else "镜像清除") if win else "连接中断",53,WHITE,640)
	mid(720,476,"阶段  0%d       /       击破兵卒  %d       /       %.1f 秒"%[phase,court.units_down,t],20,ICE,720)
	for b in [RETREAT,RETRY]:
		var hot=b.has_point(get_local_mouse_position())
		panel(b.position.x,b.position.y,b.size.x,b.size.y,c if hot else NAVY,c)
		mid(b.get_center().x,b.position.y+40,"ESC    大厅" if b==RETREAT else "ENTER    再次挑战",20,INK if hot else WHITE)

func cat_icon(at,size,index,angle=0.,alpha=1.):
	draw_set_transform(at,angle,Vector2.ONE*size/512.)
	draw_texture_rect_region(SHEETS[3],Rect2(-256,-256,512,512),Rect2(index*512,512,512,512),Color(Color.WHITE,alpha))
	reset_view()

func intrusion():
	var elapsed=boot_age
	if elapsed<.82:
		twins.gate.draw(Vector2(-100,-100))
		box(0,0,1440,810,Color("130e2891"))
		panel(432,323,576,148,Color("061825fa"),MINT)
		mid(720,380,"口令正确",31,WHITE)
		mid(720,424,"MALICE    /    ACCESS GRANTED",18,MINT,480)
		box(453,452,534*minf(1.,elapsed/.62),3,MINT)
		return
	var u=elapsed-.82
	var beat=floori(u*15.)
	draw_texture_rect_region(INTRUSION,Rect2(-24,-18,1488,846),Rect2(0,165.+72.*sin(u*2.),1200,682),Color(.74,.69,.83))
	for i in 17:
		var y=fposmod(143.*i+121.*beat,810.)
		var h=2.+fposmod(i*27.+beat,24.)
		draw_texture_rect_region(INTRUSION,Rect2(-89+sin(i*8.+beat)*58.,y,1620,h),Rect2(0,166.+y*.82,1200,h*.87),Color(1.,.36,.62,.55))
	for i in mini(14,1+int(u*6.)):
		var x=32.+fposmod(i*421.,1018.)
		var y=25.+fposmod(i*177.,573.)
		var pop=clampf((u-i/6.)*8.,0.,1.)
		draw_set_transform(Vector2(x+25.*(1.-pop),y-13.*(1.-pop)))
		var c=GLITCH_RED if i%3 else Color("ff8b3e")
		box(9,10,382,140,Color("16071cb8"))
		box(0,0,382,140,Color("16081af3"))
		draw_rect(Rect2(0,0,382,140),c,false,2.)
		box(0,0,382,30,c)
		label(10,22,("ERROR    /    GWC - 06" if i%3 else "WARNING    /    0x07")+"      # %02d"%i,16)
		ln(357,8,369,21,WHITE,2)
		ln(357,21,369,8,WHITE,2)
		draw_polyline(PackedVector2Array([Vector2(16,108),Vector2(47,50),Vector2(78,108),Vector2(16,108)]),c,4.,true)
		mid(47,99,"!",33,c,35)
		label(96,75,["时间校验失败","检测到镜像进程","权限已被接管","欢迎掉进兔子洞"][i%4],21)
		label(96,110,["TIMEOUT","FORK  //  404","ACCESS DENIED","M∀LICE <P>"][i%4],16,c)
		reset_view()
	for i in 4:
		var a=clampf((u-.29-.43*i)*5.,0.,1.)
		if a<=0: continue
		var at=[Vector2(1185,228),Vector2(196,621),Vector2(716,425),Vector2(321,153)][i]
		cat_icon(at+Vector2(8.*sin(u*13+i),16.*sin(u*6+i)),[383.,288.,414.,208.][i]*(1.-pow(1.-a,3.)),(i+floori(u*2.3))%3,sin(u*7.+i)*.14)
	for j in 135: box(0,j*6,1440,1,Color("15061645"))
	if u>2.18:
		box(0,566,1440,101,Color("19051cee"))
		mid(720,635,"M  ∀  L  I  C  E     //     已接管频道",43,GLITCH_RED,1100)
	if u<.17: box(0,0,1440,810,Color(WHITE,.85-u*5.))
	if u>2.93: box(0,0,1440,810,Color(INK,clampf((u-2.93)*2.5,0.,1.)))

# Column breaks follow the tips of weapons, while each pin follows the sternum.
const COURT_CUTS=[[0,526,984,1536],[0,496,954,1536],[0,518,982,1536],[0,530,950,1536],
	[0,519,960,1536],[0,490,888,1536],[0,534,983,1536]]
const PINS=[
	[Vector2(257,204),Vector2(758,213),Vector2(1257,208)],
	[Vector2(267,707),Vector2(750,722),Vector2(1280,739)],
	[Vector2(243,222),Vector2(749,239),Vector2(1217,224)],
	[Vector2(276,764),Vector2(741,743),Vector2(1191,771)],
	[Vector2(241,218),Vector2(725,227),Vector2(1247,232)],
	[Vector2(248,753),Vector2(685,770),Vector2(1225,751)],
	[Vector2(241,196),Vector2(759,227),Vector2(1320,215)]]
const SIZE=[.435,.435,.326,.345,.343,.342,.515]

func suit(at,r,id,c):
	var x=at.x
	var y=at.y
	match id:
		Court.RED,Court.RABBIT,Court.HEART:
			disc(at+Vector2(-.37,-.25)*r,r*.54,c)
			disc(at+Vector2(.37,-.25)*r,r*.54,c)
			poly([x-r*.83,y+r*.023,x,y+r,x+r*.83,y+r*.023,x,y-r*.27],c)
		Court.CAT:
			for i in 3: disc(at+Vector2.from_angle(TAU*i/3.-PI/2)*r*.5,r*.45,c)
			poly([x,y,x-.47*r,y+r,x+.47*r,y+r],c)
		Court.HARE:
			poly([x-r*.87,y+.08*r,x,y-r,x+.87*r,y+.08*r,x,y+.42*r],c)
			for i in [-1,1]: disc(at+Vector2(i*.39,.2)*r,r*.47,c)
			poly([x,y,x-.4*r,y+r,x+.4*r,y+r],c)
		_:
			poly([x-r*.71,y,x,y-r,x+r*.71,y,x,y+r],c)

func dial(at,r,c,angle):
	ring(at,r,c,1.7)
	ring(at,r*.92,c,1.1)
	for j in 12:
		var u=Vector2.from_angle(j*TAU/12.)
		draw_line(at+u*r*.76,at+u*r*.92,c,1.8,true)
	for j in [1.,-.42]: draw_line(at,at+Vector2.from_angle(j*angle)*r*(.7 if j>0 else .49),c,2.,true)
	disc(at,3.,c)

func landscape(now):
	if not court:
		super(now)
		return
	var c=Court.HUES[court.king.unit]
	if court.switch_left>0: c=c.lerp(Court.HUES[court.previous],smoothstep(.18,1.36,court.switch_left))
	plasma(24,Vector2(720,405),1520,890,c)
	var origin=Vector2(908+28*sin(t*.16),307)
	dial(origin,294.,Color(GILT,.15),-t*.48)
	for i in 2:
		ring(origin,263.-i*24.,Color(c,.12),2.)
	for j in 12:
		var a=j*PI/6.+now*.056
		suit(origin+Vector2.from_angle(a)*211.,15.,j%7,Color(GILT,.17))
	for i in 17:
		var x=13.+fposmod(731.*i+t*(12.+i%5),1500.)
		var y=540.-fposmod(183.*i+t*(5.+i%11),670.)
		var sz=.52+sin(i*3.1)*.27
		draw_set_transform(Vector2(x,y),sin(i*6.+now*.31)*.68,Vector2.ONE*sz)
		draw_rect(Rect2(-48,-71,96,142),Color(c,.075))
		draw_rect(Rect2(-48,-71,96,142),Color(GILT,.15),false,1.7)
		suit(Vector2.ZERO,21.,i%7,Color(c,.2))
	reset_view()
	for i in 50:
		var at=Vector2(fposmod(i*1109.+t*9.,1440.),fposmod(i*347.-now*(19+i%30),811.))
		var k=.2+.17*sin(i+now*2.)
		box(at.x,at.y,4.+i%16,3.,Color(c,k))
		if i%4==0: plasma(4,at,34,17,Color(GILT,k))
	for i in 2:
		var x=17+1406*i
		ln(x,69,x,707,Color(GILT,.27))
		for j in 5: suit(Vector2(x,104+142*j),8.,j,Color(GILT,.64))

func sprite_piece(id,pose,at,face,angle,scale_by,tint,air=Vector2.ZERO,animate=false):
	var tex=SHEETS[id>>1]
	var start=COURT_CUTS[id][pose]
	var src=Rect2(start,512*(id%2),COURT_CUTS[id][pose+1]-start,512)
	var pin=PINS[id][pose]
	if scale_by<.008: return
	var k=SIZE[id]*scale_by
	var tr=Transform2D(angle,Vector2(-face,1.),0.,at)
	if animate:
		var tail=Rect2(pin+Vector2(33,-154),Vector2(src.end.x-pin.x-33.,241.))
		var hem=Rect2(src.position.x,pin.y+56.,src.size.x,src.end.y-pin.y-56.)
		wind_sprite(tr,130+id*3+pose,tex,src,pin,k,tint,[tail,hem],tr.basis_xform_inv(air),14.)
	else:
		draw_set_transform_matrix(tr.scaled_local(Vector2.ONE*k))
		draw_texture_rect_region(tex,Rect2(src.position-pin,src.size),src,tint)
	reset_view()

func token(at,id,angle,k,c):
	if k<.008: return
	draw_set_transform(at,angle,Vector2.ONE*k)
	match id:
		Court.RABBIT:
			disc(Vector2.ZERO,22.,Color("512c31"))
			dial(Vector2.ZERO,22.,GILT,t*6.)
			ring(Vector2(0,-26),5.,GILT,2.)
		Court.MOUSE:
			disc(Vector2.ZERO,17.,INK)
			ring(Vector2.ZERO,17.,GILT,2)
			ring(Vector2(16,-4),8.,GILT,2)
			poly([-11,3,-28,-13,-22,-16,-8,-7],GILT)
			ln(-11,-15,11,-15,GILT,4)
			disc(Vector2(0,-20),4,GILT)
			ln(-4,3,4,3,c,2)
		Court.HARE:
			ring(Vector2(-14,0),12,GILT,3)
			suit(Vector2(-14,0),7,id,c)
			ln(-2,0,33,0,GILT,5)
			ln(21,1,21,10,GILT,4)
			ln(29,1,29,7,GILT,4)
			poly([30,-6,42,0,30,6],c)
		Court.CAT:
			ring(Vector2.ZERO,19.,c,2.,.27,PI-.27)
			for side in [-1,1]:
				ln(side*6,-4,side*16,-9,c,3.)
				poly([side*11,13,side*8,9,side*7,17],WHITE)
		Court.HEART:
			poly([-13,-28,-6,-22,0,-32,6,-22,13,-28,10,-14,-10,-14],GILT)
			poly([-15,-13,0,-20,15,-13,11,5,0,27,-11,5],GILT)
			poly([-12,-11,0,-17,12,-11,9,3,0,21,-9,3],Color("5a113b"))
			suit(Vector2(0,-5),10,id,c)
			disc(Vector2(0,27),3.,GILT)
		Court.WHITE:
			poly([-18,-22,18,-22,22,5,0,32,-22,5],Color("c7edff"))
			poly([-14,-18,14,-18,17,3,0,25,-17,3],Color("34527a"))
			suit(Vector2.ZERO,12,id,c)
		_:
			disc(Vector2(0,-10),13.,INK)
			ring(Vector2(0,-10),13.,GILT,2)
			disc(Vector2(0,-10),9.,c)
			poly([-5,1,5,1,13,18,-13,18],Color("742046"))
			ln(-13,19,13,19,GILT,3)
			ln(0,21,0,30,c,3)
	reset_view()

# The back of every card bears the same gold wirework. The face turns
# edge-on at the release, before the next suit is exposed.
func foil_card(p,id,roll,flip,size,alpha):
	if size<.04 or alpha<.02: return
	var c=Court.HUES[id]
	var w=cos(flip*PI)
	draw_set_transform(p,roll,Vector2(maxf(absf(w),.046),1.)*size)
	for j in 3:
		var r=Rect2(-40.+3*j,-60.+3*j,80.-6*j,120.-6*j)
		draw_rect(r,Color([Color("140d2b"),GILT,c][j],alpha),j==0,1.5 if j else -1.)
	for side in [-1,1]:
		suit(Vector2(24,41)*side,6,id,Color(GILT,alpha))
	if w>0:
		suit(Vector2.ZERO,21.,id,Color(c,alpha))
		ring(Vector2.ZERO,28.,Color(GILT,.7*alpha),1.3)
	else:
		for i in [-1,1]:
			draw_set_transform(p,roll+i*.54,Vector2(maxf(absf(w),.046),1.)*size)
			draw_rect(Rect2(-17,-28,34,56),Color(GILT,alpha),false,1.6)
		suit(Vector2.ZERO,11.,id,Color(GILT,alpha))
	reset_view()
	if absf(w)<.23: gleam(p,58.*size,c,alpha*(1.-absf(w)/.23))

func royal_hand(p,id,old,u):
	var reveal=sin(PI*u)
	if reveal<.01: return
	for j in 7:
		var k=clampf((u-j*.024)*1.18,0.,1.)
		var theta=(j-3)*.61+1.3*(1.-k)
		var d=Vector2.from_angle(theta-1.57)
		var point=p+d*(73.+119.*sin(k*PI))
		foil_card(point,old if k<.43 else id,theta,1.-k*1.25,.92,clampf(sin(PI*k)*.92,0.,1.))
	for side in [-1,1]:
		var d=Vector2(side,.13).normalized()
		tracer(p+d*(139.+254.*u),p+d*62.,74.,Color(Court.HUES[id],reveal*.72))

func gambit(a,p,u):
	var id=a.unit
	var c=Court.HUES[id]
	var d=a.aim
	var n=d.orthogonal()
	if a.mode=="tell":
		match id:
			Court.RED:
				# Three ratcheting pincers, all pulled to a single point.
				for i in [-1,0,1]:
					var v=d.rotated(i*(1.22-.88*u))
					var at=p+v*(135.-36.*u)
					var path=PackedVector2Array([at+v.orthogonal()*17.-v*14.,at+v*17.,at-v.orthogonal()*17.-v*14.])
					draw_polyline(path,Color(c,u),4.,true)
					draw_line(at-v*9.,p-v*117.,Color(c,u*.51),1.4,true)
					suit(at,8.,id,Color(GILT,u))
			Court.WHITE:
				for side in [-1,1]:
					var at=p+n*side*(131.-47.*u)
					draw_line(at-d*68.,at+d*68.,Color(ICE,.71*u),1.4,true)
					for i in [-1,0,1]:
						var q=at+d*51*i
						feather(q,d.rotated(side*1.21),53.,11.,Color(c,.92*u))
			Court.HEART:
				for i in 5:
					var angle=(i-2)*.33
					var at=p+Vector2.from_angle(angle-PI*.5)*(153.-24.*u)
					foil_card(at,id,angle,1.-u,.5,u)
			Court.RABBIT:
				feather(p+Vector2.from_angle(-PI*.5+TAU*u)*97.,Vector2.from_angle(-PI*.5+TAU*u),51.,5,Color(GILT,.91))
			Court.CAT:
				for j in 6:
					var width=33.+13.*sin(j*7.+u*9.)
					var q=p+Vector2((83.+24.*sin(floor(u*11.)+j))*(1 if j%2 else -1),j*19.-55.)
					draw_line(q,q+d*width,Color(GILT,.61*u),3.)
			Court.MOUSE:
				for i in 3:
					var path=PackedVector2Array()
					for j in 13:
						path.append(p+Vector2(-45.+i*44.+sin(j*.65+u*8.)*11.,-j*8.-31.))
					draw_polyline(path,Color(GILT,u*.61),2.,true)
			Court.HARE:
				for j in [-1,1]: tracer(p-d*75.+n*109.*j,p+d*71.,29.,Color(c,u))
	elif a.mode=="cast" and a.dash:
		tracer(a.from,p,105.,Color(c,.89))
		for j in 4:
			var q=a.from.lerp(p,(j+.51)/4.)
			foil_card(q,id,.25+j*.61,u+.21*j,.36,.69*sin(PI*u))

func court_piece(a,minor):
	var id=a.unit
	var c=Court.HUES[id]
	var tell=a.mode=="tell"
	var cast=a.mode=="cast"
	var u=clampf(1.-a.left/a.span,0.,1.)
	var k=1. if not minor else smoothstep(.08,.46,a.age)
	var at=a.p+Vector2(0,4.*sin(t*3.+id))
	if not minor and court.arrival>0.:
		var enter=1.-court.arrival/1.55
		royal_hand(at,id,1-id,enter)
		draw_deal(at,id,enter,a.face)
		k=smoothstep(.21,.72,enter)
		if k<.021: return
	if minor and a.age<.59: draw_deal(at,id,a.age/.59,a.face)
	var bank=clampf(a.drift.y*.0003,-.31,.31)*-a.face+.042*sin(t*3.+id)
	if id==Court.RABBIT: bank+=.12*a.face*sin(a.age*8.61)
	if id==Court.MOUSE: bank+=.13*sin(a.age*2.7)
	if id==Court.HARE: bank+=.14*sin(a.age*5.4)
	if tell: bank+=.17*a.face*u
	if cast: bank-=.23*a.face*(1.-u)
	var pose=1 if tell else (2 if cast else 0)
	var ghost=id==Court.CAT and tell and a.move!=1
	var dazed=bool(a.stun) if minor else bool(cd("broken"))
	if dazed: bank+=a.face*.28+sin(t*36.)*.04
	if not minor and court.switch_left>0:
		var v=1.-court.switch_left/(2.55 if phase==2 else 1.47)
		var spin=smoothstep(0.,.67,v)
		var old=court.previous
		royal_hand(at,id,old,v)
		for i in 8:
			var theta=i*TAU/8.+spin*PI
			var loc=at+Vector2.from_angle(theta)*(64.+124.*sin(v*PI))
			token(loc,id if i%2 else old,theta-PI*.5,.96*sin(v*PI),c)
		if spin<.53: sprite_piece(old,0,at,a.face,spin*.58,1.-spin*.9,Color(WHITE,1.-spin))
		k=.3+.7*smoothstep(.28,.8,spin)
		bank-=.35*(1.-spin)
		plasma(4,at,390,390,Color(c,.8*sin(PI*v)))
		plasma(4,at,882,104,Color(c,.94*sin(PI*v)))
		if phase==2: coronation(at,v)
	if not dazed: gambit(a,at,u)
	if tell and a.dash:
		draw_line(a.from,a.goal,Color(c,.19),91.,true)
		draw_dashed_line(a.from,a.goal,c,2.,15.)
		ring(a.goal,41.,c,2.)
	for j in (2 if minor else (6 if id==Court.HEART else 4)):
		var theta=j*TAU/(2. if minor else (6. if id==Court.HEART else 4.))+t*.95
		var distance=(98. if minor else (161. if id==Court.HEART else 125.))+(22.*u if tell else 0.)
		var point=at+Vector2(cos(theta),sin(theta)*.78)*distance*k
		if tell: draw_line(at,point,Color(c,.34),1.7,true)
		token(point,id,(a.aim.angle() if id==Court.HARE else .3*sin(theta)),k*(.56 if minor else .78),c)
	if tell:
		ring(at,104. if not minor else 76.,Color(c,.37),2.)
		ring(at,104. if not minor else 76.,c,3.,-PI/2,-PI/2+TAU*u)
		if ghost:
			for side in [-1,1]: sprite_piece(id,2,at+Vector2(49.*side,102.*side)*u,a.face,bank,k,Color(c,.4))
	if not minor and court.warning:
		var next=1-id
		draw_arc(at,113.,-PI/2,-PI/2+TAU*court.warning,48,Court.HUES[next],4.,true)
		token(at+Vector2(0,-115),next,0.,.82,Court.HUES[next])
	if not minor and court.pawns:
		for pawn in court.pawns:
			draw_dashed_line(at,pawn.p,Color(GILT,.51),2.,9.)
		plasma(23,at,227,227,Color(GILT,.74))
	if id==Court.RABBIT and tell: dial(at,88.,Color(GILT,.65),-t*8.)
	if id==Court.HARE and tell: keyway(at+a.aim*74.,22.+17.*u,c,u)
	if id==Court.HEART:
		heart_frame(at,8.3+u*1.52 if tell else 8.1,Color(c,.75 if tell else .39))
		if cast: heart_frame(at,8.5+u*5.2,Color(GILT,(1.-u)*.87))
	if id==Court.MOUSE and not cast:
		for j in 3:
			var v=fposmod(t*.78+j*.333,1.)
			ring(at+Vector2(31+v*45.,-32.-57.*v),4.+v*7.,Color(c,1.-v),1.4)
	var tint=Color(1.68,1.57,1.72) if (a.flash>0 or (not minor and cd("flash"))) else Color.WHITE
	if ghost: tint.a=1.-.6*u
	sprite_piece(id,pose,at,a.face,bank,k,tint,a.drift,true)
	if cast:
		plasma(4,at+a.aim*70.,128*(1.-u),82*(1.-u),c)
		cast_signature(a,at,c,u)
	if minor:
		var y=at.y+99. if at.y<590 else at.y-107.
		if court.pawns.size()==2:
			var other=court.pawns[1-a.slot]
			if absf(at.x-other.p.x)<195. and absf(at.y-other.p.y)<255.:
				if at.y<other.p.y and at.y>153. and (at.x>650. or at.y>318.): y=at.y-107.
				elif at.y>=other.p.y and at.y<613.: y=at.y+99.
		var x=clampf(at.x,103.,1332.)
		box(x-83,y-22,166,30,Color("0e0c22da"))
		if court.pawn_turn==id: draw_rect(Rect2(x-83,y-22,166,30),GILT,false,1.8,true)
		mid(x,y-4,Court.NAMES[id]+("  ·  "+Court.SKILLS[id][a.move] if tell else ""),14,c,164)
		box(x-81,y+2,162.*maxf(0.,a.hp/a.max_hp),4,c)


func trap_art(h):
	var c=Court.HUES[h.owner]
	var k=clampf(1.-h.wait/h.delay,0.,1.)
	var fade=clampf(h.life/h.duration,0.,1.)
	if h.kind in ["beam","thread","key","claw"]:
		var d=h.p.direction_to(h.end)
		var normal=d.orthogonal()
		if h.active:
			draw_line(h.p,h.end,Color(c,.6*fade),2.*h.r,true)
			draw_line(h.p,h.end,Color(WHITE,fade),5.,true)
			for i in 17:
				var q=h.p.lerp(h.end,i/17.)+normal*h.r*sin(i*8.+t*42.)
				plasma(4,q,39,33,Color(c,fade))
		else:
			draw_line(h.p,h.end,Color(c,.1+.16*k),2.*h.r)
			draw_dashed_line(h.p,h.end,Color(c,.78),1.9,12.)
			for side in [-1,1]:
				var shift=normal*h.r*side
				draw_line(h.p+shift,h.end+shift,Color(c,.76),1.4,true)
			token(h.p.lerp(h.end,.07+.28*k),h.owner,d.angle() if h.kind=="key" else t*2.,.86,c)
		if h.kind=="claw":
			for i in [-1,1]: draw_line(h.p+normal*i*20,h.end+normal*i*20,Color(c,fade),3.,true)
	else:
		if not h.active:
			disc(h.p,h.r,Color(c,.15))
			ring(h.p,h.r,c,2.)
			ring(h.p,h.r+8.,GILT,2.3,-PI/2,-PI/2+TAU*k)
			match h.kind:
				"mirror": cat_icon(h.p,57.+14.*k,1+int(k>.6),sin(t*8.)*.21)
				"dial": dial(h.p,h.r*.85,GILT,t*9.)
				"portal": keyway(h.p,h.r,c,k)
				_: token(h.p,h.owner,.2*sin(t*4.),1.,c)
		else:
			plasma(4,h.p,h.r*4.,h.r*4.,Color(c,fade))
			ring(h.p,h.r,c,2.+2.*fade)

func dissolve_crown():
	if finale<=0: return
	var k=clampf(1.-finale/1.24,0.,1.)
	var id=court.king.unit
	var c=Court.HUES[id]
	var glow=sin(k*PI)
	var who=court.king
	var at=who.p
	var rise=smoothstep(.08,.81,k)
	for i in 9:
		var q=at+Vector2.from_angle(i*TAU/9.-k)*pow(k,.8)*(249.+i*29.)+Vector2(0,168.*k*k)
		foil_card(q,id,k*4.+i*.9,k*2.+i*.21,.94-.39*k,glow)
	for side in [-1,1]:
		var color=c if side<0 else Color("77eaff")
		sprite_piece(id,0,at+Vector2(side*rise*82.,-rise*51.),who.face,side*rise*.65,1.-rise*.67,Color(color,.69*(1.-rise)))
	sprite_piece(id,0,at-Vector2(0,rise*51.),who.face,rise*.4,1.-rise*.69,Color(WHITE,1.-rise))
	for j in 46:
		var dir=Vector2.from_angle(j*2.4+k*.24)
		var p=at+dir*pow(k,.68)*(128.+fmod(j*175.,407.))+Vector2(0.,76.*k*k)
		var color=Color(GILT if j%2 else c,glow)
		if j%3: box(p.x-9.,p.y,24.+j%16,4.+j%5,color)
		else: suit(p,13.+j%6,j%7,color)
	plasma(4,at,1100*glow,142*glow,Color(c,glow))
	for i in 2:
		ring(at,62.+pow(k,.69)*(220.+i*128.),Color(c,glow*.77),2.5)
	heart_frame(at,10.+rise*13.,Color(GILT,glow))

func ace_world():
	if not court:
		super()
		return
	if screen=="win":
		dissolve_crown()
		return
	for e in court.trails: sprite_piece(e.unit,2,e.p,e.face,0.,1.,Color(Court.HUES[e.unit],e.life*2.4))
	court_piece(court.king,false)
	for pawn in court.pawns: court_piece(pawn,true)
	for e in court.fallen: draw_deal(e.p,e.unit,e.life/.58,e.face,true)
	for h in court.traps: trap_art(h)

func ace_hud():
	if not court:
		super()
		return
	if screen=="win": return
	var a=court.king
	var id=a.unit
	var c=Court.HUES[id]
	var hint=["免疫近战  ·  以远程攻击","免疫远程  ·  以近战攻击",""][mini(2,id)]
	if phase==1: hint+="  /  "+("多机 30%" if court.mixed else "单机 15%")
	if id==Court.HEART: hint="红心加密  /  双重召唤"
	if court.warning: hint="即将切换   →   "+Court.NAMES[1-id]
	if court.switch_left>0: hint="红心加密中" if phase==2 and court.switch_left>1.2 else "切换硬直   ·   全攻击有效"
	if court.last_lock>0: hint="无效   /   "+hint
	if court.pawns.size()==2: hint="双卒轮攻  ·  皇后出招减缓     护卫 −78%"
	elif court.pawns: hint+="     护卫 −78%"
	panel(144,730,1152,63,Color("100b21f7"),c)
	suit(Vector2(176,753),11,id,c)
	label(199,759,"码丽丝  /  "+Court.NAMES[id],19)
	mid(609,759,hint,16,GILT if court.warning or court.switch_left>0 or court.pawns else c,410)
	if a.mode=="tell": mid(898,759,Court.SKILLS[id][a.move],16,c,156)
	else: mid(898,759,("HARD   " if court.hard else "EASY   ")+"0%d"%phase,15,ICE,156)
	bar(977,747,192,8,cd("broken")/break_duration() if cd("broken") else stagger/BREAK_LIMIT,GILT)
	mid(1231,759,"%.1f %%"%(100*boss_hp/court.max_life),19)
	boss_meter(166,766,1108,13,boss_hp/court.max_life,c,court.max_life)
	for j in range(court.waves,Court.SUMMON.size()):
		box(166+1108*Court.SUMMON[j],765,3,15,GILT)
	if phase==1: box(166+1108*Court.CORONATION,765,3,15,WHITE)
	if phase==1 and not court.switch_left:
		var progress=clampf(court.outfit_damage/court.change_target(),0.,1.)
		box(154,729,1132*progress,3,Court.HUES[1-id])


func card_soldier(m):
	var id=m.card_suit
	var c=Color("77d8ff") if m.ally else Court.HUES[id]
	var tell=not m.stun and m.fire<.82 and not m.ally
	var k=1.-clampf(m.fire/.82,0.,1.)
	if tell:
		if id==Court.HARE: dial(m.p,48.,c,t*3.)
		else:
			var axis=m.vector
			draw_dashed_line(m.p,m.p+axis*794.,Color(c,.6),1.5,10)
		ring(m.p,50.-7.*k,c,2.,-PI/2,TAU*k-PI/2)
	var beat=sin(m.age*7.)
	var fold=smoothstep(0.,.46,m.age)
	draw_set_transform(m.p,.095*beat-(1.-fold)*.57 if not tell else -.14*k,Vector2((1.-.09*absf(beat))*maxf(.04,absf(cos(fold*PI))),1))
	for side in [-1,1]:
		var x=side*13
		ln(x,22,x-3*side,37+4*beat*side,GILT,5)
		box(x-9,33+4*beat*side,14,8,INK)
		var y=6+side*6*beat-13*k
		ln(x,4,31*side,y,GILT,5)
		disc(Vector2(31*side,y),6,WHITE)
		if side==1:
			ln(35,y+25,35,y-36,GILT,3)
			poly([28,y-28,35,y-49,42,y-28,35,y-23],c)
	for j in 3:
		var r=Rect2(-22+j*2,-31+j*2,44-j*4,62-j*4)
		draw_rect(r,[INK,GILT,Color("ffefdc")][j])
	suit(Vector2(0,10),13.,id,c.darkened(.19))
	for side in [-1,1]: suit(Vector2(13*side,21*side),4.,id,INK)
	poly([-19,-14,0,-23,19,-14,14,-3,0,0,-14,-3],INK)
	for side in [-1,1]: ln(side*5,-9,side*11,-12,c,3)
	if m.stun or fposmod(m.age,2.)<.2:
		for j in 4:
			box(-28+sin(t*32.+j)*12,j*13-20,27,3,Color(c,.8))
	reset_view()
	bar(m.p.x-25,m.p.y-52,50,4,m.hp/m.max_hp,c)

func draw_suit_shot(s):
	var c=Court.HUES[s.suit]
	plasma(4,s.p,50.,50.,Color(c,.94))
	disc(s.p,11.,Color("1b0e29"))
	ring(s.p,10.6,Color(WHITE,.93),1.15)
	suit(s.p,8.,s.suit,c)
	if s.v==Vector2.ZERO: ring(s.p,15.,GILT,1.5,-PI/2,-PI/2+TAU*s.age/s.halt)


# Spell silhouettes stay distinct even where the suit colours are similar.
func heart_frame(at,k,c):
	var points=PackedVector2Array()
	for i in 81:
		var u=i*TAU/80.
		var s=sin(u)
		points.append(at+k*Vector2(16.*s*s*s,-13.*cos(u)+5.*cos(2.*u)+2.*cos(3.*u)+cos(4.*u)))
	draw_polyline(points,c,2.6,true)

func keyway(at,r,c,u):
	draw_set_transform(at,0.,Vector2(.65,1.34))
	disc(Vector2.ZERO,r,Color("090824c5"))
	ring(Vector2.ZERO,r,c,2.7)
	for side in [0.,PI]:
		var a=u*TAU+side
		ring(Vector2.ZERO,r+6.,GILT,2.,a,a+1.95)
		suit(Vector2.from_angle(a)*(r+6.),6.,Court.HARE,c)
	reset_view()
	disc(at-Vector2(0,r*.18),r*.21,GILT)
	var w=r*.2
	poly([at.x-w*.36,at.y-r*.1,at.x+w*.36,at.y-r*.1,at.x+w,at.y+r*.49,at.x-w,at.y+r*.49],GILT)

func draw_deal(at,id,u,face,returning=false):
	var c=Court.HUES[id]
	var z=clampf(u,0.,1.)
	var center=at+Vector2(109.*face,-111.)*pow(1.-z,2.)
	var opacity=1.-smoothstep(.49,.99,z)
	var theta=(1.-z)*face*.73
	var w=cos(PI*(1.-z)*1.41)
	draw_set_transform(center,theta,Vector2(maxf(.025,absf(w)),.55+.45*z))
	draw_rect(Rect2(-58,-85,116,170),Color("1a092c",opacity))
	draw_rect(Rect2(-58,-85,116,170),Color(GILT,opacity),false,2.2)
	draw_rect(Rect2(-52,-79,104,158),Color(c,opacity),false,1.3)
	for side in [-1,1]:
		suit(Vector2(side*38.,side*64.),9.,id,Color(GILT,opacity))
	suit(Vector2.ZERO,33.,id,Color(c,opacity))
	reset_view()
	if returning:
		sprite_piece(id,1,at,face,theta,z,Color(c,z*.68))
	for i in 22:
		var p=at+Vector2.from_angle(i*2.4+theta*3.)*(46.+(1.-z)*(68.+i%7*16.))
		box(p.x,p.y,5.+i%8,2+i%4,Color(c,sin(PI*z)))

func cast_signature(a,at,c,u):
	var id=a.unit
	var glow=Color(c,1.-u)
	match id:
		Court.RABBIT:
			dial(at,66.+u*66.,Color(GILT,1.-u),-19.*u)
			for j in 12:
				var d=Vector2.from_angle(j*PI/6.+u*.62)
				draw_line(at+d*(51.+u*67.),at+d*(80.+u*71.),glow,2.,true)
		Court.CAT:
			for j in 8:
				var p=at+Vector2(sin(j*31.+floorf(u*9.))*49.,j*21.-84.)
				box(p.x-67.,p.y,92.+j*9.,2.+j%3*2.,Color(c,.55*(1.-u)))
			for j in [-1,0,1]:
				var p=at+a.aim*78.+a.aim.orthogonal()*j*18.
				var start=a.aim.angle()-1.4+u*1.53
				ring(p,52.+u*17.,glow,4.,start,start+1.42)
		Court.MOUSE:
			for j in 11:
				var v=fposmod(j*.781+u,1.)
				var p=at+Vector2(sin(j*27.+u*4.)*(47.+v*42.),54.-178.*v)
				ring(p,4.+v*10.,glow,1.6)
				disc(p-Vector2(3,3),1.9,Color(WHITE,1.-u))
		Court.HARE:
			for side in [-1,1]:
				var dir=a.aim.rotated(side*(.32+.81*u))
				var p=at+dir*(47.+145.*u)
				draw_dashed_line(at,p,Color(GILT,1.-u),1.9,5.)
				token(p,id,dir.angle(),1.-u*u,c)
		Court.WHITE:
			for side in [-1,1]:
				var theta=a.aim.angle()+side*(u*2.95-1.41)
				ring(at,89.+19.*u,glow,6.,theta-.9,theta+.9)
		Court.RED,Court.HEART:
			for j in 7:
				var d=Vector2.from_angle(j*TAU/7.+u)
				suit(at+d*(92.+63.*u),10.+u*5.,id,glow)

func coronation(at,u):
	var glow=sin(PI*u)
	var c=Court.HUES[Court.HEART]
	heart_frame(at,13.+6.*u,Color(GILT,glow*.64))
	for j in 12:
		var theta=j*TAU/12.+u*1.76
		var p=at+Vector2(cos(theta),sin(theta)*.76)*(114.+glow*225.)
		draw_line(at,p,Color(c,glow*.4),1.7,true)
		suit(p,13.,Court.HEART,Color(GILT,glow))
	var x=clampf(at.x,260.,1180.)
	var y=clampf(at.y-191.,136.,513.)
	box(x-183.,y-29.,366.,52.,Color("1f071c",glow*.89))
	ln(x-180.,y+23.,x+180.,y+23.,Color(GILT,glow),2.)
	mid(x,y+7.,"Q  ♥    /    红 心 皇 后",25,Color(WHITE,glow),337)
