extends "res://campaign.gd"

# Decorative geometry is driven by the simulation clock and the current cast.
# Do not sample the combat RNG or queue delayed hits in the renderer.
const HORIZONS=[Color("ec9ca3",.48),Color("5762ae",.83),Color("fc8750",.62),
	Color("866bce",.89),Color("289b9b",.94),Color("5368ab",.95),Color("63ceff",.92)]

func feather(p,d,length_px,breadth,c):
	if breadth<.55 or length_px<1.5 or c.a<.012 or d.length_squared()<.1: return
	var n=d.orthogonal()*breadth
	var a=p-d*length_px*.43
	var b=p+d*length_px*.57
	draw_colored_polygon(PackedVector2Array([a,p+n,b,p-n*.76]),c)
	draw_colored_polygon(PackedVector2Array([a,p+n,b]),Color(c.lerp(WHITE,.71),c.a*.78))

func tracer(a,b,width,c):
	var d=b-a
	if d.length()<3. or width<2. or c.a<.01: return
	var n=d.normalized().orthogonal()*width*.5
	quad([a-n,b-n,b+n,a+n],36,c)

func gleam(p,r,c,k):
	if k<.012 or r<1: return
	plasma(4,p,r*3.,r*1.07,Color(c,.86*k))
	feather(p,Vector2.RIGHT,r*1.78,r*.046,Color(WHITE,.94*k))
	feather(p,Vector2.DOWN,r*.69,r*.035,Color(c,k))

func petal_flight(p,d,c,k,reach,count,sharp=false):
	if k<=0. or k>=1.: return
	var n=d.orthogonal()
	var a=sin(PI*k)
	for i in count:
		var l=reach*(.36+.64*fposmod(i*.618,1.))
		var v=sin(i*17.1+1.3)
		var q=p+d*(l*k)+n*v*(22.+l*.41)*sin(k*1.87)+Vector2(0,k*k*44.)
		var direction=d.rotated(.55*v if sharp else v+sin(k*5.3+i)*1.5)
		feather(q,direction,(36 if sharp else 19)+i%4*3,2.3+3.1*absf(cos(i+5.*k)),Color(c,a*.79))

var route_clock=0.
var route_travel=0.
var departed={}

func start_route(id,kind):
	route_clock=0.
	route_travel=0.
	super(id,kind)

func begin(use_preview=false):
	departed={}
	super(use_preview)

func simulate(dt):
	if run_kind:
		route_clock+=dt
		route_travel+=dt*(1. if arena==Arena.SWARM else .43)
	super(dt)

func resolve_pair():
	var fallen=pilot if boss_hp<=0 else partner
	var other=partner if boss_hp<=0 else pilot
	departed={"p":fallen.p,"id":fallen.id,"axis":fallen.axis,"end":other.p,"at":t}
	super()

