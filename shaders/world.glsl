// The same rider texture is sampled on the road, in its reflection and
// for the other riders in the final formation.
vec4 bird(vec2 uv){
    uv=uv/4.6+.5;
    vec4 c=texture(img,uv);
    float a=c.a;
    float edge=0.;
    if(ink+lcd>0.){
        for(float j=0.;j<8.;j++){
            float v=texture(img,uv+dir(j*pi*.25)*(.00246+.0031*lcd)).a;
            if(max(a,v)>.3)edge=max(edge,abs(v-a));
        }
    }
    float m=smoothstep(.03,.19,a);
    float line=smoothstep(.028,.052,edge)*sat(ink+lcd);
    return vec4(mix(c.rgb,black,line),max(m,line));
}


// Shoreline, rendered in successively more elaborate materials.
vec3 dusk=vec3(.11,.028,.25), pink=vec3(1,.052,.57);
float sunRay(vec2 p){
    float a=atan(p.y,p.x)/tau*13.;
    float d=length(p);
    return min(d-.078,max(abs(d-.123)-.026,abs(fract(a)-.5)*.056-.0026));
}
vec3 palms(vec2 p,vec3 sky){
    for(float j=0.;j<2.;j++){
        float x=p.x+(t-25.)*(.194+j*.279)+.59-j*1.21;
        float id=floor(x*.7+.5);
        float h=rand(vec2(id,j));
        vec2 q=vec2(x-id/.7,p.y+.137)/( .39+j*.199+.21*h);
        float wind=.15*cos(h*42.+t*.73);
        float trunk=abs(q.x-wind*q.y*q.y)-.039+.022*q.y;
        vec2 b=q-vec2(wind,1);
        float leaves=1.;
        for(float k=0.;k<12.;k++){
            float l=k*2.4+wind;
            vec2 v=vec2(b.x*sign(sin(l)),b.y);
            float f=v.x/(.31+.29*hash(k+23.));
            float m=sin(l*3.1)*.84+.5;
            float y=v.y-v.x*(m-f)+.016*sin(14.*f+t*4.)*f;
            float slit=fract(f*15.+y*4.);
            float width=.075*sin(pi*f)*(.46+.54*smoothstep(.04,.31,slit));
            leaves=min(leaves,max(abs(y)-width,max(-f,f-1.)));
        }
        vec3 green=vec3(.026,.085,.092)+.07*j+vec3(.067,.064,0)*sin(103.*b.y+22.*b.x);
        vec3 bark=vec3(.23,.135,.129)*(.64+.17*sin(139.*q.y)+.4*step(wind*q.y*q.y,q.x));
        float tree=min(leaves,max(trunk,abs(q.y-.5)-.5));
        sky=mix(sky,leaves<trunk?green:bark,coast*(1.-smoothstep(-.002,.005,tree)));
    }
    return sky;
}

