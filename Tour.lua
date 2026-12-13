-- The tour: an arrow points at what to click, a few words next to it say why, and the tour goes on once
-- the player did it. All addons share one arrow: a tour that starts ends the one that was up.

local lib = LibStub("LibShowMe-1.0") --[[@as LibShowMe]]
if not lib.pending then return end

-- Kept when a newer copy loads over an older one: the methods every tour already made looks up, the
-- tour that is up and the frame that keeps watch.
lib.tourMeta = lib.tourMeta or { __index = {} }
lib.watcher = lib.watcher or CreateFrame("Frame")
---@type LibShowMeTour
local Tour = lib.tourMeta.__index

local WIDTH, PADDING, BUTTON_WIDTH, BUTTON_HEIGHT = 250, 10, 80, 20
-- The arrow is drawn out of lines, the longest twice as wide as the arrow is high.
local ARROW_LINES, GAP = 12, 8
-- The line with a step's own title and icon.
local ICON, HEAD_GAP = 26, 6
-- How often the target is looked at, in seconds.
local INTERVAL = 0.1
local LIGHT_BACKDROP = { edgeFile = [[Interface\Buttons\WHITE8X8]], edgeSize = 2 }

---Runs a function of the addon. An error in it goes to the error handler, and gives false.
---@param func fun(finished: boolean?): Frame?
---@param finished boolean? what OnStop is told
---@return boolean ok
---@return Frame? target
local function Call(func, finished)
    ---@type boolean, Frame?
    local ok, target = xpcall(func, geterrorhandler(), finished)
    if ok then return true, target end
    return false
end

---Makes a region move or fade to and fro for as long as it is shown.
---@param region Frame
---@param kind "Translation"|"Alpha"
---@return Animation
local function Pulse(region, kind)
    local group = region:CreateAnimationGroup()
    group:SetLooping("BOUNCE")
    local animation = group:CreateAnimation(kind)
    animation:SetDuration(0.5)
    animation:SetSmoothing("IN_OUT")
    region:SetScript("OnShow", function()
        group:Play()
    end)
    return animation
end

---@param frame Frame
---@param OnClick fun()
---@return Button
local function NewButton(frame, OnClick)
    local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    button:SetScript("OnClick", OnClick)
    lib.Skin(button, "Button")
    return button
end

---Gives a button its label, and room for it.
---@param button Button
---@param label string
local function Label(button, label)
    button:SetText(label)
    button:SetSize(math.max(BUTTON_WIDTH, button:GetTextWidth() + 24), BUTTON_HEIGHT)
end

---Makes the arrow, the light around the target and the box with the text.
---@return LibShowMeTip
local function NewTip()
    local accent = lib.Accent()
    local frame = lib.NewBox()
    frame:SetWidth(WIDTH)

    local title = lib.NewText(frame, 13)
    title:SetPoint("TOPLEFT", PADDING, -PADDING)
    title:SetTextColor(accent[1], accent[2], accent[3])
    local count = lib.NewText(frame, 11)
    count:SetPoint("TOPRIGHT", -PADDING, -PADDING)
    local text = lib.NewText(frame, 12)
    text:SetWidth(WIDTH - 2 * PADDING)

    local icon = lib.NewIcon(frame, ICON)
    icon:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -HEAD_GAP)
    local subtitle = lib.NewText(frame, 14)

    local next = NewButton(frame, function()
        local tour = lib.current
        if tour then tour:Go(tour.index + 1) end
    end)
    next:SetPoint("BOTTOMRIGHT", -PADDING, PADDING)
    local stop = NewButton(frame, function()
        local tour = lib.current
        if not tour then return end
        local No = tour.steps[tour.index].No
        tour:Stop()
        if No then Call(No) end
    end)
    stop:SetPoint("BOTTOMLEFT", PADDING, PADDING)

    local light = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    light:SetBackdrop(LIGHT_BACKDROP)
    light:SetBackdropBorderColor(accent[1], accent[2], accent[3], 1)
    local fade = Pulse(light, "Alpha") --[[@as Alpha]]
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.3)

    local arrow = CreateFrame("Frame", nil, frame) --[[@as LibShowMeArrow]]
    arrow:SetSize(2 * ARROW_LINES, ARROW_LINES)
    arrow.bob = Pulse(arrow, "Translation") --[[@as Translation]]
    arrow.lines = {}
    for i = 1, ARROW_LINES do
        local line = arrow:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(accent[1], accent[2], accent[3], 1)
        -- A bit higher than the next line is away, so no gap shows at any UI scale.
        line:SetHeight(1.5)
        line:SetPoint("TOP", 0, 1 - i)
        arrow.lines[i] = line
    end

    return {
        plain = lib.plain,
        frame = frame,
        title = title,
        count = count,
        text = text,
        icon = icon,
        subtitle = subtitle,
        next = next,
        stop = stop,
        light = light,
        arrow = arrow,
    }
