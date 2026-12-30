#include <EGL/egl.h>
#include <EGL/eglext.h>
#define GL_GLEXT_PROTOTYPES
#include <GL/gl.h>
#include <GL/glext.h>
#include <X11/Xlib.h>
#include <alsa/asoundlib.h>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
#include <algorithm>
#include <chrono>
#include <thread>
#include <cstdint>

static const char* VS=R"(#version 460 core
void main(){vec2 p=vec2(float((gl_VertexID<<1)&2),float(gl_VertexID&2));gl_Position=vec4(p*2.-1.,0.,1.);})";
#include "shader.inc"
#include "post.inc"

static void die(const char* s){fprintf(stderr,"demo: %s\n",s);exit(1);}
static void checkGL(const char* s){GLenum e=glGetError();if(e!=GL_NO_ERROR){fprintf(stderr,"demo: %s GL error %x\n",s,e);exit(1);}}

struct Target{GLuint tex=0,fbo=0;int w=0,h=0;};
static Target target(int w,int h,bool hdr){
  Target t;t.w=w;t.h=h;
  glGenTextures(1,&t.tex);glBindTexture(GL_TEXTURE_2D,t.tex);
  glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MAG_FILTER,GL_LINEAR);
  glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_S,GL_CLAMP_TO_EDGE);
  glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_T,GL_CLAMP_TO_EDGE);
  glTexImage2D(GL_TEXTURE_2D,0,hdr?GL_RGBA16F:GL_RGBA8,w,h,0,GL_RGBA,hdr?GL_FLOAT:GL_UNSIGNED_BYTE,nullptr);
  glGenFramebuffers(1,&t.fbo);glBindFramebuffer(GL_FRAMEBUFFER,t.fbo);
  glFramebufferTexture2D(GL_FRAMEBUFFER,GL_COLOR_ATTACHMENT0,GL_TEXTURE_2D,t.tex,0);
  if(glCheckFramebufferStatus(GL_FRAMEBUFFER)!=GL_FRAMEBUFFER_COMPLETE)die("incomplete framebuffer");
  return t;
}
static GLuint shader(GLenum type,const char* src){
  GLuint s=glCreateShader(type);glShaderSource(s,1,&src,nullptr);glCompileShader(s);
  char log[4096];GLint n=0;glGetShaderiv(s,GL_COMPILE_STATUS,&n);
  if(!n){glGetShaderInfoLog(s,sizeof(log),nullptr,log);fprintf(stderr,"shader: %s\n",log);exit(1);}return s;
}
static GLuint program(const char* fs){
  GLuint p=glCreateProgram(),v=shader(GL_VERTEX_SHADER,VS),f=shader(GL_FRAGMENT_SHADER,fs);
  glAttachShader(p,v);glAttachShader(p,f);glLinkProgram(p);GLint n=0;glGetProgramiv(p,GL_LINK_STATUS,&n);
  if(!n){char log[4096];glGetProgramInfoLog(p,sizeof(log),nullptr,log);fprintf(stderr,"link: %s\n",log);exit(1);}return p;
}

