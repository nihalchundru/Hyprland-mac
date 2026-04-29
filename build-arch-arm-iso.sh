#!/usr/bin/env bash
###############################################################################
# build-arch-arm-iso.sh
# Fully automated: builds a custom aarch64 ALARM ISO with Hyprland desktop.
# Run as root inside an aarch64 Arch Linux ARM VM.
# Usage:  sudo bash build-arch-arm-iso.sh
###############################################################################
set -euo pipefail
trap 'echo -e "\n\e[1;31m[FATAL]\e[0m Build failed at line $LINENO"; exit 1' ERR

WORK_DIR="/tmp/archiso-build"
REPO_DIR="${WORK_DIR}/archiso-aarch64"
PROFILE="${REPO_DIR}/configs/releng"
AIROOTFS="${PROFILE}/airootfs"

info()  { echo -e "\e[1;34m[$(date +%H:%M:%S)]\e[0m $*"; }
ok()    { echo -e "\e[1;32m[✓]\e[0m $*"; }

# ── 1. Preflight ─────────────────────────────────────────────────────────────
if [ "$(id -u)" -ne 0 ]; then echo "Run as root: sudo $0"; exit 1; fi
if [ "$(uname -m)" != "aarch64" ]; then
    echo "ERROR: Must run on aarch64. Current arch: $(uname -m)"; exit 1
fi

# ── 2. Install build dependencies ───────────────────────────────────────────
info "Installing build dependencies..."
pacman -Syu --noconfirm --needed \
    arch-install-scripts dosfstools e2fsprogs squashfs-tools libisoburn \
    mtools openssl git sed gzip findutils awk pacman sudo

ok "Build dependencies installed"

# ── 3. Clone archiso-aarch64 ────────────────────────────────────────────────
info "Cloning archiso-aarch64 fork..."
rm -rf "${WORK_DIR}"
mkdir -p "${WORK_DIR}"
git clone --branch aarch64 --depth 1 \
    https://github.com/JackMyers001/archiso-aarch64.git "${REPO_DIR}"
ok "Repository cloned"

# ── 4. Clean previous builds ────────────────────────────────────────────────
rm -rf "${REPO_DIR}/work" "${REPO_DIR}/out"

# ── 5. Write custom package list ────────────────────────────────────────────
info "Writing custom package list..."
cat > "${PROFILE}/packages.aarch64" << 'PKGLIST'
# === Base system ===
base
linux-aarch64
linux-firmware
mkinitcpio
mkinitcpio-nfs-utils
arch-install-scripts
sudo
openssh
networkmanager
grub
efibootmgr
dosfstools
e2fsprogs
btrfs-progs
man-db
man-pages
nano
vim
less
tmux
zsh
git
wget
curl
unzip
diffutils
rsync
usbutils

# === Hyprland desktop ===
hyprland
xdg-desktop-portal-hyprland
xdg-desktop-portal-gtk
foot
waybar
wofi
swaybg
mako

# === Display manager ===
sddm
qt5-wayland
qt6-wayland
qt5-quickcontrols2
qt5-graphicaleffects

# === Audio ===
pipewire
pipewire-pulse
wireplumber
alsa-utils

# === File manager & browser ===
thunar
firefox

# === Utilities ===
grim
slurp
wl-clipboard
brightnessctl
pamixer
playerctl
polkit-gnome
fastfetch
btop
starship
yazi
jq
fzf
ripgrep

# === Fonts ===
ttf-jetbrains-mono-nerd
noto-fonts
noto-fonts-emoji

# === Themes ===
papirus-icon-theme

# === VMware guest ===
open-vm-tools
qemu-guest-agent

# === Networking (live ISO) ===
dhcpcd
iwd
wpa_supplicant
bind-tools
nmap
ethtool

# === Filesystem tools (live ISO) ===
gptfdisk
parted
squashfs-tools
ntfs-3g
exfatprogs
cryptsetup
lvm2
mdadm
PKGLIST
ok "Package list written ($(grep -c '^[a-z]' "${PROFILE}/packages.aarch64") packages)"

