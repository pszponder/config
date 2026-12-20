{
  # With nixpkgs 23bf328, callPackage injects pkgs.symlinks into the
  # netboot initrd instead of the expected map. Preserve explicit maps.
  nixpkgs.overlays = [
    (_: prev: {
      makeInitrdNG = args: prev.makeInitrdNG ({ symlinks = { }; } // args);
    })
  ];
}