struct Renderer{
  EGLDisplay dpy=EGL_NO_DISPLAY;EGLContext ctx=nullptr;EGLSurface surf=nullptr;
  Display* xd=nullptr;Window win=0;Atom wmDelete=0;GLuint prog=0,post=0,vao=0;Target scene,out;int w=0,h=0,rw=0,rh=0;bool windowed=false;
  ~Renderer(){if(ctx){eglMakeCurrent(dpy,nullptr,nullptr,nullptr);eglDestroyContext(dpy,ctx);}if(surf)eglDestroySurface(dpy,surf);if(dpy)eglTerminate(dpy);if(xd)XCloseDisplay(xd);}
  bool init(int W,int H,int RW,int RH,bool wantWindow){
    w=W;h=H;rw=RW;rh=RH;windowed=wantWindow;
    PFNEGLGETPLATFORMDISPLAYEXTPROC gpd=(PFNEGLGETPLATFORMDISPLAYEXTPROC)eglGetProcAddress("eglGetPlatformDisplayEXT");
    if(windowed&&getenv("DISPLAY")){
      xd=XOpenDisplay(nullptr);if(!xd)die("cannot open DISPLAY");
      int scr=DefaultScreen(xd);XSetWindowAttributes a{};a.event_mask=ExposureMask|StructureNotifyMask;
      win=XCreateWindow(xd,RootWindow(xd,scr),0,0,W,H,0,CopyFromParent,InputOutput,CopyFromParent,CWEventMask,&a);
      XStoreName(xd,win,"PELICAN / INFINITE GRAPHICS");XMapWindow(xd,win);
      wmDelete=XInternAtom(xd,"WM_DELETE_WINDOW",False);XSetWMProtocols(xd,win,&wmDelete,1);XSync(xd,False);
      if(gpd)dpy=gpd(EGL_PLATFORM_X11_EXT,xd,nullptr);else dpy=eglGetDisplay(xd);
    }else{
      setenv("EGL_PLATFORM","surfaceless",0);
      if(gpd)dpy=gpd(EGL_PLATFORM_SURFACELESS_MESA,EGL_DEFAULT_DISPLAY,nullptr);else dpy=eglGetDisplay(EGL_DEFAULT_DISPLAY);
    }
    if(dpy==EGL_NO_DISPLAY||!eglInitialize(dpy,nullptr,nullptr))die("EGL initialization failed");
    EGLint ca[]={EGL_SURFACE_TYPE,windowed?EGL_WINDOW_BIT:EGL_PBUFFER_BIT,EGL_RENDERABLE_TYPE,EGL_OPENGL_BIT,EGL_RED_SIZE,8,EGL_GREEN_SIZE,8,EGL_BLUE_SIZE,8,EGL_NONE};
    EGLConfig cfg;EGLint nc=0;if(!eglChooseConfig(dpy,ca,&cfg,1,&nc)||!nc)die("no EGL config");
    EGLint cx[]={EGL_CONTEXT_MAJOR_VERSION,4,EGL_CONTEXT_MINOR_VERSION,6,EGL_CONTEXT_OPENGL_PROFILE_MASK,EGL_CONTEXT_OPENGL_CORE_PROFILE_BIT,EGL_NONE};eglBindAPI(EGL_OPENGL_API);ctx=eglCreateContext(dpy,cfg,nullptr,cx);
    if(!ctx)die("EGL context failed");
    if(windowed)surf=eglCreateWindowSurface(dpy,cfg,win,nullptr);
    else{EGLint pa[]={EGL_WIDTH,16,EGL_HEIGHT,16,EGL_NONE};surf=eglCreatePbufferSurface(dpy,cfg,pa);}
    if(!surf||!eglMakeCurrent(dpy,surf,surf,ctx))die("EGL make current failed");eglSwapInterval(dpy,1);
    prog=program(FS);post=program(PS);glGenVertexArrays(1,&vao);glBindVertexArray(vao);
    scene=target(rw,rh,true);out=target(w,h,false);
    glDisable(GL_DEPTH_TEST);glDisable(GL_BLEND);glPixelStorei(GL_PACK_ALIGNMENT,1);
    return true;
  }
  void frame(double time,bool readback){
    double wrapped=std::fmod(time,82.);if(wrapped<0.)wrapped+=82.;float tm=float(wrapped);if(tm>=82.f)tm=0.f;
    glBindFramebuffer(GL_FRAMEBUFFER,scene.fbo);glViewport(0,0,rw,rh);glUseProgram(prog);
    glUniform2f(glGetUniformLocation(prog,"uRes"),float(rw),float(rh));glUniform1f(glGetUniformLocation(prog,"uTime"),tm);
    glDrawArrays(GL_TRIANGLES,0,3);
    glBindFramebuffer(GL_FRAMEBUFFER,0);
    if(windowed)glBindFramebuffer(GL_FRAMEBUFFER,0);else glBindFramebuffer(GL_FRAMEBUFFER,out.fbo);
    glViewport(0,0,w,h);glUseProgram(post);
    glActiveTexture(GL_TEXTURE0);glBindTexture(GL_TEXTURE_2D,scene.tex);
    glUniform1i(glGetUniformLocation(post,"uTex"),0);glUniform2f(glGetUniformLocation(post,"uRes"),float(w),float(h));glUniform1f(glGetUniformLocation(post,"uTime"),tm);
    glDrawArrays(GL_TRIANGLES,0,3);
    if(!windowed&&readback){glBindFramebuffer(GL_READ_FRAMEBUFFER,out.fbo);std::vector<unsigned char> px(size_t(w)*h*3);glReadPixels(0,0,w,h,GL_RGB,GL_UNSIGNED_BYTE,px.data());last=std::move(px);}
    if(windowed){glFinish();if(!eglSwapBuffers(dpy,surf))die("eglSwapBuffers failed");}else glFlush();
  }
  std::vector<unsigned char> last;
};

