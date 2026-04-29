#!/usr/bin/env bash
###############################################################################
# build-hyprland-arm.sh
#
# Builds a custom Arch Linux ARM aarch64 bootable disk image with Hyprland,
# Omarchy-style aesthetics, for Apple Silicon VMware Fusion.
#
# MUST be run as root on an aarch64 Arch Linux (ARM) system.
# Output: a raw .img and a .vmdk for VMware Fusion.
#
# Usage:  sudo ./build-hyprland-arm.sh
###############################################################################
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK="/tmp/alarm-build"
ROOTFS="${WORK}/rootfs"
IMG_FILE="${SCRIPT_DIR}/archlinux-arm-hyprland.img"
VMDK_FILE="${SCRIPT_DIR}/archlinux-arm-hyprland.vmdk"
IMG_SIZE="16G"
HOSTNAME="archarm-hypr"
USERNAME="arch"
PASSWORD="arch"
ROOTPASS="root"
LOOP_DEV=""

# ── Cleanup ──────────────────────────────────────────────────────────────────
cleanup() {
    echo "[*] Cleaning up..."
    umount -R "${ROOTFS}" 2>/dev/null || true
    [ -n "${LOOP_DEV}" ] && losetup -d "${LOOP_DEV}" 2>/dev/null || true
}
trap cleanup EXIT

# ── Preflight ────────────────────────────────────────────────────────────────
preflight() {
    if [ "$(id -u)" -ne 0 ]; then echo "ERROR: run as root"; exit 1; fi
    local arch; arch="$(uname -m)"
    if [ "$arch" != "aarch64" ]; then
        echo "WARNING: running on ${arch}, not aarch64."
        echo "You need qemu-user-static + binfmt_misc configured."
        read -rp "Continue anyway? [y/N] " ans
        [[ "$ans" =~ ^[Yy] ]] || exit 1
    fi
    for cmd in pacstrap mkfs.ext4 mkfs.fat parted losetup arch-chroot mksquashfs xorriso grub-mkstandalone; do
        if ! command -v "$cmd" &>/dev/null; then
            echo "ERROR: $cmd not found. Install: arch-install-scripts dosfstools parted squashfs-tools libisoburn grub"
            exit 1
        fi
    done
}

# ── Create disk image & partitions ───────────────────────────────────────────
create_image() {
    echo "[*] Creating ${IMG_SIZE} disk image..."
    rm -f "${IMG_FILE}"
    truncate -s "${IMG_SIZE}" "${IMG_FILE}"

    parted -s "${IMG_FILE}" mklabel gpt
    parted -s "${IMG_FILE}" mkpart ESP fat32 1MiB 513MiB
    parted -s "${IMG_FILE}" set 1 esp on
    parted -s "${IMG_FILE}" mkpart root ext4 513MiB 100%

    LOOP_DEV="$(losetup --find --show --partscan "${IMG_FILE}")"
    echo "    loop device: ${LOOP_DEV}"

    mkfs.fat -F32 "${LOOP_DEV}p1"
    mkfs.ext4 -L archarm "${LOOP_DEV}p2"

    mkdir -p "${ROOTFS}"
    mount "${LOOP_DEV}p2" "${ROOTFS}"
    mkdir -p "${ROOTFS}/boot/efi"
    mount "${LOOP_DEV}p1" "${ROOTFS}/boot/efi"
}

# ── pacman.conf for ALARM repos ──────────────────────────────────────────────
write_pacman_conf() {
    cat > "${WORK}/pacman-arm.conf" << 'PACCONF'
[options]
Architecture = aarch64
SigLevel = Never
ParallelDownloads = 5

[core]
Server = http://mirror.archlinuxarm.org/$arch/$repo

[extra]
Server = http://mirror.archlinuxarm.org/$arch/$repo

[alarm]
Server = http://mirror.archlinuxarm.org/$arch/$repo

[aur]
Server = http://mirror.archlinuxarm.org/$arch/$repo
PACCONF
}

# ── Bootstrap ────────────────────────────────────────────────────────────────
bootstrap() {
    echo "[*] Bootstrapping base system..."
    pacstrap -C "${WORK}/pacman-arm.conf" -G -M "${ROOTFS}" \
        base linux-aarch64 linux-firmware mkinitcpio \
        grub efibootmgr dosfstools \
        networkmanager sudo nano vim git wget curl unzip man-db zsh \
        hyprland xdg-desktop-portal-hyprland qt5-wayland qt6-wayland \
        foot waybar wofi swaybg mako thunar \
        pipewire pipewire-pulse wireplumber \
        sddm qt5-quickcontrols2 qt5-graphicaleffects \
        grim slurp wl-clipboard brightnessctl pamixer playerctl \
        htop fastfetch polkit-kde-agent \
        ttf-jetbrains-mono-nerd ttf-font-awesome noto-fonts noto-fonts-emoji \
        papirus-icon-theme \
        open-vm-tools \
        imagemagick \
        starship

    genfstab -U "${ROOTFS}" >> "${ROOTFS}/etc/fstab"
}

