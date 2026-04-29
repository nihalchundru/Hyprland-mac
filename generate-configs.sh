#!/usr/bin/env bash
###############################################################################
# generate-configs.sh — Creates all desktop config files (Omarchy-style)
###############################################################################
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF="${SCRIPT_DIR}/configs"
mkdir -p "${CONF}"

# ═══════════════════════════════════════════════════════════════════════════════
# Hyprland — mainMod = ALT, Omarchy/Catppuccin Mocha aesthetics
# ═══════════════════════════════════════════════════════════════════════════════
cat > "${CONF}/hyprland.conf" << 'HYPR'
# ── Monitor ──────────────────────────────────────────────────────────────────
monitor = , preferred, auto, 1

# ── Environment (VMware Fusion compatibility) ────────────────────────────────
env = WLR_NO_HARDWARE_CURSORS,1
env = WLR_RENDERER_ALLOW_SOFTWARE,1
env = XCURSOR_SIZE,24
env = QT_QPA_PLATFORM,wayland
env = QT_QPA_PLATFORMTHEME,qt5ct
env = MOZ_ENABLE_WAYLAND,1
env = XDG_CURRENT_DESKTOP,Hyprland
env = XDG_SESSION_TYPE,wayland
env = XDG_SESSION_DESKTOP,Hyprland

# ── Autostart ────────────────────────────────────────────────────────────────
exec-once = waybar
exec-once = mako
exec-once = swaybg -i /usr/share/backgrounds/wallpaper.png -m fill
exec-once = /usr/lib/polkit-kde-authentication-agent-1
exec-once = dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP

# ── Input ────────────────────────────────────────────────────────────────────
input {
    kb_layout = us
    follow_mouse = 1
    sensitivity = 0
    touchpad {
        natural_scroll = true
        tap-to-click = true
    }
}

# ── General ──────────────────────────────────────────────────────────────────
general {
    gaps_in = 5
    gaps_out = 12
    border_size = 2
    col.active_border = rgba(cba6f7ff) rgba(89b4faff) 45deg
    col.inactive_border = rgba(45475aaa)
    layout = dwindle
    allow_tearing = false
}

# ── Decoration ───────────────────────────────────────────────────────────────
decoration {
    rounding = 12

    blur {
        enabled = true
        size = 8
        passes = 3
        noise = 0.02
        contrast = 0.9
        brightness = 0.8
        vibrancy = 0.17
        vibrancy_darkness = 0.0
        new_optimizations = true
    }

    drop_shadow = true
    shadow_range = 20
    shadow_render_power = 3
    col.shadow = rgba(1a1a2eee)
    col.shadow_inactive = rgba(1a1a2e77)

    dim_inactive = true
    dim_strength = 0.1
}

# ── Animations (Omarchy-style smooth) ───────────────────────────────────────
animations {
    enabled = true
    bezier = overshot, 0.13, 0.99, 0.29, 1.1
    bezier = smoothOut, 0.36, 0, 0.66, -0.56
    bezier = smoothIn, 0.25, 1, 0.5, 1
    bezier = wind, 0.05, 0.9, 0.1, 1.05

    animation = windows, 1, 5, overshot, slide
    animation = windowsOut, 1, 4, smoothOut, slide
    animation = windowsMove, 1, 4, smoothIn, slide
    animation = border, 1, 10, default
    animation = borderangle, 1, 30, smoothIn, loop
    animation = fade, 1, 10, smoothIn
    animation = fadeDim, 1, 10, smoothIn
    animation = workspaces, 1, 5, wind, slide
}

# ── Layout ───────────────────────────────────────────────────────────────────
dwindle {
    pseudotile = true
    preserve_split = true
    force_split = 2
}

master {
    new_status = master
}

misc {
    force_default_wallpaper = 0
    disable_hyprland_logo = true
    disable_splash_rendering = true
    animate_manual_resizes = true
    animate_mouse_windowdragging = true
}

# ── Window Rules ─────────────────────────────────────────────────────────────
windowrulev2 = opacity 0.92 override 0.88 override, class:^(foot)$
windowrulev2 = opacity 0.92 override 0.88 override, class:^(thunar)$
windowrulev2 = float, class:^(pavucontrol)$
windowrulev2 = float, title:^(Picture-in-Picture)$
windowrulev2 = pin, title:^(Picture-in-Picture)$