static void bmp(const char* path,int w,int h,const std::vector<unsigned char>& p){
  FILE* f=fopen(path,"wb");if(!f)die("cannot write capture");int stride=(w*3+3)&~3;int size=stride*h;
  unsigned char hdr[54]{};hdr[0]='B';hdr[1]='M';auto put32=[&](int at,unsigned v){for(int i=0;i<4;i++)hdr[at+i]=(v>>(8*i))&255;};auto put16=[&](int at,unsigned v){hdr[at]=v&255;hdr[at+1]=(v>>8)&255;};
  put32(2,54+size);put32(10,54);put32(14,40);put32(18,w);put32(22,h);put16(26,1);put16(28,24);put32(34,size);
  fwrite(hdr,1,54,f);std::vector<unsigned char> row(stride);
  for(int y=0;y<h;y++){auto src=p.data()+size_t(y)*w*3;for(int x=0;x<w;x++){row[x*3]=src[x*3+2];row[x*3+1]=src[x*3+1];row[x*3+2]=src[x*3];}fwrite(row.data(),1,stride,f);}fclose(f);
}

// Original periodic score: 120 BPM, 41 two-second bars. Events wrap at 82 s,
// so note tails, delay and reverb are sample-accurate across the loop boundary.
static const double SR=48000.,LOOP=82.,TAU_A=6.28318530718;
static int mod(int a,int b){return (a%b+b)%b;}
static double freq(int m){return 440.*std::pow(2.,(m-69)/12.);}
static double fract(double x){return x-std::floor(x);}
static double rnd(int x){x=(x^(x>>16))*0x45d9f3b;x=(x^(x>>16))*0x45d9f3b;x=x^(x>>16);return (x&0xffff)/65535.;}
static double wave(double x,double f,int type){
  double ph=TAU_A*f*x,v=0;
  if(type==0)v=std::sin(ph)+.22*std::sin(2*ph);
  else if(type==1)v=(std::sin(ph)>=0?1.:-1.)*.65+.2*std::sin(2*ph);
  else if(type==2)v=2.*fract(ph/TAU_A)-1.;
  else if(type==3)v=std::sin(ph)+.28*std::sin(2*ph)+.12*std::sin(3*ph);
  else if(type==4)v=std::sin(ph)+.35*(std::sin(ph)>=0?1.:-1.);
  else v=std::sin(ph)+.45*std::sin(.5*ph);
  return v;
}
static double envl(double x,double dur,int type){return std::min(1.,x/.008)*std::exp(-x*(type==5?1.2:5.5))*(1.-std::min(1.,x/dur));}
static int modll(long long a,int b){return int((a%b+b)%b);}
static void streamTone(std::vector<float>& a,long long start,long long cs,int frames,double dur,double f,double amp,int type,double pan){
  long long n=std::llround(dur*SR),j0=std::max(0LL,cs-start),j1=std::min(n,cs+frames-start);
  for(long long j=j0;j<j1;j++){
    double x=j/SR,v=wave(x,f,type)*envl(x,dur,type)*amp;int k=int(start+j-cs);
    a[2*k]+=float(v*(1-pan));a[2*k+1]+=float(v*(1+pan));
  }
}
static void streamDrum(std::vector<float>& a,long long start,long long cs,int frames,int kind,double amp){
  long long n=std::llround((kind==0?.32:.18)*SR),j0=std::max(0LL,cs-start),j1=std::min(n,cs+frames-start);
  for(long long j=j0;j<j1;j++){
    double x=j/SR,e=std::exp(-x*(kind==0?15.:25.)),v=0;
    if(kind==0)v=std::sin(TAU_A*(48*x+90*(1-std::exp(-x*25))/25.))*e;
    else v=(rnd(modll(start,3936000)*17+int(j))*2.-1.)*e*(kind==1?.7:.35);
    int k=int(start+j-cs);a[2*k]+=float(v*amp);a[2*k+1]+=float(v*amp);
  }
}
static void streamChunk(double T,int frames,std::vector<float>& hist,std::vector<float>& out){
  const int motif[8]={72,76,79,76,74,72,69,67},roots[8]={36,36,43,41,36,43,41,36};
  const int taps[5]={18000,36000,5424,9168,14064};const double gains[5]={.28,.14,.16,.11,.08};
  long long cs=std::llround(T*SR);double dt=frames/SR;std::vector<float> dry(2*frames,0.f);
  long long s0=std::llround(std::floor((T-2.2)/.25)),s1=std::llround(std::floor((T+dt)/.25));
  for(long long s=s0;s<=s1;s++){
    int ls=mod(int(s),328),bar=ls/8,note=ls%8;if(bar==40)bar=0;
    double st=s*.25;long long start=std::llround(st*SR);
    int type=bar<3?0:bar<5?1:bar<8?2:bar<11?2:bar<15?3:bar<19?4:bar<23?3:bar<27?4:bar<31?2:bar<35?3:0;
    double amp=bar<3?.16:bar<15?.20:.18;
    streamTone(dry,start,cs,frames,.48,freq(motif[note]+(bar>=27&&bar<35?12:0)),amp,type,(note&1?.18:-.18));
    if(bar>=7&&bar<35&&ls%2==0)streamTone(dry,std::llround((st+.125)*SR),cs,frames,.22,freq(motif[(note+2)%8]+12),.07,4,.25);
    if(ls%2==0){double bt=bar<15?.12:bar<27?.18:.22;streamTone(dry,start,cs,frames,.42,freq(roots[bar%8]),bt,bar>=27?5:2,0);}
    if((bar>=3&&bar<27)||(bar>=31&&bar<35)){
      if(ls%4==0)streamDrum(dry,start,cs,frames,0,.32);if(ls%4==2)streamDrum(dry,start,cs,frames,1,.18);streamDrum(dry,start,cs,frames,2,.055);
    }
    if(bar>=19&&bar<27)streamDrum(dry,std::llround((st+.125)*SR),cs,frames,2,.04);
    if(ls>=320)streamTone(dry,start,cs,frames,.48,freq(motif[note]),.16,0,(note&1?.18:-.18));
  }
  long long b0=std::llround(std::floor((T-2.2)/2.)),b1=std::llround(std::floor((T+dt)/2.));
  for(long long b=b0;b<=b1;b++){
    int bar=mod(int(b),41),bb=bar==40?0:bar;double st=b*2.;long long start=std::llround(st*SR);
    double amp=bar<3?.025:bar<15?.045:bar>=27&&bar<35?.10:.055;
    for(int j=0;j<3;j++){int intervals[3]={0,7,12};streamTone(dry,start,cs,frames,2.1,freq(roots[bb%8]+12+intervals[j]),amp,bar>=27?5:3,(j-1)*.3);}
  }
  for(int i=0;i<frames;i++){
    long long k=cs+i;int hi=modll(k,65536);
    for(int c=0;c<2;c++){
      double v=dry[2*i+c];for(int j=0;j<5;j++)v+=gains[j]*hist[2*modll(k-taps[j],65536)+c];
      hist[2*hi+c]=dry[2*i+c];out[2*i+c]=float(v*.35);
    }
  }
}

