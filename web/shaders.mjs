// Build the same four passes as tools/pack.py, using GLSL ES 3.00.
import { readFileSync } from 'node:fs'

function read(name) {
  return readFileSync(new URL('../shaders/' + name + '.glsl', import.meta.url), 'utf8')
    .replace(/\/\/[^\n]*|\/\*[^]*?\*\//g, ' ')
    .replace(/layout\([^)]+\)\s*/g, '')
}

// WebGL requires constant global initializers. Keep the order of the per-frame
// calculations, but run them at the start of main instead.
function preamble() {
  const assignments = []
  const common = read('common').replace(/^(float|vec2) (\w+)=([^;]+);/gm,
    (_, type, name, value) => {
      assignments.push(name + '=' + value + ';')
      return type + ' ' + name + ';'
    })
  return common + 'void init(){' + assignments.join('') + '}'
}

// Render 41 consecutive half-second blocks in a 1000 x 984 rectangle.
// Only the mapping from fragment coordinates to block/sample numbers changes.
function sound() {
  const line = 'float sampleNo=floor(gl_FragCoord.x)+500.*floor(gl_FragCoord.y);'
  const source = read('sound')
  if (!source.includes(line)) throw Error('Check the audio block layout')
  return source.replace(line, `
    float sampleNo=floor(gl_FragCoord.x)+1000.*floor(gl_FragCoord.y);
    t+=floor(sampleNo/24000.);
    sampleNo=mod(sampleNo,24000.);`)
}

// One ray at the shin is inside the tube by just 1.8e-8 world units.
// Give the tangent test a tolerance of 0.000024 rider texels, so different
// floating-point evaluation orders keep that ray on the same side.
function rider() {
  return read('rider').replace('radius*radius*h-x*x','sq(radius+1e-7)*h-x*x')
}

const type = /\b(?:float|int|uint|[iu]?vec[234]|mat[234]|bool|sampler2D|void)\s+(\w+)/g
const word = /(?<!\.)\b[A-Za-z_]\w*/g
// Keep short names in a different range from the lowercase GLSL keywords.
const alphabet = [...'ZYXWVUTSRQPONMLKJIHGFEDCBAzyxwvutsrqponmlkjihgfedcba']
const pool = alphabet.concat(alphabet.flatMap(a => alphabet.map(b => a+b)))
  .filter(name => !['if', 'in', 'do'].includes(name))

// Include comma-separated declarators, ignoring commas inside constructors.
// Each function may reuse the most common short names from other functions.
function rename(text, parent, names) {
  const ids = new Map(parent)
  const declared = new Set()
  for (const match of text.matchAll(type)) {
    declared.add(match[1])
    let level = 0
    for (let i = match.index + match[0].length; i < text.length; i++) {
      const c = text[i]
      if (c === ';' || c === '{' || (c === ')' && !level)) break
      if (c === '(') level++
      if (c === ')') level--
      if (c === ',' && !level) {
        const next = text.slice(i+1).match(/^\s*(\w+)\s*[,=;]/)
        if (next) declared.add(next[1])
      }
    }
  }
  const uses = new Set(names.match(word))
  const reserved = new Set(['V', 'H'])
  for (const [name, id] of parent)
    if (uses.has(name)) reserved.add(id)
  const available = pool.filter(id => !reserved.has(id))
  for (const name of declared)
    if (name !== 'main' && !parent.has(name)) ids.set(name, available.shift())
  return ids
}

function shrink(source, globals) {
  return source.replace(/(?=^(?:\w+) \w+\()/gm, '@').split('@').map((part,i) => {
    if (!part.trim()) return ''
    const ids = i ? rename(part, globals, part) : globals
    return part.replace(word, name => ids.get(name) || name)
  }).join('').replace(/\b0\.(?=[0-9])/g, '.').replace(/\s+/g,' ')
    .replace(/(?<![\w.+-]) | (?![\w.+-])/g,'').trim()
}

export function shaders() {
  const stages = [preamble(), sound(), rider(), read('flight')+read('world'), read('finish')]
  for (let i = 1; i < stages.length; i++)
    stages[i] = stages[i].replace('void main(){', 'void main(){init();')
  const all = stages.join('\n')
  // Function signatures plus file-scope declarations. The project keeps all
  // top-level declarations at column zero and indents function bodies.
  const declarations = all.match(/^[a-zA-Z]\w* [^\n]+/gm)
    .map(line => line.replace(/^(\w+ \w+)\(.*/, '$1;')).join('\n')
  const ids = rename(declarations, new Map([['view','V'],['history','H']]), all)
  const result = stages.map(s => shrink(s,ids))
  result[0] = 'precision highp float;precision highp int;precision highp sampler2D;' + result[0]
  result.unshift('void main(){gl_Position=vec4(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.,0,1);}')
  return result.join('\n')
}
