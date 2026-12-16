<p align="center"><img src="shell/assets/mark.svg" width="96" alt=""></p>

# Opaline

A Linux distro that's mostly about looking good. Under the hood it's plain
Fedora (the atomic, image-based kind), so updates and drivers are boring in the
best way. On top sits a light, frosted glass desktop: open apps along the top,
controls and pinned apps along the bottom, and everything else one key away.

Named after opal glass, the milky, slightly see-through kind. That's the look.

<picture>
  <source srcset="site/img/hero-dark.webp" media="(prefers-color-scheme: dark)">
  <img src="site/img/hero-light.webp" width="800" alt="The Opaline desktop: a big clock and the weather in the top corner, the Music app playing Night Ferry by Low Tide Radio, and the dock along the bottom showing what's playing.">
</picture>

**[Download the latest release](../../releases/latest)**, free, with a new version every Monday.

## Yes, it's vibe coded

Nearly all the code in here was written by an AI (Claude) while I steered: I
said what I wanted, tried it, said what was off, and went around again. I
drew the logo myself in Figma. The rest, I mostly didn't type.

If that puts you off, fair enough. But you're probably already running plenty
of AI-written code: in 2025 Microsoft's CEO said 20 to 30 percent of the code
in Microsoft's repos is written by AI now, and that's the company that makes
Windows.

## What's in it

- **Hyprland** as the compositor, for real GPU blur and springy animations.
- **A shell written in QML** (Quickshell) for the top bar, the dock, the
  app grid, notifications, settings and the lock screen.
- **Quick settings that bubble out of the screen edge.** Push your cursor
  against the right edge and pull. It stretches like a drop of water and pops
  into the panel. Let go early and it snaps back.
- **A proper Settings window** (Super + I) with a searchable sidebar: Wi-Fi,
  Bluetooth, appearance and wallpapers, desktop and dock, displays, sound,
  notifications, mouse and touchpad, keyboard, power, printers, accounts,
  date and time, updates, shortcuts, advanced and about.
- **Any accent color.** Nine presets or any hex code. GNOME apps follow along.
- **Light or dark.** Or Auto, which goes dark at 9 pm and back at 7 am. Apps
  follow along through the usual GNOME switches. The built-in wallpapers have
  night versions: same waves, drawn on a dark sky in your palette's color.
- **Night light** that warms the screen after sunset, including in a VM,
  where it falls back to a screen shader because virtual GPUs can't do the
  usual color trick.
- **Window buttons that are Opaline's own**: close, minimize and full size on
  every app. Three soft pebbles that swell a little when you point at them,
  on the left or the right (Settings > Desktop). Minimize works for real: Hyprland is patched
  (`patches/hyprland/`) so an app's own button reaches it, and the window
  waits off-screen until you click its dock icon or Alt+Tab to it.
- **Auto-arrange.** Windows float freely by default. Flip the switch and they
  tile themselves into place. Super + arrows snaps them to halves.
- **Mouse and touchpad that feel how you like**: pointer speed and
  acceleration, scroll speed, natural scrolling, tap to click, left-handed,
  a pointer size slider from tiny to "you will never lose this one again",
  and a switch that turns smooth scrolling off everywhere
  (Hyprland gets plain wheel notches, Firefox stops gliding).
- **Desktop widgets**: a big clock, the date and the weather in a top corner,
  and the same in the dock if you like. The dock has a size slider. Clocks are
  12-hour with a little AM/PM unless you flip it to 24. Weather comes from Open-Meteo (free,
  no account); it only ever sends the city name.
- **Weather**, a window that's the sky outside: a sun with slow rays when it's
  clear, clouds drifting past when it isn't, fog, lightning, stars at night.
  Rain splashes off the icons and the big temperature, and snow piles up on
  them and melts once it stops. The next 24 hours, the week, and the details
  (feels like, wind, humidity, UV, pressure, sunrise) with a note on each that
  says what it means for you. Click the city to change it.
- **Music**, for everything in your Music folder: albums with their covers,
  songs, artists, search across all of it, shuffle, repeat, gapless playback.
  The player bar takes on the color of the cover. It keeps playing when you
  close the window, and the dock and the media keys (even while locked)
  still reach it, since it speaks MPRIS. Open a song from Files and it plays it, library
  or not. The engine is a small Python + GStreamer program
  (`/usr/libexec/opaline/music`); the window is QML like the rest.
- **Your own pictures**: wallpapers and profile pictures from your Pictures,
  Downloads or Desktop folders, next to the four built-in wallpapers.
- **The stuff you'd miss otherwise**: Alt+Tab, clipboard history
  (Super+Shift+V), an emoji picker (Super+.), battery warnings, an admin
  password prompt in the same glass as everything else.