# ── Keybindings ──────────────────────────────────────────────────────────────
$mainMod = ALT

bind = $mainMod, Return, exec, foot
bind = $mainMod, Q, killactive,
bind = $mainMod SHIFT, M, exit,
bind = $mainMod, E, exec, thunar
bind = $mainMod, V, togglefloating,
bind = $mainMod, D, exec, wofi --show drun -I -a
bind = $mainMod, P, pseudo,
bind = $mainMod, J, togglesplit,
bind = $mainMod, F, fullscreen, 0
bind = $mainMod SHIFT, F, fullscreen, 1

# Move focus
bind = $mainMod, left, movefocus, l
bind = $mainMod, right, movefocus, r
bind = $mainMod, up, movefocus, u
bind = $mainMod, down, movefocus, d
bind = $mainMod, h, movefocus, l
bind = $mainMod, l, movefocus, r
bind = $mainMod, k, movefocus, u
bind = $mainMod, j, movefocus, d

# Move windows
bind = $mainMod SHIFT, left, movewindow, l
bind = $mainMod SHIFT, right, movewindow, r
bind = $mainMod SHIFT, up, movewindow, u
bind = $mainMod SHIFT, down, movewindow, d
bind = $mainMod SHIFT, h, movewindow, l
bind = $mainMod SHIFT, l, movewindow, r
bind = $mainMod SHIFT, k, movewindow, u
bind = $mainMod SHIFT, j, movewindow, d

# Resize
binde = $mainMod CTRL, right, resizeactive, 30 0
binde = $mainMod CTRL, left, resizeactive, -30 0
binde = $mainMod CTRL, up, resizeactive, 0 -30
binde = $mainMod CTRL, down, resizeactive, 0 30

# Workspaces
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

# Move to workspace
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

# Scroll through workspaces
bind = $mainMod, mouse_down, workspace, e+1
bind = $mainMod, mouse_up, workspace, e-1

# Mouse bindings
bindm = $mainMod, mouse:272, movewindow
bindm = $mainMod, mouse:273, resizewindow

# Screenshot
bind = $mainMod SHIFT, S, exec, grim -g "$(slurp -d)" - | wl-copy
bind = , Print, exec, grim - | wl-copy

# Audio
binde = , XF86AudioRaiseVolume, exec, pamixer -i 5
binde = , XF86AudioLowerVolume, exec, pamixer -d 5
bind  = , XF86AudioMute, exec, pamixer -t
bind  = , XF86AudioPlay, exec, playerctl play-pause
bind  = , XF86AudioNext, exec, playerctl next
bind  = , XF86AudioPrev, exec, playerctl previous

# Brightness
binde = , XF86MonBrightnessUp, exec, brightnessctl set +5%
binde = , XF86MonBrightnessDown, exec, brightnessctl set 5%-
HYPR

