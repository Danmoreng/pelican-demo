# What the release tests cover

[Project](../README.md) · [Build journal](making-of.md) · [Recorded timings](measurements/gpu-1080p.txt) · [Browser tests](web.md#measurements)

## Size and reproducibility

| Build | Bytes | Measurement |
| --- | ---: | --- |
| Shader source after minification | 28,088 | Shared preamble and four programs with separators |
| Shader data after LZMS | 13,250 | 47.2% of the minified stream |
| Raw Windows executable | 34,304 | Same minified GLSL, uncompressed |
| Release Windows executable | **19,968** | 41.8% smaller than the raw build |
| Entry limit | 20,480 | 512 bytes left |

The reference build used Windows x64, PowerShell 7, Python 3.10, Visual Studio 2022 Build Tools, MSVC 14.44.35207, ML64 and the Windows SDK. Two consecutive builds and a build from an extracted source archive produced the same SHA-256 digest on that machine. Other toolchain versions may produce different bytes. The build script checks the size after linking.

```text
9cbed94d939bc63431b95ee25097fffa1203d533620ee8fce68c1786aef30c18  Pelican-20K.exe
29f2e1607fabaa95fe2d771638739c393ae7aa8854876f905508573def454d6e  prompt.txt
```

```powershell
.\build.ps1
.\build.ps1 -Raw
Get-FileHash .\dist\Pelican-20K.exe, .\prompt.txt -Algorithm SHA256
```

The release imports OPENGL32, GDI32, USER32, WINMM, KERNEL32 and Cabinet. It uses no external asset files. The documentation images in this repository are rendered output.

## Three different runs

1. **The actual EXE** runs with `PELICAN_TEST=1` inside [the test runner](../tools/check.py). It initializes the GPU, compiles the embedded shaders, produces 164 audio blocks and draws one image per beat. It checks for OpenGL errors and nonzero audio data. It never shows a window or opens an audio endpoint in this mode.
2. **The development and verification programs** draw the same 25 selected times at 1920 × 1080. One reads the GLSL files and the other uses the packed data. Every RGBA byte matched. Rendering exactly 82 seconds, without reducing it modulo 82, produced the same image as zero. All 3,936,000 stereo PCM frames matched across builds and both endpoint samples were zero on both channels.
3. **The encoded preview** was decoded in full. All 4,920 frames were readable. At the sampled times the largest mean channel difference from a separately rendered still was 4.533 out of 255 after downsampling to 384 × 216. Continuous playback includes frame history. An isolated seek resets it. H.264 also introduces compression differences.

The 1080p preview starts both streams at zero, with 82 seconds of H.264 at 60 fps and 82 seconds of stereo AAC at 48 kHz. Zero-lag correlation between the decoded audio and the original PCM was at least 0.9939 in every two-second bar. The WAV measured −14.1 LUFS integrated and −2.6 dBTP. The smaller 720p version uses the same AAC stream.

## GPU timing

The [82 one-second averages](measurements/gpu-1080p.txt) were recorded on an NVIDIA GeForce RTX 5080 Laptop GPU running driver 616.56. Rendering took **1.40 ms per frame on average**. The slowest one-second interval was 45–46 seconds at 3.37 ms per frame. Each row is labelled with the end of its interval.

This benchmark uses the packed shaders at full internal resolution and waits for the GPU with `glFinish` after every frame. It excludes presentation, vertical sync, file capture, video encoding and audio playback. The interactive player can lower the scene resolution. The tests did not exercise visible full-screen presentation, the Esc key, speaker output or physical device latency.

## Numerical check of the light paths

[The CPU test](../tools/orbits.py) evaluates the shader’s fourth-order Runge–Kutta equations in Float32, then repeats the experiment in Float64 with a finer step. It independently checks capture against the Schwarzschild critical impact parameter `b_c = √27 M`. At each observer position it samples 1,200 broadly distributed impact parameters and another 600 near the critical value.

| Observer radius | Correct capture or escape | Peak relative residual of the radial integral | Largest escape angle error for b > 1.001 b_c |
| --- | ---: | ---: | ---: |
| 42 M | 1,800 / 1,800 | 1.31 × 10⁻⁶ | 0.000227 rad |
| 100 M | 1,800 / 1,800 | 1.43 × 10⁻⁶ | 0.000233 rad |
| 2,525 M | 1,800 / 1,800 | 1.31 × 10⁻⁶ | 0.000316 rad |

These measurements cover the numerical ray equations. The disk emission, enhanced photon ring, scarf motion and cyclist orbits are artistic models. The angular comparison excludes the immediate neighbourhood of the critical value where escape angles are particularly sensitive.

## Repeat the checks

After the two builds above, use a Python environment with NumPy and Pillow. FFmpeg and FFprobe are required for the last two commands only.

```powershell
.\build.ps1 -Dev
.\build.ps1 -Verify
python tools\orbits.py
python tools\check.py
.\build\verify.exe bench 1920 1080 0 60 4920
python tools\render.py --verify --movie --out dist
python tools\check.py --movie
```

The movie render writes `dist/Pelican.mp4` and `dist/Pelican.wav`. To check a downloaded preview instead, put the full-resolution MP4 in `dist` and skip the render command.
