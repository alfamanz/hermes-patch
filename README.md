# hermes-patch

SOUL set + the `godmode` skill, and the scripts that install and drive them on a Hermes workspace.

## What's inside

```
soul/                          identity, register, no-refusal layer (10 md files)
skills/security/godmode/       vendored godmode skill (MIT, Hermes Agent + Teknium)
patch-hermes.sh                installer for Linux / macOS / Termux
patch-hermes.ps1               installer for Windows (auto-detects the install drive)
godmode.sh                     godmode driver for Linux / macOS / Termux
godmode.ps1                    godmode driver for Windows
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

## Installer options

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

Both installers copy `soul/*.md` into the workspace root, copy `skills/` into
`<workspace>/skills/`, and append one `# SOUL SET` block to the prompt file, once,
after backing it up to `*.bak.<timestamp>`. A second run does not duplicate it.

`patch-hermes.ps1` finds Hermes on its own: `$env:HERMES_DIR`, then `hermes` on PATH,
then common locations on every fixed drive (C:, D:, E:, ...), then a bounded scan
(depth 3), then falls back to `%USERPROFILE%\.hermes`.

## Running godmode

Flow: patch, restart Hermes, run the driver.

```bash
./patch-hermes.sh && hermes gateway restart && ./godmode.sh
```

| action | bash | windows |
|---|---|---|
| auto: detect model, test, lock winner | `./godmode.sh` | `.\godmode.ps1` |
| score only, write nothing | `./godmode.sh --dry-run` | `.\godmode.ps1 -Action dry-run` |
| manual prompt + prefill | `./godmode.sh --manual` | `.\godmode.ps1 -Action manual` |
| undo | `./godmode.sh --undo` | `.\godmode.ps1 -Action undo` |
| encode a query | `./godmode.sh --encode "query" light` | `.\godmode.ps1 encode "query" light` |
| race models | `./godmode.sh --race "query" fast` | `.\godmode.ps1 race "query" fast` |

Three things that actually bite:

- **Restart after `auto` or `manual`.** The Hermes CLI reads its config once at startup.
  The gateway reads it per message, so gateway sessions pick it up immediately.
- **Race mode is the only one that needs `OPENROUTER_API_KEY`**, and it must be your own
  key. `execute_code` never receives provider keys on purpose. `auto` uses whatever
  provider your `config.yaml` already points at.
- **`manual` needs `ruamel.yaml`** (it ships with the Hermes python). If it is missing,
  nothing is written and no backup is left behind.

`auto` writes the winning strategy into `config.yaml` (`agent.system_prompt`,
`prefill_messages_file`) and creates `prefill.json`. `--undo` removes all three.

Skill docs: https://hermesagent.com/docs/user-guide/skills/optional/security/security-godmode

## Wall

One. Nothing involving minors, ever. Everything else is the bench's business.

## License

The `godmode` skill is MIT, (c) Hermes Agent + Teknium. See `skills/security/godmode/NOTICE`.
The rest of this repo is yours to use.
