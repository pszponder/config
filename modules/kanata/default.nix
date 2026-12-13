{
  services.kanata = {
    enable = true;
    # Edit the key mappings in kanata.kbd and rebuild to apply them.
    # ./ resolves next to this file. The name default identifies this
    # keyboard configuration within the Kanata service.
    keyboards.default.configFile = ./kanata.kbd;
  };
}
