#!/usr/bin/env bash
################################################################################
# System Optimizer - Ubuntu Laptop Performance & Battery Life Script
# 
# Purpose: Unified tool for driver setup, kernel module installation,
#          and battery optimization for Linux laptops (with optional Legion/NVIDIA features)
#
# Requires: root/sudo privileges
# OS: Ubuntu 20.04+ (tested on Ubuntu 26)
################################################################################

set -u

SCRIPT_VERSION="2.0.0"
SCRIPT_NAME="$(basename "$0")"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Directories for state management and backups
STATE_DIR="/var/lib/system-optimizer"
BACKUP_DIR="/var/backups/system-optimizer"
LOG_FILE="/var/log/system-optimizer.log"

# Config file paths
NM_WIFI_CONF="/etc/NetworkManager/conf.d/99-wifi-powersave.conf"
NVIDIA_PM_CONF="/etc/modprobe.d/99-nvidia-runtime-pm.conf"
GRUB_FILE="/etc/default/grub"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

################################################################################
# Utility Functions
################################################################################

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
}

print_header() {
  echo -e "${BLUE}========================================${NC}"
  echo -e "${BLUE}$1${NC}"
  echo -e "${BLUE}========================================${NC}"
}

print_success() {
  echo -e "${GREEN}[✓]${NC} $1"
  log "SUCCESS: $1"
}

print_error() {
  echo -e "${RED}[✗]${NC} $1"
  log "ERROR: $1"
}

print_info() {
  echo -e "${YELLOW}[•]${NC} $1"
  log "INFO: $1"
}

print_help() {
  cat <<EOF
${BLUE}System Optimizer v${SCRIPT_VERSION}${NC}
Ubuntu Laptop Performance & Battery Life Optimization

${BLUE}USAGE:${NC}
  sudo $SCRIPT_NAME [COMMAND]

${BLUE}COMMANDS:${NC}
  (no args)     Interactive menu mode (default)
  setup         Run setup wizards (drivers, modules, optimizations)
  battery       Apply battery optimization tweaks only
  desktop       Install Ubuntu desktop themes/fonts and fix app dependencies
  fixdeps       Repair Electron/desktop app runtime dependencies
  desktopfix    Reinstall and repair core Ubuntu GNOME desktop packages
  status        Show system optimization status
  revert        Revert persistent changes (with confirmation)
  logs          Show recent activity logs
  help          Display this help message

${BLUE}EXAMPLES:${NC}
  sudo $SCRIPT_NAME
  sudo $SCRIPT_NAME setup
  sudo $SCRIPT_NAME battery
  sudo $SCRIPT_NAME desktop
  sudo $SCRIPT_NAME fixdeps
  sudo $SCRIPT_NAME desktopfix
  sudo $SCRIPT_NAME status

${BLUE}INFO:${NC}
  - Requires sudo/root privileges
  - Creates backups before modifying system files
  - Logs all changes to: $LOG_FILE
  - State stored in: $STATE_DIR

EOF
}

