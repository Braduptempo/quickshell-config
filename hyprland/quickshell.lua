-- Quickshell rules for Hyprland (Lua config).
-- Loaded from ~/.config/hypr/hyprland.lua with:
--   pcall(dofile, os.getenv("HOME") .. "/.config/quickshell/hyprland/quickshell.lua")
--
-- Every Quickshell layer uses a namespace starting with "quickshell"
-- (bar, panels, OSD). Hyprland blurs what is behind them, which turns the
-- translucent panels into glass. Quickshell animates its panels itself, so
-- Hyprland's layer animation is turned off for them to avoid double motion.

hl.layer_rule({
    name  = "quickshell-glass",
    -- Rules match the whole name, so ".*": "^quickshell" alone matched nothing
    match = { namespace = "quickshell.*" },

    blur         = true,
    -- Only blur behind pixels that are at least 20% opaque, so the rounded
    -- corners and shadows don't get a blurred box around them
    ignore_alpha = 0.2,
    no_anim      = true,
})

-- Spotify as glass, like the shell: slightly see-through so Hyprland's blur
-- shows behind it. Spotify can't make only its background transparent, so
-- the whole window gets the opacity; the Glass theme (apps/spicetify) keeps
-- its panes solid so text stays readable. Settings → Theme → Panels sets
-- how see-through, Blur off makes it solid (services/Appearance.qml).
hl.window_rule({
    name    = "spotify-glass",
    match   = { class = "^([Ss]potify)$" },
    opacity = "0.75 0.75",
})

-- Shell keybinds. They call Quickshell over IPC, so they work as long as
-- the shell runs (`qs ipc show` lists every target).
hl.bind("SUPER + A", hl.dsp.exec_cmd("qs ipc call quicksettings toggle"))
hl.bind("SUPER + N", hl.dsp.exec_cmd("qs ipc call notifications toggle"))
hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd("qs ipc call notifications dnd"))
-- Lock screen. If the shell ever crashes while locked, Hyprland keeps the
-- screen locked and shows an error. To recover: switch to a TTY
-- (Ctrl + Alt + F3), log in and run
--   HYPRLAND_INSTANCE_SIGNATURE=$(ls /run/user/$UID/hypr | head -1) \
--     hyprctl dispatch 'hl.dsp.exec_cmd("qs -d; sleep 2; qs ipc call lock lock")'
-- then go back with Ctrl + Alt + F1 (or F2) and unlock as usual.
-- allow_session_lock_restore lets that new lock take over.
hl.config({ misc = { allow_session_lock_restore = true } })
hl.bind("SUPER + L", hl.dsp.exec_cmd("qs ipc call lock lock"))
-- Power menu: lock, suspend, log out, restart, shut down
hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs ipc call power toggle"))
-- Screenshots and recording. Print: the toolbar; Shift + Print: an area
-- straight away; Ctrl + Print: the whole screen.
hl.bind("Print", hl.dsp.exec_cmd("qs ipc call capture toggle"))
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("qs ipc call capture shot region"))
hl.bind("CTRL + Print", hl.dsp.exec_cmd("qs ipc call capture shot screen"))
-- For keyboards without Print (75% and smaller): Super + Shift + R opens the
-- toolbar, Super + Ctrl + R stops a recording
hl.bind("SUPER + SHIFT + R", hl.dsp.exec_cmd("qs ipc call capture toggle"))
hl.bind("SUPER + CTRL + R", hl.dsp.exec_cmd("qs ipc call capture stop"))
-- Replay buffer (start it in the capture toolbar's Replay mode): Alt + F10
-- saves the last 30 s – 5 min, like ShadowPlay
hl.bind("ALT + F10", hl.dsp.exec_cmd("qs ipc call capture replaySave"))
-- Super + P (an area) and Super + Shift + P (a window) take the shell's
-- screenshots too, so their notification has Edit. They replace hyprshot from
-- modules/keybinds.lua (loaded before this file); remove these four lines to
-- get it back.
hl.unbind("SUPER + P")
hl.unbind("SUPER + SHIFT + P")
hl.bind("SUPER + P", hl.dsp.exec_cmd("qs ipc call capture shot region"))
hl.bind("SUPER + SHIFT + P", hl.dsp.exec_cmd("qs ipc call capture shot window"))
-- Window switcher: hold Alt, press Tab to step, let go of Alt to switch.
-- The release binds don't swallow Alt, so apps still see it.
hl.bind("ALT + Tab", hl.dsp.exec_cmd("qs ipc call windows next"))
hl.bind("ALT + SHIFT + Tab", hl.dsp.exec_cmd("qs ipc call windows previous"))
hl.bind("ALT + Alt_L", hl.dsp.exec_cmd("qs ipc call windows commit"), { release = true, non_consuming = true })
hl.bind("ALT + Alt_R", hl.dsp.exec_cmd("qs ipc call windows commit"), { release = true, non_consuming = true })
-- Workspace overview
hl.bind("SUPER + Tab", hl.dsp.exec_cmd("qs ipc call windows overview"))
-- Screens: focus the left or right one, take the window along with Shift,
-- or step through them all
hl.bind("SUPER + ALT + left", hl.dsp.focus({ monitor = "l" }))
hl.bind("SUPER + ALT + right", hl.dsp.focus({ monitor = "r" }))
hl.bind("SUPER + ALT + SHIFT + left", hl.dsp.window.move({ monitor = "l" }))
hl.bind("SUPER + ALT + SHIFT + right", hl.dsp.window.move({ monitor = "r" }))
hl.bind("SUPER + ALT + Tab", hl.dsp.focus({ monitor = "+1" }))
-- The same with vim keys
hl.bind("SUPER + ALT + H", hl.dsp.focus({ monitor = "l" }))
hl.bind("SUPER + ALT + L", hl.dsp.focus({ monitor = "r" }))
hl.bind("SUPER + ALT + SHIFT + H", hl.dsp.window.move({ monitor = "l" }))
hl.bind("SUPER + ALT + SHIFT + L", hl.dsp.window.move({ monitor = "r" }))

-- Workspaces per screen: Super + 1…0 goes to workspace 1…10 of the screen
-- you're on (the shell works out which; the left screen has 1–10, the next
-- 11–20…), Super + Shift + 1…0 moves the window there. They replace the
-- binds from modules/keybinds.lua; Settings → Bar & panels turns the
-- per-screen numbering off.
for i = 1, 10 do
    local key = tostring(i % 10)
    hl.unbind("SUPER + " .. key)
    hl.unbind("SUPER + SHIFT + " .. key)
    hl.bind("SUPER + " .. key, hl.dsp.exec_cmd("qs ipc call windows workspace " .. i))
    hl.bind("SUPER + SHIFT + " .. key, hl.dsp.exec_cmd("qs ipc call windows moveToWorkspace " .. i))
