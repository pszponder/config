{ inputs }:
let
  pkgs = inputs.nixpkgs.legacyPackages.x86_64-linux;
in
# This workflow connects to an already verified installer. Keep OpenSSH's
# known-hosts database and require the same identity throughout installation.
pkgs.nixos-anywhere.overrideAttrs (old: {
  postPatch = (old.postPatch or "") + ''
    substituteInPlace src/nixos-anywhere.sh \
      --replace-fail '"-o" "UserKnownHostsFile=/dev/null" "-o" "StrictHostKeyChecking=no"' \
                     '"-o" "StrictHostKeyChecking=yes" "-o" "BatchMode=yes"'
  '';
})
