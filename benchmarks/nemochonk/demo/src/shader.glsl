#version 460 core
#extension GL_ARB_gpu_shader5 : enable
out vec4 FragColor;
uniform vec2 uRes;
uniform float uTime;

#define PI 3.14159265359
#define TAU 6.28318530718
#define BLACK vec3(.015,.018,.025)
#define WHITE vec3(1.)

float hash21(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float hash31(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(hash31(i),hash31(i+vec3(1,0,0)),f.x),mix(hash31(i+vec3(0,1,0)),hash31(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash31(i+vec3(0,0,1)),hash31(i+vec3(1,0,1)),f.x),mix(hash31(i+vec3(0,1,1)),hash31(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fbm2(vec2 p){float s=0.,a=.5;for(int i=0;i<5;i++){s+=a*n2(p);p=p*2.03+17.1;a*=.5;}return s;}
float fbm3(vec3 p){float s=0.,a=.5;for(int i=0;i<4;i++){s+=a*n3(p);p=p*2.02+11.7;a*=.5;}return s;}
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
float sdSeg(vec2 p,vec2 a,vec2 b){vec2 pa=p-a,ba=b-a;float h=clamp(dot(pa,ba)/max(dot(ba,ba),1e-6),0.,1.);return length(pa-ba*h);}
float sdEll2(vec2 p,vec2 r){return (length(p/r)-1.)*min(r.x,r.y);}
float sdCircle(vec2 p,float r){return length(p)-r;}
vec2 pixelUV(vec2 fc,float size,vec2 res){vec2 q=floor(fc/size)*size;return (2.*q-res)/res.y;}
float mask(float d){return smoothstep(.007,-.007,d);}
float outline(float d,float w){return mask(abs(d)-w);}
float sdCapsule(vec3 p,vec3 a,vec3 b,float r){vec3 pa=p-a,ba=b-a;float h=clamp(dot(pa,ba)/max(dot(ba,ba),1e-6),0.,1.);return length(pa-ba*h)-r;}
float sdEll3(vec3 p,vec3 r){float k=length(p/r);return (k-1.)*min(min(r.x,r.y),r.z);}
float sdTorusZ(vec3 p,float R,float r){return length(vec2(length(p.xy)-R,p.z))-r;}
void put(inout vec2 r,float d,float id){if(d<r.x)r=vec2(d,id);}

// The same rig is used by the vector, pixel and three-dimensional representations.
vec3 character2D(vec2 p,float t,float scarf,float style,vec3 bg){
  float ph=-TAU*t,wheel=2.*ph,bob=.025*sin(ph);
  vec3 col=bg;
  p-=vec2(-.18,0.);
  vec2 A=vec2(-.58,-.48+bob*.15),B=vec2(.58,-.48+bob*.15),C=vec2(-.02,-.27+bob*.15);
  float R=.34;
  for(int k=0;k<2;k++){
    vec2 w=k==0?A:B;
    float d=sdCircle(p-w,R);
    col=mix(col,vec3(.10,.12,.14),mask(abs(d)-.025));
    for(int i=0;i<8;i++){
      float a=wheel+float(i)*PI/4.;
      vec2 e=w+vec2(cos(a),sin(a))*R*.91;
      col=mix(col,style>.5?vec3(.1,.8,1):vec3(.35,.12,.10),mask(sdSeg(p,w,e)-.006));
    }
    col=mix(col,vec3(.12),mask(sdCircle(p-w,.035)));
  }
  vec2 S=vec2(-.27,.12+bob*.15),H=vec2(.42,.18+bob*.15);
  vec2 pts[10]=vec2[10](A,C,S,A,S,H,H,B,C,B);
  for(int i=0;i<5;i++){
    float d=sdSeg(p,pts[i*2],pts[i*2+1]);
    col=mix(col,style>.5?vec3(1,.1,.65):vec3(.82,.08,.07),mask(d-.032));
  }
  col=mix(col,vec3(.18,.20,.22),mask(abs(sdCircle(p-C,.14))-.018));
  vec2 v=vec2(cos(ph),sin(ph))*.16;
  vec2 P1=C+v,P2=C-v;
  col=mix(col,vec3(.12),mask(sdSeg(p,P1-v*.25,P1+v*.25)-.025));
  col=mix(col,vec3(.12),mask(sdSeg(p,P2-v*.25,P2+v*.25)-.025));
  vec2 body=vec2(-.18,.05+bob),head=vec2(.24,.43+bob*.35);
  float d=sdEll2(p-body,vec2(.38,.27));
  col=mix(col,BLACK,outline(d,.025));col=mix(col,WHITE,mask(d));
  d=sdSeg(p,vec2(-.02,.20+bob),head+vec2(-.08,-.08));
  col=mix(col,BLACK,outline(d,.11));col=mix(col,WHITE,mask(d-.085));
  d=sdCircle(p-head,.23);
  col=mix(col,BLACK,outline(d,.025));col=mix(col,WHITE,mask(d));
  if(style>.5){float bm=max(mask(sdEll2(p-body,vec2(.38,.27))),max(mask(sdSeg(p,vec2(-.02,.20+bob),head+vec2(-.08,-.08))),mask(sdCircle(p-head,.23))));col=mix(col,vec3(.05,.8,1.),bm*.85);}
  vec2 wp=body+vec2(-.04,.02)+vec2(.03*sin(ph),0);
  d=sdEll2(rot(-.25)*(p-wp),vec2(.25,.14));
  col=mix(col,BLACK,outline(d,.018));col=mix(col,style>.5?vec3(.05,.8,1.):vec3(.72,.75,.78),mask(d));
  if(style>.5){d=sdEll2(rot(-.25)*(p-(wp+vec2(-.19,-.02))),vec2(.10,.09));col=mix(col,vec3(.08,.09,.12),mask(d));}
  vec2 hip=vec2(-.18,-.10+bob);
  col=mix(col,vec3(1,.38,.04),mask(sdSeg(p,hip+vec2(-.05,0),P1)-.027));
  col=mix(col,vec3(1,.38,.04),mask(sdSeg(p,hip+vec2(.05,0),P2)-.027));
  col=mix(col,vec3(1,.38,.04),mask(sdSeg(p,P1-vec2(.04,0),P1+vec2(.06,0))-.025));
  col=mix(col,vec3(1,.38,.04),mask(sdSeg(p,P2-vec2(.04,0),P2+vec2(.06,0))-.025));
  vec2 ba=head+vec2(.08,-.015),bb=head+vec2(.60,-.055);
  d=sdSeg(p,ba,bb);
  col=mix(col,BLACK,outline(d,.075));col=mix(col,vec3(1,.38,.035),mask(d-.055));
  d=sdEll2(p-(head+vec2(.34,-.07)),vec2(.25,.09));
  col=mix(col,vec3(1,.38,.035),mask(d));
  vec2 eye=head+vec2(.035,.055);
  col=mix(col,WHITE,mask(sdCircle(p-eye,.065)));
  col=mix(col,vec3(.005),mask(sdCircle(p-eye,.037)));
  col=mix(col,WHITE,mask(sdCircle(p-eye+vec2(-.012,.014),.010)));
  if(scarf>.01){
    float amp=.04+.10*scarf;
    for(int i=0;i<5;i++){
      float fi=float(i);
      vec2 a=vec2(-.05-fi*.15,.30+bob*.3)+vec2(0,amp*sin(ph*2.+fi));
      vec2 b=vec2(-.20-fi*.15,.28+bob*.3)+vec2(0,amp*sin(ph*2.+fi+1.));
      col=mix(col,vec3(.9,.035,.06),mask(sdSeg(p,a,b)-.035));
    }
  }
  col=mix(col,vec3(1,.85,.25),mask(sdCircle(p-H-vec2(.08,.02),.055)));
  return col;
}

vec3 drawing(vec2 p,float t){
  vec3 col=WHITE;
  col=mix(col,vec3(.12,.55,.20),mask(abs(p.y+.82)-.009));
  for(int i=0;i<18;i++){
    float x=-1.7+float(i)*.20-mod(t*.5,.20);
    float h=.025+.025*hash21(vec2(float(i),3.));
    col=mix(col,vec3(.12,.55,.20),mask(sdSeg(p,vec2(x,-.82),vec2(x+.025,-.82+h))-.006));
  }
  vec2 sun=vec2(1.05,.64);
  float d=sdCircle(p-sun,.19+.008*sin(atan(p.y-sun.y,p.x-sun.x)*7.));
  col=mix(col,vec3(.95,.65,.05),mask(abs(d)-.018));
  for(int i=0;i<12;i++){
    float a=float(i)*TAU/12.+.03*sin(float(i)*7.);
    vec2 a0=sun+vec2(cos(a),sin(a))*.27,a1=sun+vec2(cos(a),sin(a))*.36;
    col=mix(col,vec3(.95,.65,.05),mask(sdSeg(p,a0,a1)-.012));
  }
  return character2D(p,t,0.,0.,col);
}

// Three-dimensional pelican and bicycle. All dimensions are in bicycle-rig units.
vec2 mapChar(vec3 p,float t,float spread,float visor){
  float ph=-TAU*t,wheel=2.*ph,bob=.035*sin(ph);
  p.xy=rot(.025*sin(ph*.5))*p.xy;
  vec2 r=vec2(1e5,0);
  vec3 A=vec3(-.68,.45,0),B=vec3(.68,.45,0),C=vec3(0,.48,0),S=vec3(-.28,1.,0),H=vec3(.43,1.05,0);
  // wheels and spokes
  for(int k=0;k<2;k++){
    vec3 w=k==0?A:B;
    put(r,sdTorusZ(p-w,.45,.035),8.);
    for(int i=0;i<8;i++){
      float a=wheel+float(i)*PI/4.;
      put(r,sdCapsule(p,w,w+vec3(cos(a),sin(a),0)*.42,.012),9.);
    }
    put(r,sdCapsule(p,w-vec3(0,0,.12),w+vec3(0,0,.12),.035),9.);
  }
  put(r,sdCapsule(p,A,C,.035),7.);put(r,sdCapsule(p,C,S,.035),7.);put(r,sdCapsule(p,S,A,.035),7.);
  put(r,sdCapsule(p,S,H,.035),7.);put(r,sdCapsule(p,H,B,.035),7.);put(r,sdCapsule(p,C,B,.035),7.);
  put(r,sdTorusZ(p-C,.15,.022),9.);
  vec3 v=vec3(cos(ph),sin(ph),0)*.18, P1=C+v,P2=C-v;
  put(r,sdCapsule(p,P1-vec3(.07,0,0),P1+vec3(.07,0,0),.025),9.);
  put(r,sdCapsule(p,P2-vec3(.07,0,0),P2+vec3(.07,0,0),.025),9.);
  // body, neck and head compensate for the pedal bob
  vec3 b=p;b.y-=bob;
  put(r,sdEll3(b-vec3(-.18,1.35,0),vec3(.42,.32,.25)),1.);
  put(r,sdCapsule(b,vec3(-.02,1.55,0),vec3(.20,1.82,0),.13),1.);
  put(r,sdEll3(b-vec3(.25,1.95,0),vec3(.23)),1.);
  // long orange beak, slightly translucent in the shader
  put(r,sdCapsule(b,vec3(.32,1.93,0),vec3(.90,1.84,0),.085),3.);
  put(r,sdEll3(b-vec3(.64,1.85,0),vec3(.25,.10,.11)),3.);
  // articulated wings; spread opens in the fractal/cosmic flight
  for(int k=0;k<2;k++){
    float sg=k==0?-1.:1.;
    vec3 w=b-vec3(-.20,1.40,sg*.20);
    w.xz=rot(sg*spread*.85)*w.xz;
    vec3 rad=mix(vec3(.30,.18,.08),vec3(.34,.13,.62),spread);
    put(r,sdEll3(w,rad),4.);
    vec3 tip=b-vec3(-.20-sg*spread*.12,1.40,sg*(.20+spread*.48));
    put(r,sdEll3(tip,vec3(.15,.10,.12)+vec3(0,0,spread*.18)),5.);
  }
  // legs and feet stay on opposing pedals
  vec3 h1=vec3(-.18,1.15+bob,.10),h2=vec3(-.18,1.15+bob,-.10);
  put(r,sdCapsule(p,h1,P1+vec3(0,0,.10),.035),3.);
  put(r,sdCapsule(p,h2,P2-vec3(0,0,.10),.035),3.);
  put(r,sdCapsule(p,P1+vec3(-.04,0,.10),P1+vec3(.07,0,.10),.03),3.);
  put(r,sdCapsule(p,P2-vec3(.04,0,-.10),P2+vec3(.07,0,-.10),.03),3.);
  // red scarf ribbon
  for(int i=0;i<5;i++){
    float fi=float(i);
    vec3 a=vec3(-.05-fi*.16,1.75-fi*.035+bob+.08*sin(ph*2.+fi)*(.3+spread),.10*sin(ph+fi)*(.4+spread));
    vec3 c=vec3(-.21-fi*.16,1.72-fi*.035+bob+.08*sin(ph*2.+fi+1.)*(.3+spread),.10*sin(ph+fi+1.)*(.4+spread));
    put(r,sdCapsule(p,a,c,.045),6.);
  }
  // visor and glossy eye
  if(visor>.01)put(r,sdEll3(b-vec3(.29,2.00,.18),vec3(.17,.13,.10)),11.);
  put(r,sdEll3(b-vec3(.31,2.02,.205),vec3(.045)),2.);
  put(r,sdEll3(b-vec3(.30,2.04,.235),vec3(.012)),12.);
  put(r,sdEll3(p-H-vec3(.10,.02,.08),vec3(.07)),10.);
  return r;
}

vec2 mapWorld(vec3 p,float t,float launch,float cosmic){
  vec2 r=mapChar(p,t,launch,cosmic);
  float travel=t*1.7;
  // The road bends down and away as recursive spherical cavities arrive.
  float ground=p.y+launch*20.+launch*.35*sin(p.x*.7+t);
  if(cosmic<.99)put(r,ground,20.);
  if(launch<.98&&t>22.){
    for(int k=0;k<3;k++){
      vec3 q=p;q.x+=travel*.25+float(k)*4.;q.x=mod(q.x+6.,12.)-6.;q.z+=8.+float(k)*2.;
      put(r,sdEll3(q-vec3(0,.05-launch*4.,0),vec3(1.8,.45,.8)),24.);
    }
    // palms, fences and distant islands are real SDF geometry
    for(int k=0;k<3;k++){
      vec3 q=p;q.x+=travel+float(k)*3.7;
      q.x=mod(q.x+4.,12.)-6.;
      q.z+=2.8+float(k)*.7;
      put(r,sdCapsule(q,vec3(0,0,0),vec3(.07,.75,0),.075),21.);
      put(r,sdCapsule(q,vec3(.07,.75,0),vec3(.20,1.45,0),.065),21.);
      put(r,sdCapsule(q,vec3(.20,1.45,0),vec3(.16,2.1,0),.055),21.);
      for(int j=0;j<6;j++){
        float a=float(j)*TAU/6.+float(k)+.08*sin(t*2.+float(j)+p.x);
        vec3 top=vec3(.16,2.1,0),mid=vec3(.16+cos(a)*.38,2.28+sin(a)*.08,sin(a)*.38);
        vec3 e=vec3(.16+cos(a)*.75,1.82+sin(a)*.12,sin(a)*.75);
        put(r,sdCapsule(q,top,mid,.05),22.);put(r,sdCapsule(q,mid,e,.04),22.);
      }
    }
    // roadside fence
    put(r,sdCapsule(p,vec3(-20,.55,-1.65),vec3(20,.55,-1.65),.025),23.);
    for(int k=0;k<7;k++){
      float x=mod(p.x+travel+float(k)*2.,14.)-7.;
      put(r,sdCapsule(p,vec3(x,0,-1.65),vec3(x,.65,-1.65),.025),23.);
    }
  }
  if(launch>.001){
    // Domain-repeated spherical shells with a real central opening.
    if(p.x>1.35){vec3 q=p-vec3(0,1.2,0);q.x-=4.+t*.3;q.x=mod(q.x+1.5,3.)-1.5;q.yz=rot(t*.23)*q.yz;
    float shell=abs(length(q)-1.65)-.075;
    float hole=sdCapsule(q,vec3(-2,0,0),vec3(2,0,0),1.42);
    float hole2=sdCapsule(q,vec3(0,-2,0),vec3(0,2,0),.95);
    float hole3=sdCapsule(q,vec3(0,0,-2),vec3(0,0,2),.95);
    shell=max(shell,-min(hole,min(hole2,hole3)));
    shell+=(1.-launch)*8.+cosmic*8.;
    put(r,shell,30.);
    // recursive smaller shells and glass-like spheres
    vec3 z=q*2.03+vec3(.3,.2,.1);
    float shell2=abs(length(z)-1.1)-.045;
    shell2=max(shell2,-sdCapsule(z,vec3(-1,0,0),vec3(1,0,0),.82));
    shell2+=(1.-launch)*8.+cosmic*8.;
    put(r,shell2,31.);
    vec3 c=vec3(4.+mod(p.x+t,6.),1.2+.8*sin(p.x+t),.8*cos(p.x+t));
    if(p.x>3.5)put(r,abs(length(p-c)-.22)-.04,32.);
    }
  }
  return r;
}

vec3 sky(vec3 rd,float t,float mode){
  float y=clamp(rd.y*.5+.5,0.,1.);
  if(mode<.5){ // synthwave violet sky and striped sunset
    vec3 col=mix(vec3(.12,.015,.25),vec3(.015,.005,.10),y);
    vec3 sd=normalize(vec3(-.35,.18,-1.));
    float sun=0.*dot(rd,sd);
    float stripes=.5+.5*sin(rd.y*180.+t*2.);
    col=mix(col,vec3(1,.25,.08)*( .7+.3*stripes),sun);
    float st=step(.997,hash31(floor(rd*180.)))*smoothstep(.1,.5,rd.y);
    col+=vec3(st)*.8;
    return col;
  }else if(mode<1.5){ // golden coastal sky
    float h=clamp(rd.y,0.,1.);
    vec3 col=mix(vec3(1,.55,.25),vec3(.12,.32,.65),pow(h,.45));
    vec3 sd=normalize(vec3(-.5,.35,-1.));
    float disk=smoothstep(.9995,.9998,dot(rd,sd));
    col=mix(col,vec3(1,.85,.55),disk);
    col+=vec3(1,.55,.18)*pow(max(dot(rd,sd),0.),64.)*.5;
    vec2 cp=rd.xz/max(.15,rd.y+.25)*2.+vec2(t*.015,0);
    float cl=smoothstep(.58,.78,fbm2(cp*2.));
    col=mix(col,vec3(1,.85,.72),cl*.30);
    return col;
  }else if(mode<2.5){ // fractal interior
    float n=fbm3(rd*3.+vec3(t*.15));
    vec3 q=rd*4.;float r=length(q);
    float cavity=pow(.5+.5*sin(r*7.-t*1.5+n*4.),10.);
    vec3 col=mix(vec3(.008,.004,.05),vec3(.12,.025,.18),n);
    col+=vec3(.05,.25,.65)*cavity*.5;
    col+=vec3(.8,.12,.02)*pow(.5+.5*sin(r*5.+n*3.),14.)*.25;
    col+=vec3(.5,.7,1.)*step(.985,hash31(floor(rd*220.)))*.7;
    return col;
  }
  // deep-space nebula and thousands of procedural stars
  vec3 col=vec3(.002,.003,.012);
  float n=fbm3(rd*3.+vec3(0,t*.008,0));
  col+=mix(vec3(.12,.01,.20),vec3(.01,.08,.22),n)*pow(n,2.)*1.8;
  vec3 q=rd*190.;vec3 id=floor(q),f=fract(q)-.5;
  float h=hash31(id);float star=smoothstep(.17,0.,length(f))*step(.94,h);
  col+=vec3(.8,.9,1.)*star*(.8+3.*hash31(id+4.));
  return col;
}

vec3 shadeMaterial(float id,vec3 p,vec3 n,vec3 rd,float t,float style,float cosmic){
  vec3 base=vec3(.8),emit=vec3(0);
  float rough=.45,metal=0.;
  if(id==1.){base=vec3(.92,.94,.96);rough=.72;}
  else if(id==2.){base=vec3(.005);rough=.12;}
  else if(id==3.){base=vec3(1,.32,.025);rough=.28;}
  else if(id==4.){base=vec3(.65,.70,.76);rough=.8;}
  else if(id==5.){base=vec3(.035,.04,.055);rough=.65;}
  else if(id==6.){base=vec3(.85,.025,.045);rough=.55;}
  else if(id==7.){base=mix(vec3(.02,.45,.48),vec3(1,.12,.55),style);base=mix(base,vec3(1,.65,.08),cosmic);metal=.65;rough=.22;}
  else if(id==8.){base=vec3(.025,.03,.04);rough=.5;}
  else if(id==9.){base=vec3(.35,.38,.42);metal=.8;rough=.2;}
  else if(id==10.){base=vec3(1,.8,.25);emit=vec3(1,.65,.15)*3.;}
  else if(id==11.){base=vec3(.1,.65,1);metal=.8;rough=.08;emit=vec3(.05,.15,.3);}
  else if(id==12.){base=vec3(1);emit=vec3(1)*.5;}
  else if(id==20.){
    if(abs(p.z)<1.45){base=vec3(.16,.17,.19)+.06*n3(p*8.);}
    else if(p.z<-2.4){base=vec3(.015,.20,.32)+.08*n3(p*3.+t);rough=.12;metal=.5;}
    else base=vec3(.12,.32,.16)+.08*n3(p*5.);
  }else if(id==21.){base=vec3(.30,.16,.07);rough=.8;}
  else if(id==22.){base=vec3(.08,.38,.12);rough=.65;}
  else if(id==23.){base=vec3(.55,.48,.36);metal=.4;}
  else if(id==24.){base=vec3(.08,.25,.18);rough=.8;}
  else if(id==30.||id==31.){base=mix(vec3(.05,.25,.65),vec3(.8,.12,.025),.5+.5*sin(p.x*3.+t));metal=.9;rough=.12;emit=base*.12;}
  else if(id==32.){base=vec3(.15,.55,.8);metal=.2;rough=.05;emit=vec3(.02,.08,.12);}
  if(id==1.)base+=vec3(.035)*n3(p*35.);
  if(id==4.)base+=vec3(.025)*n3(p*28.);
  float diff=max(dot(n,normalize(vec3(-.45,.8,.35))),0.);
  float rim=pow(1.-max(dot(n,-rd),0.),3.);
  vec3 h=normalize(normalize(vec3(-.45,.8,.35))-rd);
  float spec=pow(max(dot(n,h),0.),mix(12.,100.,1.-rough));
  vec3 col=base*(.20+.85*diff)+vec3(.35,.45,.65)*rim*.25+vec3(1)*spec*(1.-rough)*1.5+emit;
  float era=t<22.?0.:t<30.?1.:t<46.?2.:3.;
  col+=sky(reflect(rd,n),t,era)*metal*.32;
  if(id==3.)col+=base*rim*.35;
  if(style>.5&&style<1.5){
    float wire=smoothstep(.93,1.,abs(sin(p.x*19.+p.y*13.+p.z*17.)));
    col=base*(.10+.20*diff)+base*(wire+rim*1.8)*1.8+emit;
    if(id==1.||id==4.)col=vec3(.05,.8,1.)*(.15+wire+rim*2.);
    if(id==3.)col=vec3(1,.35,.02)*(.3+wire+rim*2.);
    if(id==6.)col=vec3(1,.03,.08)*(.3+wire+rim*2.);
    if(id==7.||id==8.||id==9.)col=vec3(1,.08,.65)*(.2+wire+rim*2.);
  }
  if(id==30.||id==31.||id==32.)col=mix(sky(rd,t,2.),col,.48)+rim*base*.6;
  return col;
}

vec3 synthDecor(vec2 uv,float t);
vec3 render3D(vec2 uv,float t,float launch,float cosmic,float style){
  float align=1.-smoothstep(18.,22.,t);
  vec2 C3=vec2(.10,.10),C2=vec2(0.,-.13);
  uv=mix(uv,C3+(uv-C2)/1.18,align);
  float side=smoothstep(18.,22.,t);
  float chase=smoothstep(30.,33.,t)*(1.-smoothstep(39.,46.,t));
  float back=smoothstep(22.,30.,t);
  float dist=mix(4.2,7.,side);dist=mix(dist,4.2,smoothstep(22.,27.,t));
  if(t>30.)dist=mix(4.2,3.8,chase);
  if(t>46.)dist=4.5;
  float ang=mix(0.,.75,back);
  if(t>=30.)ang=mix(.75,1.15,chase);
  if(t>=39.)ang=mix(1.15,0.,smoothstep(39.,46.,t));
  vec3 ro=vec3(-sin(ang)*dist,1.45+chase*.25,cos(ang)*dist);
  ro.y-=.35*back*(1.-chase);ro.y+=chase*.22*sin(t*1.1);
  vec3 ta=vec3(0,1.15+chase*.15,0);
  ta.x+=chase*.12*sin(t*.7);
  if(t>46.){ro=vec3(-4.5,1.8,1.8);ta=vec3(0,1.25,0);}
  vec3 fw=normalize(ta-ro),rt=normalize(cross(fw,vec3(0,1,0))),up=cross(rt,fw);
  float roll=chase*.18*sin(t*1.7)+smoothstep(39.,46.,t)*.25*sin(t);
  rt=rt*cos(roll)+up*sin(roll);up=cross(rt,fw);
  float projection=t<18.? .36:mix(.36,.48,smoothstep(18.,22.,t));
  vec3 rd=normalize(fw+(uv.x*rt+uv.y*up)*projection);
  float travel=0.,tt=0.;vec2 hit=vec2(0);
  for(int i=0;i<72;i++){
    vec3 p=ro+rd*tt;hit=mapWorld(p,t,launch,cosmic);
    if(hit.x<.0025*tt||tt>35.)break;
    tt+=hit.x*.78;
  }
  vec3 col;
  if(tt>35.||hit.x>1.){
    float mode=t<22.?0.:t<30.?1.:t<46.?2.:3.;
    if(t>=22.&&t<25.)col=mix(sky(rd,t,0.),sky(rd,t,1.),smoothstep(22.,25.,t));
    else col=sky(rd,t,mode);
    if(t>=30.&&t<33.)col=mix(sky(rd,t,1.),sky(rd,t,2.),smoothstep(30.,33.,t));
  }else{
    vec3 p=ro+rd*tt;
    vec3 n=normalize(vec3(mapWorld(p+vec3(.002,0,0),t,launch,cosmic).x-mapWorld(p-vec3(.002,0,0),t,launch,cosmic).x,mapWorld(p+vec3(0,.002,0),t,launch,cosmic).x-mapWorld(p-vec3(0,.002,0),t,launch,cosmic).x,mapWorld(p+vec3(0,0,.002),t,launch,cosmic).x-mapWorld(p-vec3(0,0,.002),t,launch,cosmic).x));
    col=shadeMaterial(hit.y,p,n,rd,t,style,cosmic);
    if(hit.y==20.){
      vec2 g=abs(fract(p.xz*.5)-.5)/max(fwidth(p.xz*.5),vec2(.001));
      float line=1.-min(min(g.x,g.y),1.),road=step(abs(p.z),1.45);
      vec3 gc=mix(vec3(.1,.8,1.),vec3(1,.05,.65),road);
      vec3 grid=mix(vec3(.015,.005,.04),gc*line*2.,1.);
      grid+=gc*exp(-abs(p.x)*.7-abs(p.z)*1.5)*.3;
      grid+=vec3(.2,.05,.3)*pow(max(dot(reflect(rd,n),normalize(vec3(0,1,0))),0.),8.);
      float lane=step(abs(fract((p.x+t*1.7)*.5)-.5),.035)*step(abs(p.z),.06);
      vec3 coast=col;
      coast=mix(coast,vec3(1,.75,.25),lane*.8);
      float contact=exp(-dot(p.xz*vec2(.7,1.4),p.xz*vec2(.7,1.4))*3.);
      coast*=1.-contact*.35;
      if(p.z<-2.4&&t>22.){
        vec3 sd=normalize(vec3(-.5,.35,-1.));
        vec3 wn=normalize(n+vec3(.07*sin(p.x*4.+t*3.),0.,.07*cos(p.z*5.-t*2.)));
        float glitter=pow(max(dot(reflect(rd,wn),sd),0.),38.);
        coast+=vec3(1,.55,.20)*glitter*1.8;
      }
      if(t>22.&&t<30.&&abs(p.x)<2.5&&abs(p.z)<2.5){
        vec3 sp=p+vec3(.02,.01,0.),sd=normalize(vec3(-.45,.8,.35));float st=.04,sh=0.;
        for(int j=0;j<8;j++){
          vec2 hh=mapChar(sp+sd*st,t,launch,cosmic);
          if(hh.x<.015){sh=1.;break;}st+=max(hh.x,.025);if(st>3.)break;
        }
        coast*=1.-sh*.32;
      }
      col=mix(grid,coast,smoothstep(22.,25.,t));
    }
  }
  // atmospheric glow and cinematic tone mapping
  if(t<25.)col+=synthDecor(uv,t)*(1.-smoothstep(22.,25.,t));
  if(launch>.001&&cosmic<.99){
    vec2 q=uv-vec2(.15,.05);float r=length(q),a=atan(q.y,q.x);
    float rings=pow(.5+.5*sin(r*9.-a*3.-t*2.),12.);
    col+=mix(vec3(.05,.3,.8),vec3(1,.2,.03),.5+.5*sin(a*2.+t))*rings*.18*launch*(1.-cosmic);
  }
  return col;
}

// Compact line glyphs are generated mathematically, not loaded from a font.
float glyph(vec2 p,int n){
  float d=1e3;
  if(n==0)return 1e3;
  if(n==1){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.2,.9)));}
  if(n==2){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.8,.1)));d=min(d,sdSeg(p,vec2(.8,.1),vec2(.8,.9)));}
  if(n==3){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.2,.9)));d=min(d,sdSeg(p,vec2(.2,.9),vec2(.8,.9)));d=min(d,sdSeg(p,vec2(.2,.5),vec2(.8,.5)));}
  if(n==4){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.8,.9)));d=min(d,sdSeg(p,vec2(.8,.1),vec2(.2,.9)));}
  if(n==5){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.8,.1)));d=min(d,sdSeg(p,vec2(.2,.5),vec2(.8,.5)));d=min(d,sdSeg(p,vec2(.2,.9),vec2(.8,.9)));}
  if(n==6){for(int i=0;i<4;i++){float y=.15+float(i)*.22;d=min(d,sdSeg(p,vec2(.15,y),vec2(.85,y)));}}
  if(n==7){d=min(d,sdSeg(p,vec2(.15,.9),vec2(.85,.1)));d=min(d,sdSeg(p,vec2(.15,.1),vec2(.85,.9)));}
  return d;
}

