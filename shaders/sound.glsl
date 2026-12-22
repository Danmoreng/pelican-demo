
// 48 kHz, one pixel per stereo sample. Each draw produces exactly one beat.
// Pitch offsets are in semitones from D4. 164 beats = 41 bars.
float hz(float key){return 293.66477*exp2(key/12.);}
float root(int bar){
    if(bar>=28&&bar<39)
        return float(int[6](-3,-7,-10,-8,-3,-5)[bar%6]);
    return float(int[8](0,-7,-3,-5,-7,0,-10,-5)[bar%8]);
}
float chord(float key,int n){
    return key+(n==0?0.:n==1?(key==-3.||key==-10.||key==-8.?3.:4.):n==2?7.:n==3?12.:14.);
}
float env(float x,float decay){
    return sat(x*482.)*exp(-decay*max(x,0.));
}
float saw(float x){return 2.*fract(x)-1.;}
vec2 stereo(float x,float detune){return sin(tau*x*vec2(1.-detune,1.+detune));}
void main(){
    float sampleNo=floor(gl_FragCoord.x)+500.*floor(gl_FragCoord.y);
    float timeInBeat=sampleNo/48000.;
    float index=t*24000.+sampleNo;
    int bar=int(t)/4;
    float age=timeInBeat+mod(t,4.)*.5;
    t=t*.5+timeInBeat;
    float key=root(bar);
    float chip=band(6.,11.)+.57*band(11.,16.);
    float beach=band(22.,30.);
    float analog=band(16.,22.);
    float space=band(46.,55.);
    float drive=band(11.,55.)-.68*band(39.,46.)-.37*beach;
    float rush=band(29.,39.)+band(46.,56.);
    float heavy=band(55.,76.);
    float glitch=band(39.,46.);
    float duck=1.-.61*drive*exp(-timeInBeat*11.);
    vec2 music=vec2(0);
    // Eight-note question / answer with FM mallets, pulse wave variation,
    // a detuned octave and a filtered, alternating dotted-eighth delay.
    for(int tap=0;tap<13;tap++){
        float delay=tap<5?float(tap)*.375:.041+.724*hash(float(tap*29));
        float play=t-delay;
        if(play<0.)continue;
        float velocity=tap<5?exp(-float(tap)*.911):.083*exp(-delay*1.52);
        vec2 pan=tap==0?vec2(1):mix(vec2(1,.27),vec2(.27,1),float(tap%2));
        for(int j=0;j<4;j++){
            int stepNo=int(floor(play*4.))-j;
            if(stepNo<0)continue;
            int phrase=stepNo%32;
            int pitch=int[32](4,-1,7,9,14,-1,12,9, 7,-1,4,2,4,-1,-1,2,
                               4,-1,7,9,16,-1,14,9, 7,9,12,-1,7,-1,2,-1)[phrase];
            if(pitch<0)continue;
            float a=play-float(stepNo)*.25;
            float f=hz(float(pitch))*(stepNo>=88&&stepNo<120?.5:1.);
            if(tap>=5)f*=1.+.009*sin(float(tap)*7.);
            if(stepNo>=120&&stepNo<155&&phrase%4!=0)f*=.5;
            float cycle=f*a+.004*sin(a*32.);
            float phase=tau*cycle;
            float toy=sin(phase+.73*exp(-12.*a)*sin(phase*3.01))+.23*sin(phase*2.002);
            float pulse=.72*tanh(7.*sin(phase))+.17*saw(cycle*.5);
            vec2 lead=vec2(mix(toy,pulse,chip));
            lead+=drive*(.34*stereo(cycle*.5,.006)+.39*stereo(cycle,.003)
                      +rush*.19*stereo(cycle*2.,.002));
            lead+=analog*.26*tanh(4.*stereo(cycle*.5,.014));
            lead+=space*(.37*stereo(cycle*1.4983,.004)+.27*stereo(cycle*.75,.009));
            float envelope=env(a,7.83-3.1*drive+chip*4.-2.4*beach-1.6*space)*sat((1.-a)*17.);
            music+=lead*envelope*pan*velocity*(.214+.062*chip);
        }
    }
    music*=1.-.925*heavy-.46*glitch-.36*band(30.,39.);
    // String section. Overlap the last bar's release with each attack.
    vec2 strings=vec2(0);
    for(int j=0;j<2;j++){
        float a=age+2.*float(j);
        float k=root(max(0,bar-j));
        float e=smoothstep(0.,.44,a)*(1.-smoothstep(2.,3.84,a));
        for(int note=0;note<5;note++){
            float v=hz(chord(k,note))*a*.5;
            float phase=tau*v;
            vec2 choir=stereo(v,.0036)+.52*stereo(2.*v,.0017);
            choir+=.36*stereo(v*.5,.007)+.21*stereo(v*3.,.0048);
            choir+=.19*sin(phase*vec2(1.007,.993)+sin(phase*2.+t*.77));
            strings+=choir*e*.044;
        }
    }
    music+=strings*(.29*band(2.,6.)+band(14.,77.)*(.86+.33*heavy+.69*beach+.28*space))*duck;
    // A sixteenth-note running figure and an answering voice one octave up.
    int n=int(floor(age*8.));
    float a=mod(timeInBeat,.125);
    float tone=chord(key,int[8](0,2,3,1,4,2,3,2)[n%8]);
    float ar=hz(tone+12.+12.*float(n%5==1))*a;
    float arp=.036*drive+.184*band(30.,39.)+.093*space+.124*glitch+.078*chip;
    music+=arp*env(a,21.)*sat((.125-a)*100.)*(.79*stereo(ar,.005)+
                 .39*sin(tau*ar*(1.+glitch*floor(hash(float(n))*4.))));
    // Syncopated octave bass and a descending resonant sub.
    float b=mod(timeInBeat,.25);
    float bass=hz(key-24.)*b;
    float osc=tau*bass;
    float bassline=sin(osc+.74*exp(-12.*b)*sin(osc))+
        .32*tanh(3.*sin(osc*2.))+.16*saw(bass*(2.+2.*float(n%4==2)));
    music+=bassline*env(b,2.1)*sat((.25-b)*60.)*duck*(.217*drive+.112*chip);
    music+=heavy*(.219*stereo(hz(key-24.)*age,.002)+.109*stereo(hz(key-36.)*age,.003))
        *smoothstep(.0,.21,age)*smoothstep(.0,.46,2.-age);
    // Synthesized kick, clap, noise hats and granular fills.
    float noise=hash(index)*2.-1.;
    float high=noise-(hash(index-1.)*2.-1.);
    float kick=timeInBeat;
    float drums=.62*sin(tau*(49.*kick+2.36*(1.-exp(-32.*kick))))*env(kick,10.4);
    drums+=.074*high*env(kick,97.);
    if(mod(age,1.)>=.5){
        float sn=kick;
        float clap=env(sn,16.)+.63*env(sn-.017,26.)+.52*env(sn-.034,18.);
        drums+=.16*noise*clap+.25*env(sn,27.)*sin(tau*sn*(177.+44.*exp(-34.*sn)));
    }
    drums+=high*env(a,mod(timeInBeat,.5)>.24?41.:83.)*(.081+.043*rush);
    if(n>=14&&bar%4==2)drums+=.21*noise*env(a,26.);
    music+=drums*(drive+.29*chip+.61*band(55.,62.));
    float stutter=hash(float(n+bar*43));
    float tick=mod(a,stutter>.57?.03125:.125);
    music+=glitch*(drums*.34+.217*env(tick,42.)*tanh(5.*sin(211.*tick*floor(23.*stutter+1.))));
    music*=1.-glitch*step(stutter,.41)*smoothstep(.024,.073,a)*sat((.125-a)*100.);
    music+=heavy*.074*stereo(hz(key+7.)*age,.002)*sin(pi*age*.5)*S(62.,74.);
    // Breath before a change of scene. The low bell answers the opening.
    float sweep=0.;
    for(int j=0;j<10;j++){
        float d=t-float(int[10](6,11,16,22,30,39,46,55,63,75)[j]);
        sweep+=exp(-abs(d)*3.2);
    }
    music+=sweep*(.083*high+.064*stereo(117.*t,.005));
    music*=smoothstep(0.,.018,t)*(1.-S(76.5,77.97)+S(78.54,79.8))*(1.-S(81.74,82.));
    // Soft limiting and little-endian interleaved PCM via RGBA8.
    vec2 pcm=mod(round(tanh(music*1.31)*24000.),65536.);
    frag=vec4(mod(pcm.x,256.),floor(pcm.x/256.),mod(pcm.y,256.),floor(pcm.y/256.))/255.;
}
