# Dotfiles

My shell config and setup scripts for macOS and Debian.

## macOS

1. Install [Homebrew](https://brew.sh/) and follow its instructions to add `brew` to your shell's PATH.

   ```sh
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

2. Clone this repo and run the setup scripts:

   ```sh
   mkdir -p ~/dev
   git clone https://github.com/irondsd/dotfiles.git ~/dev/dotfiles
   cd ~/dev/dotfiles
   bash brew/install.sh
   bash install/bootstrap.sh
   bash zsh/prepare.sh
   ```

3. Open a new terminal, then install Node.js LTS with `fnm`. npm comes with Node.js; Bun was installed from the Brewfile.

   ```sh
   fnm install --lts
   fnm use lts/latest
   node --version
   npm --version
   bun --version
   ```

4. Open OrbStack, finish its first-run setup, then select its Docker context:

   ```sh
   open -a OrbStack
   # After OrbStack is ready:
   docker context use orbstack
   ```

   See [OrbStack setup](orbstack/README.md) if moving data from Docker Desktop.

Optional personal setup:

```sh
bash install/macos/defaults.sh
```

After importing my GPG key and setting up GitHub SSH access, run `bash pass/init.sh` to restore the password store. The other scripts in `install/macos/` set my machine name and keyboard remapping when needed.

## Debian server

On a fresh Debian 13 install, set up the shell and Git as your normal user.

```sh
sudo apt-get update
sudo apt-get install -y git
git clone https://github.com/irondsd/dotfiles.git ~/dev/dotfiles
cd ~/dev/dotfiles
bash install/bootstrap.sh --packages
sudo chsh -s /bin/zsh "$USER"
```

The bootstrap links the Debian Zsh profile and the shared Starship config to this checkout. Both macOS and Debian use `git/.gitconfig`, with `micro` as the Git editor. Debian includes the shared file from `~/.config/git/config`, so settings in `~/.gitconfig` can override it.

If Debian finds one usable local OpenPGP signing key for the Git email, it uses that key. Otherwise it disables automatic signing in its local profile. Register the public key on GitHub for signature verification. You can rerun the bootstrap after generating a signing key or run it without `--packages` to update configuration on an existing server.

Install [fnm](https://github.com/Schniz/fnm) and [Bun](https://bun.sh/docs/installation) separately for JavaScript projects. The Debian Zsh profile picks up tools in `~/.local/bin` and initializes fnm when installed.

For the home server's reverse proxy and file shares, see the [Caddy and Samba setup](server/debian/README.md).