# ── 6. Create airootfs overlay structure ─────────────────────────────────────
info "Creating airootfs overlay (configs + setup script)..."
mkdir -p "${AIROOTFS}/etc/skel/.config/hypr"
mkdir -p "${AIROOTFS}/etc/skel/.config/waybar"
mkdir -p "${AIROOTFS}/etc/skel/.config/wofi"
mkdir -p "${AIROOTFS}/etc/skel/.config/foot"
mkdir -p "${AIROOTFS}/etc/skel/.config/mako"
mkdir -p "${AIROOTFS}/etc/skel/.config/gtk-3.0"
mkdir -p "${AIROOTFS}/etc/environment.d"
mkdir -p "${AIROOTFS}/etc/sddm.conf.d"
mkdir -p "${AIROOTFS}/usr/share/backgrounds"
mkdir -p "${AIROOTFS}/root/setup"

# ── 6a. Hyprland config (mainMod=ALT, VMware compat) ────────────────────────
cat > "${AIROOTFS}/etc/skel/.config/hypr/hyprland.conf" << 'HYPR'
monitor = , preferred, auto, 1
env = WLR_NO_HARDWARE_CURSORS,1
env = WLR_RENDERER_ALLOW_SOFTWARE,1
env = XCURSOR_SIZE,24
env = QT_QPA_PLATFORM,wayland
env = MOZ_ENABLE_WAYLAND,1
env = XDG_CURRENT_DESKTOP,Hyprland
env = XDG_SESSION_TYPE,wayland
exec-once = waybar
exec-once = mako
exec-once = swaybg -i /usr/share/backgrounds/wallpaper.png -m fill
exec-once = /usr/lib/polkit-gnome-authentication-agent-1
exec-once = dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP
input { kb_layout = us; follow_mouse = 1; sensitivity = 0; touchpad { natural_scroll = true; tap-to-click = true } }
general { gaps_in = 5; gaps_out = 12; border_size = 2; col.active_border = rgba(cba6f7ff) rgba(89b4faff) 45deg; col.inactive_border = rgba(45475aaa); layout = dwindle; allow_tearing = false }
decoration { rounding = 12; blur { enabled = true; size = 6; passes = 2; new_optimizations = true }; drop_shadow = true; shadow_range = 20; shadow_render_power = 3; col.shadow = rgba(11111bee); dim_inactive = true; dim_strength = 0.08 }
animations { enabled = true; bezier = overshot, 0.13, 0.99, 0.29, 1.1; bezier = smoothIn, 0.25, 1, 0.5, 1; bezier = wind, 0.05, 0.9, 0.1, 1.05; animation = windows, 1, 4, overshot, slide; animation = windowsOut, 1, 3, smoothIn, slide; animation = border, 1, 10, default; animation = borderangle, 1, 40, smoothIn, loop; animation = fade, 1, 6, smoothIn; animation = workspaces, 1, 4, wind, slide }
dwindle { pseudotile = true; preserve_split = true; force_split = 2 }
misc { disable_hyprland_logo = true; disable_splash_rendering = true; force_default_wallpaper = 0; vfr = true; animate_manual_resizes = true }
windowrulev2 = opacity 0.92 override 0.88 override, class:^(foot)$
windowrulev2 = opacity 0.92 override 0.88 override, class:^(thunar)$
windowrulev2 = float, class:^(pavucontrol)$
windowrulev2 = float, title:^(Picture-in-Picture)$
layerrule = blur, waybar
layerrule = ignorezero, waybar
$mainMod = ALT
bind = $mainMod, Return, exec, foot
bind = $mainMod, D, exec, wofi --show drun -I -a
bind = $mainMod, Q, killactive,
bind = $mainMod, B, exec, firefox
bind = $mainMod, E, exec, thunar
bind = $mainMod, V, togglefloating,
bind = $mainMod, F, fullscreen, 0
bind = $mainMod SHIFT, F, fullscreen, 1
bind = $mainMod, P, pseudo,
bind = $mainMod, S, togglesplit,
bind = $mainMod SHIFT, M, exit,
bind = $mainMod SHIFT, R, exec, hyprctl reload
bind = $mainMod, left, movefocus, l
bind = $mainMod, right, movefocus, r
bind = $mainMod, up, movefocus, u
bind = $mainMod, down, movefocus, d
bind = $mainMod, h, movefocus, l
bind = $mainMod, l, movefocus, r
bind = $mainMod, k, movefocus, u
bind = $mainMod, j, movefocus, d
bind = $mainMod SHIFT, left, movewindow, l
bind = $mainMod SHIFT, right, movewindow, r
bind = $mainMod SHIFT, up, movewindow, u
bind = $mainMod SHIFT, down, movewindow, d
binde = $mainMod CTRL, right, resizeactive, 30 0
binde = $mainMod CTRL, left, resizeactive, -30 0
binde = $mainMod CTRL, up, resizeactive, 0 -30
binde = $mainMod CTRL, down, resizeactive, 0 30
bind = $mainMod, 1, workspace, 1
bind = $mainMod, 2, workspace, 2
bind = $mainMod, 3, workspace, 3
bind = $mainMod, 4, workspace, 4
bind = $mainMod, 5, workspace, 5
bind = $mainMod, 6, workspace, 6
bind = $mainMod, 7, workspace, 7
bind = $mainMod, 8, workspace, 8
bind = $mainMod, 9, workspace, 9
bind = $mainMod, 0, workspace, 10
bind = $mainMod SHIFT, 1, movetoworkspace, 1
bind = $mainMod SHIFT, 2, movetoworkspace, 2
bind = $mainMod SHIFT, 3, movetoworkspace, 3
bind = $mainMod SHIFT, 4, movetoworkspace, 4
bind = $mainMod SHIFT, 5, movetoworkspace, 5
bind = $mainMod SHIFT, 6, movetoworkspace, 6
bind = $mainMod SHIFT, 7, movetoworkspace, 7
bind = $mainMod SHIFT, 8, movetoworkspace, 8
bind = $mainMod SHIFT, 9, movetoworkspace, 9
bind = $mainMod SHIFT, 0, movetoworkspace, 10
bind = $mainMod, mouse_down, workspace, e+1
bind = $mainMod, mouse_up, workspace, e-1
bindm = $mainMod, mouse:272, movewindow
bindm = $mainMod, mouse:273, resizewindow
bind = $mainMod SHIFT, S, exec, grim -g "$(slurp -d)" - | wl-copy
bind = , Print, exec, grim - | wl-copy
binde = , XF86AudioRaiseVolume, exec, pamixer -i 5
binde = , XF86AudioLowerVolume, exec, pamixer -d 5
bind  = , XF86AudioMute, exec, pamixer -t
bind  = , XF86AudioPlay, exec, playerctl play-pause
binde = , XF86MonBrightnessUp, exec, brightnessctl set +5%
binde = , XF86MonBrightnessDown, exec, brightnessctl set 5%-
HYPR

