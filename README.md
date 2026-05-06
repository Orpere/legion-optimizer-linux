# System Optimizer v2.1

Professional Ubuntu Laptop Performance & Battery Life Optimization Script

## Overview

**System Optimizer** is a comprehensive, production-grade Bash script designed for Ubuntu laptops (especially Lenovo Legion models with NVIDIA GPUs). It provides two main capabilities:

1. **Driver & Module Setup** - Install and configure NVIDIA drivers, kernel modules, and GRUB optimizations
2. **Battery Optimization** - Apply safe, reversible power-saving tweaks to extend battery life

The script uses an interactive menu system, maintains backups of all changes, and includes comprehensive logging for auditing and troubleshooting.

## Features

### New in v2.1
- ✓ Complete GRUB revert coverage (restores `/etc/default/grub` backup during `revert`)
- ✓ Test/CI-safe environment variable overrides for config paths and state locations
- ✓ Non-interactive revert confirmation support for scripted validation
- ✓ Optional pause suppression for automated test runs
- ✓ Automated backup/revert regression test script (`tests/test-backup-and-revert.sh`)

### Setup & Installation
- ✓ Automatic NVIDIA proprietary driver detection and installation
- ✓ Lenovo Legion Linux kernel module (for fan control, battery conservation)
- ✓ AMD XDNA (NPU) driver installation
- ✓ GRUB kernel parameter optimization (AMD P-State, NVIDIA DRM, screen brightness)
- ✓ Python tooling bootstrap (`pip`, `virtualenv`, `virtualenvwrapper`) for zsh
- ✓ Latest Go toolchain installer (official tarball from go.dev)
- ✓ Latest Rust toolchain installer via rustup (stable channel)
- ✓ Latest NVM installer with current Node.js and npm for zsh
- ✓ Oh My Zsh + colorls shell enhancement installer (with Ruby gem dependencies)

### Desktop Experience & App Compatibility
- ✓ Ubuntu 26 desktop themes installation (Yaru, GNOME extras, icon packs)
- ✓ Developer and multilingual font packs (Cascadia, Fira Code, JetBrains Mono, Noto)
- ✓ Electron/AppImage/Chromium runtime dependency repair
- ✓ GNOME desktop repair (reinstalls core desktop session packages)
- ✓ Automatic package-manager recovery for partially configured packages

### Battery Optimization
- ✓ CPU governor tuning (powersave mode)
- ✓ Wi-Fi power management (NetworkManager integration)
- ✓ USB autosuspend for connected peripherals
- ✓ PCI runtime power management
- ✓ SATA link power management for storage
- ✓ NVIDIA GPU runtime power management
- ✓ Power profile selection (power-saver mode)

### System Tools
- ✓ Real-time status diagnostics (battery, CPU, GPU, power profile)
- ✓ Activity logging (all changes tracked)
- ✓ Safe revert functionality (with automatic backups)
- ✓ Command-line and interactive menu modes

## System Requirements

- **OS**: Ubuntu 20.04 LTS or newer (tested on Ubuntu 26)
- **Hardware**: Laptop with battery (battery life improvements require mobile hardware)
- **Privileges**: Root/sudo access required
- **Internet**: Required for driver downloads and Git repositories

### Tested On
- Lenovo Legion 5 with NVIDIA GPU, AMD processor
- Ubuntu 24.04 LTS, Ubuntu 26

## Installation

### Option 1: Direct Installation

```bash
# Copy script to a permanent location
sudo cp system-optimizer.sh /usr/local/bin/system-optimizer
sudo chmod +x /usr/local/bin/system-optimizer

# Run from anywhere
sudo system-optimizer
```

### Option 2: Local Usage

```bash
# Make executable
chmod +x system-optimizer.sh

# Run locally
sudo ./system-optimizer.sh
```

## Usage

### Interactive Menu Mode (Default)
```bash
sudo system-optimizer
```

Opens a user-friendly menu system with setup and optimization options.

### Command-Line Mode

Run specific operations without interactive prompts:

