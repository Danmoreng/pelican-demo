# PELICAN / INFINITE GRAPHICS

An original, procedural 82-second Linux x86-64 audiovisual demoscene. The hero is a white pelican riding a bicycle through vector drawing, handheld pixels, 16-bit color, synthwire, coastal 3D, fractal flight, ASCII, cosmos, gravitational capture, a Schwarzschild black hole, and an eye-to-drawing loop.

## Deliverables

- `pelican` — final compressed, self-extracting Linux executable.
- `preview.mp4` — 82.000 s, 1920x1080, 60 FPS, H.264 High/yuv420p, 48 kHz stereo AAC.
- `src/main.cpp` — readable native EGL/X11/ALSA driver, capture/raw modes, and score.
- `src/shader.glsl` — readable procedural renderer and Schwarzschild integrator.
- `src/post.glsl` — HDR bloom, motion blur, and highlight response.
- `src/stub.S` — readable x86-64 self-extracting assembly stub.
- `build.sh` — reproducible shader validation, compilation, XZ packing, and size report.
- `render_preview.sh` — streamed full-HD preview build.
- `captures/timeline/` — encoded-MP4 timeline inspections and contact sheet.
- `captures/qa/live_window.png` — actual X11 root-window capture from the interactive QA run.
- `build/benchmark.log` — final raw-render performance measurements.
- `build/score.wav` — lossless 48 kHz stereo loop reference.
- `build/audio_state_test.log`, `build/audio_level_verify.log`, `build/interactive_qa_final.log` — final audio reliability measurements.

No images, textures, fonts, meshes, audio samples, videos, downloaded assets, or external services are used. Glyphs and the block typography are mathematical line patterns.

## Build and run

```sh
./build.sh
./render_preview.sh
```

Build requirements are the local C++/binutils toolchain, Python 3, `glslangValidator`, XZ, and FFmpeg. The packed program needs standard system libc, liblzma, EGL/OpenGL, X11, ALSA, and their standard runtime dependencies (including libstdc++ and libm); it does not need the build directory or any asset files at runtime.

Default playback opens a 1920x1080 X11 window and renders internally at 960x540 before upscaling. ALSA `default` is tried, with the null device as a headless fallback. Use `--size` and `--scale` to choose another internal target.

### Development / seeking / capture

```sh
# Arbitrary timeline seek and lossless BMP capture
EGL_PLATFORM=surfaceless ./pelican --size 1920 1080 --capture 34 frame34.bmp

# Lossless procedural soundtrack
./pelican --audio score.wav

# Raw RGB24 frames, with arbitrary start/end; pipe directly to FFmpeg
EGL_PLATFORM=surfaceless ./pelican --raw 1920 1080 60 30 39 | \
  ffmpeg -f rawvideo -pix_fmt rgb24 -s:v 1920x1080 -r 60 -i pipe:0 \
  -c:v libx264 -pix_fmt yuv420p /tmp/fractal.mp4
```

`--raw W H FPS START END` writes exactly `(END-START)*FPS` top-down RGB24 frames to stdout. Diagnostics go to stderr. `--capture` accepts any timeline time, including times beyond the loop boundary; the driver wraps time before uploading it to both shader passes.

## Measured size and compression

| Measurement | Bytes |
|---|---:|
| Uncompressed development executable | 59,208 |
| XZ payload | 18,488 |
| **Final `pelican`** | **19,816** |
| Hard limit | 20,480 |
| Remaining margin | 664 |

XZ payload compression is **31.23%** of the uncompressed executable; the packed executable is **33.47%** of that size. The self-extractor adds 1,328 bytes around the XZ payload. The stub uses `mmap`, `memfd_create`, `write`, and `execveat(AT_EMPTY_PATH)` to decode and execute the embedded payload in memory. ELF section metadata is removed after linking; program headers and dynamic loading information are retained. The packed executable was tested from an empty directory containing only the executable. A repeated `./build.sh` produced the same SHA-256 (`1532b6ac0e6b65a937ee8a421d8e43caea60a8a774d624a704147da85839dba4`).

## Rendering and score

- One global 82-second timeline drives all scenes and the persistent rig. Pedal phase, opposing pedal positions, wheel spokes, body bob, neck compensation, wing articulation, and scarf motion are shared between representations.
- The hero and coastal/fractal environments use procedural SDFs, capsules, ellipsoids, tori, domain repetition, recursive spherical shells, noise, and analytic materials. The black-hole section does **not** use a screen-space swirl.
- For Schwarzschild spacetime with `M=1` and `r_s=2`, each ray is reduced to its orbital plane. The shader numerically integrates `u'' + u = 3u^2`, where `u=1/r`, using adaptive-step RK4. Disk-plane intersections accumulate turbulent emission with Doppler beaming and gravitational redshift. The critical impact parameter `3*sqrt(3)*M` supplies the dark shadow and thin photon ring; escaped rays sample a distorted procedural universe.
- The score is original synthesis at 120 BPM in 4/4: exactly 41 two-second bars. Note events, envelopes, drums, pads, and multi-tap delay/reverb wrap modulo 82 seconds. The WAV contains exactly 3,936,000 stereo frames at 48 kHz. Offline WAV export and interactive playback both call the same `streamChunk` synthesis routine. A one-loop mathematical warm-up initializes the circular delay history. Live gain is measured on a copy of that history over a full loop and matches the export's 0.82 peak normalization; exported PCM is unchanged and live playback is sample-identical without clipping. Pending stereo frames remain queued across short writes and EAGAINs, generation stops while unwritten data remains, and catch-up resumes when the sink unblocks.
- Interactive presentation uses `eglSwapBuffers` on the X11 window, a WM_DELETE_WINDOW close path, swap-interval/frame pacing, and a clock start only after the opening frame has been presented. This prevents the initial Mesa compilation stall from skipping the opening. Unsupported format/device initialization and repeated normal closes are handled without stopping visuals. The final ALSA file-plugin/null-slave test produced visible root-window pixels and an exact prefix match to the exported WAV.
- The final 0/82-second visual captures were compared pixel by pixel: **0 differing pixels, maximum channel difference 0** after driver time normalization.
- QA repairs in the shared rig and environments: tires meet the grass, legs are painted in front of the belly, rolling spokes follow the leftward ground scroll, palms have curved trunks and drooping fronds, and the fence is behind the rider. ASCII uses a dark background with rider-region emphasis. The last two seconds use a magnified eye-centered pull-back with an expanding aperture, rather than growing a miniature whole bicycle beneath the pupil.

