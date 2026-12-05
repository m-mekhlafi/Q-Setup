# Q-Setup

[![Platform](https://img.shields.io/badge/Platform-Debian%2013%20%7C%20Ubuntu-A81D33?style=flat-square&logo=debian&logoColor=white)]()
[![Shell](https://img.shields.io/badge/Language-Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)]()
[![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)]()
[![Series](https://img.shields.io/badge/Series-Q--Series-8A2BE2?style=flat-square)]()

An interactive Bash provisioning and diagnostic tool for Debian 13 (Trixie) and Ubuntu-based systems, built as part of the **Q-Series** ecosystem. It automates repository configuration, hardware driver setup, online/offline app installation, Zsh customization, and full GNOME desktop restoration from a single terminal menu.

---

## Features

| Module | Description |
| :--- | :--- |
| **System Dashboard** | Displays OS, kernel, desktop session, CPU, GPUs, RAM/Swap, disk usage, and Secure Boot status on startup. |
| **Repository & System Prep** | Cleans duplicate entries, enables `contrib`, `non-free`, `non-free-firmware`, and `trixie-backports`, then updates the system. |
| **GPU & CPU Drivers** | Auto-detects Intel, AMD, and NVIDIA hardware, installs microcode and drivers, and sets `nvidia-drm.modeset=1` for Wayland. |
| **Hibernate Setup** | Validates Secure Boot state and Swap size, writes `resume=UUID` to GRUB and `initramfs`, and keeps backups. |
| **Online App Installer** | Categorized groups (`G1` Essentials, `G2` Dev Tools, `G3` System Utilities) supporting batch or individual selection (Brave, Chrome, VS Code, LocalSend `.deb`, JetBrains Toolbox, Python, OBS, VLC, Telegram). |
| **Offline App Scanner** | Scans USB drives (`/media`, `/mnt`, `~/Downloads`) or custom paths for `.deb`, `.tar.gz`, and `.AppImage` packages, installs them, and auto-generates `.desktop` menu entries and icons. |
| **Terminal & GNOME Sync** | Installs Zsh, Oh My Zsh, autosuggestions, syntax highlighting, and restores GNOME extensions and `dconf` layouts from `my_distro_kit/`. |
| **Error Diagnostic Prompt** | Catches failed steps without aborting the menu and builds a ready-to-paste diagnostic report in `~/qsetup_error_prompt.txt` containing hardware specs, exit codes, and error logs. |

---

## Quick Start

```bash
git clone [https://github.com/m-mekhlafi/Q-Setup.git](https://github.com/m-mekhlafi/Q-Setup.git)
cd Q-Setup
chmod +x q-setup.sh
./q-setup.sh
```

> **Note:** Run `./q-setup.sh` as a normal user (do not run with `sudo ./q-setup.sh`). The script requests `sudo` automatically when required.

---

## Prerequisites on Fresh Debian Installs

If you set a `root` password during Debian installation, add your user to the `sudo` group first:

```bash
su -
usermod -aG sudo <your_username>
```

Log out and log back in before launching `Q-Setup`.

---

## Repository Structure

* `q-setup.sh` — Main interactive CLI tool.
* `my_distro_kit/gnome/` — Enabled GNOME extensions list and sanitized `dconf` layout dumps.
* `my_distro_kit/terminal/` — Clean Zsh/Bash profiles and GNOME Terminal configuration.

---

## Safety & Backups

* Before modifying `/etc/apt/sources.list`, a backup is saved to `/etc/apt/sources.list.qsetup.bak`.
* Before modifying `/etc/default/grub` (for NVIDIA modeset or Hibernate), a backup is saved to `/etc/default/grub.qsetup.bak`.
* Disable **Secure Boot** in BIOS/UEFI before enabling Hibernate or installing proprietary NVIDIA drivers.

---

## Author

**Mohammed Al-Mekhlafi**  
Website: [almekhlafi.me](https://almekhlafi.me) · GitHub: [@m-mekhlafi](https://github.com/m-mekhlafi) · Telegram: [@CyberSecurity_Q](https://t.me/CyberSecurity_Q)

## License

Licensed under the [MIT License](LICENSE).