func route_depth(now):
	material.set_shader_parameter("sector",chapter)
	var moving=arena==Arena.SWARM
	var after=maxf(0.,now-t)
	var clock=route_clock+after
	var drift=route_travel+after*.43
	material.set_shader_parameter("transit",drift)
	plasma(35,Vector2(720,405),1480,850,HORIZONS[chapter])
	var accent=TONES[chapter]
	match chapter:
		Stage.ROZE:
			# The outer defenses of Kama. Two cable spans scroll across the skyline.
			for j in 3:
				var x=fposmod(198.+j*928.-drift*93.,2784.)-585.
				var y=523.+15.*sin(j*12.)
				for side in [-1,1]:
					for n in 4:
						ln(x,y+n*23.,x+side*(381.-n*55.),718.,Color("22255073"),2.)
				poly([x-28,814,x-6,y,x+6,y,x+29,814],Color("262650b8"))
				gleam(Vector2(x,y),21.,GOLD,.51+.22*sin(clock*3.+j))
			box(-20,717,1480,12,Color("191d3f8c"))
			for i in 3:
				var v=Vector2(fposmod(i*103.-drift*103.+192.,2100.)-267,179.+i*28)
				tracer(v+Vector2(390,-55),v,9,Color("ffd5bb",.34))
		Stage.ZEKE:
			box(-20,-20,1480,850,Color("130c35",.26))
			for i in 48:
				var q=Vector2(fposmod(i*823.-clock*390.,1630.)-56.,fposmod(i*451.+clock*930.,1020.)-152.)
				draw_line(q,q+Vector2(-15,36)*(1.+i%4*.61),Color("99caec33"),1.)
			var pulse=fposmod(clock+.4,6.2)
			if pulse<.76:
				var k=1.-pulse/.76
				var q=Vector2(230.+827.*absf(cos(floor((clock+.4)/6.2)*3.7)),0.)
				for i in 14:
					var end=q+Vector2(sin(33.4*i)*92.-20.,31+i%3*8.)
					draw_line(q,end,Color(accent,.47*k),2.3,true)
					q=end
				plasma(4,q,720,1120,Color(accent,.24*k))
		Stage.HAMP:
			for i in 4:
				var at=Vector2(fposmod(640.+690.*i-drift*(39.+i*6.),2320.)-360.,144.+125.*(i%3))
				draw_set_transform(at,-.045,Vector2.ONE*(.44+.13*i))
				poly([-216,6,-167,-11,-45,-17,-7,-40,19,-40,37,-19,128,-19,194,-62,176,-6,132,12,-82,22],Color("27244594"))
				ln(-163,4,102,4,Color("f9a67899"),2)
				plasma(4,Vector2(157,-2),205,37,Color("ff8f54af"))
				reset_view()
			for i in 25:
				var q=Vector2(fposmod(731.*i-drift*137.,1540.)-30,fposmod(i*478.-clock*66.,914.))
				draw_line(q,q+Vector2(4+i%7,3),Color("ffba6c",.43+.25*cos(i+clock*2.6)),1.7,true)
		Stage.AZALEA,Stage.CAMELLIA,Stage.PAIR:
			shaft_depth(clock,drift,accent)
		Stage.SPECTRA:
			for i in 3:
				var p=Vector2(fposmod(253.+i*972.-drift*42.,2916.)-398,205.+i*186.)
				draw_set_transform(p,.25+i*.77,Vector2.ONE*(.32+.14*i))
				for side in [-1,1]:
					box(26.*side-75.+75.*side,-26,150,52,Color("111431c8"))
					for j in 6: ln(side*(27+j*29),-26,side*(27+j*29),26,Color("94a6ec62"),1.6)
				box(-27,-12,54,24,Color("080e23cf"))
				gleam(Vector2.ZERO,48,ICE,.52)
				reset_view()
	if moving and formation_clock<1.36:
		var k=formation_clock/1.36
		for i in 7:
			var p=Vector2(1770.-2300.*k+i*84.,95.+sin(wave_index*4.+i*.85)*61.+(488 if wave_index%2 else 0))
			var a=.35*sin(k*PI)
			feather(p,Vector2.LEFT,40,4.,Color(INK,a))
			tracer(p+Vector2(264,0),p,15,Color(accent,a))

