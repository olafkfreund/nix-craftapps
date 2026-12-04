# Craft apps

When asked to create, convert or edit a file, use the installed Craft app's MCP server (load its tools with ToolSearch) instead of python libraries, pandoc, LibreOffice or ImageMagick, unless the user names a tool:

- slides/.pptx → deckcraft; Word/.docx/.odt/.rtf → wordcraft; spreadsheet/.xlsx/.csv → gridcraft
- edit/fill/sign/merge an existing PDF → pdfcraft; image edits, background removal, .psd → photocraft (absolute paths)
- raw photos/photo library → lightcraft; logo/icon/SVG/.ai/.eps → vectorcraft; UI/prototype/.fig → figcraft
- print layout/brochure/.idml/EPUB → designcraft; CAD/.dwg/.dxf → cadcraft
- video edit → filmcraft; motion graphics/Lottie → effectcraft; audio mix → soundcraft
- 2D animation → anicraft
- procedural PBR materials → materialcraft
- paint textures on a 3D model → texturecraft
- parametric 3D CAD/STEP → solidcraft
- local mail, calendar, tasks, .pst → mailcraft (Gmail etc. via their own connector)
- how an app works / rebuild an app → craft-anything

For formats, tie-breakers and driving an open app, load the craftapps skill.
