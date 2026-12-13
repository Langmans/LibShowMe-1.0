-- A simulated WoW client for the library: frames that remember what was done to them, the clock, combat,
-- and ElvUI when a test asks for it. NewClient() resets the globals and loads the .toc's files (LibStub
-- included) into a fresh state, so tests never share it.

---@class TestClientOptions
---@field elvui boolean? ElvUI loaded

local function noop() end

-- The client's xpcall hands the function its arguments; stock Lua 5.1's does not.
local plainXpcall = xpcall

---Loads every file of the .toc into the current globals.
local function LoadToc()
    for _, file in ipairs(TOC_FILES) do
        assert(loadfile(file))("LibShowMe-1.0", {})
    end
end

---The frame class: what a test reads back is kept on the frame, any other Set... method does nothing.
local function NewRegionClass()
    local Region = {}
    Region.__index = function(_, key)
        if Region[key] then return Region[key] end
        local verb = type(key) == "string" and key:match("^(%u%l+)%u")
        if verb == "Set" or verb == "Enable" or verb == "Register" then return noop end
    end
    local function newRegion(fields)
        fields.shown, fields.scripts, fields.points, fields.events = true, {}, {}, {}
        fields.children = {}
        if fields.parent then table.insert(fields.parent.children, fields) end
        return setmetatable(fields, Region)
    end
    local function cameUp(region)
        if region.scripts.OnShow then region.scripts.OnShow(region) end
        for _, child in ipairs(region.children) do
            if child.shown then cameUp(child) end
        end
    end
    -- A frame that comes up runs its OnShow, and those of what it brings up with it.
    function Region:Show()
        if self.shown then return end
        self.shown = true
        if self:IsVisible() then cameUp(self) end
    end
    function Region:Hide()
        self.shown = false
    end
    function Region:SetShown(shown)
        if shown then
            self:Show()
        else
            self:Hide()
        end
    end
    function Region:IsShown()
        return self.shown
    end
    function Region:IsVisible()
        return self.shown and (not self.parent or self.parent:IsVisible())
    end
    function Region:RegisterEvent(event)
        self.events[event] = true
    end
    function Region:SetScript(script, handler)
        self.scripts[script] = handler
    end
    function Region:CreateTexture()
        return newRegion({ parent = self })
    end
    Region.CreateFontString = Region.CreateTexture
    function Region:CreateAnimationGroup()
        self.pulse = newRegion({ parent = self })
        return self.pulse
    end
    Region.CreateAnimation = Region.CreateTexture
    function Region:Play()
        -- On the client a hidden frame's animation does not run, also not once the frame is shown.
        self.playing = self.parent:IsVisible()
    end
    function Region:SetOffset(x, y)
        self.offset = { x, y }
    end
    function Region:SetWidth(width)
        self.width = width
    end
    function Region:SetHeight(height)
        self.height = height
    end
    function Region:SetSize(width, height)
        self.width, self.height = width, height
    end
    function Region:GetHeight()
        return self.height
    end
    function Region:GetStringHeight()
        return 10 * math.ceil(#self.text / 40)
    end
    function Region:GetEffectiveScale()
        return self.scale or 1
    end
    -- center: where a test put the frame, { x, y } in its own scale; false for a frame without a place.
    function Region:GetCenter()
        if self.center then return self.center[1], self.center[2] end
    end
    -- Text is 6 pixels per character wide.
    function Region:GetUnboundedStringWidth()
        return #self.text * 6
    end
    function Region:GetTextWidth()
        return #self.text * 6
    end
    function Region:SetText(text)
        self.text = text
    end
    function Region:SetTextColor(...)
        self.textColor = { ... }
    end
    function Region:SetTexture(texture)
        self.texture = texture
    end
    function Region:SetScrollChild(child)
        self.child = child
    end
    function Region:SetVerticalScroll(offset)
        self.scrolled = offset
    end
    function Region:StartMoving()
        self.moving = true
    end
    function Region:StopMovingOrSizing()
        self.moving = false
    end
    function Region:SetColorTexture(...)
        self.color = { ... }
    end
    function Region:SetBackdropBorderColor(...)
        self.borderColor = { ... }
    end
    function Region:ClearAllPoints()
        self.points = {}
    end
    function Region:SetPoint(...)
        self.points[#self.points + 1] = { ... }
    end
    return Region, newRegion
end

---@param opts TestClientOptions?
function NewClient(opts)
    opts = opts or {}
    local client = { errors = {}, frames = {}, inCombat = false }
    local Region, newRegion = NewRegionClass()

    UIParent = newRegion({ name = "UIParent", height = 768 })
    function CreateFrame(_, name, parent, template)
        local frame = newRegion({ name = name, parent = parent, template = template })
        client.frames[#client.frames + 1] = frame
        if name then _G[name] = frame end
        if template == "UIPanelScrollFrameTemplate" then rawset(frame, "ScrollBar", newRegion({ parent = frame })) end
        return frame
    end
    function geterrorhandler()
        return function(message)
            client.errors[#client.errors + 1] = message
        end
    end
    function xpcall(func, handler, ...)
        local args, count = { ... }, select("#", ...)
        return plainXpcall(function()
            return func(unpack(args, 1, count))
        end, handler)
    end
    function InCombatLockdown()
        return client.inCombat
    end
    NEXT, CLOSE, OKAY, UISpecialFrames = "Next", "Close", "Okay", {}

    ElvUI = nil
    client.handled = {}
    if opts.elvui then
        function Region:SetTemplate(template)
            self.elvTemplate = template
        end
        function Region:FontTemplate(_, size)
            self.elvFont = size
        end
        function Region:SetTexCoords()
            self.elvCrop = true
        end
        local skins = {}
        for _, kind in ipairs({ "Button", "CloseButton", "ScrollBar" }) do
            skins["Handle" .. kind] = function(_, frame)
                client.handled[frame] = kind
            end
        end
        ElvUI = {
            {
                media = { rgbvaluecolor = { 0.1, 0.5, 0.9 } },
                GetModule = function(_, name)
                    return name == "Skins" and skins
                end,
            },
        }
    end

    -- LibStub keeps its libraries in a global; a fresh client starts without one.
    LibStub = nil
    LoadToc()
    client.lib = LibStub("LibShowMe-1.0")

    ---A frame of an addon, in the middle of the screen unless told.
    function client:frame(x, y)
        local frame = CreateFrame("Button", nil, UIParent)
        frame.center = { x or 500, y or 384 }
        return frame
    end

    ---Loads the library's files again, as a newer copy of a second addon would.
    function client:loadNewer()
        LibStub.minors["LibShowMe-1.0"] = 0
        LoadToc()
        return LibStub("LibShowMe-1.0")
    end

    ---Loads the same copy again, from a second addon.
    function client:loadSame()
        LoadToc()
        return LibStub("LibShowMe-1.0")
    end

    ---Lets time pass in frames of 0.05 seconds.
    function client:animate(seconds)
        for _ = 1, math.floor(seconds / 0.05 + 0.5) do
            for _, frame in ipairs(self.frames) do
                if frame.shown and frame.scripts.OnUpdate then frame.scripts.OnUpdate(frame, 0.05) end
            end
        end
        return self
    end

    ---Starts or ends combat. The event that starts it comes just before the lockdown, as on the client.
    function client:combat(on)
        if not on then self.inCombat = false end
        local event = on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED"
        for _, frame in ipairs(self.frames) do
            if frame.events[event] then frame.scripts.OnEvent(frame, event) end
        end
        self.inCombat = on
        return self
    end

    function client:click(button)
        assert(button:IsVisible(), "nobody can click that")
        button.scripts.OnClick(button, "LeftButton")
        return self
    end

    return client
end
