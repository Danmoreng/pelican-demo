// Run the actual standalone HTML in an isolated, muted browser. No test hooks
// are included in the shipped page. Set CHROME to use a custom Chromium path.
import assert from 'node:assert/strict'
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { chromium } from 'playwright-core'
import { shaders } from './shaders.mjs'

const args = process.argv.slice(2)
const local = new URL('../docs/index.html',import.meta.url)
const url = args.find(arg => arg.startsWith('https://')) || local.href
const output = fileURLToPath(new URL('../checks/web/',import.meta.url))
const save = (file, data) => writeFileSync(output+file, data)
const expectBytes = readFileSync(local)
assert(expectBytes.length<=20480)
mkdirSync(output,{recursive:true})

const browser = await chromium.launch({
  headless:true, chromiumSandbox:true, args:['--enable-gpu','--mute-audio'],
  ...(process.env.CHROME ? {executablePath:process.env.CHROME} : {channel:'chrome'})
})
try {
  const page = await browser.newPage({viewport:{width:1280,height:720}})
  const errors = [], requests = []
  page.on('pageerror', e => errors.push(e.message))
  page.on('console', m => {
    if (m.type()==='error' || /GL_INVALID|WebGL:/.test(m.text())) errors.push(m.text())
  })
  page.on('request', r => requests.push(r.url()))
  await page.addInitScript(() => {
    const probe = window.probe = {frames:[], sources:[], copies:0}
    const proto = WebGL2RenderingContext.prototype
    const wrap = (type, name, fn) => {
      const original = type[name]
      type[name] = function(...args) {
        const result = original.apply(this,args)
        fn.apply(this,args)
        return result
      }
    }
    wrap(proto,'shaderSource', (_,s) => probe.sources.push(s))
    const uniform = proto.uniform4f
    proto.uniform4f = function(location,w,h,t,dt) {
      // The player normally wraps 82 to 0. Additionally render the actual
      // unwrapped shader endpoint, so a broken ending cannot pass as a loop.
      probe.t = probe.endpoint ? 82 : t
      return uniform.call(this,location,w,h,probe.t,dt)
    }
    wrap(proto,'bindFramebuffer', (_,buffer) => { probe.final=!buffer })
    wrap(proto,'copyTexSubImage2D', () => probe.copies++)
    wrap(proto,'drawArrays', function() {
      if (!probe.final) return
      probe.gl = this
      probe.frames.push(probe.t)
      if (probe.capture) {
        probe.capture([probe.t, this.canvas.toDataURL().split(',')[1]])
        probe.capture = null
      }
    })
    wrap(AudioBufferSourceNode.prototype,'start',function(start) {
      probe.audio = this
      probe.start = start
    })
  })
  const before = Date.now()
  const response = await page.goto(url,{timeout:90000})
  if (url.startsWith('https:')) {
    assert.equal(response.status(),200)
    assert((await response.body()).equals(expectBytes),'The published page differs from the local build')
  }
  await page.waitForFunction(()=>!play.disabled || play.textContent!=='Loading…',null,{timeout:60000})
  assert.deepEqual(errors,[])
  const info = await page.evaluate(() => {
    const g=probe.gl, ext=g.getExtension('WEBGL_debug_renderer_info')
    const {encodedBodySize,decodedBodySize,transferSize} = performance.getEntriesByType('navigation')[0]
    return {gpu:ext&&g.getParameter(ext.UNMASKED_RENDERER_WEBGL),
      size:[g.drawingBufferWidth,g.drawingBufferHeight],error:g.getError(),
      copies:probe.copies,encodedBodySize,decodedBodySize,transferSize}
  })
  console.log(browser.version(),url,Date.now()-before,'ms to ready',info)
  assert.deepEqual(info.size,[1920,1080])
  assert.equal(info.error,0)
  assert.equal(info.copies,1)
  const [triangle,common,...passes] = shaders().split('\n')
  const sources = await page.evaluate(()=>probe.sources)
  assert.equal(sources.length,5)
  assert(sources[0].endsWith(triangle))
  passes.forEach((s,i)=>assert(sources[i+1].endsWith(common+s),'Shader mismatch: '+i))

  for (const [width,height] of [[390,844],[844,390],[1280,720]]) {
    await page.setViewportSize({width,height})
    const rect = await page.locator('button').boundingBox()
    assert(rect.x>=0 && rect.x+rect.width<=width && rect.y>=0 && rect.y+rect.height<=height)
    await page.screenshot({path:output+'cover-'+width+'.png'})
  }
  await page.evaluate(()=>probe.frames.length=0)
  await page.locator('button').click()
  await page.waitForFunction(()=>probe.frames.at(-1)>.25)
  const sound = await page.evaluate(()=>{
    const {buffer,loop}=probe.audio
    return [loop,buffer.length,buffer.sampleRate,buffer.numberOfChannels]
  })
  assert.deepEqual(sound,[true,3936000,48000,2])

  if (args.includes('--full')) {
    const loops = args.includes('--twice') ? 2 : 1
    let start = 0
    for (let i=0; i<loops; i++) {
      await page.waitForFunction(()=>probe.frames.at(-1)>81,null,{timeout:95000})
      await page.waitForFunction(()=>probe.frames.at(-1)<1,null,{timeout:5000})
      const frames = await page.evaluate(start=>probe.frames.slice(start),start)
      const end = frames.findIndex((t,j)=>j && t<frames[j-1])
      assert(end>0 && frames[end-1]>81)
      const deltas = frames.slice(1,end).map((t,j)=>(t-frames[j])*1000).sort((a,b)=>a-b)
      assert(deltas[0]>0,'Repeated audio timestamp')
      const result = {frames:end, fps:end/82, p99ms:deltas[Math.floor(.99*deltas.length)],
        maxMs:deltas.at(-1), beforeWrap:frames[end-1], afterWrap:frames[end]}
      console.log('Full loop',i+1,result)
      save('loop-'+(i+1)+'.json',JSON.stringify({info,result,frames}))
      start += end
    }
  }

  await page.keyboard.press('Space')
  await page.waitForFunction(()=>probe.audio.context.state==='suspended'&&!panel.hidden)
  const paused = await page.evaluate(()=>probe.audio.context.currentTime)
  await page.locator('button').click()
  await page.waitForFunction(t=>panel.hidden && probe.audio.context.currentTime>t+.1,paused)
  if (args.includes('--capture')) {
    // Capture inside drawArrays, before the browser discards the back buffer.
    // Override only the audio clock for deterministic, full-resolution seeks.
    const seek = (t,endpoint) => page.evaluate(([time,endpoint])=>new Promise(resolve=>{
      Object.defineProperty(probe.audio.context,'currentTime',{
        value:probe.start+time,configurable:true
      })
      probe.endpoint=endpoint
      probe.capture=resolve
    }),[t,endpoint])
    const png = async (t,endpoint=false)=>{
      const [actual,data]=await seek(t,endpoint)
      assert(Math.abs((endpoint?82:t%82)-actual)<1e-8, 'Wrong capture time '+actual+' for '+t)
      return Buffer.from(data,'base64')
    }
    const first = await png(0)
    save('0.png',first)
    for (const t of [1,9,12,19,25,34,42,50,58,66,74,78,81,82-1/60,82]) {
      const frame = await png(t)
      if (t===82) assert(first.equals(frame),'Loop mismatch')
      save(Number(t.toPrecision(6))+'.png',frame)
    }
    await png(81.99)
    const endpoint=await png(82,true)
    save('endpoint.png',endpoint)
    assert(first.equals(endpoint),'The unwrapped shader endpoint differs from frame zero')
    // A real consecutive pair must use the previous frame in the LCD scene.
    await png(8)
    await png(9-1/60)
    assert(!(await png(9)).equals(readFileSync(output+'9.png')),'Missing persistence')
    const chunks=[]
    for (let i=0; i<82; i++) {
      const chunk = await page.evaluate(second=>{
        const pcm=new Int16Array(96000)
        for(let c=0;c<2;c++) {
          const samples=probe.audio.buffer.getChannelData(c)
          for(let j=0;j<48000;j++)pcm[2*j+c]=samples[second*48000+j]*32768
        }
        const bytes=new Uint8Array(pcm.buffer)
        let s=''
        for(let i=0;i<bytes.length;i+=16000)
          s+=String.fromCharCode(...bytes.subarray(i,i+16000))
        return btoa(s)
      },i)
      chunks.push(Buffer.from(chunk,'base64'))
    }
    save('pelican.pcm',Buffer.concat(chunks))
    console.log('Wrote reference frames and stereo PCM to',output)
  }
  assert.equal(await page.evaluate(()=>probe.gl.getError()),0)
  assert.deepEqual(errors,[])
  assert.deepEqual(requests,[url])
  console.log('OK: one file, four matching shaders, frame history, playback, pause and resume.')
} finally {
  await browser.close()
}
