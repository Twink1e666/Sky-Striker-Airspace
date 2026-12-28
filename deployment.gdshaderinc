// The captured sequences use twelve cells per sheet. Wind and earth use
// the original full resolution art. All effects run on the cut-in timeline.
uniform float deploy_time = 0.0;
uniform int armor = 0;
uniform int deploy_frame = 0;
uniform sampler2D deploy_rig : filter_linear, repeat_disable;
uniform sampler2D illustration : source_color, filter_linear, repeat_disable;

vec3 deploy(vec2 uv, vec3 accent){
	float u=deploy_time;
	float enter=smoothstep(0.,.16,u);
	float burst=smoothstep(.10,.6,u);
	vec2 p=(uv-.5)*vec2(1.7,1.);
	float r=length(p);
	float phi=atan(p.y,p.x+.0001);
	float edge=abs(p.x);
	vec3 bg=vec3(.006,.012,.032);
	if(armor==5){
		int cell=deploy_frame%12;
		vec2 tile=vec2(float(cell%3),float(cell/3));
		vec2 st=(uv-vec2(.5,.36))*vec2(.88,1.02)*(1.+.06*(1.-enter))+vec2(.50,.427);
		vec3 film=texture(illustration,(tile+clamp(st,.002,.998))/vec2(3.,4.)).rgb;
		float ray=pow(noise(vec2(phi*43.,u*1.8)),4.);
		vec3 halo=vec3(1.,.58,.12)*(.23+ray)*exp(-2.8*r*r);
		float edge_fade=1.-smoothstep(.25,.378,abs(st.x-.5));
		// Follow the blade out to the right edge, excluding the turn counter.
		float sword=smoothstep(.16,.47,film.r-film.b*.66)*smoothstep(.68,.86,st.x)*smoothstep(.28,.48,st.y);
		float mask=max(edge_fade,sword);
		mask*=1.-smoothstep(.79,.84,st.x)*(1.-sword);
		mask*=smoothstep(.112,.19,st.y)*(1.-smoothstep(.765,.99,st.y));
		mask*=smoothstep(.075,.24,max(film.g,film.b)+u*.18);
		vec3 plate=mix(bg+halo,film,mask);
		plate+=vec3(1.,.88,.62)*.4*exp(-450.*(u-.22)*(u-.22));
		return mix(plate,bg,smoothstep(.70,.86,uv.y));
	}
	vec3 sprite;
	float coverage;
	float foreground=0.;
	if(armor==2 || armor==3){
		int cell=deploy_frame%12;
		vec2 offset=vec2(float(cell%3),float(cell/3));
		float zoom=1.+.065*(1.-enter)-.035*u;
		vec2 st=vec2((uv.x-.5)*.95,uv.y*1.26)*zoom+vec2(.5,.01);
		vec2 sample_uv=clamp(st,vec2(.001,.0025),vec2(.999,.9975));
		sprite=texture(illustration,(offset+sample_uv)/vec2(3.,4.)).rgb;
		vec2 key=vec2(float(deploy_frame%6),float(deploy_frame/6+6*(armor-2)));
		vec2 mask_uv=(key+sample_uv)/vec2(6.,12.);
		vec2 pixel=vec2(1./3456.,1./2880.);
		float solid=texture(deploy_rig,mask_uv).r;
		float feather=texture(deploy_rig,mask_uv+pixel*vec2(2.,0.)).r
			+texture(deploy_rig,mask_uv-pixel*vec2(2.,0.)).r
			+texture(deploy_rig,mask_uv+pixel*vec2(0.,2.)).r
			+texture(deploy_rig,mask_uv-pixel*vec2(0.,2.)).r;
		solid=solid*.50+feather*.125;
		// Discard the board, never multiply it back over the stage as a dark layer.
		// Only the pilot and weapons retain their original shadow detail.
		float light=max(sprite.r,max(sprite.g,sprite.b));
		float outside=0.;
		float halo=exp(-3.9*dot(p,p));
		float streak=pow(noise(vec2(phi*70.,4.)),4.);
		vec2 q=st*vec2(576.,240.);
		float pose=float(deploy_frame);
		vec3 hot=vec3(1.,.23,.025);
		if(armor==2){
			float flame=smoothstep(.38,.78,sprite.r)*smoothstep(.105,.29,sprite.g);
			float arc=smoothstep(.49,.91,sprite.g);
			outside=max(flame,arc);
			bg+=hot*halo*(.27+.23*burst+streak*.22);
			// Discard lava, including near the top row and outer corners.
			outside*=smoothstep(.045,.23,st.x)*(1.-smoothstep(.75,.92,st.x));
			// As the fire clears, the outer red glow contains the underlying floor.
			float late=smoothstep(16.,22.,pose);
			float core=smoothstep(170.,216.,q.x)*(1.-smoothstep(366.,415.,q.x));
			outside*=mix(1.,core,late);
			float metal=smoothstep(.025,.10,sprite.r-sprite.b);
			solid*=mix(smoothstep(.105,.205,light),1.,metal);
			solid*=max(smoothstep(33.,47.,q.y),smoothstep(.12,.24,sprite.g));
		}else{
			// No projection of the old summoning gate through the shield gaps.
			float water=smoothstep(.30,.76,sprite.b)*smoothstep(.12,.4,sprite.g);
			outside=water*smoothstep(5.,10.,pose)*smoothstep(50.,95.,abs(q.x-286.));
			float blue=smoothstep(.018,.085,sprite.b-sprite.r);
			solid*=max(blue,smoothstep(.16,.43,light));
			// Remove the cyan reflection at the inner edges of the opening plates.
			float crown=1.-smoothstep(98.,109.,q.y+min(12.,pose*1.5));
			float glint=smoothstep(.62,.9,sprite.g)*smoothstep(.09,.21,sprite.b-sprite.r);
			solid*=1.-crown*glint*(1.-smoothstep(36.,60.,abs(q.x-267.)));
			bg+=vec3(.022,.24,.62)*halo*(.48+streak*.29);
		}
		// The right-side dial and the top HUD never contribute, even during a flash.
		foreground=solid;
		float dial=smoothstep(29.,43.,distance(q,vec2(467.,171.)));
		float corner=1.-smoothstep(436.,470.,q.x)*(1.-smoothstep(50.,76.,q.y));
		float bottom=1.-smoothstep(206.,239.,q.y);
		coverage=max(solid,outside)*dial*corner*bottom;
	}else{
		vec2 st=(uv-vec2(.5,.45))*vec2(1.31,.737)*(.78+.22*enter-.075*u);
		st+=armor==1 ? vec2(.57,.324) : vec2(.50,.335);
		sprite=texture(illustration,clamp(st,.001,.999)).rgb;
		coverage=(1.-smoothstep(.2,.415,abs(st.x-.5)))*(1.-smoothstep(.57,.74,st.y));
	}
	float fade=smoothstep(.2,.58,r);
	float rays=pow(noise(vec2(phi*91.,r*2.-u*7.)),5.);
	float flash=exp(-12.*abs(u-.14));
	vec3 col=mix(bg+accent*.09,sprite,coverage);
	float behind=1.-.9*foreground;
	float intensity=(armor==2 || armor==3) ? .54 : 1.;
	col+=accent*(.06+1.3*rays)*intensity*behind*fade*(1.-smoothstep(.47,.95,r))*(1.-.65*burst);
	float band=0.;
	if(armor==2){
		// Outward flame plumes with torn, incandescent edges.
		float n=turbulence(vec2(edge*5.-u*9.,p.y*10.+u*3.));
		float y=abs(p.y+.22*sin(edge*5.-u*6.+sign(p.x))-.19*(n-.5));
		band=(1.-smoothstep(.0,.14,y))*smoothstep(.42,.7,n)*1.6;
		col+=vec3(1.,.12,.012)*band*behind*fade*sin(3.14159*u);
	}else if(armor==4){
		float cog=step(.25,fract(phi*3.8197+u*.65));
		float track=abs(r-.51+.04*sin(u*5.));
		band=exp(-120.*track)+cog*(1.-smoothstep(.013,.018,abs(track-.044)));
		col+=accent*band*.81;
	}else{
		float curl=phi*(armor==3 ? 3. : -2.)+r*9.-u*9.;
		float wave=abs(r-.55-.14*sin(curl));
		band=exp(-87.*wave)+.36*exp(-15.*wave);
		col+=accent*band*behind*fade*(.36+.46*sin(phi*5.+u*6.)+.42);
	}
	col+=mix(accent,vec3(1.),.6)*flash*(.21+.75*exp(-65.*abs(p.y)));
	col=mix(col,bg,smoothstep(.70,.89,uv.y));
	return col;
}

