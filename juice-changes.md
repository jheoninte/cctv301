# Game feedback changes

- 2026-12-11 · The first-launch prologue's accept button holds a teal rim with two slow glow pulses after it appears. In `scripts/ui/prologue_screen.gd`, the resting shadow opacity is 0.22, the peak is 0.42, and each half-cycle takes 1.15 seconds.
- 2026-12-12 · Toasts in `scripts/ui/screen_base.gd` fade out over `TOAST_FADE_SECONDS` (0.22). Set it to 0 to hide them immediately after the reading time. A replacement toast starts fully opaque.