end

---Puts the box in the middle of the screen, without an arrow.
---@param tip LibShowMeTip
local function ToMiddle(tip)
    tip.target = nil
    tip.arrow:Hide()
    tip.light:Hide()
    tip.frame:ClearAllPoints()
    tip.frame:SetPoint("CENTER")
end

---Puts the arrow at a frame: under it with the text below that, or above it when it is in the lower
---half of the screen. Everything is anchored to the frame, so it follows it by itself.
---@param tip LibShowMeTip
---@param target Frame
local function PointAt(tip, target)
    local _, y = target:GetCenter()
    local middle = UIParent:GetHeight() * UIParent:GetEffectiveScale() / 2
    local under = (y or 0) * target:GetEffectiveScale() > middle
    if tip.target == target and tip.under == under then return end
    tip.target, tip.under = target, under

    local near, far, away = "BOTTOM", "TOP", 1
    if under then
        near, far, away = "TOP", "BOTTOM", -1
    end
    tip.arrow:ClearAllPoints()
    tip.arrow:SetPoint(near, target, far, 0, away * GAP)
    tip.arrow.bob:SetOffset(0, away * GAP)
    for i, line in ipairs(tip.arrow.lines) do
        line:SetWidth(2 * (under and i or ARROW_LINES + 1 - i))
    end
    tip.arrow:Show()
    tip.frame:ClearAllPoints()
    tip.frame:SetPoint(near, target, far, 0, away * (3 * GAP + ARROW_LINES))
    tip.light:ClearAllPoints()
    tip.light:SetPoint("TOPLEFT", target, "TOPLEFT", -3, 3)
    tip.light:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 3, -3)
    tip.light:Show()
end

---How far the tour is, as "2/5". A step that points at nothing is no part of it, and has none.
---@param tour LibShowMeTour
---@return string
local function Count(tour)
    if not tour.steps[tour.index].Target then return "" end
    local at, all = 0, 0
    for i, step in ipairs(tour.steps) do
        if step.Target then
            all = all + 1
            if i <= tour.index then at = at + 1 end
        end
    end
    return at .. "/" .. all
end

---Writes the step in the box: its own title and icon, when it has them, above the text.
---@param tip LibShowMeTip
---@param tour LibShowMeTour
---@param step LibShowMeStep
local function Write(tip, tour, step)
    tip.title:SetText(tour.title)
    tip.count:SetText(Count(tour))
    tip.icon:SetShown(step.icon ~= nil)
    tip.icon:SetTexture(step.icon)
    tip.subtitle:SetShown(step.icon ~= nil or step.title ~= nil)
    tip.subtitle:SetText(step.title or "")
    tip.subtitle:ClearAllPoints()
    -- The icon keeps its place while it is hidden: without one the title begins where it would.
    tip.subtitle:SetPoint("LEFT", tip.icon, step.icon and "RIGHT" or "LEFT", step.icon and 8 or 0, 0)
    local head = tip.subtitle:IsShown() and ICON + HEAD_GAP or 0
    tip.text:ClearAllPoints()
    tip.text:SetPoint("TOPLEFT", tip.title, "BOTTOMLEFT", 0, -HEAD_GAP - head)
    tip.text:SetText(step.text)

    local last = tour.index == #tour.steps
    Label(tip.next, step.yes or last and OKAY or NEXT)
    Label(tip.stop, step.no or CLOSE)
    tip.stop:SetShown(not last)
    tip.frame:SetHeight(3 * PADDING + BUTTON_HEIGHT + 20 + head + tip.text:GetStringHeight())
end

