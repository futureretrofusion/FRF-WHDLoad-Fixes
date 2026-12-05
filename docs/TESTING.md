# Hardware verification report

Keep each claim tied to real observed hardware, not just an assembler success.

| Field | Result |
| --- | --- |
| Game / edition | |
| Original slave version and SHA-256 | |
| FRF patch version and SHA-256 | |
| Hardware | Pi3 / Pi4 / Pi5 / A500 / other |
| CPU clock | |
| EMU68 / PiStorm firmware version | |
| WHDLoad and wrapper versions | |
| PAL / NTSC | |
| ToolTypes / wrapper database entry | |
| Intro/title music full duration | |
| Intro exit by deliberate fire | |
| Normal gameplay speed | |
| Animations/physics/clock | |
| SFX and gameplay music | |
| Keyboard, mouse and controller | |
| WHDLoad exit to Workbench | |
| Regression vs original slave | |
| Logs/screenshots/video | |

## Important comparisons

For intro timeout fixes, compare default PAL mode to the **legacy CPU-loop bypass** if provided. Test with the same CPU frequency and attached controller. If title-screen visuals stay but audio stops, inspect the audio-player tick/Paula DMA rather than only the title timeout.

For wrapper failures, remove duplicated or invalid database settings first and try direct `WHDLoad.ori`. Do not change the slave solely to work around malformed wrapper arguments.

Fix status progression: **proposed → assembled → static checks → tested on named platform(s) → release**.
