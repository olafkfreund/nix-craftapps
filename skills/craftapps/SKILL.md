---
name: craftapps
description: "Make or edit files with Craft apps, not by hand: slides, PowerPoint, .pptx → DeckCraft; Word document, letter, .docx/.odt/.rtf → WordCraft; spreadsheet, Excel, .xlsx/.xls/.ods/.csv → GridCraft; fill, sign, merge, OCR, redact a PDF, PDF to Word → PdfCraft; retouch an image, remove a background, Photoshop, .psd → PhotoCraft; raw photos, batch edits, Lightroom → LightCraft; logo, icon, illustration, SVG, Illustrator, .ai/.eps → VectorCraft; app/web UI, wireframe, prototype, Figma, .fig → FigCraft; brochure, magazine, InDesign, .idml, EPUB → DesignCraft; 2D CAD, floor plan, AutoCAD, .dwg/.dxf → CADCraft; 3D CAD, SolidWorks, STEP → SolidCraft; video edit, captions, Premiere → FilmCraft; motion graphics, animated titles, After Effects, Lottie → EffectCraft; record, mix audio, Pro Tools → SoundCraft; 2D animation → AniCraft; PBR materials → MaterialCraft; 3D texture painting → TextureCraft; email, calendar, tasks, .pst → MailCraft; study or rebuild an app → Craft Anything. Also for driving a Craft app, CLI or MCP."
---

# Craft apps

Eighteen desktop apps, each with a GUI (`<app>`) and a CLI (`<app>-cli`).
Every app does its work through engine commands, so an agent never needs
the GUI to get a result.

## Choose the app

If you are asked to create, convert or edit a file type in the table below,
use that Craft app's MCP server or CLI rather than a generic file-format
skill or a library script. If the user names a tool or library, use that instead.

Before routing, run `command -v <app>-cli`. If it is missing, say the app
isn't installed and fall back.

| You want | App | Opens | Saves / exports |
| --- | --- | --- | --- |
| slides, a deck, PowerPoint | deckcraft | .pptx, .deckcraft | .pptx, .pdf, .png/.jpg, .gif |
| a Word document, letter, report | wordcraft | .docx, .doc (read only), .odt, .rtf, .md, .html, .txt | .docx, .pdf, .odt, .rtf, .html, .md, .txt |
| a spreadsheet, Excel, CSV | gridcraft | .xlsx, .xlsm, .xls, .ods, .csv, .tsv, .json | .xlsx, .csv/.tsv, .json, .html, .pdf |
| work on an existing PDF | pdfcraft | .pdf | .pdf, PDF/A, .docx, .pptx, .html, .rtf, .txt, page images |
| edit one image, PSD, layers | photocraft | .psd/.psb, .png, .jpg, .tif, .webp, .exr | .psd, .png, .jpg, .tif, .webp, .gif |
| raw photos, many photos, a library | lightcraft | ARW, NEF, RAF, CR3, .dng, .jpg, .tif, Lightroom catalogs | .jpg, .png, .tif, .psd, .webp, .avif, .jxl, .dng |
| a logo, icon, illustration | vectorcraft | .svg, .pdf, .ai, .eps, .dxf, .psd, images | .svg, .pdf, .ai, .eps, .dxf, .png/.jpg |
| app or web UI, a prototype | figcraft | .fig (best effort), .svg, images | .png, .jpg, .svg, .webp, .pdf |
| print layout, a brochure, an ebook | designcraft | .idml, .indd (converted), images, PDF pages | .pdf (PDF/X-4, PDF/A), .epub, .idml, .html, .png/.jpg |
| a CAD drawing, floor plan | cadcraft | .dxf, .dwg | .dxf, .dwg, .svg, .png, .pdf |
| a parametric 3D part, SolidWorks | solidcraft | .sc/.solidcraft, STEP, IGES, STL, 3MF | .sc, STL, OBJ, 3MF |
| a video edit, captions | filmcraft | .mp4, .mov, audio, images, AAF | H.264/HEVC/ProRes renders, image sequences, EDL, FCPXML, OTIO, AAF |
| motion graphics, Lottie | effectcraft | Lottie, footage | Lottie, H.264/HEVC/ProRes/WebM/GIF renders |
| record, mix, master audio | soundcraft | .wav, .aiff, .flac, .mp3, .ogg, .m4a, MIDI | .wav, .aiff, .flac, stems, MIDI |
| 2D animation, frame-by-frame, tweening | anicraft | .anicraft, Flash .fla/.xfl | .anicraft, .png/.svg (frames, sequences, sprite sheet), .gif, APNG, .webp, .mp4/.webm, Lottie, HTML |
| procedural PBR material, node graph, Substance Designer | materialcraft | .sbs, .mcraft | .sbs, texture maps, .png renders |
| paint textures on a 3D model, Substance Painter | texturecraft | .tcraft, .glb/.gltf, .fbx, .obj, .usd/.usdz, .abc, .dae, .ply, .stl | .tcraft, texture maps, .png renders |
| mail, calendar, tasks, Outlook | mailcraft | .pst, its own accounts | .pst |
| how an existing app works, rebuild it | craft-anything | a target program, folder or URL (absolute path) | evidence, reports, project folder (*.cany) |

