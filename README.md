# Firefox Install Script

Automatically detect system language and architecture, download the latest Firefox from Mozilla's official CDN, and install it.

## Features

- Auto-detect system architecture (x86_64, i686, aarch64, armv7l)
- Auto-detect system language from locale settings (90+ languages supported)
- Falls back to English if system language is not supported by Firefox
- Multi-threaded download support via aria2c (intelligent fallback: 16-conn → 8-conn → single-thread)
- Creates desktop entry and command-line shortcut
- Also includes an uninstall script to cleanly remove everything

## Quick Install

### Via GitHub

```bash
curl -fsSL https://raw.githubusercontent.com/liangzhaoyuan12/firefox-install-script/main/install_firefox.sh | sudo bash
```

### Via Gitee

```bash
curl -fsSL https://gitee.com/liangzhaoyuan12/firefox-install-script/raw/main/install_firefox.sh | sudo bash
```

## Quick Uninstall

### Via GitHub

```bash
curl -fsSL https://raw.githubusercontent.com/liangzhaoyuan12/firefox-install-script/main/uninstall_firefox.sh | sudo bash
```

### Via Gitee

```bash
curl -fsSL https://gitee.com/liangzhaoyuan12/firefox-install-script/raw/main/uninstall_firefox.sh | sudo bash
```

## Prerequisites

### aria2c (recommended for faster downloads)

Installing aria2 enables multi-threaded downloading with up to 16 concurrent connections, significantly speeding up the download from Mozilla's servers.

| Distro Family | Install Command |
|---------------|----------------|
| **Debian / Ubuntu** | `sudo apt install aria2` |
| **Fedora / RHEL / CentOS** | `sudo dnf install aria2` |
| **openSUSE** | `sudo zypper install aria2` |
| **Arch Linux** | `sudo pacman -S aria2` |

If aria2 is not installed, the script will automatically fall back to single-threaded wget or curl.

## Manual Installation

```bash
# Clone the repo
git clone https://github.com/liangzhaoyuan12/firefox-install-script.git
cd firefox-install-script

# Install
sudo ./install_firefox.sh

# Uninstall
sudo ./uninstall_firefox.sh
```

## What It Does

**install_firefox.sh:**
1. Checks dependencies (aria2c/wget/curl, tar, Firefox runtime libraries)
2. Detects system architecture → maps to Mozilla OS code
3. Detects system language → maps to Firefox language code
4. Downloads Firefox from `download.mozilla.org`
5. Extracts and installs to `/opt/firefox`
6. Creates `/usr/local/bin/firefox` symlink
7. Creates desktop entry (`/usr/local/share/applications/firefox.desktop`)

**uninstall_firefox.sh:**
1. Removes `/opt/firefox`
2. Removes `/usr/local/bin/firefox` symlink
3. Removes desktop entry and icon
4. Updates desktop database

## Supported Firefox Languages

The script maps your system's POSIX locale to one of 90+ Firefox language codes.  
If your language is not available, it defaults to **English (en-US)**.

## License

MIT