func shaft_depth(clock,drift,c):
	var jade=chapter==Stage.CAMELLIA
	var twin=chapter==Stage.PAIR
	for j in 5:
		var x=fposmod(114.+j*463.-(drift*47. if not twin else 0.),2315.)-450.
		var y=fposmod(j*743.+drift*22,1018.)-198.
		if twin:
			box(x-17,-30,34,870,Color("12153188"))
			for side in [-1,1]:
				ln(x+side*21.,-30,x+side*21.,830,Color("578ac13e"),2.)
			# Braces passing the launch shaft, behind the running lights.
			for level in 3:
				var h=fposmod(level*436.+drift*121.,1308.)-350.
				poly([x+17,h,x+447,h,x+447,h+49,x+405,h+14,x+62,h+14,x+17,h+51],Color("111b367a"))
				ln(x+17,h,x+447,h,Color("8fd7ff38"),1.5)
				for m in 5:
					var q=x+57.+m*76.
					ln(q,h-9,q+34,h+13,Color("0c102654"),7.)
				for side in [x+24.,x+437.]:
					plasma(4,Vector2(side,h+7.),51.,14.,Color(c,.41))
			box(x-2,y-234,3,288,Color(c,.18))
			for i in 4:
				var h=fposmod(i*322.+drift*151.,1288.)-229
				poly([x-54,h,x-26,h-25,x+26,h-25,x+54,h,x+17,h-8,x-17,h-8],Color("1417319a"))
				ln(x-26,h-25,x+26,h-25,Color(MINT if j%2 else c,.42),2.)
		elif jade:
			# Offset capsule shells, dark supports and a current of ascending pollen.
			var r=69.+18*(j%3)
			box(x-r,-30,r*2,870,Color("09213970"))
			for side in [-1,1]:
				box(x+side*r-4,-30,8,870,Color("69f8e52b"))
				ln(x+side*r*.71,0,x+side*r*.71,810,Color("a5fff233"),2.)
			# Inactive airframes hang upside down in alternate coolant columns.
			if j%2:
				var v=fposmod(371.+j*177.+drift*22.,1150.)-148.
				for side in [-1,1]:
					var path=PackedVector2Array()
					for h in 15:
						var f=h/14.
						path.append(Vector2(x+side*(32.+sin(f*PI+clock*.21)*24.),v-156.+f*142.))
					draw_polyline(path,Color("041d3285"),3.,true)
				draw_set_transform(Vector2(x,v),.03*sin(clock),Vector2(.21,.21))
				draw_texture_rect_region(INTERCEPTOR,Rect2(-534,-341,855,887),Rect2(0,0,855,887),Color(.18,.34,.48,.43))
				reset_view()
				ln(x-r+4,v+32,x+r-4,v+32,Color("78ebe547"),1.6)
			for i in 7:
				var a=Vector2(x+sin(i*8.+clock*.47)*r*.69,fposmod(i*173.-clock*(29.+i*8.)+j*61.,911.)-30.)
				ring(a,3+i%6,Color(c,.23),1.2,.3,4.7)
				disc(a+Vector2(-2,-2),1.5,Color(WHITE,.42))
			for h in [y,y+509.,y-509.]:
				box(x-r-9,h,r*2.+18,23,Color("0e2037a6"))
				ln(x-r,h,x+r,h,Color(c,.48),2.)
		else:
			for side in [-1,1]:
				var path=PackedVector2Array()
				for i in 22:
					var f=i/21.
					path.append(Vector2(x+side*(66.+171.*sin(PI*f)*sin(f*3.+j)),y-f*606.))
				draw_polyline(path,Color("160e307d"),11.,true)
				draw_polyline(path,Color("a094e32b"),2.,true)
			draw_set_transform(Vector2(x,y),drift*.13*(1 if j%2 else -1))
			for i in 6:
				var d=Vector2.from_angle(i*PI/3.)
				var n=d.orthogonal()
				draw_colored_polygon(PackedVector2Array([d*65,d*114+n*68,d*181,d*145-n*17]),Color("1e144352"))
				draw_line(d*65,d*114+n*68,Color(c,.32),2.,true)
			ring(Vector2.ZERO,62.,Color(c,.18),4.)
			ring(Vector2.ZERO,182.,Color("21153983"),9.)
			for i in 18:
				var d=Vector2.from_angle(TAU*i/18.)
				draw_line(d*167.,d*181.,Color(c,.26),3.,true)
			plasma(4,Vector2.ZERO,196.,196.,Color(c,.23))
			reset_view()
	for i in 19:
		var p=Vector2(fposmod(733.*i,1470.),fposmod(i*311.+drift*(89.+i%5*35.),1020.)-70)
		plasma(4,p,14,63,Color(c,.35))

