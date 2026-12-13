-- The guide: a window with a list of pages and the page that is picked, its lines with an icon or a
-- heading. All addons share the window.

local lib = LibStub("LibShowMe-1.0") --[[@as LibShowMe]]
if not lib.pending then return end

-- Kept when a newer copy loads over an older one: the methods every guide already made looks up.
lib.guideMeta = lib.guideMeta or { __index = {} }
---@type LibShowMeGuide
local Guide = lib.guideMeta.__index

local FRAME_NAME = "LibShowMeGuide"
local WIDTH, HEIGHT, PADDING, TITLE_HEIGHT = 620, 440, 12, 34
local TAB_WIDTH, TAB_HEIGHT, TAB_ICON = 170, 26, 18
local TEXT_WIDTH = WIDTH - TAB_WIDTH - 4 * PADDING - 20 -- the scroll bar's
local ICON, LINE_GAP, HEADING_GAP = 22, 8, 16

---@param guide LibShowMeGuide
---@return LibShowMeWindow
local function NewWindow(guide)
    local frame = lib.NewBox(FRAME_NAME)
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)

    local accent = lib.Accent()
    local title = lib.NewText(frame, 14)
    title:SetPoint("TOPLEFT", PADDING, -PADDING)
    title:SetTextColor(accent[1], accent[2], accent[3])
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    lib.Skin(close, "CloseButton")

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate") --[[@as LibShowMeScroll]]
    scroll:SetPoint("TOPLEFT", TAB_WIDTH + 2 * PADDING, -TITLE_HEIGHT)
    scroll:SetPoint("BOTTOMRIGHT", -PADDING - 20, PADDING)
    lib.Skin(scroll.ScrollBar, "ScrollBar")
    local content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(TEXT_WIDTH)
    scroll:SetScrollChild(content)

    return {
        guide = guide,
        frame = frame,
        title = title,
        close = close,
        scroll = scroll,
        content = content,
        tabs = {},
        rows = {},
    }
end

---The button of a page in the list.
---@param window LibShowMeWindow
---@param index number
---@return LibShowMeTab
local function NewTab(window, index)
    local tab = CreateFrame("Button", nil, window.frame) --[[@as LibShowMeTab]]
    tab:SetSize(TAB_WIDTH, TAB_HEIGHT)
    tab:SetPoint("TOPLEFT", PADDING, -TITLE_HEIGHT - (index - 1) * TAB_HEIGHT)
    tab.icon = lib.NewIcon(tab, TAB_ICON)
    tab.icon:SetPoint("LEFT", 4, 0)
    tab.label = lib.NewText(tab, 12)
    tab.label:SetPoint("LEFT", TAB_ICON + 10, 0)
    tab.light = tab:CreateTexture(nil, "BACKGROUND")
    tab.light:SetAllPoints()
    tab.light:SetColorTexture(1, 1, 1, 0.08)
    local hover = tab:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.08)
    tab:SetScript("OnClick", function()
        window.guide:Open(window.guide.pages[index].key)
    end)
    window.tabs[index] = tab
    return tab
end

---@param window LibShowMeWindow
---@param index number
---@return LibShowMeRow
local function NewRow(window, index)
    ---@type LibShowMeRow
    local row = { icon = lib.NewIcon(window.content, ICON), text = lib.NewText(window.content, 12) }
    row.text:SetSpacing(3)
    window.rows[index] = row
    return row
end

---@param window LibShowMeWindow
---@param lines LibShowMeLine[]
local function DrawLines(window, lines)
    local accent, y = lib.Accent(), 0
    for i, line in ipairs(lines) do
        local row = window.rows[i] or NewRow(window, i)
        local indent = line.icon and ICON + LINE_GAP or 0
        row.text:SetWidth(TEXT_WIDTH - indent)
        row.text:SetText(line.heading or line.text or "")
        if line.heading then
            row.text:SetTextColor(accent[1], accent[2], accent[3])
            if i > 1 then y = y + HEADING_GAP - LINE_GAP end
        else
            row.text:SetTextColor(1, 1, 1)
        end
        local height = row.text:GetStringHeight()
        -- One line of text stands in the middle of its icon, more begin at its top.
        local drop = line.icon and math.max(0, (ICON - height) / 2) or 0
        row.text:ClearAllPoints()
        row.text:SetPoint("TOPLEFT", indent, -y - drop)
        row.text:Show()
        row.icon:SetShown(line.icon ~= nil)
        if line.icon then
            row.icon:SetTexture(line.icon)
            row.icon:ClearAllPoints()
            row.icon:SetPoint("TOPLEFT", 0, -y)
            height = math.max(height, ICON)
        end
        y = y + height + LINE_GAP
    end
    for i = #lines + 1, #window.rows do
        window.rows[i].text:Hide()
        window.rows[i].icon:Hide()
    end
    window.content:SetHeight(y)
end

---Opens the window at a page; at the first one without a key, or with one it does not know.
---@param self LibShowMeGuide
---@param key string?
function Guide:Open(key)
    local window = lib.window
    if not window then
        window = NewWindow(self)
        lib.window = window
    end
    window.guide = self
    window.title:SetText(self.title)

    local picked = 1
    for i, page in ipairs(self.pages) do
        if page.key == key then picked = i end
    end
    local accent = lib.Accent()
    for i = 1, math.max(#self.pages, #window.tabs) do
        local tab, page = window.tabs[i] or NewTab(window, i), self.pages[i]
        tab:SetShown(page ~= nil)
        if page then
            tab.icon:SetTexture(page.icon)
            tab.label:SetText(page.title)
            tab.light:SetShown(i == picked)
            if i == picked then
                tab.label:SetTextColor(accent[1], accent[2], accent[3])
            else
                tab.label:SetTextColor(1, 1, 1)
            end
        end
    end
    DrawLines(window, self.pages[picked].Lines())
    window.scroll:SetVerticalScroll(0)
    window.frame:Show()
end

---Makes a guide; it shows when you open it.
---@param info LibShowMeGuideInfo
---@return LibShowMeGuide
function lib:NewGuide(info)
    return setmetatable({ title = info.title, pages = info.pages }, self.guideMeta) --[[@as LibShowMeGuide]]
end

-- Escape closes the window. The name stays the same for a newer copy's, so it is listed once.
if not lib.escape then
    lib.escape = true
    table.insert(UISpecialFrames, FRAME_NAME)
end

-- A newer copy draws its own window.
if lib.window then
    lib.window.frame:Hide()
    lib.window = nil
end
lib.pending = nil