# ── System configuration (chroot) ───────────────────────────────────────────
configure_system() {
    echo "[*] Configuring system inside chroot..."
    cat > "${ROOTFS}/tmp/setup.sh" << SETUPEOF
#!/bin/bash
set -e

# Timezone & locale
ln -sf /usr/share/zoneinfo/America/Los_Angeles /etc/localtime
hwclock --systohc || true
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf

# Hostname
echo "${HOSTNAME}" > /etc/hostname
cat > /etc/hosts << EOF
127.0.0.1  localhost
::1        localhost
127.0.1.1  ${HOSTNAME}.localdomain ${HOSTNAME}
EOF

# Root password
echo "root:${ROOTPASS}" | chpasswd

# Create user
useradd -m -G wheel,video,audio,input -s /usr/bin/zsh "${USERNAME}"
echo "${USERNAME}:${PASSWORD}" | chpasswd
echo "%wheel ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/wheel

# mkinitcpio
mkinitcpio -P

# GRUB for UEFI aarch64
grub-install --target=arm64-efi --efi-directory=/boot/efi --bootloader-id=ARCH --removable || true
sed -i 's/GRUB_TIMEOUT=5/GRUB_TIMEOUT=3/' /etc/default/grub
sed -i 's/GRUB_CMDLINE_LINUX_DEFAULT=".*"/GRUB_CMDLINE_LINUX_DEFAULT="quiet loglevel=3"/' /etc/default/grub
grub-mkconfig -o /boot/grub/grub.cfg

# Enable services
systemctl enable NetworkManager
systemctl enable sddm
systemctl enable vmtoolsd
systemctl enable vmware-vmblock-fuse || true

# VMware env for Hyprland
mkdir -p /etc/environment.d
cat > /etc/environment.d/vmware-wayland.conf << EOF
WLR_NO_HARDWARE_CURSORS=1
WLR_RENDERER_ALLOW_SOFTWARE=1
MOZ_ENABLE_WAYLAND=1
QT_QPA_PLATFORM=wayland
XDG_SESSION_TYPE=wayland
XDG_CURRENT_DESKTOP=Hyprland
EOF

# Wallpaper (generated gradient)
mkdir -p /usr/share/backgrounds
convert -size 3840x2160 \
    xc:'#11111b' \
    -fill '#1e1e2e' -draw "rectangle 0,0 3840,1080" \
    \( -size 3840x2160 gradient:'#181825'-'#11111b' \) -compose overlay -composite \
    \( -size 3840x2160 radial-gradient:'#302d41'-'#11111b' \) -compose soft-light -composite \
    \( -size 3840x2160 plasma:fractal -blur 0x40 -normalize -modulate 30,40 -fill '#cba6f7' -tint 20 \) -compose soft-light -composite \
    -modulate 100,120 \
    /usr/share/backgrounds/wallpaper.png 2>/dev/null || \
convert -size 3840x2160 gradient:'#1e1e2e'-'#11111b' /usr/share/backgrounds/wallpaper.png 2>/dev/null || \
echo "ImageMagick wallpaper generation skipped"

# Starship config
mkdir -p /etc/skel/.config
cat > /etc/skel/.config/starship.toml << 'EOF'
format = """[\$os\$username](bg:#1e1e2e fg:#cba6f7)\$directory\$git_branch\$git_status\$character"""

[os]
disabled = false
style = "fg:#cba6f7"

[username]
show_always = true
style_user = "fg:#cba6f7"
format = "[ \$user](\$style) "

[directory]
style = "fg:#89b4fa"
format = "[ \$path](\$style) "
truncation_length = 3

[git_branch]
style = "fg:#a6e3a1"
format = "[ \$branch](\$style) "

[git_status]
style = "fg:#f38ba8"
format = "[\$all_status\$ahead_behind](\$style) "

[character]
success_symbol = "[❯](fg:#a6e3a1)"
error_symbol = "[❯](fg:#f38ba8)"
EOF

# zshrc
cat > /etc/skel/.zshrc << 'ZSHEOF'
autoload -Uz compinit && compinit
HISTSIZE=5000
SAVEHIST=5000
HISTFILE=~/.zsh_history
setopt appendhistory sharehistory
alias ls='ls --color=auto'
alias ll='ls -la'
alias grep='grep --color=auto'
alias vim='nvim 2>/dev/null || vim'
alias fetch='fastfetch'
eval "\$(starship init zsh)"
ZSHEOF

echo "[*] Chroot setup complete."
SETUPEOF
    chmod +x "${ROOTFS}/tmp/setup.sh"
    arch-chroot "${ROOTFS}" /tmp/setup.sh
    rm -f "${ROOTFS}/tmp/setup.sh"
}

