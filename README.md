# PointerBeam

Lost your mouse pointer across a few monitors? Double-tap **Ctrl** and
PointerBeam dims every screen except a spotlight around it.

![PointerBeam showing a spotlight around the pointer](preview.png)

- The spotlight shrinks onto the pointer, then follows it as you move.
- It fades once the pointer has been still for about 1.4 seconds.
- **Escape**, or another Ctrl double tap, closes it right away.
- It's click-through: clicks go to the window underneath.
- Works across multiple monitors, and the ring uses your theme's accent color.

## Requirements

- Omarchy with its Lua Hyprland config (`~/.config/hypr/bindings.lua`).
  Classic `hyprland.conf` setups aren't supported.
- No other dependencies. No network access, no sudo.

## Install

1. Add and enable the plugin:

   ```bash
   omarchy plugin add https://github.com/boricua1213/omarchy-pointerbeam --enable
   ```

2. Add the key bindings. This is a separate, opt-in step because it edits your
   Hyprland config: it backs up `~/.config/hypr/bindings.lua`, then appends one
   clearly marked block and reloads Hyprland.

   ```bash
   ~/.config/omarchy/plugins/io.github.boricua1213.pointerbeam/bin/pointerbeam-binds install
   ```

Double-tap Ctrl to try it. Check the setup any time with
`pointerbeam-binds status`.

## Uninstall

Remove the bindings, then the plugin:

```bash
~/.config/omarchy/plugins/io.github.boricua1213.pointerbeam/bin/pointerbeam-binds remove
omarchy plugin remove io.github.boricua1213.pointerbeam
```

If you remove the plugin first, nothing breaks: the block in `bindings.lua`
does nothing once the plugin is gone, and you can delete it later (it's
between the `-- >>> io.github.boricua1213.pointerbeam` and
`-- <<< io.github.boricua1213.pointerbeam` lines).

## How it works

- **The shell plugin** (`Service.qml`) draws a dimmed, click-through overlay
  on each monitor with a round hole at the pointer. It's controlled over IPC:
  `omarchy-shell io.github.boricua1213.pointerbeam show <x> <y>` / `hide`.
- **The Hyprland side** (`hypr/pointerbeam.lua`) watches for a clean tap of
  either Ctrl key: Hyprland skips the release binding if another key or
  button was used while Ctrl was held, so Ctrl+C and other shortcuts don't
  count. Two taps within 0.4 s show the spotlight.
- While the spotlight is showing, it reads the pointer position from Hyprland
  about 60 times a second. That stops as soon as it fades.
- Escape is bound only while the spotlight is showing, so the rest of the
  time it reaches your apps as usual.
- If you use `cursor:hide_on_key_press`, tapping Ctrl hides the pointer;
  PointerBeam brings it back when the spotlight appears.

## Tuning

Edit the plugin files, then apply the change:

| Setting | Where | Apply with |
|---------|-------|------------|
| Stillness timeout (1400 ms) | `interval: 1400` in `Service.qml` | `omarchy restart shell` |
| Spotlight size | `spotRadius` in `Service.qml` | `omarchy restart shell` |
| Dimming | `Qt.rgba(0, 0, 0, 0.62)` in `Service.qml` | `omarchy restart shell` |
| Double-tap window (0.4 s) | `DOUBLE_TAP_SECONDS` in `hypr/pointerbeam.lua` | `hyprctl reload` |

Local edits are overwritten by `omarchy plugin update`.

## Known limits

- Tested on monitors at 1x scale; fractional scaling should work but hasn't
  been tested yet.

## License

MIT. See [LICENSE](LICENSE).
