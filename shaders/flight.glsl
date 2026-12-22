
// A chain of sixfold rings with recursively packed satellites.
// y carries recursion depth, z the distance to the flight path.
vec2 path(float z){return .84*vec2(sin(z*.62),cos(z*.384));}
vec3 foam(vec3 p){
    vec2 v=p.xy-path(p.z);
    float cell=floor((p.z+1.23)/2.46);
    v=rot(cell*.419)*v;
    float angle=atan(v.y,v.x);
    vec3 q=vec3(rot(-round(angle*3./pi)*pi/3.)*v, p.z-cell*2.46);
    q.x-=2.38;
    float scale=1.,d=length(q)-1.108,trap=0.;
    // Each face of the box fold gets a smaller tangent sphere.
    // Successive folds repeat the construction at 1/3.68 scale.
    for(int i=1;i<=4;i++){
        q=abs(q);
        q=(q-vec3(.77,.929,.827))*3.68;
        scale*=3.68;
        float r=(length(q)-1.04)/scale;
        if(r<d){d=r;trap=float(i);}
    }
    return vec3(d,trap,length(v));
}
vec3 flight(vec2 uv){
    float z=(t-30.)*2.39+.068*sin(t*tau);
    vec3 cam=vec3(path(z),z);
    vec3 rd=normalize(vec3(rot(swing)*uv*1.65+.34*(path(z+1.6)-cam.xy),1));
    float glow=0.,travel=0.,weight=1.;
    vec3 col=black;
    for(int bounce=0;bounce<2;bounce++){
        float l=0.;
        vec3 p,m;
        int i=0;
        for(;i<90;i++){
            p=cam+l*rd;
            m=foam(p);
            if(m.x<.00048*(1.+l)||l>12.)break;
            glow+=min(.011,.003/(.2+m.x*41.));
            l+=m.x*.77;
        }
        travel+=l;
        if(l>12.)break;
        vec2 e=vec2(.00052*(1.+l),0);
        vec3 n=normalize(vec3(foam(p+e.xyy).x,foam(p+e.yxy).x,foam(p+e.yyx).x)-m.x);
        vec3 light=normalize(vec3(path(p.z)-p.xy,1.8*cos(p.z*1.7-t)));
        float ao=sat(foam(p+n*.096).x*9.)*.72+.28;
        float metal=.5+.5*cos(m.y*2.38+p.z*.74);
        float banding=abs(fract(n.y*3.+.24*sin(n.x*8.))-.5);
        float seam=pow(metal,12.)*.272+exp(-banding*96.);
        vec3 fire=vec3(1,.34,.044);
        vec3 base=mix(vec3(.037,.278,.612),fire,metal);
        vec3 reflection=reflect(rd,n);
        float spec=pow(sat(dot(reflection,light)),35.);
        float edge=pow(1.-abs(dot(rd,n)),3.);
        vec3 steel=base*(sat(dot(light,n))*.76+.11+.53*edge)*ao+spec;
        steel+=fire*(.66+beat)*seam*1.88;
        steel+=vec3(.11,.67,1)*pow(sat(.5+.5*reflection.y),12.)*.68;
        col+=weight*steel*exp(-travel*.094)*sat(1.-float(i)/99.);
        weight*=.46+.39*edge;
        rd=reflection;
        cam=p+n*.007;
    }
    col+=vec3(.032,.174,.47)*(glow*.35+sat(travel*.046));
    return col;
}

// High and low frequency structure on the celestial sphere. The same
// function is sampled by the escape direction of the geodesic integrator.
vec3 galaxy(vec3 v){
    vec2 p=vec2(atan(v.x,-v.z),asin(clamp(v.y,-1.,1.)));
    p=rot(.47)*p+vec2(.064*t-3.34,.056*sin(t*.4));
    float haze=fbm(3.2*p+fbm(5.*p));
    float gas=fbm(8.*p+vec2(1.7*haze,.08*t));
    float band1=exp(-abs(p.y+.37*haze-.16)*4.);
    vec3 dust=mix(vec3(.091,.084,.472),vec3(.984,.126,.524),smoothstep(.33,.75,haze));
    dust*=pow(gas,3.)*6.*band1;
    dust+=vec3(.23,.41,.8)*pow(haze,4.)*2.;
    dust*=.29+smoothstep(.34,.72,gas);
    float spark=stars(p*37.);
    return vec3(.009,.007,.052)+dust+spark*(vec3(.61,.8,1.22)+gas);
}
vec3 planets(vec2 p,vec3 col){
    float fly=t-50.;
    vec2 spiral=rot(-.49)*(p-vec2(-.522-.042*fly,.248))*vec2(4.,8.5);
    float rad=length(spiral);
    float arm=.5+.5*cos(3.*atan(spiral.y,spiral.x)+6.*log(rad+.047));
    col+=vec3(.39,.63,1.)*exp(-2.16*rad)*(.24+3.4*arm*fbm(spiral*11.));
    col+=vec3(1,.74,.46)*exp(-9.*rad)*1.84;
    vec2 moon=(p-vec2(-.652-.109*fly,-.19+.017*fly))/.091;
    float disk=length(moon);
    if(disk<1.){
        vec3 n=vec3(moon,sqrt(1.-disk*disk));
        col=vec3(.035,.024,.092)+vec3(.33,.51,1)*sat(dot(n,vec3(.8,.45,-.29)))*(.4+fbm(moon*3.));
    }
    col+=vec3(.104,.243,.53)*exp(-19.*abs(disk-1.));
    vec2 v=rot(-.34)*(p-vec2(.378-fly*.099,.146-.066*sin(fly*.8)))/.233;
    float r=length(v);
    float rings=length(v*vec2(1.,4.72));
    vec3 sun=vec3(-.84,.49,.21);
    if(r<1.){
        vec3 n=vec3(v,sqrt(1.-r*r));
        float stripe=noiseAt(vec2(38.*v.y,.0))+.22*sin(131.*v.y);
        vec3 bands=mix(vec3(.51,.198,.34),vec3(1,.795,.516),stripe);
        col=bands*(.12+sat(dot(n,sun)))+pow(r,12.)*vec3(.16,.3,.78);
    }
    col+=.203*vec3(.45,.44,.99)*exp(-abs(r-1.)*12.);
    if((r>=1.||v.y<0.)&&rings>1.24&&rings<2.11){
        float dust=noiseAt(vec2(rings*114.,0));
        col=mix(col,mix(vec3(.65,.39,.68),vec3(.99,.88,.71),dust),
            (.31+dust*.61)*smoothstep(.011,.026,abs(rings-1.719)));
    }
    for(float i=0.;i<18.;i++){
        float f=hash(i+33.);
        vec2 a=p-vec2(fract(f-fly*(.072+.21*f))*2.2-1.1,hash(i+123.)-.56);
        float radius=.011+.043*pow(f,4.);
        float d=length(a)/radius;
        if(d<1.2){
            float h=fbm(a*87.);
            if(d<.77+.39*h)col=vec3(.5,.4,.55)*h*(.27+sat(dot(a/radius,sun.xy)))+.03;
        }
    }
    return col;
}

