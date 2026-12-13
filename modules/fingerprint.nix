{
  services.fprintd = {
    enable = true;
    # Leave fingerprint login policy to the desktop and screen locker.
    enablePam = false;
  };
}
