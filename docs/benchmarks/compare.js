// The posters are full-release frame extracts. Only playback and arbitrary
// seeks request the two smaller preview movies.
'use strict'
const byId = id => document.getElementById(id)
const clips = [...document.querySelectorAll('video')]
const stills = [...document.querySelectorAll('.screen img')]
const choices = [...document.querySelectorAll('[data-audio]')]
const play = byId('play'), seek = byId('seek'), reel = byId('reel')
const link = byId('link'), message = byId('status')
const duration = 82, last = duration - 1 / 30
const moments = [
  [1, 'Opening drawing'], [9, 'Handheld LCD'], [12, '16-bit colour'],
  [19, 'Wireframe sunset'], [25, 'Coastal road'], [34, 'Fractal tunnel'],
  [42, 'ASCII'], [50, 'Into orbit'], [58, 'Gravitational capture'],
  [66, 'Accretion disk'], [74, 'Gravitational lensing'], [78, 'The pupil'],
  [80.5, 'Pull back'], [81.5, 'Return to the drawing']
]
const cuts = [0, 6, 11, 16, 22, 30, 39, 46, 55, 63, 71, 75, 79, 81]
let current = 19, selected = -1, audio = 'off', lastAudio = '0'
let loaded = false, running = false, scrubbing = false, resume = false
let frame = 0, attempt = 0, lastCorrection = 0, copyTimer = 0