end
-- Settings
hl.bind("SUPER + comma", hl.dsp.exec_cmd("qs ipc call settings toggle"))
-- Theme and wallpaper pickers
hl.bind("SUPER + T", hl.dsp.exec_cmd("qs ipc call pickers theme"))
hl.bind("SUPER + W", hl.dsp.exec_cmd("qs ipc call pickers wallpaper"))
-- Clipboard history (Super + V stays "float window" from modules/keybinds.lua)
hl.bind("SUPER + SHIFT + V", hl.dsp.exec_cmd("qs ipc call clipboard toggle"))

-- On-screen pop-ups. Volume and microphone are picked up automatically.
-- Brightness keys: tell the shell to re-read the level after brightnessctl.
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("sleep 0.05; qs ipc call osd brightness"), { locked = true, repeating = true, non_consuming = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("sleep 0.05; qs ipc call osd brightness"), { locked = true, repeating = true, non_consuming = true })
-- Caps Lock has no event; this bind doesn't swallow the key
hl.bind("Caps_Lock", hl.dsp.exec_cmd("qs ipc call osd caps"), { non_consuming = true })

-- Launcher: takes Super + Space over from the menu in modules/keybinds.lua
-- (this file is loaded after it). Remove these two lines to get rofi back.
hl.unbind("SUPER + space")
hl.bind("SUPER + space", hl.dsp.exec_cmd("qs ipc call launcher toggle"))
-- Main menu: tools, settings and power (also the button at the left of the bar)
hl.bind("SUPER + X", hl.dsp.exec_cmd("qs ipc call mainmenu toggle"))

-- Monitor settings made in Settings → Displays (per machine, not in git).
-- Loaded last, so they win over modules/monitors.lua; delete the file to
-- go back to your own.
pcall(dofile, os.getenv("HOME") .. "/.config/quickshell/hyprland/monitors.lua")

-- Keyboard and mouse settings made in Settings → Keyboard & mouse (per
-- machine, not in git). Loaded last; delete the file to use your own.
pcall(dofile, os.getenv("HOME") .. "/.config/quickshell/hyprland/input.lua")