```bash
# View help
sudo system-optimizer help

# Apply battery optimizations only
sudo system-optimizer battery

# Install Ubuntu desktop themes/fonts and fix desktop app dependencies
sudo system-optimizer desktop

# Run dependency repair only (Electron and related runtime libraries)
sudo system-optimizer fixdeps

# Repair GNOME desktop packages/session components
sudo system-optimizer desktopfix

# Show system status and diagnostics
sudo system-optimizer status

# View activity logs
sudo system-optimizer logs

# Revert persistent changes (with confirmation)
sudo system-optimizer revert
```

## Developer Toolchain Setup (zsh)

System Optimizer now includes dedicated setup menu entries for Python, Go, Rust, Node.js, and Oh My Zsh enhancements with zsh environment wiring.

### Included installers

- 🐍 **Python**: Upgrades `pip`, installs `setuptools`, `wheel`, `virtualenv`, `virtualenvwrapper`, and configures `~/.zshrc`
- 🐹 **Go**: Installs latest stable Go from go.dev into `/usr/local/go`, sets `GOROOT` + `GOPATH` in `~/.zshrc`
- 🦀 **Rust**: Installs rustup + latest stable toolchain, configures cargo env sourcing in `~/.zshrc`
- 🟢 **Node.js**: Installs latest `nvm`, latest Node.js, and updates `npm`, then configures `~/.zshrc`
- 🐚 **Shell**: Installs Oh My Zsh (if missing) and `colorls` (Ruby gem), then configures zsh aliases for enhanced `ls`

### Setup flow diagram

```mermaid
flowchart TD
   A[Start: sudo system-optimizer] --> B[Setup & Installation]
   B --> C1[1-4 Drivers and Kernel Modules]
   B --> C2[5 Python Toolchain]
   B --> C3[6 Go Toolchain]
   B --> C4[7 Rust Toolchain]
   B --> C5[8 NVM + Node.js + npm]
   B --> C6[9 Oh My Zsh + colorls]
   C2 --> D[Write managed zsh config block]
   C3 --> D
   C4 --> D
   C5 --> D
   C6 --> D
   D --> E[Open new zsh shell or source ~/.zshrc]
   E --> F[Validate tools: pip/go/rustc/cargo/node/npm/colorls]
```

## Software & Configuration Matrix

The diagnostics screen now includes a complete software and configuration inventory table so you can audit installation state in one place.

### Inventory coverage

| Icon | Category | Software / Config | How Installed | Verification | Config Path / Signal |
|------|----------|-------------------|---------------|--------------|----------------------|
| 🎮 | NVIDIA | `nvidia-smi` + active driver | Ubuntu driver install (menu option 1) | `nvidia-smi -L` | kernel module `nvidia` / `nouveau` |
| ⚡ | NVIDIA | Runtime power management | Battery optimization option 7 | file exists | `/etc/modprobe.d/99-nvidia-runtime-pm.conf` |
| 🧠 | XDNA/NPU | `amdxdna` kernel module | Setup option 4 | `lsmod \| grep amdxdna` | module state + version |
| 🧪 | XDNA/NPU | `xrt-smi` userspace runtime | Setup option 4 | `xrt-smi --version` | `/opt/xilinx/xrt/setup.sh` |
| 🔒 | XDNA/NPU | NPU memlock limits | Setup option 4 | file exists | `/etc/security/limits.d/99-amdxdna.conf` |
| 🐍 | Python | `python3`, `pip`, `virtualenvwrapper` | Setup option 5 | `python3 --version`, `python3 -m pip --version` | zsh marker `system-optimizer virtualenvwrapper` |
| 🐹 | Go | Go compiler/tooling | Setup option 6 | `go version` | zsh marker `system-optimizer golang` |
| 🦀 | Rust | `rustc`, `cargo`, rustup | Setup option 7 | `rustc --version`, `cargo --version` | zsh marker `system-optimizer rustup` |
| 🟢 | Node.js | `nvm`, `node`, `npm` | Setup option 8 | `node -v`, `npm -v`, `nvm --version` | `$HOME/.nvm` + zsh marker `system-optimizer nvm` |
| 🐚 | Shell | `oh-my-zsh`, `colorls` | Setup option 9 | `zsh --version`, `colorls --version` | `$HOME/.oh-my-zsh` + zsh marker `system-optimizer oh-my-zsh-colorls` |
| 🛠️ | System | GRUB optimization flags | Setup option 2 | grep flags in GRUB | `/etc/default/grub` |
| 📶 | System | Wi-Fi powersave profile | Battery option 3 | file exists | `/etc/NetworkManager/conf.d/99-wifi-powersave.conf` |