# ── 6b. Waybar ───────────────────────────────────────────────────────────────
cat > "${AIROOTFS}/etc/skel/.config/waybar/config.jsonc" << 'WBCFG'
{ "layer":"top","position":"top","height":36,"margin-top":6,"margin-left":10,"margin-right":10,"spacing":4,
  "modules-left":["hyprland/workspaces"],"modules-center":["clock"],"modules-right":["cpu","memory","network","pulseaudio","tray","custom/power"],
  "hyprland/workspaces":{"format":"{icon}","format-icons":{"1":"一","2":"二","3":"三","4":"四","5":"五","6":"六","7":"七","8":"八","9":"九","10":"十","default":""},"on-click":"activate","sort-by-number":true},
  "clock":{"format":"{:%H:%M}","format-alt":"{:%a %b %d · %H:%M}","interval":60},
  "cpu":{"format":"  {usage}%","interval":3},
  "memory":{"format":"  {percentage}%","interval":5},
  "pulseaudio":{"format":"{icon} {volume}%","format-muted":"  mute","format-icons":{"default":["","",""]},"on-click":"pamixer -t"},
  "network":{"format-wifi":"  {signalStrength}%","format-ethernet":"  up","format-disconnected":"  off","on-click":"foot -e nmtui"},
  "tray":{"icon-size":14,"spacing":6},
  "custom/power":{"format":"","on-click":"wofi --show dmenu -p Power <<< $'Shutdown\nReboot\nLogout' | xargs -I{} sh -c 'case {} in Shutdown) systemctl poweroff;; Reboot) systemctl reboot;; Logout) hyprctl dispatch exit;; esac'","tooltip":false} }
