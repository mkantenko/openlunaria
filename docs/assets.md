# Asset manifest

All files were exported offline from the Figma file (`zzlV3Y71DCsapKzcppOEkP`); the second column is the Figma node guid.

## Tinting UI icons

`assets/icons/ui/*.svg` are single-colour (black) vectors. Tint them in QML with `LIcon` (Lunaria.Ui):

```qml
LIcon { name: "material-symbols-wifi-rounded"; size: 22; color: Theme.colors.onDark }
```

`LIcon` draws the SVG into a hidden `Image` and paints it through `MultiEffect` (`brightness: 1`, `colorization: 1`, `colorizationColor: color`). A transparent `color` shows the image untouched (use that for coloured app-icon PNGs). `name` resolves to `assets/icons/ui/<name>.svg` via `Theme.icon(name)`. Qt's software scene graph cannot run MultiEffect: previews need `QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl`.

Known quirks: `folder-recents.svg` and `material-symbols-folder-outline-rounded.svg` are hand-drawn (the Figma export doubles "inside" strokes). Other stroke-based icons (lucide, window controls) are centre-stroked and render correctly.

## Wallpapers (`assets/wallpapers/`)

| File | Figma |
|---|---|
| default.png (the image fill of the desktop, 1920x1080, original PNG) | 248:282 / image hash 6bbb7997 |
| codename-text-generic.jpg (frame rendered at 1x) | 395:581 |
| codename-text-contrast.jpg (frame rendered at 1x) | 395:592 |
| codename-text-sky.jpg (frame rendered at 1x) | 395:603 |
| codename-text-dreamy.jpg (frame rendered at 1x) | 1106:21 |
| abstraction-greenish.jpg (frame rendered at 1x) | 395:614 |
| abstraction-purple.jpg (frame rendered at 1x) | 1166:1103 |
| abstraction-greenish-dark.jpg (frame rendered at 1x) | 798:1281 |
| abstraction-blue.jpg (frame rendered at 1x) | 395:620 |
| abstraction-blue-dark.jpg (frame rendered at 1x) | 395:626 |
| abstraction-pink-blue-hue.jpg (frame rendered at 1x) | 395:632 |
| abstraction-pink-blue-hue-dark.jpg (frame rendered at 1x) | 1166:1088 |
| clouds-evening.jpg (frame rendered at 1x) | 909:133 |
| clouds-sunny.jpg (frame rendered at 1x) | 918:3541 |
| clouds-stargazing.jpg (frame rendered at 1x) | 918:1784 |
| ethereal-cylinders.jpg (frame rendered at 1x) | 919:6176 |
| ethereal-mount.jpg (frame rendered at 1x) | 920:7278 |
| ethereal-bokeh.jpg (frame rendered at 1x) | 925:7483 |
| ethereal-stellardrawn.jpg (frame rendered at 1x) | 925:7619 |
| ultraglass-dark-default.jpg (frame rendered at 1x) | 956:16 |

Ultraglass colour variants are not exported: they are a grey image blended with a gradient and the offline renderer ignores the blend mode. `ultraglass-dark-default.jpg` is the base look.

## App icons (`assets/icons/apps/*.png`, 1024x1024)

First Parties icon frames (rendered at 2x). `launcher.png` is the taskbar launcher crescent (raster, 990x990, node 248:285).

| File | Figma |
|---|---|
| app-installer.png | 488:471 |
| app-store.png | 488:502 |
| notes.png | 488:510 |
| screen-capture.png | 488:536 |
| trash.png | 488:557 |
| settings.png | 488:562 |
| unknown.png | 930:15 |
| files.png | 488:569 |
| photos.png | 488:575 |
| camera.png | 488:594 |
| clock.png | 488:639 |
| mail.png | 488:649 |
| weather.png | 488:655 |
| terminal.png | 488:665 (Figma "Console") |
| videos.png | 488:686 |
| calculator.png | 488:696 |
| music.png | 488:717 |
| font.png | 488:728 |
| task-manager.png | 488:741 |
| launcher.png | 248:285 |

## Logos (`assets/logos/`)