# ═══════════════════════════════════════════════════════════════════════════════
# Waybar config — Omarchy-style floating bar
# ═══════════════════════════════════════════════════════════════════════════════
cat > "${CONF}/waybar-config.jsonc" << 'WBAR'
{
    "layer": "top",
    "position": "top",
    "height": 40,
    "margin-top": 8,
    "margin-left": 12,
    "margin-right": 12,
    "spacing": 0,
    "reload_style_on_change": true,

    "modules-left": ["hyprland/workspaces", "hyprland/window"],
    "modules-center": ["clock"],
    "modules-right": ["tray", "pulseaudio", "network", "cpu", "memory", "custom/power"],

    "hyprland/workspaces": {
        "format": "{icon}",
        "format-icons": {
            "1": "一",
            "2": "二",
            "3": "三",
            "4": "四",
            "5": "五",
            "6": "六",
            "7": "七",
            "8": "八",
            "9": "九",
            "10": "十",
            "urgent": "",
            "default": ""
        },
        "on-click": "activate",
        "sort-by-number": true
    },

    "hyprland/window": {
        "format": "{}",
        "max-length": 40,
        "separate-outputs": true
    },

    "clock": {
        "format": "  {:%H:%M}",
        "format-alt": "  {:%A, %B %d, %Y  %H:%M:%S}",
        "tooltip-format": "<tt>{calendar}</tt>",
        "interval": 1
    },

    "cpu": {
        "format": "  {usage}%",
        "interval": 2,
        "tooltip": true
    },

    "memory": {
        "format": "  {}%",
        "interval": 2,
        "tooltip": true
    },

    "pulseaudio": {
        "format": "{icon}  {volume}%",
        "format-muted": "  muted",
        "format-icons": {
            "default": ["", "", ""]
        },
        "on-click": "pamixer -t",
        "on-scroll-up": "pamixer -i 2",
        "on-scroll-down": "pamixer -d 2"
    },

    "network": {
        "format-wifi": "  {signalStrength}%",
        "format-ethernet": "  {ipaddr}",
        "format-disconnected": "  off",
        "tooltip-format": "{ifname}: {ipaddr}/{cidr}\n{essid}",
        "on-click": "foot -e nmtui"
    },

    "tray": {
        "icon-size": 16,
        "spacing": 8
    },

    "custom/power": {
        "format": " ⏻ ",
        "on-click": "wofi --show dmenu -p 'Power' <<< $'Shutdown\\nReboot\\nLogout' | xargs -I{} sh -c 'case {} in Shutdown) systemctl poweroff;; Reboot) systemctl reboot;; Logout) hyprctl dispatch exit;; esac'",
        "tooltip": false
    }
}
WBAR

# ═══════════════════════════════════════════════════════════════════════════════
# Waybar CSS — Omarchy/Catppuccin Mocha dark glassmorphism
# ═══════════════════════════════════════════════════════════════════════════════
cat > "${CONF}/waybar-style.css" << 'WCSS'
/* ── Catppuccin Mocha palette ── */
@define-color base   #1e1e2e;
@define-color mantle #181825;
@define-color crust  #11111b;
@define-color text   #cdd6f4;
@define-color subtext0 #a6adc8;
@define-color surface0 #313244;
@define-color surface1 #45475a;
@define-color overlay0 #6c7086;
@define-color mauve  #cba6f7;
@define-color blue   #89b4fa;
@define-color sapphire #74c7ec;
@define-color teal   #94e2d5;
@define-color green  #a6e3a1;
@define-color yellow #f9e2af;
@define-color peach  #fab387;
@define-color red    #f38ba8;
@define-color pink   #f5c2e7;
@define-color lavender #b4befe;

* {
    font-family: "JetBrainsMono Nerd Font", "Font Awesome 6 Free", sans-serif;
    font-size: 13px;
    font-weight: 600;
    min-height: 0;
    border: none;
    border-radius: 0;
}

window#waybar {
    background: alpha(@base, 0.75);
    border-radius: 14px;
    border: 1px solid alpha(@surface1, 0.5);
    box-shadow: 0 4px 20px alpha(@crust, 0.5);
}

tooltip {
    background: @mantle;
    border: 1px solid @surface1;
    border-radius: 10px;
    color: @text;
}

/* ── Modules ── */
#workspaces button {
    color: @overlay0;
    padding: 2px 8px;
    margin: 4px 2px;
    border-radius: 10px;
    transition: all 0.3s ease;
    background: transparent;
}
#workspaces button.active {
    color: @base;
    background: linear-gradient(135deg, @mauve, @blue);
    border-radius: 10px;
    box-shadow: 0 0 12px alpha(@mauve, 0.4);
}
#workspaces button:hover {
    color: @text;
    background: alpha(@surface0, 0.6);
    border-radius: 10px;
}

#window {
    color: @subtext0;
    padding: 0 12px;
    margin: 4px 0;
    font-style: italic;
}

#clock {
    color: @lavender;
    padding: 0 16px;
    margin: 4px 2px;
    background: alpha(@surface0, 0.4);
    border-radius: 10px;
    font-weight: 700;
}

#cpu {
    color: @teal;
    padding: 0 10px;
    margin: 4px 2px;
    background: alpha(@surface0, 0.3);
    border-radius: 10px;
}

#memory {
    color: @peach;
    padding: 0 10px;
    margin: 4px 2px;
    background: alpha(@surface0, 0.3);
    border-radius: 10px;
}

