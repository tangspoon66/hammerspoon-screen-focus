-- 鼠标跳转
local lastFocusedWindowByScreen = {}

local function windowIntersectsScreen(win, screen)
    local wf = win:frame()
    local sf = screen:frame()

    return wf.x < sf.x + sf.w and wf.x + wf.w > sf.x
       and wf.y < sf.y + sf.h and wf.y + wf.h > sf.y
end

local function rememberFocusedWindow(win)
    if not win or not win:isVisible() then
        return
    end

    local screen = win:screen()
    if screen then
        lastFocusedWindowByScreen[screen:id()] = win:id()
    end
end

local function focusWindow(win)
    win:focus()

    local app = win:application()
    if app then
        app:activate(true)
    end
end

local function focusFrontWindowOnScreen(screen)
    for _, win in ipairs(hs.window.orderedWindows()) do
        if win:isVisible() and windowIntersectsScreen(win, screen) then
            focusWindow(win)
            return
        end
    end
end

local function focusLastWindowOnScreen(screen)
    local winId = lastFocusedWindowByScreen[screen:id()]
    local win = winId and hs.window.get(winId)

    if win and win:isVisible() and windowIntersectsScreen(win, screen) then
        focusWindow(win)
        return
    end

    focusFrontWindowOnScreen(screen)
end

local function sortedScreens()
    local screens = hs.screen.allScreens()
    table.sort(screens, function(a, b) return a:frame().x < b:frame().x end)
    return screens
end

local function moveTo(target)
    local ok, err = pcall(function()
        rememberFocusedWindow(hs.window.focusedWindow())

        local f = target:frame()
        local cx, cy = f.x + f.w // 2, f.y + f.h // 2
        hs.mouse.setAbsolutePosition({x = cx, y = cy})
        hs.timer.doAfter(0.05, function()
            focusLastWindowOnScreen(target)
        end)
    end)
    if not ok then
        hs.alert("错误: " .. tostring(err))
    end
end

hs.window.filter.default:subscribe(hs.window.filter.windowFocused, function(win)
    rememberFocusedWindow(win)
end)

hs.hotkey.bind({"cmd"}, "[", function()
    local screens = sortedScreens()
    moveTo(screens[1])
end)

hs.hotkey.bind({"cmd"}, "]", function()
    local screens = sortedScreens()
    moveTo(screens[#screens])
end)

-- 窗口分屏
local function moveFocusedWindow(frameForScreen)
    local win = hs.window.focusedWindow()
    if win then
        local screen = win:screen()
        win:setFrame(frameForScreen(screen:frame(), win:frame()))
    end
end

hs.hotkey.bind({"ctrl", "option"}, "left", function()
    moveFocusedWindow(function(f, _)
        return {x = f.x, y = f.y, w = f.w // 2, h = f.h}
    end)
end)

hs.hotkey.bind({"ctrl", "option"}, "right", function()
    moveFocusedWindow(function(f, _)
        return {x = f.x + f.w // 2, y = f.y, w = f.w // 2, h = f.h}
    end)
end)

hs.hotkey.bind({"ctrl", "option"}, "up", function()
    moveFocusedWindow(function(f, wf)
        return {x = wf.x, y = f.y, w = wf.w, h = f.h // 2}
    end)
end)

hs.hotkey.bind({"ctrl", "option"}, "down", function()
    moveFocusedWindow(function(f, wf)
        return {x = wf.x, y = f.y + f.h // 2, w = wf.w, h = f.h // 2}
    end)
end)
