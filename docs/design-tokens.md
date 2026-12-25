# Lunaria design tokens

Source: Figma file `zzlV3Y71DCsapKzcppOEkP`, read offline (spec dumps of Files window 248:305, taskbar 248:283, control centre 278:6, New Tag dialog 233:116, system dialog 356:9, Switch component 849:25). Figma px = logical px (design canvas 1824x1116). All values live in `blood/kit/theme.blood`. App windows, cards and dialogs are then drawn at `kit.DENSITY` (24/29) of these sizes, so that the 29 px window corner is 24 px on screen; text never goes below `kit.T_LEAST`.

## Type
DM Sans (variable, `assets/fonts/DMSans-VF.ttf`, loaded by `blood/kit/text.blood`); mono = JetBrains Mono. Default weight Medium, SemiBold for emphasis (`kit.STRONG`), Bold for dialog headings.
Scale: 12 / 14 (secondary) / 18 (labels, status) / 21 (sidebar, body) / 22 (title bar) / 32 / 131 (lock clock).

## Colour
| Token | Value | Source |
|---|---|---|
| accent | #007FFF | selected sidebar row |
| accentTop/Bottom | #60A5FF to #4781FF | primary buttons, sliders, toggle (#609FFF to #476CFF) |
| accentSysTop/Bottom | #21AAFF to #006FFF | system dialog primary button |
| windowGlass | #F6FBFF @0.80 | window frame |
| windowBg, sidebarBg, panelBg, dialogBg | #F5F8FB | panels |
| surface | #FFFFFF | title bar pills, cards |
| surfaceAlt | #1C1C1C @0.10 | text field, hover |
| buttonNeutral | #1C1C1C @0.15 | Cancel |
| text | #1C1C1C | |
| textMuted | #1D1D1D @0.50 | "Favorites", "Tags" |
| taskbarBg / glassDark | #000 @0.70 | taskbar, control centre, system dialog |
| glassStroke / glassTile / glassTileStroke | #FFF @0.42 / 0.30 / 0.25 | |
| glassTrack | #000 @0.42 | slider track |
| tag colours | #F32F23 #F38800 #F2BF00 #30D158 #0A84FF #BF5AF2 | |

## Radius / size
window 29, panel 24, content 18, card 15, tile 12, taskbar 23, control (selected row) 9, small (thumbnail) 6. Title bar 44, sidebar 230 wide with 6px frame padding and 18px inner padding, rows 28 (selected 40), icons 22/27/32, taskbar 82 high at 15px margin, switch 67x30, slider track 15 / knob 25.

## Shadow / blur
Window shadow r68 spread 2 @0.13; taskbar/control centre r9 y3 spread 2 @0.25; background blur radius 12 (dialogs 68). Drawn by the compositor for layer surfaces/windows.

## Dialog scale
`233:116` and `356:9` are drawn about 1.9x and 1.4x larger than 1:1 UI; the kit's `Ui.dialog` and `Ui.button` use the 1:1 equivalents (button text 21, height 52).
