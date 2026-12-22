"""Offscreen regression suite. Build release, -Dev and -Verify first."""
from pathlib import Path
import os, subprocess as sp, json, sys
import numpy as np
from orbits import check as check_orbits

os.chdir(Path(__file__).resolve().parents[1])
release=Path('dist/Pelican-20K.exe')
dev='dist/Pelican-dev.exe'
test='build/verify.exe'
times=[0,1,6,9,12,16,19,22,25,30,34,39,42,46,50,55,58,63,66,74,75,78,79.7,81.97,82]
width,height=1920,1080

def compare_frames():
    def frames(exe):
        with sp.Popen([exe,'series',str(width),str(height),*map(str,times)],stdout=sp.PIPE) as p:
            for t in times:
                frame=p.stdout.read(width*height*4)
                assert len(frame)==width*height*4,(exe,t)
                yield frame
            assert p.wait()==0
    a,b=frames(dev),frames(test)
    refs={}
    for t in times:
        left,right=next(a),next(b)
        assert left==right, f'Development and packed renders differ at {t}s'
        if t==0:first=right
        if t==82:assert first==right,'Loop mismatch'
        # Downsample the direct frame for the comparison with the decoded movie.
        im=np.frombuffer(right,dtype=np.uint8).reshape(height,width,4)[::-1,:,:3]
        refs[round(t*60)]=im.reshape(216,5,384,5,3).mean(axis=(1,3))
    assert next(a,None)==next(b,None)==None
    print(len(times),'frame pairs identical. 0s and 82s identical at 1920x1080.')
    return refs

def compare_sound():
    wav=sp.check_output([dev,'audio'])
    assert wav==sp.check_output([test,'audio']),'Soundtrack mismatch'
    assert len(wav)==82*48000*4
    x=np.frombuffer(wav,dtype='<i2').reshape(-1,2)
    assert not x[0].any() and not x[-1].any()
    assert np.abs(x.astype(float)).max()<32767
    print(len(x),'stereo samples. First and last samples are zero. PCM streams identical.')
    return x

def verify_movie(movie,refs,pcm):
    info=json.loads(sp.check_output(['ffprobe','-v','error','-show_streams','-of','json',movie]))
    video,audio=info['streams'][:2]
    assert (video['width'],video['height'],video['r_frame_rate'])==(1920,1080,'60/1')
    assert all(float(s['duration'])==82 and float(s['start_time'])==0 for s in (video,audio))
    assert audio['channels']==2 and int(audio['sample_rate'])==48000
    errors={}
    changes=[]
    decode=['ffmpeg','-v','error','-xerror','-i',movie]
    with sp.Popen(decode+['-an','-vf','scale=384:216:flags=area','-pix_fmt','rgb24','-f','rawvideo','-'],stdout=sp.PIPE) as p:
        for i in range(4920):
            im=np.frombuffer(p.stdout.read(384*216*3),np.uint8).reshape(216,384,3).astype(np.int16)
            if i in refs: errors[i]=float(abs(refs[i]-im).mean())
            if i: changes.append(float(abs(im-last).mean()))
            last=im
        assert p.stdout.read()==b'' and p.wait()==0
    print(f'Movie: 4920 decoded frames. Max mean RGB deviation from stills {max(errors.values()):.3f}/255 at {max(errors,key=errors.get)/60}s.')
    print(f'Max adjacent mean RGB change {max(changes):.3f}/255 at {(1+np.argmax(changes))/60:.3f}s.')
    assert max(errors.values())<12
    data=sp.check_output(decode+['-vn','-f','s16le','-'])
    y=np.frombuffer(data,dtype='<i2').reshape(-1,2)[:len(pcm)]
    # Allow AAC priming/padding in the bitstream, but test the actual decoded
    # timeline over every bar. A sample slip reduces zero-lag correlation.
    assert y.shape==pcm.shape
    corr=[np.corrcoef(a.ravel(),b.ravel())[0,1] for a,b in zip(np.split(pcm,41),np.split(y,41))]
    print(f'AAC vs PCM: minimum correlation across 41 bars at zero lag = {min(corr):.6f}.')
    assert min(corr)>.94

if __name__=='__main__':
    assert release.stat().st_size<=20480
    print('Release size:',release.stat().st_size)
    # PELICAN_TEST switches the Windows player to a hidden test path.
    sp.run([str(release)],env={**os.environ,'PELICAN_TEST':'1'},check=True,timeout=90)
    sp.run([test,'check'],check=True)
    check_orbits()
    refs=compare_frames()
    pcm=compare_sound()
    if '--movie' in sys.argv:
        verify_movie('dist/Pelican.mp4',refs,pcm)
    print('All checks passed.')