---Points at the step's target as it is now; gone while the target is, and in combat.
---@param self LibShowMeTour
function Tour:Update()
    lib.plain = self.plain
    local tip, step = lib.tip, self.steps[self.index]
    if tip and tip.plain ~= self.plain then
        tip.frame:Hide()
        tip = nil
    end
    if not tip then
        tip = NewTip()
        lib.tip = tip
    end
    if lib.fighting or not self.entered then
        tip.frame:Hide()
        return
    end
    if step.Target then
        local ok, target = Call(step.Target)
        if not ok then
            self:Stop()
            return
        end
        if not target or not target:IsVisible() then
            tip.frame:Hide()
            return
        end
        PointAt(tip, target)
    end
    if tip.step ~= step then
        tip.step = step
        if not step.Target then ToMiddle(tip) end
        Write(tip, self, step)
    end
    tip.frame:Show()
end

---Ends the tour, and tells the addon whether it was seen to the end.
---@param self LibShowMeTour
---@param finished boolean
function Tour:Finish(finished)
    if lib.current ~= self then return end
    lib.current, self.index, self.entered = nil, nil, false
    lib.watcher:Hide()
    if lib.tip then lib.tip.frame:Hide() end
    if self.OnStop then Call(self.OnStop, finished) end
end

---Goes to the first step from this one on that has something to point at. In combat it waits for the
---end of that, as a step may touch what combat locks.
---@param self LibShowMeTour
---@param index number
function Tour:Go(index)
    self.index, self.entered = index, false
    while self.steps[self.index] do
        if lib.fighting then
            self:Update()
            return
        end
        local step = self.steps[self.index]
        if step.Enter and not Call(step.Enter) then self:Stop() end
        -- Enter failed, or stopped the tour itself.
        if lib.current ~= self then return end
        local ok, target = true, nil
        if step.Target then
            ok, target = Call(step.Target)
        end
        if not ok then
            self:Stop()
            return
        end
        if target or not step.Target then
            self.entered = true
            self:Update()
            return
        end
        self.index = self.index + 1
    end
    self:Finish(true)
end

---Starts the tour at its first step or the one with this key, also when it was up already. Another tour
---that is up ends.
---@param self LibShowMeTour
---@param key string?
function Tour:Start(key)
    if lib.current then lib.current:Stop() end
    lib.current = self
    lib.fighting = InCombatLockdown()
    lib.watcher:Show()
    local first = 1
    for i, step in ipairs(self.steps) do
        if step.key == key then first = i end
    end
    self:Go(first)
end

---Ends the tour before its last step is done.
---@param self LibShowMeTour
function Tour:Stop()
    self:Finish(false)
end

---The player did what this key stands for: the tour goes on when its step asked for that.
---@param self LibShowMeTour
---@param key string
function Tour:Did(key)
    if self:At(key) then self:Go(self.index + 1) end
end

---Whether the tour is up and at the step with this key.
---@param self LibShowMeTour
---@param key string
---@return boolean
function Tour:At(key)
    return lib.current == self and self.entered and self.steps[self.index].key == key
end

---Makes a tour; it starts when you say so.
---@param info LibShowMeInfo
---@return LibShowMeTour
function lib:NewTour(info)
    local tour = { title = info.title, steps = info.steps, OnStop = info.OnStop, plain = info.plain, entered = false }
    return setmetatable(tour, self.tourMeta) --[[@as LibShowMeTour]]
end

local watcher, sinceLast = lib.watcher, 0
watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
---@param _ Frame
---@param event string
watcher:SetScript("OnEvent", function(_, event)
    lib.fighting = event == "PLAYER_REGEN_DISABLED"
    local tour = lib.current
    if not tour then return end
    if lib.fighting or tour.entered then
        tour:Update()
    else
        tour:Go(tour.index)
    end
end)
---@param _ Frame
---@param elapsed number
watcher:SetScript("OnUpdate", function(_, elapsed)
    sinceLast = sinceLast + elapsed
    if sinceLast < INTERVAL then return end
    sinceLast = 0
    if lib.current then lib.current:Update() end
end)

-- A newer copy draws its own arrow, also for the tour an older one had up.
if lib.tip then
    lib.tip.frame:Hide()
    lib.tip = nil
end
watcher:SetShown(lib.current ~= nil)
if lib.current then lib.current:Update() end
