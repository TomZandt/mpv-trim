-- Tiny lossless trimmer for mpv: I = in, O = out, E = export (stream copy)
local utils = require 'mp.utils'
local a, b = nil, nil
local ui_on = true
local ui_timer = nil
local redraw_all = function() end
local function set_timeline(visible)
    mp.commandv("script-message-to", "uosc", "set-min-visibility", visible and "1" or "0", "timeline")
end
local function poke()
    ui_on = true
    set_timeline(true)
    redraw_all()
    if ui_timer then ui_timer:kill() end
    ui_timer = mp.add_timeout(3, function() ui_on = false; set_timeline(false); redraw_all() end)
end
local _add_key = mp.add_forced_key_binding
mp.add_forced_key_binding = function(key, name, fn, opts)
    return _add_key(key, name, function(...) poke(); return fn(...) end, opts)
end
local shuttle_label = ""
local flash_text, flash_timer = "", nil
local flash = function() end
local redraw_clock = function() end

local function fmt(t)
    local fps = mp.get_property_number("container-fps") or mp.get_property_number("estimated-vf-fps") or 60
    local nominal = math.floor(fps + 0.5)
    local total = math.floor(t * fps + 0.5)
    local ff = total % nominal
    local secs = math.floor(total / nominal)
    return string.format("%02d:%02d:%02d:%02d", math.floor(secs / 3600), math.floor(secs / 60) % 60, secs % 60, ff)
