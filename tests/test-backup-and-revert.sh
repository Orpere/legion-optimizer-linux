#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT_FILE="$REPO_DIR/system-optimizer.sh"

TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT

FAKE_ETC="$TMP_ROOT/etc"
FAKE_VAR="$TMP_ROOT/var"
FAKE_BIN="$TMP_ROOT/bin"
mkdir -p "$FAKE_ETC/default" "$FAKE_ETC/NetworkManager/conf.d" "$FAKE_ETC/modprobe.d" "$FAKE_VAR/lib" "$FAKE_VAR/backups" "$FAKE_VAR/log" "$FAKE_BIN"

cat > "$FAKE_ETC/default/grub" <<'EOF'
GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"
EOF

cat > "$FAKE_ETC/NetworkManager/conf.d/99-wifi-powersave.conf" <<'EOF'
[connection]
wifi.powersave = 2
EOF

cat > "$FAKE_ETC/modprobe.d/99-nvidia-runtime-pm.conf" <<'EOF'
options nvidia NVreg_DynamicPowerManagement=0x00
EOF

# Stub platform/system commands to keep tests isolated and deterministic.
cat > "$FAKE_BIN/update-grub" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF

cat > "$FAKE_BIN/update-initramfs" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF

cat > "$FAKE_BIN/systemctl" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF

cat > "$FAKE_BIN/lsmod" <<'EOF'
#!/usr/bin/env bash
echo "nvidia 123 0"
EOF

chmod +x "$FAKE_BIN/update-grub" "$FAKE_BIN/update-initramfs" "$FAKE_BIN/systemctl" "$FAKE_BIN/lsmod"

export PATH="$FAKE_BIN:$PATH"
export SYSTEM_OPTIMIZER_ALLOW_NON_ROOT=1
export SYSTEM_OPTIMIZER_REVERT_CONFIRM=yes
export SYSTEM_OPTIMIZER_NO_PAUSE=1
export SYSTEM_OPTIMIZER_STATE_DIR="$FAKE_VAR/lib/system-optimizer"
export SYSTEM_OPTIMIZER_BACKUP_DIR="$FAKE_VAR/backups/system-optimizer"
export SYSTEM_OPTIMIZER_LOG_FILE="$FAKE_VAR/log/system-optimizer.log"
export SYSTEM_OPTIMIZER_NM_WIFI_CONF="$FAKE_ETC/NetworkManager/conf.d/99-wifi-powersave.conf"
export SYSTEM_OPTIMIZER_NVIDIA_PM_CONF="$FAKE_ETC/modprobe.d/99-nvidia-runtime-pm.conf"
export SYSTEM_OPTIMIZER_GRUB_FILE="$FAKE_ETC/default/grub"

# shellcheck disable=SC1090
source "$SCRIPT_FILE"

assert_file_contains() {
  local file="$1"
  local needle="$2"
  if ! grep -Fq "$needle" "$file"; then
    echo "ASSERT FAILED: expected '$needle' in $file"
    exit 1
  fi
}

assert_file_equals() {
  local expected="$1"
  local actual="$2"
  if ! cmp -s "$expected" "$actual"; then
    echo "ASSERT FAILED: files differ"
    echo "  expected: $expected"
    echo "  actual:   $actual"
    exit 1
  fi
}

assert_not_exists() {
  local path="$1"
  if [[ -e "$path" ]]; then
    echo "ASSERT FAILED: expected path to not exist: $path"
    exit 1
  fi
}

run_restore_existing_files_test() {
  ensure_dirs

  local grub_before="$TMP_ROOT/grub.before"
  local wifi_before="$TMP_ROOT/wifi.before"
  local nvidia_before="$TMP_ROOT/nvidia.before"
  cp -a "$SYSTEM_OPTIMIZER_GRUB_FILE" "$grub_before"
  cp -a "$SYSTEM_OPTIMIZER_NM_WIFI_CONF" "$wifi_before"
  cp -a "$SYSTEM_OPTIMIZER_NVIDIA_PM_CONF" "$nvidia_before"

  setup_grub_optimizations
  set_wifi_powersave
  enable_nvidia_runtime_pm

  assert_file_contains "$SYSTEM_OPTIMIZER_GRUB_FILE" "amd_pstate=active"
  assert_file_contains "$SYSTEM_OPTIMIZER_NM_WIFI_CONF" "wifi.powersave = 3"
  assert_file_contains "$SYSTEM_OPTIMIZER_NVIDIA_PM_CONF" "NVreg_DynamicPowerManagement=0x02"

  [[ -f "$SYSTEM_OPTIMIZER_BACKUP_DIR/grub.bak" ]]
  [[ -f "$SYSTEM_OPTIMIZER_BACKUP_DIR/99-wifi-powersave.conf.bak" ]]
  [[ -f "$SYSTEM_OPTIMIZER_BACKUP_DIR/99-nvidia-runtime-pm.conf.bak" ]]

  revert_changes

  assert_file_equals "$grub_before" "$SYSTEM_OPTIMIZER_GRUB_FILE"
  assert_file_equals "$wifi_before" "$SYSTEM_OPTIMIZER_NM_WIFI_CONF"
  assert_file_equals "$nvidia_before" "$SYSTEM_OPTIMIZER_NVIDIA_PM_CONF"
}

run_remove_generated_files_test() {
  rm -f "$SYSTEM_OPTIMIZER_BACKUP_DIR/99-wifi-powersave.conf.bak" "$SYSTEM_OPTIMIZER_BACKUP_DIR/99-nvidia-runtime-pm.conf.bak"
  rm -f "$SYSTEM_OPTIMIZER_NM_WIFI_CONF" "$SYSTEM_OPTIMIZER_NVIDIA_PM_CONF"

  set_wifi_powersave
  enable_nvidia_runtime_pm

  [[ -f "$SYSTEM_OPTIMIZER_NM_WIFI_CONF" ]]
  [[ -f "$SYSTEM_OPTIMIZER_NVIDIA_PM_CONF" ]]

  revert_changes

  assert_not_exists "$SYSTEM_OPTIMIZER_NM_WIFI_CONF"
  assert_not_exists "$SYSTEM_OPTIMIZER_NVIDIA_PM_CONF"
}

run_restore_existing_files_test
run_remove_generated_files_test

echo "PASS: backup and revert behavior verified in isolated test sandbox"