## Performance measurements

These are raw-render/readback benchmarks with stdout discarded, not vsync-limited window benchmarks. Each row times 120 frames (a two-second segment) and includes process self-extraction and initial Mesa setup, so short-run numbers are conservative and can vary with the shared GPU. The full command and results are retained in `build/benchmark.log` (the command shape is `./pelican --raw 1920 1080 60 [--scale .5] --start A --end B >/dev/null`). The renderer and export path were unchanged by the audio reliability fix.

| Scene / segment | 1920x1080 internal | 960x540 internal |
|---|---:|---:|
| Opening, 0–2 s | 133.82 FPS | 146.92 FPS |
| Coastal 3D, 25–27 s | 26.15 FPS | 67.03 FPS |
| Fractal flight, 34–36 s | 26.43 FPS | 65.45 FPS |
| Cosmos, 58–60 s | 105.00 FPS | 127.09 FPS |
| Black hole, 66–68 s | 123.35 FPS | 138.71 FPS |
| Eye reveal, 80–82 s | 128.64 FPS | 143.22 FPS |

The default half-resolution path is intended for 60 FPS interactive playback; the tested coastal and fractal segments exceed 60 FPS at 960x540 in this raw benchmark. Heavy scenes remain below 60 FPS at full 1920x1080 internal resolution on this machine. The MP4 was rendered offline at full 1920x1080 internal resolution and 60 FPS, so its existence is not a claim of real-time full-resolution 60 FPS rendering.

## Verification

```sh
ffprobe -v error -count_frames \
  -show_entries stream=codec_type,nb_read_frames,duration,width,height,r_frame_rate,sample_rate,channels \
  -of default=noprint_wrappers=1 preview.mp4
```

Verified with `ffprobe -count_frames` and a complete `ffmpeg -v error -i preview.mp4 -f null -` decode: **4,920 video frames**, 82.000-second video and audio streams, both starting at 0, 1920x1080 at 60/1 FPS, H.264 High/yuv420p, and 48 kHz stereo AAC. `preview.mp4` is **142,104,091 bytes**. The encoded timeline contact sheet is `captures/timeline/contact.png`; frames at 1, 9, 25, 42, 50, 66, 78, 80, 80.5, 81, 81.5, and 81.983 seconds were inspected. The final packed executable was also run from an empty directory for BMP and WAV export, and a six-frame raw export had the expected 259,200 bytes. A newly exported WAV was byte-identical to `build/score.wav`, the input used for this movie, so `preview.mp4` was intentionally not regenerated.

The decoded AAC track contains 3,936,000 frames, non-silent samples, and 0.99658 correlation with the lossless score; codec loss and priming/padding are expected.

Interactive QA on the isolated `DISPLAY=:88` used a 480x270 window and an ALSA file plugin backed only by a null slave. The final packed-program run exited through WM_DELETE_WINDOW with status 0, produced 421,603 stereo PCM frames (8.7834 seconds), and matched all 843,206 prefix samples of the shared WAV exactly (correlation 1.0, no clipping). `build/interactive_qa_final.log` records the measurements; `captures/qa/live_window.png` is the actual cropped root-window capture, not a `--capture` image.

### Audio reliability checks

A wrapped-ALSA unit harness exercised the actual `Audio::pump` state machine with forced short writes and EAGAINs. Each case produced **2,400 frames in exact order** after the sink unblocked: first allowance 277 frames, initial capacity zero, first allowance 800 frames, and alternating 100/37/511/800-frame writes with blocked updates. Repeated close and unsupported format/device tests also passed (`build/audio_state_test.log`).

A full 82-second live render matched the lossless WAV in **7,872,000 of 7,872,000 samples**, with maximum difference 0, peak 26,868, and zero clipped samples (`build/audio_level_verify.log`).

## Honest limitations

- Bloom and motion blur are restrained multi-tap post effects. Soft shadows use short SDF shadow rays; depth of field is approximated rather than solved with a full depth buffer.
- Companion riders use the shared lightweight 2D rig for cosmic parallax and orbital trails; the hero is the fully raymarched 3D rig.
- The black-hole emission model is optically thin and uses at most 240 RK4 steps per ray. Higher-order disk images and radiative transfer are approximations, not a full general-relativistic radiation solver.
- The synthesis buffer and WAV are sample-periodic. AAC/MP4 players can add codec priming or padding; use `build/score.wav` for sample-exact external looping. Interactive streaming uses the same periodic event schedule and delay history.
- Interactive resolution is adaptive by configuration (`--scale`), not a frame-time feedback controller. Full-resolution heavy scenes are below 60 FPS on the supplied GPU; the half-resolution path is the intended playback mode. The wall-clock audio pump bounds catch-up after severe stalls and resynchronizes rather than writing an unbounded backlog; normal variable display rates share the same show clock. Initial Mesa compilation can delay the first visible opening frame, but the show clock starts only after that frame is presented.