vec3 landscape(vec2 p){
    float x=p.x,y=p.y;
    float advance=leg*1.292;
    float hue=S(10.55,11.44);
    float alive=smoothstep(5.36,6.65,ride);
    float grid=S(15.,17.);
    float tropic=S(21.,23.);
    vec2 sun=mix(vec2(.614,.266),vec2(.332,.114),grid);
    sun+=tropic*vec2(.126*cos(t*.62),.031);
    vec2 s=p-sun;
    float d=length(s);
    vec3 paper=mix(white,vec3(1,.853,.093),1.-smoothstep(-.001,.001,sunRay(s)));
    float scroll=x+advance*.216;
    float grass=abs(y-road-.0012*sin(scroll*57.))-.002;
    vec2 tuft=vec2(fract(scroll*2.34)-.5,y-road);
    grass=min(grass,stroke(vec2(abs(tuft.x),tuft.y),vec2(0),vec2(.031,.018))-.0019);
    paper=mix(paper,vec3(.143,.69,.228),1.-smoothstep(-.001,.001,grass));
    if(alive==0.)return paper;
    float horizon=-.062;
    float fog=exp(-abs(y-horizon)*4.5);
    vec3 col=mix(vec3(.032,.014,.152),vec3(.424,.047,.68),fog);
    col=mix(col,vec3(.76,.936,1)-y*.44,lcd);
    col+=vec3(.42,.075,.19)*exp(-abs(y+.01)*9.)*grid;
    if(tropic>0.){
        vec3 sky=mix(vec3(.129,.492,.736),vec3(1,.747,.503),pow(sat(1.-y*1.86),1.48));
        col=mix(col,sky,tropic);
    }
    float clouds=fbm(vec2(x+t*.049,y*2.45)*4.);
    col=mix(col,mix(vec3(.85,.65,.6),white,smoothstep(.61,.71,clouds)),(tropic*.69+lcd)*smoothstep(.555,.634,clouds));
    col+=hue*(1.-tropic)*stars(p*23.+t*.112)*(1.6+beat);
    // Sunrise through the moving copper slats.
    float radius=.079+.148*grid-.19*tropic;
    float stripe=smoothstep(.0,.04,fract(y*35.)-.64*sat(.79-3.54*y));
    vec3 light=mix(vec3(1,.104,.369),vec3(1,.953,.173),sat(.46+2.7*s.y));
    col+=vec3(1,.304,.104)*(.65+.09*beat)*exp(-d*6.)*grid;
    col=mix(col,mix(light,vec3(1,.998,.906),tropic),(1.-smoothstep(radius,radius+.002,d))*mix(1.,stripe,wire));
    // Parallax ridge layers and copper bars.
    if(retro>0.){
        for(float j=0.;j<6.;j++){
            float bar=abs(y-.21-.149*sin(3.*t+j*.39+.73*x));
            col=mix(col,spectrum(1.+j*1.17+t)*(.53+.63*cos(bar*105.))+.1,retro*step(bar,.018));
        }
    }
    for(float j=0.;j<3.;j++){
        float u=x*(3.+j)+t*(.092+.101*j);
        float f=fbm(vec2(u,6.+j));
        float mt=(f-.29)*(.64-.091*j)*(.39+.61*abs(sin(x*2.64-.76)))-.078*j;
        mt=mix(mt,mt*.324-.015,tropic);
        vec3 ridge=mix(vec3(.34,.21,.56),vec3(.042,.034,.146),j*.47);
        ridge+=vec3(.45,.41,.625)*snow(y-mt,.061)*retro;
        ridge=mix(ridge,vec3(.402,.494,.533)+.118*(1.-j)+.18*f,tropic);
        float mesh=abs(fract(u*4.)-.5);
        float crossbar=abs(fract((mt-y)*31.)-.5);
        float line=min(mesh,crossbar);
        ridge=mix(ridge,vec3(.034,.009,.124)+ice*(.83*exp(-16.*line)+.66*exp(-352.*abs(mt-y))),wire);
        col=mix(col,ridge,smoothstep(0.,.003,mt-y));
    }
    if(y<horizon){
        float depth=horizon-y;
        float uv=x/(depth+.023);
        float waves=noiseAt(vec2(uv*.78,3./(depth+.01)+t*1.62));
        float path=exp(-abs(s.x+depth*(waves-.5))*6.);
        vec3 water=mix(vec3(.085,.163,.527),vec3(.016,.407,.54),tropic)*(.74+.57*waves);
        water+=path*mix(pink,vec3(1,.717,.328),tropic)*(.27+1.24*smoothstep(.48,.692,waves));
        col=mix(col,water,1.-wire);
    }
    if(tropic>0.)col=palms(p,col);
    // Perspective road. The same coordinates drive the tile map, chequers,
    // luminous grid, tarmac grain, lane dashes and the coastal barrier.
    float edge=mix(road+.012,-.163,hue);
    edge=mix(edge,horizon,wire);
    float depth=max(.001,horizon-y);
    vec2 tile=vec2(x,.313)/depth+vec2(advance*.76,0);
    if(y<edge){
        vec2 f=abs(fract(tile)-.5);
        float l=min(.5-f.x,.5-f.y);
        vec3 checker=mix(vec3(.155,.077,.374),vec3(.983,.773,.98),mod(dot(floor(tile),vec2(1)),2.));
        vec3 street=mix(vec3(.153,.03,.287),checker,smoothstep(.05,.42,depth));
        vec3 highway=vec3(.077,.008,.159)+pink*(.9*exp(-59.*l)+.25*exp(-12.*l)+.26*exp(-abs(x-sun.x)*4.));
        street=mix(street,highway,wire);
        if(tropic>0.){
            float grain=noiseAt(tile*121.)+.61*noiseAt(tile*18.);
            vec3 tar=vec3(.186,.181,.227)+grain*.099;
            tar+=vec3(.37,.191,.106)*exp(-abs(s.x)*3.2);
            if(abs(y+.193)<.004||abs(y+.44)<.009&&fract(tile.x*.29)<.62)
                tar+=vec3(.67,.52,.33);
            tar*=.75+.25*smoothstep(.28,.35,fract((scroll+y)*.48));
            street=mix(street,tar,tropic);
        }
        vec2 bricks=fract(vec2(scroll,y)*vec2(9,19));
        float b=.15+.16*step(.6,bricks.y)+.137*step(.23,bricks.x)+.31*step(road-.024,y);
        col=mix(vec3(b),street,hue);
    }
    if(tropic>0.){
        float fence=min(max(abs(fract(x*4.2+advance*.77)-.5)-.023,abs(y+.105)-.058),min(abs(y+.092),abs(y+.124))-.006);
        col=mix(col,vec3(.214,.142,.16)+.27*smoothstep(-.003,0.,fence),tropic*(1.-smoothstep(0.,.0018,fence)));
        col+=vec3(1,.509,.220)*tropic*(.29*exp(-6.*d)+.009/(d+.018));
    }
    return mix(paper,col,alive);
}