// Units G = c = M = 1. u = 1/r. A ray lies in the span of the observer
// and its direction on the image plane. u'' + u = 3u^2,  u' = du/dphi.
// RK4 with shorter angular steps near the unstable photon orbit.
// Test the equatorial plane on every step, interpolating the crossing.
float force(float u){return u*(3.*u-1.);}
vec3 horizon(vec2 p){
    float capture=S(54.,63.);
    float age=S(62.,75.);
    float shadow=.002+.174*capture+.088*age;
    float bleach=S(74.65,76.45);
    float radius=length(p);
    float circle=mix(shadow,.029,S(76.06,77.92));
    float outside=smoothstep(circle-.0006,circle+.0006,radius);
    if(bleach>=1.)return vec3(outside);
    float critical=sqrt(27.);
    float u=min(1./42.,shadow/5.05);
    float tangent=critical*sqrt(1.-2.*u)*u;
    float angle=atan(radius*tangent/(shadow*sqrt(1.-tangent*tangent)));
    float impact=max(.00001,sin(angle)/(u*sqrt(1.-2.*u)));
    float speed=cos(angle)/impact;
    vec3 basis=vec3(p/max(radius,.000001),0);
    vec3 north=vec3(0,0,1);
    float tilt=mix(.427,.064,age);
    vec3 pole=vec3(dir(1.88-.68*age+.073*sin(t*.647))*cos(tilt),sin(tilt));
    float height=pole.z;
    float phi=0.;
    float zMom=dot(cross(north,basis),pole)*impact;
    vec3 color=black;
    float opacity=1.;
    for(int i=0;i<512;i++){
        float stepSize=(.038+.043*smoothstep(.008,.22,abs(.33333-u)))*min(1.,impact);
        float h=stepSize*.5;
        float a=force(u);
        float k=force(u+h*speed);
        float m=force(u+h*(speed+h*a));
        float n=force(u+stepSize*(speed+h*k));
        float next=u+stepSize*(speed+h*(a+k+m)/3.);
        speed+=stepSize*(a+2.*k+2.*m+n)/6.;
        vec3 point=north*cos(phi+stepSize)+basis*sin(phi+stepSize);
        float b=dot(pole,point);
        if(b*height<0.){
            float f=height/(height-b);
            float inv=mix(u,next,f)+h*h*(a+k)*f*(f-1.);
            if(inv>.036&&inv<.175){
                float r=1./inv;
                float longitude=phi+stepSize*f;
                vec3 at=north*cos(longitude)+basis*sin(longitude);
                float theta=atan(dot(at,normalize(cross(pole,north))),at.z/cos(tilt));
                float omega=inv*sqrt(inv);
                float doppler=sqrt(1.-3.*inv)/(1.+zMom*omega);
                // Temperature, radial shear and turbulence of a thin disk.
                float turn=theta-omega*(t-62.)*48.;
                float gas=fbm(vec2(1.16*r,0)+dir(turn)*1.62);
                float rings=fbm(vec2(3.8*r+gas*1.76,cos(turn)*3.1));
                float temp=pow(6.*inv,1.65)*doppler;
                float emission=(.24+2.7*rings*gas)*smoothstep(.036,.073,inv)*(1.-smoothstep(.163,.175,inv));
                vec3 hot=vec3(1.,.092+.67*temp,.018+.435*temp*temp);
                color+=hot*temp*emission*opacity*pow(doppler,2.)*3.1;
                opacity*=1.-.37*sat(emission);
            }
        }
        if(next<0.){
            phi+=stepSize*u/(u-next);
            vec3 outDir=north*cos(phi)+basis*sin(phi);
            outDir.xz=rot(.29*sin(t*.37)*capture)*outDir.xz;
            color+=(galaxy(outDir)*(.84-.52*capture)+stars(outDir.xy*94.)*.49*capture)*opacity;
            break;
        }
        if(next>=.5)break;
        height=b;phi+=stepSize;u=next;
    }
    float rim=abs(impact-critical);
    color+=vec3(1,.54,.24)*(.38*exp(-rim*7.)+1.68*exp(-rim*97.));
    color=1.-exp(-color*vec3(1.18,.92,.75)*(1.+bleach*7.));
    return mix(color,vec3(outside),mix(smoothstep(0.,.68,bleach),bleach,outside));
}
