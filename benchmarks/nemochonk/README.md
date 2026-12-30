# Pelican on one local GPU

**Could a local coding model fit an 82-second 3D demo and its music into 20 KiB?** Mistral 5 Nano, running as NemoChonk on a single Intel Arc Pro B70, built a **19,816-byte Linux executable**. The first attempt already fit. Testing the window and sound separately uncovered two bugs that the exported video could not show.

[English brief](prompt.txt) · [Conversation](docs/transcript.md) · [Pi trace](trace/index.html) · [Measurements](stats/README.md) · [Source](demo/src/main.cpp)

![The pelican moves from a pencil drawing to pixel art, a coastal road, a fractal tunnel and a black hole, then back to the drawing](docs/scenes.jpg)

The same pelican pedals through eleven scenes. At 22 seconds the camera moves onto the coast. At 30 seconds it follows the rider into the fractal tunnel. At 63 seconds a black hole bends the light around its disk. The dark center becomes the pupil in the original drawing.

The executable generates the artwork and stereo music without downloading or loading media files. The [fragment shader](demo/src/shader.glsl) builds the rider, wheels and environments from mathematical shapes and integrates light paths in a simplified Schwarzschild model. The [C++ host](demo/src/main.cpp) generates 41 bars at 120 beats per minute. The [loader](demo/src/stub.S) unpacks the compressed program.

## A benchmark for local coding agents

The agent started in an empty Linux workspace with no Internet connection, reference pictures or previous implementations. The [brief](prompt.txt) follows the [original Pelican project](https://github.com/Danmoreng/pelican-demo). Two lines explicitly replace the reference screenshots with written scene descriptions. The target here is native Linux x86-64. The agent could compile, run its code and inspect its own frames.

One Pi Coding Agent session produced all three submissions. The model wrote the code, visuals and music. The benchmark operator saved each submission, tested it independently and sent the two linked review messages. The viewer, charts and independent testing are separate from the model's work.

| Submission | Active time | Program | What the independent test found |
| --- | ---: | ---: | --- |
| First attempt | 57m 51s | 20,264 B | MP4 worked. The test window stayed black and the audio sink was empty. |
| [Window and visuals](feedback-1.txt) | 19m 33s | 19,680 B | The window worked. Repeated short audio writes delivered only 1,077 of 2,400 stereo frames. |
| [Audio repair](feedback-2.txt) | 6m 37s | **19,816 B** | The same test delivered all 2,400 frames. A separate 101-second run matched every expected sample. |

Score the **first attempt** for an unassisted benchmark. Score the final version separately for the ability to respond to failures. A small binary and a working MP4 do not on their own establish interactive playback. The final file has 664 bytes to spare, but its loader requires the system library `liblzma.so.5` in addition to the usual runtime, graphics and sound libraries. This is a caveat under a strict interpretation of the dependency rule.

### Inference run

| Measure | Observed value |
| --- | ---: |
| Active time in Pi | 84m 01s |
| Elapsed time across both pauses | 85m 53s |
| Model requests | 327, including 2 for automatic compaction |
| Generated tokens | 291,210 |
| Weighted decode speed | 104.27 tokens/s |
| MTP draft acceptance | 71.91% |
| Tool calls | 333, including 18 failed attempts |
| Generated images read back by the model | 46 |
| Peak prompt size | 330,718 tokens |

The local model ID was `NemoChonk-Nano-95B-A7B-EXL3`. The checkpoint was the 3.12 bpw preview. Pi 1.5.0 used maximum reasoning effort, seed 142, temperature 1, top-p 1, top-k 0 and min-p 0.005. The session ran on a local [xe-serve v0.20.1](https://github.com/SergiioB/xe-serve/releases/tag/v0.20.1) build with [two-slot optimizations](https://github.com/SergiioB/xe-serve/pull/544), selected [tool handling changes](https://github.com/SergiioB/xe-serve/pull/527) and a local guard for requests without tools. Inference and rendering shared the B70. Read the [measurement notes](stats/README.md) for the calculation and limits of each number.

## Inspect the session

Download the folder and open [trace/index.html](trace/index.html) locally. The viewer works offline. Select a request on the context chart or find a tool call, frame, failed command or review message. The two compaction requests map to one Pi record. The [English transcript](docs/transcript.md) is readable directly on GitHub.

[Per-request data](stats/requests.csv) · [All tools](stats/tools.csv) · [Frame index](stats/frames.csv) · [Machine-readable summary](stats/summary.json) · [Validation](docs/validation.md)

The source edition stores all 666 [Pi records](trace/records.jsonl) with the 46 original [PNG files](trace/images/) separated to keep each file small. Each marker in an image block points to the exact bytes for that record. Use the export command below to embed them again before using the file as a Pi session. The executable, preview and full build tree belong in the separate release archive.

Verify the archive with Python 3.10 or later. Run the second command to write a self-contained Pi v3 JSONL file with all 46 PNGs embedded. Choose a new output path.

```sh
python3 verify.py
python3 verify.py --export pelican-pi.jsonl
```

All original English prompts, recorded model fields, tool calls, results and the compaction entry are included. The public copy masks an OS account name and the host's shutdown schedule. [Provenance](trace/provenance.json) distinguishes original and public file hashes. The proxy logged all request timings and the first request body. It did not retain every HTTP body or individual stream chunk.

## Build and play on Linux x86-64

Use a C++17 toolchain with GNU binutils, Python 3, glslangValidator, XZ and the development libraries for X11, EGL, OpenGL, ALSA and liblzma. For interactive playback use an X11 or XWayland session and an OpenGL 4.6 driver. The byte size can vary by compiler and linker. The original build used GCC 16.2.1, GNU binutils 2.47 and XZ 5.8.4.

```sh
cd demo
sh build.sh
wc -c pelican
./pelican
```

The first shader compilation took about 87 seconds with an empty cache on the test machine. The opening frame anchors playback. Close the window to stop the loop. The interactive program uses a 1920 × 1080 window and a 960 × 540 internal render by default. The separate preview was rendered at full internal resolution, 60 FPS and stereo 48 kHz. A continuous full-resolution 60 FPS was not sustained in the independent test.

To render a frame, a WAV or the whole MP4 from the same directory, use

```sh
EGL_PLATFORM=surfaceless ./pelican --size 1920 1080 --capture 34 flight.bmp
EGL_PLATFORM=surfaceless ./pelican --audio score.wav
bash render_preview.sh
```

The video export also needs FFmpeg with libx264 and FFprobe. It writes `preview.mp4` by default. [The model's original delivery notes](demo/README.md) describe the program's own controls and tests. The published benchmark materials are separate from the 20 KiB size budget.
