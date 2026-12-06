# A Thing of the Past

Comic historical RPG set in Rome, AD 80. Godot 4.7.2, GDScript, Compatibility renderer, 2D only.
Pixel-art overworld (640x360 base) that transitions into painted 2.5D cutaways.
The developer is a solo beginner: small runnable steps, plain explanations, exact editor clicks.

**Current milestone: M1 WALK (not started).** Update this line when a milestone is finished.

## Read only what the task needs

The design docs are the source of truth, but long. Do not read them all. Find the section with Grep, then read that part.

| Task | Read |
|---|---|
| Any code or scene | `developer-files/ai-guide.txt` sections 1-7 (about 250 lines; once per session) |
| JSON, items, validator, LLM hook | `ai-guide.txt` section 8 |
| What to build next, scope | `core-idea.txt` sections 3, 4 and 8 |
| Existing dialogue, item JSON | `core-idea.txt` sections 6 and 7 |
| Art, camera, cutaways, shader | `game-design-bible.txt` section 1 |
| Writing any in-game text | `game-design-bible.txt` section 2 and `ai-guide.txt` section 9 |
| Movement, quest, input, save | `game-design-bible.txt` section 3 |
| Roman facts | `game-design-bible.txt` section 4 |

Ignore `developer-files/_archive` (old drafts). Never build from `game-ideas.txt` unasked.

## Always

- Build only the current milestone. Anything in core-idea.txt "NOT IN THE SLICE" needs the developer's say-so.
- Godot 4.3+ syntax, static types, no addons. Story text lives in `data/`, never in scripts.
- Edit files directly; do not paste whole files into chat.
- Test before claiming it works. Godot: `C:/Users/Isak/Desktop/Godot_v4.7.2-stable_win64_console.exe --headless --path . --import`