#pulseaudio {
    color: @mauve;
    padding: 0 10px;
    margin: 4px 2px;
    background: alpha(@surface0, 0.3);
    border-radius: 10px;
}
#pulseaudio.muted {
    color: @overlay0;
}

#network {
    color: @blue;
    padding: 0 10px;
    margin: 4px 2px;
    background: alpha(@surface0, 0.3);
    border-radius: 10px;
}
#network.disconnected {
    color: @red;
}

#tray {
    padding: 0 8px;
    margin: 4px 2px;
}

#custom-power {
    color: @red;
    padding: 0 10px;
    margin: 4px 6px 4px 2px;
    background: alpha(@surface0, 0.3);
    border-radius: 10px;
    font-size: 15px;
}
#custom-power:hover {
    background: alpha(@red, 0.2);
}
WCSS

# ═══════════════════════════════════════════════════════════════════════════════
# Wofi — launcher config + Catppuccin theme
# ═══════════════════════════════════════════════════════════════════════════════
cat > "${CONF}/wofi-config" << 'WOFI'
show=drun
width=500
height=400
always_parse_args=true
show_all=true
print_command=true
layer=overlay
insensitive=true
prompt=Search...
allow_images=true
image_size=28
columns=1
WOFI

cat > "${CONF}/wofi-style.css" << 'WOFICSS'
window {
    background-color: rgba(30, 30, 46, 0.88);
    border: 2px solid rgba(203, 166, 247, 0.4);
    border-radius: 16px;
    font-family: "JetBrainsMono Nerd Font", sans-serif;
    font-size: 14px;
    box-shadow: 0 8px 32px rgba(17, 17, 27, 0.6);
}

#input {
    background-color: rgba(49, 50, 68, 0.6);
    color: #cdd6f4;
    border: 1px solid rgba(69, 71, 90, 0.6);
    border-radius: 12px;
    padding: 10px 16px;
    margin: 12px;
    font-size: 14px;
}

#inner-box {
    margin: 0 8px 8px 8px;
}

#outer-box {
    margin: 0;
    padding: 0;
}

#text {
    color: #cdd6f4;
    margin: 0 8px;
}

#entry {
    padding: 8px 12px;
    margin: 2px 4px;
    border-radius: 10px;
    transition: all 0.2s ease;
}

#entry:selected {
    background: linear-gradient(135deg, rgba(203, 166, 247, 0.25), rgba(137, 180, 250, 0.25));
    border-left: 3px solid #cba6f7;
    border-radius: 10px;
}

#img {
    margin-right: 8px;
}
WOFICSS

# ═══════════════════════════════════════════════════════════════════════════════
# Foot terminal — Catppuccin Mocha
# ═══════════════════════════════════════════════════════════════════════════════
cat > "${CONF}/foot.ini" << 'FOOT'
[main]
font=JetBrainsMono Nerd Font:size=11
pad=12x12
dpi-aware=no

[bell]
urgent=no
notify=no

[scrollback]
lines=10000

[cursor]
style=beam
blink=yes

[colors]
alpha=0.88
foreground=cdd6f4
background=1e1e2e

## Normal colors
regular0=45475a
regular1=f38ba8
regular2=a6e3a1
regular3=f9e2af
regular4=89b4fa
regular5=f5c2e7
regular6=94e2d5
regular7=bac2de

## Bright colors
bright0=585b70
bright1=f38ba8
bright2=a6e3a1
bright3=f9e2af
bright4=89b4fa
bright5=f5c2e7
bright6=94e2d5
bright7=a6adc8
FOOT

# ═══════════════════════════════════════════════════════════════════════════════
# Mako notification daemon — dark theme
# ═══════════════════════════════════════════════════════════════════════════════
cat > "${CONF}/mako-config" << 'MAKO'
font=JetBrainsMono Nerd Font 10
background-color=#1e1e2eee
text-color=#cdd6f4
border-color=#cba6f7
border-size=2
border-radius=12
padding=14
margin=12
width=320
height=120
max-visible=3
default-timeout=5000
layer=overlay
anchor=top-right

[urgency=high]
border-color=#f38ba8
default-timeout=10000

[urgency=low]
border-color=#89b4fa
default-timeout=3000
MAKO

echo "[✓] All config files generated in ${CONF}/"
ls -la "${CONF}/"