static void warmHistory(std::vector<float>& hist){
  std::vector<float> dummy(1600);
  for(int c=0;c<4920;c++)streamChunk((c-4920)*800./SR,800,hist,dummy);
}
static std::vector<float> score(){
  const int N=3936000,C=4920,F=800;
  std::vector<float> hist(2*65536,0.f),out(2*N),tmp(2*F);
  warmHistory(hist);
  for(int c=0;c<C;c++){
    streamChunk(c*F/SR,F,hist,tmp);
    std::copy(tmp.begin(),tmp.end(),out.begin()+size_t(c)*2*F);
  }
  float peak=0;for(float v:out)peak=std::max(peak,std::abs(v));
  float g=peak>.001?.82/peak:1.;for(float&v:out)v*=g;
  return out;
}

static void wav(const char* path,const std::vector<float>& a){
  FILE* f=fopen(path,"wb");if(!f)die("cannot write WAV");int N=a.size()/2,bytes=N*4;
  auto u32=[&](unsigned v){unsigned char b[4]={static_cast<unsigned char>(v),static_cast<unsigned char>(v>>8),static_cast<unsigned char>(v>>16),static_cast<unsigned char>(v>>24)};fwrite(b,1,4,f);};
  auto u16=[&](unsigned v){unsigned char b[2]={static_cast<unsigned char>(v),static_cast<unsigned char>(v>>8)};fwrite(b,1,2,f);};
  fwrite("RIFF",1,4,f);u32(36+bytes);fwrite("WAVEfmt ",1,8,f);u32(16);u16(1);u16(2);u32(uint32_t(SR));u32(uint32_t(SR*4));u16(4);u16(16);fwrite("data",1,4,f);u32(bytes);
  for(float v:a){int x=std::max(-32768,std::min(32767,int(v*32767)));u16(x&65535);}fclose(f);
}