# Keep the opaque centre and its dark outline identical for every pellet.
# All chapter-specific fins trail behind it and are translucent.
func tracer_fins(s,tint):
	var p=Vector2.ZERO
	var r=s.radius
	if s.has("emitter"):
		var role=s.emitter.get("role","")
		if role in ["lance","fan","pod"]:
			plasma(36,Vector2(-2.1*r,0),5.*r,1.83*r,Color(tint,.68))
		elif role in ["spiral","relay"]:
			var off=sin(s.age*15.)*r
			draw_line(p,Vector2(-2.1*r,off),Color(tint,.78),2.5,true)
		elif role=="bloom":
			for side in [-1,1]:
				draw_line(p,Vector2(-2.*r,r*side),Color(tint,.66),2.3,true)
		return
	if arena in [Arena.ZEKE,Arena.HAMP]:
		plasma(36,Vector2(-2.45*r,0.),6.*r,r*2.46,Color(tint,.77))
		if arena==Arena.HAMP: box(-2.4*r,-.4*r,1.8*r,.8*r,Color(GOLD,.64))
	elif arena==Arena.AZALEA or (arena==Arena.ACE and chapter==Stage.PAIR and s.palette==1):
		for side in [-1,1]:
			feather(Vector2(-1.18*r,r*side*.54),Vector2.LEFT.rotated(side*.43),2.38*r,.28*r,Color(tint,.67))
	elif arena==Arena.ACE:
		if chapter==Stage.SPECTRA:
			var spin=s.age*4.3
			for j in 2: draw_arc(p,1.46*r,spin+PI*j,spin+PI*j+1.7,7,Color(tint,.77),1.6,true)
		else:
			var jade=chapter!=Stage.ROZE
			var theta=.47*sin(s.age*13.)
			feather(Vector2(-1.22*r,0.),Vector2.LEFT.rotated(theta),3.2*r,.53*r,Color(TONES[4 if jade else 0],.76))

func wreck(m,color,r,duration):
	var old=effects.size()
	super(m,color,r,duration)
	if effects.size()>old and m.has("role") and not m.has("card_suit") and not m.has("furn") and not m.get("module",false):
		effects.back().debris=DRONE_TINT.get(m.role,color)
		effects.back().tilt=m.get("bank",0.)

func airframe_debris(e,u):
	var k=sin(u*PI)
	if k<=.01: return
	for i in 6:
		var d=Vector2.from_angle(i*2.4+e.tilt)
		var at=e.p+d*sqrt(u)*(56.+(i%3)*37)+Vector2.DOWN*88.*u*u
		var axis=d.rotated(u*4.)
		feather(at,axis,27.,5.,Color(INK,k))
		draw_line(at,at+axis*12.,Color(e.debris,k),2.,true)
		tracer(e.p.lerp(at,.51),at,14.,Color(GOLD,.67*k))

# A drone's firing mechanism describes its actual pattern just before release.
func drone_ports(m,c):
	if m.ally or m.stun or m.fire>.61 or m.fire<0.: return
	var u=1.-m.fire/.61
	var a=smoothstep(.0,.42,u)*.86
	var d=m.p.direction_to(pos)
	if d==Vector2.ZERO: d=Vector2.LEFT
	var level=phase if arena!=Arena.SWARM else mini(4,wave_index)
	var story_wave=run_kind=="story" and arena==Arena.SWARM
	match m.role:
		"fan":
			if story_wave and chapter in [1,3,5]:
				for j in 4:
					for side in [-1,1]:
						var v=d.rotated(split_fan_angle(m,j)*side)
						tracer(m.p+v*31.,m.p+v*(43.+23.*u),6.,Color(c,a))
			else:
				var width=fan_width(level)
				for i in range(-width,width+1):
					var v=d.rotated(i*FAN_STEP)
					tracer(m.p+v*30.,m.p+v*(43.+23.*u),9.,Color(c,a))
		"bloom","spiral","relay":
			var lobes=3 if m.role=="spiral" else 2
			var offset=0.
			var arc=TAU
			if m.role=="bloom":
				if story_wave and chapter in [2,4,6]:
					lobes=3+chapter/2
				else:
					lobes=14+level*2
					offset=TAU*2./(16+level*2)
					arc=TAU-offset
			for i in lobes:
				var v=Vector2.from_angle(m.angle+offset+arc*i/lobes)
				var p=m.p+v*(38.+4.*sin(PI*u))
				feather(p,v,8.+13.*u,1.75 if lobes>8 else 3.,Color(c,a))
		"medic":
			for i in 3:
				var p=m.p+Vector2.from_angle(i*TAU/3.+u)*(59.-22.*u)
				box(p.x-6,p.y-1.5,12,3,Color(MINT,a))
				box(p.x-1.5,p.y-6,3,12,Color(MINT,a))
		"ram","lance","sniper":
			var v=m.vector
			for side in [-1,1]:
				var n=v.orthogonal()*side
				var p=m.p+v*(129.-57.*u)+n*(45.-25.*u)
				draw_polyline(PackedVector2Array([p-v*23,p,p-v*12-n*11]),Color(c,a),2.,true)

