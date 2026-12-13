# Reading this NixOS configuration

Start with [kamigawa’s host file](../hosts/kamigawa/default.nix). It fits on one screen and answers a useful question. Where does this machine get its desktop?

For help deciding where a change belongs or how to roll it out, see [Architecture and maintenance](architecture.md).

## Follow one host

1. [flake.nix](../flake.nix) finds directories under `hosts/` with a `default.nix`. Its `mkHost` function passes the host directory, hardware settings and hostname to `nixosSystem`. Nix loads `default.nix` when given a module directory.
2. [kamigawa](../hosts/kamigawa/default.nix) imports the [workstation profile](../profiles/workstation.nix) and [GNOME](../modules/gnome/default.nix). [tpx1](../hosts/tpx1/default.nix) imports the same profile and chooses COSMIC, Kanata and fingerprint support.
3. The profile imports smaller modules for shared features like packages and printing. GNOME imports its own preferences and shortcuts. Following `imports` tells you which machines an edit will affect.
4. NixOS combines the settings from those modules. For example, the shared desktop package list installs Ghostty, GNOME preferences select it as the terminal, and the GNOME shortcut for Super+Return runs the terminal launcher.

A host can appear in the installer before you can build it by name. The flake’s `ready` function also looks for `hardware-configuration.nix` and `disk.nix` in that host’s directory. The first describes the machine’s hardware. The second supplies the device for the [shared disk layout](../modules/disk.nix). See the [installation instructions](../README.md#install-from-a-minimal-nixos-usb) for how these files are created.

## Read a module

Here is a small example combining patterns from the shared modules.

```nix
{ lib, pkgs, ... }:
let
  tools = with pkgs; [
    git
    jq
  ];
in
{
  environment.systemPackages = tools;
  time.timeZone = lib.mkDefault "America/Denver";
}
```

- **The first line** defines a function. NixOS passes it a collection of named values called an attribute set. The function asks for `lib` (helpers) and `pkgs` (packages). The `...` allows more arguments. A module that needs no arguments can return a set directly, as the host files do.
- **`let … in`** gives a local name to a value. Here `tools` is available in the expression after `in`. It does not become a NixOS option.
- **`with pkgs; [ git jq ]`** means `[ pkgs.git pkgs.jq ]` here. Lists use spaces or newlines between items. Quoting `"git"` would give you text instead of a package.
- **The last pair of braces** contains the settings the module contributes. Each assignment ends with a semicolon. Writing `time.timeZone = "UTC";` is shorthand for `time = { timeZone = "UTC"; };`.
- **`lib.mkDefault "America/Denver"`** calls a function with one argument. The space separates the function from its argument. The result gives this value lower priority than a regular assignment.

## Predict what an edit will do

**Change one host’s time zone.** Add `time.timeZone = "UTC";` inside that host’s outer braces, alongside `system.stateVersion`. It wins over the profile’s `mkDefault`. Two ordinary assignments with different time zones would conflict. Moving one lower in the file would leave the conflict in place.

**Add a command to both hosts.** Put a package name such as `htop` on its own line inside the existing list in [packages.nix](../modules/packages.nix). NixOS combines contributions to `environment.systemPackages` from several modules. The desktop apps and web launchers stay in the result.

**Find where a value comes from.** In [encrypted-login.nix](../modules/encrypted-login.nix), `config` gives access to the merged settings. The module reads the disk layout and uses `lib.mkIf` to include automatic login and the boot theme only when the root filesystem meets all three checks. To keep the theme and disable automatic login on one machine, set `services.displayManager.autoLogin.enable = false;` in its host file.

## Know when code runs

- **Evaluation** computes values. In [webapps](../modules/webapps/default.nix), `map` applies a function to each app description. Nix fills in strings like `${app.iconName}.png` using those values.
- **Building** produces files in the Nix store. For example, `pkgs.writeShellScript` produces a launcher script. Chrome starts when you open the launcher.
- **Activation and boot** put the chosen system configuration into use. In [printing](../modules/printing/default.nix), systemd runs the printer setup script on the machine. An offline printer can affect that service without preventing the configuration from building.

## Check your work

From the repository’s development shell, use the recipes in the [justfile](../justfile). If you created a new module, add it to Git so the local flake can see it.

| Command | What it does |
| --- | --- |
| `just check` | Evaluates the flake checks without building them. |
| `just build kamigawa` | Builds a ready host and links the result at `./result`. The running system stays unchanged. |
| `just diff kamigawa` | Compares the build with the running machine. Use the local host’s name for a useful comparison. |
| `just test-disk` | Runs the encrypted installation test in a disposable VM. Requires KVM. |

The [security check](../tests/security.nix) inspects option values and can use placeholder hardware for incomplete hosts. The [disk test](../tests/disk.nix) boots a VM and checks the actual mounts. Passing `just check` alone does not exercise that boot sequence.

When you are ready to activate a build, follow [Updating an installed system](../README.md#updating-an-installed-system). Keep `system.stateVersion` at the original installation version when updating dependencies. The revisions used for packages come from `flake.lock`.