### Diagnostics relationship diagram

```mermaid
flowchart LR
   A[Setup and Battery Menus] --> B[Install Software]
   A --> C[Write Config Files]
   B --> D[Status and Diagnostics]
   C --> D
   D --> E[Accelerator Diagnostics Table]
   D --> F[Software and Config Inventory Table]
   E --> G[Driver and GPU/NPU Specs]
   F --> H[Toolchain + Config Presence Audit]
```

## Virtual Machine First Testing (Recommended)

Always validate setup, optimization, backup, and revert behavior in a VM before running on your daily-use laptop.

### Suggested VM profile
- Ubuntu 24.04+ or Ubuntu 26
- 4 vCPU, 8 GB RAM, 40 GB disk
- Snapshot support enabled (take a snapshot before each major test pass)

### VM test sequence

1. Create snapshot: clean OS baseline.
2. Install and run setup/battery workflows.
3. Verify backups are generated under `/var/backups/system-optimizer/`.
4. Run `sudo system-optimizer revert` and confirm all persistent files are restored/removed correctly.
5. Reboot and verify system state after revert.
6. Compare against baseline snapshot and repeat after any script change.

### Automated backup/revert validation (safe sandbox)

This repository includes an isolated regression test that does not write to real `/etc`:

```bash
bash ./tests/test-backup-and-revert.sh
```

What it validates:
- backups are created before persistent file changes
- revert restores original Wi-Fi, NVIDIA PM, and GRUB files when backups exist
- revert removes generated Wi-Fi/NVIDIA files when backups do not exist

Use this automated test as a fast pre-check, then perform full VM validation for integration behavior.

## Automation Environment Variables

For testing/CI and VM sandboxing, the script now supports these optional overrides:

- `SYSTEM_OPTIMIZER_STATE_DIR`
- `SYSTEM_OPTIMIZER_BACKUP_DIR`
- `SYSTEM_OPTIMIZER_LOG_FILE`
- `SYSTEM_OPTIMIZER_NM_WIFI_CONF`
- `SYSTEM_OPTIMIZER_NVIDIA_PM_CONF`
- `SYSTEM_OPTIMIZER_GRUB_FILE`
- `SYSTEM_OPTIMIZER_ALLOW_NON_ROOT=1` (test mode only)
- `SYSTEM_OPTIMIZER_REVERT_CONFIRM=yes` (non-interactive revert confirmation)
- `SYSTEM_OPTIMIZER_NO_PAUSE=1` (skip menu pause prompts)

## Workflow

### First-Time Setup

1. **Run Setup Menu** (One-time operations)
   ```bash
   sudo system-optimizer
   # Select "1. Setup & Installation"
   ```
   - Option 1: Install NVIDIA drivers
   - Option 2: Apply GRUB optimizations
   - Option 3: Install Lenovo Legion Linux module
   - Option 4: Install AMD XDNA driver
   - Option 5: Install Python pip + virtualenvwrapper (zsh)
   - Option 6: Install latest Go toolchain (zsh)
   - Option 7: Install latest Rust toolchain (zsh)
   - Option 8: Install latest NVM + Node.js + npm (zsh)
   - Option 9: Install Oh My Zsh + colorls (zsh)

2. **Reboot** (Required for kernel/driver changes)
   ```bash
   sudo system-optimizer
   # Select "6. Reboot System"
   ```

3. **Apply Battery Optimizations** (Post-reboot)
   ```bash
   sudo system-optimizer
   # Select "2. Battery Optimization"
   # Select "1. Enable All Power-Saving Tweaks"
   ```

4. **Optional: Install Desktop Themes & Fix App Dependencies**
   ```bash
   sudo system-optimizer
   # Select "3. Desktop Themes, Fonts & App Compatibility"
   # Select "4. Install Themes/Fonts + Fix Dependencies"
   ```