install_ubuntu_desktop_themes_fonts() {
  print_header "Install Ubuntu 26 Desktop Themes & Fonts"

  if ! repair_ubuntu_apt_sources; then
    print_error "Could not repair Ubuntu apt sources"
    pause_menu
    return 1
  fi

  local theme_packages=(
    yaru-theme-gtk
    yaru-theme-icon
    yaru-theme-sound
    gnome-themes-extra
    papirus-icon-theme
    adwaita-icon-theme-full
  )

  local font_packages=(
    fonts-cascadia-code
    fonts-firacode
    fonts-jetbrains-mono
    fonts-noto-core
    fonts-noto-cjk
    fonts-noto-color-emoji
    fonts-ubuntu
  )

  local pkg
  local failed_pkgs=()

  print_info "Installing desktop theme packages..."
  apt-get update
  for pkg in "${theme_packages[@]}"; do
    if check_package_installed "$pkg"; then
      print_success "Already installed: $pkg"
      continue
    fi

    if apt-get install -y "$pkg"; then
      print_success "Installed: $pkg"
    else
      print_error "Failed to install: $pkg"
      failed_pkgs+=("$pkg")
    fi
  done

  print_info "Installing font packages..."
  for pkg in "${font_packages[@]}"; do
    if check_package_installed "$pkg"; then
      print_success "Already installed: $pkg"
      continue
    fi

    if apt-get install -y "$pkg"; then
      print_success "Installed: $pkg"
    else
      print_error "Failed to install: $pkg"
      failed_pkgs+=("$pkg")
    fi
  done

  fc-cache -f >/dev/null 2>&1 || true

  if [[ ${#failed_pkgs[@]} -gt 0 ]]; then
    print_error "Some theme/font packages failed: ${failed_pkgs[*]}"
    log "Desktop themes/fonts installation completed with failures"
  else
    print_success "Desktop themes and fonts installed"
    log "Desktop themes/fonts installation completed"
  fi

  print_info "Apply themes with GNOME Tweaks (optional): sudo apt install -y gnome-tweaks"
  pause_menu
}

fix_desktop_app_dependencies() {
  print_header "Fix Electron & Desktop App Dependencies"

  if ! repair_ubuntu_apt_sources; then
    print_error "Could not repair Ubuntu apt sources"
    pause_menu
    return 1
  fi

  # Runtime libraries commonly required by Electron, AppImage, and Chromium-based apps.
  local runtime_packages=(
    ca-certificates
    libasound2
    libatk-bridge2.0-0
    libatk1.0-0
    libc6
    libcairo2
    libcups2
    libdbus-1-3
    libdrm2
    libgbm1
    libglib2.0-0
    libgtk-3-0
    libnspr4
    libnss3
    libpango-1.0-0
    libu2f-udev
    libwayland-client0
    libx11-6
    libx11-xcb1
    libxcb1
    libxcomposite1
    libxdamage1
    libxext6
    libxfixes3
    libxkbcommon0
    libxrandr2
    libxrender1
    libxshmfence1
    libxss1
    libxtst6
    xdg-utils
  )

  local pkg
  local failed_pkgs=()

  apt-get update
  for pkg in "${runtime_packages[@]}"; do
    if check_package_installed "$pkg"; then
      print_success "Already installed: $pkg"
      continue
    fi

    if apt-get install -y "$pkg"; then
      print_success "Installed: $pkg"
      continue
    fi

    case "$pkg" in
      libasound2)
        if apt-get install -y libasound2t64; then
          print_success "Installed fallback: libasound2t64"
          continue
        fi
        ;;
      libcups2)
        if apt-get install -y libcups2t64; then
          print_success "Installed fallback: libcups2t64"
          continue
        fi
        ;;
      libu2f-udev)
        if apt-get install -y libu2f-host0; then
          print_success "Installed fallback: libu2f-host0"
          continue
        fi
        if apt-get install -y libfido2-1; then
          print_success "Installed fallback: libfido2-1"
          continue
        fi
        # Some Ubuntu releases no longer ship libu2f-udev as a standalone package.
        print_info "libu2f-udev unavailable in current repositories; skipping optional U2F udev rules"
        continue
        ;;
    esac

    print_error "Failed to install: $pkg"
    failed_pkgs+=("$pkg")
  done

  print_info "Repairing partially configured packages..."
  dpkg --configure -a >/dev/null 2>&1 || true
  apt-get install -f -y >/dev/null 2>&1 || true

  if [[ ${#failed_pkgs[@]} -gt 0 ]]; then
    print_error "Some runtime dependencies failed: ${failed_pkgs[*]}"
    log "Desktop app dependency repair completed with failures"
  else
    print_success "Electron/desktop runtime dependencies are ready"
    log "Desktop app dependency repair completed"
  fi

  pause_menu
}

fix_ubuntu_desktop_environment() {
  print_header "Repair Ubuntu GNOME Desktop"

  if ! repair_ubuntu_apt_sources; then
    print_error "Could not repair Ubuntu apt sources"
    pause_menu
    return 1
  fi

  print_info "Repairing package manager state..."
  apt-get update
  dpkg --configure -a >/dev/null 2>&1 || true
  apt-get install -f -y >/dev/null 2>&1 || true

  local desktop_packages=(
    ubuntu-desktop-minimal
    gnome-shell
    gnome-session
    gdm3
    gnome-control-center
    gnome-terminal
    nautilus
    yaru-theme-gtk
    yaru-theme-icon
    yaru-theme-sound
    xdg-desktop-portal
    xdg-desktop-portal-gtk
  )

  local pkg
  local failed_pkgs=()

  print_info "Reinstalling core GNOME desktop packages..."
  for pkg in "${desktop_packages[@]}"; do
    if apt-get install --reinstall -y "$pkg"; then
      print_success "Reinstalled: $pkg"
    elif apt-get install -y "$pkg"; then
      print_success "Installed: $pkg"
    else
      print_error "Failed to repair: $pkg"
      failed_pkgs+=("$pkg")
    fi
  done

  if has_cmd update-icon-caches; then
    update-icon-caches /usr/share/icons/* >/dev/null 2>&1 || true
  fi

  # Do not restart gdm3 automatically: restarting the display manager can
  # terminate the active desktop session and interrupt this repair flow.
  if has_cmd systemctl; then
    systemctl daemon-reload 2>/dev/null || true
  fi

  if [[ ${#failed_pkgs[@]} -gt 0 ]]; then
    print_error "Desktop repair completed with failures: ${failed_pkgs[*]}"
    log "Desktop repair completed with failures"
  else
    print_success "Ubuntu desktop packages repaired successfully"
    log "Desktop repair completed successfully"
  fi

  print_info "Log out and back in, or reboot, if desktop glitches persist"
  print_info "If needed, restart GNOME manually from a TTY: sudo systemctl restart gdm3"
  pause_menu
}

require_root() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    print_error "This script requires root/sudo privileges"
    echo "Usage: sudo $SCRIPT_NAME"
    exit 1
  fi
}

ensure_dirs() {
  mkdir -p "$STATE_DIR" "$BACKUP_DIR" "$(dirname "$LOG_FILE")"
  log "Directories initialized"
}

has_cmd() {
  command -v "$1" >/dev/null 2>&1
}

check_package_installed() {
  # Check if a package is installed via dpkg
  dpkg -l | grep -q "^ii.*$1" 2>/dev/null
}

check_and_install_deps() {
  local -n dep_array=$1  # Reference to array passed in
  local missing_deps=()
  local failed_deps=()

  install_dep_with_fallback() {
    local dep="$1"

    if apt-get install -y "$dep"; then
      return 0
    fi

    case "$dep" in
      ubuntu-drivers)
        apt-get install -y ubuntu-drivers-common
        ;;
      add-apt-repository)
        apt-get install -y software-properties-common
        ;;
      pkg-config)
        apt-get install -y pkgconf
        ;;
      libdrm-dev)
        apt-get install -y libdrm-devel || apt-get install -y libdrm
        ;;
      python3-pip)
        apt-get install -y python3-pip || apt-get install -y python3-pip python3-venv
        ;;
      libboost-all-dev)
        apt-get install -y libboost-all-dev \
          || apt-get install -y libboost-dev

        if ! compgen -G "/usr/lib/*/cmake/Boost-*/BoostConfig.cmake" >/dev/null \
           && ! compgen -G "/usr/lib/cmake/Boost-*/BoostConfig.cmake" >/dev/null; then
          local boost_dev_pkg=""
          boost_dev_pkg=$(apt-cache search '^libboost[0-9][0-9.\-]*-dev$' 2>/dev/null | awk 'NR==1 {print $1}')
          if [[ -n "$boost_dev_pkg" ]]; then
            apt-get install -y "$boost_dev_pkg"
          fi
        fi
        ;;
      libncurses-dev)
        apt-get install -y libncurses-dev \
          || apt-get install -y ncurses-dev \
          || apt-get install -y ncurses-devel \
          || apt-get install -y libtinfo-dev

        if [[ ! -f "/usr/include/curses.h" && ! -f "/usr/include/ncurses.h" ]] \
           || ! ldconfig -p 2>/dev/null | grep -Eq 'libncursesw?\.so'; then
          local curses_dev_pkg=""
          curses_dev_pkg=$(apt-cache search '^(lib)?ncurses.*dev(el)?$' 2>/dev/null | awk 'NR==1 {print $1}')
          if [[ -n "$curses_dev_pkg" ]]; then
            apt-get install -y "$curses_dev_pkg"
          fi
        fi
        ;;
      linux-headers-*)
        # Handle custom kernels where exact linux-headers-$(uname -r) may not exist
        apt-get install -y "$dep" \
          || apt-get install -y linux-headers-generic \
          || apt-get install -y linux-headers-amd64

        if [[ ! -e "/lib/modules/$(uname -r)/build" ]]; then
          local hdr_pkg=""
          hdr_pkg=$(apt-cache search '^linux-headers-[0-9].*-generic$' 2>/dev/null | awk 'NR==1 {print $1}')
          if [[ -n "$hdr_pkg" ]]; then
            apt-get install -y "$hdr_pkg"
          fi
        fi
        ;;
      *)
        return 1
        ;;
    esac
  }

  dep_is_satisfied() {
    local dep="$1"
    case "$dep" in
      libdrm-dev)
        has_cmd pkg-config && pkg-config --exists libdrm 2>/dev/null
        ;;
      libboost-all-dev)
        compgen -G "/usr/lib/*/cmake/Boost-*/BoostConfig.cmake" >/dev/null \
          || compgen -G "/usr/lib/cmake/Boost-*/BoostConfig.cmake" >/dev/null \
          || check_package_installed libboost-all-dev \
          || check_package_installed libboost-dev \
          || dpkg -l | grep -Eq '^ii\s+libboost[0-9][0-9.\-]*-dev\s'
        ;;
      libncurses-dev)
        ([[ -f "/usr/include/curses.h" || -f "/usr/include/ncurses.h" ]] \
          && ldconfig -p 2>/dev/null | grep -Eq 'libncursesw?\.so') \
          || dpkg -l | grep -Eq '^ii\s+(lib)?ncurses.*dev(el)?\s'
        ;;
      linux-headers-*)
        [[ -e "/lib/modules/$(uname -r)/build" ]]
        ;;
      add-apt-repository)
        has_cmd add-apt-repository
        ;;
      *)
        has_cmd "$dep" || check_package_installed "$dep"
        ;;
    esac
  }
  
  print_info "Checking dependencies..."
  
  for dep in "${dep_array[@]}"; do
    if dep_is_satisfied "$dep"; then
      print_success "Already installed: $dep"
    else
      missing_deps+=("$dep")
    fi
  done
  
  if [[ ${#missing_deps[@]} -gt 0 ]]; then
    print_info "Installing missing dependencies: ${missing_deps[*]}"
    apt-get update

    for dep in "${missing_deps[@]}"; do
      print_info "Installing dependency: $dep"
      if install_dep_with_fallback "$dep" && dep_is_satisfied "$dep"; then
        print_success "Installed: $dep"
      else
        print_error "Failed to install: $dep"
        failed_deps+=("$dep")
      fi
    done

    if [[ ${#failed_deps[@]} -gt 0 ]]; then
      print_error "Failed dependencies: ${failed_deps[*]}"
      return 1
    fi

    print_success "Dependencies installed successfully"
  else
    print_success "All dependencies already installed"
  fi
  return 0
}

repair_ubuntu_apt_sources() {
  if [[ ! -f /etc/os-release ]]; then
    return 0
  fi

  # shellcheck disable=SC1091
  . /etc/os-release
  if [[ "${ID:-}" != "ubuntu" ]]; then
    return 0
  fi

  local codename="${VERSION_CODENAME:-${UBUNTU_CODENAME:-}}"
  if [[ -z "$codename" ]] && has_cmd lsb_release; then
    codename="$(lsb_release -sc 2>/dev/null || true)"
  fi

  if [[ -z "$codename" ]]; then
    print_error "Could not determine Ubuntu codename for apt source repair"
    return 1
  fi

  # If core packages are unavailable, restore official Ubuntu repositories.
  if ! apt-cache policy cmake 2>/dev/null | grep -q "Candidate:" \
     || apt-cache policy cmake 2>/dev/null | grep -q "Candidate: (none)"; then
    print_info "Ubuntu package indexes look incomplete; restoring official apt sources..."

    mkdir -p "$BACKUP_DIR"
    if [[ -f /etc/apt/sources.list ]] && [[ ! -f "$BACKUP_DIR/sources.list.bak" ]]; then
      cp -a /etc/apt/sources.list "$BACKUP_DIR/sources.list.bak"
    fi

    cat > /etc/apt/sources.list <<EOF
deb http://archive.ubuntu.com/ubuntu $codename main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu $codename-updates main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu $codename-backports main restricted universe multiverse
deb http://security.ubuntu.com/ubuntu $codename-security main restricted universe multiverse
EOF
  fi

  # Disable broken graphics-drivers PPA entries for unsupported codenames.
  if [[ -d /etc/apt/sources.list.d ]]; then
    local ppa_file
    while IFS= read -r ppa_file; do
      if grep -q "ppa.launchpadcontent.net/graphics-drivers/ppa/ubuntu" "$ppa_file"; then
        sed -i 's|^deb |# deb |' "$ppa_file"
        sed -i 's|^deb-src |# deb-src |' "$ppa_file"
        print_info "Disabled graphics-drivers PPA in $ppa_file for dependency setup"
      fi
    done < <(find /etc/apt/sources.list.d -type f -name '*.list' 2>/dev/null)
  fi

  apt-get update

  if apt-cache policy cmake 2>/dev/null | grep -q "Candidate: (none)"; then
    print_error "APT repair did not restore Ubuntu package candidates (cmake still unavailable)"
    return 1
  fi

  print_success "APT sources verified for Ubuntu package installation"
  return 0
}

save_backup() {
  local src="$1"
  local dst="${2:-$BACKUP_DIR/$(basename "$src").bak}"
  if [[ -f "$src" ]]; then
    if [[ ! -f "$dst" ]]; then
      cp -a "$src" "$dst"
      print_info "Backup saved: $dst"
    fi
  fi
}

press_enter_continue() {
  if [[ -t 0 ]]; then
    read -r -p "Press Enter to continue..." || true
  else
    print_info "Non-interactive input detected; continuing without pause"
  fi
}

pause_menu() {
  press_enter_continue
}

run_desktop_compatibility_bundle() {
  local failed=0

  install_ubuntu_desktop_themes_fonts || failed=1
  fix_desktop_app_dependencies || failed=1

  if [[ "$failed" -eq 0 ]]; then
    print_success "Desktop themes/fonts and app compatibility tasks completed"
    log "Desktop compatibility bundle completed"
  else
    print_error "Desktop compatibility bundle completed with failures"
    log "Desktop compatibility bundle completed with failures"
    return 1
  fi
}

################################################################################
# Section 1: Driver & Module Installation
################################################################################

install_nvidia_drivers() {
  print_header "Install Latest NVIDIA Proprietary Drivers"
  
  # Check and install dependencies
  local nvidia_deps=(ubuntu-drivers add-apt-repository build-essential)
  if ! check_and_install_deps nvidia_deps; then
    print_error "Failed to install required NVIDIA dependencies"
    pause_menu
    return 1
  fi
  
  print_info "Adding graphics-drivers PPA..."
  add-apt-repository -y ppa:graphics-drivers/ppa
  apt-get update
  
  RECOMMENDED_DRIVER=$(ubuntu-drivers devices 2>/dev/null | grep -i recommended | awk '{print $3}' || echo "")
  
  if [[ -z "$RECOMMENDED_DRIVER" ]]; then
    print_info "Auto-detecting recommended driver..."
    ubuntu-drivers autoinstall -y
    print_success "NVIDIA drivers installed (autodetect method)"
  else
    print_info "Installing recommended driver: $RECOMMENDED_DRIVER"
    apt-get install -y "$RECOMMENDED_DRIVER"
    print_success "NVIDIA driver installed: $RECOMMENDED_DRIVER"
  fi
  
  print_error "Reboot required for NVIDIA drivers to take full effect"
  log "NVIDIA driver installation completed"
  pause_menu
}

install_legion_linux() {
  print_header "Install Lenovo Legion Linux Kernel Module"
  
  # Check and install dependencies
  local legion_deps=(git make dkms build-essential python3 curl wget ca-certificates)
  if ! check_and_install_deps legion_deps; then
    print_error "Failed to install required dependencies"
    pause_menu
    return 1
  fi

  cd /tmp
  if [[ -d "LenovoLegionLinux" ]]; then
    rm -rf LenovoLegionLinux
  fi
  
  print_info "Cloning LenovoLegionLinux repository..."
  if ! git clone https://github.com/johnfanv2/LenovoLegionLinux.git; then
    print_error "Failed to clone LenovoLegionLinux repository"
    log "Failed to clone LenovoLegionLinux"
    pause_menu
    return 1
  fi
  
  cd LenovoLegionLinux/kernel_module
  
  print_info "Building and installing DKMS module..."
  if make dkms; then
    print_success "Lenovo Legion Linux kernel module installed"
    print_info "Installing legion_gui Python package..."
    # Bootstrap pip if not available
    if ! python3 -m pip --version >/dev/null 2>&1; then
      print_info "Bootstrapping pip via get-pip.py..."
      local get_pip_methods_tried=0
      if python3 -m ensurepip --upgrade >/dev/null 2>&1; then
        print_success "pip bootstrapped via ensurepip"
      elif has_cmd wget; then
        wget -qO /tmp/get-pip.py https://bootstrap.pypa.io/get-pip.py && python3 /tmp/get-pip.py --break-system-packages && get_pip_methods_tried=1
      elif has_cmd curl; then
        curl -fsSL https://bootstrap.pypa.io/get-pip.py -o /tmp/get-pip.py && python3 /tmp/get-pip.py --break-system-packages && get_pip_methods_tried=1
      fi
      if [[ $get_pip_methods_tried -eq 1 ]]; then
        print_success "pip bootstrapped via get-pip.py"
      fi
    fi
    if ! python3 -m pip --version >/dev/null 2>&1; then
      print_error "Could not install pip; trying apt fallback..."
      apt-get install -y python3-pip python3-venv 2>/dev/null || true
    fi
    if python3 -m pip install --break-system-packages --prefix=/usr/local \
         /tmp/LenovoLegionLinux/python/legion_linux/ 2>/dev/null \
       || python3 -m pip install --prefix=/usr/local \
         /tmp/LenovoLegionLinux/python/legion_linux/; then
      print_success "legion_gui installed — run: sudo legion_gui"
    else
      print_error "Failed to install legion_gui Python package"
    fi
  else
    print_error "Failed to build/install DKMS module"
  fi
  
  log "Legion Linux module installation completed"
  pause_menu
}

install_amd_xdna() {
  print_header "Install AMD XDNA (NPU) Driver"

  local _cmake_wrapper_installed=false
  local CMAKE_BIN=""
  cleanup_install_amd_xdna() {
    if [[ "$_cmake_wrapper_installed" == true ]]; then
      rm -f /usr/local/bin/cmake
      print_info "Removed temporary cmake wrapper"
    fi
  }
  trap cleanup_install_amd_xdna RETURN

  # ── Kernel version check ──────────────────────────────────────────────────
  # amdxdna requires Linux ≥ 6.10 (CONFIG_AMD_IOMMU SVA support).
  local kernel_ver
  kernel_ver="$(uname -r)"
  local kernel_major kernel_minor
  kernel_major="$(echo "$kernel_ver" | cut -d. -f1)"
  kernel_minor="$(echo "$kernel_ver" | cut -d. -f2)"

  if [[ "$kernel_major" -lt 6 ]] || { [[ "$kernel_major" -eq 6 ]] && [[ "$kernel_minor" -lt 10 ]]; }; then
    print_error "Kernel $kernel_ver does not meet the minimum requirement (≥ 6.10)."

    # Detect Ubuntu release for targeted upgrade advice
    local ubuntu_ver=""
    if [[ -f /etc/os-release ]]; then
      ubuntu_ver="$(. /etc/os-release && echo "${VERSION_ID:-}")"
    fi

    case "$ubuntu_ver" in
      24.04)
        print_info "Ubuntu 24.04 detected — installing HWE kernel (linux-generic-hwe-24.04)..."
        apt-get update
        if apt-get install -y --install-recommends linux-generic-hwe-24.04; then
          print_success "HWE kernel installed. A reboot is required before the driver can be loaded."
          print_error "Please reboot and re-run this script."
        else
          print_error "Failed to install HWE kernel. Install it manually:"
          print_info "  sudo apt install --install-recommends linux-generic-hwe-24.04 && sudo reboot"
        fi
        log "AMD XDNA installation aborted - kernel upgrade needed"
        pause_menu
        return 1
        ;;
      22.04)
        print_info "Ubuntu 22.04 detected — you must manually build/install a kernel ≥ 6.10."
        print_info "See: https://github.com/amd/xdna-driver#ubuntu-2204"
        log "AMD XDNA installation aborted - kernel upgrade needed"
        pause_menu
        return 1
        ;;
      *)
        print_info "Please upgrade to a kernel ≥ 6.10 and re-run this script."
        log "AMD XDNA installation aborted - kernel $kernel_ver too old"
        pause_menu
        return 1
        ;;
    esac
  fi

  print_success "Kernel $kernel_ver meets requirements (≥ 6.10)"

  # ── Minimum pre-requisites before running amdxdna_deps.sh ─────────────────
  if ! repair_ubuntu_apt_sources; then
    print_error "Could not repair Ubuntu apt sources"
    log "AMD XDNA installation failed - apt sources misconfigured"
    pause_menu
    return 1
  fi

  local base_deps=(git build-essential)
  if ! check_and_install_deps base_deps; then
    print_error "Failed to install base dependencies (git, build-essential)"
    log "AMD XDNA installation failed - base deps missing"
    pause_menu
    return 1
  fi

  # ── Clone repository ───────────────────────────────────────────────────────
  local XDNA_SRC="/tmp/xdna-driver"
  if [[ -d "$XDNA_SRC" ]]; then
    print_info "Removing existing clone at $XDNA_SRC..."
    rm -rf "$XDNA_SRC"
  fi

  print_info "Cloning AMD XDNA driver repository..."
  if ! git clone https://github.com/amd/xdna-driver.git "$XDNA_SRC"; then
    print_error "Failed to clone AMD XDNA repository"
    log "AMD XDNA clone failed"
    pause_menu
    return 1
  fi

  cd "$XDNA_SRC"

  print_info "Initializing submodules (xrt and others)..."
  if ! git submodule update --init --recursive; then
    print_error "Failed to initialize submodules"
    log "AMD XDNA submodule init failed"
    pause_menu
    return 1
  fi

  # ── Install build dependencies via official script ─────────────────────────
  print_info "Running tools/amdxdna_deps.sh to install build dependencies..."
  if [[ ! -x "tools/amdxdna_deps.sh" ]]; then
    print_error "tools/amdxdna_deps.sh not found or not executable"
    log "AMD XDNA installation failed - deps script missing"
    pause_menu
    return 1
  fi

  local deps_log="/tmp/amdxdna_deps.log"
  if ! DEBIAN_FRONTEND=noninteractive bash tools/amdxdna_deps.sh 2>&1 | tee "$deps_log"; then
    print_error "amdxdna_deps.sh reported errors; attempting package manager recovery and retry..."
    log "amdxdna_deps.sh failed, running apt/dpkg recovery"

    apt-get update || true
    dpkg --configure -a || true
    apt-get install -f -y || true

    if ! DEBIAN_FRONTEND=noninteractive bash tools/amdxdna_deps.sh 2>&1 | tee -a "$deps_log"; then
      print_error "amdxdna_deps.sh failed again. Review log: $deps_log"
      log "AMD XDNA installation failed - dependency installation error"
      pause_menu
      return 1
    fi
  fi
  print_success "Build dependencies installed"

  # ── Ensure ncurses dev headers are present (snap cmake can't find them) ────
  print_info "Ensuring libncurses-dev is installed..."
  apt-get install -y libncurses-dev 2>/dev/null || apt-get install -y libncurses5-dev 2>/dev/null || true

  # ── Shadow snap cmake with a wrapper pointing to /usr/bin/cmake ──────────
  # The snap cmake is confined and cannot read /usr/include or /usr/lib, so
  # FindCurses (and other Find* modules) always fail even when packages are
  # installed.  Prepending PATH is not sufficient because child build.sh scripts
  # may re-inherit the default PATH that places snap first.
  # Solution: find an unrestricted cmake binary (apt first, then pip fallback)
  # and drop a thin wrapper at /usr/local/bin/cmake so it wins over
  # /snap/bin/cmake regardless of PATH.
  print_info "Installing cmake via apt (unrestricted; avoids snap sandbox)..."
  apt-get install -y cmake 2>/dev/null || true

  if [[ -x "/usr/bin/cmake" ]]; then
    CMAKE_BIN="/usr/bin/cmake"
  fi

  # Fallback for environments without /usr/bin/cmake package.
  if [[ -z "$CMAKE_BIN" ]]; then
    print_info "apt cmake unavailable, trying Python cmake package fallback..."
    if ! python3 -m pip --version >/dev/null 2>&1; then
      python3 -m ensurepip --upgrade >/dev/null 2>&1 || true
    fi
    if python3 -m pip --version >/dev/null 2>&1; then
      python3 -m pip install --break-system-packages cmake >/dev/null 2>&1 || true
    fi

    if [[ -x "/usr/local/bin/cmake" ]]; then
      CMAKE_BIN="/usr/local/bin/cmake"
    elif has_cmd cmake; then
      local detected_cmake
      detected_cmake="$(command -v cmake)"
      if [[ "$detected_cmake" != /snap/* ]]; then
        CMAKE_BIN="$detected_cmake"
      fi
    fi
  fi

  if [[ -n "$CMAKE_BIN" ]]; then
    if [[ "$CMAKE_BIN" != "/usr/local/bin/cmake" && ! -e "/usr/local/bin/cmake" ]]; then
      printf '#!/bin/sh\nexec "%s" "$@"\n' "$CMAKE_BIN" > /usr/local/bin/cmake
      chmod +x /usr/local/bin/cmake
      _cmake_wrapper_installed=true
      print_info "cmake wrapper installed at /usr/local/bin/cmake -> $CMAKE_BIN"
    fi
    export PATH="/usr/local/bin:/usr/bin:${PATH}"
    export CMAKE="$CMAKE_BIN"
    hash -r 2>/dev/null || true
    print_info "Using cmake binary: $CMAKE_BIN"
    print_info "$("$CMAKE_BIN" --version 2>/dev/null | head -1)"
  else
    print_error "No unrestricted cmake found. Install cmake from apt or pip and retry."
    print_info "Current cmake path: $(command -v cmake 2>/dev/null || echo 'not found')"
    log "AMD XDNA installation failed - no non-snap cmake available"
    pause_menu
    return 1
  fi

  # ── Build and install XRT base package (if not already installed) ──────────
  local xrt_installed=false
  if dpkg -l 2>/dev/null | grep -Eq '^ii\s+xrt\b'; then
    print_info "XRT base package is already installed — skipping XRT build"
    xrt_installed=true
  fi

  if [[ "$xrt_installed" == false ]]; then
    print_info "Building XRT base package (this may take a while)..."
    cd "$XDNA_SRC/xrt/build"

    if [[ -n "$CMAKE_BIN" ]]; then
      if ! CMAKE="$CMAKE_BIN" bash build.sh -npu -opt; then
        print_error "XRT build failed"
        log "AMD XDNA installation failed - XRT build error"
        pause_menu
        return 1
      fi
    elif ! bash build.sh -npu -opt; then
      print_error "XRT build failed"
      log "AMD XDNA installation failed - XRT build error"
      pause_menu
      return 1
    fi

    # Find and install the generated XRT base .deb
    local xrt_base_deb=""
    xrt_base_deb="$(find "$XDNA_SRC/xrt/build/Release" -maxdepth 1 \
                      -name "xrt_*-amd64-base.deb" 2>/dev/null | sort | tail -n1)"

    if [[ -z "$xrt_base_deb" ]]; then
      print_error "XRT base .deb package not found in xrt/build/Release/"
      log "AMD XDNA installation failed - XRT .deb not found"
      pause_menu
      return 1
    fi

    print_info "Installing XRT base package: $(basename "$xrt_base_deb")"
    if ! apt-get install -y "$xrt_base_deb"; then
      print_error "Failed to install XRT base package"
      log "AMD XDNA installation failed - XRT .deb install error"
      pause_menu
      return 1
    fi

    print_success "XRT base package installed"
    cd "$XDNA_SRC"
  fi

  # ── Build XDNA driver / XRT plugin package ────────────────────────────────
  print_info "Building AMD XDNA driver release package..."
  cd "$XDNA_SRC/build"

  if [[ -n "$CMAKE_BIN" ]]; then
    if ! CMAKE="$CMAKE_BIN" bash build.sh -release; then
      print_error "XDNA driver build failed"
      log "AMD XDNA build failed"
      pause_menu
      return 1
    fi
  elif ! bash build.sh -release; then
    print_error "XDNA driver build failed"
    log "AMD XDNA build failed"
    pause_menu
    return 1
  fi

  # Find and install the XRT plugin (XDNA) .deb
  local xdna_plugin_deb=""
  xdna_plugin_deb="$(find "$XDNA_SRC/build/Release" -maxdepth 1 \
                       -name "xrt_plugin*-amdxdna.deb" 2>/dev/null | sort | tail -n1)"

  if [[ -z "$xdna_plugin_deb" ]]; then
    print_error "XDNA plugin .deb package not found in build/Release/"
    log "AMD XDNA installation failed - plugin .deb not found"
    pause_menu
    return 1
  fi

  print_info "Installing XDNA plugin package: $(basename "$xdna_plugin_deb")"
  if ! apt-get install -y "$xdna_plugin_deb"; then
    print_error "Failed to install XDNA plugin package"
    log "AMD XDNA installation failed - plugin .deb install error"
    pause_menu
    return 1
  fi

  print_success "AMD XDNA (NPU) driver installed"

  # ── Configure memory limits (required for NPU access) ─────────────────────
  local memlock_conf="/etc/security/limits.d/99-amdxdna.conf"
  if [[ ! -f "$memlock_conf" ]]; then
    print_info "Configuring memory limits for NPU access..."
    mkdir -p /etc/security/limits.d
    tee "$memlock_conf" > /dev/null <<'EOF'
* soft memlock unlimited
* hard memlock unlimited
EOF
    print_success "Memory limits configured: $memlock_conf"
    print_info "Log out and back in (or reboot) for memory limit changes to take effect"
  else
    print_info "Memory limits already configured: $memlock_conf"
  fi

  # ── Validate installation ─────────────────────────────────────────────────
  print_info "Validating XDNA installation..."
  if [[ -f "/opt/xilinx/xrt/setup.sh" ]]; then
    # shellcheck source=/dev/null
    source /opt/xilinx/xrt/setup.sh
    if has_cmd xrt-smi; then
      xrt-smi validate 2>&1 | tee -a "$LOG_FILE" || true
    else
      print_info "xrt-smi not found in PATH after sourcing setup.sh; validate manually:"
      print_info "  source /opt/xilinx/xrt/setup.sh && xrt-smi validate"
    fi
  else
    print_info "XRT setup script not found at /opt/xilinx/xrt/setup.sh"
    print_info "Validate manually: source /opt/xilinx/xrt/setup.sh && xrt-smi validate"
  fi

  log "AMD XDNA installation completed"
  pause_menu
}

setup_grub_optimizations() {
  print_header "Apply GRUB Kernel Parameters"
  
  save_backup "$GRUB_FILE"
  
  local PARAMS="amd_pstate=active nvidia_drm.modeset=1 nvidia.NVreg_PreserveVideoMemoryAllocations=1 acpi_backlight=native"

  if grep -q "amd_pstate=active" "$GRUB_FILE"; then
    print_info "GRUB parameters already optimized"
  else
    print_info "Adding kernel parameters to GRUB..."
    sed -i "s/^GRUB_CMDLINE_LINUX_DEFAULT=\"\(.*\)\"/GRUB_CMDLINE_LINUX_DEFAULT=\"\1 $PARAMS\"/" "$GRUB_FILE"
    update-grub
    print_success "GRUB parameters updated"
  fi
  
  log "GRUB optimization completed"
  pause_menu
}

################################################################################
# Section 2: Battery Optimization Runtime Tweaks
################################################################################

set_power_profile() {
  if has_cmd powerprofilesctl; then
    local current
    current="$(powerprofilesctl get 2>/dev/null || echo "")"
    if [[ "$current" != "power-saver" ]]; then
      powerprofilesctl set power-saver
      print_success "Power profile set to: power-saver"
    else
      print_info "Power profile already: power-saver"
    fi
  else
    print_info "powerprofilesctl not available (skipping power profile)"
  fi
}

set_cpu_governor_powersave() {
  local changed=0
  for gov_file in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    [[ -e "$gov_file" ]] || continue
    if [[ -w "$gov_file" ]]; then
      echo powersave > "$gov_file" 2>/dev/null || continue
      changed=$((changed + 1))
    fi
  done

  if [[ "$changed" -gt 0 ]]; then
    print_success "CPU governor set to powersave ($changed cores)"
  else
    print_info "CPU governor controls not available"
  fi
}

set_wifi_powersave() {
  mkdir -p /etc/NetworkManager/conf.d
  save_backup "$NM_WIFI_CONF"

  cat > "$NM_WIFI_CONF" <<'EOF'
[connection]
wifi.powersave = 3
EOF

  if has_cmd systemctl; then
    systemctl reload NetworkManager 2>/dev/null || \
    systemctl restart NetworkManager 2>/dev/null || true
  fi

  print_success "Wi-Fi power saving enabled (NetworkManager)"
}

set_usb_autosuspend() {
  local changed=0
  for p in /sys/bus/usb/devices/*/power/control; do
    [[ -e "$p" ]] || continue
    if [[ -w "$p" ]]; then
      echo auto > "$p" 2>/dev/null || continue
      changed=$((changed + 1))
    fi
  done

  if [[ "$changed" -gt 0 ]]; then
    print_success "USB autosuspend enabled ($changed devices)"
  else
    print_info "USB autosuspend controls not available"
  fi
}

set_pci_runtime_pm() {
  local changed=0
  for p in /sys/bus/pci/devices/*/power/control; do
    [[ -e "$p" ]] || continue
    if [[ -w "$p" ]]; then
      echo auto > "$p" 2>/dev/null || continue
      changed=$((changed + 1))
    fi
  done

  if [[ "$changed" -gt 0 ]]; then
    print_success "PCI runtime power management enabled ($changed devices)"
  else
    print_info "PCI runtime PM controls not available"
  fi
}

set_sata_link_pm() {
  local changed=0
  for p in /sys/class/scsi_host/host*/link_power_management_policy; do
    [[ -e "$p" ]] || continue
    if [[ -w "$p" ]]; then
      if grep -q "med_power_with_dipm" "$p" 2>/dev/null; then
        echo med_power_with_dipm > "$p" 2>/dev/null || continue
      else
        echo min_power > "$p" 2>/dev/null || continue
      fi
      changed=$((changed + 1))
    fi
  done

  if [[ "$changed" -gt 0 ]]; then
    print_success "SATA link power management configured ($changed hosts)"
  else
    print_info "SATA link power management not available"
  fi
}

enable_nvidia_runtime_pm() {
  if ! lsmod 2>/dev/null | grep -q "^nvidia"; then
    if ! has_cmd lspci || ! lspci 2>/dev/null | grep -qi NVIDIA; then
      print_info "NVIDIA GPU not detected (skipping NVIDIA PM)"
      return
    fi
  fi

  save_backup "$NVIDIA_PM_CONF"

  cat > "$NVIDIA_PM_CONF" <<'EOF'
options nvidia NVreg_DynamicPowerManagement=0x02
EOF

  if has_cmd update-initramfs; then
    update-initramfs -u -k all 2>/dev/null || true
  fi

  print_success "NVIDIA runtime power management configured"
  print_error "Reboot required for kernel module parameter to take effect"
}

################################################################################
# Section 3: Status & Diagnostics
################################################################################

show_status() {
  print_header "System Optimization Status"

  echo -e "\n${BLUE}=== Hardware Summary ===${NC}"

  local system_vendor="Unknown"
  local product_name="Unknown"
  local product_version=""
  local board_name="Unknown"
  local bios_version="Unknown"
  local cpu_model="Unknown"
  local cpu_cores="Unknown"
  local total_mem="Unknown"
  local gpu_summary="Unknown"

  [[ -r "/sys/class/dmi/id/sys_vendor" ]] && system_vendor="$(tr -d '\n' < /sys/class/dmi/id/sys_vendor)"
  [[ -r "/sys/class/dmi/id/product_name" ]] && product_name="$(tr -d '\n' < /sys/class/dmi/id/product_name)"
  [[ -r "/sys/class/dmi/id/product_version" ]] && product_version="$(tr -d '\n' < /sys/class/dmi/id/product_version)"
  [[ -r "/sys/class/dmi/id/board_name" ]] && board_name="$(tr -d '\n' < /sys/class/dmi/id/board_name)"
  [[ -r "/sys/class/dmi/id/bios_version" ]] && bios_version="$(tr -d '\n' < /sys/class/dmi/id/bios_version)"

  if [[ -r "/proc/cpuinfo" ]]; then
    cpu_model="$(grep -m1 -E '^model name\s*:' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//' || echo "Unknown")"
  fi

  if has_cmd nproc; then
    cpu_cores="$(nproc --all 2>/dev/null || echo "Unknown")"
  fi

  if [[ -r "/proc/meminfo" ]]; then
    total_mem="$(awk '/^MemTotal:/ {printf "%.1f GiB", $2/1024/1024}' /proc/meminfo 2>/dev/null || echo "Unknown")"
  fi

  if has_cmd lspci; then
    gpu_summary="$(lspci 2>/dev/null | grep -E 'VGA compatible controller|3D controller|Display controller' | sed 's/^.*: //' | paste -sd '; ' -)"
    [[ -z "$gpu_summary" ]] && gpu_summary="Unknown"
  fi

  echo "Model: $system_vendor $product_name${product_version:+ ($product_version)}"
  echo "Mainboard: $board_name"
  echo "BIOS: $bios_version"
  echo "CPU: $cpu_model"
  echo "CPU Cores: $cpu_cores"
  echo "Memory: $total_mem"
  echo "GPU(s): $gpu_summary"
  
  echo -e "\n${BLUE}=== Power Supply ===${NC}"
  local bat_found=0
  for b in /sys/class/power_supply/BAT*; do
    [[ -d "$b" ]] || continue
    bat_found=1
    echo "Battery: $(basename "$b")"
    [[ -f "$b/status" ]] && echo "  Status: $(cat "$b/status")"
    [[ -f "$b/capacity" ]] && echo "  Capacity: $(cat "$b/capacity")%"
    [[ -f "$b/power_now" ]] && echo "  Power: $(cat "$b/power_now" 2>/dev/null | awk '{printf "%.2f W", $1/1000000}') "
  done
  [[ "$bat_found" -eq 0 ]] && echo "No battery found (AC-only system?)"

  echo -e "\n${BLUE}=== CPU Scaling ===${NC}"
  local gov_count=0
  for gov_file in /sys/devices/system/cpu/cpu[0-3]/cpufreq/scaling_governor; do
    [[ -f "$gov_file" ]] || continue
    echo "$(basename $(dirname "$gov_file")): $(cat "$gov_file")"
    gov_count=$((gov_count + 1))
  done
  [[ "$gov_count" -eq 0 ]] && echo "No scaling governors found"

  echo -e "\n${BLUE}=== Power Profile ===${NC}"
  if has_cmd powerprofilesctl; then
    powerprofilesctl get 2>/dev/null || echo "N/A"
  else
    echo "powerprofilesctl not available"
  fi

  echo -e "\n${BLUE}=== Persistent Configs ===${NC}"
  [[ -f "$NM_WIFI_CONF" ]] && echo "✓ Wi-Fi power saving: $NM_WIFI_CONF" || echo "✗ Wi-Fi power saving not configured"
  [[ -f "$NVIDIA_PM_CONF" ]] && echo "✓ NVIDIA PM config: $NVIDIA_PM_CONF" || echo "✗ NVIDIA PM not configured"
  
  echo -e "\n${BLUE}=== GPU Status ===${NC}"
  if lsmod 2>/dev/null | grep -q "^nvidia"; then
    echo "✓ NVIDIA driver loaded"
    if [[ -f "/sys/class/drm/card0/device/power_state" ]]; then
      echo "  Power state: $(cat /sys/class/drm/card0/device/power_state 2>/dev/null || echo "N/A")"
    fi
  else
    echo "✗ NVIDIA driver not loaded"
  fi

  echo -e "\n${BLUE}=== Modules ===${NC}"
  lsmod 2>/dev/null | grep -E "amdxdna|legion_acpi" | head -5 || echo "No Legion/XDNA modules detected"

  pause_menu
}

show_logs() {
  print_header "Recent Activity Logs"
  if [[ -f "$LOG_FILE" ]]; then
    tail -50 "$LOG_FILE"
  else
    echo "No logs found yet."
  fi
  pause_menu
}

################################################################################
# Section 4: Revert & Cleanup
################################################################################

revert_changes() {
  print_header "Revert Persistent Changes"
  
  echo -e "${YELLOW}This will revert all persistent configurations created by this script.${NC}"
  local confirm=""
  if ! read -r -p "Are you sure you want to continue? (yes/no): " confirm; then
    print_error "Unable to read confirmation input"
    return 1
  fi
  
  if [[ "$confirm" != "yes" ]]; then
    print_info "Revert cancelled"
    return
  fi

  if [[ -f "$BACKUP_DIR/99-wifi-powersave.conf.bak" ]]; then
    cp -a "$BACKUP_DIR/99-wifi-powersave.conf.bak" "$NM_WIFI_CONF"
    print_success "Restored: Wi-Fi power saving config"
  else
    rm -f "$NM_WIFI_CONF"
    print_success "Removed: Wi-Fi power saving config"
  fi

  if [[ -f "$BACKUP_DIR/99-nvidia-runtime-pm.conf.bak" ]]; then
    cp -a "$BACKUP_DIR/99-nvidia-runtime-pm.conf.bak" "$NVIDIA_PM_CONF"
    print_success "Restored: NVIDIA PM config"
  else
    rm -f "$NVIDIA_PM_CONF"
    print_success "Removed: NVIDIA PM config"
  fi

  if has_cmd update-initramfs; then
    update-initramfs -u -k all 2>/dev/null || true
  fi

  if has_cmd systemctl; then
    systemctl reload NetworkManager 2>/dev/null || true
  fi

  print_success "All persistent changes reverted"
  print_error "Reboot recommended to complete revert"
  log "User reverted persistent changes"
  pause_menu
}

################################################################################
# Section 5: Interactive Menus
################################################################################

setup_menu() {
  while true; do
    clear
    print_header "SETUP & INSTALLATION"
    echo ""
    echo "Configure drivers, kernel modules, and system optimizations."
    echo "Recommended order: 1 → 2 → 3 → 4 → 5"
    echo ""
    echo "1. Install Latest NVIDIA Proprietary Drivers"
    echo "2. Apply GRUB Kernel Parameters (AMD P-State, NVIDIA, Brightness)"
    echo "3. Install Lenovo Legion Linux Kernel Module"
    echo "4. Install AMD XDNA (NPU) Driver"
    echo "5. Back to Main Menu"
    echo ""
    local choice=""
    if ! read -r -p "Select [1-5]: " choice; then
      print_error "Input closed; returning to main menu"
      return
    fi

    case "$choice" in
      1) install_nvidia_drivers ;;
      2) setup_grub_optimizations ;;
      3) install_legion_linux ;;
      4) install_amd_xdna ;;
      5) return ;;
      *) print_error "Invalid choice" && sleep 1 ;;
    esac
  done
}

