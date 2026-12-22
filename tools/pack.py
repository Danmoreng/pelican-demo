"""Build a single data stream containing the common preamble and four GLSL stages."""
from collections import Counter
import ctypes as C
from pathlib import Path
import re, string, sys

stages = ['common','sound','rider','world','finish']
src = [Path('shaders', n+'.glsl').read_text('utf8') for n in stages]
src[3]=Path('shaders/flight.glsl').read_text('utf8')+src[3]
# Keep language tokens, swizzles and built-ins. Collect the user-defined symbols
# from declarations (including for-loop variables, function names and parameters).
def shrink(texts):
    texts = [re.sub(r'//[^\n]*|/\*.*?\*/',' ',s,flags=re.S) for s in texts]
    code = '\n'.join(texts)
    names = set(re.findall(r'\b(?:float|int|uint|vec[234]|ivec[234]|mat[234]|bool|sampler2D|void)\s+([A-Za-z_]\w*)',code))
    names.discard('main')
    words = Counter(re.findall(r'\b[A-Za-z_]\w*',code))
    abc = string.ascii_letters
    pool = (s for s in list(abc)+[a+b for a in abc for b in abc]
            if s not in words and s not in ('do','if','in'))
    ids = {w:next(pool) for w in sorted(names,key=lambda w:(-words[w],w)) if len(w)>1}
    def compact(t):
        t = re.sub(r'(?<!\.)\b[A-Za-z_]\w*',lambda m:ids.get(m[0],m[0]),t)
        t = re.sub(r'\b0\.(?=[0-9])','.',t)
        t = re.sub(r'\s+',' ',t.strip())
        return re.sub(r'(?<![\w.+-]) | (?![\w.+-])','',t)
    return [compact(t) for t in texts]

mode = sys.argv[1]
if mode!='dev':
    src = shrink(src)
src[0] = '#version 430 compatibility\n'+src[0]+'\n'
for i,s in enumerate(src):
    Path('build',stages[i]+'.glsl').write_text(s, encoding='utf8')
data = ('\0'.join(src)+'\0').encode()
packed = data
if mode=='release':
    lib=C.windll.cabinet
    codec=C.c_void_p()
    if not lib.CreateCompressor(5,None,C.byref(codec)):
        raise C.WinError()
    result=C.create_string_buffer(2*len(data))
    size=C.c_size_t()
    if not lib.Compress(codec,data,len(data),result,len(result),C.byref(size)):
        raise C.WinError()
    packed=result.raw[:size.value]
    lib.CloseCompressor(codec)
print('Shaders',len(data),'->',len(packed), 'bytes')
with open('build/shaders.h','w') as f:
    if packed!=data:
        print('#define COMPRESSED',len(data),file=f)
    print('static const unsigned char stream[]={',file=f)
    for i in range(0,len(packed),32):
        print(','.join(map(str,packed[i:i+32]))+',',file=f)
    print('};',file=f)
