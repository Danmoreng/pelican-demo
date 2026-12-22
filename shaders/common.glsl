layout(location=0) uniform vec4 view;
uniform sampler2D img;
out vec4 frag;
const float pi=3.14159265, tau=6.2831853;
const vec3 white=vec3(1), black=vec3(0);
float t=view.z;
float sat(float v){return clamp(v,0.,1.);}
float sq(float v){return v*v;}
float dot2(vec2 v){return dot(v,v);}
float dot2(vec3 v){return dot(v,v);}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
vec2 dir(float a){return vec2(cos(a),sin(a));}
vec2 screen(){return (gl_FragCoord.xy-.5*view.xy)/view.y;}
float S(float a,float b){return smoothstep(a,b,t);}
float band(float a,float b){return S(a-1.,a+1.)*(1.-S(b-1.,b+1.));}
float hash(float n){
    uint v=uint(int(n))*747796405u+2891336453u;
    v=((v>>((v>>28u)+4u))^v)*277803737u;
    return float((v>>22u)^v)/4294967296.;
}
float rand(vec2 p){return hash(dot(p,vec2(1,317)));}
float noiseAt(vec2 p){
    vec2 i=floor(p),u=fract(p);
    u=u*u*(3.-2.*u);
    return mix(mix(rand(i),rand(i+vec2(1,0)),u.x),mix(rand(i+vec2(0,1)),rand(i+1.),u.x),u.y);
}
float fbm(vec2 p){
    float a=0.,w=.5;
    for(int i=0;i<6;i++){
        a+=w*noiseAt(p);
        p=mat2(1.6,1.3,-1.3,1.6)*p;
        w*=.5;
    }
    return a;
}
vec3 spectrum(float a){return .55+.45*cos(a+vec3(0,4,2));}


// Run the final drawing on negative time. Its speed is one revolution
// per second on both sides of zero. Integrate changes to avoid phase jumps.
float ride=t>75.?t-82.:t;
float leg=tau*(ride+.1*max(ride-6.,0.)+.2*max(ride-22.,0.));
float bob=.039*sin(leg*2.);
float flying=band(30.,54.);
float wire=band(16.,22.);
float coast=band(22.,30.);
float detail=smoothstep(5.,14.,ride);
float bank=band(29.,41.)*sin(t*1.63);
float yaw=band(16.,22.)*.28*sin(t*1.2)+coast*(-.13+.45*sin(t*.71))
    -1.32*band(30.,40.)+.23*bank+band(45.,56.)*.48*sin(t*1.8);
vec2 face=vec2(.21+.025*cos(leg),1.31+bob*.42);
vec2 pupil=face+vec2(.104,.066);
float beat=exp(-5.*fract(t*2.));
float road=-.345;
float ink=1.-smoothstep(5.,7.,ride);
vec3 gold=vec3(1,.53,.065), ruby=vec3(1,.04,.12), ice=vec3(.02,.85,1);

float lcd=smoothstep(5.5,6.65,ride)*(1.-S(10.65,11.35));
float retro=band(11.,16.);
float cinema=band(21.9,75.);
float mono=band(39.,46.);
float swing=.25*bank;
float snow(float x,float w){return 1.-smoothstep(0.,w,abs(x));}
float stroke(vec2 p,vec2 a,vec2 b){
    vec2 v=b-a;
    return length(p-a-v*sat(dot(p-a,v)/dot2(v)));
}
float stars(vec2 p){
    float n=0.;
    for(float i=0.;i<3.;i++){
        vec2 q=fract(p)-.5;
        float f=rand(floor(p));
        float a=pow(f,17.)*(.75+.25*sin(37.*f+t*3.));
        n+=a*(exp(-dot2(q)*320.)+exp(-length(q)*13.)*.48);
        p=rot(.76)*p*2.13;
    }
    return n;
}