struct Audio{
  snd_pcm_t* pcm=nullptr;bool tried=false;
  long long pos=0;int pending=0,offset=0;float gain=1.f;
  std::vector<float> hist,floats;std::vector<short> pcmBuf;
  Audio():hist(2*65536,0.f),floats(1600),pcmBuf(1600){}
  ~Audio(){close();}
  void warm(){
    warmHistory(hist);std::vector<float> measure(hist);float peak=0;
    for(int c=0;c<4920;c++){
      streamChunk(c*800./SR,800,measure,floats);
      for(float v:floats)peak=std::max(peak,std::abs(v));
    }
    gain=peak>.001?.82/peak:1.;
  }
  void init(){
    if(tried)return;tried=true;
    if(snd_pcm_open(&pcm,"default",SND_PCM_STREAM_PLAYBACK,SND_PCM_NONBLOCK)<0&&snd_pcm_open(&pcm,"null",SND_PCM_STREAM_PLAYBACK,SND_PCM_NONBLOCK)<0){pcm=nullptr;return;}
    snd_pcm_hw_params_t* hp;snd_pcm_hw_params_alloca(&hp);snd_pcm_hw_params_any(pcm,hp);
    int rc=snd_pcm_hw_params_set_format(pcm,hp,SND_PCM_FORMAT_S16_LE);
    if(!rc)rc=snd_pcm_hw_params_set_rate(pcm,hp,48000,0);
    if(!rc)rc=snd_pcm_hw_params_set_channels(pcm,hp,2);
    if(!rc)rc=snd_pcm_hw_params_set_access(pcm,hp,SND_PCM_ACCESS_RW_INTERLEAVED);
    if(rc||snd_pcm_hw_params(pcm,hp)<0||snd_pcm_prepare(pcm)<0){snd_pcm_close(pcm);pcm=nullptr;}
  }
  void flushPending(){
    while(offset<pending){
      snd_pcm_sframes_t n=snd_pcm_writei(pcm,pcmBuf.data()+2*offset,pending-offset);
      if(n>0){offset+=int(n);continue;}
      if(n==-EAGAIN)break;
      if(n==-EPIPE)snd_pcm_prepare(pcm);else if(n<0){snd_pcm_close(pcm);pcm=nullptr;pending=offset=0;return;}
      break;
    }
    if(offset==pending)pending=offset=0;
  }
  void pump(double elapsed){
    init();if(!pcm)return;
    if(pending){flushPending();if(pending)return;}
    long long target=std::llround(elapsed*SR);
    if(target<pos){pos=target;snd_pcm_drop(pcm);snd_pcm_prepare(pcm);}
    if(target-pos>96000){pos=target;snd_pcm_drop(pcm);snd_pcm_prepare(pcm);}
    int budget=4800;
    while(pos<target&&budget>0&&pcm){
      int frames=int(std::min<long long>(800,std::min<long long>(target-pos,budget)));
      streamChunk(pos/SR,frames,hist,floats);
      for(int i=0;i<2*frames;i++)pcmBuf[i]=short(std::max(-1.f,std::min(1.f,floats[i]*gain))*32767.f);
      pos+=frames;pending=frames;offset=0;budget-=frames;flushPending();
      if(pending)break; // never overwrite an unwritten stereo buffer
    }
  }
  void close(){if(pcm){pending=offset=0;snd_pcm_drain(pcm);snd_pcm_close(pcm);pcm=nullptr;}}
};