# ── Desktop configs (written into /etc/skel and user home) ───────────────────
install_configs() {
    echo "[*] Installing Hyprland / Waybar / Wofi / Foot / SDDM configs..."
    local SKEL="${ROOTFS}/etc/skel"
    local HOME_DIR="${ROOTFS}/home/${USERNAME}"

    # ── Hyprland ──
    mkdir -p "${SKEL}/.config/hypr"
    cp "${SCRIPT_DIR}/configs/hyprland.conf" "${SKEL}/.config/hypr/hyprland.conf"

    # ── Waybar ──
    mkdir -p "${SKEL}/.config/waybar"
    cp "${SCRIPT_DIR}/configs/waybar-config.jsonc" "${SKEL}/.config/waybar/config.jsonc"
    cp "${SCRIPT_DIR}/configs/waybar-style.css" "${SKEL}/.config/waybar/style.css"

    # ── Wofi ──
    mkdir -p "${SKEL}/.config/wofi"
    cp "${SCRIPT_DIR}/configs/wofi-config" "${SKEL}/.config/wofi/config"
    cp "${SCRIPT_DIR}/configs/wofi-style.css" "${SKEL}/.config/wofi/style.css"

    # ── Foot ──
    mkdir -p "${SKEL}/.config/foot"
    cp "${SCRIPT_DIR}/configs/foot.ini" "${SKEL}/.config/foot/foot.ini"

    # ── Mako ──
    mkdir -p "${SKEL}/.config/mako"
    cp "${SCRIPT_DIR}/configs/mako-config" "${SKEL}/.config/mako/config"

    # ── GTK ──
    mkdir -p "${SKEL}/.config/gtk-3.0"
    cat > "${SKEL}/.config/gtk-3.0/settings.ini" << 'EOF'
[Settings]
gtk-theme-name=Adwaita-dark
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Cantarell 11
gtk-cursor-theme-name=Adwaita
gtk-application-prefer-dark-theme=true
EOF

    # Copy skel to user home
    cp -rT "${SKEL}" "${HOME_DIR}"
    arch-chroot "${ROOTFS}" chown -R "${USERNAME}:${USERNAME}" "/home/${USERNAME}"

    # ── SDDM ──
    mkdir -p "${ROOTFS}/etc/sddm.conf.d"
    cat > "${ROOTFS}/etc/sddm.conf.d/default.conf" << 'EOF'
[General]
InputMethod=

[Theme]
Current=breeze
CursorTheme=Adwaita

[Users]
DefaultPath=/usr/local/sbin:/usr/local/bin:/usr/bin
MinimumUid=1000
EOF
}

# ── Convert to VMDK ─────────────────────────────────────────────────────────
convert_vmdk() {
    echo "[*] Converting to VMDK for VMware Fusion..."
    if command -v qemu-img &>/dev/null; then
        qemu-img convert -f raw -O vmdk "${IMG_FILE}" "${VMDK_FILE}"
        echo "    VMDK: ${VMDK_FILE}"
    else
        echo "    qemu-img not found — install qemu-img to convert. Raw image: ${IMG_FILE}"
    fi
}

# ── Main ─────────────────────────────────────────────────────────────────────
main() {
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║  Arch Linux ARM aarch64 — Hyprland (Omarchy-style) Build   ║"
    echo "║  Target: Apple Silicon VMware Fusion                       ║"
    echo "╚══════════════════════════════════════════════════════════════╝"

    preflight
    mkdir -p "${WORK}" "${SCRIPT_DIR}/configs"

    # Generate config files if they don't exist
    if [ ! -f "${SCRIPT_DIR}/configs/hyprland.conf" ]; then
        echo "[*] Config files not found. Run generate-configs.sh first."
        echo "    Attempting to generate now..."
        bash "${SCRIPT_DIR}/generate-configs.sh"
    fi

    create_image
    write_pacman_conf
    bootstrap
    configure_system
    install_configs

    echo "[*] Unmounting..."
    umount -R "${ROOTFS}"
    losetup -d "${LOOP_DEV}"
    LOOP_DEV=""

    convert_vmdk

    echo ""
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║  BUILD COMPLETE                                            ║"
    echo "╠══════════════════════════════════════════════════════════════╣"
    echo "║  Raw image : ${IMG_FILE}"
    echo "║  VMDK      : ${VMDK_FILE}"
    echo "║                                                            ║"
    echo "║  Login credentials:                                        ║"
    echo "║    User: ${USERNAME} / ${PASSWORD}                         ║"
    echo "║    Root: root / ${ROOTPASS}                                ║"
    echo "║                                                            ║"
    echo "║  VMware Fusion setup:                                      ║"
    echo "║  1. Create new VM → 'Other Linux 6.x kernel ARM'          ║"
    echo "║  2. Use existing disk → select the .vmdk                   ║"
    echo "║  3. Set ≥4GB RAM, ≥2 CPUs                                 ║"
    echo "║  4. Boot → SDDM login → Hyprland session                  ║"
    echo "║                                                            ║"
    echo "║  mainMod = ALT (not SUPER)                                 ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
}

main "$@"