| File | Figma |
|---|---|
| glyph.svg (black crescent+star, tintable) | 395:1146 (background removed) |
| glyph-light.svg (white) | 395:1132 |
| glyph-mint.svg (white moon, mint star) | 395:1139 |
| wordmark-on-dark.svg | 395:1109 |
| wordmark-on-light.svg | 515:175 |

## UI icons (`assets/icons/ui/`)

Named after the Iconify name in the layer name (`:` becomes `-`).

| File | Figma |
|---|---|
| akar-icons-discord-fill.svg | 1269:1133 |
| akar-icons-info-fill.svg | 1149:788 |
| akar-icons-tiktok-fill.svg | 1269:1137 |
| ant-design-setting-filled.svg | 1220:455 |
| ant-design-youtube-filled.svg | 1269:1135 |
| at-icons-checkmark.svg | 1166:886 |
| at-icons-cross.svg | 1075:48 |
| at-icons-font.svg | 553:1449 |
| basil-apps-solid.svg | 729:247 |
| bi-twitter-x.svg | 1269:1131 |
| bitcoin-icons-globe-filled.svg | 1238:266 |
| boxicons-capture-filled.svg | 1339:551 |
| boxicons-motion-alt-filled.svg | 1149:1224 |
| boxicons-terminal-filled.svg | 708:2 |
| bx-wifi-2.svg | 553:1931 |
| bxs-time-five.svg | 1323:70 |
| carbon-shrink-screen-filled.svg | 1114:187 |
| clarity-hard-disk-solid.svg | 553:1916 |
| dinkie-icons-file-graphics-small-filled.svg | 875:637 |
| eva-color-picker-fill.svg | 1323:61 |
| f7-gamecontroller-fill.svg | 553:2492 |
| fa7-solid-file-import.svg | 1114:180 |
| famicons-notifications.svg | 507:105 |
| famicons-warning.svg | 804:441 |
| flowbite-users-solid.svg | 697:771 |
| fluent-backspace-16-filled.svg | 1173:3589 |
| fluent-blur-16-filled.svg | 1149:1683 |
| fluent-emoji-high-contrast-cross-mark.svg | 1173:3598 |
| fluent-record-12-regular.svg | 270:1362 |
| fluent-scale-fit-16-filled.svg | 1149:1664 |
| fluent-screenshot-16-filled.svg | 574:367 |
| fluent-text-percent-16-filled.svg | 1138:1418 |
| gravity-ui-fingerprint.svg | 553:1410 |
| gravity-ui-volume-fill.svg | 553:1398 |
| gravity-ui-volume-low-fill.svg | 553:1387 |
| healthicons-no-24px.svg | 395:2420 |
| hugeicons-cellular-network.svg | 553:1926 |
| ic-baseline-draw.svg | 507:91 |
| ic-baseline-power.svg | 507:84 |
| ic-round-do-disturb-on.svg | 574:361 |
| ic-round-do-not-disturb-on.svg | 1076:329 |
| ic-round-nfc.svg | 553:1412 |
| ic-twotone-plus-minus-alt.svg | 1173:3619 |
| icon-park-solid-install.svg | 1149:1342 |
| icon-park-solid-thunderbolt.svg | 553:1939 |
| iconamoon-restart.svg | 804:160 |
| iconamoon-search-bold.svg | 507:38 |
| iconmind-corner-radius-outline-bold.svg | 1220:561 |
| iconoir-face-id.svg | 553:1407 |
| iconoir-network-solid.svg | 507:47 |
| iconoir-sound-min-solid.svg | 507:74 |
| ion-accessibility.svg | 805:918 |
| lock-screen.svg | 804:179 |
| lsicon-setting-filled.svg | 553:1830 |
| lucide-alarm-clock.svg | 1173:4113 |
| lucide-check.svg | 384:40 |
| lucide-chevron-right.svg | 574:25 |
| lucide-edit-2.svg | 1173:4247 |
| lucide-globe-2.svg | 1173:4104 |
| lucide-hourglass.svg | 1173:4131 |
| lucide-plus.svg | 680:364 |
| lucide-power.svg | 697:785 |
| lucide-search.svg | 395:2686 |
| lucide-sun-medium.svg | 574:345 |
| lucide-timer.svg | 1173:4122 |
| lucide-volume-2.svg | 574:350 |
| lucide-x.svg | 798:915 |
| mage-users-fill.svg | 553:1967 |
| majesticons-battery.svg | 248:299 |
| majesticons-eye.svg | 697:782 |
| majesticons-file.svg | 553:1976 |
| majesticons-usb.svg | 553:1920 |
| material-symbols-add-rounded.svg | 798:886 |
| material-symbols-alarm-rounded.svg | 553:1984 |
| material-symbols-arrow-back-2-rounded.svg | 248:256 |
| material-symbols-cards-outline-rounded.svg | 248:263 |
| material-symbols-computer-rounded.svg | 553:1431 |
| material-symbols-dark-mode.svg | 1169:1862 |
| material-symbols-deployed-code-update-rounded.svg | 1149:1335 |
| material-symbols-do-not-disturb-on.svg | 1169:1730 |
| material-symbols-hard-disk-rounded.svg | 553:1906 |
| material-symbols-headphones-rounded.svg | 553:1379 |
| material-symbols-home-rounded.svg | 553:1991 |
| material-symbols-lock.svg | 853:224 |
| material-symbols-menu-rounded.svg | 507:41 |
| material-symbols-monitor-rounded.svg | 553:1433 |
| material-symbols-more-horiz.svg | 248:267 |
| material-symbols-pause-rounded.svg | 845:324 |
| material-symbols-refresh-rounded.svg | 844:154 |
| material-symbols-sell-outline.svg | 248:265 |
| material-symbols-share.svg | 553:1978 |
| material-symbols-shield-rounded.svg | 553:2059 |
| material-symbols-wifi-rounded.svg | 248:295 |
| mdi-accounts.svg | 507:119 |
| mingcute-airplane-fill.svg | 553:1982 |
| mingcute-github-fill.svg | 731:3087 |
| mingcute-location-fill.svg | 395:2427 |
| mingcute-mic-fill.svg | 553:1383 |
| mingcute-user-info-fill.svg | 553:1972 |
| mingcute-youtube-fill.svg | 731:3097 |
| mynaui-terminal-solid.svg | 553:1970 |
| pajamas-preferences.svg | 1138:1373 |
| power-off.svg | 804:236 |
| ri-brush-fill.svg | 553:1439 |
| ri-discord-fill.svg | 731:3093 |
| ri-search-fill.svg | 507:112 |
| solar-bluetooth-bold.svg | 507:58 |
| solar-book-bold.svg | 553:1451 |
| solar-calculator-bold.svg | 553:1447 |
| solar-earth-bold-duotone.svg | 563:912 |
| solar-keyboard-bold.svg | 553:1955 |
| solar-monitor-bold.svg | 507:65 |
| solar-play-bold.svg | 1127:39 |
| solar-share-bold.svg | 565:1946 |
| solar-skip-next-bold.svg | 1127:162 |
| solar-star-bold-duotone.svg | 553:2076 |
| solar-user-bold.svg | 553:2039 |
| stash-version.svg | 731:1116 |
| streamline-controller-1-solid.svg | 553:1953 |
| streamline-flex-iphone-remix.svg | 553:1933 |
| streamline-usb-drive-solid.svg | 553:1924 |
| tabler-apps-filled.svg | 507:98 |
| tabler-arrow-up.svg | 844:175 |
| tabler-mail-filled.svg | 731:3103 |
| tabler-mouse-filled.svg | 553:1957 |
| tabler-photo-filled.svg | 553:1965 |
| uis-grid.svg | 395:2675 |
| weui-arrow-filled.svg | 1173:3109 |
| weui-back-filled.svg | 849:132 |
| window-close.svg | 248:457 |
| window-maximize.svg | 248:450 |
| window-minimize.svg | 248:448 |
| folder-recents.svg | 248:135 (hand-drawn) |
| material-symbols-folder-outline-rounded.svg | 248:317 (hand-drawn) |