WBCFG

cat > "${AIROOTFS}/etc/skel/.config/waybar/style.css" << 'WBCSS'
@define-color base #1e1e2e; @define-color mantle #181825; @define-color crust #11111b; @define-color text #cdd6f4;
@define-color surface0 #313244; @define-color surface1 #45475a; @define-color overlay0 #6c7086;
@define-color mauve #cba6f7; @define-color blue #89b4fa; @define-color teal #94e2d5; @define-color peach #fab387;
@define-color red #f38ba8; @define-color lavender #b4befe;
* { font-family:"JetBrainsMono Nerd Font","Font Awesome 6 Free",sans-serif; font-size:13px; font-weight:600; min-height:0; border:none; border-radius:0 }
window#waybar { background:alpha(@base,0.75); border-radius:14px; border:1px solid alpha(@surface1,0.5) }
tooltip { background:@mantle; border:1px solid @surface1; border-radius:10px; color:@text }
#workspaces button { color:@overlay0; padding:2px 8px; margin:4px 2px; border-radius:10px; transition:all 0.3s ease; background:transparent }
#workspaces button.active { color:@base; background:linear-gradient(135deg,@mauve,@blue); border-radius:10px }
#workspaces button:hover { color:@text; background:alpha(@surface0,0.6); border-radius:10px }
#clock { color:@lavender; padding:0 16px; margin:4px 2px; background:alpha(@surface0,0.4); border-radius:10px; font-weight:700 }
#cpu { color:@teal; padding:0 10px; margin:4px 2px; background:alpha(@surface0,0.3); border-radius:10px }
#memory { color:@peach; padding:0 10px; margin:4px 2px; background:alpha(@surface0,0.3); border-radius:10px }
#pulseaudio { color:@mauve; padding:0 10px; margin:4px 2px; background:alpha(@surface0,0.3); border-radius:10px }
#network { color:@blue; padding:0 10px; margin:4px 2px; background:alpha(@surface0,0.3); border-radius:10px }
#network.disconnected { color:@red }
#tray { padding:0 8px; margin:4px 2px }
#custom-power { color:@red; padding:0 10px; margin:4px 6px 4px 2px; background:alpha(@surface0,0.3); border-radius:10px; font-size:15px }
#custom-power:hover { background:alpha(@red,0.2) }
WBCSS

# ── 6c. Wofi ─────────────────────────────────────────────────────────────────
cat > "${AIROOTFS}/etc/skel/.config/wofi/config" << 'EOF'
show=drun
width=500
height=400
insensitive=true
prompt=Search...
allow_images=true
image_size=28
columns=1
layer=overlay
EOF

cat > "${AIROOTFS}/etc/skel/.config/wofi/style.css" << 'EOF'
window { background-color:rgba(30,30,46,0.88); border:2px solid rgba(203,166,247,0.4); border-radius:16px; font-family:"JetBrainsMono Nerd Font",sans-serif; font-size:14px }
#input { background-color:rgba(49,50,68,0.6); color:#cdd6f4; border:1px solid rgba(69,71,90,0.6); border-radius:12px; padding:10px 16px; margin:12px }
#text { color:#cdd6f4; margin:0 8px }
#entry { padding:8px 12px; margin:2px 4px; border-radius:10px }
#entry:selected { background:linear-gradient(135deg,rgba(203,166,247,0.25),rgba(137,180,250,0.25)); border-left:3px solid #cba6f7; border-radius:10px }
EOF