# One stroke for each axis of the iris. Flip the sweep when the shell is shed.
func iris_plates(at,u,c,opening=false):
	var k=1.-u if opening else u
	var a=sin(PI*u)
	if a<.008: return
	for j in 8:
		var z=TAU*j/8.+.68*(1.-k)
		var d=Vector2.from_angle(z)
		var n=d.orthogonal()
		var p=at+d*(95.+207.*pow(1.-k,2.))
		var q=p-d*50+n*12
		var f=p+d*74+n*26
		draw_colored_polygon(PackedVector2Array([q,p+n*39,f,p-n*11]),Color(c,.42*a))
		draw_polyline(PackedVector2Array([q,p+n*39,f]),Color(WHITE,.94*a),2.,true)
		draw_line(q,p+n*9,Color(c,.92*a),4,true)
		tracer(p+d*135.,p,29,Color(c,a))
		feather(p,d,37,6,Color(WHITE,.8*a))
	gleam(at,178,c,maxf(0.,1.-absf(k-.76)*5.))

func camellia_bud(p,r,c,k,turn_angle,opacity):
	# Three folded facets per leaf. The tips mark the eight shots from a seed.
	if opacity<.01: return
	for i in 8:
		var d=Vector2.from_angle(PI*.25*i+turn_angle)
		var n=d.orthogonal()
		var a=p+d*r*.18
		var b=p+d*r*(.52+.46*k)
		var z=a.lerp(b,.39)+n*r*.065
		var w=n*r*(.07+.059*k)
		draw_colored_polygon(PackedVector2Array([a,z+w,b,z-w]),Color(c,opacity*.37))
		draw_polyline(PackedVector2Array([a,z+w,b,z-w]),Color(c,opacity),1.6,true)
		draw_line(z,b,Color(WHITE,opacity*.85),1.7,true)

func linked_axes(a,b,k,opacity):
	if a.distance_to(b)<4.: return
	var axis=a.direction_to(b)
	var normal=axis.orthogonal()
	for j in [-1,1]:
		var path=PackedVector2Array()
		var c=TONES[Stage.AZALEA if j==1 else Stage.CAMELLIA]
		for i in 33:
			var f=i/32.
			path.append(a.lerp(b,f)+normal*sin(f*TAU*1.65-k*TAU)*sin(f*PI)*28.*j)
		draw_polyline(path,Color(c,opacity*.84),2.4,true)
		var q=path[clampi(int(32.*fposmod(k*j,1.)),0,32)]
		gleam(q,25,c,opacity)
		feather(q,axis,21,4.,Color(c,opacity))

func pilot_blades(a,p,k,c):
	var charging_now=a.state=="wind"
	var u=k if charging_now else 1.-k
	if a.state in ["wind","volley","strike"]:
		if a.move in ["刺突","追刃","合击","逆袈裟","断月","回锋"]:
			if charging_now:
				var dir=a.p.direction_to(a.end)
				var n=dir.orthogonal()
				for s in [-1,1]:
					var tip=p+dir*(98+19*u)+n*s*(86.-72.*u)
					tracer(tip-dir*196,tip,43.,Color(c,.94*u))
					feather(tip,dir,86,5.,Color(WHITE,u))
				gleam(p+dir*119.,38.,c,u*u)
			else:
				petal_flight(p,-a.axis,c,k,150,10,a.id!=Stage.ROZE)
		elif a.id==Stage.ROZE:
			# A split red ribbon from the rapier and loose cherry blossom petals.
			for side in [-1,1]:
				var path=PackedVector2Array()
				for i in 23:
					var f=i/22.
					var offset=sin(f*PI*1.52+t*4.)*side*47.*sin(PI*f)
					var at=p+a.axis*(79.-249.*f)+a.axis.orthogonal()*(offset+f*63.*side)
					path.append(at)
					if i%5==1: feather(at,a.axis.rotated(side*f*3.),21,5,Color(c,u*.94))
				draw_polyline(path,Color(c,.66*u),2.4,true)
			gleam(p+a.axis*74,65,c,u)
		elif a.id==Stage.CAMELLIA:
			camellia_bud(p,137,c,u,t*.6,u*.87)
		else:
			iris_plates(p,k,c,a.state!="wind")
	if a.state=="rush":
		var d=a.origin.direction_to(a.p)
		for side in [-1,1]:
			var n=d.orthogonal()*side
			tracer(a.origin+n*42.,a.p+n*13.,55 if a.id==Stage.ROZE else 81,Color(c,.89))
			for j in 4:
				var f=(j+.37)/4.
				feather(a.origin.lerp(a.p,f)+n*(25.+13.*sin(f*9.+k*6.)),d.rotated(.43*side),28.,3.,Color(c,.86))
		gleam(a.p+d*72.,51,c,.86)
	if a.state=="recover" and a.id==Stage.ROZE:
		petal_flight(p,-a.axis,c,k,132,7)

