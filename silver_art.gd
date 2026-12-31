extends "res://silver_fx.gd"

const SILVER_HALL=preload("res://art/silver/gallery.png")
const THRONE=preload("res://art/silver/throne.png")
const MOON=Color("cdb5ff")

func castle_cover(rect):
	draw_texture_rect_region(THRONE,rect,Rect2(0,24,1672,837))
	draw_rect(rect,Color("140a3c5e"))
	plasma(4,Vector2(931,334),716,398,Color("ad99ffad"))
	silver_rig.pose(self,Castle.AXE,0,Vector2(801,286),-1.,.08,.717)
	silver_rig.pose(self,Castle.RAPIER,3,Vector2(1106,275),1.,-.09,.69)
	for i in 27:
		silver_rig.shard(self,Vector2(567+i*29,160+fposmod(78.1*i,292)),.68*i,4.+i%7,Color(MOON,.64))

func silver_lantern(x,h,now):
	var p=Vector2(x,h)
	var metal=Color("26203e")
	var gilt=Color("9c8aa2")
	ln(x,-25,x,h,metal,3.)
	for j in range(0,int(h)-19,11): ring(Vector2(x,j),3.8,gilt,1.1)
	draw_set_transform(p,.052*sin(now*1.43+x*.002))
	poly([-20,-6,-14,-16,-7,-16,0,-29,7,-16,14,-16,20,-6,11,20,0,36,-11,20],metal)
	poly([-14,-5,0,-12,14,-5,8,16,0,25,-8,16],Color("c29781"))
	poly([-9,-4,0,-10,9,-4,5,13,0,20,-5,13],Color("fff3cf"))
	for d in [-1,1]:
		ln(10*d,18,18*d,-6,gilt,2.)
		ln(0,-19,20*d,-6,gilt,2.)
		ring(Vector2(d*21,-9),6.,gilt,1.5)
	plasma(4,Vector2.ZERO,184,180,Color(1.,.66,.47,.44+.06*sin(now*4.2)))
	reset_view()

func silver_floor(distance):
	# Each row is projected about the same vanishing point. The nearest
	# edges move faster and light from the windows falls across the tiles.
	box(-32,684,1504,164,SILVER_INK)
	var offset=fposmod(distance,272.)
	var y=686.
	var k=.7
	for j in 4:
		var bottom=y+18.*pow(1.46,j)
		var next=k+(bottom-y)/147.
		for i in range(-9,12):
			var x=i*136.-offset
			var c=Color("686393") if (i+j)%2 else Color("292346")
			poly([720+x*k,y,720+(x+136.)*k,y,720+(x+136.)*next,bottom,720+x*next,bottom],c)
		ln(-35,y,1475,y,Color("d5c5ef86"),1.6)
		k=next
		y=bottom
	for j in 6:
		var x=fposmod(j*320.-distance*.7,1920.)-230.
		poly([x-64,686,x+64,686,x+112,841,x-132,841],Color("ddd4ff2b"))
	box(-32,684,1504,164,Color("0b102867"))

func landscape(now):
	if not castle:
		super(now)
		return
	var a=castle.age
	var s=castle.distance
	var mood=castle.mood
	var dx=fposmod(s*.7,1280.)
	for i in range(-1,3):
		var x=i*1280.-dx
		if x>1470 or x+1280.<-30: continue
		draw_texture_rect(SILVER_HALL,Rect2(x-1,-31,1282,721),false)
	box(-32,-32,1504,730,Color("08153779").lerp(Color("170e38a0"),mood))
	for j in 6:
		var x=fposmod(j*320.-dx+400.,1920.)-240.
		poly([x,61,x+73,61,x-112,685,x-227,685],Color("e4dcff0e"))
		plasma(4,Vector2(x-84,328),338,758,Color(.47,.66,1.,.119))
	silver_floor(s)
	for j in 4:
		var x=fposmod(j*529.-s*1.18+238.,2116.)-123.
		var height=68.+(j%2)*54.
		silver_lantern(x,height,a)
		var pts=PackedVector2Array()
		for k in 25:
			var f=k/24.
			pts.append(Vector2(x+529.*f,lerpf(height,190.-height,f)-64.+42.*sin(f*PI)))
		draw_polyline(pts,Color("151632c2"),4.,true)
		draw_polyline(pts,Color("bfb5d777"),1.,true)
	if castle.doors>0.:
		var u=smoothstep(0.,1.,castle.doors)
		var tint=Color("666598") if not castle.final_round else Color("865e9c")
		tint.a=u
		var scale_px=1.+.09*(1.-u)+.009*cos(a*.6)
		var r=Vector2(754.,426.)*scale_px
		var origin=Vector2(720.,405.)
		var corners=PackedVector2Array([origin-r,origin+Vector2(r.x,-r.y),origin+r,origin+Vector2(-r.x,r.y)])
		var uv=PackedVector2Array([Vector2(68.,0.),Vector2(69.,0.),Vector2(69.,1.),Vector2(68.,1.)])
		draw_polygon(corners,PackedColorArray([tint]),uv,THRONE)
		if castle.final_round:
			plasma(4,Vector2(720,146),750.,342.,Color(1.,.45,.8,.21*u))
		for side in [-1.,1.]:
			var candle=origin+Vector2(side*683.,-58.)*scale_px
			plasma(4,candle,150.,157.,Color(.34,.78,1.,(.41+.12*sin(a*7.+side))*u))
	for j in 64:
		var depth=.66+(j%6)*.29
		var pt=Vector2(fposmod(131.*j-s*depth-a*48.,1512.)-32.,fposmod(j*38.3+a*(16.+j%5*5.),852.)-22.)
		var alpha=.42+.29*sin(a*2.1+j)
		if j%4: disc(pt,.65+.55*depth,Color(SILVER_EDGE,alpha))
		else: silver_rig.shard(self,pt,j+a*2.,depth*4.,Color(MOON,alpha))
	if mood>.01:
		plasma(4,Vector2(718,52),1480,481,Color(.71,.4,.98,mood*.19))