vec3 asciiPass(vec3 base,vec2 uv,float t){
  vec2 fc=gl_FragCoord.xy;
  float cell=5.5;
  vec2 id=floor(fc/cell),f=fract(fc/cell);
  float lum=dot(base,vec3(.25,.55,.20))*2.4;float hero=smoothstep(.45,1.2,lum);
  float region=1.-smoothstep(.35,1.25,length((uv-vec2(.12,0.))*vec2(.65,.9)));
  float orient=atan(base.g-base.r,base.b-base.r);
  int n=int(floor(lum*7.+orient*.15))%8;if(lum>.12&&n==0)n=1;
  float d=glyph(f,n);
  float ink=mask(d-.055);
  float scan=.82+.18*sin(fc.y*PI);
  float persistence=.85+.15*sin(t*8.+id.x*.3+id.y);
  vec3 green=vec3(.08,1.,.28)*ink*(.35+lum*1.5+hero*1.5+region*2.5)*scan*persistence*(.35+.65*region);
  green+=vec3(.002,.018,.004)*(1.-ink)*scan*(.25+.75*region);
  // detached characters become stars
  float detach=smoothstep(43.,46.,t);
  vec2 sp=fract(uv*3.+vec2(t*.03,-t*.02))-.5;
  float star=mask(length(sp)-.025)*step(.93,hash21(floor(uv*3.+t)));
  green+=vec3(.1,1.,.3)*star*detach;
  return mix(base,green,smoothstep(39.,40.5,t)*(1.-smoothstep(46.,48.,t)));
}

