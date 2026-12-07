<p align="center"><img src="shell/assets/mark.svg" width="96" alt=""></p>

# Opaline

A Linux distro that's mostly about looking good. Under the hood it's plain
Fedora (the atomic, image-based kind), so updates and drivers are boring in the
best way. On top sits a light, frosted glass desktop: open apps along the top,
controls and pinned apps along the bottom, and everything else one key away.

Named after opal glass, the milky, slightly see-through kind. That's the look.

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
  follow along through the usual GNOME switches.
- **Auto-arrange.** Windows float freely by default. Flip the switch and they
  tile themselves into place. Super + arrows snaps them to halves.
- **Mouse and touchpad that feel how you like**: pointer speed and
  acceleration, scroll speed, natural scrolling, tap to click, left-handed,
  pointer size, and a switch that turns smooth scrolling off everywhere
  (Hyprland gets plain wheel notches, Firefox stops gliding).
- **Desktop widgets**: a big clock, the date and the weather in a top corner,
  and the same in the dock if you like. Weather comes from Open-Meteo (free,
  no account); it only ever sends the city name.
- **Your own pictures**: wallpapers and profile pictures from your Pictures,
  Downloads or Desktop folders, next to the four built-in wallpapers.
- **The stuff you'd miss otherwise**: Alt+Tab, clipboard history
  (Super+Shift+V), an emoji picker (Super+.), battery warnings, an admin
  password prompt in the same glass as everything else.
- **A login screen and first-time setup.** A fresh install boots into a
  hidden setup account that asks your name, Wi-Fi, time zone and favorite
  color, makes your account, then hands you to the login screen with it picked.
  Setup runs once per computer, ever; after that the setup account can't do a
  thing.
- **Sounds**, synthesized from scratch in `art/sounds.py`: a login chime,
  notifications, the volume tick, plug and unplug. Switch them off in Settings.
- **A boot screen** where the logo hops across the screen until it's ready.
- **A soft, rounded delta cursor**, plus matching shapes for text, resize and
  the rest.
- **No stock art.** The wallpapers, cursors, icons and logo are all drawn by
  code in this repo (`art/`, `system/usr/share/icons/`, `shell/assets/`).

## Layout

```
Containerfile          the whole OS, as a container image
shell/                 the desktop shell (QML)
system/                files dropped into / (Hyprland config, session, defaults)
art/                   wallpaper, cursor, sound and avatar generators, run at build time
live/                  the live USB: installer session on top of the OS
build/                 scripts to build and test on a Mac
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

On Linux you can skip the VM and run the `podman build` and
`bootc-image-builder` steps from `build/image.sh` directly.

## Putting it on a laptop

The live USB boots straight into Opaline, so you can poke around before
committing. A glass card offers to install it; close it to just try things,
and "Install Opaline" in the app grid brings it back. Installing asks which
disk (it names what's on it before erasing anything), offers to encrypt it
with the laptop's TPM chip, and restarts into first-time setup.

Most laptops are Intel or AMD (x86_64), so build it for that:

```bash
ARCH=x86_64 build/live.sh    # -> out/opaline-live-x86_64.iso
```

It's a cross-build from an ARM Mac, so it takes a while (the package install
runs under emulation). Once it's on the laptop, nothing is emulated.

Flash it to a USB stick with [Fedora Media Writer](https://fedoraproject.org/workstation/download)
or balenaEtcher and boot from it (usually F12, F2 or Esc at power-on). It's
UEFI-only, which is every laptop from the last decade, and Secure Boot can stay
on. Intel and AMD graphics work out of the box. NVIDIA only gets the
open-source driver for now, which Hyprland doesn't love, so a laptop with
Intel or AMD graphics is the way to go.

To try the installer in a VM first: `build/live.sh`, then `LIVE=1
build/run.sh` boots the stick next to an empty disk, and `INSTALLED=1
build/run.sh` boots what got installed.

## Updates

Installed systems check for a new version every few hours and download it in
the background. Nothing changes until you restart, and nothing restarts on its
own. Settings > Updates says when one's waiting. An update swaps the whole
system at once, so if one goes wrong, the previous version is still in the
boot menu.

They need somewhere to come from: push the image to a registry and put its
name (like `ghcr.io/you/opaline:latest`) in `/usr/lib/opaline/update-image`
before building the live USB. Without that, installs work fine but stay on
the version they were installed with.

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

There's no GRUB theme (you only see it if you hold Shift), snapping is
keyboard-only for now (no dragging a window to the edge), and the live USB
only boots on UEFI machines. Windows and Android app support, the AI error
explainer and the "this one's made for Mac" helper are planned but not
started.
