// Use the browser dependency already installed by npm --prefix web ci.
import assert from 'node:assert/strict'
import { mkdirSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { chromium } from '../web/node_modules/playwright-core/index.mjs'

const live = process.argv.includes('--live')
const entry = live ? 'https://danmoreng.github.io/pelican-demo/benchmarks/' :
  new URL('../docs/benchmarks/index.html', import.meta.url).href
const output = new URL('../checks/benchmarks/', import.meta.url)
mkdirSync(output, {recursive: true})
const browser = await chromium.launch({
  headless: true, chromiumSandbox: true, args: ['--disable-gpu', '--mute-audio'],
  ...(process.env.CHROME ? {executablePath:process.env.CHROME} : {channel:'chrome'})
})
try {
  const page = await browser.newPage()
  const errors = [], movies = new Set()
  page.on('pageerror', e => errors.push(e.message))
  page.on('response', r => { if (r.status() >= 400) errors.push(r.status() + ' ' + r.url()) })
  page.on('console', m => {
    if (m.type() === 'error') errors.push(m.location().url + ' ' + m.text().slice(0, 260))
  })
  page.on('request', r => { if (r.url().endsWith('.mp4')) movies.add(r.url()) })
  // Do not touch the system clipboard.
  await page.addInitScript(() => Object.defineProperty(navigator, 'clipboard', {
    value: {writeText: async url => { window.copied = url }}
  }))
  const capture = name => page.screenshot({path:fileURLToPath(new URL(name + '.png', output))})
  async function layouts(name) {
    for (const [width, height] of [[320,740],[390,844],[768,1024],[1040,800],[1440,940]]) {
      await page.setViewportSize({width,height})
      assert(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth),
        name + ' overflow at width ' + width)
      if (width === 390 || width === 1440) await capture(name + '-' + width)
    }
  }
  await page.goto(entry)
  await page.waitForSelector('#reel button')
  assert.equal(await page.locator('#reel button').count(), 14)
  await layouts('compare')
  const stillCheck = () => page.evaluate(() =>
    Promise.all([...document.querySelectorAll('.screen img')].map(img => img.decode())))
  for (const tile of await page.locator('#reel button').all()) {
    await tile.click()
    await stillCheck()
    assert.equal(await tile.getAttribute('aria-current'),'true')
  }
  assert.equal(movies.size, 0)
  await page.getByRole('button', {name:'Compare Fractal tunnel at 34 seconds'}).click()
  await page.locator('#link').click()
  assert.equal(await page.evaluate(() => window.copied),entry + '#t=34')
  await page.reload()
  assert.equal(await page.locator('#clock').innerText(),'00:34')
  await page.locator('#play').click()
  const synced = async (after, before) => page.waitForFunction(([start,end]) => {
    const [a,b] = document.querySelectorAll('video')
    return [a,b].every(v => v.readyState >= 2 && !v.paused && v.currentTime > start && v.currentTime < end) &&
      Math.abs(a.currentTime - b.currentTime) < .08 && document.querySelector('.screen img').hidden
  }, [after,before])
  await synced(34.15, 44)
  assert.equal(movies.size, 2)
  for (const [id,muted] of [['0',[false,true]],['1',[true,false]],['off',[true,true]]]) {
    await page.locator('[data-audio="' + id + '"]').click()
    assert.deepEqual(await page.locator('video').evaluateAll(vs => vs.map(v => v.muted)), muted)
  }
  await page.locator('#play').click()
  assert(await page.locator('video').evaluateAll(vs => vs.every(v => v.paused && v.duration === 82)))
  await page.locator('#seek').press('Home')
  await page.waitForFunction(() => [...document.querySelectorAll('video')].every(v => !v.seeking && v.currentTime < .01))
  await page.locator('#restart').click()
  await synced(.15, 8)
  await page.locator('#reel button').last().click()
  await synced(.1, 8)
  // Simulate a hidden tab within the disposable browser.
  await page.evaluate(() => {
    Object.defineProperty(document,'hidden',{value:true, configurable:true})
    document.dispatchEvent(new Event('visibilitychange'))
    delete document.hidden
  })
  assert(await page.locator('video').evaluateAll(vs => vs.every(v => v.paused)))
  if (process.argv.includes('--full')) {
    await page.locator('#restart').click()
    await synced(.1, 8)
    const result = await page.evaluate(() => new Promise(resolve => {
      const [a,b] = document.querySelectorAll('video')
      const offsets = [], seen = new Set()
      let prev = a.currentTime
      const start = performance.now()
      const timer = setInterval(() => {
        if (a.currentTime < 3 && prev > 80 || performance.now() - start > 100000) {
          clearInterval(timer)
          const sorted = offsets.sort((x,y) => x-y)
          resolve({scenes:seen.size, wallSeconds:(performance.now()-start)/1000,
            p99:sorted[Math.floor(sorted.length * .99)], worst:sorted.at(-1), wrap: prev > 80 && a.currentTime < 3})
        }
        seen.add(document.querySelector('#scene').textContent)
        if (!a.seeking && !b.seeking) offsets.push(Math.abs(a.currentTime - b.currentTime))
        prev = a.currentTime
      }, 100)
    }))
    console.log('Full comparison loop', result)
    assert.equal(result.wrap, true)
    assert.equal(result.scenes, 14)
    assert(result.p99 < .12)
  }
  await page.goto('about:blank')
  console.log('Verified 14 pairs, deferred MP4s, links, scrubbing, audio routing, pause and loop.')
  // Local runs read the pinned PNGs from the checkout instead of GitHub.
  if (!live) {
    await page.route('https://raw.githubusercontent.com/**', route => {
      const name = route.request().url().split('/').pop()
      assert(/^\d\d\.png$/.test(name))
      return route.fulfill({path:fileURLToPath(new URL('./nemochonk/trace/images/' + name, import.meta.url))})
    })
  }
  const viewer = new URL('trace/' + (live ? '' : 'index.html'), entry)
  await page.goto(viewer.href + '#record-430')
  await page.waitForSelector('#rec430[aria-current="true"]')
  assert.equal(await page.locator('#items button').count(),666)
  await layouts('trace')
  await page.locator('#compaction').click()
  await page.waitForSelector('#rec501[aria-current="true"]')
  await page.locator('#phases button').last().click()
  await page.waitForSelector('#rec611[aria-current="true"]')
  await page.locator('#phases button').first().click()
  await page.locator('#find').fill('#647')
  assert.equal(await page.locator('#items button').count(),1)
  await page.locator('#out img').evaluate(img => img.decode())
  await page.locator('#find').fill('')
  await page.locator('#type').selectOption('image')
  assert.equal(await page.locator('#items button').count(),46)
  await page.locator('#type').selectOption('failed')
  assert.equal(await page.locator('#items button').count(),18)
  await page.locator('#type').selectOption('prompt')
  assert.equal(await page.locator('#items button').count(),3)
  assert.deepEqual(errors, [])
  console.log('Verified viewer, search, phase links, filters, images and five layouts.', entry)
} finally {
  await browser.close()
}