func reactor_wake(at,k,c,split):
	if k<.01 or k>.99: return
	var alpha=sin(k*PI)
	for i in 18:
		var d=Vector2.from_angle(i*TAU/18.+.17)
		var a=pow(k,1.6) if split else pow(1.-k,1.6)
		var dist=79.+(167.+i%5*31.)*a
		var q=at+d*dist
		tracer(at+d*(dist+157.*(-1 if split else 1)),q,29.+i%3*14,Color(c,.88*alpha))
		feather(q,d,53.-i%4*8,6,Color(WHITE,.73*alpha))
	gleam(at,235,c,alpha*.85)

func spectra_lens(at,u,death,charge):
	var hue=[TONES[6],Color("d881ff"),Color("ff724c")][clampi(phase-1,0,2)]
	if death>0.:
		reactor_wake(at,clampf((death-.32)*1.68,0.,1.),hue,true)
		return
	var gate=gate_time>0
	if gate: reactor_wake(at,u,hue,false)
	var k=sin(u*PI) if gate else charge
	if k<.01 and not breach: return
	# Iris around the launch axis opens into a solar corona at the last threshold.
	for i in 12:
		var theta=i*TAU/12.+t*.64+u*1.32
		var d=Vector2.from_angle(theta)
		var reach=165.+(1.-k)*70.+i%2*26.
		var a=at+d*reach
		var b=at+d*(reach+67.+phase*20.*(1-i%2))
		if breach>0:
			feather(a+Vector2(0,25.*sin(i+t*6.)),d.rotated(t*4.),39,5,Color(GOLD,.49*minf(breach*3.,1.)))
		else:
			tracer(b,a,34+19*k,Color(hue,.69*k))
			feather(a,d,26+14*k,5,Color(WHITE,.87*k))
			if phase==3: draw_line(a,b,Color(GOLD,k*.73),1.8,true)
	if gate and phase>1:
		for side in [-1,1]:
			var p=at+Vector2(-155,side*62)*(1.-smoothstep(.12,.84,u))
			var c=TONES[3 if side<0 else 4]
			gleam(p,118,c,k)
			tracer(p+Vector2(-362,side*190),p,68,Color(c,k))

# ZEKE's tensioned chain, opposed cutters and loss of control.
func tensile_chain(a,b,c,k):
	var d=a.direction_to(b)
	var span=a.distance_to(b)
	if span<11. or k<.01: return
	var n=d.orthogonal()
	var number=clampi(floori(span/18.),1,70)
	for i in number:
		var p=a.lerp(b,(i+.5)/number)
		var w=n*(5 if i%2 else 1.7)
		var v=d*10.
		draw_polyline(PackedVector2Array([p-v,p-v*.58+w,p+v*.58+w,p+v,p+v*.58-w,p-v*.58-w,p-v]),Color(c,k),2.,true)
		if i%3==1: draw_line(p-v*.5+w,p+v*.5+w,Color(WHITE,k),1.5,true)

func steel_wings(at,k,loss):
	var alpha=sin(PI*k)
	var c=RED if loss else Color("ffa2db")
	if alpha<.01: return
	for side in [-1,1]:
		for j in 5:
			var d=Vector2.from_angle((.24+j*.26)*side)
			var spread=1.-smoothstep(.16,.82,k)
			var r=97.+(spread if not loss else 1.-spread)*212.
			var q=at+d*r
			tracer(at+d*(r+219),q,47.,Color(c,alpha))
			feather(q,d,141.-j*13.,11.,Color(c,alpha))
			if loss:
				var axis=Vector2(-1.,side*.45).normalized().rotated(j*.19)
				var s=at+axis*(43.+210.*k)
				draw_line(s,s+axis*85.,Color(c,.64*alpha),2.4,true)
				feather(s,axis,43.,4.,Color(WHITE,alpha))
	gleam(at,183,c,alpha)

