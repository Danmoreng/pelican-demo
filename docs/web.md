# Pelican in one HTML file

[Play in your browser](https://danmoreng.github.io/pelican-demo/) · [Project](../README.md) · [Windows build journal](making-of.md)

The WebGL port started with a question. Could the same 1080p demo run directly from GitHub Pages and still fit in 20,480 bytes? The answer is **16,320 bytes**, including the title screen, the player, every shader and the stereo score.

## Byte count

| Part of `docs/index.html` | Bytes |
| --- | ---: |
| Shader source and CSS, packed as printable text | 12,101 |
| JavaScript, including the decoder | 3,479 |
| HTML, controls and sharing metadata | 740 |
| **Complete file on disk** | **16,320** |
| Windows executable for comparison | 19,968 |

The page saves 3,648 bytes against the Windows build. The browser provides WebGL, Web Audio and the animation scheduler. The size above counts every byte of the file before any HTTP compression. The screenshots in this repository are for the documentation and link previews. The player makes no additional requests.

On the public GitHub Pages URL, both Chrome and Edge received a **12,559-byte gzip response body** in a single request. That figure excludes HTTP headers and can vary with server compression. The downloaded file, a clean rebuild from the Git snapshot and the checked-in HTML had identical SHA-256 digests.

## What happens when you open it

1. The [decoder](../web/codec.mjs) expands the text block into CSS, a full-screen triangle, shared GLSL and four fragment programs. The [build script](../web/build.mjs) uses Roadroller's context model and a 95-symbol rANS stream. All digits fit in printable ASCII. Terser minifies the player. The build checks that the decoder restores the exact source.
2. The [player](../web/player.js) compiles the shaders and renders the existing score in four batches. A 1000 × 984 rectangle holds 41 half-second blocks. Each RGBA8 pixel stores two signed 16-bit samples. Four readbacks yield exactly 3,936,000 stereo frames at 48 kHz. The title image is a live render of second 19.
3. **Play with sound** starts a looping Web Audio buffer. Its clock drives the pictures modulo 82 seconds. On a pause, the clock stops too. If the browser requests a second frame at the same audio time, the player keeps the previous image.
4. The rider pass renders to a 1080 × 1080 texture. The world and finishing passes run at 1920 × 1080. A separate texture holds the previous frame for LCD persistence and motion effects. CSS scales the finished canvas to fit the window.

The [GLSL conversion](../web/shaders.mjs) reads the Windows sources directly. It moves time-dependent initializers into a function, replaces desktop binding qualifiers with WebGL uniforms and maps fragments to the original sound blocks. One ray at the shin lies within 0.000000018 world units of a tangent. The first browser test found two pixels changing at the loop boundary. A tolerance of less than 0.000024 rider texels keeps that edge stable.

## Rebuild and test

Use Node.js with npm and an installed Chrome browser. Set `CHROME` to a Chromium executable to select a different installation. The tests launch an isolated, muted headless browser.

```sh
npm --prefix web ci --ignore-scripts
npm --prefix web run build
npm --prefix web test
npm --prefix web test -- --full --twice --capture
```

The [test](../web/test.mjs) checks the request count, compiled shader sources, canvas resolution, frame history, audio format and controls. It captures portrait, landscape and desktop layouts in `checks/web`. The optional `--full` run waits through a real loop, and `--twice` watches for a second restart. The capture test checks both the normal wrap and the unwrapped shader at precisely 82 seconds. This catches changes that would otherwise be hidden by the modulo operation.

To compare with the Windows build, build the verification executable first. Install Pillow and NumPy as described in the [README](../README.md). Run from the repository root.

```powershell
.\build.ps1 -Verify
python tools\render.py --verify --out checks/native
python tools\render.py --verify --audio --out checks/native
npm --prefix web test -- --capture
python web/compare.py checks/native
```

## Measurements

On the test machine, Chrome 159 used ANGLE over Direct3D 11 on an NVIDIA GeForce RTX 5080 Laptop GPU. One local 82-second run submitted 8,213 distinct frames, about 100 per second. These are draw submissions on that machine. Display refresh rate and GPU speed vary.

- After a single click, the public page completed two consecutive loops in Chrome. Both restarts went from 81.992 seconds of audio time back to zero.
- The first frame, wrapped frame and unwrapped endpoint matched pixel for pixel at 1920 × 1080. The test also captures second 81 and the last frame at 60 fps.
- The standalone HTML has SHA-256 `c435656bea60a0823bcda07b9f2cd326097576a61f2072a65e3da3b34441bf76`.

The capture tests ran against the public page on two GPUs. The table compares each browser to the Windows renders and the complete 48 kHz WAV. Image error is the largest mean absolute channel difference across 13 frames, on a 0–255 scale. The largest difference was in the tunnel on both GPUs. The sound comparison uses the decoded buffers before playback.

| Browser and GPU | Image error | Mean error per 16-bit sample | Signal-to-error ratio | First and last frame |
| --- | ---: | ---: | ---: | --- |
| Chrome 159 · GeForce RTX 5080 Laptop | 0.253 | 0.270 | 80.23 dB | Identical |
| Edge 159 · Radeon 610M | 0.366 | 0.534 | 74.86 dB | Identical |

## Hosting

GitHub Pages serves `/docs` from `main`. The empty `.nojekyll` file keeps the generated HTML intact. To host a copy, serve `index.html` as UTF-8 HTML without rewriting its whitespace. Spaces are significant inside the compressed data block. The file also works from disk.

To test the deployed page against the local bytes, run

```sh
npm --prefix web test -- https://danmoreng.github.io/pelican-demo/
```
