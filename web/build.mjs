import { readFileSync, writeFileSync, mkdirSync } from 'node:fs'
import { gzipSync } from 'node:zlib'
import { fileURLToPath } from 'node:url'
import { join } from 'node:path'
import { minify } from 'terser'
import { compressWithDefaultModel } from 'roadroller'
import { shaders } from './shaders.mjs'
import { model, unpack } from './codec.mjs'

const root = fileURLToPath(new URL('../', import.meta.url))
const read = file => readFileSync(join(root, 'web', file),'utf8')
const template = read('index.html').replace(/[\r\n]/g,'')
const css = template.match(/<style id=theme>(.*?)<\/style>/)[1]
const source = css + '\n' + shaders()
if (/[^\x00-\x7f]/.test(source)) throw Error('Expected 7-bit shader and style text')
const patterns = model.sparseSelectors.map(mask => {
  let s = ''
  for (let i=1; mask; mask>>=1,i++) if (mask&1) s = i+s
  return s
}).join('0')
const {state, buf} = compressWithDefaultModel(Buffer.from(source), model)
const data = String.fromCharCode(...buf.map(d => d+32))
if (/<\/script|<!--/i.test(data) || unpack(data,state,source.length,patterns)!==source)
  throw Error('Invalid shader data')

// These values are fixed by WebGL. Use symbolic names in the readable source.
const enums = {
  DITHER:3024, VERTEX_SHADER:35633, FRAGMENT_SHADER:35632, LINK_STATUS:35714,
  TEXTURE0:33984, TEXTURE1:33985, TEXTURE_2D:3553, RGBA8:32856,
  TEXTURE_MIN_FILTER:10241, LINEAR:9729, TEXTURE_WRAP_S:10242,
  TEXTURE_WRAP_T:10243, CLAMP_TO_EDGE:33071, FRAMEBUFFER:36160,
  COLOR_ATTACHMENT0:36064, TRIANGLES:4, RGBA:6408, UNSIGNED_BYTE:5121
}
const js = unpack.toString() + '\n' + read('player.js')
  .replace('shaderSource()', `unpack(packed.textContent,${state},${source.length},'${patterns}')`)
  .replace(/\bgl\.([A-Z_0-9]+)\b/g, (s,k) => enums[k] ?? s)
const constants = Object.fromEntries(Object.entries(model).map(([k,v])=>['model.'+k,v]))
const {code} = await minify(js, {ecma:2020,toplevel:true, compress:{passes:3,global_defs:constants}})
const html = template.replace(css,'')
  .replace('/*PLAYER*/', () => code).replace('/*DATA*/', () => data)
const size = Buffer.byteLength(html)
console.log('GLSL + CSS', source.length, '->', data.length, 'printable bytes')
console.log('JS', code.length, 'bytes including the decoder')
console.log('HTML total', size, 'bytes (budget 20480), gzip:', gzipSync(html).length)
if (size > 20480) throw Error('Over budget')
const docs = join(root,'docs')
mkdirSync(docs,{recursive:true})
writeFileSync(join(docs,'.nojekyll'),'')
writeFileSync(join(docs,'index.html'),html)
