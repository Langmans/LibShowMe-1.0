-- LibShowMe-1.0: shows players how an addon works. A tour points an arrow at what to click, and goes on
-- once the player did it (Tour.lua); a guide is a window with pages to read (Guide.lua). This file
-- makes the library, and the look both share.
--
--   local tour = LibStub("LibShowMe-1.0"):NewTour({ title = "MyAddon", steps = {
--       { key = "open", text = "Click here", Target = function() return MyButton end },
--   } })
--   tour:Start()
--   tour:Did("open") -- in the button's OnClick

-- MINOR goes up by one with every new feature, and a release's tag is the MINOR it ships (README).
local MAJOR, MINOR = "LibShowMe-1.0", 2

---@type LibShowMe?
local lib = LibStub:NewLibrary(MAJOR, MINOR)
if not lib then return end

-- The other files add to the library only while this copy is loading: each returns early unless
-- `pending` is set, and the last one clears it. A copy LibStub turned away leaves it unset.
lib.pending = true

local GOLD = { 1, 0.82, 0 }
local BACKDROP = {
    bgFile = [[Interface\Buttons\WHITE8X8]],
    edgeFile = [[Interface\Buttons\WHITE8X8]],
    edgeSize = 1,
}

---ElvUI's engine when it is loaded, and the addon that is being drawn for did not ask for the plain
---look. Frames are made when they are first needed, so it may load after the library.
---@return ElvUIEngine?
local function Elv()
    if lib.plain then return nil end
    return type(ElvUI) == "table" and (ElvUI --[[@as ElvUIEngine[] ]])[1] or nil
end

---The colour of what stands out: ElvUI's value colour, else gold.
---@return number[]
function lib.Accent()
    local elv = Elv()
    return elv and elv.media and elv.media.rgbvaluecolor or GOLD
end

---A dark box, over an addon's window and under the menus that open from it.
---@param name string?
---@return Frame
function lib.NewBox(name)
    local frame = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    frame:Hide()
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    if Elv() then
        (frame --[[@as ElvUIFrame]]):SetTemplate("Transparent")
    else
        local accent = lib.Accent()
        local box = frame --[[@as BackdropTemplate]]
        box:SetBackdrop(BACKDROP)
        box:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
        box:SetBackdropBorderColor(accent[1], accent[2], accent[3], 1)
    end
    return frame
end

---@param parent Frame
---@param size number
---@return FontString
function lib.NewText(parent, size)
    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetJustifyH("LEFT")
    if Elv() then
        (text --[[@as ElvUIFontString]]):FontTemplate(nil, size)
    end
    return text
end

---A square icon without its own border.
---@param parent Frame
---@param size number
---@return Texture
function lib.NewIcon(parent, size)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    if Elv() then
        (icon --[[@as ElvUITexture]]):SetTexCoords()
    else
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    return icon
end

---Gives a button, close button or scroll bar ElvUI's look when that is loaded.
---@param frame Frame
---@param kind "Button"|"CloseButton"|"ScrollBar"
function lib.Skin(frame, kind)
    local elv = Elv()
    if not elv then return end
    local skins = elv:GetModule("Skins") --[[@as table<string, fun(self: table, frame: Frame)>]]
    skins["Handle" .. kind](skins, frame)
end
