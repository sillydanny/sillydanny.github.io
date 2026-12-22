---
title: "Alpine Linux All-in-One Initialization Script"
date: 2026-12-22T10:28:16+08:00
draft: false
author: "King Tam"
summary: "" 
showToc: true
categories:
- Linux
tags:
- alpine
- 
ShowLastMod: true
cover:
    image: "img/alpine-init/Alpine-Linux-All-in-One-Initialization-Script.jpeg"
---

# Alpine Linux All-in-One Initialization Script

Setting up a fresh Alpine Linux server or LXC container usually means repeating the same checklist: timezone, dynamic MOTD, switching from `ash` to `bash`, installing CLI utilities, configuring Vim and tmux, setting up SSH keys, and installing Docker.

To streamline this, I merged my previous **Alpine Linux Customizations** guide with my **Linux Initialization** script into a single, interactive, Alpine-optimized shell script: **`alpine-init-merged.sh`**.

---

<table><tr align="left"><td bgcolor=#33B679><font size="4" color="white"><b>Execute all steps with a Shell Script</b></font></td></tr></table>

```bash
wget -q https://kingtam.eu.org/scripts/alpine-init.sh -O alpine-init.sh && chmod +x alpine-init.sh && ./alpine-init.sh
```

> Compatible only with Alpine Linux.

---

## Key Highlights & Alpine Optimizations

* **BusyBox `sh` Compatible (`#!/bin/sh`)**: Runs out of the box on a minimal Alpine install before `bash` is even installed.
* **Native Alpine Tooling**: Uses `apk add --no-cache`, `adduser`, `addgroup`, and OpenRC (`rc-update` / `rc-service`) instead of `apt`, `useradd`, or `systemd`.
* **Interactive Menu + Batch Mode**: Run individual steps as needed, or select option **11** to run all core non-destructive steps in one go.
* **Safe & Idempotent**: Checks for root privileges, avoids duplicating lines in `~/.bash_profile` and `~/.inputrc`, and validates `/etc/ssh/sshd_config` with `sshd -t` before restarting SSH.

---

## Quick Start

Save the script as `alpine-init-merged.sh`, make it executable, and run it as `root`:

```sh
chmod +x alpine-init-merged.sh
./alpine-init-merged.sh
```

You will see the interactive menu:

```text
=== Alpine Linux Initialization Settings ===
 1. Set Timezone
 2. Setup Dynamic MOTD
 3. Install Base Packages (git wget curl tree iperf3 vim tmux sudo openssh)
 4. Install & Switch to Bash + Tab Completion
 5. Add a User with Sudo
 6. Setup & Harden OpenSSH Server
 7. Install Vim-Plug & Plugins (Vim)
 8. Configure tmux
 9. Install Docker (Alpine Native + Compose)
10. Enable Unprivileged Ping (ICMP)
11. Run All Core Steps (1, 2, 3, 4, 7, 8, 10)
 0. Exit
============================================
```

---

## Script Breakdown

### 1. Set Timezone (`set_timezone`)

Prompts for a timezone (defaults to `Asia/Hong_Kong`), installs `tzdata` if missing, and applies it with Alpine's native `setup-timezone -z`.

### 2. Dynamic MOTD (`setup_motd`)

Starts and enables `crond` via OpenRC, then creates `/etc/periodic/15min/motd` to refresh `/etc/motd` every 15 minutes with live system info:

