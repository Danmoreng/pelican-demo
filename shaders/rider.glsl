// Orthographic ray caster. The alpha channel holds the ink group for the
// drawing pass. All views, including the rear chase, share this same skeleton.
vec3 origin,ray,normal=white,albedo=white,local;
float nearest=100.,group=0.,material=0.;
const vec3 steel=vec3(.76,.83,.88),dark=vec3(.055,.058,.11),orange=vec3(1,.38,.035);
void hit(float d,vec3 n,vec3 p,vec3 c,float id){
    if(d<nearest){
        nearest=d;normal=normalize(n);local=p;albedo=c;group=id;
    }
}
// Ray-ellipsoid intersection in the unit sphere's object space.
void egg(vec3 center,vec3 radius,float angle,vec3 c,float id){
    mat2 r=rot(-angle);
    vec3 o=origin-center,v=ray;
    o.xy=r*o.xy;v.xy=r*v.xy;
    o/=radius;v/=radius;
    float a=dot(v,v),b=dot(o,v);
    float h=b*b-a*(dot(o,o)-1.);
    if(h>=0.){
        float d=(-b-sqrt(h))/a;
        vec3 p=o+d*v,n=p/radius;
        n.xy=n.xy*r;
        hit(d,n,p,c,id);
    }
}
// A swept sphere. Use the closest point of the two axes to locate the
// silhouette, then solve for the front cylinder wall and the round ends.
void tube(vec3 a,vec3 b,float radius,vec3 c,float id){
    vec3 axis=b-a,q=origin-a;
    vec3 across=cross(ray,axis);
    float h=max(1e-12,dot2(across)),x=dot(across,q);
    float disc=radius*radius*h-x*x;
    if(disc<0.)return;
    float along=dot(axis,ray),len=dot2(axis);
    float d=(dot(axis,q)*along-len*dot(ray,q)-sqrt(disc*len))/h;
    float s=(dot(axis,q)+along*d)/len;
    if(s<0.||s>1.||h<1e-10){
        s=h<1e-10?step(along,0.):sat(s);
        q-=s*axis;
        d=-dot(q,ray);
        disc=radius*radius-dot2(q+ray*d);
        if(disc<0.)return;
        d-=sqrt(disc);
    }else q-=s*axis;
    hit(d,q+ray*d,vec3(s,0,0),c,id);
}
// Torus SDF, confined to its bounding sphere.
void ring(vec3 hub,float radius,float thick,vec3 c,float id){
    vec3 o=origin-hub;
    float l=-dot(ray,o), b=sq(radius+thick)-dot2(o+l*ray);
    if(b<0.)return;
    float d=l-sqrt(b);
    for(int i=0;i<32;i++){
        vec3 p=o+ray*d;
        vec3 n=p-vec3(normalize(p.xy)*radius,0);
        float h=length(n)-thick;
        if(h<.001){
            hit(d,n,p,c,id);break;
        }
        d+=h;
        if(d>l+sqrt(b))break;
    }
}
void main(){
    t=ride;
    vec2 uv=screen()*4.6;
    float lift=.12*bank+.07*coast;
    origin=vec3(uv,4);
    origin.yz=rot(lift)*origin.yz;
    ray=vec3(0,sin(lift),-cos(lift));
    origin.xz=rot(-yaw)*origin.xz;
    ray.xz=rot(-yaw)*ray.xz;
    vec3 frame=mix(vec3(.94,.025,.085),vec3(.01,.66,.65),S(21.,23.));
    frame=mix(frame,gold,S(44.,47.));
    vec3 saddle=vec3(-.4,.015+.009*sin(leg*4.),0);
    vec3 crank=vec3(-.09,-.9,0);
    vec3 bar=vec3(.66,.09,0);
    vec3 joint=vec3(.73,-.28,0);
    vec3 back=vec3(-.95,-.82,0);
    if(uv.y<.34){
        for(float k=-1.;k<=1.;k+=2.){
            vec3 hub=vec3(k*.95,-.82,0);
            // Yaw the front wheel around its own axle for steering.
            vec3 org=origin,axisDir=ray;
            mat2 steer=rot(k<0.?0.:detail*.099*sin(t*3.35));
            origin.xz=steer*(origin.xz-hub.xz)+hub.xz;
            ray.xz=steer*ray.xz;
            float turn=leg*2.;
            ring(hub,.6,.046,dark,.24);
            ring(hub,.553,.012,steel,.24);
            for(float j=0.;j<10.;j++){
                vec3 rim=vec3(.55*dir(pi*j*.1-turn),0);
                tube(hub-rim,hub+rim,.0055+.002*ink+.003*lcd,mix(dark,steel,detail),.24);
            }
            vec3 marker=hub+vec3(.49*dir(-turn),0);
            if(detail>.1)egg(marker,vec3(.052,.019,.009),-turn,gold,.24);
            tube(hub-vec3(0,0,.098),hub+vec3(0,0,.098),.051,steel,.32);
            origin=org;ray=axisDir;
            vec3 drop=vec3(0,0,k*.078);
            tube(back+drop,saddle,.031,frame,.34);
            tube(back+drop,crank,.024,frame,.34);
            tube(vec3(.95,-.82,0)+drop,joint,.026,frame,.34);
            tube(back+vec3(0,.067*k,.115),crank+vec3(0,.171*k,.115),.012,dark,.24);
            tube(bar,bar+vec3(-.062,.056,k*.31),.019,steel,.45);
            tube(bar+vec3(-.062,.056,k*.31),bar+vec3(-.165,.046,k*.31),.036,dark,.45);
        }
        tube(saddle,crank,.035,frame,.34);
        tube(joint,bar,.04,steel,.34);
        tube(joint,crank,.042,frame,.34);
        tube(mix(saddle,crank,.21),mix(joint,bar,.41),.033,frame,.34);
        egg(saddle,vec3(.204,.054,.126),.035,dark,.43);
        ring(crank+vec3(0,0,.124),.163,.023,steel,.42);
        egg(crank,vec3(.08,.08,.19),0.,steel,.42);
        for(float k=0.;k<5.;k++){
            vec3 pin=crank+vec3(0,0,.127);
            tube(pin,pin+vec3(.16*dir(k*tau/5.-leg),0),.014,steel,.42);
        }
        egg(bar+vec3(.09,-.113,0),vec3(.118,.087,.087),0.,dark,.46);
        egg(bar+vec3(.17,-.113,0),vec3(.055,.072,.072),0.,mix(gold,white,detail),.5);
    }
    vec3 body=vec3(-.268,.459+bob,0);
    for(float k=-1.;k<=1.;k+=2.){
        vec3 pedal=crank+vec3(k*.258*dir(-leg),k*.2);
        vec3 foot=pedal+vec3(-.048,.09,k*.055);
        vec3 hip=body+vec3(-.045,-.2,k*.211);
        vec3 joint2=(hip+foot)*.5;
        joint2.xy+=normalize(vec2(hip.y-foot.y,foot.x-hip.x))*sqrt(max(.025,.43-.25*dot2(foot-hip)));
        tube(crank+vec3(0,0,k*.15),pedal,.024,steel,.42);
        egg(pedal,vec3(.104,.025,.08),0.,dark,.48);
        tube(hip,joint2,.041,orange,.54);
        tube(foot,joint2,.036,orange,.54);
        egg(foot+vec3(.084,-.027,0),vec3(.167,.052,.09),-.08,orange,.57);
    }
    vec3 head=vec3(face,0);
    vec3 throat=head-vec3(.108,.34,0);
    egg(body,vec3(.74,.434,.45),-.09,white,.62);
    egg(body+vec3(.385,.13,0),vec3(.328,.41,.327),-.23,white,.62);
    tube(throat,head,.188,white,.62);
    egg(throat-vec3(.007,.152,0),vec3(.217,.441,.214),-.08,white,.62);
    egg(head,vec3(.351,.344,.34),0.,white,.62);
    for(float i=0.;i<3.;i++){
        egg(head+vec3(-.18-i*.055,.28-.045*i,0),vec3(.17,.05,.058),-.39+i*.24,white,.62);
    }
    // A long curved gular pouch, a narrow mandible, and a hooked tip.
    egg(head+vec3(.793,-.163,0),vec3(.651,.193,.206),.058,orange,.72);
    egg(head+vec3(.823,-.033,0),vec3(.665,.088,.212),-.069,gold,.8);
    egg(head+vec3(1.43,-.111,0),vec3(.091,.046,.069),-1.,gold,.8);
    float openEye=1.-.91*smoothstep(.986,.999,cos(ride*2.15+1.79));
    for(float k=-1.;k<=1.;k+=2.){
        vec3 eye=vec3(pupil,k*.321);
        egg(eye,vec3(.103,.116*openEye,.048),0.,white,.91);
        egg(eye,vec3(.054,.064*openEye,.057),0.,mix(black,dark,detail),.99);
        if(detail>.01)egg(eye+vec3(.016,.022,k*.056),vec3(.019*detail),0.,white,.99);
        if(detail>.1)
            egg(head+vec3(.497,.014,k*.161),vec3(.036,.012,.02),.065,orange*.31,.8);
        // Long primaries fold back to form the oval wing on the ground.
        vec3 shoulder=body+vec3(.168,.014,k*.302);
        float up=.34+.29*sin(leg*.5);
        vec3 elbow=shoulder+mix(vec3(-.39,.012,k*.078),vec3(-.116,up,k*.76),flying);
        for(float j=0.;j<7.;j++){
            float u=j/6.;
            vec3 tip=elbow+mix(vec3(-.63+.34*u,.15-.34*u,0),
                vec3(-.646+.756*u,up*.55-.28+.16*u,k*(.61+.28*sin(u*2.45))),flying);
            vec3 mid=mix(elbow,tip,.64);
            tube(elbow,tip,.072,mix(vec3(.84),dark,detail),.69);
            tube(elbow,mid,.096,mix(vec3(.84),white,detail),.69);
        }
        tube(shoulder,elbow,.157,mix(vec3(.84),white,detail),.69);
        egg(body+vec3(-.165,.029,k*.406),vec3(.575,.258,.155),-.16+.056*sin(leg),mix(vec3(.84),white,detail),.69);
    }
    float scarf=smoothstep(12.,16.,ride);
    if(scarf>.001){
        egg(throat,vec3(.28,.11*scarf,.273),-.14,ruby,.85);
        for(float k=-1.;k<=1.;k+=2.){
            vec3 a=throat-vec3(.176,0,.108);
            for(float j=1.;j<=25.;j++){
                float u=j*.04*scarf;
                vec3 b=throat+vec3(-.17-u*(1.72+.225*k),u*(.128*sin(9.*u-11.*t+k)+.158*k+.139),-.104+.14*u*cos(8.*u-9.*t)+.67*bank*u);
                tube(a,b,(.096-.023*u+.017*cos(13.*u-t*7.)*u)*scarf,ruby*(.91+.09*k),.85);
                a=b;
            }
        }
    }
    if(t>45.&&t<65.){
        float size=S(45.,47.);
        egg(head+vec3(.166,.048,0),vec3(.269,.162*size+.001,.409),-.16,steel,.93);
    }
    if(group==0.){frag=vec4(0);return;}
    vec3 pos=origin+nearest*ray;
    vec3 n=normal;
    vec3 L=normalize(vec3(.72,.74,-.32+sin(t*.71)*.4));
    float diff=sat(dot(n,L));
    float rim=1.-abs(dot(n,ray));
    float shine=pow(sat(dot(normalize(L-ray),n)),42.);
    float metal=group<.5?1.:0.;
    float ao= .56+.44*smoothstep(.24,.62,length(pos-body-vec3(.062,-.002,.145)));
    vec3 fill=mix(vec3(.51,.57,.75),vec3(.95,.91,.93),n.y*.5+.5);
    vec3 lit=albedo*(fill*ao+vec3(1,.76,.44)*diff*.72);
    lit+=pow(rim,3.)*mix(vec3(.34,.49,.79),vec3(1,.62,.22),diff)*.76;
    lit+=shine*(.4+metal)+metal*(.064+.065*sin(n.y*8.));
    if(group==.62||group==.69)
        lit+=.056*noiseAt(pos.xy*vec2(65,400))-.045;
    if(group==.69&&abs(pos.z)>.478&&flying<.5){
        vec2 f=(pos.xy-body.xy)*vec2(7,11);
        vec2 petal=vec2(fract(f.x+.46*floor(f.y))-.5,fract(f.y));
        lit-=.112*exp(-abs(petal.y-.13-petal.x*petal.x*2.7)*15.)*sat(-f.x-.62);
    }
    if(group==.54&&pos.z<0.)lit*=.71;
    if(group==.72)lit+=vec3(.25,.051,.003);
    if(group==.8)lit*=.63+.37*smoothstep(-.097,-.071,pos.y-face.y+.069*(pos.x-face.x-.823));
    if(group==.85)lit=ruby*(.74+.225*sin(6.*pos.x+11.*t)+.21*n.y)+.16*pow(rim,2.);
    if(group==.85&&abs(pos.x+1.764)<.024)lit=mix(lit,gold,.67);
    if(group==.93)
        lit=spectrum(4.+n.y*2.9+pos.x*3.)*(.54+.45*sin(n.y*5.))+.38*pow(rim,2.)+shine;
    if(group==.99)lit=albedo+shine;
    if(group==.5)lit=white;
    vec3 col=mix(albedo,lit,detail);
    if(wire>.0){
        vec3 neon=group<.51?vec3(1,.075,.53):ice;
        if(group==.72||group==.8||group==.54||group==.57)neon=gold;
        if(group==.85)neon=ruby;
        vec3 grid=abs(fract(pos*8.)-.5);
        float line=1.-smoothstep(.028,.073,min(grid.x,grid.y));
        if(group==.99)neon=white;
        col=mix(col,neon*(metal+.17+line*.89+pow(rim,2.))+shine+float(group==.99),wire);
    }
    frag=vec4(col,group);
}