vec3 synthDecor(vec2 uv,float t){
  vec3 col=vec3(0);
  vec2 q=uv-vec2(.55,.28);
  float sun=mask(sdCircle(q,.43))*smoothstep(-.18,.02,uv.y);
  float stripe=step(.42,fract((uv.y+.5)*15.-t*.45));
  vec3 sc=mix(vec3(1,.10,.025),vec3(1,.78,.06),stripe);
  col=mix(col,sc,sun);
  float ridge=-.03+.15*abs(sin(uv.x*3.1+.4))+.07*n2(vec2(uv.x*4.,t*.1));
  float mountain=step(uv.y,ridge)*step(-.24,uv.y);
  col=mix(col,vec3(.015,.005,.055),mountain*.82);
  col+=vec3(.05,.85,1.)*mask(abs(uv.y-ridge)-.008)*1.6;
  for(int k=0;k<7;k++){
    float x=-1.65+float(k)*.52;
    float d=sdSeg(uv,vec2(x,ridge),vec2(x+.18,-.24));
    col+=vec3(.04,.65,1.)*mask(d-.006)*mountain*.8;
  }
  return col;
}

vec3 spaceDecor(vec2 uv,float t){
  vec3 col=vec3(0);
  vec2 c=vec2(-1.08,.43)+vec2(.06*sin(t*.13),.03*cos(t*.1));
  vec2 q=uv-c;
  float planet=mask(sdCircle(q,.23));
  float bands=.5+.5*sin(q.y*45.+n2(q*8.)*3.);
  vec3 pc=mix(vec3(.25,.08,.18),vec3(.95,.55,.25),bands);
  pc*=.55+.45*clamp(.5-q.x*2.-q.y,0.,1.);
  col=mix(col,pc,planet);
  vec2 z=rot(-.35)*q;
  float er=length(z*vec2(1.,2.8));
  col=mix(col,vec3(.95,.68,.32),mask(abs(er-.34)-.018)*.9);
  col=mix(col,vec3(.35,.18,.45),mask(abs(er-.39)-.012)*.65);
  vec2 g=rot(t*.03)*(uv-vec2(1.10,-.35));
  float rr=length(g),aa=atan(g.y,g.x);
  float spiral=exp(-abs(sin(aa*2.-rr*16.+t))*8.)*exp(-rr*4.);
  col+=vec3(.42,.10,.75)*spiral*.65+vec3(.8,.5,1.)*exp(-rr*18.)*.5;
  for(int k=0;k<8;k++){
    float fk=float(k);
    vec2 ac=vec2(hash21(vec2(fk,2.))*3.-1.5,hash21(vec2(fk,7.))*1.4)+vec2(sin(t*.2+fk)*.08,cos(t*.17+fk)*.05);
    float d=sdCircle(uv-ac,.012+.018*hash21(vec2(fk,9.)));
    col=mix(col,vec3(.35,.32,.38),mask(d)*step(.55,hash21(vec2(fk,4.))));
  }
  return col;
}