// Large art, a diagonal light shaft and fine CRT lines behind the hangar.
vec3 lobby(vec2 uv, float t){
	vec2 st=vec2((uv.x-.315)*1.52,(uv.y-.12)*.855)+vec2(sin(t*.25)*.005,cos(t*.3)*.006);
	vec3 figure=texture(illustration,clamp(st,.001,.999)).rgb;
	float diag=uv.x+uv.y*.55;
	float split=smoothstep(.44,.68,uv.x+.16*uv.y);
	vec3 black=mix(vec3(.007,.011,.024),vec3(.077,.028,.143),uv.y*uv.y);
	vec3 col=mix(black,figure*vec3(.89,.94,1.),split*smoothstep(-.008,.042,st.y));
	col+=vec3(.084,.18,.38)*(1.-smoothstep(.48,.95,uv.x))*exp(-6.*abs(diag-.75));
	col*=1.-.64*smoothstep(.73,1.03,uv.y);
	col*=.58+.42*smoothstep(0.,.2,uv.y);
	col+=vec3(.035,.084,.19)*step(.525,diag)*step(diag,.795);
	col+=vec3(.031,.05,.087)*step(.80,diag)*step(diag,.835);
	col+=vec3(.008,.011,.021)*sin(uv.y*1570.);
	return col;
}
