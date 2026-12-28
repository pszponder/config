# Kanata keyboard shortcuts

On NixOS, [tpx1](../hosts/tpx1/default.nix) enables Kanata. The Omarchy dotfiles bootstrap asks whether to install Kanata and load the same keymap. The default is No. The [keymap](../modules/kanata/kanata.kbd) assumes US QWERTY. Kanata detects keyboards automatically, so these shortcuts can also apply to external keyboards.

## Tap or hold

Tap a home row key to type its usual character. Hold it to use a modifier. For example, hold **F**, press **C**, then release **F** to send Ctrl+C.

| Key         | Tap    | Hold             |
| ----------- | ------ | ---------------- |
| Caps Lock   | Escape | Left Ctrl        |
| Left Shift  | `(`    | Left Shift       |
| Right Shift | `)`    | Right Shift      |
| A           | a      | Left Super       |
| S           | s      | Left Alt         |
| D           | d      | Left Shift       |
| F           | f      | Left Ctrl        |
| J           | j      | Right Ctrl       |
| K           | k      | Right Shift      |
| L           | l      | Right Alt        |
| `;`         | `;`    | Right Super      |
| Space       | Space  | Navigation layer |

## Hold Space to navigate

Hold **Space** until the navigation layer activates, then press a key below. Release **Space** to return to the main layer.

| Key            | Action                  |
| -------------- | ----------------------- |
| H, J, K, L     | Left, down, up, right   |
| N, M           | Home, End               |
| `,`, `.`       | Page Down, Page Up      |
| Backspace      | Delete                  |
| `;`            | Grave accent (backtick) |
| C or Caps Lock | Toggle Caps Lock        |

While this layer is active, the home row modifiers and tap-for-parenthesis Shift shortcuts are inactive. Use the physical Shift keys to select text with the arrows.

## Bracket chords

Press the two keys together within 80 ms. The chord ends when you release either key.

| Keys      | Output |
| --------- | ------ |
| X + C     | `[`    |
| `,` + `.` | `]`    |

## Enable or change the keymap

To enable Kanata on another host, add `../../modules/kanata` to the imports in that host’s `default.nix`. The [NixOS module](../modules/kanata/default.nix) loads [kanata.kbd](../modules/kanata/kanata.kbd).

To tune the timing, edit the `defvar` block in the keymap. The current values are `tap-time` (150 ms), `hold-time` (200 ms) and `chord-time` (80 ms). Keep the keys in each layer in the same physical order as `defsrc`.

With Kanata installed, check the keymap from `nixconfig/` before applying changes on the target host.

```sh
kanata --cfg modules/kanata/kanata.kbd --check
just switch
```

On any Omarchy machine, run `just dots kanata` from the repository root to install or refresh the system copy of the keymap and restart the service.

If the mappings do not take effect, inspect the service logs for the current boot. Use `journalctl -u kanata-default -b` on NixOS and `sudo journalctl -u dotfiles-kanata -b` on Omarchy.
