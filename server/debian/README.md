# Caddy and Samba on Debian

This profile is for the home server at `192.168.1.100` on the `192.168.1.0/24` LAN. Reserve that address on the router. For a different host, review the bind addresses, subnet, Samba username, and share paths in the two config files.

## First setup

1. Create the `irondsd` Unix account and its `/home/irondsd/dev` directory, and mount the data disk at `/srv/hdd`. Make sure the account has the intended permissions on both shares.
2. Install Caddy and Samba and set the Samba password for the existing Unix account.

   ```sh
   sudo apt-get update
   sudo apt-get install caddy samba
   sudo smbpasswd -a irondsd
   ```

3. Add these static DNS records to the router. LAN devices that use the router for DNS can open the Caddy routes by name.

   | DNS name | Router record | Caddy upstream |
   | --- | --- | --- |
   | `docker.debian` | `192.168.1.100` | Dockhand at `192.168.1.100:9030` |
   | `photomap.debian` | `192.168.1.100` | Photomap at `127.0.0.1:4747` |
   | `torrents.debian` | `192.168.1.100` | Transmission at `127.0.0.1:9091` |

4. From the dotfiles checkout, validate and apply the config.

   ```sh
   bash server/debian/deploy.sh
   bash server/debian/deploy.sh --apply
   ```

The Caddy routes use HTTP on the LAN. Start the upstream apps separately. On a Mac, use Finder's **Go → Connect to Server** with `smb://192.168.1.100/dev` or `smb://192.168.1.100/hdd`, then sign in with the Samba account.

## Updates

After pulling changes, run the same validation and apply commands. The script checks that `/srv/hdd` is mounted before applying changes, backs up any replaced files under `/var/backups/dotfiles-server.*`, and installs root-owned copies under `/etc`. It enables the services and reloads them if they are running.
