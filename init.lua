-- ~/.hammerspoon/init.lua
-- Window layout automation for two monitors
-- Hotkey: Cmd+Opt+Ctrl+L to launch & arrange apps

-- -------------------------
-- CONFIG: Layout definition
-- -------------------------
-- Tip: Replace `screen = 2` with your actual monitor index or name.
-- Run this in Hammerspoon Console to find names:
--   for i,s in ipairs(hs.screen.allScreens()) do print(i, s:name(), s:frame()) end

local layout = {
  -- Secondary monitor (vertical rotated)

  -- Row 1 (top) → iTerm + ChatGPT
  { name = "iTerm",   screen = 2, unit = {x=0.0,  y=0.0,  w=0.33, h=0.33} }, -- top left third
  { name = "ChatGPT", screen = 2, unit = {x=0.33, y=0.0,  w=0.67, h=0.33} }, -- top right two-thirds

  -- Row 2 (middle) → Chrome full width
  { name = "Google Chrome", screen = 2, unit = {x=0.0, y=0.33, w=1.0,  h=0.34} },

  -- Row 3 (bottom) → Postman full width
  { name = "Postman", screen = 2, unit = {x=0.0, y=0.67, w=1.0,  h=0.33} },

  -- Primary monitor
  { name = "Cursor",  screen = 1, unit = {x=0.0, y=0.0,  w=1.0,  h=1.0} },
}

-- Hotkeys
local hotkey_mods = {"cmd", "alt", "ctrl"}
local hotkey_apply = "L"
local hotkey_reload = "R"

-- -------------------------
-- Helpers
-- -------------------------

-- Get screen by index or name
local function getScreen(identifier)
  if not identifier then return hs.screen.primaryScreen() end
  if type(identifier) == "number" then
    return hs.screen.allScreens()[identifier]
  end
  if type(identifier) == "string" then
    for _, s in ipairs(hs.screen.allScreens()) do
      if s:name() == identifier then return s end
    end
  end
  return hs.screen.primaryScreen()
end

-- Wait for app’s main window to exist, then run callback
local function waitForMainWindow(appName, timeoutSeconds, callback)
  timeoutSeconds = timeoutSeconds or 8
  local attempts, interval = 0, 0.2

  local function check()
    attempts = attempts + 1
    local app = hs.appfinder.appFromName(appName)
    if app then
      local win = app:mainWindow() or (app:allWindows()[1])
      if win then callback(win); return end
    end
    if attempts * interval >= timeoutSeconds then
      hs.printf("[layout] timeout: no window for %s", appName)
      return
    end
    hs.timer.doAfter(interval, check)
  end

  check()
end

-- Move window to target screen + unit rect
local function moveAppWindow(appName, screenIdentifier, unitRect)
  waitForMainWindow(appName, 10, function(win)
    if not win then return end
    local screen = getScreen(screenIdentifier)
    if screen then win:moveToScreen(screen) end
    if unitRect then
      local ur = hs.geometry.unitrect(unitRect.x, unitRect.y, unitRect.w, unitRect.h)
      win:moveToUnit(ur)
    else
      win:maximize()
    end
  end)
end

-- -------------------------
-- Apply layout
-- -------------------------
local function applyLayout()
  hs.printf("[layout] launching %d apps...", #layout)

  -- Step 1: Launch/focus all apps
  for _, item in ipairs(layout) do
    hs.application.launchOrFocus(item.name)
  end

  -- Step 2: After short delay, arrange windows
  hs.timer.doAfter(1.0, function()
    for _, item in ipairs(layout) do
      moveAppWindow(item.name, item.screen, item.unit)
    end
  end)
end

-- Move cursor to center of newly focused window, only if cursor is outside
local wf = hs.window.filter.new():setDefaultFilter{}
wf:subscribe(hs.window.filter.windowFocused, function(win, appName)
    if not win then return end

    local f = win:frame()
    local mouse = hs.mouse.getAbsolutePosition()

    -- Check if mouse is already inside the window
    if mouse.x >= f.x and mouse.x <= f.x + f.w and
       mouse.y >= f.y and mouse.y <= f.y + f.h then
        return -- cursor already inside window, do nothing
    end

    -- Move cursor to center
    local center = hs.geometry.point(f.x + f.w/2, f.y + f.h/2)
    hs.mouse.setAbsolutePosition(center)
end)

-- -------------------------
-- Hotkeys
-- -------------------------
hs.hotkey.bind(hotkey_mods, hotkey_apply, applyLayout)
hs.hotkey.bind(hotkey_mods, hotkey_reload, hs.reload)

hs.alert.show("Hammerspoon config loaded ✅")
