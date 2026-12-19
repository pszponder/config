{
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;

  # Allow Piotr to manage system VMs without launching the GUI as root.
  users.users.piotr.extraGroups = [ "libvirtd" ];
}
