# Lunaria design tokens

Source: Figma file `zzlV3Y71DCsapKzcppOEkP`. The file has no variables or styles.

**Status: partial.** The Figma MCP hit its Starter-plan tool-call limit part-way
through task D1, so layer-level reads (`get_design_context`) were never possible.
Every value below was measured from pixels of the flattened screenshots in
`shots/` (about 1:4 scale), or is a placeholder marked *estimated*. Re-check
the *estimated* rows against Figma once the limit resets.

| Token | Value | Source |
|---|---|---|
| colors.accent | `#007FFF` | measured: selected sidebar row, Clock (frame in `248:10`) |
| colors.accentText | `#FFFFFF` | estimated (text on accent) |
| colors.windowBg | `#F5F8FB` | measured: Files, Notes, Calculator, Clock window bodies (`248:10`) |
| colors.sidebarBg | `#F5F8FB` | measured: Clock sidebar (`248:10`) |
| colors.surface | `#FFFFFF` | measured: Clock content pane (`248:10`) |
| colors.surfaceAlt | `#EDF4FA` | measured: slightly darker tint inside windows |
| colors.text | `#1B232B` | estimated (text too small to sample) |
| colors.textMuted | `#6B7580` | estimated |
| colors.divider | `#DDE5EC` | estimated |
| colors.taskbarBg | `#2D3E4D` | measured: taskbar, several frames; Figma bar is translucent over blur, this is the composite |
| colors.taskbarText | `#FFFFFF` | measured by eye |
| colors.panelBg | `#F5F8FB` | estimated, same as windowBg |
| colors.danger / success / warning | `#FF3B30` / `#34C759` / `#FF9500` | estimated (Files tag dots are red/orange/yellow; Calculator `=` is orange) |
| radius.window 16, card 12, control 8, pill 999, small 6 | | estimated (corners too small to measure) |
| space.xs..xl | 4, 8, 12, 16, 24 | estimated |
| font.family | Inter | estimated (installed `rsms-inter-fonts`) |
| font.mono | JetBrains Mono | spec: Terminal note in `248:10` |
| font sizes 11/12/14/18/28, clock 64 | | estimated |
| shadow | `#40000000`, radius 32, offsetY 8 | estimated |
| motion fast/normal/slow | 120/200/320 ms, OutCubic | estimated |

## Assets exported

App icons, PNG 1024x1024 (2x of the 512 frames), transparent, from section
`395:439` > Icons > First Parties (`488:470`):

| File | Node |
|---|---|
| `assets/icons/apps/files.png` | `488:569` |
| `assets/icons/apps/music.png` | `488:717` |
| `assets/icons/apps/calculator.png` | `488:696` |
| `assets/icons/apps/photos.png` | `488:575` |
| `assets/icons/apps/settings.png` | `488:562` |
| `assets/icons/apps/notes.png` | `488:510` |
| `assets/icons/apps/clock.png` | `488:639` |

## Not done (blocked by the Figma rate limit)

- App icons: Terminal/Console `488:665`, Weather `488:655`, and extras
  (Trash `488:557`, Mail `488:649`, Camera `488:594`, Videos `488:686`).
- Launcher/Lunaria logos (section `395:2244`, Isotipo `395:1139`, Imagotipo `395:1109`).
- System icons (section `395:1027` "Mimetype": wifi `553:2048`, volume
  `553:1398`, battery `553:1370`, bluetooth `553:2042`, power, etc.).
- Wallpapers (section `395:580`; the light default is probably in "Text"
  `395:727`, e.g. `codename_nxt_text_generic` `395:581`).
- Figma access was re-tried in the fix pass and is still blocked by the same
  Starter-plan limit, so none of the assets above, nor the layer-level values,
  could be fetched. No Figma token is available for the REST API.
- Layer-level token verification (fonts, radii, shadows).

## compositor.toml

`config/compositor.toml` `[[layer_rule]]` radii stay 16 (= `radius.window`) and
a `[decoration]` section (`radius 16`, `shadow_radius 32`, `shadow_offset_y 8`,
`shadow_color #40000000`) mirrors `Theme.radius.window` and `Theme.shadow`. All
are *estimated* like the Theme values; change both together once Figma is readable.

## Verification

Re-run in the fix pass: `qmllint -I ui ui/Lunaria/Ui/Theme.qml` is clean
(`/usr/lib64/qt6/bin/qmllint`, not on PATH), and `qml -I ui` prints
`#007fff 16 true` for accent, radius.window and the easing check.
`Theme` singleton instantiated from QML with `qml -I ui` (offscreen): the
`Lunaria.Ui` import resolves, `Theme.colors.accent`, `Theme.radius.window` and
`Theme.motion.easing === Easing.OutCubic` read back as expected.