vec3 companions(vec2 uv,float t){
  vec3 col=vec3(0);
  for(int k=0;k<4;k++){
    float fk=float(k),a=t*(1.4+fk*.13)+fk*1.7;
    vec2 c=vec2(cos(a)*1.25,sin(a)*.65)+vec2(.15*sin(t+fk),.1*cos(t+fk));
    float sc=.075+fk*.008;
    vec2 q=(uv-c)/sc;
    q=rot(-a*.15)*q;
    // luminous trail behind each tiny bicycle pelican
    for(int j=0;j<9;j++){
      float fj=float(j);
      vec2 aa=c-vec2(cos(a-fj*.055),sin(a-fj*.055))*(.12+fj*.055);
      vec2 bb=c-vec2(cos(a-(fj+1.)*.055),sin(a-(fj+1.)*.055))*(.12+(fj+1.)*.055);
      float d=sdSeg(uv,aa,bb);
      vec3 tc=k==0?vec3(.1,.5,1):k==1?vec3(.7,.1,1):k==2?vec3(1,.1,.5):vec3(1);
      col+=tc*exp(-d*35.)*.35;
    }
    vec3 ch=character2D(q,t+fk*.1,1.,2.,vec3(0));
    float m=max(max(ch.r,ch.g),ch.b);
    col=mix(col,ch*vec3(1.2,.8,1.4),smoothstep(.02,.15,m));
  }
  return col;
}

