# The Pelican benchmark

[Compare the demos](https://danmoreng.github.io/pelican-demo/benchmarks/) · [Results as JSON](runs.json) · [Astra build journal](../docs/making-of.md) · [NemoChonk report](nemochonk/README.md) · [Home](../README.md)

The task is to write one native program that generates an 82-second animation and stereo score in **20,480 bytes**. The bird should stay recognizable as the graphics change. The last shot should flow back into the opening drawing. Test the program, the movie export and the quality of the loop separately.

## What the two runs share

Both agents worked from an English text brief with no reference pictures. Neither received the other implementation. The brief asks for 1920 × 1080 at 60 fps, allows adaptive internal resolution and forbids external media. The soundtrack runs for 41 bars at 120 BPM. The 20 KiB limit applies to the complete native file. Screenshots, source, build tools and preview movies are outside that budget.

**Astra (OpenAI Codex)** names this repository’s reference run. The preserved conversation identifies Codex without a specific model snapshot. The user asked for Windows x64, overriding the Linux target in the [original brief](../prompt.txt). The eleven pictures mentioned there were missing. The [English translation](../docs/transcript.md) covers the visible conversation. The later [WebGL build](../docs/web.md) uses the same shaders and is a separate port.

**Mistral 5 Nano / NemoChonk 95B A7B EXL3** ran in Pi 1.5.0 on one Intel Arc Pro B70. The [Linux brief](nemochonk/prompt.txt) changes only [line 3](nemochonk/prompt.txt#L3) and [line 242](nemochonk/prompt.txt#L242) after line-ending normalization. They direct the agent to use the written descriptions in place of the missing images. The 46 images in the session are frames the agent generated and read back. The workspace started empty with network access disabled.

## What the evidence supports

| Question | Astra · reference release | NemoChonk · final submission |
| --- | --- | --- |
| What shipped? | [19,968-byte Windows EXE](https://github.com/Danmoreng/pelican-demo/releases/tag/v1.0.0), 512 bytes spare | [19,816-byte Linux ELF](https://github.com/Danmoreng/pelican-demo/releases/tag/benchmark-nemochonk-v1), 664 bytes spare |
| Which system services does it use? | Win32, OpenGL 4.3, WinMM and Windows Cabinet for LZMS | X11, EGL, OpenGL 4.6, ALSA and `liblzma.so.5` for XZ |
| Does the picture loop? | The verification render at 82 seconds matched time zero before wrapping. | The packed program’s [endpoint captures](nemochonk/stats/native.json) have identical digests. |
| What played live? | The [Windows checks](../docs/validation.md) used offscreen output. [Browser playback](../docs/web.md#measurements) was tested separately. | After two reviews, an Xvfb window showed motion and a virtual ALSA device matched [9,737,606 samples](nemochonk/stats/live-audio.json). |
| How was speed measured? | 4,920 frames at 1080p on an RTX 5080 Laptop GPU. [Mean 1.40 ms per frame](../docs/measurements/gpu-1080p.txt) with `glFinish`. | 4,920 frames on the B70, including full RGB readback. [51.59 fps](nemochonk/stats/fps-1080p.json) at full HD and [128.46 fps](nemochonk/stats/fps-540p.json) at the default 960 × 540 internal size. |
| Which run data survived? | Translated dialogue, code, images, checks and release artifacts. First-stop size, inference timings and token totals are unavailable. | [666 Pi records](https://danmoreng.github.io/pelican-demo/benchmarks/trace/), [327 requests](nemochonk/stats/requests.csv), [333 tool calls](nemochonk/stats/tools.csv), all three submissions’ measurements and the final source. |

The Linux file uses an extra decompression library. A strict reading of the dependency rule should flag that separately from file size. The B70 took 86.55 seconds to make its first cold-cache capture. Movie frame rates describe the exports. The rendering tests ran on different GPUs and include different work, so neither the 152-byte difference nor the timing results establish a model ranking.

## First submission and feedback

The first NemoChonk submission counts as the unassisted result. Both fixes used the same conversation and the remaining time. The 150-minute limit covered all three stages. Active time was 84m 01s, including tools. The elapsed time including pauses was 85m 53s.

| Stage | Active | Requests | Output tokens | Native bytes | Independent observation |
| --- | ---: | ---: | ---: | ---: | --- |
| [First attempt](https://danmoreng.github.io/pelican-demo/benchmarks/trace/#record-5) | 57m 51s | 208 | 193,059 | 20,264 | The MP4 worked. [44 window samples were black](nemochonk/validation/window-solo.log) and the audio sink was empty. |
| [Review 1](https://danmoreng.github.io/pelican-demo/benchmarks/trace/#record-430) | 19m 33s | 91 | 67,191 | 19,680 | The window worked. Only [1,077 of 2,400 audio frames](nemochonk/validation/queue-reviewed.log) arrived under repeated short writes. |
| [Review 2](https://danmoreng.github.io/pelican-demo/benchmarks/trace/#record-611) | 6m 37s | 28 | 30,960 | 19,816 | [All 2,400 frames arrived](nemochonk/validation/queue-final.log). The movie hash stayed the same. |

The [two compaction requests](https://danmoreng.github.io/pelican-demo/benchmarks/trace/#record-501) account for 9,350 of the 291,210 generated tokens. Model output, external test results and subsequent reviews are distinguishable in the [transcript](nemochonk/docs/transcript.md), [statistics](nemochonk/stats/README.md) and [validation report](nemochonk/docs/validation.md). The public copy masks an account name and a workstation schedule. See [provenance](nemochonk/trace/provenance.json).

## Compare the pictures

Select a pair to open the two final renders at that timestamp. The 14 marked moments use stills extracted at identical presentation times. Press play to start both compact 768 × 432, 30 fps previews. Select either soundtrack to hear the corresponding release audio. The comparison starts muted. Only [the original Astra player](https://danmoreng.github.io/pelican-demo/) renders WebGL in real time.

| Astra (OpenAI Codex) | Mistral 5 Nano / NemoChonk |
| --- | --- |
| [![25 s · Pelican on a bicycle beside the coast](../docs/benchmarks/media/astra/25.webp)](https://danmoreng.github.io/pelican-demo/benchmarks/#t=25) | [![25 s · Rider between two palm trees by the sea](../docs/benchmarks/media/nemochonk/25.webp)](https://danmoreng.github.io/pelican-demo/benchmarks/#t=25) |
| [![34 s · Fractal tunnel and flying rider](../docs/benchmarks/media/astra/34.webp)](https://danmoreng.github.io/pelican-demo/benchmarks/#t=34) | [![34 s · Red and blue fractal rings](../docs/benchmarks/media/nemochonk/34.webp)](https://danmoreng.github.io/pelican-demo/benchmarks/#t=34) |
| [![66 s · Black hole and luminous disk](../docs/benchmarks/media/astra/66.webp)](https://danmoreng.github.io/pelican-demo/benchmarks/#t=66) | [![66 s · A bright disk around the black hole](../docs/benchmarks/media/nemochonk/66.webp)](https://danmoreng.github.io/pelican-demo/benchmarks/#t=66) |

## Repeating the benchmark

1. Give the next agent only the [text-only Linux prompt](nemochonk/prompt.txt) in a clean workspace. Keep reference pictures, earlier implementations, this report and feedback out of the input. Record the platform, agent, model ID, inference settings, hardware, available tools and network access. Report any deviations.
2. Allow 150 minutes shared across the run and any repairs for a repeat of the local test. Allow compilation, execution and inspection of self-generated images. Save and hash the first submission as soon as the agent stops. Record missing deliverables and failed tests.
3. Measure the executable on disk. List runtime dependencies and test from an empty directory. Check cold start, window motion, exit, muted playback, partial audio writes, the loop seam and a complete render. Record output and internal resolution separately. Measure a full loop on named hardware and specify whether readback, vertical sync and encoding are included.
4. Save any feedback verbatim. Give at most two reviews based on observed failures for a comparable assisted run. Keep the unassisted result visible. Preserve the final artifacts and test logs. Record missing measures as `null`.
5. Put each new entry in `benchmarks/<run-id>/` and add its data to [runs.json](runs.json). Link the prompt, source, build instructions, stages and evidence. Review the public copy for identifying details and credentials. Put large movies and executables in a release. Keep private logs out of the repository.

## Verify and rebuild

From the repository root, use Python 3.10+ to verify the run index and the public session. The last command writes a new 43,609,933-byte Pi v3 file with the PNGs embedded.

```sh
python3 benchmarks/check.py
python3 benchmarks/nemochonk/verify.py
python3 benchmarks/nemochonk/verify.py --export benchmarks/nemochonk/pelican-pi.jsonl
```

The [NemoChonk downloads](https://github.com/Danmoreng/pelican-demo/releases/tag/benchmark-nemochonk-v1) include the offline viewer, a smaller trace-only option and the full Linux release. The GitHub package contains exactly the 95 archived files in `benchmarks/nemochonk/`. The [Linux instructions](nemochonk/README.md#build-and-play-on-linux-x86-64) use GCC 16.2.1, GNU binutils 2.47 and XZ 5.8.4. A separate clean build on the B70 from the public source ZIP reproduced SHA-256 `1532b6ac0e6b65a937ee8a421d8e43caea60a8a774d624a704147da85839dba4`.

The comparison and trace are static pages under `docs/benchmarks/`. To rebuild with Node.js 22+ and FFmpeg with libx264 and libwebp, download the original [Astra](https://github.com/Danmoreng/pelican-demo/releases/download/v1.0.0/Pelican.mp4) and [NemoChonk](https://github.com/Danmoreng/pelican-demo/releases/download/benchmark-nemochonk-v1/Pelican-NemoChonk.mp4) videos to `dist/`. The browser test uses Chrome or the executable selected by `CHROME`.

```sh
node benchmarks/media.mjs dist/Pelican.mp4 dist/Pelican-NemoChonk.mp4
node benchmarks/viewer.mjs
npm --prefix web ci --ignore-scripts
node benchmarks/test.mjs --full
```

The [media script](media.mjs) verifies both inputs, takes every second frame and copies both original AAC streams without re-encoding them. The [viewer script](viewer.mjs) checks the embedded session against the archived JSONL and links the PNGs to the pinned source commit. The [test](test.mjs) checks the player and trace at five viewport widths. Add `--live` to run it against GitHub Pages.