* Hostname, uptime, and CPU load
* CPU model, kernel version, and distro version
* Total & free Memory, Swap, and Disk (`/`)
* `eth0` IPv4 address (safely falls back to `N/A` if the interface doesn't exist)

### 3. Install Base Packages (`install_packages`)

Runs `apk update` and installs essential CLI tools with `--no-cache` to keep the container/disk footprint small:
`git`, `wget`, `curl`, `tree`, `iperf3`, `vim`, `tmux`, `sudo`, and `openssh`.

### 4. Switch to Bash & Tab Completion (`setup_bash`)

* Installs `bash`, `bash-doc`, and `bash-completion`.
* Updates `root`'s login shell in `/etc/passwd` from `/bin/ash` to `/bin/bash`.
* Appends useful aliases (`update`, `l`, `la`, `ll`), timestamped history (`HISTTIMEFORMAT`), bash completion, and a colored `PS1` prompt to `~/.bash_profile`.
* Enables case-insensitive tab completion via `~/.inputrc` (`set completion-ignore-case on`).

### 5. Add a New User with Sudo (`add_user`)

Creates a new user with `/bin/bash` as the default shell using Alpine's `adduser`, checks if the user already exists, and prompts whether to grant **passwordless sudo** (`NOPASSWD: ALL`) or **standard sudo** (`ALL=(ALL) ALL`) inside `/etc/sudoers.d/<username>` with `0440` permissions.

### 6. Setup & Harden OpenSSH Server (`setup_ssh_server`)

* Installs `openssh` and runs `ssh-keygen -A` to ensure host keys exist on minimal images/LXC containers.
* Lets you configure the **SSH Port** (default `22`) and **`PermitRootLogin`** (default `prohibit-password`).
* Explicitly enables `PubkeyAuthentication yes`.
* Optionally imports public keys directly from GitHub (`[https://github.com/](https://github.com/)<username>.keys`) into `~/.ssh/authorized_keys` with proper `700`/`600` permissions and ownership.
* Optionally disables `PasswordAuthentication`.
* Validates the config using `sshd -t` **before** enabling and restarting `sshd` to prevent accidental lockouts.

### 7. Install Vim-Plug & Plugins (`install_vim_plug`)

Installs **Vim** (intentionally excluding Neovim to keep Alpine lightweight), downloads `vim-plug`, writes `~/.vimrc` with plugins (`vim-airline`, `vim-airline-themes`, `vim-commentary`, `nerdtree`, `onedark.vim`, and `vim-cpp-enhanced-highlight`), maps `<F5>` to toggle NERDTree, and runs `vim +PlugInstall +qall` headlessly.

### 8. Configure tmux (`configure_tmux`)

Writes a clean `~/.tmux.conf` featuring:

* Mouse support and top status bar
* Window/pane numbering starting at `1` with automatic renumbering
* `vi` mode for copy/paste and `hjkl` pane navigation/resizing
* `10,000` lines scrollback buffer and true color (`256color:Tc`) support
* Config reload shortcut (`prefix + r`)

### 9. Install Docker (`install_docker`)

Replaces the generic `get.docker.com` script (which doesn't support Alpine) with native Alpine packages:
`apk add --no-cache docker docker-cli-compose`.
Enables and starts the `docker` service via OpenRC, and optionally adds a specified user to the `docker` group.

### 10. Enable Unprivileged ICMP / Ping (`enable_ping`)

Writes `net.ipv4.ping_group_range = 0 65534` to `/etc/sysctl.d/99-allow-ping.conf` and reloads it with `sysctl -p` so non-root users can use `ping`.

---

## Safety Notes

* **Lockout Prevention:** Before answering `y` to disable SSH password authentication in option **6**, verify that you can log in with your SSH key in a separate terminal session.
* **Re-login Required:** After switching to `bash` (option **4**) or adding a user to the `docker` group (option **9**), log out and back in for the changes to take effect.

---

## Conclusion

With `alpine-init-merged.sh`, spinning up a new Alpine Linux VM or LXC container goes from 15 minutes of repetitive commands to a single interactive menu. Feel free to fork or customize the defaults (`TIMEZONE`, GitHub username, Vim plugins) to fit your workflow!

---

*Related posts:*

* [Alpine Linux Customizations](https://kingtam.win/archives/apline-custom.html)

* [Linux Initialization](https://apps.kingtam.eu.org/posts/linux-init/)
