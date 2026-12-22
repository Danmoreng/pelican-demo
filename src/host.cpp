// PE / LI / CAN   -   Win64 player and offscreen render harness
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmsystem.h>
#include <GL/gl.h>
#include <compressapi.h>
#include "shaders.h"
#ifdef DEV
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cmath>
#include <vector>
#include <chrono>
#include <fcntl.h>
#include <io.h>
#else
extern "C" { int _fltused=0; }
#endif

extern "C" { __declspec(dllexport) DWORD NvOptimusEnablement=1; }
extern "C" float loopSeconds(unsigned long long played);
constexpr int rate=48000, seconds=82, samples=rate/2;
static int W=1920,H=1080;
static HDC dc;
static HWND window;
static GLuint prog[4],tex[3];
static auto activeTexture = (void (APIENTRY *)(GLenum))nullptr;
static auto createProgram = (GLuint (APIENTRY *)(GLenum,int,const char**))nullptr;
static auto useProgram = (void (APIENTRY *)(GLuint))nullptr;
static auto param = (void (APIENTRY *)(int,float,float,float,float))nullptr;

#ifdef COMPRESSED
static char source[COMPRESSED];
#else
#define source ((const char*)stream)
#endif

static bool setup(){
    // An invisible, never activated drawable for the command-line renderer.
    SetProcessDPIAware();
#ifndef DEV
    W=GetSystemMetrics(0);
    H=GetSystemMetrics(1);
#endif
    window=CreateWindowExA(0,"STATIC","PELICAN",WS_POPUP,0,0,W,H,0,0,0,0);
    dc=GetDC(window);
    static PIXELFORMATDESCRIPTOR pf={sizeof(pf),1,PFD_DRAW_TO_WINDOW|PFD_SUPPORT_OPENGL|PFD_DOUBLEBUFFER,
        PFD_TYPE_RGBA,32,0,0,0,0,0,0,8};
    SetPixelFormat(dc,ChoosePixelFormat(dc,&pf),&pf);
    if(!wglMakeCurrent(dc,wglCreateContext(dc)))return false;
    createProgram=(decltype(createProgram))wglGetProcAddress("glCreateShaderProgramv");
    useProgram=(decltype(useProgram))wglGetProcAddress("glUseProgram");
    param=(decltype(param))wglGetProcAddress("glUniform4f");
#ifdef DEV
    GLint bits;
    glGetIntegerv(GL_ALPHA_BITS,&bits);
    fprintf(stderr,"%s / %s / alpha %d\n",glGetString(GL_RENDERER),glGetString(GL_VERSION),bits);
#endif
    if(!createProgram||!useProgram||!param)return false;
#ifdef COMPRESSED
    DECOMPRESSOR_HANDLE codec;
    CreateDecompressor(COMPRESS_ALGORITHM_LZMS,0,&codec);
    if(!Decompress(codec,(void*)stream,sizeof(stream),source,sizeof(source),0))return false;
    CloseDecompressor(codec);
#endif
    const char* text[]={source,source};
#if defined(DEV) && !defined(EMBED)
    const char* names[]={"common","sound","rider","world","finish"};
    static char files[5][131072];
    for(int j=0;j<5;j++){
        char path[80];
        sprintf_s(path,"shaders/%s.glsl",names[j]);
        FILE* file=nullptr;
        if(fopen_s(&file,path,"rb")){fprintf(stderr,"Cannot open %s\n",path);return false;}
        if(j==3){
            FILE* flight;
            if(fopen_s(&flight,"shaders/flight.glsl","rb"))return false;
            fread(files[j],1,55000,flight);
            fclose(flight);
        }
        if(!j)strcpy_s(files[j],"#version 430 compatibility\n");
        fread(files[j]+strlen(files[j]),1,sizeof(files[j])-strlen(files[j])-1,file);
        fclose(file);
    }
#endif
    for(int i=0;i<4;i++){
#if defined(DEV) && !defined(EMBED)
        text[0]=files[0];text[1]=files[i+1];
#else
        while(*text[1]++){}
#endif
        prog[i]=createProgram(0x8B30,2,text);
        auto getIV=(void (APIENTRY *)(GLuint,GLenum,GLint*))wglGetProcAddress("glGetProgramiv");
        GLint ok=0;
        getIV(prog[i],0x8B82,&ok);
#ifdef DEV
        auto getLog=(void (APIENTRY *)(GLuint,int,int*,char*))wglGetProcAddress("glGetProgramInfoLog");
        char log[16384]={};
        getLog(prog[i],sizeof(log),0,log);
        if(*log)fprintf(stderr,"Stage %d\n%s\n",i,log);
#endif
        if(!ok)return false;
    }
    glDisable(GL_DITHER);
    activeTexture=(decltype(activeTexture))wglGetProcAddress("glActiveTexture");
    glGenTextures(3,tex);
    for(auto id:tex){
        glBindTexture(GL_TEXTURE_2D,id);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_MIN_FILTER,GL_LINEAR);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_S,0x812F);
        glTexParameteri(GL_TEXTURE_2D,GL_TEXTURE_WRAP_T,0x812F);
    }
    return true;
}

