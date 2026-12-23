// The canvas is the final 1080p output. Only the two intermediate passes
// need framebuffers. The third texture holds the previous finished frame.
async function prepare() {
  const [css, triangle, common, ...parts] = shaderSource().split('\n')
  theme.textContent = css
  const width = 1920, height = 1080
  const gl = screenGL.getContext('webgl2', {antialias:false, powerPreference:'high-performance'})
  if (!gl) throw Error('WebGL 2 required')
  gl.disable(gl.DITHER)

  function shader(type, source) {
    const s = gl.createShader(type)
    gl.shaderSource(s, '#version 300 es\n' + source)
    gl.compileShader(s)
    return s
  }
  const vertex = shader(gl.VERTEX_SHADER, triangle)
  const parallel = gl.getExtension('KHR_parallel_shader_compile')
  const programs = parts.map(part => {
    const program = gl.createProgram()
    gl.attachShader(program, vertex)
    gl.attachShader(program, shader(gl.FRAGMENT_SHADER, common + part))
    gl.linkProgram(program)
    return program
  })
  while (parallel && programs.some(p => !gl.getProgramParameter(p,parallel.COMPLETION_STATUS_KHR)))
    await new Promise(requestAnimationFrame)
  const uniforms = programs.map(program => {
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
      console.error(gl.getProgramInfoLog(program))
      throw Error('Shader error')
    }
    return gl.getUniformLocation(program, 'V')
  })
  gl.useProgram(programs[3])
  gl.uniform1i(gl.getUniformLocation(programs[3], 'H'), 1)

  const textures = [], targets = []
  for (let i=0; i<3; i++) {
    if (i===2) gl.activeTexture(gl.TEXTURE1)
    gl.bindTexture(gl.TEXTURE_2D, textures[i] = gl.createTexture())
    gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA8, i ? width : height, height)
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR)
    for (const axis of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])
      gl.texParameteri(gl.TEXTURE_2D, axis, gl.CLAMP_TO_EDGE)
    if (i<2) {
      gl.bindFramebuffer(gl.FRAMEBUFFER, targets[i] = gl.createFramebuffer())
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, textures[i], 0)
    }
  }
  gl.activeTexture(gl.TEXTURE0)
  function draw(pass, target, w, h, time, delta) {
    gl.bindFramebuffer(gl.FRAMEBUFFER, target)
    gl.viewport(0,0,w,h)
    gl.useProgram(programs[pass])
    gl.uniform4f(uniforms[pass],w,h,time,delta)
    gl.bindTexture(gl.TEXTURE_2D, textures[pass-2] || null)
    gl.drawArrays(gl.TRIANGLES,0,3)
  }

  // Read the original shader's packed stereo samples before reusing the world
  // framebuffer. Four batches instead of 164 keep GPU/CPU round trips low.
  const buffer = new AudioBuffer({length:3936000, numberOfChannels:2, sampleRate:48000})
  const bytes = new Uint8Array(1000*984*4)
  const pcm = new Int16Array(bytes.buffer)
  for (let i=0; i<4; i++) {
    draw(0,targets[1],1000,984,i*41,0)
    gl.readPixels(0,0,1000,984,gl.RGBA,gl.UNSIGNED_BYTE,bytes)
    for (let channel=0; channel<2; channel++) {
      const samples = buffer.getChannelData(channel)
      for (let j=0; j<984000; j++)
        samples[i*984000+j] = pcm[2*j+channel]/32768
    }
  }

  let previous = 0
  function render(time) {
    if (time<63 || time>=78) draw(1,targets[0],height,height,time,1)
    draw(2,targets[1],width,height,time,1)
    draw(3,null,width,height,time,time-previous)
    if (time>5 && time<56) {
      gl.activeTexture(gl.TEXTURE1)
      gl.copyTexSubImage2D(gl.TEXTURE_2D,0,0,0,0,0,width,height)
      gl.activeTexture(gl.TEXTURE0)
    }
    previous = time
  }
  render(19)
  let clock, start, frame
  function tick() {
    const time = (clock.currentTime-start)%82
    if (time!==previous) render(time)
    frame = requestAnimationFrame(tick)
  }

  // Wait for a user gesture to open the audio device. Suspending its clock
  // pauses visuals and audio together, including on background tabs.
  function toggle() {
    if (panel.hidden) {
      clock.suspend()
      cancelAnimationFrame(frame)
      panel.hidden = false
      play.textContent = 'Resume'
    } else {
      if (!clock) {
        clock = new AudioContext()
        const source = clock.createBufferSource()
        source.buffer = buffer
        source.loop = true
        source.connect(clock.destination)
        source.start(start = clock.currentTime)
      }
      clock.resume()
      panel.hidden = true
      tick()
    }
  }
  play.textContent = 'Play with sound'
  play.disabled = false
  window.onclick = toggle
  window.onkeydown = e => {
    if (e.code === 'Space') {
      e.preventDefault()
      if (!e.repeat) toggle()
    }
    if (e.code === 'KeyF' && !e.repeat && !e.ctrlKey && !e.metaKey)
      if (document.fullscreenElement) document.exitFullscreen()
      else document.documentElement.requestFullscreen?.()
  }
  document.onvisibilitychange = () => {
    if (document.hidden && panel.hidden) toggle()
  }
  screenGL.onwebglcontextlost = () => location.reload()
}
prepare().catch(e => {
  play.textContent = e.message
  console.error(e)
})