// Schwarzschild null-geodesic integration in the ray's orbital plane.
// u=1/r obeys u''+u=3M u^2 (M=1, Schwarzschild radius 2).
vec3 blackHole(vec2 uv,float t,float emerge){
  float r0=mix(28.,18.,smoothstep(55.,63.,t));
  float inc=mix(.68,.075,smoothstep(63.,75.,t));
  float az=.12*t;
  vec3 ro=r0*vec3(0,sin(inc),cos(inc));
  ro.xz=rot(az)*ro.xz;
  vec3 e1=normalize(ro),fw=-e1;
  vec3 rt=normalize(cross(fw,vec3(0,1,0))),up=cross(rt,fw);
  float roll=.32*sin(t*.17)+.22*smoothstep(63.,75.,t);
  rt=rt*cos(roll)+up*sin(roll);up=cross(rt,fw);
  vec3 rd=normalize(fw+(uv.x*rt+uv.y*up)*.8);
  float f=1.-2./r0,ca=dot(rd,e1),sa=length(rd-ca*e1);
  vec3 e2=sa>.0001?(rd-ca*e1)/sa:normalize(cross(e1,vec3(0,1,0)));
  float u=1./r0,du=-u*ca/(sqrt(f)*max(sa,.0001));
  float phi=0.;vec3 pos=r0*e1,prev=pos;
  vec3 disk=vec3(0);bool captured=false;float crossings=0.;
  for(int i=0;i<240;i++){
    float h=clamp(.07/(1.+2.*u+1.5*abs(du)),.004,.07);
    float k1u=du,k1d=3.*u*u-u;
    float u2=u+.5*h*k1u,d2=du+.5*h*k1d;
    float k2u=d2,k2d=3.*u2*u2-u2;
    float u3=u+.5*h*k2u,d3=du+.5*h*k2d;
    float k3u=d3,k3d=3.*u3*u3-u3;
    float u4=u+h*k3u,d4=du+h*k3d;
    float k4u=d4,k4d=3.*u4*u4-u4;
    float un=u+h*(k1u+2.*k2u+2.*k3u+k4u)/6.;
    float dun=du+h*(k1d+2.*k2d+2.*k3d+k4d)/6.;
    float phn=phi+h;
    if(un<=0.)break;
    vec3 np=(cos(phn)*e1+sin(phn)*e2)/un;
    if(prev.y*np.y<0.&&un>0.){
      float z=prev.y/(prev.y-np.y);vec3 hit=mix(prev,np,z);
      float r=length(hit.xz);
      if(r>2.7&&r<12.){
        crossings++;
        float ang=atan(hit.z,hit.x),spin=ang-2.8*t/pow(r,1.5);
        float n=n2(vec2(r*1.4,spin*1.4))+.30*n2(vec2(r*3.5,spin*3.));
        float temp=clamp((12.-r)/9.3,0.,1.);
        vec3 em=mix(vec3(1,.16,.008),vec3(1,.72,.22),temp);
        em=mix(em,vec3(1,.95,.75),pow(temp,2.));em*=1.+2.*temp*temp;
        vec3 vel=normalize(vec3(-hit.z,0,hit.x));
        float beta=.65*sqrt(1./r);
        float approach=dot(vel,normalize(prev-np));
        float beam=pow(max(.12,1.+beta*approach),-3.);
        float red=sqrt(max(.04,1.-2./r));
        float bands=.82+.18*n;
        float radial=exp(-max(r-2.7,0.)*.12);
        disk+=em*beam*red*bands*(.35+.65*n)*radial*1.8;
      }
    }
    prev=np;pos=np;phi=phn;u=un;du=dun;
    if(u> .5){captured=true;break;}
    if(u<=0.||(phi>.2&&u<1./32.&&du<0.))break;
  }
  vec3 er=normalize(pos),et=-sin(phi)*e1+cos(phi)*e2;
  vec3 dir=normalize(er*(-du/max(u*u,.00001))+et/max(u,.00001));
  vec3 bg=sky(dir,t,3.);
  float b=r0*sa/sqrt(f),crit=5.196152423;
  float cap=float(captured);
  float shadow=1.-smoothstep(crit*.965,crit*1.035,b);
  float visible=smoothstep(crit*.965,crit*1.035,b)*(1.-cap);
  shadow=max(shadow,cap);
  disk*=visible*emerge;bg*=visible;
  float ring=exp(-abs(b-crit)*22.)*emerge;
  vec3 col=bg+disk+vec3(1,.82,.48)*ring*(1.5+crossings*.4);
  col+=vec3(.5,.7,1.)*pow(ring,2.)*2.;
  float white=smoothstep(75.,78.,t);
  vec3 bleached=vec3(1.)*(1.-shadow)+vec3(0.)*shadow;
  col=mix(col,bleached,white);
  return col*emerge+(1.-emerge)*sky(rd,t,3.);
}