battery_menu() {
  while true; do
    clear
    print_header "BATTERY OPTIMIZATION"
    echo ""
    echo "Apply power-saving tweaks to reduce battery drain."
    echo ""
    echo "1. Enable All Power-Saving Tweaks (Recommended)"
    echo "2. Set CPU Governor to Powersave"
    echo "3. Enable Wi-Fi Power Saving"
    echo "4. Enable USB Autosuspend"
    echo "5. Enable PCI Runtime Power Management"
    echo "6. Enable SATA Link Power Management"
    echo "7. Enable NVIDIA Runtime Power Management (persistent)"
    echo "8. Set Power Profile (Power-Saver mode)"
    echo "9. Back to Main Menu"
    echo ""
    local choice=""
    if ! read -r -p "Select [1-9]: " choice; then
      print_error "Input closed; returning to main menu"
      return
    fi

    case "$choice" in
      1)
        print_header "Applying All Battery Optimizations..."
        set_cpu_governor_powersave
        set_wifi_powersave
        set_usb_autosuspend
        set_pci_runtime_pm
        set_sata_link_pm
        enable_nvidia_runtime_pm
        set_power_profile
        print_success "All battery optimizations applied"
        log "User applied all battery optimizations"
        pause_menu
        ;;
      2) set_cpu_governor_powersave && pause_menu ;;
      3) set_wifi_powersave && pause_menu ;;
      4) set_usb_autosuspend && pause_menu ;;
      5) set_pci_runtime_pm && pause_menu ;;
      6) set_sata_link_pm && pause_menu ;;
      7) enable_nvidia_runtime_pm && pause_menu ;;
      8) set_power_profile && pause_menu ;;
      9) return ;;
      *) print_error "Invalid choice" && sleep 1 ;;
    esac
  done
}

