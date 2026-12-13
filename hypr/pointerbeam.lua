-- PointerBeam: the Hyprland half of the plugin. Loaded from a small block in
-- ~/.config/hypr/bindings.lua that `bin/pointerbeam-binds install` writes.
--
-- Double-tapping Ctrl shows the spotlight. A release bind on a lone modifier
-- fires only for a clean tap: Hyprland skips it when another key or button
-- was used while Ctrl was held, so Ctrl+C and other shortcuts don't count.
-- The binds are non-consuming, so apps still see Ctrl.
--
-- Escape closes the spotlight. Its bind is on only while the spotlight is
-- up; the plugin turns it off through o.pointerbeam_escape_off when it fades.

if not (o and o.bind and hl) then
  return
end

local TARGET = "io.github.boricua1213.pointerbeam"
local DOUBLE_TAP_SECONDS = 0.4

local last_tap = -1

-- Seconds since boot, to 1/100 s, without starting a process.
local function uptime()
  local file = io.open("/proc/uptime", "r")
  if not file then return nil end
  local seconds = file:read("*n")
  file:close()
  return seconds
end

local escape = hl.bind("Escape", function()
  o.pointerbeam_escape_off()
  hl.exec_cmd("omarchy-shell " .. TARGET .. " hide")
end, { description = "Close PointerBeam" })
escape:set_enabled(false)

function o.pointerbeam_escape_off()
  escape:set_enabled(false)
end

local function on_tap()
  local now = uptime()
  if not now then return end
  if last_tap >= 0 and now - last_tap <= DOUBLE_TAP_SECONDS then
    last_tap = -1
    local pos = hl.get_cursor_pos()
    if pos then
      -- Tapping Ctrl may have hidden the pointer (cursor:hide_on_key_press);
      -- moving it onto its own position shows it again.
      hl.dispatch(hl.dsp.cursor.move({ x = pos.x, y = pos.y }))
      escape:set_enabled(true)
      hl.exec_cmd(string.format("omarchy-shell %s show %d %d", TARGET, math.floor(pos.x), math.floor(pos.y)))
    end
  else
    last_tap = now
  end
end

for _, key in ipairs({ "CTRL + Control_L", "CTRL + Control_R" }) do
  o.bind(key, "PointerBeam (double-tap Ctrl)", on_tap, { release = true, ignore_mods = true, non_consuming = true })
end