- **Notices when something breaks**, in words a person would use: an app
  crashed, a background service gave up, the disk is full, memory ran out.
  A small AI that runs on the computer itself (Qwen2.5 1.5B through
  llama.cpp) writes the notice, and Explain says what to try. If its wording
  is clumsy, Say it differently asks again. No account, no API key, nothing
  sent anywhere. It loads during the boot animation (`opaline-ai.service`,
  about 1.2 GB of memory), so boot takes a few seconds longer and the answer
  is ready by the time anything goes wrong. Plain stuff like Wi-Fi dropping
  gets a plain, prewritten notice. It doesn't read raw stack traces (small models
  make things up from those); Opaline reads the trace and hands it the facts.
- **A login screen and first-time setup.** A fresh install boots into a
  hidden setup account that asks your name, Wi-Fi, time zone and favorite
  color, makes your account, then hands you to the login screen with it picked.
  Setup runs once per computer, ever; after that the setup account can't do a
  thing.
- **Sounds**, synthesized from scratch in `art/sounds.py`: a login chime,
  notifications, the volume tick, plug and unplug. Switch them off in Settings.
- **A boot screen** where the logo's two panes spin apart and drift back in
  while it starts, then snap together once it's ready. Setup and the
  installer pick up the same animation.
- **A soft, rounded delta cursor**, plus matching shapes for text, resize and
  the rest.
- **No stock art.** The wallpapers, cursors, icons and sounds are all made by
  code in this repo (`art/`, `system/usr/share/icons/`, `shell/assets/`). The
  logo is the one exception: `shell/assets/mark.svg`, drawn by hand. Swap
  that one file and the dock, boot screen, Settings and terminal logo all
  follow.

## Layout

```
Containerfile          the whole OS, as a container image
shell/                 the desktop shell (QML)
system/                files dropped into / (Hyprland config, session, defaults)
art/                   wallpaper, cursor, sound and avatar generators, run at build time
live/                  the live USB: installer session on top of the OS
build/                 scripts to build and test on a Mac
site/                  the website: one static page, no build step (preview with `python3 -m http.server -d site`)
../mockup/             desktop-light.html is the design everything matches
```

## Building it

You need Linux to build a Linux image, so on a Mac `build/vm.sh` boots a small
Fedora VM to do it in (Apple Silicon, QEMU from Homebrew).

```bash
build/vm.sh start     # once; sets the builder up
build/image.sh        # builds the OS and a test disk: out/opaline.qcow2
```

Then pick how to try it:

```bash
build/utm.sh          # in UTM, with the GPU: smooth, blur works. Use this one.
build/run.sh          # in plain QEMU: no GPU, so it's slow and the blur is off
```

The test disk logs straight in as `tester` (password `glass`; see
`build/bib-config.toml`). To see first-time setup instead, `build/oobe.sh --utm`
hands UTM a copy with the test account wiped, like a brand new computer
(`build/oobe.sh` alone does the same in a QEMU window).

Once the UTM VM exists, `build/utm.sh` won't touch its disk again, so set it up
and live in it. `UTM_FRESH=1` in front of either command starts it over from
scratch, and everything inside is gone.

On Linux you can skip the VM and run the `podman build` and
`bootc-image-builder` steps from `build/image.sh` directly.

## Putting it on a laptop

Grab the ISO from the [latest release](../../releases/latest): `x86_64` for
pretty much any laptop or desktop (Intel or AMD), `aarch64` for ARM machines
and VMs on an Apple Silicon Mac.

