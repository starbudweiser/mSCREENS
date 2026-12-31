# mSCREENS

🇬🇧 English · 🇫🇷 [Français](#français)

## About

mSCREENS is a macOS app for people who work with several screens, for instance a wide screen next to a portrait one. It is made by Starbudweiser & Claude Code (Anthropic), part of the **DESKTOP MAC TOOLKIT**, MIT license, © 2026 Starbudweiser. Provided as is, without warranty. "About mSCREENS" is in the app menu and in the menu bar icon menu.

It is a companion to [mDESK](https://github.com/starbudweiser/mDESK), which remembers windows and desktop icons. mSCREENS does not do that.

## What it does today

- **Arrangement**: drag the screens to scale (they snap to each other's edges and centre), choose the main screen. A change reverts after 15 seconds unless you keep it.
- **Profiles**: save an arrangement and apply it with one click, or when its screens are connected.
- **Misplaced menus**: on macOS 27, after the active menu bar changes screen, some icons can be drawn in one place while their app believes they are elsewhere, so their menu opens far away. mSCREENS moves the menu bar briefly to resynchronise them. Permission to control the Mac lets it check first and report which icons were off (System & App Protection Override on macOS 27.3 or later, Accessibility before; mSCREENS shows the steps). It cannot close another app's stuck tooltip.
- **Picture and sound**: brightness, contrast, volume and video input over DDC/CI, a software fallback (brightness, extra dimming, warmth) for screens that do not answer, linked brightness, keyboard brightness and volume keys for the screen under the pointer, an on-screen indicator and two daily schedules. A new video input reverts after 15 seconds unless you keep it.
- **Wide and portrait**: pointer crossing at the same physical height, sliding to the nearest edge outside the shared part, optional edge resistance, window zones shown while you drag with ⇧, ⌃⌥→ to send a window to the other screen, and per-app rules applied at launch. Everything is off until you turn it on.
- **Dock and menu bar**: keep the Dock on the main screen (⌥ can be allowed to move it), list tooltips left on screen and relaunch the app at fault, report menu bar icons hidden for lack of room and open their menu from a list (⌃⌥M).
- **Resolutions**: resolution and refresh rate per screen and rotation of secondary screens, reverted after 15 seconds unless you keep them, and stored in profiles. Extra HiDPI modes, virtual screens and switching a screen off are not there yet.
- **Session service**: starts at login, is relaunched by macOS after a crash, and lives in the menu bar, in the Dock, both or neither.
- Automatic updates from GitHub releases (signature and notarization checked). French, English, Spanish and Italian.

Planned: extra HiDPI modes, virtual screens, switching a screen off. Prototype results are in [prototypes/RESULTATS.md](prototypes/RESULTATS.md).

## Documentation

[Presentation](docs/PRESENTATION.md) · [User guide](docs/pdf/mSCREENS-documentation-FR-EN.pdf) · [Interface](docs/pdf/mSCREENS-interface-FR-EN.pdf) · [Design file](docs/pdf/mSCREENS-conception-FR-EN.pdf) (PDF, French and English).

## Build

```bash
swift test
./build.sh dev   # development copy in build/, separate identifier and data
./build.sh       # signs and installs mSCREENS.app
```

Requires macOS 14 or later. Data: `~/Library/Application Support/mSCREENS/profiles.json`.

## Français

mSCREENS s'adresse à qui travaille avec plusieurs écrans, par exemple un large et un portrait. Il gère la disposition (avec retour automatique au bout de 15 secondes sans confirmation), l'image et le son de chaque écran (DDC/CI ou repli logiciel), le passage du curseur et les zones de fenêtres entre un large et un portrait, des profils, la resynchronisation des menus mal placés sous macOS 27 et son lancement en service de session. Il complète mDESK, qui mémorise les fenêtres et les icônes du bureau.

Elle sait aussi garder le Dock sur l'écran principal, signaler les infobulles bloquées et les icônes masquées faute de place.

Les résolutions, les fréquences et la rotation se règlent aussi, avec retour automatique.

À venir : modes HiDPI supplémentaires, écrans virtuels, extinction d'un écran.

## Support / Soutenir

This app is free. If it is useful to you, you can support the project (optional, no reward expected): [GitHub Sponsors](https://github.com/sponsors/starbudweiser).

Cette appli est gratuite. Si elle vous est utile, vous pouvez soutenir le projet (facultatif, sans contrepartie) : [GitHub Sponsors](https://github.com/sponsors/starbudweiser).
