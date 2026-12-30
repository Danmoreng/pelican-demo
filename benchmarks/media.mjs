// Make the comparison clips and stills from the two published 1080p60 previews.
// No GPU, executable launch, network access or downloads are required.
import { createHash } from 'node:crypto'
import { createReadStream, mkdirSync, readFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import { resolve } from 'node:path'
import { execFileSync } from 'node:child_process'
import assert from 'node:assert/strict'

const directory = fileURLToPath(new URL('../docs/benchmarks/media/', import.meta.url))
const summary = JSON.parse(readFileSync(new URL('nemochonk/stats/summary.json', import.meta.url)))
const [astra, nemo] = process.argv.slice(2)
if (!astra || !nemo) throw Error('Usage: node benchmarks/media.mjs <Pelican.mp4> <NemoChonk preview.mp4>')
const frames = [1, 9, 12, 19, 25, 34, 42, 50, 58, 66, 74, 78, 80.5, 81.5]
const inputs = [
  ['astra', astra, '19a02835ebb6d1957ea64ea626644f1cc0b22e9b5eadfe40336386b257cf2931'],
  ['nemochonk', nemo, summary.preview.sha256]
]
const options = { windowsHide: true, encoding: 'utf8' }
for (const [id, input, sha] of inputs) {
  const hash = createHash('sha256')
  for await (const chunk of createReadStream(input)) hash.update(chunk)
  assert.equal(hash.digest('hex'), sha, 'Use the original release video for ' + id)
}

for (const [id, input] of inputs) {
  console.log('Preparing ' + id)
  const dest = resolve(directory, id)
  mkdirSync(dest, {recursive: true})
  const convert = (...args) => execFileSync('ffmpeg', [
    '-nostdin', '-v', 'error', '-y', '-threads', '3', ...args
  ], {...options, stdio: 'inherit'})
  // Select even source frames, keeping frame zero and each integer second.
  // Keep the published audio unchanged. A one-second GOP bounds seek cost.
  const movie = dest + '.mp4'
  convert('-i', input, '-map_metadata', '-1', '-map', '0:v:0', '-map', '0:a:0',
    '-vf', "select='not(mod(n,2))',scale=768:432:flags=lanczos", '-r', '30',
    '-c:v', 'libx264', '-threads', '4', '-pix_fmt', 'yuv420p', '-preset', 'slow',
    '-crf', '22', '-g', '30', '-maxrate', '1500k', '-bufsize', '3000k',
    '-c:a', 'copy', '-movflags', '+faststart', movie)
  const streams = JSON.parse(execFileSync('ffprobe', [
    '-v', 'error', '-show_streams', '-of', 'json', movie
  ], options)).streams
  const [v, a] = streams
  assert.deepEqual([v.width, v.height, v.nb_frames, v.avg_frame_rate], [768, 432, '2460', '30/1'])
  assert.deepEqual([a.channels, a.sample_rate], [2, '48000'])
  for (const stream of streams) {
    assert.equal(+stream.start_time, 0)
    assert.equal(+stream.duration, 82)
  }
  for (const second of frames) {
    convert('-ss', String(second), '-i', input, '-map', '0:v:0', '-frames:v', '1',
      '-vf', 'scale=960:540:flags=lanczos', '-c:v', 'libwebp', '-quality', '90',
      resolve(dest, second + '.webp'))
  }
  console.log('Verified ' + id + ' at 30 fps, plus ' + frames.length + ' stills')
}
