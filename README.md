# Pelican

**A pelican rides a bicycle through 82 seconds of computer graphics history. The whole Windows demo fits in 19,968 bytes.**

[Download the Windows x64 demo](https://github.com/Danmoreng/pelican-demo/releases/download/v1.0.0/Pelican-20K.exe) · [Watch the 720p preview](https://github.com/Danmoreng/pelican-demo/releases/download/v1.0.0/Pelican-720p.mp4) · [Full HD video, music and stills](https://github.com/Danmoreng/pelican-demo/releases/tag/v1.0.0)

[![A cyan wireframe pelican rides a pink bicycle past a striped sunset, 19 seconds into the demo](docs/images/pelican.png)](https://github.com/Danmoreng/pelican-demo/releases/tag/v1.0.0)

It starts with black outlines, a red bicycle and a yellow sun. The drawing snaps onto a four-shade LCD, rides through copper bars and a neon sunset, then takes off from a coastal road. The same bird flies through a fractal tunnel, a green terminal and a sky full of cyclists. At the end, a black hole brings everything back to the first drawing.

The executable generates the graphics and music in real time. It ships without textures, meshes, fonts, samples or video files. **Run `Pelican-20K.exe` on Windows x64 with an OpenGL 4.3 compatibility driver. Press Esc to exit.** It loops automatically.

## From prompt to program

I gave OpenAI Codex an [English demo brief](prompt.txt) and asked it to build the Windows version. The brief targets Linux and mentions eleven screenshots. The Windows request came separately, in German, and the screenshots were missing. Codex worked from the written scene descriptions.

- [Read the conversation in English](docs/transcript.md) for the request, progress updates and handoff.
- [See how it was built](docs/making-of.md) for before-and-after frames, the audio clock, the black hole and the loop test that almost missed a gold bicycle.
- [Inspect the measurements](docs/validation.md) for the byte budget, 5,400 test rays and the full 4,920-frame run.
- [See all ten scenes](docs/images/scenes.png) in one image, including the ending.

## Inside the 20 KiB limit

| Component | How it works |
| --- | --- |
| [Windows host](src/host.cpp) | C++ calls Win32, WGL and WinMM. A small [x64 assembly routine](src/clock.asm) converts the audio sample count to loop time. |
| [The rider](shaders/rider.glsl) | Ray intersections and distance fields build the bird and bike. One crank phase keeps the feet on opposite pedals. |
| [The road](shaders/world.glsl) | A shared landscape changes its palette, pixel grid, terrain and materials as the camera moves. |
| [The flight](shaders/flight.glsl) | Recursive sphere clusters lead into a procedural galaxy. The fragment shader integrates Schwarzschild light paths in each ray’s orbital plane. |
| [The display](shaders/finish.glsl) | Luminance and edge direction select tiny glyphs. Frame history adds LCD and phosphor persistence. |
| [The score](shaders/sound.glsl) | A shader produces 48 kHz stereo in half-second blocks. At 120 BPM the entire loop lasts 41 bars. |
| [The packer](tools/pack.py) | Minified GLSL shrinks from 28,088 to 13,250 bytes with Windows LZMS. The linked EXE leaves **512 bytes** to spare. |

## Build from source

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
