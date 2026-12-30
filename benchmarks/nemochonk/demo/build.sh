#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build captures
python3 - <<'PY'
import re
# Token minification keeps keyword/number boundaries and preprocessor lines.
def minify(path):
 s=open(path).read()
 s=re.sub(r'/\*.*?\*/','',s,flags=re.S)
 s='\n'.join(x.split('//')[0] for x in s.splitlines())
 directives=[];code=[]
 for x in s.splitlines():
  x=x.strip()
  if not x:continue
  (directives if x.startswith('#') else code).append(x)
 pat=r'[A-Za-z_][A-Za-z_0-9]*|(?:\d+\.\d*|\.\d+|\d+)(?:[eE][+-]?\d+)?|==|!=|<=|>=|&&|\|\||\+\+|--|<<|>>|.'
 def word(t):
  return bool(t) and (t[0].isalpha() or t[0]=='_' or t[0].isdigit() or (t[0]=='.' and len(t)>1))
 out='';prev=''
 for line in code:
  for t in re.findall(pat,line):
   if prev and word(prev) and word(t):out+=' '
   out+=t;prev=t
 return '\n'.join(directives)+'\n'+out
for src,dst,name in [('src/shader.glsl','build/shader.inc','FS'),('src/post.glsl','build/post.inc','PS')]:
 s=minify(src)
 assert ')'+name+'"' not in s
 open(dst,'w').write('static const char* '+name+'=R"'+name+'('+s+')'+name+'";\n')
 open(dst+'.frag','w').write(s)
PY
glslangValidator -S frag build/shader.inc.frag
glslangValidator -S frag build/post.inc.frag
g++ -std=c++17 -Os -fno-pie -no-pie -fno-plt -fno-exceptions -fno-rtti -fno-stack-protector -fno-math-errno -fno-asynchronous-unwind-tables -fno-unwind-tables -fno-ident -ffunction-sections -fdata-sections -Ibuild src/main.cpp -o build/demo.uncompressed -Wl,--gc-sections -Wl,--strip-all -Wl,--build-id=none -lEGL -lGL -lX11 -lasound
strip --strip-all build/demo.uncompressed
OUT=$(stat -c%s build/demo.uncompressed)
xz -9e --lzma2=preset=9e,dict=64MiB,lc=0,lp=0,pb=0 -c build/demo.uncompressed > build/payload.xz
as --64 --defsym OUT_SIZE=$OUT -o build/stub.o src/stub.S
objcopy --remove-section .note.gnu.property build/stub.o build/stub_nonote.o 2>/dev/null || cp build/stub.o build/stub_nonote.o
ld -z max-page-size=8 -o build/stub.linked -dynamic-linker /lib64/ld-linux-x86-64.so.2 -e _start --build-id=none -z noseparate-code build/stub_nonote.o -llzma -lc
python3 - <<'PY'
import struct,os
p='build/stub.linked';d=bytearray(open(p,'rb').read())
phoff=struct.unpack_from('<Q',d,32)[0];n=struct.unpack_from('<H',d,56)[0];sz=struct.unpack_from('<H',d,54)[0]
end=0
for i in range(n):
 o=phoff+i*sz;fs=struct.unpack_from('<Q',d,o+32)[0];off=struct.unpack_from('<Q',d,o+8)[0]
 if fs:end=max(end,off+fs)
d=d[:end]
# Section headers are unnecessary at runtime; remove them and their metadata.
struct.pack_into('<Q',d,40,0)
struct.pack_into('<H',d,58,0);struct.pack_into('<H',d,60,0);struct.pack_into('<H',d,62,0)
open('pelican','wb').write(d);os.chmod('pelican',0o755)
print('uncompressed executable:',os.path.getsize('build/demo.uncompressed'),'bytes')
print('XZ payload:',os.path.getsize('build/payload.xz'),'bytes')
print('compressed executable:',len(d),'bytes')
print('XZ compression ratio: %.2f%%'%(100*os.path.getsize('build/payload.xz')/os.path.getsize('build/demo.uncompressed')))
PY
