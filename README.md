# Pelican

**A pelican rides a bicycle through 82 seconds of computer graphics history. The whole demo fits in a 16,320-byte HTML file or a 19,968-byte Windows executable.**

[**▶ Play in your browser**](https://danmoreng.github.io/pelican-demo/) · [Download the Windows x64 demo](https://github.com/Danmoreng/pelican-demo/releases/download/v1.0.0/Pelican-20K.exe) · [Videos, music and stills](https://github.com/Danmoreng/pelican-demo/releases/tag/v1.0.0)

[![Play the demo. A cyan wireframe pelican rides a pink bicycle past a striped sunset, 19 seconds into the loop](docs/images/pelican.png)](https://danmoreng.github.io/pelican-demo/)

It starts with black outlines, a red bicycle and a yellow sun. The drawing snaps onto a four-shade LCD, rides through copper bars and a neon sunset, then takes off from a coastal road. The same bird flies through a fractal tunnel, a green terminal and a sky full of cyclists. At the end, a black hole brings everything back to the first drawing.

Both versions generate the pictures and the stereo score from the same GLSL sources. The demo has no external textures, meshes, fonts, samples or video files.

## Play

- **Browser** — Open [Pelican](https://danmoreng.github.io/pelican-demo/) in a WebGL 2 browser with hardware acceleration. Choose **Play with sound** once the shaders are ready. Click or press **Space** to pause or resume. **F** toggles fullscreen where supported. Switching tabs pauses playback.
- **Offline** — Save [the standalone HTML](https://raw.githubusercontent.com/Danmoreng/pelican-demo/main/docs/index.html) as `Pelican.html` and open it directly. The page needs no server or downloads.
- **Windows x64** — Run `Pelican-20K.exe` with an OpenGL 4.3 compatibility driver. Press **Esc** to exit.

Both versions loop automatically every 82 seconds. The browser draws at **1920 × 1080** and scales the canvas to fit the window. Frame rate depends on your GPU.

## From prompt to program

I gave OpenAI Codex an [English demo brief](prompt.txt) and asked it to build the Windows version. The brief targets Linux and mentions eleven screenshots. The Windows request came separately, in German, and the screenshots were missing. Codex worked from the written scene descriptions.

- [Read the conversation in English](docs/transcript.md) for the request, progress updates and handoff.
- [Read about the WebGL port](docs/web.md) for the single-file build, shader compression, audio clock and comparisons with Windows.
- [See how it was built](docs/making-of.md) for before-and-after frames, the audio clock, the black hole and the loop test that almost missed a gold bicycle.
- [Inspect the measurements](docs/validation.md) for the byte budget, 5,400 test rays and the full 4,920-frame run.
- [See all ten scenes](docs/images/scenes.png) in one image, including the ending.

## Inside the 20 KiB limit

| Component | How it works |
| --- | --- |
| [Browser player](web/player.js) | WebGL 2 renders the three visual passes. Web Audio loops the GPU-generated stereo buffer and supplies the animation clock. |
| [Web packer](web/build.mjs) | A printable stream holds the shader programs and CSS. The complete HTML file fits under 16 KiB before HTTP compression. |
| [Windows host](src/host.cpp) | C++ calls Win32, WGL and WinMM. A small [x64 assembly routine](src/clock.asm) converts the audio sample count to loop time. |
| [The rider](shaders/rider.glsl) | Ray intersections and distance fields build the bird and bike. One crank phase keeps the feet on opposite pedals. |
| [The road](shaders/world.glsl) | A shared landscape changes its palette, pixel grid, terrain and materials as the camera moves. |
| [The flight](shaders/flight.glsl) | Recursive sphere clusters lead into a procedural galaxy. The fragment shader integrates Schwarzschild light paths in each ray’s orbital plane. |
| [The display](shaders/finish.glsl) | Luminance and edge direction select tiny glyphs. Frame history adds LCD and phosphor persistence. |
| [The score](shaders/sound.glsl) | A shader produces 48 kHz stereo in half-second blocks. At 120 BPM the entire loop lasts 41 bars. |
| [The packer](tools/pack.py) | Minified GLSL shrinks from 28,088 to 13,250 bytes with Windows LZMS. The linked EXE leaves **512 bytes** to spare. |

## Build from source

### Browser

Use Node.js 22 or later with npm. From the repository root, run

```sh
npm --prefix web ci --ignore-scripts
npm --prefix web run build
```

Open [`docs/index.html`](docs/index.html) directly in a browser. GitHub Pages serves this file from `main` → `/docs`. The [web build notes](docs/web.md) include instructions for the browser tests and full-loop capture.

### Windows

Use Windows x64, PowerShell 7, Python 3 and Visual Studio 2022 Build Tools with **Desktop development with C++**, ML64 and a Windows SDK. The release build uses only the Python standard library. Run these commands from the repository root.

```powershell
.\build.ps1
.\dist\Pelican-20K.exe
```

### Capture a frame or run the tests

Install Pillow for PNG capture and NumPy for the checks. The development build reads the GLSL files at startup. The verification build uses the same packed shader data as the release.

```powershell
python -m pip install Pillow numpy
.\build.ps1 -Dev
.\build.ps1 -Verify
python tools\render.py 1 19 25.125 34 42 50 66 78.8 82 --out checks
python tools\check.py
```

For the full preview, put FFmpeg with libx264 and FFprobe on your PATH. Both the renderer and the tests run offscreen.

```powershell
python tools\render.py --verify --movie --out dist
python tools\check.py --movie
```

The [release](https://github.com/Danmoreng/pelican-demo/releases/tag/v1.0.0) includes the standalone executable, the source archive, two videos, the lossless soundtrack and thirteen full-resolution frames.