vec3 orbitPelicans(vec2 uv,float t){
  float fade=1.-smoothstep(58.,64.,t);
  if(fade<=.001)return vec3(0);
  vec3 col=vec3(0);
  for(int k=0;k<4;k++){
    float fk=float(k),a=t*(1.1+fk*.12)+fk*1.7;
    float rad=mix(1.25,.32,smoothstep(55.,63.,t))*(1.-fk*.12);
    vec2 c=vec2(cos(a)*rad,sin(a)*rad*.55);
    for(int j=0;j<12;j++){
      float fj=float(j),aa=a-fj*.06,bb=a-(fj+1.)*.06;
      float rr=mix(1.25,.32,smoothstep(55.,63.,t))*(1.-fk*.12);
      vec2 p0=vec2(cos(aa)*rr,sin(aa)*rr*.55),p1=vec2(cos(bb)*rr,sin(bb)*rr*.55);
      float d=sdSeg(uv,p0,p1);
      vec3 tc=k==0?vec3(.1,.5,1):k==1?vec3(.7,.1,1):k==2?vec3(1,.1,.5):vec3(1,.4,.1);
      col+=tc*exp(-d*38.)*.28*fade;
    }
    vec2 q=(uv-c)/.065;
    vec3 ch=character2D(q,t+fk*.1,1.,2.,vec3(0));
    float m=max(max(ch.r,ch.g),ch.b);col=mix(col,ch*vec3(1.2,.5+.5*fade,.4+.6*fade),smoothstep(.02,.15,m)*fade);
  }
  return col;
}

