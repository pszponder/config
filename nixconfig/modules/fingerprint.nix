{
  # fprintd talks to the reader. PAM controls authentication for
  # services such as login and sudo.
  services.fprintd = {
    enable = true;
    # Leave fingerprint login policy to the desktop and screen locker.
    enablePam = false;
  };
}
