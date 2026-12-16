# Site design

**Genre: Quiet.** People come to look at the desktop and grab an ISO. The screenshots are the product, so the page stays out of their way.

**The gap:** every distro site is a dark hero with a terminal and a feature grid of icons. This one is light, mostly screenshots, and honest about being vibe coded.

**Signature moment:** the two panes of the logo swing in and hook together on load, the same move as the boot screen.

## Tokens

- Background `#f4f7fb` / `#0c1118`, cards `#fff` / `#151c26`
- Ink `#121a24` / `#e9eef5`, secondary ink `#4a5868` / `#a3b1c2`
- One accent: `#1a6fd8` light (a notch darker than Opaline's `#1f7aec` so links pass 4.5:1), `#5aa2ff` dark
- Type: Plus Jakarta Sans, 800 for headings, 400 for body. Nothing else.
- Spacing comes from `clamp()`, so sections breathe more on big screens
- Radius: 18–22px on pictures, 999px on buttons, 20px on cards
- Motion: springy cubic-bezier(.34,1.56,.64,1), and none at all under reduced motion

## Voice

Plain, a little dry, never salesy. "It rains on the icons." "Boring underneath, on purpose."

## States

- **No release yet:** the button points at the releases page, and the line under it says the first release isn't out and that versions go out on Mondays.
- **Release out:** the button names the version and links straight to the x86_64 ISO.
- **GitHub unreachable:** nothing changes. The button still goes to releases/latest.

## Screenshots

All of them come from a real VM running the current image (`build/run.sh`, then `build/qmp.py shot`). Retake them when the shell changes, and never use the old opal-logo shots.