vec3 finalLoop(vec2 uv,float t){
  if(t<80.){
    float r=mix(.34,.055,smoothstep(78.,80.,t));
    return mix(WHITE,vec3(0),mask(sdCircle(uv,r)));
  }
  float z=smoothstep(80.,82.,t),s=mix(1.8,1.,z);
  vec2 E=vec2(.095,.485),C=vec2(0),P=mix(C,E,z);
  vec2 q=E+(uv-P)/s;
  vec3 col=drawing(q,t);
  float aperture=mix(.055,4.,smoothstep(80.,81.7,t));
  col=mix(WHITE,col,mask(length(uv-P)-aperture));
  float dotm=mask(sdCircle(uv-P,mix(.055,.037,z)))*(1.-smoothstep(.75,1.,z));
  col=mix(col,vec3(0),dotm);
  return col;
}

vec3 handheldDrawing(vec2 p,float t,vec2 fc){
  vec3 bg=vec3(.78,.86,.42);
  bg=mix(bg,vec3(.62,.74,.30),step(.58,n2(vec2(p.x*3.+t*.1,p.y*4.)))*.32);
  for(int k=0;k<3;k++){
    float fk=float(k);vec2 c=vec2(mod(t*.035+fk*.73,2.4)-1.2,.48+fk*.13);
    vec2 q=p-c;float cloud=mask(sdEll2(q,vec2(.18,.055)))+mask(sdEll2(q-vec2(.12,.025),vec2(.12,.05)));
    bg=mix(bg,vec3(.90,.94,.65),min(cloud,1.)*.75);
  }
  float r1=-.04+.15*abs(sin(p.x*3.2+t*.08))+.05*n2(vec2(p.x*5.,2.));
  bg=mix(bg,vec3(.35,.48,.18),step(p.y,r1)*step(-.82,p.y)*.72);
  float r2=-.18+.11*abs(sin(p.x*5.1-t*.05));
  bg=mix(bg,vec3(.20,.32,.10),step(p.y,r2)*step(-.82,p.y)*.65);
  bg=mix(bg,vec3(.12,.20,.08),mask(abs(p.y+.82)-.009));
  float sd=sdCircle(p-vec2(1.05,.64),.19);
  bg=mix(bg,vec3(.90,.90,.40),mask(abs(sd)-.018));
  vec3 col=character2D(p,t,0.,0.,bg);
  float l=clamp(dot(col,vec3(.3,.59,.11)),0.,1.);
  float d=mod(floor(fc.x/4.)+2.*floor(fc.y/4.),4.)/4.;
  l=clamp(l+(d-.5)*.16,0.,1.);
  if(l<.25)return vec3(.08,.16,.06);
  if(l<.50)return vec3(.25,.38,.12);
  if(l<.75)return vec3(.48,.62,.22);
  return vec3(.78,.86,.42);
}

float letter(vec2 p,int n){
  float d=1e3;
  if(n==0){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.2,.9)));d=min(d,sdSeg(p,vec2(.2,.9),vec2(.8,.9)));d=min(d,sdSeg(p,vec2(.8,.9),vec2(.8,.5)));d=min(d,sdSeg(p,vec2(.8,.5),vec2(.2,.5)));}
  if(n==1){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.2,.9)));d=min(d,sdSeg(p,vec2(.2,.9),vec2(.8,.9)));d=min(d,sdSeg(p,vec2(.2,.5),vec2(.8,.5)));d=min(d,sdSeg(p,vec2(.2,.1),vec2(.8,.1)));}
  if(n==2){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.2,.9)));d=min(d,sdSeg(p,vec2(.2,.1),vec2(.8,.1)));}
  if(n==3){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.2,.9)));d=min(d,sdSeg(p,vec2(.2,.9),vec2(.8,.9)));d=min(d,sdSeg(p,vec2(.2,.1),vec2(.8,.1)));}
  if(n==4){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.2,.9)));d=min(d,sdSeg(p,vec2(.2,.9),vec2(.8,.9)));d=min(d,sdSeg(p,vec2(.2,.1),vec2(.8,.1)));d=min(d,sdSeg(p,vec2(.2,.5),vec2(.8,.5)));}
  if(n==5){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.2,.9)));d=min(d,sdSeg(p,vec2(.8,.1),vec2(.8,.9)));d=min(d,sdSeg(p,vec2(.2,.9),vec2(.8,.9)));d=min(d,sdSeg(p,vec2(.2,.5),vec2(.8,.5)));}
  if(n==6){d=min(d,sdSeg(p,vec2(.2,.1),vec2(.2,.9)));d=min(d,sdSeg(p,vec2(.8,.1),vec2(.8,.9)));d=min(d,sdSeg(p,vec2(.2,.9),vec2(.8,.1)));}
  return d;
}