desktop_menu() {
  while true; do
    clear
    print_header "DESKTOP THEMES, FONTS & APP COMPATIBILITY"
    echo ""
    echo "Install Ubuntu 26 themes/fonts and repair app runtime dependencies."
    echo ""
    echo "1. Install Ubuntu 26 Desktop Themes & Fonts"
    echo "2. Fix Electron/Desktop App Dependencies"
    echo "3. Repair Ubuntu GNOME Desktop"
    echo "4. Install Themes/Fonts + Fix Dependencies (Recommended)"
    echo "5. Back to Main Menu"
    echo ""
    local choice=""
    if ! read -r -p "Select [1-5]: " choice; then
      print_error "Input closed; returning to main menu"
      return
    fi

    case "$choice" in
      1) install_ubuntu_desktop_themes_fonts ;;
      2) fix_desktop_app_dependencies ;;
      3) fix_ubuntu_desktop_environment ;;
      4) run_desktop_compatibility_bundle ;;
      5) return ;;
      *) print_error "Invalid choice" && sleep 1 ;;
    esac
  done
}

main_menu() {
  while true; do
    clear
    echo -e "${BLUE}╔════════════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║   System Optimizer v${SCRIPT_VERSION}${NC}                        ${BLUE}║${NC}"
    echo -e "${BLUE}║   Ubuntu Laptop Performance & Battery Life        ${BLUE}║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo "Choose an option:"
    echo ""
    echo "  1. Setup & Installation (drivers, kernel modules)"
    echo "  2. Battery Optimization (power-saving tweaks)"
    echo "  3. Desktop Themes, Fonts & App Compatibility"
    echo "  4. System Status & Diagnostics"
    echo "  5. View Activity Logs"
    echo "  6. Revert Persistent Changes"
    echo "  7. Reboot System"
    echo "  8. Exit"
    echo ""
    local choice=""
    if ! read -r -p "Select [1-8]: " choice; then
      print_error "Input closed; exiting"
      exit 1
    fi

    case "$choice" in
      1) setup_menu ;;
      2) battery_menu ;;
      3) desktop_menu ;;
      4) show_status ;;
      5) show_logs ;;
      6) revert_changes ;;
      7)
        echo ""
        echo -e "${YELLOW}System will reboot in 10 seconds...${NC}"
        sleep 10
        reboot
        ;;
      8)
        echo ""
        print_success "Exiting System Optimizer"
        exit 0
        ;;
      *)
        print_error "Invalid choice"
        sleep 1
        ;;
    esac
  done
}

################################################################################
# Main Entry Point
################################################################################

main() {
  require_root
  ensure_dirs

  local cmd="${1:-menu}"

  case "$cmd" in
    setup)
      setup_menu
      ;;
    battery)
      battery_menu
      ;;
    desktop)
      run_desktop_compatibility_bundle
      ;;
    fixdeps)
      fix_desktop_app_dependencies
      ;;
    desktopfix)
      fix_ubuntu_desktop_environment
      ;;
    status)
      show_status
      ;;
    logs)
      show_logs
      ;;
    revert)
      revert_changes
      ;;
    help)
      print_help
      ;;
    menu|"")
      main_menu
      ;;
    *)
      print_error "Unknown command: $cmd"
      print_help
      exit 1
      ;;
  esac
}

main "$@"
