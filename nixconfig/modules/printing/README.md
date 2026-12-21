# Network printing

Both workstations use the [shared printing module](default.nix) to configure a Brother HL-L2350DW. CUPS listens locally and sends jobs to the printer over encrypted IPP (IPPS). Avahi and automatic printer discovery are disabled.

| Setting            | Value                                    |
| ------------------ | ---------------------------------------- |
| Default queue      | `HL-L2350DW-2`                           |
| Printer hostname   | `printer.home.arpa`                      |
| Router reservation | `192.168.86.32`                          |
| Device URI         | `ipps://printer.home.arpa:443/ipp/print` |
| Driver             | IPP Everywhere                           |

## Check the queue

Run these commands on either installed workstation. They do not send a print job.

```sh
getent hosts printer.home.arpa
systemctl is-active cups.service
LC_ALL=C lpstat -v HL-L2350DW-2
LC_ALL=C lpstat -d
```

Expected output

```text
192.168.86.32 printer.home.arpa
active
device for HL-L2350DW-2: ipps://printer.home.arpa:443/ipp/print
system default destination: HL-L2350DW-2
```

These checks confirm the local configuration. An existing queue can still appear while the printer is offline.

See [printing maintenance](maintenance.md) for address changes, failed jobs and certificate renewal.
