# Printer maintenance

Start with the [queue checks](README.md#check-the-queue). If the router reservation changes, update `networking.hosts` in [default.nix](default.nix) and [rebuild both workstations](../../docs/maintenance.md). Keep the certificate hostname in the URI.

## Troubleshoot setup

At boot, `setup-brother-printer.service` creates or corrects the queue and sets it as the default. It runs once and can show as inactive after success. If setup fails, systemd retries every 30 minutes while CUPS continues running.

```sh
lpstat -t
systemctl show setup-brother-printer.service -p Result
journalctl -b -u setup-brother-printer.service -u cups.service --no-pager
```

- **Missing queue** — Check that the printer is awake, connected to the home network and using the reserved address. Look for `Result=success` after the next retry.
- **Wrong default or device URI** — Run `sudo systemctl restart setup-brother-printer.service`, then repeat the queue checks.
- **Jobs stay queued** — Check whether `lpstat -t` reports a paused printer or rejected jobs. Review the CUPS log for connection or certificate errors. The setup service skips the printer probe when the configured URI already matches.

## Renew the printer certificate

CUPS validates certificates and disables trust on first use. The module installs the [public certificate](printer.home.arpa.crt) for both root and the unprivileged IPPS backend when CUPS starts. This trust applies only to CUPS. Other IPPS printers need their own trust configuration.

Run these checks from `nixconfig/` with OpenSSL on your PATH. If needed, start a temporary shell with `nix shell nixpkgs#openssl`.

```sh
openssl x509 -in modules/printing/printer.home.arpa.crt -noout -enddate -sha256 -fingerprint
```

The current certificate uses the common name `printer.home.arpa` and has no Subject Alternative Name (SAN). Check the hostname with your installed OpenSSL version. If jobs fail, inspect the CUPS logs even if the hostname matches.

```sh
openssl x509 -in modules/printing/printer.home.arpa.crt -noout -subject -ext subjectAltName
openssl x509 -in modules/printing/printer.home.arpa.crt -noout -checkhost printer.home.arpa
```

1. Include `DNS:printer.home.arpa` in the renewed certificate’s SAN. Export the renewed **public certificate only** in PEM format. Save it outside the checkout, for example at `~/Downloads/printer.home.arpa.crt`. Never commit a private key.
2. Inspect the new certificate and compare its SHA-256 fingerprint with the value obtained independently from the printer. Read the hostname result and confirm it says `does match certificate`. Stop if the fingerprints differ or the hostname check fails.

   ```sh
   openssl x509 -in ~/Downloads/printer.home.arpa.crt -noout -checkhost printer.home.arpa -enddate -sha256 -fingerprint
   ```

3. After verification, write the public certificate to the module and review the change. Repeat the hostname check and update the notes above.

   ```sh
   openssl x509 -in ~/Downloads/printer.home.arpa.crt -out modules/printing/printer.home.arpa.crt
   git diff -- modules/printing/
   ```

4. [Validate and rebuild](../../docs/maintenance.md) both hosts from the reviewed revision. Repeat the [queue checks](README.md#check-the-queue) on each host and print a test page to verify the IPPS connection.