func steel_combat():
	if cd("broken"): return
	if cd("transforming"):
		steel_wings(boss,clampf(1.-cd("transforming")/.32,0.,1.),mode!=0)
	if special=="claw":
		tensile_chain(boss,boss.lerp(trace_end,clampf(1.-stage_time/.21,0.,1.)),GOLD,1.)
	elif capture:
		tensile_chain(boss,pos,RED,1.)
	if special=="scissor" or cd("scissor_snap"):
		var live=cd("scissor_snap")>0
		var u=1.-clampf(cd("scissor_snap")/.28 if live else stage_time/.96,0.,1.)
		for rot in [-.68,.68]:
			for side in [-1,1]:
				var d=Vector2.from_angle(rot)*side
				var p=scissor_point+d*340.
				if live:
					tracer(scissor_point,p,90,Color(RED,1.-u))
					gleam(scissor_point,96,RED,(1.-u)*.47)
				else:
					var q=p.lerp(scissor_point,u*u)
					feather(q,d,93.,11.,Color(RED,.91))
					tracer(p+d*47.,q,27,Color(RED,u))
	if cd("beam"):
		for ray in z_lasers:
			for j in 4:
				var tip=boss+ray*fposmod(j*394.+t*2420.,1576.)
				tracer(tip-ray*184.,tip,64,Color("ff5dd9",.79))

# A burst at the instant poise breaks, then small golden arcs that empty
# with the existing recovery clock. Kept underneath the player and shots.
func fracture_light():
	if not cd("broken") or screen not in ["fight","pause"] or arena==Arena.SWARM: return
	var span=break_duration()
	var u=clampf((span-cd("broken"))/.58,0.,1.)
	var r=133. if arena in [Arena.HAMP,Arena.ZEKE] else (163. if arena==Arena.ACE and chapter==Stage.SPECTRA else 90.)
	for side in [-1,1]:
		var theta=PI*.5*side
		var a=clampf(cd("broken")/span,0.,1.)*.53
		ring(boss,r,Color(INK,.75),6.,theta-.53,theta+.53)
		ring(boss,r,GOLD,3.,theta-a,theta+a)
		feather(boss+Vector2.from_angle(theta+a)*r,Vector2.RIGHT,15.,4.,WHITE)
	if u>=1.: return
	for i in 12:
		var d=Vector2.from_angle(TAU*i/12.)
		var at=boss+d*(r*.63+sqrt(u)*(101.+i%3*35.))
		tracer(boss+d*r*.51,at,44.,Color(GOLD,.82*(1.-u)))
		feather(at,d.rotated(u*4.3),43.,8.,Color(GOLD,sin(PI*u)))

func heavy_vents(p,k,c):
	var a=sin(PI*k)
	if a<.005: return
	for side in [-1,1]:
		for j in 4:
			var s=Vector2(-64+55*j,side*(88.+a*46.))
			var at=p+s
			var v=Vector2(.56,side).normalized()
			tracer(at+v*(159.+35.*j),at,66,Color(c,a))
			feather(at,v,76.,10.,Color(c,a))
			draw_line(at-v*21.,at-v*44.,Color(WHITE,a),2.,true)
	gleam(p,191.,c,a)

