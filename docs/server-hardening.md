# Provision a Linux server

Use a reviewed checkout on a Linux workstation with Bash, OpenSSH and flock. Start with a fresh Ubuntu, Debian, Fedora or Arch server running systemd and OpenSSH, a regular sudo account, and **console recovery access**. Keep the original login open. Test on a disposable VM first.

## From the workstation

```bash
bash setup.sh harden piotr@server --dry-run
bash setup.sh harden piotr@server
```

Preview is offline. Use a directly reachable hostname or IP because provisioning skips client SSH configuration and connection sharing. Verify the host fingerprint against the console. Initial access can use a password, default key or SSH agent. You may be prompted several times for your password, key passphrase or sudo password.

Choose an existing private key with a matching `.pub` file, generate a passphrase-protected Ed25519 pair under `~/.ssh/servers/`, or use existing public-key access. Only the public key is appended to the server. Verify the displayed fingerprint. To specify an existing key, custom port and trusted source subnet, use the following form.

```bash
bash setup.sh harden piotr@server --identity ~/.ssh/servers/home --port 2222 --allow-from 192.168.1.0/24
```

The port must already work. Source filtering requires Python 3 on the server and one CIDR containing the client address seen by SSH. Without it any address can reach SSH. The script tests key-only access, prompts before changing the host and reconnects independently to confirm. Save the printed login command. Optional dotfiles setup uses Git on the server and the standard checkout, cloning from GitHub if missing. Review that checkout before running it.

## From an existing SSH session

Run `bash setup.sh harden` or `bash scripts/harden.sh` on the server. Use existing keys, paste a public key or review GitHub keys individually (requires curl). Compare fingerprints with a trusted source. Test each required account in a second terminal before accepting changes.

```bash
ssh -o ControlPath=none -o PreferredAuthentications=publickey -o IdentitiesOnly=yes -i ~/.ssh/servers/home piotr@server
sudo -v
```

After applying, open another fresh connection and run `bash setup.sh harden --confirm` or `bash scripts/harden.sh --confirm` there within five minutes.

## Policy and recovery

Public keys become mandatory for all SSH accounts. Direct root, password and keyboard-interactive SSH logins are disabled. Local passwords and sudo stay unchanged. Avoid systems with MFA, custom includes, Match blocks, multiple listeners, custom firewall rules, container networking or VPN routing. Existing key grants remain valid.

UFW denies incoming and routed traffic by default and allows outgoing traffic. On firewalld the script restricts a single standard public or FedoraServer zone, removing Cockpit and mDNS service access. Standard network control traffic such as DHCP and ICMP may remain available. This governs host services only. Review provider rules and [published container ports](https://docs.docker.com/engine/network/packet-filtering-firewalls/) separately.

If access fails, let the systemd timer restore the previous configuration. **Do not reboot during confirmation**. The timer is transient. From the recovery console, inspect `sudo systemctl list-timers --all` and `sudo cat /var/lib/config-harden/pending`. To trigger a pending rollback immediately, run the saved script as root.

```bash
backup=$(sudo cat /var/lib/config-harden/pending)
sudo bash "$backup/rollback" --root rollback
```

Backups remain under `/var/lib/config-harden/`. Installed packages and authorized keys remain after rollback. Review and revoke any unwanted keys manually. Repeat runs verify the saved policy. Changes to the network or existing policy require manual review.