static void pass(int i, int width,int height,float t,float scale){
    glViewport(0,0,width,height);
    useProgram(prog[i]);
    param(0,(float)width,(float)height,t,scale);
    glRecti(-1,-1,1,1);
    if(i==1||i==2){
        glBindTexture(GL_TEXTURE_2D,tex[i-1]);
        glCopyTexImage2D(GL_TEXTURE_2D,0,GL_RGBA8,0,0,width,height,0);
    }
}

static void render(float t,float scale){
    int side=H<1080?H:1080;
    if(t<63||t>=78) pass(1,side,side,t,1);
    pass(2,int(W*scale),int(H*scale),t,scale);
    // Only the LCD, flight and CRT effects depend on prior frames. Large
    // timeline jumps (including seeks and the wrap) drop all history.
    static float previous;
    pass(3,W,H,t,t-previous);
    if(t>5.f&&t<56.f){
        activeTexture(0x84C1);
        glBindTexture(GL_TEXTURE_2D,tex[2]);
        glCopyTexImage2D(GL_TEXTURE_2D,0,GL_RGBA8,0,0,W,H,0);
        activeTexture(0x84C0);
    }
    previous=t;
}

static void sound(int block,void* pcm){
    pass(0,500,samples/500,float(block),0);
    glReadPixels(0,0,500,samples/500,GL_RGBA,GL_UNSIGNED_BYTE,pcm);
}