The live USB boots straight into Opaline, so you can poke around before
committing. A glass card offers to install it; close it to just try things,
and "Install Opaline" in the app grid brings it back. Installing asks which
disk (it names what's on it before erasing anything), offers to encrypt it
with the laptop's TPM chip, and restarts into first-time setup.

The release ISOs download Opaline as they install (about 2 GB), so the
laptop needs Wi-Fi or a cable; the installer asks you to get online first if
you aren't. That's what gets them under GitHub's 2 GB file limit, and every
install gets the newest version. An ISO you build yourself carries Opaline on
the stick instead (about 4.5 GB) and installs with no internet at all.
The live session itself leaves out the AI model to save space, so Explain
there shows Opaline's own notes; the installed system has the model.

Flash it to a USB stick with [Fedora Media Writer](https://fedoraproject.org/workstation/download)
or balenaEtcher and boot from it (usually F12, F2 or Esc at power-on). It's
UEFI-only, which is every laptop from the last decade, and Secure Boot can stay
on. Intel and AMD graphics work out of the box. NVIDIA only gets the
open-source driver for now, which Hyprland doesn't love, so a laptop with
Intel or AMD graphics is the way to go.

Chromebooks are the exception: out of the box they only boot ChromeOS. Turn
on developer mode and put UEFI firmware on it with
[MrChromebox's firmware utility](https://mrchromebox.tech) (check that your
model is supported there first), and then it boots the stick like any other
laptop. The keyboard's Search key is Super. Sound on some Chromebook models
needs extra work under any Linux.

To build the ISO yourself:

```bash
brew install vfkit                                 # once
BUILDER=rosetta ARCH=x86_64 build/live.sh          # -> out/opaline-live-x86_64.iso
```

`BUILDER=rosetta` builds in a second VM that runs x86_64 programs through
Rosetta, which is many times faster than the default builder's emulation. Add
`ONLINE=1` for the small kind that downloads Opaline while it installs.

To try the installer in a VM first: `build/live.sh`, then `LIVE=1
build/run.sh` boots the stick next to an empty disk, and `INSTALLED=1
build/run.sh` boots what got installed.

## Updates

Installed systems check for a new version every few hours and download it in
the background. Nothing changes until you restart, and nothing restarts on its
own. Settings > Updates says when one's waiting. An update swaps the whole
system at once, so if one goes wrong, the previous version is still in the
boot menu.

They come from the same place the installer downloads from:
`ghcr.io/<you>/opaline:latest`, worked out from the GitHub repo this is
pushed to (or `OPALINE_IMAGE`, if you set it when building).

## Releasing

New versions go out on Mondays and are named for the day: 2026.12.07.

```bash
gh auth login --scopes write:packages            # once
OPALINE_VERSION=2026.12.07 build/release.sh
```

That builds Opaline for x86_64 and ARM on the Rosetta builder (so it needs
`brew install vfkit` too), pushes the system to ghcr.io (which
is what installed computers update from), and makes a GitHub release with
both ISOs and their checksums. It refuses to run with uncommitted changes, so
a release is always exactly what's in git. The very first time, GitHub makes
the image private; the script stops and gives you the link to flip it to
public. Then run it again with `REUSE_ISOS=1` in front, which skips the hour
of building as long as nothing that goes into the system changed since.

## Testing it

`build/check.sh` runs inside the builder (`build/vm.sh sync && build/vm.sh ssh
opaline/build/check.sh`) and checks the Hyprland config, the QML, the scripts
and the desktop files.

`build/smoke.sh` drives a real session: boot one with
`RUN_NAME=smoke build/run.sh --headless`, then `RUN_NAME=smoke build/smoke.sh`.
It checks the session over SSH, then clicks through the grid, notifications,
every Settings page, dark mode, the clipboard and emoji pickers, Alt+Tab, the
admin prompt, the lock screen and logging out and back in, and saves
screenshots to `out/smoke/`. `build/smoke-setup.sh` does the same for
first-time setup. `build/run.sh --ssh` gets you a shell in a running test VM.

To see a weather that isn't happening, run
`qs -p /usr/share/opaline/shell ipc call weather sky rain` in the VM (also
`clear`, `night`, `partly`, `partlyNight`, `cloudy`, `fog`, `drizzle`, `snow`,
`storm`); `sky ""` goes back to the real one.

### Pretend radios in VMs

A VM has a network cable and nothing else, so in a VM Opaline makes up the
rest. `opaline-vm-wifi` creates a virtual Wi-Fi card (mac80211_hwsim), tucks
the real network card into its own namespace behind a little access point
called "Mac Next Door", and joins it, so the desktop sees Wi-Fi with signal
bars instead of "Wired". SSH into the VM still works; port 22 is forwarded
through. `opaline-vm-bluetooth` adds a virtual Bluetooth adapter. Both check
`ConditionVirtualization=vm` and step aside if real hardware turns up. UTM
VMs get a virtio sound card from `build/utm.sh`.

## Slow machines

If there's no real GPU (EGL says it's rendering with llvmpipe), Opaline turns
on low-power mode by itself: lighter blur and no shadows. Force it either way
with `OPALINE_LITE=1` or `OPALINE_LITE=0` in the session's environment.

## Keys

| Keys | Does |
| --- | --- |
| Super | app grid |
| Alt + Tab | switch windows |
| Super + ← / → | snap a window to the left or right half |
| Super + ↑ / ↓ | fill the screen / put it back |
| Super + Alt + arrows | focus the window that way |
| Super + Shift + V | clipboard history |
| Super + . | emoji |
| Super + , | quick settings |
| Super + I | settings |
| Super + S | screenshot an area (Shift for the whole screen; Print Screen works too) |
| Super + Return | terminal |
| Super + E | files |
| Super + Q | close window |
| Super + F | fullscreen |
| Super + M | minimize (its dock icon brings it back) |
| Super + V | float/tile this window |
| Super + L | lock |
| Super + 1-9 | workspaces |

## Making it yours

- Pull the right edge of the screen (or Super + ,) for Quick settings: Wi-Fi,
  sound, accent, dark mode. Everything else (mouse, keyboard, wallpaper,
  desktop widgets, accounts, time zone) is in the Settings window, Super + I.
- Settings live in `~/.config/opaline/settings.json`. Settings writes it, and
  you can edit it by hand too. The shell picks up changes live.
- Hyprland tweaks go in `~/.config/opaline/hypr/user.lua`. It's loaded last,
  so it wins.
- GTK tweaks go in `~/.config/gtk-4.0/gtk.css`. Don't edit `opaline.css`
  next to it; it gets rewritten whenever you change the accent.

## Not done yet

There's no GRUB theme (you only see it if you hold Esc while it starts), snapping is
keyboard-only for now (no dragging a window to the edge), and the live USB
only boots on UEFI machines. Windows and Android app support and the
"this one's made for Mac" helper are planned but not started.
