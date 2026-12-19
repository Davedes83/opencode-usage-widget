# OpenCode Usage — KDE Plasma 6 widget

![OpenCode Usage Widget Preview](https://raw.githubusercontent.com/Davedes83/opencode-usage-widget/main/preview.png)

A small Plasma 6 applet that shows your **OpenCode** agent usage on the panel:

- Compact view: total tokens for the selected period (plus cost when non-zero)
- Popup: Today / 7 days / 30 days / All, with tokens, cost, sessions, messages,
  and a per-agent breakdown
- Auto-refreshes every 60 seconds

It reads the local OpenCode SQLite database (`~/.local/share/opencode/opencode.db`)
in **read-only** mode, so it is safe to use while OpenCode is running. Nothing
leaves your machine.

## Requirements

- KDE Plasma 6 (tested on 6.8)
- `sqlite3` and `jq` (`sudo pacman -S sqlite3 jq`)

## Install

```bash
./install.sh
```

Then: **Right-click panel → Add Widgets → search "OpenCode Usage"**.

To update after editing the QML, run `./install.sh` again.

## Uninstall

```bash
kpackagetool6 -t Plasma/Applet -r com.davedes.opencodeusage
```

## How it works

`contents/code/opencode-usage.sh [today|7d|30d|all]` queries assistant messages in
the OpenCode database, sums `tokens.{input,output,reasoning}`, cache reads and
`cost`, groups them by `agent`, and prints JSON. The applet runs it through
Plasma's executable data source and renders the result.

Costs are `$0.00` for free models — tokens still count.

## Configuration

- Selected period is persisted in the applet configuration (`config/main.xml`).
- To use a non-default database path, export `OPENCODE_DB` in the environment
  that starts Plasma, or edit `DB=` in `contents/code/opencode-usage.sh`.

## Layout

```
package/
├── metadata.json
└── contents/
    ├── config/main.xml
    ├── code/
    │   ├── opencode-usage.sh   # SQLite -> JSON
    │   └── util.js             # formatting helpers
    └── ui/
        ├── main.qml            # PlasmoidItem, data source, refresh timer
        ├── CompactRepresentation.qml
        ├── FullRepresentation.qml
        └── StatBlock.qml
```