// 4x6 home-made bitmap capitals, one nibble per row.
float scrollText(vec2 p){
    p.x+=t*.369;
    p.y-=.318+.049*sin(p.x*7.+t*4.);
    ivec2 cell=ivec2(floor(vec2(p.x,-p.y)*51.));
    cell.y+=3;
    int x=int(mod(float(cell.x),6.));
    if(cell.y<0||cell.y>=6||x>=4)return 0.;
    int bits=int[8](8972702,16289423,16287880,14959694,7899271,10090902,10075097,4912416)[int(mod(floor(p.x*8.5),8.))];
    return float((bits>>(4*cell.y+3-x))&1);
}

vec2 orbit(float i,float u){
    float angle=i*1.257+u*(1.12+.107*i)+.161*u*u;
    vec3 orbit3=vec3(dir(angle)*(.746-.068*u),0);
    orbit3.yz=rot(.961+.252*sin(i*1.72))*orbit3.yz;
    return rot(.34+.37*cos(i*4.))*orbit3.xy/(1.-.39*orbit3.z);
}
vec3 formation(vec2 p,vec3 color){
    float u=t-55.;
    float lock=S(54.,56.6);
    float decay=1.-S(59.3,62.76);
    for(float i=0.;i<5.;i++){
        vec3 tint=mix(spectrum(i*2.7+4.),ruby,S(58.,62.));
        vec2 head,old;
        float trail=9.;
        float speed=.78+.15*sin(i*29.);
        for(float j=0.;j<22.;j++){
            float phase=u-j*.031;
            float x=phase*speed+4.99-i*1.307;
            vec2 point=mix(vec2(x,.297*cos(i*4.2)+.174*sin(x*2.15+i)),orbit(i,phase),lock);
            if(j==0.)head=point;
            else trail=min(trail,stroke(p,old,point)+.00031*j);
            old=point;
        }
        color+=decay*tint*(1.73*exp(-trail*332.)+.397*exp(-trail*51.));
        vec2 v=p-head;
        float scale=(.046+.016*sin(i+u))*(1.-.71*S(56.,63.));
        vec4 b=bird(rot(-.27*cos(head.x*3.+i)-lock*(u+i))*v/scale);
        color=mix(color,b.rgb*(tint+.46),b.a*decay);
    }
    return color;
}
void main(){
    vec2 p=screen();
    float pixel=smoothstep(5.43,6.52,ride)*(1.-S(15.,16.84));
    float rows=146.+101.*S(10.65,11.46);
    p=mix(p,(floor(p*rows)+.5)/rows,pixel);
    float zoom=.216-.038*wire*S(16.,21.)+.007*coast;
    vec2 center=vec2(-.155*smoothstep(15.,17.,ride),road+1.466*zoom);
    if(t>=63.&&t<78.55){
        frag=vec4(horizon(p),0);
        return;
    }
    float resume=S(78.55,81.89);
    float launch=S(28.7,31.2)*(1.-resume);
    if(t>=78.55&&resume<1.){
        zoom=mix(.58,.216,resume);
        center=mix(-pupil*zoom,vec2(0,road+1.466*zoom),resume);
        launch=0.;
    }
    float chase=band(30.,40.);
    zoom*=1.-.327*chase+.048*sin(t*3.)*flying;
    center=mix(center,vec2(.124*sin(t*1.52),-.061+.064*cos(t*2.39)),launch);
    float bend=launch*sq(p.x+.18);
    float gate=smoothstep(.03,1.,launch*1.71-.73*length(p)+.056*sin(37.*length(p)));
    vec3 col=black;
    float space=smoothstep(43.7,46.6,t);
    if(gate<1.){
        float saved=t;
        t=ride;
        col=landscape(saved<75.||resume==1.?vec2(p.x,p.y-bend):(p-center)*(.216/zoom)+vec2(0,road+1.466*.216));
        t=saved;
        if(t>78.)col=mix(white,col,S(80.34,81.5));
    }
    if(gate>0.&&space<1.)col=mix(col,flight(p),gate);
    if(space>0.&&t<63.){
        float lock=S(53.6,56.);
        vec3 starry=black;
        if(lock<1.){
            starry=galaxy(normalize(vec3(p,-.95)));
            starry=mix(starry,planets(p,starry),1.-lock);
        }
        if(lock>0.)starry=mix(starry,horizon(p),lock);
        col=mix(col,starry,space);
        if(t>45.)col=formation(p,col);
        center=mix(center,vec2(-.258+.142*sin(t*1.67),-.083+.128*sin(t*1.167)),space);
        center=mix(center,orbit(5.,t-55.),S(53.6,56.5));
        zoom*=1.-.228*space-.685*S(53.84,59.);
    }
    if(retro>0.){
        col=mix(col,black,retro*scrollText(p+vec2(-.006,.009)));
        col=mix(col,spectrum(23.*p.y+4.*p.x-t)+.256,retro*scrollText(p));
    }
    vec2 q=rot(-.17*bank-.26*sin(pi*launch))*(p-center)/zoom;
    vec4 b=bird(q);
    float shadow=exp(-sq(q.x*.64)-sq((p.y-road)*42.));
    vec2 foot=q-vec2(0,-1.46);
    float contact=exp(-sq((abs(foot.x)-.95*cos(yaw))*4.1)-sq((foot.y-.07*foot.x*sin(yaw))*26.));
    col*=(1.-.52*shadow*detail*(1.-launch))*(1.-.77*contact*detail*(1.-launch));
    if(wire>.0&&p.y<road){
        vec4 mirror=bird(vec2(q.x+.013*sin(822.*p.y),-2.932-q.y));
        col+=wire*mirror.rgb*mirror.a*.69*exp((p.y-road)*6.);
    }
    col=mix(col,.61*col+vec3(.269),lcd);
    if(lcd>0.&&b.a>0.)b.rgb=mix(b.rgb,b.rgb*1.1-.057,lcd);
    if(t<63.){
        b.rgb=mix(b.rgb,b.rgb*ruby,S(58.,62.));
        b.a*=1.-S(60.,62.8);
    }
    col=mix(col,b.rgb,b.a);
    if(t>14.&&t<61.){
        vec2 bulb=q-vec2(.83*cos(yaw),-.023+.83*sin(yaw)*(.12*bank+.07*coast));
        float a=smoothstep(14.,17.,t)*(1.-chase)*(1.-S(55.,60.));
        float beam=exp(-abs(bulb.y+.039*bulb.x)*7./(.24+max(bulb.x,0.)));
        col+=a*vec3(1,.82,.52)*(.84*exp(-length(bulb)*14.)+.23*beam*step(0.,bulb.x)*exp(-abs(bulb.x)));
    }
    float eyeRadius=length(q-pupil);
    if(ink>0.&&eyeRadius<.156){
        float width=.65/(view.y*zoom);
        float ring=abs(eyeRadius-.109)-.011;
        float eye=smoothstep(-width,width,min(eyeRadius-.05,ring));
        col=mix(col,vec3(eye),ink*(1.-smoothstep(.131,.156,eyeRadius)));
    }
    if(t>=78.55){
        float reveal=1.-smoothstep(5.5*resume+.043,5.5*resume+.079,eyeRadius);
        float dotEye=smoothstep(-.0006,.0006,(eyeRadius-.05)*zoom);
        col=mix(vec3(dotEye),col,reveal);
    }
    if(pixel>0.){
        float l=dot(col,vec3(.29,.57,.14));
        vec2 cell=floor(p*rows);
        float bayer=mod(cell.x+cell.y,2.);
        float level=floor(clamp(l*3.1+.36*(bayer-.5)+.45,0.,3.));
        vec3 green=vec3[4](vec3(.066,.205,.135),vec3(.183,.378,.21),vec3(.538,.672,.233),vec3(.779,.864,.34))[int(level)];
        float bar=S(10.55+.33*sin(34.*p.y),11.27+.33*sin(34.*p.y));
        col=mix(col,green,pixel*(1.-bar));
        col=mix(col,floor(col*8.)/8.,bar*pixel);
    }
    frag=vec4(col,b.a);
}
