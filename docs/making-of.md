# How the pelican got home

[Project](../README.md) · [Prompt](../prompt.txt) · [Conversation in English](transcript.md) · [Test results](validation.md)

At 81 seconds the bicycle was still gold. One second later it would be red. The first capture tool silently mapped a request for 82 seconds to zero. A comparison of the two ends would have passed even with the wrong bicycle.

| Early render at 81 s | Final shader at 81 s |
| --- | --- |
| ![Gold bike and a misplaced sun just before the loop](images/loop-before.png) | ![Red frame, aligned ground and sun in the final shot](images/loop-final.png) |

That bug connects three parts of the project. The bicycle has its own moving parts, the shot has a camera, and the music is also the clock. All three have to agree about what the end of the film means.

## What was in the directory

Danmoreng supplied [one English text file](../prompt.txt) and asked Codex in German to build its Linux concept for Windows x64. The eleven pictures mentioned in the brief were absent. The drawing, landscapes and composition came from the text. All the images on this page are captures from the demo.

This account follows the build session. The left-hand frames survived in the working directory. The right-hand frames were rendered again from the packed shaders for this write-up. The project was put under version control **after** the demo was built. The first three commits preserve the [brief](https://github.com/Danmoreng/pelican-demo/commit/471718997b95c9a92e1c908d0e9a33b3b643f9eb), [implementation](https://github.com/Danmoreng/pelican-demo/commit/d7102adae90f8831607ceaf48aa6a6ae945577f7) and [tests](https://github.com/Danmoreng/pelican-demo/commit/325e4fa7da26c2103cf8e92297b170298c66e43f). Intermediate shader revisions existed only during development.

## 1. Get pixels out of Windows

The first target was a colour gradient in a file. [The Win32 host](../src/host.cpp#L39) creates a hidden drawable with a WGL context. A full-screen rectangle runs a fragment program, then the development build reads back the result. This made it possible to review the film without occupying the desktop or playing the score through the speakers.

The first driver identified itself as an AMD Radeon 610M. Exporting `NvOptimusEnablement` selected the RTX 5080 Laptop GPU on the development machine. The renderer reported OpenGL 4.6 and eight alpha bits. Those alpha bits turned out to be useful for drawing.

## 2. Make one bird survive ten styles

The eye and wing need separate ink outlines, but joining two white shapes to make the neck should leave no seam. [The rider pass](../shaders/rider.glsl#L6) stores a group number in the alpha channel of the nearest hit. [The drawing pass](../shaders/world.glsl#L3) samples around that pixel. A change of group draws a line. That let the same ellipsoids and tubes work as a flat cartoon and a shaded model.

The wheel rims use a torus distance field. Each spoke rotates around the axle. A shared [crank phase](../shaders/common.glsl#L41-L52) gives both legs their targets. In the rider loop, multiplying the pedal offset by −1 and +1 keeps the two feet half a revolution apart. The knees bend to meet those targets. The rear view at 34 seconds exposed errors that were hard to judge in profile.

The first wing had white patches. Its parts now start in the same shade of grey. The eye needed its own bright wireframe treatment. In the handheld section, the bird blended into the mountains until the outlines became thicker and the dithering quieter.

| Early coast at 25 s | Final coast at 25 s |
| --- | --- |
| ![Early coastal frame with pale wing and unlit headlamp](images/coast-before.png) | ![Feather scallops, lamp, chainring and contact shadows](images/coast-final.png) |

## 3. Fly through the road

A curved road carries the rider into the tunnel. The first sphere-inversion field packed so much detail into each pixel that the ride looked like television static. A second attempt still produced too many small spheres. The final [distance estimator](../shaders/flight.glsl#L5-L23) repeats six large spheres around a winding path, then folds smaller satellites into each local coordinate system. Four levels leave room for the surfaces and their highlights to move visibly. The ray marcher traces a second, reflected segment.

| Early transition at 30 s | Final transition at 30 s |
| --- | --- |
| ![Fine blue and orange speckle obscures the road](images/tunnel-first-pass.png) | ![Large metallic folds emerge around the bicycle](images/tunnel-final.png) |

For the terminal sequence, [the finishing pass](../shaders/finish.glsl#L7) measures brightness and neighbouring differences on a grid. Packed bit patterns give it strokes, diagonals and dense symbols. The direction of a brightness change can choose one slash over the other. The previous output frame gives the LCD and phosphor their persistence. Large time jumps discard that history, so a still taken by seeking can differ slightly from a frame reached in motion.

## 4. Turn a music buffer into a clock

A beat at 120 BPM lasts half a second. At 48 kHz it contains 24,000 stereo sample frames. That fits a **500 × 48** draw exactly. [The sound shader](../shaders/sound.glsl) synthesizes each stereo pair and packs its four little-endian bytes into RGBA8. The player reads the block into one of four WinMM buffers. Dithering is disabled so that the graphics driver preserves those bytes.

The recurring melody starts with FM plucks. Pulse waves, detuned voices, a faster arpeggio and chopped percussion carry it into the later scenes. The first complete mix peaked at +2.1 dBTP. Rebalancing the drums, delay taps and limiter brought the final WAV to −14.1 LUFS integrated and −2.6 dBTP.

The player adds unsigned deltas from the Windows audio counter to a 64-bit total. [A short MASM function](../src/clock.asm) takes the remainder modulo 3,936,000 **before** converting to seconds. The animation keeps the same timing precision on later loops.

## 5. Let the black hole bend the sky

The [horizon shader](../shaders/flight.glsl#L129) uses spherical symmetry. Each light ray stays in a plane, so the state only needs the inverse radius `u = 1/r`, its derivative and the angle in that plane. In units where G, c and M equal one, the equation is

```text
d²u/dφ² = 3u² − u
```

An early version used a leapfrog step. The final version advances the state with fourth-order Runge–Kutta, taking shorter angular steps near the unstable photon orbit at `r = 3`. Each crossing of the disk plane can contribute light. A ray that escapes samples the star field in the direction it actually reached. A ray that crosses the horizon stops. Foreground disk light can still appear in front of the shadow.

The disk has a procedural temperature profile and turbulent bands. It uses a frequency shift for gravitational redshift and Doppler asymmetry. The thin bright line also receives an artistic boost around the critical impact parameter `√27`. The cyclists follow designed curves. [The numerical test](../tools/orbits.py) checks light paths independently of the appearance of the disk.

## 6. Catch the gold bicycle

The animation had already reached the golden space material. On returning to the drawing, some colour and background calculations still saw the late global time. The fix gives the final drawing a local time that approaches zero from below. At 81 seconds the rider sees −1 second. At 82 it sees exactly zero.

The first capture tool used a modulo operation for every seek. Asking for 82 seconds just rendered zero again. [The revised tool](../src/host.cpp#L174-L187) preserves the exact endpoint and wraps only values outside the interval. That revealed a few remaining rounding differences. Once the final camera returned to the opening calculation, the separately rendered images matched byte for byte.

The 60 fps movie deliberately ends at frame 4,919, or 81 + 59/60 s. Frame 4,920 belongs to the next loop. Appending a duplicate opening frame would add a pause.

## 7. Spend the last bytes

| Development checkpoint | Measured size |
| --- | ---: |
| First complete music and picture, compressed GLSL only | 11,892 B |
| First complete player including that data | 18,432 B |
| Updated rider and light integration, complete player | 18,944 B |
| Frame history and extra celestial detail, complete player | 19,456 B |
| Release with the long-running sample clock and vsync request | **19,968 B** |

[The packer](../tools/pack.py) shortens shader names and strips comments and whitespace. It puts the shared preamble and four programs into one byte stream and compresses it with Windows LZMS. The player decompresses shader text into memory at startup. The remaining 512 bytes are exactly one file-alignment unit for this build.

## Revisit the shots

From the repository root on Windows with the [build prerequisites](../README.md#build-from-source) installed, these commands recreate the three right-hand images and the final zoom.

```powershell
.\build.ps1 -Verify
python tools\render.py --verify --width 960 --out checks 25 30 81
python tools\render.py --verify --out checks 0 78 78.8 79.6 81.99 82
```

[Read the conversation](transcript.md) · [Run the tests](validation.md)
