layout(binding=1) uniform sampler2D history;
vec3 base(vec2 uv){return texture(img,uv).rgb;}
float lightAt(vec2 uv){
    vec4 c=texture(img,uv);
    return dot(c.rgb,vec3(.31,.53,.16))*(.57+.43*c.a)+.34*c.a;
}
vec3 ascii(vec2 uv){
    vec2 grid=floor(view.xy/vec2(6.5,9.)*1080./view.y);
    float blow=S(44.,46.6);
    vec2 p=uv*grid;
    p.x+=.6*step(.96,hash(floor(p.y)+floor(t*19.)));
    float id=hash(floor(p.x));
    p.y+=blow*blow*id*17.;
    vec2 cell=floor(p);
    vec2 v=(cell+.5)/grid;
    vec2 e=1./grid;
    float l=lightAt(v);
    vec2 grad=vec2(lightAt(v+vec2(e.x,0)),lightAt(v+vec2(0,e.y)))-l;
    float edge=length(grad);
    float rain=fract(cell.y*.013+t*(.24+.4*id)+id*55.);
    l+=.57*pow(rain,18.)+.13*edge;
    int index=clamp(int(11.*l),0,9);
    if(edge>.33&&l<.6)index=grad.x*grad.y>0.?4:5;
    int symbol=int[11](262144,4210688,37008,320512,541729,74824,419424,431766,719610,506262,1048575)[index];
    ivec2 px=ivec2(fract(p)*vec2(5,7));
    float dotPixel=px.x>=4||px.y>=6?0.:float((symbol>>(4*(5-px.y)+3-px.x))&1);
    float glow=dotPixel+.114+pow(rain,26.)*.24;
    glow+=blow*pow(rand(cell),29.)*exp(-dot2(fract(p)-.5)*15.)*6.;
    vec3 col=vec3(.052,.98,.374)*glow*l*1.35;
    return col+.15*l*glow*white;
}
void main(){
    vec2 uv=gl_FragCoord.xy/view.xy;
    vec3 c=base(uv);
    if(mono>0.)c=mix(c,ascii(uv),mono);
    // Selective focus on the coast. Radial integration of motion in flight.
    float motion=band(30.,39.)+.46*band(46.,55.);
    if(motion+coast>0.){
        float far=1.-texture(img,uv).a;
        vec3 blur=black;
        for(float i=0.;i<9.;i++){
            vec2 v=dir(i*2.4)*.00031*i*coast+motion*(uv-.5)*.0034*i;
            blur+=base(uv-v);
        }
        c=mix(c,blur/9.,far*(.54*coast+.54*motion));
    }
    if(view.w>0.&&view.w<.052&&t>5.1&&t<56.){
        float persist=.19*lcd+.25*mono+.102*(coast+motion);
        c=mix(c,texture(history,uv).rgb,pow(persist,view.w*60.));
    }
    float amount=band(16.,76.)*(1.-mono);
    if(amount>.0){
        vec3 bloom=black;
        for(float i=0.;i<28.;i++){
            vec2 v=dir(i*2.4)*(.001+.061*sq(i/28.));
            vec3 b=base(uv+v*vec2(.5625,1.));
            bloom+=b*smoothstep(.51,1.2,length(b));
        }
        c+=amount*(.008+.015*wire)*bloom;
        c*=1.-amount*.13*dot2(screen());
    }
    c*=1.-(.062*lcd+.13*retro+.088*mono)*(.5+.5*cos(gl_FragCoord.y*2.62));
    frag=vec4(c,1);
}