static void usage(){fprintf(stderr,"usage: demo [--capture TIME FILE.bmp] [--audio FILE.wav] [--raw W H FPS [START END]] [--size W H] [--scale S]\n");}
int main(int argc,char**argv){
  int W=1920,H=1080,FPS=60;double scale=.5,start=0,end=82;bool raw=false,audio=false,capture=false;const char* out=nullptr;double captureTime=0;
  for(int i=1;i<argc;i++){
    if(!strcmp(argv[i],"--raw")&&i+3<argc){raw=true;W=atoi(argv[++i]);H=atoi(argv[++i]);FPS=atoi(argv[++i]);scale=1.;if(i+2<argc&&argv[i+1][0]!='-'){start=atof(argv[i+1]);end=atof(argv[i+2]);i+=2;}}
    else if(!strcmp(argv[i],"--capture")&&i+2<argc){capture=true;captureTime=atof(argv[++i]);out=argv[++i];scale=1.;}
    else if(!strcmp(argv[i],"--audio")&&i+1<argc){audio=true;out=argv[++i];}
    else if(!strcmp(argv[i],"--size")&&i+2<argc){W=atoi(argv[++i]);H=atoi(argv[++i]);}
    else if(!strcmp(argv[i],"--scale")&&i+1<argc)scale=atof(argv[++i]);
    else if(!strcmp(argv[i],"--start")&&i+1<argc)start=atof(argv[++i]);
    else if(!strcmp(argv[i],"--end")&&i+1<argc)end=atof(argv[++i]);
    else if(!strcmp(argv[i],"--help")){usage();return 0;}else{usage();return 2;}
  }
  if(audio){wav(out,score());return 0;}
  int RW=std::max(16,int(W*scale)),RH=std::max(16,int(H*scale));
  Renderer r;r.init(W,H,RW,RH,!raw&&!capture);
  if(capture){r.frame(captureTime,true);bmp(out,W,H,r.last);return 0;}
  if(raw){
    int frames=int(std::round((end-start)*FPS));
    for(int i=0;i<frames;i++){
      double t=start+double(i)/FPS;r.frame(t,true);
      // glReadPixels is bottom-up; raw video is top-down.
      for(int y=H-1;y>=0;y--)fwrite(r.last.data()+size_t(y)*W*3,1,size_t(W)*3,stdout);
      if(!(i%30))fprintf(stderr,"frame %d/%d t=%.3f\n",i,frames,t);
    }return 0;
  }
  Audio player;player.warm();player.init();
  r.frame(0,false); // present the opening before starting the show clock
  auto begin=std::chrono::steady_clock::now(),next=begin;bool running=true;
  while(running){
    XEvent ev;while(r.xd&&XPending(r.xd)){XNextEvent(r.xd,&ev);if((ev.type==ClientMessage&&ev.xclient.data.l[0]==r.wmDelete)||ev.type==DestroyNotify)running=false;}
    double elapsed=std::chrono::duration<double>(std::chrono::steady_clock::now()-begin).count();r.frame(elapsed,false);player.pump(elapsed);
    next+=std::chrono::nanoseconds(16666667);auto now=std::chrono::steady_clock::now();if(next>now)std::this_thread::sleep_until(next);
  }
  player.close();
  return 0;
}