function label(t) {
  const part = n => String(Math.floor(n)).padStart(2, '0')
  return part(t / 60) + ':' + part(t % 60)
}
function notice(text = '') {
  message.textContent = text
  message.hidden = !text
}
function showMovies(visible) {
  for (const img of stills) img.hidden = visible
}
function position(t) {
  current = Math.max(0, Math.min(t, duration))
  if (!scrubbing) seek.value = current
  seek.style.setProperty('--amount', current * 100 / duration + '%')
  byId('clock').textContent = label(current)
  link.href = '#t=' + Number(current.toFixed(1))
  const index = cuts.findLastIndex(time => time <= current)
  const title = moments[index][1]
  seek.setAttribute('aria-valuetext', label(current) + ', ' + title)
  if (selected === index) return
  if (selected !== -1) reel.children[selected].removeAttribute('aria-current')
  selected = index
  byId('scene').textContent = title
  const active = reel.children[index]
  active.setAttribute('aria-current', 'true')
  const box = active.getBoundingClientRect(), parent = reel.getBoundingClientRect()
  if (box.left < parent.left || box.right > parent.right)
    reel.scrollLeft += box.left - parent.left - (parent.width - box.width) / 2
}
function still(t) {
  const title = moments.find(([s]) => s === t)[1]
  for (const [i, id] of ['astra', 'nemochonk'].entries()) {
    stills[i].src = 'media/' + id + '/' + t + '.webp'
    stills[i].alt = (i ? 'NemoChonk' : 'Astra') + ' at ' + t + ' seconds. ' + title
  }
  showMovies(false)
  position(t)
}
function loadAt(t) {
  for (const v of clips) {
    if (!loaded) v.src = v.dataset.src
    v.currentTime = Math.min(t, last)
    v.playbackRate = 1
  }
  loaded = true
}
function sound(value) {
  audio = value
  if (audio !== 'off') lastAudio = audio
  // Mute the old track first so the two scores never overlap.
  for (const clip of clips) clip.muted = true
  if (audio !== 'off') clips[Number(audio)].muted = false
  for (const choice of choices) choice.setAttribute('aria-pressed', String(choice.dataset.audio === audio))
}
function state(on) {
  running = on
  play.classList.toggle('playing', on)
  play.setAttribute('aria-label', (on ? 'Pause' : 'Play') + ' both previews')
}
function pause() {
  attempt++
  cancelAnimationFrame(frame)
  for (const clip of clips) {
    clip.pause()
    clip.playbackRate = 1
  }
  state(false)
  notice()
}
function failed() {
  pause()
  loaded = false
  const nearest = moments.reduce((a,b) => Math.abs(a[0]-current) < Math.abs(b[0]-current) ? a : b)
  still(nearest[0])
  notice('Playback stopped. Try again, choose another still or use the original downloads below.')
}
function tick(now) {
  if (!running) return
  if (clips.some(v => v.ended)) {
    start(0)
    return
  }
  // The audible player is the clock. Correct the silent one only.
  const [lead, other] = audio === '1' ? [clips[1], clips[0]] : clips
  if (lead.playbackRate !== 1) lead.playbackRate = 1
  if (clips.every(v => !v.seeking && v.readyState >= 2)) {
    const delta = other.currentTime - lead.currentTime
    if (Math.abs(delta) > .12 && now - lastCorrection > 400) {
      other.currentTime = lead.currentTime
      lastCorrection = now
    } else {
      const rate = Math.abs(delta) > .025 ? 1 - Math.sign(delta) * .05 : 1
      if (other.playbackRate !== rate) other.playbackRate = rate
    }
    position(lead.currentTime)
    showMovies(true)
    if (!message.hidden) notice()
  }
  frame = requestAnimationFrame(tick)
}
async function start(t = current) {
  pause()
  const token = attempt
  if (t >= last) t = 0
  position(t)
  state(true)
  loadAt(t)
  const waiting = setTimeout(() => {
    if (token === attempt) notice('Loading both previews…')
  }, 450)
  try {
    await Promise.all(clips.map(clip => clip.play()))
    if (attempt === token) frame = requestAnimationFrame(tick)
  } catch {
    if (attempt === token) failed()
  } finally {
    clearTimeout(waiting)
  }
}
function jump(t) {
  if (running) {
    start(t)
  } else if (moments.some(([s]) => s === t)) {
    notice()
    still(t)
  } else {
    loadAt(t)
    position(t)
    showMovies(true)
  }
}
function toggle() {
  if (running) pause()
  else start()
}
for (const [t,title] of moments) {
  const button = document.createElement('button')
  const img = document.createElement('img')
  img.src = 'media/astra/' + t + '.webp'
  img.alt = ''
  img.loading = 'lazy'
  button.title = title + ' at ' + t + ' s'
  button.setAttribute('aria-label', 'Compare ' + title + ' at ' + t + ' seconds')
  button.append(img, label(t) + (t % 1 ? '.5' : ''))
  button.onclick = () => jump(t)
  reel.append(button)
}
for (const clip of clips) {
  clip.addEventListener('error', () => { if (loaded) failed() })
}
for (const choice of choices) choice.onclick = () => sound(choice.dataset.audio)
play.onclick = toggle
byId('restart').onclick = () => start(0)
seek.oninput = () => {
  if (!scrubbing) {
    scrubbing = true
    resume = running
    pause()
  }
  jump(seek.valueAsNumber)
}
function finishSeek() {
  if (!scrubbing) return
  scrubbing = false
  if (resume && !document.hidden) start()
  resume = false
}
seek.onchange = finishSeek
seek.onblur = finishSeek
document.addEventListener('visibilitychange', () => {
  if (document.hidden) {
    resume = false
    finishSeek()
    pause()
  }
})
document.addEventListener('keydown', e => {
  if (e.altKey || e.ctrlKey || e.metaKey || e.repeat || e.target.closest('button,a,input')) return
  if (e.code === 'Space') {
    e.preventDefault()
    toggle()
  } else if (e.code === 'KeyM') sound(audio === 'off' ? lastAudio : 'off')
})
function locationTime() {
  const hash = /^#t=(\d+(?:\.\d+)?)$/.exec(location.hash)
  return hash && +hash[1] <= duration ? +hash[1] : null
}
window.addEventListener('hashchange', () => {
  const t = locationTime()
  if (t !== null) jump(t)
})
link.onclick = async e => {
  e.preventDefault()
  const address = link.href
  history.replaceState(null, '', address)
  try {
    await navigator.clipboard.writeText(address)
    link.textContent = 'Link copied'
  } catch {
    link.textContent = 'Link in address bar'
  }
  clearTimeout(copyTimer)
  copyTimer = setTimeout(() => { link.textContent = 'Copy scene link ↗' }, 2500)
}
byId('transport').hidden = false
link.hidden = false
jump(locationTime() ?? 19)