5. **If desktop session is broken (blank UI, missing shell components)**
   ```bash
   sudo system-optimizer
   # Select "3. Desktop Themes, Fonts & App Compatibility"
   # Select "3. Repair Ubuntu GNOME Desktop"
   ```

### Daily Usage

Check system status:
```bash
sudo system-optimizer status
```

Apply battery optimizations (if rebooted since last run):
```bash
sudo system-optimizer battery
```

Monitor logs:
```bash
sudo system-optimizer logs
```

## Features Explained

### CPU Governor
- Sets scaling governor to `powersave` mode
- Automatically reduces CPU frequency when idle
- **Impact**: Significant battery life improvement, negligible performance impact for typical workloads
- **Reversible**: Yes, via `revert` command or manual adjustment in `/sys/devices/system/cpu/cpu*/cpufreq/scaling_governor`

### Wi-Fi Power Saving
- Enables power-save mode 3 in NetworkManager
- Reduces Wi-Fi radio power when not actively transmitting
- **Impact**: Moderate battery improvement, may slightly increase latency
- **Reversible**: Yes, via revert command
- **Config file**: `/etc/NetworkManager/conf.d/99-wifi-powersave.conf`

### USB Autosuspend
- Automatically suspends USB devices when idle
- **Impact**: Small battery improvement, devices wake on use
- **Reversible**: Automatic on reboot

### PCI Runtime Power Management
- Enables aggressive power management for PCI devices
- **Impact**: Small battery improvement, auto-wake on device access
- **Reversible**: Automatic on reboot

### SATA Link Power Management
- Applies low-power states to storage controller links
- **Impact**: Small battery improvement, minimal latency overhead
- **Reversible**: Automatic on reboot

### NVIDIA GPU Runtime Power Management
- Enables D0i3 low-power state for NVIDIA GPU
- GPU enters low-power idle when not rendering
- **Impact**: Significant battery improvement if GPU is used
- **Reversible**: Yes, via revert command
- **Config file**: `/etc/modprobe.d/99-nvidia-runtime-pm.conf`
- **Note**: Requires reboot after first application