end
local function show_marks()
    local ch = {}
    if a then ch[#ch+1] = {time = a, title = "In"} end
    if b then ch[#ch+1] = {time = b, title = "Out"} end
    table.sort(ch, function(x, y) return x.time < y.time end)
    mp.set_property_native("chapter-list", ch)
end
local overlay = mp.create_osd_overlay("ass-events")
local function hexbgr(rgb)
    if not rgb or #rgb ~= 6 then rgb = "e68e0d" end
    return rgb:sub(5,6) .. rgb:sub(3,4) .. rgb:sub(1,2)
end
local accent = hexbgr(mp.get_opt("trim-accent"))
local THEME_FILE = mp.get_opt("trim-theme") or (os.getenv("HOME") .. "/.local/state/omarchy/current/theme/colors.toml")
local FN = "{\\fn" .. (mp.get_opt("trim-font") or "JetBrainsMono Nerd Font") .. "}"
local function draw()
    overlay:remove()
    if true then return end
    local parts = {}
    parts[#parts+1] = string.format("{\\c&H%s&}IN{\\c&HFFFFFF&} %s", accent, a and fmt(a) or "--")
    parts[#parts+1] = string.format("{\\c&H%s&}OUT{\\c&HFFFFFF&} %s", accent, b and fmt(b) or "--")
    if a and b and b > a then
        parts[#parts+1] = string.format("{\\c&H%s&}TRIM{\\c&HFFFFFF&} %s", accent, fmt(b - a))
    end
    overlay.data = FN .. "{\\an8\\fs26\\bord3\\shad0\\3c&H121212&\\b1}" .. table.concat(parts, "     ")
        .. "\\N{\\fs14\\b0\\c&H8A8A8D&}Tab  keys"
    overlay:update()
end
mp.register_event("file-loaded", draw)
local function status()
    show_marks()
    redraw_clock()
end

mp.add_forced_key_binding("i", "trim-in", function() a = mp.get_property_number("time-pos"); status() end)
mp.add_forced_key_binding("o", "trim-out", function() b = mp.get_property_number("time-pos"); status() end)

local function save()
    local path = mp.get_property("path")
    local dir, file = utils.split_path(path)
    local base, ext = file:match("^(.*)%.([^.]+)$")
    base = base or file; ext = ext or "mp4"
    local s = a or 0
    local e = b or mp.get_property_number("duration")
    if e <= s then flash("OUT MUST BE AFTER IN", 3) return end
    -- Never overwrite: "name - trimmed.ext", then "name - trimmed 2.ext", "... 3.ext" and so on.
    local out = dir .. base .. " - trimmed." .. ext
    local n = 2
    while utils.file_info(out) do
        out = string.format("%s%s - trimmed %d.%s", dir, base, n, ext)
        n = n + 1
    end
    local _, out_name = utils.split_path(out)
    flash("SAVING...", 120)
    mp.command_native_async({name = "subprocess", playback_only = false, args = {
        "ffmpeg", "-n", "-loglevel", "error", "-ss", tostring(s), "-to", tostring(e),
        "-i", path, "-c", "copy", "-avoid_negative_ts", "make_zero", out}},
        function(ok, res)
            if ok and res.status == 0 then
                flash("SAVED  " .. out_name, 6)
            else
                flash("SAVE FAILED", 6)
            end
            if mp.get_opt("trim-test") then mp.command("quit") end
        end)
end
mp.add_forced_key_binding("e", "trim-save", save)

local function bind(key, name, fn, opts) mp.add_forced_key_binding(key, name, fn, opts) end
-- Shuttle: L = faster forward, J = faster reverse (1x,2x,4x,8x), K/Space = stop
local level = 0 -- >0 forward, <0 reverse
local rev_timer = nil
local function stop_rev() if rev_timer then rev_timer:kill(); rev_timer = nil end end
local function apply()
    stop_rev()
    mp.set_property_number("speed", 1)
    if level == 0 then
        mp.set_property_bool("pause", true)
        shuttle_label = ""
    elseif level > 0 then
        mp.set_property_number("speed", level)
        mp.set_property_bool("pause", false)
        shuttle_label = string.format(">> %gx", level)
    else
        mp.set_property_bool("pause", true)
        local step = -level
        local running = true
        rev_timer = {kill = function() running = false end}
        local pos = mp.get_property_number("time-pos") or 0
        local last = mp.get_time()
        local flag = step >= 1 and "absolute+keyframes" or "absolute+exact"
        local function tick()
            if not running then return end
            local now = mp.get_time()
            pos = math.max(0, pos - step * math.min(now - last, 0.25))
            last = now
            mp.command_native_async({"seek", tostring(pos), flag}, function()
                if pos <= 0 then level = 0; apply(); return end
                mp.add_timeout(0.02, tick)
            end)
        end
        tick()
        shuttle_label = string.format("<< %gx", step)
    end
    redraw_clock()
end
local k_time = -10 -- when K was last tapped (mpv cannot track K held while another key is pressed)
local function faster(dir, force_slow)
    local recent_k = (mp.get_time() - k_time) < 0.8
    if force_slow or (recent_k and level == 0) or (level ~= 0 and math.abs(level) < 1) then
        if level * dir > 0 and math.abs(level) < 1 then
            level = dir * math.max(math.abs(level) / 2, 0.125)
        else
            level = dir * 0.5
        end
        apply(); return
    end
    if level * dir > 0 then level = math.min(math.abs(level) * 2, 8) * dir
    elseif level * dir < 0 then
        level = (math.abs(level) <= 1) and 0 or (level / 2)
    else level = dir end
    apply()
end
local function stop()
    if level == 0 then mp.command("cycle pause") else level = 0; apply() end
end
bind("SPACE", "trim-pause", stop)
bind("k", "trim-pause-k", function() stop(); k_time = mp.get_time() end)
bind("j", "trim-back", function() faster(-1) end)
bind("J", "trim-back-slow", function() faster(-1, true) end)
bind("l", "trim-fwd", function() faster(1) end)
bind("L", "trim-fwd-slow", function() faster(1, true) end)
local function step_frames(n)
    level = 0; apply()
    mp.set_property_bool("pause", true)
    if n == 1 then mp.command("no-osd frame-step")
    elseif n == -1 then mp.command("no-osd frame-back-step")
    else
        local fps = mp.get_property_number("container-fps") or 60
        mp.commandv("no-osd", "seek", tostring(n / fps), "relative", "exact")
    end
end
bind("LEFT", "trim-left", function() step_frames(-1) end, {repeatable = true})
bind("RIGHT", "trim-right", function() step_frames(1) end, {repeatable = true})
bind("Shift+LEFT", "trim-left10", function() step_frames(-10) end, {repeatable = true})
bind("Shift+RIGHT", "trim-right10", function() step_frames(10) end, {repeatable = true})
bind(",", "trim-fstep-back", function() step_frames(-1) end, {repeatable = true})
bind(".", "trim-fstep", function() step_frames(1) end, {repeatable = true})
bind("<", "trim-fstep-back10", function() step_frames(-10) end, {repeatable = true}) -- Shift+,
bind(">", "trim-fstep10", function() step_frames(10) end, {repeatable = true})       -- Shift+.

if mp.get_opt("trim-test") then
    mp.register_event("file-loaded", function() a = 2; b = 7; save() end)
end

-- [ = jump to In point, ] = jump to Out point
local function goto_time(t, label)
    if t == nil then flash(string.upper(label) .. " NOT SET", 2) return end
    level = 0; apply()
    mp.commandv("seek", tostring(t), "absolute", "exact")
end
bind("[", "trim-goto-in", function() goto_time(a, "In") end)
bind("]", "trim-goto-out", function() goto_time(b, "Out") end)

-- Own clock on the timeline: hh:mm:ss:ff  (current / total)
local clock = mp.create_osd_overlay("ass-events")
local function draw_clock()
    if not ui_on then clock:remove() return end
    local w, h = mp.get_osd_size()
    if not w or w == 0 then return end
    local t = mp.get_property_number("time-pos")
    local d = mp.get_property_number("duration")
    if not t or not d then return end
    clock.res_x, clock.res_y = w, h
    local scale = h / 720
    local fs = math.floor(22 * scale)
    local y = h - math.floor(h * 0.075) - math.floor(8 * scale)
    local x = math.floor(14 * scale)
    local function label(name) return string.format("{\\b1\\c&H%s&}%s{\\b0\\c&HFFFFFF&} ", accent, name) end
    local line = string.format("{\\b1\\c&H%s&}%s{\\b0\\c&HBEBEBE&}  /  %s", accent, fmt(t), fmt(d))
    line = line .. "      " .. label("IN") .. (a and fmt(a) or "--")
    line = line .. "      " .. label("OUT") .. (b and fmt(b) or "--")
    if a and b and b > a then line = line .. "      " .. label("TRIM") .. fmt(b - a) end
    local extra = shuttle_label .. (mp.get_property_bool("mute") and "   MUTED" or "") .. (flash_text ~= "" and ("   " .. flash_text) or "")
    if extra ~= "" then line = line .. string.format("      {\\b1\\c&H%s&}%s", accent, extra) end
    line = line .. string.format("      {\\b0\\fs%d\\c&H8A8A8D&}Tab  keys", math.floor(fs * 0.7))
    clock.data = FN .. string.format("{\\an1\\pos(%d,%d)\\fs%d\\bord2\\shad0\\3c&H121212&}", x, y, fs) .. line
    clock:update()
end
redraw_clock = draw_clock
mp.observe_property("time-pos", "number", draw_clock)
mp.observe_property("osd-dimensions", "native", draw_clock)

-- Dragging In/Out markers on the timeline (uosc is patched to send this)
mp.register_script_message("trim-drag", function(which, t)
    t = tonumber(t)
    if not t then return end
    if which == "In" then
        if b and t > b then t = b end
        a = t
    else
        if a and t < a then t = a end
        b = t
    end
    show_marks()
    draw()
    mp.commandv("seek", tostring(t), "absolute", "exact")
end)


-- Tab toggles a key list
local help = mp.create_osd_overlay("ass-events")
local help_on = false
local KEYS = {
    {"I or O", "Mark in point / out point"},
    {"[ or ]", "Jump to in point / out point"},
    {"E", "Export trim (no re-encode)"},
    {"Space or K", "Play / pause"},
    {"L or J", "Shuttle forward / reverse (tap for faster)"},
    {"K, then L or J", "Slow forward / reverse (tap again to halve)"},
    {"Shift+L or Shift+J", "Slow forward / reverse"},
    {"Left or Right", "Step one frame back / forward"},
    {"Shift+Left or Right", "Step 10 frames"},
    {"comma or period", "Step one frame back / forward"},
    {"Shift+comma or period", "Step 10 frames"},
    {"Drag diamonds", "Move in / out on the timeline"},
    {"M", "Mute / unmute"},
    {"Up / Down or scroll", "Volume up / down"},
    {"Tab", "Show / hide this list"},
}
local function draw_help()
    if not help_on then help:remove() return end
    local w, h = mp.get_osd_size()
    if not w or w == 0 then return end
    help.res_x, help.res_y = w, h
    local scale = h / 720
    local fs = math.floor(22 * scale)
    local keys, descs = {}, {}
    for _, k in ipairs(KEYS) do
        keys[#keys + 1] = k[1]
        descs[#descs + 1] = k[2]
    end
    local lh = fs * 1.02
    local pad = math.floor(22 * scale)
    local head = math.floor(fs * 1.6)
    local bw = math.floor(720 * scale)
    local bh = math.floor(#KEYS * lh + head + pad * 2)
    local x0, y0 = math.floor((w - bw) / 2), math.floor((h - bh) / 2) - math.floor(20 * scale)
    local split = x0 + math.floor(270 * scale) -- keys end here, descriptions start after a gap
    local box = string.format("{\\pos(0,0)\\an7\\bord0\\shad0\\1c&H121212&\\1a&H22&\\p1}m %d %d l %d %d %d %d %d %d{\\p0}",
        x0, y0, x0 + bw, y0, x0 + bw, y0 + bh, x0, y0 + bh)
    local title = string.format("{\\an8\\pos(%d,%d)\\fs%d\\bord0\\shad0\\b1\\fsp3\\c&H8A8A8D&}KEYS",
        x0 + math.floor(bw / 2), y0 + pad, math.floor(fs * 0.8))
    local ty = y0 + pad + head
    local ktxt = string.format("{\\an9\\pos(%d,%d)\\fs%d\\bord0\\shad0\\b1\\c&H%s&}%s",
        split, ty, fs, accent, table.concat(keys, "\\N"))
    local dtxt = string.format("{\\an7\\pos(%d,%d)\\fs%d\\bord0\\shad0\\b0\\c&HFFFFFF&}%s",
        split + math.floor(22 * scale), ty, fs, table.concat(descs, "\\N"))
    help.data = box .. "\n" .. FN .. title .. "\n" .. FN .. ktxt .. "\n" .. FN .. dtxt
    help:update()
end
mp.add_forced_key_binding("TAB", "trim-help", function() help_on = not help_on; draw_help() end)
mp.observe_property("osd-dimensions", "native", draw_help)


-- Follow the Omarchy theme live: re-read colors.toml when it changes
local function read_theme()
    local f = io.open(THEME_FILE, "r")
    if not f then return nil end
    local c = {}
    for line in f:lines() do
        local k, v = line:match('^%s*([%w_]+)%s*=%s*"#?(%x%x%x%x%x%x)"')
        if k then c[k] = v end
    end
    f:close()
    return c
end

local function apply_theme()
    local c = read_theme()
    if not c or not c.accent then return end
    accent = hexbgr(c.accent)
    local ok, font = pcall(function()
        local r = utils.subprocess({args = {"omarchy-font-current"}, cancellable = false})
        return r.status == 0 and r.stdout:gsub("%s+$", "") or nil
    end)
    if ok and font and font ~= "" then FN = "{\\fn" .. font .. "}" end
    local so = mp.get_property_native("options/script-opts") or {}
    so["uosc-color"] = string.format(
        "foreground=%s,foreground_text=%s,background=%s,background_text=%s,curtain=%s,success=%s,error=%s",
        c.accent, c.darker_background or "090909", c.background or "121212", c.foreground or "bebebe",
        c.darker_background or "090909", c.accent, c.red or "d35f5f")
    so["uosc-chapter_ranges"] = "openings:" .. c.accent .. "55"
    if ok and font and font ~= "" then so["uosc-font"] = font end
    mp.set_property_native("options/script-opts", so)
    draw(); redraw_clock(); draw_help()
end

local last_mtime = (utils.file_info(THEME_FILE) or {}).mtime
mp.add_periodic_timer(1, function()
    local info = utils.file_info(THEME_FILE)
    if info and info.mtime ~= last_mtime then
        last_mtime = info.mtime
        apply_theme()
    end
end)


-- M = mute / unmute
mp.add_forced_key_binding("m", "trim-mute", function() mp.command("no-osd cycle mute") end)
mp.observe_property("mute", "bool", function() redraw_clock() end)


-- Up / Down = volume (shown briefly next to the clock)
flash = function(text, secs)
    poke()
    flash_text = text
    redraw_clock()
    if flash_timer then flash_timer:kill() end
    flash_timer = mp.add_timeout(secs or 1.5, function() flash_text = ""; redraw_clock() end)
end
local function volume(delta)
    mp.command("no-osd add volume " .. delta)
    flash(string.format("VOL %d%%", math.floor(mp.get_property_number("volume", 100) + 0.5)))
end
mp.add_forced_key_binding("UP", "trim-vol-up", function() volume(5) end, {repeatable = true})
mp.add_forced_key_binding("DOWN", "trim-vol-down", function() volume(-5) end, {repeatable = true})

mp.add_forced_key_binding("WHEEL_UP", "trim-wheel-up", function() volume(5) end)
mp.add_forced_key_binding("WHEEL_DOWN", "trim-wheel-down", function() volume(-5) end)


-- Auto-hide: everything fades out 3 s after the last key press or mouse movement
redraw_all = function() draw(); draw_clock() end
mp.observe_property("mouse-pos", "native", function() poke() end)
mp.register_event("file-loaded", poke)
poke()
