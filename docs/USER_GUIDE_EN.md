# mSCREENS user guide

Version 1.4.4, macOS 14 or later, DESKTOP MAC TOOLKIT.

mSCREENS is for working with several screens, for instance a wide one and a second in portrait. It arranges the screens, sets their picture and sound, eases the move from one to the other and saves it all in profiles. It lives in the menu bar.

## Installation

1. Download the `.zip` of the latest version from the GitHub “Releases” page.
2. Unzip it, then drag `mSCREENS.app` into Applications.
3. On the Service page, allow control of the Mac (see below).
4. Turn on “Start at login” if you want the app always running.

macOS may also ask for Input Monitoring for the brightness and volume keys. The interface is available in French, English, Spanish and Italian.

### Allow control of the Mac

On macOS 27.3 or later, the "Open Settings…" button on the Service page shows the steps in a small panel and opens the "System & App Protection Override" pane.

1. Click +, then mSCREENS under "Recently Requested".
2. Choose "Override System Protections". "Choose Apps" is not enough: mSCREENS could neither guide the pointer nor read the menu bar.
3. Accept each red warning, then click "Allow System & App Protection Override".
4. Enter your password if macOS asks for it.

Before macOS 27.3, turn mSCREENS on in System Settings > Privacy & Security > Accessibility. A permission given before updating to macOS 27.3 stays valid.

## The window

The sidebar opens seven pages: Arrangement, Picture and sound, Resolutions, Wide + Portrait, Menus and Dock, Profiles and Service. The top right shows the service state and the “Reduce to icon” button.

![Arrangement page](img/disposition-en.png)

## Arranging screens

Screens are drawn to scale. Drag one: it sticks to its neighbour's edge and snaps to edges and centre. “Edit” lets you type its position or make it the main screen. “Calibrate” fixes the physical size when a screen reports a wrong one.

“Apply” changes the arrangement, then asks you to confirm. Without an answer within 15 seconds, the previous one comes back.

## Picture and sound

![Picture and sound page](img/image-en.png)

When a screen answers the DDC/CI protocol, mSCREENS drives its hardware. Otherwise it works in software.

| Setting | With DDC | Without DDC |
| --- | --- | --- |
| Brightness | hardware | software |
| Contrast, volume | hardware, if the screen offers them | unavailable |
| Below minimum, warmth | software | software |
| Video input | the inputs the screen reports | unavailable |

- A video input change must be confirmed within 15 seconds, or mSCREENS asks for the previous input again. Some screens stop listening to the Mac after switching: use their buttons in that case.
- Linked brightness keeps the offset between screens, even after hitting 0 or 100.
- “Below minimum” darkens further than the screen allows, without turning it black. “Warmth” reduces blue and a little green. Both effects stop when you pause the service or quit the app.
- The keyboard brightness keys (off at first) act on the external screen under the pointer. Volume acts on the screen only when the Mac's audio output cannot be adjusted. ⇧⌥ gives finer steps.
- Two daily schedules, off at first: 21:00 (brightness 30%, warmth 45%) and 08:00 (brightness 62%, warmth 0%). Click a row to change the time and values.
- An indicator shows briefly at the bottom of the screen adjusted by a key or a schedule.

## Resolutions and rotation

![Resolutions page](img/resolutions-en.png)

Each screen lists its modes, the current one first. A click applies the mode; without an answer within 15 seconds, the previous one comes back. Rotation (0, 90, 180 or 270 degrees) applies to secondary screens, and its confirmation can be turned off. System Settings, under Displays, can also restore the orientation.

The greyed blocks on the page are not available yet.

## Wide + Portrait

![Wide + Portrait page](img/wide-en.png)

Everything is off at first.

- In the “physical size” drawing, drag the portrait screen to its real height on your desk. “Physical alignment” then makes the pointer enter at the same real height.
- “Outside the crossing”: at the top and bottom of the portrait screen, the pointer slides to the nearest edge of the wide one.
- “Edge resistance” asks for a small push, set by “Threshold”, before entering the portrait screen.
- Pick one zone layout for the portrait screen and one for the wide screen. With “Snap” on, drag a window while holding ⇧ and drop it on the zone you want.
- ⌃⌥→ sends the active window to the other screen, into the zone of the same rank.
- “Add…” links a running app to a screen and a zone, applied the next time it launches.

## Menus and Dock

![Menus and Dock page](img/menus-en.png)

On macOS 27 with several screens, a menu bar icon can open its menu far away from itself. mSCREENS detects this when the active screen changes or on wake and moves the menu bar briefly to put the icons back. “Resync menus”, in the panel, does it on demand.

- Dock lock: the Dock stays on the main screen. ⌥ can be allowed to move it.
- Stuck tooltip: it is reported. “Relaunch” quits and reopens its app, the only way to close it.
- Hidden icons: their number shows on the page and in the panel. ⌃⌥M lists them and opens their menu, if macOS allows it.

## Profiles

![Profiles page](img/profiles-en.png)

“Save the current state” keeps the arrangement, main screen, resolutions and rotation, brightness, contrast, volume, inputs, zones, pointer settings and the Dock lock. A profile can apply itself when its screens connect (one automatic profile per set of screens). Windows and desktop icons are not stored: that is what mDESK does.

## Service and panel

A click on the menu bar icon opens the panel: sliders per screen, profiles, menu correction and pause. A right-click opens a short menu.

![Panel](img/panneau-en.png)

On the Service page you choose the presence (menu bar, Dock, both or no icon), start at login and relaunch after a crash. With no icon, launching mSCREENS again opens the window. Updates are checked daily on GitHub, with optional automatic installation.

⌃⌥⎋ pauses corrections, keys, schedules and software effects.

## Troubleshooting

| What you see | What to do |
| --- | --- |
| “Check DDC” | Turn on DDC/CI in the screen's menu, try another cable or port. Brightness still works in software. |
| Keys do nothing | Check the permission to control the Mac and the keys switch. |
| Menu still misplaced | Run “Resync menus”. |
| Pointer gets in the way | Pause the service (⌃⌥⎋) or turn the crossing settings off. |
| Window misses the zone | Check the permission to control the Mac and hold ⇧ until you drop. |
| The Dock still moves | Check the permission to control the Mac, and that ⌥ is not held. |
| Odd colours | Pause the service or set warmth back to 0. |

## License

mSCREENS is free, under the MIT license, provided as is and without warranty. You can support the project on [GitHub Sponsors](https://github.com/sponsors/starbudweiser); it is optional.