vec3 amigaDrawing(vec2 p,float t,vec2 fc){
  vec3 bg=mix(vec3(.12,.015,.25),vec3(.55,.08,.35),clamp(p.y*.5+.5,0.,1.));
  vec2 sg=floor(p*70.);float st=step(.982,hash21(sg))*step(.05,p.y);
  bg+=vec3(.8,.9,1.)*st*(.5+.5*sin(t*5.+hash21(sg)*6.));
  float r1=.02+.15*abs(sin(p.x*4.+t*.1))+.05*n2(vec2(p.x*7.,t*.1));
  bg=mix(bg,vec3(.06,.025,.18),step(p.y,r1)*step(-.15,p.y)*.85);
  float r2=-.10+.10*abs(sin(p.x*6.-t*.08));
  bg=mix(bg,vec3(.02,.12,.22),step(p.y,r2)*step(-.22,p.y)*.8);
  if(p.y<-.12){
    float z=1./max(.03,-.12-p.y);vec2 g=vec2(p.x*z*2.+t*.4,z*2.);
    float chk=mod(floor(g.x)+floor(g.y),2.);
    bg=mix(bg,mix(vec3(.03,.08,.22),vec3(.8,.12,.45),chk),.82);
    float shimmer=pow(.5+.5*sin(g.y*8.+t*5.+n2(g)*3.),8.);
    bg+=vec3(.2,.5,.8)*shimmer*.35;
  }
  for(int i=0;i<7;i++){
    float y=.15+float(i)*.12,h=.025+.018*sin(t*4.+float(i));
    bg=mix(bg,vec3(.9,.1+.1*float(i),.5-.05*float(i)),mask(abs(p.y-y)-h));
  }
  float sd=sdCircle(p-vec2(1.05,.64),.22);
  float stripe=step(.45,fract(p.y*18.-t));
  bg=mix(bg,mix(vec3(1,.15,.04),vec3(1,.8,.08),stripe),mask(sd)*.85);
  for(int i=0;i<7;i++){
    float fi=float(i);vec2 q=(p-vec2(-1.25+fi*.27+.12*sin(t*2.+fi),.62))/vec2(.18,.25);
    float inside=step(0.,q.x)*step(q.x,1.)*step(0.,q.y)*step(q.y,1.);
    vec3 tc=vec3(.5+.5*sin(fi+t),.5+.5*sin(fi+t+2.),.5+.5*sin(fi+t+4.));
    bg=mix(bg,tc,mask(letter(q,i)-.045)*inside*.85);
  }
  vec3 normal=character2D(p,t,0.,0.,bg),wire=character2D(p,t,0.,1.,bg);
  return mix(normal,wire,smoothstep(16.,18.,t));
}

vec3 scene(vec2 uv,float t){
  if(t<6.)return drawing(uv,t);
  if(t<11.){
    float ps=max(3.,uRes.y/180.);vec2 p=pixelUV(gl_FragCoord.xy,ps,uRes);
    vec3 a=drawing(uv,t),b=handheldDrawing(p,t,gl_FragCoord.xy);
    float px=smoothstep(6.,8.,t);vec3 col=mix(a,b,px);
    col*=1.-px*.06*(1.-sin(gl_FragCoord.y*PI));
    col+=.025*sin(gl_FragCoord.x*.7+t*30.)*step(.96,hash21(vec2(floor(gl_FragCoord.y),floor(t*10.))))*px;
    return col;
  }
  if(t<18.){
    float ps=max(3.,uRes.y/180.);vec2 p=pixelUV(gl_FragCoord.xy,ps,uRes);
    float c=smoothstep(11.,13.,t);
    vec3 old=handheldDrawing(p,t,gl_FragCoord.xy),col=amigaDrawing(p,t,gl_FragCoord.xy);
    col=mix(old,col,c);
    col*=mix(.94+.06*sin(gl_FragCoord.y*PI),.88+.12*sin(gl_FragCoord.y*PI),c);
    col+=.025*sin(gl_FragCoord.x*.7+t*30.)*step(.96,hash21(vec2(floor(gl_FragCoord.y),floor(t*10.))))*(1.-c);
    if(t>16.)col=mix(col,render3D(uv,t,0.,0.,1.),smoothstep(16.,18.,t));
    return col;
  }
  if(t<30.){
    float style=1.-smoothstep(22.,25.,t);
    float launch=0.,cosmic=0.;
    return render3D(uv,t,launch,cosmic,style);
  }
  if(t<55.){
    float launch=smoothstep(30.,33.,t);
    float cosmic=smoothstep(46.,49.,t);
    float style=0.;
    vec3 col=render3D(uv,t,launch,cosmic,style);
    if(t<48.)col=asciiPass(col,uv,t);
    col+=companions(uv,t)*smoothstep(46.,47.,t)*(1.-smoothstep(53.,55.,t));
    col+=spaceDecor(uv,t)*smoothstep(46.,48.,t);
    return col;
  }
  if(t<58.){
    float z=smoothstep(55.,58.,t);
    vec3 old=render3D(uv,t,1.,1.,0.);
    old+=companions(uv,t)*(1.-smoothstep(53.,55.,t));
    old+=spaceDecor(uv,t);
    vec3 bh=blackHole(uv,t,smoothstep(55.,58.,t));
    bh+=orbitPelicans(uv,t);
    return mix(old,bh,z);
  }
  if(t<78.){
    float emerge=smoothstep(55.,58.,t);
    vec3 col=blackHole(uv,t,emerge);
    col+=orbitPelicans(uv,t);
    return mix(col,finalLoop(uv,t),smoothstep(77.5,78.,t));
  }
  return finalLoop(uv,t);
}

void main(){
  vec2 uv=(2.*gl_FragCoord.xy-uRes)/uRes.y;
  float t=mod(uTime,82.);
  vec3 col=scene(uv,t);
  FragColor=vec4(max(col,0.),1.);
}