### AMD XDNA (NPU) Driver
- Builds and installs the [amd/xdna-driver](https://github.com/amd/xdna-driver) kernel module plus the XRT runtime from source
- Enables the Neural Processing Unit (NPU) on AMD Ryzen AI processors
- Configures unlimited `memlock` so user-space applications can pin NPU buffers
- **Requires**: Linux kernel ≥ 6.10 and internet access during installation
- **Config file**: `/etc/security/limits.d/99-amdxdna.conf`
- **Reversible**: Uninstall XRT and XDNA .deb packages manually if needed

### Power Profile (power-saver)
- Sets system-wide power profile to power-saver mode
- Integrates with power-profiles-daemon or equivalent
- **Impact**: Additional CPU/system tweaks
- **Reversible**: Automatic on reboot

### Ubuntu 26 Desktop Themes & Fonts
- Installs curated desktop theme/icon packages for GNOME on Ubuntu 26
- Installs developer-friendly and multilingual fonts
- Refreshes font cache automatically after installation
- **Impact**: Visual customization only (no power/performance penalty)
- **Reversible**: Remove installed theme/font packages with apt

### Electron & Desktop App Dependency Repair
- Installs missing shared libraries commonly needed by Electron/AppImage/Chromium apps
- Handles Ubuntu package transitions (for example t64 library variants)
- Uses U2F/FIDO fallback packages when `libu2f-udev` is unavailable on newer Ubuntu releases
- Runs dpkg and apt recovery steps to fix partially configured packages
- **Impact**: Improves app launch compatibility and stability
- **Reversible**: Remove packages manually if not needed

### Ubuntu GNOME Desktop Repair
- Repairs package-manager state (`dpkg --configure -a` and `apt -f install`)
- Reinstalls core desktop packages (`ubuntu-desktop-minimal`, `gnome-shell`, `gdm3`, etc.)
- Reinstalls Yaru desktop themes used by Ubuntu defaults
- **Impact**: Restores missing/broken desktop session components
- **Reversible**: Standard package management (`apt remove/purge`) if customized manually

## AMD XDNA (NPU) Driver – Installation & Testing

### Prerequisites

| Requirement | Details |
|-------------|---------|
| Kernel | ≥ 6.10 (CONFIG_AMD_IOMMU SVA support required) |
| CPU | AMD Ryzen AI / Phoenix / Hawk Point with NPU block |
| OS | Ubuntu 22.04, 24.04, or newer |
| Internet | Required during build (clones GitHub repositories) |
| Tools | `git`, `build-essential`, `cmake` (installed automatically) |

> **Ubuntu 24.04 shortcut** – the script auto-installs the HWE kernel if your current kernel is too old:
> ```bash
> sudo apt install --install-recommends linux-generic-hwe-24.04
> sudo reboot
> ```
> On Ubuntu 22.04 you must build/install a kernel ≥ 6.10 manually before running setup.

### Installing the NPU Driver

Run the setup menu and select the AMD XDNA option:

```bash
sudo system-optimizer
# Select "1. Setup & Installation"
# Select "4. Install AMD XDNA driver"
```

Or, if you are using local mode:

```bash
sudo ./system-optimizer.sh
```

What the installer does:

1. Verifies kernel ≥ 6.10 (offers HWE upgrade on Ubuntu 24.04 if needed)
2. Clones `https://github.com/amd/xdna-driver.git` to `/tmp/xdna-driver`
3. Runs `tools/amdxdna_deps.sh` to fetch all build dependencies
4. Builds and installs the **XRT base** package (`xrt_*-amd64-base.deb`)
5. Builds and installs the **XDNA plugin** package (`xrt_plugin*-amdxdna.deb`)
6. Writes `/etc/security/limits.d/99-amdxdna.conf` for unlimited `memlock`
7. Sources `/opt/xilinx/xrt/setup.sh` and runs `xrt-smi validate`

After installation **reboot** (or at minimum log out and back in) so the kernel module loads and memory limit changes take effect.

### Testing the NPU

#### 1. Verify the kernel module is loaded

```bash
lsmod | grep amdxdna
```

Expected output (module name and size will vary by kernel):

```
amdxdna               102400  0
```

#### 2. Source the XRT environment

```bash
source /opt/xilinx/xrt/setup.sh
```

Add this line to `~/.bashrc` to make it permanent:

```bash
echo 'source /opt/xilinx/xrt/setup.sh' >> ~/.bashrc
```

#### 3. Run the XRT built-in validation

```bash
xrt-smi validate
```

A passing run ends with a line similar to:

```
Validation completed. Please run the command '--verbose' option for more details
```

#### 4. Examine device information

```bash
# List detected NPU devices
xrt-smi examine

# Detailed device report
xrt-smi examine --verbose
```

Look for a device entry with `type: NPU` or `amdxdna` in the output.

#### 5. Check NPU device node

```bash
ls -la /dev/accel/
```

The NPU exposes itself as an accelerator device (e.g., `/dev/accel/accel0`). If the directory is empty or missing, the kernel module did not load – reboot and check `dmesg | grep -i xdna`.

#### 6. Inspect kernel messages

```bash
dmesg | grep -i xdna
```

Healthy output looks like:

```
amdxdna 0000:c4:00.1: iommu sv39 ... probing done
amdxdna 0000:c4:00.1: XRT platform activated
```

### Troubleshooting NPU Issues

| Symptom | Likely Cause | Fix |
|---------|-------------|-----|
| `lsmod` shows no `amdxdna` | Kernel < 6.10 or module not built | Check kernel version; reinstall driver |
| `/dev/accel/` empty | Module failed to probe | `dmesg \| grep -i xdna`; reboot |
| `xrt-smi` not found | XRT env not sourced | `source /opt/xilinx/xrt/setup.sh` |
| `xrt-smi validate` fails | Wrong firmware or memlock limits | Log out/in; check `/etc/security/limits.d/99-amdxdna.conf` |
| Build fails with cmake error | snap cmake used instead of apt cmake | Script installs `/usr/local/bin/cmake` wrapper automatically; re-run setup |

---

## Safety & Reversibility

### Backup Strategy
All persistent configuration files are backed up automatically before modification:
- **Backup location**: `/var/backups/system-optimizer/`
- **Automatic**: Yes, only on first modification
- **Manual restore**: Possible via `sudo system-optimizer revert`

### Non-Persistent Changes
The following tweaks are **runtime-only** and automatically revert on reboot:
- CPU governor settings
- USB autosuspend
- PCI runtime PM
- SATA link PM

### Persistent Changes
These changes survive reboot and require explicit revert:
- Wi-Fi power saving config
- NVIDIA power management kernel module parameter
- GRUB kernel parameters (only if you ran setup option 2)

## Logging & Diagnostics

All operations are logged to:
```
/var/log/system-optimizer.log
```

View recent activity:
```bash
sudo system-optimizer logs
```

Example log entries:
```
[2026-05-05 14:23:15] SUCCESS: CPU governor set to powersave (8 cores)
[2026-05-05 14:23:16] SUCCESS: Wi-Fi power saving enabled (NetworkManager)
[2026-05-05 14:23:17] SUCCESS: NVIDIA runtime power management configured
```

## System Status

Check current system state:
```bash
sudo system-optimizer status
```

Displays:
- Battery capacity & power consumption
- CPU scaling governors
- Current power profile
- GPU power state
- Loaded kernel modules
- Applied persistent configurations

## Troubleshooting

### Issue: Script says "No battery found"
**Cause**: Desktop system without battery
**Solution**: Many tweaks still apply; USB and PCI management still help with peripherals

### Issue: NVIDIA driver installation fails
**Cause**: Graphics driver PPA unavailable or conflicting version
**Solution**: 
```bash
sudo ubuntu-drivers autoinstall
```
Then retry script

### Issue: Wi-Fi stops working after optimization
**Cause**: Power saving too aggressive for your hardware
**Solution**: Revert and adjust manually
```bash
sudo system-optimizer revert
```

### Issue: System sluggish after optimization
**Cause**: CPU powersave governor too aggressive
**Solution**: Check status and verify CPU governor is set correctly
```bash
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor
```

### Issue: Changes reverted after reboot
**Expected behavior** for runtime tweaks (CPU governor, USB autosuspend, etc.)
**Solution**: Run battery optimization menu again after each reboot to re-apply runtime tweaks

### Issue: `fixdeps` reports "Some runtime dependencies failed: libu2f-udev"
**Cause**: On newer Ubuntu releases, `libu2f-udev` may not be published as a standalone package
**Solution**: Update to the latest script and run `sudo system-optimizer fixdeps` again. The script now falls back to `libu2f-host0` or `libfido2-1` and continues safely if dedicated U2F udev rules are unavailable.

### Issue: GNOME desktop is blank, broken, or missing core components
**Cause**: Corrupted desktop package state or missing session packages
**Solution**: Run `sudo system-optimizer desktopfix` or use the desktop menu option `Repair Ubuntu GNOME Desktop`, then log out/in or reboot.

## Reverting Changes

### Complete Revert
Remove ALL persistent configurations:
```bash
sudo system-optimizer revert
```

This restores or removes:
- Wi-Fi power saving config
- NVIDIA power management kernel parameter
- Updates initramfs and restarts NetworkManager
- Requires reboot to complete

### Partial Revert
Manually edit configuration files:
```bash
# Wi-Fi power saving
sudo nano /etc/NetworkManager/conf.d/99-wifi-powersave.conf

# NVIDIA power management
sudo nano /etc/modprobe.d/99-nvidia-runtime-pm.conf
```

## Performance vs. Battery Trade-offs

| Feature | Battery Impact | Performance Impact | Risk |
|---------|----------------|--------------------|------|
| CPU Powersave Governor | ⭐⭐⭐ High | ⭐ Minimal | ⭐ Very Safe |
| Wi-Fi Power Saving | ⭐⭐ Medium | ⭐ Minimal latency | ⭐ Safe |
| USB Autosuspend | ⭐ Low | ⭐ Minimal | ⭐ Safe |
| PCI Runtime PM | ⭐ Low | ⭐ Minimal | ⭐ Safe |
| SATA Link PM | ⭐ Low | ⭐⭐ Possible I/O delay | ⭐ Safe |
| NVIDIA GPU PM | ⭐⭐⭐ High | ⭐⭐ GPU-dependent | ⭐ Safe |

**Legend**: ⭐ = Low Impact, ⭐⭐⭐ = High Impact

## Advanced: Manual Configuration

### CPU Governor Persistence
For permanent CPU governor settings across reboots, install and configure a power management daemon:

```bash
# Option 1: cpupower (if available)
sudo apt install linux-tools-generic
sudo cpupower frequency-set -g powersave

# Option 2: Create systemd service (create /etc/systemd/system/cpu-powersave.service)
[Unit]
Description=Set CPU to powersave governor
After=multi-user.target

[Service]
Type=oneshot
ExecStart=/bin/bash -c 'for f in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do echo powersave > $f; done'
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target

# Then enable:
sudo systemctl daemon-reload
sudo systemctl enable cpu-powersave.service
```

### Custom GRUB Parameters
Edit GRUB configuration directly:
```bash
sudo nano /etc/default/grub
# Modify GRUB_CMDLINE_LINUX_DEFAULT line
# Then run: sudo update-grub
# Then reboot
```

## Support & Issues

### Common Questions

**Q: Will this slow down my system?**
A: No for typical workloads. Power-saving modes adjust CPU frequency dynamically. You'll only notice a difference if you frequently run CPU-intensive tasks. GPU tasks are unaffected.

**Q: Can I undo all changes?**
A: Yes, use `sudo system-optimizer revert` to remove all persistent changes. Runtime tweaks automatically revert on reboot.

**Q: Should I run this on desktop systems?**
A: Most tweaks are safe and beneficial even on desktops. Battery-related diagnostics won't show meaningful data, but power management still applies to USB and PCI devices.

**Q: How often should I run battery optimization?**
A: Once after each reboot. Runtime tweaks don't persist across reboot, so re-apply after rebooting.

### Reporting Issues

If you encounter problems:
1. Check logs: `sudo system-optimizer logs | tail -20`
2. Run diagnostics: `sudo system-optimizer status`
3. Try reverting: `sudo system-optimizer revert`
4. Review backup files: `ls -la /var/backups/system-optimizer/`

## Files & Directories

```
/usr/local/bin/system-optimizer          # Installed script location (if installed)
~/Documents/system-optimizer.sh          # Original script location
/var/lib/system-optimizer/               # State directory (logs, timestamps)
/var/backups/system-optimizer/           # Backup configs (before modifications)
/var/log/system-optimizer.log            # Activity log
/etc/NetworkManager/conf.d/99-wifi-powersave.conf      # Wi-Fi config
/etc/modprobe.d/99-nvidia-runtime-pm.conf               # NVIDIA kernel module config
/etc/default/grub                                       # Boot parameters (if modified)
```

## Version History

### v2.0.0 (2026-05-05)
- Merged battery optimization and driver setup into single unified script
- Professional menu system with color output
- Comprehensive logging and backup system
- Added command-line mode alongside interactive menus
- Added Ubuntu 26 desktop themes/fonts menu and Electron dependency repair with `libu2f-udev` fallback handling
- Added GNOME desktop repair command (`desktopfix`) for broken/missing desktop session packages
- Safety improvements and error handling
- Professional documentation

### v1.1.0 (Historical)
- Lenovo Legion specific optimizations
- NVIDIA driver support
- Basic battery drain fixes

### v1.0.0 (Historical)
- Initial driver installation script

## License

This script is provided as-is for Ubuntu system optimization. Use responsibly and with understanding of system administration concepts.

## Contributing

To improve this script:
1. Test changes thoroughly in a virtual machine first
2. Ensure all backups work correctly
3. Document any new features clearly
4. Test revert functionality completely

---

**Last Updated**: 2026-05-05
**Maintained For**: Ubuntu 20.04 LTS and newer
**Tested Devices**: Lenovo Legion 5 with NVIDIA GPU + AMD processor

For updates and latest information, keep this README alongside your script.