# ── 6d. Foot ─────────────────────────────────────────────────────────────────
cat > "${AIROOTFS}/etc/skel/.config/foot/foot.ini" << 'EOF'
[main]
font=JetBrainsMono Nerd Font:size=11
pad=12x12
[scrollback]
lines=10000
[cursor]
style=beam
blink=yes
[colors]
alpha=0.88
foreground=cdd6f4
background=1e1e2e
regular0=45475a
regular1=f38ba8
regular2=a6e3a1
regular3=f9e2af
regular4=89b4fa
regular5=f5c2e7
regular6=94e2d5
regular7=bac2de
bright0=585b70
bright1=f38ba8
bright2=a6e3a1
bright3=f9e2af
bright4=89b4fa
bright5=f5c2e7
bright6=94e2d5
bright7=a6adc8
EOF

# ── 6e. Mako ─────────────────────────────────────────────────────────────────
cat > "${AIROOTFS}/etc/skel/.config/mako/config" << 'EOF'
font=JetBrainsMono Nerd Font 10
background-color=#1e1e2eee
text-color=#cdd6f4
border-color=#cba6f7
border-size=2
border-radius=12
padding=14
margin=12
default-timeout=5000
layer=overlay
anchor=top-right
[urgency=high]
border-color=#f38ba8
EOF

# ── 6f. GTK dark ─────────────────────────────────────────────────────────────
cat > "${AIROOTFS}/etc/skel/.config/gtk-3.0/settings.ini" << 'EOF'
[Settings]
gtk-theme-name=Adwaita-dark
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=Cantarell 11
gtk-application-prefer-dark-theme=true
EOF

# ── 6g. Wayland env vars ─────────────────────────────────────────────────────
cat > "${AIROOTFS}/etc/environment.d/hyprland.conf" << 'EOF'
WLR_NO_HARDWARE_CURSORS=1
WLR_RENDERER_ALLOW_SOFTWARE=1
MOZ_ENABLE_WAYLAND=1
QT_QPA_PLATFORM=wayland
XDG_SESSION_TYPE=wayland
XDG_CURRENT_DESKTOP=Hyprland
EOF

# ── 6h. SDDM config ─────────────────────────────────────────────────────────
cat > "${AIROOTFS}/etc/sddm.conf.d/default.conf" << 'EOF'
[General]
InputMethod=
[Theme]
CursorTheme=Adwaita
[Users]
MinimumUid=1000
EOF

# ── 6i. Post-install setup script (runs on first boot / by installer) ────────
cat > "${AIROOTFS}/root/setup/post-install.sh" << 'SETUP'
#!/bin/bash
set -e
echo "[*] Running Hyprland post-install setup..."

# Create user if interactive install
if [ -z "$(ls /home/)" ]; then
    useradd -m -G wheel,video,audio,input -s /usr/bin/zsh arch
    echo "arch:arch" | chpasswd
    echo "%wheel ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/wheel
fi

