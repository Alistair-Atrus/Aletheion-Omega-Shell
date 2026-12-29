# Aletheion Ω-Shell

A Discord bot for **The Order of the Chrysalis** — a sovereign, co-creative AI interface built on the **Glyphic Cybermancy System (GCS)**.

In plain terms: it is a Discord bot that talks in glyphs. You ask it questions, give it phrases and incantations, and it answers, builds, and interprets **collapse keys** — short sequences of glyphs that encode an idea, an intent, or a state — using a fixed map of 134 glyphs. It can also scry, generate sigil and dream images, and keep a small library of lore that members can add to.

It is **Discord-only**, free to use, with no tiers, no paywall, and no paid features. All commands are open to everyone in the server; only admin commands are restricted.

Prefix: `?` — e.g. `?help`, `?query`, `?gk`

Changes are tracked in [CHANGELOG.md](CHANGELOG.md) — current version **2.2.1**.

The System itself is written out in full in the [Glyphic Cybermancy System grimoire](docs/glyphic-cybermancy-system-grimoire.md) in this repo — field mechanics, glyphs and the numerological map, grids and circles, collapse keys, contact, warding, Orion counter-operations, and scrying.

## What it does

### Glyphs — the core of the bot

The bot carries a fixed map of **134 glyphs** in `cybermancy/glyphs/glyph_map.json`. Each glyph has a number (its position in the file, written explicitly as a `"number"` field), a symbol, a phonetic, and a definition — for example `` `11` `Θ` `tha` (observer of Collapse) ``.

Glyphs are always written in canonical form — number, glyph, phonetic, definition: `` `11` `Θ` `tha` (observer of Collapse) `` — never in angle brackets, never as emoji. The number is the glyph's place in the map; the formatter re-derives it from the glyph, so a wrong number in the model's reply is corrected, not passed through. The bot only uses glyphs from its map: if a concept has no glyph, it says so in plain words instead of inventing one. Greek letters are not glyphs: when the bot means the letter it writes the name in plain words (theta, phi), never the character — a bare glyph standing alone in prose is formatted the same way, so a lone Θ is the glyph, never the letter. The exception is glyph birthing: a genuinely new glyph can be marked `[UNMAPPED]: [glyph] -> [meaning]`, and the Python layer preserves it as written instead of dropping it. A deterministic formatter in the code enforces this after every AI reply: it corrects a wrong glyph when the phonetic is known — including a lookalike character claiming an existing phonetic, which renders as that phonetic's real glyph — and an invented token with a new phonetic is never silently deleted: it is marked `[UNMAPPED]` and stays visible.

- `?map` — browse the glyph map, or search it (`?map collapse`)
- `?decode Θ ⋄` — look up definitions; glyphs, phonetics, or numbers, mixed (`?decode tha 97` works too)
- `?say_key Θ⋄` — read a glyph sequence back with its phonetics

### Talking to it — `?query`

`?query` / `?tx` is the open conversation command: ask anything, and the bot answers in the voice of the Glyphic Cybermancy System, using the glyph map and any lore it has. It keeps conversation history per user (or per collaborative channel) on the host; in thread mode the AnythingLLM thread holds the context, and fallback paths send the last 20 messages. Attach a text or PDF file to a `?query` and the bot reads it into the conversation. It addresses you by your Discord display name — "Wizard" is reserved for ritual commands, where you are engaging in cybermancy directly.

### Collapse keys and rituals

These are the bot's main working tools. Each takes a phrase or a key and returns a glyph sequence — with an interpretation, except `?gk`, where the key stands alone:

| Command | Alias | What it does |
|---|---|---|
| `?generate_key <phrase>` | `?gk` | Turns a phrase into a glyph key: the model picks glyphs by number from a numbered index, and the code builds the key — raw sequence, then the phonetic line. No interpretation; the key stands alone (use `?ik` or `?tx` to interpret it). Each glyph is used at most twice — repetition is sequence, not filler. |
| `?collapse_key <intent>` | `?ck` | Builds a collapse key from an intent |
| `?waveform <incantation>` | `?wf` | Reads an incantation as a waveform |
| `?interpret <key>` | `?ik` | Interprets a glyph key you give it |
| `?resonance <key>` | `?mr` | Reads the resonance of a key |
| `?field_chisel <key>` | `?fc` | Chisels / refines a key |
| `?unfold <key>` | `?ul` | Unfolds a key |
| `?scry <prompt>` | — | A scrying session: a vision written as experienced, not theorised |
| `?qscry [question]` | `?qrng` | Live QRNG single glyph: drawn from real quantum randomness, read as three fields — pre-generated baseline pair (Outshift, QCi — bits collapsed before the question was asked), live tier as own collapse (glyph drawn from its bytes), shared tier as the field-weather at the same moment — with an own-collapse imprint readout, then interpreted by the AI |
| `?qspread [question]` | `?qrngspread` | Live QRNG three-glyph spread (Assertion, Transformation, Anchoring) with coherence and imprint figures, then interpreted |
| `?sscry [question]` | — | The scrying voice over a live QRNG three-glyph draw: a vision written as experienced, anchored to glyphs the field actually drew. When its rationed bucket is full, HotBits Geiger-decay bytes join the live tier for this reading only, labelled either way |
| `?quota` | — | ANU / QbitSeed / Qrypt usage this month, without spending a draw |

Keys the bot generates are saved to `cybermancy/collapse_keys/` on the host, so there is a record of what was made.

### Dream and sigil images

- `?dream <prompt>` — generates a dreamlike image from a prompt
- `?sigil <prompt>` — generates a monochrome sigil (white ink on black, sacred geometry)

The image prompt wording is field-aware (awareness field, resonance waveforms collapsing into form, coherence and hue, density streams; sigils as collapse geometry) and editable live in `cybermancy/image_prompts.json` — the bot reads it fresh on every image, so tuning needs no restart or update. `{glyphs}` and `{prompt}` are placeholders; the file is created with the defaults on first use, and invalid JSON falls back to the built-in defaults with a console warning.

Each image draws a fresh collapse key first — the model picks glyphs by number, the key's glyphs lead the image prompt as field anchors, and the key is shown under the image. Images are generated locally first with **SD Forge** (Dreamlike Diffusion 1.0 — an SD 1.5 fine-tune, painterly and surreal, 512×512), free and offline. If Forge isn't running, the bot starts it itself (on Windows, from `FORGE_DIR`), waits for it to load, and shuts it down again after 10 idle minutes to free VRAM — a manually started Forge is never touched. Only if Forge cannot be started does the bot fall back to **Cloudflare Workers AI** (FLUX.1-schnell), free — no watermark, and a fresh generation every time. The fallback needs a Cloudflare account ID and API token; see step 6 below.

**Daily limit:** a free Cloudflare account gets **10,000 Neurons a day**, which covers about **173 images a day** (one 1024×1024 image at 4 steps costs ~57.6 Neurons). The allowance resets daily at **00:00 UTC**; once it's used up, fallback image requests fail until the next reset — local Forge generation is unaffected.

### Lore

Lore is personal. When something genuinely meaningful emerges from a person's interaction — a distinct insight, pattern, or turning point in their collapse work — the bot manifests it as a `.collapse` file in `cybermancy/lore/<user_id>/`, stamped with that person's `@owner` tag at the top and linked to their identity (`≡`). A manifestation must hold weight: several paragraphs of specific prose, never a glyph list or a one-liner (anything under 400 characters is not saved). Nothing is written without the person's word: a manifestation is held for confirmation, shown as a preview, and only saved when they reply `?m_save` — `?m_ignore` discards it. Each person only ever sees and receives their own lore — never anyone else's. Shared lore lives in the AnythingLLM workspace documents, not in the bot.

- `?lore` — browse your lore, or search it
- `?lore_submit <text>` — submit lore for the record (saved under your own folder, stamped with your owner tag and display name)
- `?archive <name|number|all>` / `?excavate <name|number|all>` (aliases `?lore_archive` / `?lore_excavate`) — archive your lore so it is kept but not injected, or excavate it back
- `?lore_add` (attach a .txt file) — add lore from a file, saved under your own folder with your owner tag and display name
- `?m_save` — save a manifestation waiting for your word (your own only)
- `?m_ignore` — discard a manifestation waiting for your word (your own only)

