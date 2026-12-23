# The build conversation

[Original prompt](../prompt.txt) · [Illustrated build journal](making-of.md) · [Project](../README.md)

The conversation took place in German. This English translation follows the visible messages from the initial request through delivery. Section headings are editorial. Local file links now point to the published files. Sizes and timings in the progress updates describe intermediate builds. See the [release measurements](validation.md) for final values.

The [build journal](making-of.md) pairs the implementation steps with source files, commands and before-and-after frames. The transcript omits terminal output and the subsequent discussion about publishing the repository. [The later WebGL request](#the-webgl-follow-up) appears as a separate excerpt.

## The Windows request

**Danmoreng**

Please read the prompt in the text file here. I’d like you to build this demo executable for Windows. The prompt describes it for Linux, but we’re on Windows, so please build it for Windows.

**Codex**

I’ll read the text file first and check which build tools are available. Then I’ll implement the demo for Windows and test the resulting EXE.

**Codex**

The brief calls for 82 seconds, ten scenes, synthesized music and a 20,480-byte limit. The directory contains only `prompt.txt`. The eleven reference images mentioned there are missing, so I’ll work from the scene descriptions. For testing, I’ll use a console build that renders directly to files and leaves your desktop alone.

**Codex**

I’ll build the demo with Win32, OpenGL and Windows audio. A shared 3D model will keep the pelican, pedals and wheels in sync across the changes in style. For the black hole, I’ll include the numerical light-ray calculation from the brief.

**Codex**

The first test used the integrated AMD graphics. With a hint in the EXE, Windows now selects the RTX 5080 on this machine. The hidden test run confirms OpenGL 4.6 and the alpha channel I need for the character.

## Getting the pelican moving

**Codex**

The model now has a shared pedal drive for the feet and wheels, wings that unfold and a moving scarf. Next I’ll inspect stills to see whether the outlines, joints and bicycle parts look right from different camera angles.

**Codex**

The first frames showed white patches on the grey wing, and the eye disappeared into the neon grid. I’ve fixed both. The rear view now also shows how the feet stay on opposite pedals as the pelican cycles.

**Codex**

The first five eras now render, from the white page to the coastal road. In the handheld scene the pelican was hard to pick out against the mountains. A darker outline and less dithering give it a much clearer silhouette. Next I’ll build the transition to the fractal flight.

**Codex**

The first fractal version shimmered too much. I switched to recursively arranged spheres and retuned the reflections. The ASCII scene now computes its characters from the brightness and edge direction of the live image.

**Codex**

The black hole now renders with numerically integrated light paths. The test frames show the bright ring and the curved images of the disk. I found a bug on the way back into the eye. The bike stayed gold until just before the loop. I’ll fix the timing and then check the transition frame by frame.

## Fitting the score and closing the loop

**Codex**

All ten scenes and the first complete version of the music are in. The compressed shaders, including the synthesizer, take 11,892 bytes. Now I’ll check the entire running time, the audio and the size of the Windows executable.

**Codex**

The EXE currently takes 18,432 bytes. That leaves 2,048 bytes. All 4,920 frames ran through the 1080p test. The most demanding second averaged 3.33 ms per frame, excluding display. Some audio peaks are still too high. I’ll adjust the mix and make the sections of the score more distinct.

**Codex**

The compressed `Pelican.exe` completed its own test of 164 music blocks and the corresponding frames without errors. The window stayed hidden and audio output was off. The revised mix measures −14.1 LUFS and −2.6 dBTP. Now I’ll concentrate on transitions and the loop seam.

**Codex**

I also rendered second 82 with the automatic jump back to zero disabled. The comparison showed tiny rounding differences on a few outlines. I’ll use the same camera calculation at both ends and check again at Full HD.

**Codex**

The beginning and end now match pixel for pixel at Full HD. I evaluated second 82 directly and compared all 6,220,800 RGB values. Next I’ll test the light paths near the boundary between captured and escaping rays.

**Codex**

The physics test checked 5,400 rays from three observer positions. The capture or escape result agreed with the analytical threshold for every ray. The EXE is at 18,944 bytes. I’ll use the remaining space for real persistence across frames and a final pass on the space scene.

**Codex**

The compressed shaders produce the same pixels as the readable source files in the fractal, ASCII and space frames I compared. I’ll handle the Windows audio counter for long playback sessions, then render the preview from the compressed version.

## Packaging and verification

**Codex**

The new [Pelican-20K.exe](https://github.com/Danmoreng/pelican-demo/releases/download/v1.0.0/Pelican-20K.exe) has been built and passed its internal test. Two consecutive builds were byte-identical. The file is 19,968 bytes. The preview is encoding at 1080p and 60 frames per second.

**Codex**

The MP4 is ready. FFprobe reports that the video and audio both start at zero and run for exactly 82 seconds. I’ll decode the entire preview and compare it with the direct renders and uncompressed audio.

**Codex**

All 4,920 video frames decoded without errors. At 25 points in time, the direct renders from the development and release versions matched byte for byte. All 3,936,000 stereo samples matched too. I’ll package the source, build script and checks, then test a build from the extracted archive.

**Codex**

Building the extracted source archive in a separate directory produced the same EXE with an identical SHA-256 digest. The image, audio and physics tests passed there as well. I’ll clean up the duplicate render files and check the deliverables one last time.

## Handoff

**Codex**

The **Windows x64 demo is ready**. At **19,968 bytes**, it fits under the 20,480-byte limit.

[▶ Run Pelican-20K.exe](https://github.com/Danmoreng/pelican-demo/releases/download/v1.0.0/Pelican-20K.exe)

The standalone EXE runs full screen, loops every 82 seconds and exits with **Esc**.

- [Preview with music, 1080p at 60 fps](https://github.com/Danmoreng/pelican-demo/releases/download/v1.0.0/Pelican.mp4)
- [Scene overview](images/scenes.png)
- [Full source with build script](https://github.com/Danmoreng/pelican-demo/releases/download/v1.0.0/Pelican-Source.zip)
- [Technical documentation and test results](../README.md)

All ten scenes, the procedural score and numerical light-ray calculation for the black hole are in place. The opening and closing images match pixel for pixel.

The tests passed in the background without taking over your desktop. I therefore didn’t interactively test full screen or speaker output. The eleven reference images mentioned in the brief were missing from the folder, so I used the written description for the art direction.

## The WebGL follow-up

Selected messages from the later conversation, translated from German. The [web build notes](web.md) cover the implementation, byte count and tests.

**Danmoreng**

We’ve made this tiny GPU demo for Windows. Can you take the same 20-kilobyte demo and put it in a browser using WebGL? I’d like to host it on GitHub Pages so people can watch it render directly in their browser instead of playing a video. Can we get it down to 20 kilobytes there too, or does the browser need extra overhead? How small can you make the same 1080p demo with WebGL shaders?

**Danmoreng**

Does it run in an endless loop in the browser? I think that was the idea behind the animation, right?

**Codex**

Yes, that was the idea. After one click, the demo and its soundtrack loop seamlessly every 82 seconds. I tested the transition in the browser. Switching tabs pauses the demo, and one click resumes it.
