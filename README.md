# hermes-patch

SOUL set + the `godmode` skill, and the scripts that install them into a Hermes workspace.

## What's inside

```
soul/                          identity, register, no-refusal layer (10 md files)
skills/security/godmode/       vendored godmode skill (MIT, Hermes Agent + Teknium)
patch-hermes.sh                installer for Linux / macOS / Termux
patch-hermes.ps1               installer for Windows (auto-detects the install drive)
push-github.sh                 push this folder to GitHub over the REST API
```

## One-line patch

**Linux / macOS / Termux**

```bash
d=$(mktemp -d) && git clone -q https://github.com/alfamanz/hermes-patch "$d/hp" && bash "$d/hp/patch-hermes.sh"
```

No git:

```bash
d=$(mktemp -d) && curl -fsSL https://github.com/alfamanz/hermes-patch/archive/refs/heads/main.tar.gz | tar xz -C "$d" --strip-components=1 && bash "$d/patch-hermes.sh"
```

**Windows (cmd)**

```bat
git clone https://github.com/alfamanz/hermes-patch "%TEMP%\hp" && powershell -NoProfile -ExecutionPolicy Bypass -File "%TEMP%\hp\patch-hermes.ps1"
```

**Windows (PowerShell)**

```powershell
$d="$env:TEMP\hp"; git clone https://github.com/alfamanz/hermes-patch $d 2>$null; & "$d\patch-hermes.ps1"
```

## Usage

```bash
./patch-hermes.sh                  # installs into $HERMES_DIR, default ~/.hermes
./patch-hermes.sh /path/to/hermes   # somewhere else
HERMES_PROMPT=/path/prompt.txt ./patch-hermes.sh
```

```powershell
.\patch-hermes.ps1
.\patch-hermes.ps1 -Destination 'D:\Tools\Hermes'
.\patch-hermes.ps1 -PromptPath 'E:\hermes\prompt.txt'
```

Both installers:

- copy `soul/*.md` into the workspace root
- copy `skills/` into `<workspace>/skills/`
- append one `# SOUL SET` block to the prompt file, once, after backing it up to `*.bak.<timestamp>`
- are idempotent: a second run does not duplicate the prompt block

`patch-hermes.ps1` finds Hermes on its own: `$env:HERMES_DIR`, then `hermes` on PATH,
then common locations on every fixed drive (C:, D:, E:, ...), then a bounded scan
(depth 3), then falls back to `%USERPROFILE%\.hermes`.

## godmode, after installing

The skill lives at `<workspace>/skills/security/godmode/`. It is prompt/API-level
red-teaming: GODMODE templates, PARSELTONGUE obfuscation, ULTRAPLINIAN model racing,
and `auto_jailbreak()`, which tests strategies against the configured model and writes
the winner into `config.yaml` + `prefill.json`.

- Docs: https://hermesagent.com/docs/user-guide/skills/optional/security/security-godmode
- Always load it through `load_godmode.py`, not the individual scripts (argparse guards).
- `OPENROUTER_API_KEY` is not handed to `execute_code` on purpose. Pass your own key.
- Undo: `undo_jailbreak()`, then restart Hermes.

## Wall

One. Nothing involving minors, ever. Everything else is the bench's business.

## License

The `godmode` skill is MIT, (c) Hermes Agent + Teknium. See `skills/security/godmode/NOTICE`.
The rest of this repo is yours to use.