func ace_world():
	if not castle:
		super()
		return
	if screen=="win":
		silver_rig.exit_pose(self,castle.main,false,1.-finale/1.24)
		return
	for e in castle.exits: silver_rig.exit_pose(self,e.a,e.flee,1.-e.left/1.08)
	for w in castle.spells:
		if not w.fired: silver_hazard(w)
	for m in mobs:
		if m.has("furn") and m.hp>0.: silver_furn_fx(m)
	for v in castle.ghosts:
		silver_rig.pose(self,v.id,2,v.p,v.face,silver_rig.lean_to(v.face,v.angle),silver_rig.SIZE[v.id],Color(Castle.HUES[v.id],v.left*1.56))
	if castle.main: silver_rig.fighter(self,castle.main)
	if castle.sister: silver_rig.fighter(self,castle.sister)
	for m in mobs:
		if m.has("furn") and m.hp>0.: silver_rig.furniture(self,m)
	for w in castle.spells:
		if w.fired: silver_hazard(w)

func silver_meter(a,x,w,value,limit,primary):
	var c=Castle.HUES[a.id]
	var text=Castle.NAMES[a.id]
	var line=""
	if a.state=="enter": line="开幕"
	elif a.state in ["tell","fall","dash","release"]: line=a.move
	if line and a.move in Castle.ROYAL.values() and a.state!="recover":
		line+="   %d / %d"%[a.step+1,2 if a.id==Castle.AXE else 4]
	if primary and cd("broken"): line="失衡"
	label(x,758,text,20,WHITE)
	if not castle.sister:
		bar(x+w-327,747,181,8,cd("broken")/break_duration() if cd("broken") else stagger/BREAK_LIMIT,GOLD)
		mid(x+313,758,line,18,c,224)
	else: mid(x+215,758,line,16,c,158)
	label(x+w-108,758,"%.1f %%"%(100.*value/limit),18,c,108,HORIZONTAL_ALIGNMENT_RIGHT)
	if primary: boss_meter(x,768,w,11,value/limit,c,limit)
	else: bar(x,768,w,11,value/limit,c)

func ace_hud():
	if not castle:
		super()
		return
	if screen=="win": return
	var room=castle.room
	var tint=MOON if castle.road else Castle.HUES[castle.main.id]
	panel(144,728,1152,66,Color("100f26f5"),tint)
	label(169,756,"训练" if lab else "0%d   /   07"%(room+1),16,tint)
	label(270,756,Castle.ROOMS[room],18,WHITE)
	ln(171,774,331,774,Color("776c98"),1.8)
	for j in 7:
		silver_rig.shard(self,Vector2(171+j*26.7,774),PI*.5,10. if j==room else 6.,tint if j==room else WHITE if j<room and not lab else Color("6d668b"))
	ln(367,741,367,782,Color("554e76"),1.)
	if castle.road:
		var length=Castle.TRAVEL[room]
		label(391,758,"躲避机关，穿过回廊",19)
		var name="家具击破   %02d"%castle.pieces
		for w in castle.spells:
			if w.owner<0 and not w.fired:
				name=Castle.DEVICE_NAMES[Castle.DEVICES.find(w.kind)]
				break
		mid(850,757,name,17,GOLD)
		label(1081,757,("循环训练" if lab else "抵达前方门扉")+"    %.1f 秒"%maxf(0.,length-castle.round_age),17,ICE,193,HORIZONTAL_ALIGNMENT_RIGHT)
		bar(391,768,883,11,castle.round_age/length,tint)
	elif castle.sister:
		silver_meter(castle.main,391,422,boss_hp,castle.maximum,true)
		silver_meter(castle.sister,852,422,castle.sister.hp,castle.sister.max_hp,false)
	else:
		silver_meter(castle.main,391,883,boss_hp,castle.maximum,true)

func intro():
	if not castle:
		super()
		return
	reset_view()
	var win=screen=="win"
	var c=MOON if win else RED
	box(0,0,1440,810,Color("060520da"))
	panel(296,151,848,516,Color("110d29ec"),c)
	mid(720,219,"恶魔城堡的陷阱    /    "+("EASY" if easy_mode else "HARD"),22,c,560)
	silver_rig.portal(self,Vector2(720,302),.43,c,51.)
	mid(720,425,"白银城破晓" if win else "迷失城中",49,WHITE)
	mid(720,487,"%s      /      首领击破   %d / 6      /      家具   %d      /      %.1f 秒"%[Castle.ROOMS[castle.room],castle.defeated,castle.pieces,t],20,ICE,783)
	for b in [RETREAT,RETRY]:
		var hot=b.has_point(get_local_mouse_position())
		panel(b.position.x,b.position.y,b.size.x,b.size.y,c if hot else NAVY,c)
		mid(b.get_center().x,b.position.y+40,"ESC    大厅" if b==RETREAT else "ENTER    再次挑战",20,INK if hot else WHITE)