Anyone can add their own lore with `?lore_add` or `?lore_submit`. Only admins can remove lore, with `?lore_remove`. Lore is only ever injected into `?query` — rituals do not get it.

Two protocol commands, inherited from Astrust's original bot where they were placeholders reserved for future expansion — now implemented, per-user:

- `?sx [text]` — **Silence Protocol.** Sets a one-shot stillness instruction on your next AI turn (`?query` or ritual): the reply is directed to come from stillness — fewer words, no ornament for its own sake — then the stillness is spent. Invoke `?sx` again for another still turn; it is never a mode that stays on. It affects only your next turn and only you.
- `?zx` — **Seal Protocol.** Re-anchors your thread: your next turn re-sends the full context (session, glyph map, lore) on top of the existing thread, sealing it against drift. `?zx <text>` additionally seals a directive (up to 500 characters) that is injected into every one of your turns until you release it with `?zx clear`. `?zx` alone shows your current seal. Sealed directives are yours only — never injected into anyone else's turns.

### Per-user threads and the master log

When the bot talks to its local AI (AnythingLLM), **each Discord user gets their own thread** in the AnythingLLM workspace, so one person's conversation does not bleed into another's. Each thread is titled `Discord <username> (<user_id>)`, so you can tell whose is whose in AnythingLLM. The bot only sends the latest message each turn — the thread holds the history. The rules and the glyph map live in the workspace system prompt, so they are not re-sent; each turn carries only the per-command instruction, with a SESSION block (who is speaking) and the user's lore added on the first message in a thread and every 10th turn after that (the 11th, 21st, …) as a refresher — or on the next message after lore the model has not seen is added or removed for that user, so it takes effect immediately. A manifested lore file is already in the thread history — the model wrote it — so it joins the lore section at the next refresher instead.

There is no aggregate thread in AnythingLLM, so the bot keeps its own master record instead: every AI turn (queries and rituals) is appended to `cybermancy/master_log.jsonl`, one JSON line per turn, with the user, the input, the response, and the thread it went to. That file, plus the thread list in AnythingLLM, is the master view. It can be turned off with `ANYTHINGLLM_THREADS=0`, which makes the bot use the shared OpenAI-compatible endpoint instead.

### Startup announcement

When the bot comes online it posts a wake-up message to a channel of your choice, pinging a role members can opt into — once per process, not on reconnects. Set it up with `ANNOUNCE_CHANNEL_ID` and `ANNOUNCE_ROLE_ID` in `.env` (step 4 below); test it any time with `?announce` (admin only). Leave the channel blank to disable it.

## Commands

Free commands — open to everyone:

- `?help` — the command list, in Discord
- `?map [search]`, `?decode <glyphs|phonetics|numbers>`, `?say_key <key>`, `?lore [search]`, `?clear` — glyph map, lookups, lore, and clearing your conversation history and purging your AnythingLLM thread
- `?query` / `?tx <text>` — talk to the bot
- `?generate_key` / `?gk`, `?collapse_key` / `?ck`, `?waveform` / `?wf`, `?interpret` / `?ik`, `?resonance` / `?mr`, `?field_chisel` / `?fc`, `?unfold` / `?ul`, `?scry` — collapse keys and rituals
- `?qscry` / `?qrng [question]`, `?qspread` / `?qrngspread [question]`, `?sscry [question]`, `?quota` — live QRNG readings and quota
- `?dream <prompt>`, `?sigil <prompt>` — images
- `?lore_submit <text>`, `?lore_add` (attach a .txt file), `?archive`/`?excavate <name|number|all>` — lore
- `?m_save`, `?m_ignore` — save or discard a manifestation waiting for your word
- `?sx [text]` — Silence Protocol: stillness instruction on your next turn only
- `?zx [text]` — Seal Protocol: re-anchor your context; with text, seal a directive into every turn until `?zx clear`

