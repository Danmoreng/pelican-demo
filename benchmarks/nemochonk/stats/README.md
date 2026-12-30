# How to read the measurements

The three phases are one Pi session in chronological order. The first ends at the first natural stop. Two new English messages supply concrete test failures and the model resumes the same session twice. The original task has no input images. The 46 images in the session are outputs the model produced and inspected with the read tool.

| File | Contents |
| --- | --- |
| [summary.json](summary.json) | Hardware, software, sampling, token totals, byte budgets and the SHA-256 values of all three submissions |
| [stages.csv](stages.csv) | One row per submission, including the independent attempt and both repairs |
| [requests.csv](requests.csv) | One row per model request, ordered from 1 to 327 |
| [tools.csv](tools.csv) | All 333 tool calls with result records, filenames, durations and error flags |
| [frames.csv](frames.csv) | Dimensions, work paths, record numbers and SHA-256 for each PNG the model saw |
| [checkpoints.csv](checkpoints.csv) | Eight timed snapshots of the program size. Intermediate snapshots are observations, not final submissions |
| [timing.json](timing.json) | Original stage-level analysis from the local run |
| [native.json](native.json) | Checksums and times for individual frames from the packaged binary |
| [fps-540p.json](fps-540p.json) and [fps-1080p.json](fps-1080p.json) | Full-sequence, uncapped GPU render measurements |
| [preview-match.json](preview-match.json) | Fifteen paired native and MP4 frame checks, plus audio correlation |
| [live-audio.json](live-audio.json) | Virtual ALSA sample comparison across a full loop and beyond |

## Reproduce the accounting

The session record number is the one-based JSONL line number. The tool table links calls and results by their Pi IDs. The request table follows the observed order on the single local inference connection. Output counts match the Pi usage records for all 325 assistant turns. Requests 243 and 244 belong to the same automatic compaction event, record 501. Their combined output is 9,350 tokens. The remaining 281,860 tokens came from ordinary assistant turns. Reasoning tokens form a subset of generated tokens.

- **Decode speed** is the sum of output tokens minus one first token per request, divided by the sum of server decode milliseconds and multiplied by 1,000. It measures generation after the first token. The result excludes prompt processing, tool execution, waits and review pauses.
- **Active time** adds the three Pi run durations. It includes local compilation, rendering and tool use. The elapsed time spans the three runs and both pauses between them. The 150-minute budget was shared across the full session. Timestamps retain their UTC offsets. Use the measured durations for subsecond timing.
- **First byte** is the interval until the proxy first observed a response byte. It can include stream metadata. It is not necessarily the first visible answer token.
- **MTP acceptance** divides the total accepted draft tokens by the total proposed. There were 141,960 accepted out of 197,414 proposed. The percentage is not a speedup.
- **Cached input** counts reused tokens on each request. Earlier history is counted again every time it is read. The run did not contain 52 million unique context tokens.
- **Context size** peaked at 330,718 input tokens, or 330,964 including that response. At compaction Pi itself recorded an estimate of 331,023 tokens. The last HTTP total before compaction was 330,964. The next normal request started at 42,118. These numbers come from different counters.
- **Errors** count tool results that Pi marked as failed. There were 13 shell failures and 5 edit failures. All 327 HTTP requests succeeded. A successful request alone does not establish that the generated program worked.

## Hardware and rendering

The run used one Intel Arc Pro B70 with a 180 W limit and one Pi client. The server provided two 409,600-token slots, native MTP K2, a 768 MiB prefix cache budget per slot and a 6-bit Pixtral vision encoder. The provider string in the log is the local profile label. The serving binary was a local xe-serve v0.20.1 build with selected patches. The model and the renderer shared the GPU during development.

The independent performance check rendered all 4,920 frames at each scale, with a 1920 × 1080 output and a readback for each frame. It included neither monitor refresh nor video encoding. The internal resolution was 960 × 540 at the default scale and 1920 × 1080 at full scale. The mean rates were 128.46 and 51.59 FPS. The slowest measured 30-frame intervals averaged 63.61 and 19.73 FPS. These are throughput results, not a guarantee of individual frame times.

The first independent full-size capture with an empty shader cache took 86.55 seconds. The following capture took about 0.41 seconds. For immediate playback use the rendered MP4. The preview has 4,920 frames and stereo AAC at 48 kHz. Resized native and compressed samples had a worst mean absolute RGB error of 3.497 on a 0–255 scale. The audio correlations compare the decoded AAC to the WAV channels. The separate exact sample count concerns the uncompressed virtual audio sink.

One model run on one system is a case study. Comparing the assisted final build with another model's first submission would mix different levels of feedback.