# Copy skel to any existing users
for home in /home/*/; do
    user="$(basename "$home")"
    cp -rn /etc/skel/.config "$home" 2>/dev/null || true
    chown -R "$user:$user" "$home"
done

# Enable services
systemctl enable NetworkManager 2>/dev/null || true
systemctl enable sddm 2>/dev/null || true
systemctl enable sshd 2>/dev/null || true
systemctl enable vmtoolsd 2>/dev/null || true

# Generate wallpaper
if command -v convert &>/dev/null; then
    convert -size 3840x2160 gradient:'#1e1e2e'-'#11111b' \
        \( -size 3840x2160 radial-gradient:'#302d41'-'#11111b' \) \
        -compose soft-light -composite /usr/share/backgrounds/wallpaper.png
fi

# Zshrc
cat > /etc/skel/.zshrc << 'ZSH'
autoload -Uz compinit && compinit
HISTSIZE=5000; SAVEHIST=5000; HISTFILE=~/.zsh_history
setopt appendhistory sharehistory
alias ls='ls --color=auto'
alias ll='ls -la'
alias fetch='fastfetch'
command -v starship &>/dev/null && eval "$(starship init zsh)"
ZSH

# Starship config
mkdir -p /etc/skel/.config
cat > /etc/skel/.config/starship.toml << 'STAR'
format = """$os$username$directory$git_branch$git_status$character"""
[os]
disabled = false
style = "fg:#cba6f7"
[directory]
style = "fg:#89b4fa"
format = "[ $path]($style) "
truncation_length = 3
[git_branch]
style = "fg:#a6e3a1"
format = "[ $branch]($style) "
[character]
success_symbol = "[❯](fg:#a6e3a1)"
error_symbol = "[❯](fg:#f38ba8)"
STAR

echo "[✓] Post-install setup complete."
SETUP
chmod +x "${AIROOTFS}/root/setup/post-install.sh"

# ── 6j. Auto-run setup on live boot via systemd ─────────────────────────────
mkdir -p "${AIROOTFS}/etc/systemd/system"
cat > "${AIROOTFS}/etc/systemd/system/hypr-setup.service" << 'SVC'
[Unit]
Description=Hyprland Desktop First-Run Setup
After=multi-user.target
ConditionPathExists=!/var/lib/hypr-setup-done

[Service]
Type=oneshot
ExecStart=/root/setup/post-install.sh
ExecStartPost=/usr/bin/touch /var/lib/hypr-setup-done
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
SVC

mkdir -p "${AIROOTFS}/etc/systemd/system/multi-user.target.wants"
ln -sf /etc/systemd/system/hypr-setup.service \
    "${AIROOTFS}/etc/systemd/system/multi-user.target.wants/hypr-setup.service"

ok "Airootfs overlay created with all configs"

# ── 7. Build the ISO ────────────────────────────────────────────────────────
info "Building ISO... (this will take 15-30 minutes)"
info "Working directory: ${REPO_DIR}/work"
info "Output directory:  ${REPO_DIR}/out"

cd "${REPO_DIR}"
./archiso/mkarchiso -v configs/releng

# ── 8. Output result ────────────────────────────────────────────────────────
ISO_PATH="$(find "${REPO_DIR}/out" -name '*.iso' -type f | head -1)"

if [ -n "$ISO_PATH" ]; then
    ISO_SIZE=$(du -h "$ISO_PATH" | cut -f1)
    echo ""
    echo "╔══════════════════════════════════════════════════════════════╗"
    echo "║  ✅ ISO BUILD COMPLETE                                     ║"
    echo "╠══════════════════════════════════════════════════════════════╣"
    echo "║                                                            ║"
    echo "║  ISO:  ${ISO_PATH}"
    echo "║  Size: ${ISO_SIZE}"
    echo "║                                                            ║"
    echo "║  Features:                                                 ║"
    echo "║  • Hyprland + Catppuccin Mocha (mainMod = ALT)            ║"
    echo "║  • foot, waybar, wofi, swaybg, mako, thunar, firefox      ║"
    echo "║  • PipeWire audio, SDDM display manager                   ║"
    echo "║  • VMware Fusion software rendering env vars              ║"
    echo "║  • open-vm-tools for guest integration                     ║"
    echo "║                                                            ║"
    echo "║  VMware Fusion:                                            ║"
    echo "║  1. Copy ISO to macOS host                                 ║"
    echo "║  2. New VM → Other Linux 6.x ARM → use this ISO           ║"
    echo "║  3. Boot → install with archinstall or manually            ║"
    echo "║  4. Run /root/setup/post-install.sh after install          ║"
    echo "╚══════════════════════════════════════════════════════════════╝"
else
    echo -e "\e[1;31m[ERROR]\e[0m No ISO found in ${REPO_DIR}/out"
    ls -la "${REPO_DIR}/out/" 2>/dev/null || echo "Output directory does not exist"
    exit 1
fi