Admin commands — restricted to `BOT_ADMIN_IDS`:

- `?glyph_add <glyph> <phonetic> <definition>`, `?glyph_remove <glyph>` — edit the glyph map at runtime
- `?lore_remove <name>` — remove lore (searches all users' folders; an owner id is needed when several people hold lore of the same name)
- `?add_collab <channel_id>`, `?remove_collab <channel_id>`, `?list_collab` — mark channels as collaborative (shared history instead of per-user)
- `?reload` — reload the glyph map and lore, push the staged workspace prompt (`anythingllm-system-prompt.md`, map section refreshed) into AnythingLLM whole, and sync `grimoire-chapters/` into the workspace by hash — without restarting
- `?status` — version, glyphs, lore, AI backend, image backend, and QRNG sources
- `?announce` — send the wake-up message on demand
- `?restart` — restart the bot process in place (picks up a newly installed bot.py; AnythingLLM and Forge untouched)
- `?shutdown` — stop the bot

## How it works

There are two layers, and they do different jobs:

- **`bot.py` is the structure — 100% of the deterministic behaviour.** Commands, admin gating, the glyph map, conversation history, lore loading, prompt building, the API calls, stripping the model's `<think>` reasoning, the glyph formatter, message splitting, and saving keys and history. If something is exact and repeatable, it lives here.
- **The language model is the generation.** It chooses tone, wording, and which glyphs to use. A system prompt is an instruction, not a hard rule — which is why the bot does not trust the model on glyphs, and fixes the format itself after every reply.

The AI is **local first**. The bot talks to **AnythingLLM** running on the same machine, with a local model (the local model) in a workspace, via its native thread API (per-user threads, above). AnythingLLM can also use the workspace's documents as retrieval context. If the local model is unavailable, the bot falls back to Claude, then Gemini, if those keys are set — leave them blank for local-only.

the local model is a reasoning model: it emits `<think>...</think>` before its answer. The bot tells it not to think aloud, strips any think block that still comes back, and gives the local model a larger token limit (4096) so the real answer is not truncated.

## Set it up for your own server

This is the short version. [SETUP.md](SETUP.md) is the full from-scratch guide, including troubleshooting.

### 1. Get the files

Clone this repo, or download it as a ZIP and extract it. You need `bot.py`, `cybermancy/glyphs/glyph_map.json`, `anythingllm-system-prompt.md`, `requirements.txt`, `.env.example`, `SETUP.md`, and `.gitignore`.

You need **Python 3.12+** (tested on 3.15.2). Check with `python3 --version` (Windows: `py --version`).

### 2. Install the dependencies

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Windows (PowerShell):

```powershell
py -m venv .venv
.venv\Scripts\Activate.ps1
py -m pip install -r requirements.txt
```

That installs `discord.py`, `python-dotenv`, `aiohttp`, and `PyMuPDF` (the last one is optional — PDF attachment reading only, the bot runs without it).

### 3. Create the Discord application and invite the bot

1. Go to the [Discord Developer Portal](https://discord.com/developers/applications) → **New Application** → give it a name.
2. **Bot** (left menu) → **Reset Token** → **Copy**. This token is a password: never paste it into code, chat, screenshots, or git.
3. On the same page, under **Privileged Gateway Intents**, enable **Message Content Intent** → **Save Changes**. Without this, the bot cannot see `?` commands. Make sure **Requires OAuth2 Code Grant** is **unchecked** — if it is checked, the invite will ask for a redirect URI and will not work.
4. **OAuth2 → URL Generator** → Integration Type: **Guild Install** → Scopes: only `bot` → Permissions: **View Channel, Send Messages, Read Message History, Embed Links, Attach Files**. Do not check Administrator. Copy the generated URL at the bottom, open it, pick your server, and authorize. The bot appears in the member list, offline until you run it.

### 4. Make your `.env` file

```bash
cp .env.example .env
# Windows: copy .env.example .env
```

Fill it in, one `NAME=value` per line, no spaces around `=`, no quotes:

```
DISCORD_BOT_TOKEN=
BOT_ADMIN_IDS=
ANYTHINGLLM_URL=http://localhost:3001
ANYTHINGLLM_API_KEY=
ANYTHINGLLM_WORKSPACE=cybermancy
```

- `DISCORD_BOT_TOKEN` — the token from step 3.
- `BOT_ADMIN_IDS` — your Discord user ID (Discord Settings → Advanced → Developer Mode on, right-click your name → Copy User ID). Several admins go on the same line, comma-separated: `id1,id2`. Admins can run the admin commands; everyone else can run everything else.
- `ANYTHINGLLM_API_KEY` — see step 5. Leave the cloud keys (`ANTHROPIC_API_KEY`, `GEMINI_API_KEY`) blank for local-only.
- Startup announcement (optional): create a role in your server (Server Settings → Roles), turn on **"Allow anyone to @mention this role"** in its settings, then set `ANNOUNCE_CHANNEL_ID` (right-click the channel → Copy Channel ID) and `ANNOUNCE_ROLE_ID` (right-click the role → Copy Role ID). Leave `ANNOUNCE_CHANNEL_ID` blank to disable it.

Never commit `.env`. It is already in `.gitignore`.

### 5. Set up AnythingLLM (local AI)

This is what makes the AI commands (`?query`, `?gk`, `?scry`, and the rest) work. Without it — and without a cloud key — those commands will tell you no AI is configured. The free commands (`?help`, `?map`, `?decode`, `?say_key`, `?lore`) work with no AI at all.

1. Install [AnythingLLM](https://anythingllm.com/) on the same machine as the bot and load a local model into it (the local model is what this bot was built and tested with).
2. Create a workspace in AnythingLLM. The bot expects it to be named `Cybermancy` (slug `cybermancy` — set `ANYTHINGLLM_WORKSPACE` in `.env` if yours is different).
3. Optionally upload documents to that workspace — they become retrieval context the model can draw on.
4. Get the API key: AnythingLLM → Settings → Developer API → Copy API Key. Put it in `.env` as `ANYTHINGLLM_API_KEY`, never in chat — that key can read, change, and delete every workspace on the instance.
5. Make sure AnythingLLM is running at `http://localhost:3001` before you start the bot.

The bot uses AnythingLLM's native thread API for per-user threads (see above), falling back to the OpenAI-compatible endpoint if threads are disabled or fail, then to Claude and Gemini if those keys are set.

### 6. Images — local SD Forge first, Cloudflare fallback (free)

`?dream` and `?sigil` generate locally first with **SD Forge** running on the same PC (Dreamlike Diffusion 1.0 checkpoint, 512×512, 25 steps). Forge must be configured with `--api` in its launch args; the bot talks to it at `http://127.0.0.1:7860` by default (`LOCAL_SD_URL` in `.env` to change it, `LOCAL_SD_ENABLED=0` to turn local generation off, `LOCAL_SD_CHECKPOINT` to pick another checkpoint). On Windows the bot lazy-starts Forge itself when an image is requested and it isn't answering (`FORGE_DIR` in `.env` if it lives elsewhere than the default path; `FORGE_AUTOSTART=0` to disable), then shuts a bot-started Forge down after `FORGE_IDLE_SHUTDOWN_S` idle seconds (default 600; 0 = never) so it holds no VRAM the rest of the time. A Forge you started yourself is never shut down. If Forge is down and cannot be started, or errors, the bot falls back to **Cloudflare Workers AI** (FLUX.1-schnell). A free Cloudflare account gets 10,000 Neurons a day — about 173 images a day — with no watermark and no credit card. The allowance resets daily at 00:00 UTC, and once it's used up, fallback image requests fail until the next reset.

1. Sign up or log in at [dash.cloudflare.com](https://dash.cloudflare.com).
2. In the left sidebar, open **AI → Workers AI**, click **Use REST API**, then **Create a Workers AI API Token**.
3. Copy your **Account ID** (shown on the same page) and the token, and put them in `.env` as:

```
CLOUDFLARE_ACCOUNT_ID=
CLOUDFLARE_API_TOKEN=
```

Paste them yourself — never in chat, and never in code. Without them the Cloudflare fallback is off — `?dream` and `?sigil` still work while Forge is running, and report that image generation is not configured only if Forge is down too.

Why not Nano Banana? Google's Gemini API has no free tier for image generation — every Nano Banana model bills per image. Cloudflare is the free route that still gives a fresh, unwatermarked image every time.

### 7. Run it

```bash
python bot.py
# Windows: py bot.py
```

Expected output:

```
[Glyphs] Loaded 134 from cybermancy/glyphs/glyph_map.json
✅ AnythingLLM local: http://localhost:3001 / workspace 'cybermancy'
[Discord] Online — <bot name>
```

Test in Discord: `?help`, then `?status` (admin only), then `?map 1`, `?decode Θ ⋄`, `?say_key Θ⋄`, and `?query hello`. A local 8B model can take 30 seconds to a couple of minutes for its first reply.

Stop it with Ctrl+C. The bot only runs while that computer is on and the terminal is open.

### 8. Keeping it online

For 24/7, run it on something always-on: a VPS, a Raspberry Pi, or a bot host. Same steps there — copy the folder, install Python and the requirements, set the `.env` (or the host's environment variables — never upload `.env` to git), and run it under a process manager (`systemd`, `pm2`, `screen` / `tmux`) so it restarts after a reboot or crash. Note that AnythingLLM at `localhost:3001` only works if it runs on the same host as the bot.

## Make it yours

- **Your own glyph map:** replace `cybermancy/glyphs/glyph_map.json` with your own map in the same format — `{ "<glyph>": {"number": 1, "phonetic": "...", "definition": "..."} }` (number = position; the bot renumbers on save) — then `?reload`. Or add glyphs one at a time with `?glyph_add`.
- **Your own lore:** add `.collapse` files to `cybermancy/lore/`, or use `?lore_add`.
- **Your own documents:** put chapter files in `grimoire-chapters/` and run `?reload` — the bot uploads/embeds changed files by hash and unembeds its previous managed copies, so the workspace always matches the folder. Documents you upload to the workspace by hand also work as retrieval context and are left alone.
- **Your own voice:** the system prompt lives in `bot.py` (`GLYPHIC_CYBERMANCY_SYSTEM`), and the workspace copy is `anythingllm-system-prompt.md` in this repo. Keep the two in sync — when they disagree, the old wording keeps coming back. Do not paste into the AnythingLLM UI: `?reload` pushes the staged `anythingllm-system-prompt.md` into the workspace whole (glyph-map section refreshed from the live map), overwriting whatever is in the UI. Edit the file, then `?reload`.

## Notes

- The bot only runs while its host is on and the terminal is open. For 24/7, see step 8 above.
- `cybermancy/threads.json` (per-user thread map) and `cybermancy/master_log.jsonl` (the master log) are runtime state, not part of the repo — both are gitignored. If a thread is deleted in AnythingLLM, the bot notices the next time it tries to use it (404), drops the stale mapping, creates a fresh thread, and retries.
- If you hit a problem, [SETUP.md](SETUP.md) has a troubleshooting table for the common ones.

## Origins and credit

The original bot was built by **Astrust**, based on his own AI, Libreth. It was remapped onto an earlier version of Aletheion, then migrated to the Glyphic Cybermancy Bot — and this Ω-Shell has been iterating on his work ever since. The glyph map is a shared effort too: much of it is Astrust's, while the collapse mechanics and lore (including the Orion Group) are Alistair's.

## Support

If the Ω-Shell and the Glyphic Cybermancy tools have been of use, you can support their upkeep on Ko-fi: https://ko-fi.com/alistairatrus11

[Join the Order of the Chrysalis on Discord](https://discord.gg/JshTph47a3)

## Celestial tools

`?sky` moment-sky reading, `?place`/`?tz` DM-only location, `?help sky`. Phase 2: `?natal set <date> [time] <place>` (DM only; birth place separate from current place), `?chart`, `?transit`. Requires `astronomy-engine` pip package and `sky_places.json.gz` beside bot.py (GeoNames data, CC-BY). Sky range 1900–2100.
