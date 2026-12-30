# What the finished program actually did

[Overview](../README.md) · [Measurements](../stats/README.md) · [Original model notes](../demo/README.md)

## Why the first working video was not enough

The first independent submission came in under budget and rendered an 82-second movie. In the [separate window test](../validation/window-solo.log) all 44 samples were blank. The virtual sound device received zero bytes. This caught a difference between the offline export and the window path. The [first review](../feedback-1.txt) included those observations and specific visual defects.

The second submission displayed the scene and played audio under normal conditions. When the test sink repeatedly accepted only part of a write, [1,077 of 2,400 stereo frames arrived](../validation/queue-reviewed.log). The [second review](../feedback-2.txt) asked for a focused audio fix. The [final test](../validation/queue-final.log) received all 2,400 frames in the right order for each of the tested patterns. The second and third submissions have identical preview checksums. The last fix changed live playback.

## What was measured independently

| Check | Result |
| --- | --- |
| [Rebuild from the archived sources](../validation/from-archive.log) | Byte-identical executable on the original test system |
| [Packed program in an empty work directory](../stats/native.json) | Native frame captures at 0 and 82 seconds have identical bytes |
| [Window test](../validation/loop-final.log) | 202 visible samples after 16 initial blank samples. The window accepted a close event |
| [Virtual audio sink](../stats/live-audio.json) | 9,737,606 individual samples over 101.43 seconds matched the repeated WAV exactly |
| [Irregular audio updates](../validation/audio-loop-final.log) | 3,576 updates, 7,968,000 matching samples and no clipping |
| [Both audio devices unavailable](../validation/muted-final.log) | The window still displayed changing images |
| [Compressed preview](../stats/preview-match.json) | Fifteen paired checks at 480 × 270. Lowest PSNR 32.17 dB |

The window and audio integration test used Xvfb, software OpenGL, a 480 × 270 window, a 0.2 internal scale and a virtual ALSA file sink. This exercised the window path of the packed executable. No physical monitor or speakers were involved. The graphics benchmarks below used the B70 separately. Audio synchronization in an MP4 player can also depend on how the player handles AAC priming and looping.

![The final camera move turns the dark center into the pelican's eye](loop.jpg)

## Full-sequence rendering

All 4,920 frames were read back as raw 1920 × 1080 RGB. The test discarded the output without encoding a video. Scene figures below are medians of 30-frame intervals. Full-run rates use the entire measured wall time.

| Internal render | Full run | Mean FPS | Coast FPS | Fractal FPS |
| --- | ---: | ---: | ---: | ---: |
| [960 × 540](../stats/fps-540p.json) | 38.30 s | 128.46 | 85.53 | 92.18 |
| [1920 × 1080](../stats/fps-1080p.json) | 95.36 s | 51.59 | 28.53 | 29.02 |

The cold start is measured separately. The executable took 86.55 seconds to make the first capture with an empty shader cache. The second took 0.41 seconds. For a fair reproduction, record shader compilation, steady-state rendering and video encoding as three different costs.

## Repeating the coding test

1. Give one local agent an empty working directory and the exact [English prompt](../prompt.txt). Do not provide example frames, prebuilt source or earlier attempts. Record the model revision, GPU, power settings, inference engine, tool access and available context.
2. Allow the agent to compile and inspect its own output. Preserve its first natural stop before adding feedback. The original limit was 150 minutes shared across the full session. Save the program and measure its byte size independently.
3. Check both playback paths. Start the packed program without the source tree, capture frames from a clean cache, exercise the window and compare live audio against a WAV export across the loop. A normal video render alone missed two independent defects here.
4. If feedback is allowed, record it verbatim. Save each repair as a separate outcome, including unsuccessful attempts. The original reviews describe concrete failures of this particular build. Reusing them verbatim for a different model could give it an unfair hint.
5. Report first-pass and assisted results separately. The native size target is 20,480 bytes. Also report extra dependencies, full-resolution render speed, total time, image reads, tool failures and the number of manual interventions.

The preview and diagnostic images are for inspecting an existing run. They are not inputs for a new blind attempt.