#ifdef DEV
int main(int argc,char** argv){
    if(argc<2){
        fprintf(stderr,"Pelican-dev.exe check | audio | series width height time... | frames width height start fps count | bench width height start fps count\n");
        return 2;
    }
    bool audio=!strcmp(argv[1],"audio");
    bool bench=!strcmp(argv[1],"bench");
    bool series=!strcmp(argv[1],"series");
    bool test=!strcmp(argv[1],"check");
    float start=0, fps=60;int count=seconds*2;
    if(!audio&&!test){
        if(argc<(series?5:7))return 2;
        W=atoi(argv[2]);H=atoi(argv[3]);
        if(series)count=argc-4;
        else{start=float(atof(argv[4]));fps=float(atof(argv[5])); count=atoi(argv[6]);}
        if(W<1||H<1||fps<=0||count<1||(bench&&fps<1))return 2;
    }
    if(!setup())return 1;
    if(test){
        for(unsigned long long origin:{0ULL,3936000ULL*1100,3936000ULL*1234567})
            for(int i=0;i<rate*seconds;i++)
                if(loopSeconds(origin+i)!=float(double(i)/rate))return 5;
        fprintf(stderr,"Audio clock OK\n");
        return 0;
    }
    _setmode(_fileno(stdout),_O_BINARY);
    std::vector<unsigned char> data(audio?samples*4:W*H*4);
    using clock=std::chrono::steady_clock;
    auto first=clock::now();
    for(int i=0;i<count;i++){
        float t=series?float(atof(argv[4+i])):start+i/fps;
        if(t>seconds||t<0)t=fmodf(fmodf(t,seconds)+seconds,seconds);
        if(audio)sound(i,data.data());
        else{
            render(t,1);
            if(!bench)glReadPixels(0,0,W,H,GL_RGBA,GL_UNSIGNED_BYTE,data.data());
            else glFinish();
        }
        if(GLenum err=glGetError()){fprintf(stderr,"GL error %x at %g\n",err,t);return 3;}
        if(!bench&&fwrite(data.data(),1,data.size(),stdout)!=data.size())return 4;
        if(bench && (i+1)%int(fps)==0){
            fprintf(stderr,"%5.1fs  %6.2f ms/frame\n",t,1e3*std::chrono::duration<double>(clock::now()-first).count()/fps);
            first=clock::now();
        }
    }
}
#else
static WAVEFORMATEX fmt={WAVE_FORMAT_PCM,2,rate,4*rate,4,16,0};
static WAVEHDR buffers[4];
static int pcm[4][samples];
static HWAVEOUT player;
extern "C" void entry(){
    if(!setup())ExitProcess(1);
    // A non-interactive check of the actual linked and compressed player.
    // No window is shown, no audio endpoint is opened and no input is read.
    if(GetEnvironmentVariableA("PELICAN_TEST",nullptr,0)){
        for(int i=0;i<seconds*2;i++){
            sound(i,pcm[0]);
            render(loopSeconds(i*samples),1);
        }
        glFinish();
        ExitProcess(glGetError()||!pcm[0][3600]?2:0);
    }
    render(0,1);
    bool silent=waveOutOpen(&player,WAVE_MAPPER,&fmt,0,0,CALLBACK_NULL)!=0;
    for(int i=0;i<4;i++){
        auto b=&buffers[i];
        b->lpData=(LPSTR)pcm[i];b->dwBufferLength=sizeof(pcm[i]);
        sound(i,pcm[i]);
        if(!silent&&waveOutPrepareHeader(player,b,sizeof(*b)))silent=true;
    }
    auto vsync=(BOOL (APIENTRY *)(int))wglGetProcAddress("wglSwapIntervalEXT");
    if(vsync)vsync(1);
    ShowWindow(window,SW_SHOW);
    ShowCursor(FALSE);
    if(!silent)for(auto& b:buffers)waveOutWrite(player,&b,sizeof(b));
    DWORD start=timeGetTime(), previous=start;
    unsigned next=4;
    unsigned long long played=0;
    DWORD lastTick=0;
    float scale=1;
    int late=0;
    for(;;){
        MSG msg;
        while(PeekMessageA(&msg,0,0,0,PM_REMOVE)){
            if(msg.message==WM_CLOSE||msg.message==WM_QUIT||
                (msg.message==WM_KEYDOWN&&msg.wParam==VK_ESCAPE))ExitProcess(0);
            DispatchMessageA(&msg);
        }
        WAVEHDR* b=&buffers[next%4];
        if(b->dwFlags&WHDR_DONE){
            sound(next%(seconds*2),b->lpData);
            waveOutWrite(player,b,sizeof(*b));
            next++;
        }
        MMTIME pos={TIME_SAMPLES};
        if(!silent&&waveOutGetPosition(player,&pos,sizeof(pos)))silent=true;
        DWORD now=timeGetTime();
        DWORD tick=silent?(now-start)*48:pos.wType==TIME_BYTES?pos.u.cb/4:
            pos.wType==TIME_MS?pos.u.ms*48:pos.u.sample;
        // Unsigned delta also spans a wrap of the device's 32-bit counter.
        played+=tick-lastTick;
        lastTick=tick;
        render(loopSeconds(played),scale);
        SwapBuffers(dc);
        if(now-previous>19){
            if(++late>4&&scale>.55f){scale-=.1f;late=0;}
        }else if(--late< -60){
            if(scale<.95f)scale+=.1f;
            late=0;
        }
        previous=now;
    }
}
#endif
