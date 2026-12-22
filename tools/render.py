"""Offscreen frame dump / movie render for the Pelican Win64 player."""
import argparse, os, subprocess as sp, wave
from pathlib import Path
os.chdir(Path(__file__).resolve().parents[1])
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('times', nargs='*', type=float, default=[1,9,12,19,25,34,42,50,58,66,74,78,82])
p.add_argument('--width',type=int,default=1920)
p.add_argument('--fps',type=int,default=60)
p.add_argument('--out',type=Path,default=Path('checks'))
p.add_argument('--audio',action='store_true')
p.add_argument('--movie',action='store_true')
p.add_argument('--verify',action='store_true',help='Render embedded release data from build/verify.exe')
a=p.parse_args()
if a.width<16 or a.fps<1:
    p.error("Width must be at least 16, fps must be positive.")
if a.movie and (a.width%2 or round(a.width*9/16)%2):
    p.error("The MP4 requires even width and height.")
a.out.mkdir(parents=True,exist_ok=True)
exe='build/verify.exe' if a.verify else 'dist/Pelican-dev.exe'
w=a.width
h=round(w*9/16)
track=a.out/'Pelican.wav'
if a.audio or a.movie:
    raw=sp.check_output([exe,'audio'])
    assert len(raw)==82*48000*4
    with wave.open(str(track),'wb') as sound:
        sound.setparams((2,2,48000,0,'NONE','NONE'))
        sound.writeframes(raw)
if a.movie:
    with sp.Popen([exe,'frames',str(w),str(h),'0',str(a.fps),str(82*a.fps)],stdout=sp.PIPE) as video:
        sp.run(['ffmpeg','-loglevel','warning','-y','-f','rawvideo','-pix_fmt','rgba','-s',f'{w}x{h}',
                '-framerate',str(a.fps),'-i','pipe:0','-i',str(track),'-vf','vflip,scale=out_color_matrix=bt709,format=yuv420p',
                '-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-c:v','libx264','-preset','veryfast','-crf','16',
                '-c:a','aac','-b:a','256k','-movflags','+faststart',str(a.out/'Pelican.mp4')],stdin=video.stdout,check=True)
        if video.wait():raise SystemExit("OpenGL video render failed")
elif not a.audio:
    from PIL import Image
    with sp.Popen([exe,'series',str(w),str(h),*map(str,a.times)],stdout=sp.PIPE) as frames:
        for t in a.times:
            data=frames.stdout.read(w*h*4)
            if len(data)!=w*h*4:raise SystemExit(1)
            Image.frombytes('RGB',(w,h),data,'raw','RGBX',0,-1).save(a.out/f'{t:g}.png')
        if frames.wait():raise SystemExit("OpenGL frame render failed")