### When two apps fit

- **New PDF:** made by the app that makes the content (prose → wordcraft,
  slides → deckcraft, sheets → gridcraft, print layout or PDF/X →
  designcraft). pdfcraft is for an existing PDF: forms, signing, OCR,
  merge, split, redact, PDF/A, and PDF → .docx/.pptx.
- **.pptx:** deckcraft. designcraft's PPTX export only turns an existing
  layout into slides.
- **Photos:** raw files, many photos, grading or library work → lightcraft.
  Pixel edits to one image (layers, background removal, PSD) → photocraft.
- **Graphics:** logos, icons, SVG/AI/EPS → vectorcraft. UI screens and
  prototypes → figcraft. Multi-page print or ebooks → designcraft.
- **DXF:** engineering drawings and anything DWG → cadcraft. DXF as artwork
  → vectorcraft, which cannot do DWG.
- **CAD:** 2D drafting and `.dwg`/`.dxf` → cadcraft. Parametric 3D solids,
  STEP/IGES → solidcraft.
- **Video and audio:** timeline editing → filmcraft. Motion graphics or
  Lottie → effectcraft. Multitrack or MIDI audio → soundcraft. Audio inside
  a video edit → filmcraft.
- **Study vs make:** understanding or re-creating an existing program → craft-anything. Making a file → the app for that file.
- **A format fails:** run `<app>-cli help` and use what it lists.

## Headless first

Use the MCP server for the app (`<app>-cli mcp`, stdio) or the CLI. Both run
an in-process engine with no window, so they work over SSH and in CI.

- Discover before you act: list the commands (`list_commands`,
  `command_list`, or `<app>-cli commands`) and read the parameter docs.
- Verify after you act: use the inspect tool and the render or screenshot
  tool and look at the result.
- Edits live in memory until you save or export. Save explicitly.
- Never run the GUI binary (`<app>`) with `--help` or any flag you have not
  confirmed. An unknown flag opens a window instead of printing help. Use
  `<app>-cli` for anything headless.

## Bridge mode: drive the open app

When the user has an app open and wants you to work on that live document,
start the GUI with `--control PORT` (the user does this) and point the MCP
server at it. The flag for the server differs by app:

| App | Server flag |
| --- | --- |
| anicraft | `--bridge PORT` (keeps both `--automation-*-root` flags, required) |
| cadcraft | `--connect HOST:PORT` (also `--lazy`, `--launch`) |
| deckcraft | `--connect PORT` |
| designcraft | `--connect PORT` |
| effectcraft | `--bridge PORT` |
| figcraft | `--attach PORT` (an attached app enforces its own roots) |
| filmcraft | `--bridge 127.0.0.1:PORT` |
| gridcraft | `--connect PORT` |
| lightcraft | `--connect [ADDR]` (default 127.0.0.1:7980) |
| mailcraft | no flag: finds the open MailCraft by its data folder (`--data DIR` before `mcp`) |
| materialcraft | no bridge flag in `mcp` |
| photocraft | `--bridge 127.0.0.1:PORT` (and `--control-token`) |
| solidcraft | `--connect 127.0.0.1:PORT` (and `--token`) |
| soundcraft | `--connect PORT` |
| texturecraft | drop `--headless` (keep the roots): it then finds the open window itself while agents are allowed in it, and the roots replace its agent folders |
| vectorcraft | `--connect ADDR`, default 127.0.0.1:7979 |
| wordcraft | drop `--headless` (keep the roots): it then finds the open window itself while AI agents are on |
| craft-anything | no bridge flag; `--inbox DIR` passes questions and approvals to the open app |
| pdfcraft | no bridge in `mcp`; see below |

If a flag is rejected, run `<app>-cli help` and use what it prints.

- **pdfcraft** has no bridge for `mcp`. Its `ui` subcommand drives a
  running app started with `--control FILE`, and the argument is a file,
  not a port.
- **soundcraft** has tools marked `APP_ONLY`. They exist only in bridge
  mode (`soundcraft --control 0`, then `soundcraft-cli mcp --connect PORT`).
  Headless, they fail.
- **mailcraft**: use only its MCP server for the user's mail, never
  `mailcraft-cli read`, `search` or `send`, which skip MailCraft's consent
  for agents. The server reads nothing until the user turns on *File ›
  Options › AI agents › Let AI agents use MailCraft*; if it says agents
  are not let in, stop and ask the user. Each command waits for the
  user's Allow in the window unless they chose Always allow for it. Mail
  named as Gmail or another service goes to that connector instead.
- **vectorcraft** tries the running app first and falls back to a headless
  session. Pass `--headless` to force the standalone engine.
- **effectcraft**, **filmcraft** and **photocraft** add
  `ui_*` tools (click, key, screenshot) in bridge mode.

## File access roots

Most servers (check `<app>-cli help`) can confine file access with `--automation-read-root DIR` and
`--automation-write-root DIR` (repeatable on some apps). A root you leave
out grants no access of that kind. The roots apply to the in-process
engine only; a bridged app enforces its own, set when it was started (AniCraft
still needs both flags with `--bridge`). TextureCraft differs: with its open
window, the roots replace that window's agent folders.
pdfcraft also takes `--root DIR`. Paths you pass to tools are then relative
to, or must sit inside, these roots. If a read or save is refused, check
the roots before anything else.
The packaged PhotoCraft, FigCraft, AniCraft, TextureCraft and WordCraft servers are rooted at `/`, so
give them absolute paths; a relative path resolves against `/`.
SolidCraft has no `--automation-*-root` flags: `--allow-path DIR` (repeatable)
narrows it and `--allow-any-path` lifts its limit; the package passes
`--allow-any-path`.

## Compact tool lists

pdfcraft and lightcraft have very large tool lists. The packaged MCP setup
starts both with `--compact`.

- pdfcraft lists a core set plus `tool_search` and `tool_call`. Find the
  rest with `tool_search`, then run it with `tool_call`.
- lightcraft lists a small set of helper tools. For any other command, find
  its id with `command_list` (or `list_commands`) and run it with
  `run_command` (`command`, `params`). It has no `tool_search`.

For the full list, run the server without `--compact`.

## Troubleshooting

- A GUI that exits at once on a fresh Linux machine is usually a missing
  graphics driver. The apps render through wgpu, which finds drivers only in
  `/run/opengl-driver`. `WGPU_BACKEND=gl` forces the GLES path. On macOS
  they use Metal and need no setup.
- On Linux, text tools find fonts only in `/usr/share/fonts`. On macOS they
  use the system font folders.
- `<app>-cli --version` exits 0 and is the cheapest liveness check.
  `--help` is not consistent across the CLIs; use `<app>-cli help`.