# Add lamps to the moving hardpoints, outside the core hit marker.
func hamp_hardpoints(now):
	if cd("broken") or cd("transforming")>.41: return
	var c=Color(MODE_COLOR[mode])
	var a=1.-smoothstep(.0,.41,cd("transforming"))
	match mode:
		1:
			if plating<=0: return
			var off=sin(now*2.2)*12.
			var tilt=.06*sin(now*3.)
			var pivot=boss+Vector2(-115.+off,18)
			# Each of the thirteen cells carries 100 points of shield.
			for j in 13:
				var row=j-6
				var p=pivot+Vector2(-61.+.86*row*row,row*21.).rotated(tilt)
				var load_cell=clampf(plating/100.-j,0.,1.)
				var path=PackedVector2Array()
				for i in 6: path.append(p+Vector2.from_angle(i*TAU/6.+tilt)*11.2)
				draw_colored_polygon(path,Color(INK,.68*a))
				path.append(path[0])
				draw_polyline(path,Color(c,a*(.24+.69*load_cell)),1.7,true)
				if load_cell>0:
					var glow=.5+.5*cos(now*4.3-j*.62)
					feather(p,Vector2.UP,15.,5.1,Color(c.lerp(WHITE,.7*glow),a*load_cell))
		2:
			var recoil=cd("salvo")/.4
			for side in [-1,1]:
				var mount=boss+Vector2(-9+recoil*31,side*130)
				var axis=mount.direction_to(pos)
				var tip=mount+axis*129.
				for s in [-1,1]:
					var n=axis.orthogonal()*s
					var p=tip+n*(17.+9.*recoil)
					feather(p,axis,30,3.,Color(c,a*.86))
					tracer(p,p+axis*recoil*95.,28.,Color(WHITE,recoil*a))
		3:
			for j in 3:
				var theta=now*1.34+j*TAU/3.
				var tip=boss+Vector2(187*cos(theta),144*sin(theta))
				var axis=boss.direction_to(tip)
				var k=fposmod(now*1.47+j*.33,1.)
				var q=tip.lerp(boss,.71*k)
				tracer(q+axis*39.,q,26.,Color(c,a*sin(PI*k)*.74))
				ring(tip,38.+3.*k,Color(c,.67*a),2.,theta,theta+4.36)

func heavy_unit(now):
	if arena!=Arena.HAMP:
		super(now)
		return
	if screen=="win":
		var k=clampf(1.-finale/1.24,0.,1.)
		for i in 13:
			var d=Vector2.from_angle(i*2.4)
			var p=boss+d*(65.+k*(190.+21.*(i%6)))+Vector2(0,279.*k*k)
			tracer(boss.lerp(p,.38),p,62,Color("ff9238",sin(k*PI)*.94))
		super(now)
		return
	if not cd("broken"):
		var c=Color(MODE_COLOR[mode])
		if cd("transforming"): heavy_vents(boss,1.-cd("transforming")/.82,c)
		if cd("rush") or cd("rush_warn"):
			for j in 9:
				var p=Vector2(fposmod(1160.-t*610.+j*133.,1160.),rush_y)
				for side in [-1,1]:
					var at=p+Vector2(0,side*54.)
					draw_line(at,at+Vector2(19,side*10.),Color(WHITE,.82),3.,true)
		if cd("battery") or cd("kickback"):
			for side in [-1,1]:
				var lift=sin(PI*cd("battery")/1.86)
				var muzzle_at=boss+Vector2(-30.,side*(79.+41.*lift))+Vector2(-163.,0.).rotated(-.48*lift)
				var q=muzzle_at+Vector2(-113,-260)
				tracer(q,muzzle_at,68.,Color(GOLD,.8*cd("kickback")/.16))
		if cd("pulse") or cd("windup"):
			var u=1.-clampf(maxf(cd("pulse")/PULSE_WINDUP,cd("windup")/1.35),0.,1.)
			reactor_wake(boss,u,c,false)
	super(now)
	hamp_hardpoints(now)

func az_world():
	if screen=="win":
		iris_plates(boss,clampf(1.-finale/1.24,0.,1.),AZ_FROST,true)
	elif az_state=="equip":
		iris_plates(boss,az_progress(),AZ_FROST)
	elif not cd("broken"):
		if az_state=="wind" and az_move in ["prism","gate","lotus","shield","orbit","echo"]:
			var u=az_progress()
			for i in (8 if phase==2 else 4):
				var d=Vector2.from_angle(TAU*i/(8 if phase==2 else 4)+u*1.8)
				var q=boss+d*(158.-67.*u)
				feather(q,d.orthogonal(),75.,9.,Color(AZ_FROST,u*.95))
				tracer(q-d.orthogonal()*99,q,33,Color(AZ_PINK,u*.93))
		elif az_state=="active" and az_move in ["chain","rush","shield"]:
			for side in [-1,1]:
				var n=az_aim.orthogonal()*side
				tracer(az_origin+n*42.,boss+n*37.,64,Color(AZ_PINK,.76))
	super()
