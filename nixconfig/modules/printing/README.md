# Network printing

Both workstations use the [shared printing module](default.nix) to configure a Brother HL-L2350DW. CUPS listens locally and sends jobs to the printer over encrypted IPP (IPPS). Avahi and automatic printer discovery are disabled.

| Setting            | Value                                    |
| ------------------ | ---------------------------------------- |
| Default queue      | `HL-L2350DW-2`                           |
| Printer hostname   | `printer.home.arpa`                      |
| Router reservation | `192.168.86.32`                          |
| Device URI         | `ipps://printer.home.arpa:443/ipp/print` |
| Driver             | IPP Everywhere                           |

The module maps the reserved address to the hostname on the printer certificate. If the reservation changes, update `networking.hosts` in [default.nix](default.nix) and [rebuild both workstations](../../docs/maintenance.md). Keep the certificate hostname in the URI.

## Check the queue

Run these commands on either installed workstation. They do not send a print job.

```sh
getent hosts printer.home.arpa
systemctl is-active cups.service
LC_ALL=C lpstat -v HL-L2350DW-2
LC_ALL=C lpstat -d
```

Expected output, with spacing simplified

```text
192.168.86.32 printer.home.arpa
active
device for HL-L2350DW-2: ipps://printer.home.arpa:443/ipp/print
system default destination: HL-L2350DW-2
```

These checks confirm the local configuration. An existing queue can still appear while the printer is offline.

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

From the repository root, use OpenSSL to display the current certificate’s expiration date and SHA-256 fingerprint.

```sh
openssl x509 -in modules/printing/printer.home.arpa.crt -noout -enddate -sha256 -fingerprint
```

**Hostname check on the current certificate.** The common name is `printer.home.arpa`, but the certificate has no Subject Alternative Name (SAN). OpenSSL reported a hostname mismatch during review. This check alone does not establish whether CUPS accepts the certificate on either workstation. If printing fails, check the CUPS logs above.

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

4. [Validate and rebuild](../../docs/maintenance.md) both hosts from the reviewed revision. Repeat the [queue checks](#check-the-queue) on each host and print a test page to verify the IPPS connection.
