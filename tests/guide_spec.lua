-- The guide: a window with pages to read, for who wants no tour.

describe("a guide", function()
    local client, lib, guide, window

    local function pages()
        return {
            {
                key = "start",
                title = "Getting started",
                icon = 111,
                Lines = function()
                    return {
                        { heading = "First" },
                        { text = "Open the window." },
                        { icon = 222, text = "|cffc79c6eWarriors|r want Might." },
                    }
                end,
            },
            {
                key = "bar",
                title = "The bar",
                icon = 333,
                Lines = function()
                    return { { text = "Key: " .. client.key } }
                end,
            },
        }
    end
    local function start(opts)
        client = NewClient(opts)
        client.key = "F"
        lib = client.lib
        guide = lib:NewGuide({ title = "Tester", pages = pages() })
        guide:Open()
        window = lib.window
    end
    ---The lines on the page: their icon (false without) and text.
    local function shown()
        local lines = {}
        for _, row in ipairs(window.rows) do
            if row.text.shown then
                lines[#lines + 1] = { row.icon.shown and row.icon.texture or false, row.text.text }
            end
        end
        return lines
    end

    before_each(function()
        start()
    end)

    it("opens at its first page, with the list of them", function()
        assert.is_true(window.frame:IsVisible())
        assert.are.equal("Tester", window.title.text)
        assert.are.equal("Getting started", window.tabs[1].label.text)
        assert.are.equal(333, window.tabs[2].icon.texture)
        assert.are.same({
            { false, "First" },
            { false, "Open the window." },
            { 222, "|cffc79c6eWarriors|r want Might." },
        }, shown())
        assert.are.same({ 1, 0.82, 0 }, window.rows[1].text.textColor, "a heading stands out")
        assert.are.same({ 1, 1, 1 }, window.rows[2].text.textColor)
        assert.is_true(window.content.height > 30)
    end)

    it("goes to the page you click, from its top", function()
        window.scroll.scrolled = 50
        client:click(window.tabs[2])
        assert.are.same({ { false, "Key: F" } }, shown())
        assert.are.equal(0, window.scroll.scrolled)
        assert.are.same({ 1, 0.82, 0 }, window.tabs[2].label.textColor)
        assert.are.same({ 1, 1, 1 }, window.tabs[1].label.textColor)
        client:click(window.tabs[1])
        assert.are.equal(3, #shown())
    end)

    it("opens at the page asked for, as things are then", function()
        client.key = "G"
        guide:Open("bar")
        assert.are.same({ { false, "Key: G" } }, shown())
        guide:Open("nothing like it")
        assert.are.equal(3, #shown())
    end)

    it("closes with its button or Escape, and can be dragged", function()
        assert.are.same({ "LibShowMeGuide" }, UISpecialFrames)
        assert.are.equal(window.frame, LibShowMeGuide)
        window.frame.scripts.OnDragStart(window.frame)
        assert.is_true(window.frame.moving)
        window.frame.scripts.OnDragStop(window.frame)
        assert.is_false(window.frame.moving)
        window.frame:Hide()
        guide:Open()
        assert.is_true(window.frame:IsVisible())
        assert.are.equal(1, #UISpecialFrames)
    end)

    it("lines up the cells of its lines in columns, the last as wide as there is room", function()
        local page = { key = "table", title = "Table" }
        page.Lines = function()
            return {
                { text = "Who gets what. This line is no part of the table, so it says nothing about the columns." },
                { cells = { "Mage", "Wisdom", "Kings" } },
                { icon = 222, cells = { "Warrior", "Might", ("long "):rep(40) } },
                { cells = { "Rogue" } },
            }
        end
        guide.pages[3] = page
        guide:Open("table")
        local function left(line, column)
            local cell = window.rows[line].cells[column]
            return cell.shown and cell.points[#cell.points][2]
        end
        assert.are.equal(0, left(2, 1))
        assert.is_true(left(2, 2) > #"Warrior" * 6)
        assert.is_true(left(2, 3) > left(2, 2) + #"Wisdom" * 6)
        local indent = left(3, 1)
        assert.is_true(indent > 0, "past its icon")
        assert.are.equal(left(2, 2) + indent, left(3, 2))
        assert.are.equal("Kings", window.rows[2].cells[3].text)
        local long = window.rows[3].cells[3]
        assert.are.equal(window.content.width, left(3, 3) + long.width)
        assert.is_true(window.rows[4].text.points[1][3] < window.rows[3].text.points[1][3] - 40, "under all of it")
        guide:Open("start")
        assert.is_false(window.rows[2].cells[2].shown)
        assert.are.equal(3, #shown())
    end)

    it("shares its window with another addon's", function()
        lib:NewGuide({ title = "Other", pages = { pages()[2] } }):Open()
        assert.are.equal(window, lib.window)
        assert.are.equal("Other", window.title.text)
        assert.is_false(window.tabs[2].shown)
        guide:Open()
        assert.is_true(window.tabs[2].shown)
    end)

    it("takes ElvUI's look when it is there", function()
        assert.is_nil(window.frame.elvTemplate)
        start({ elvui = true })
        assert.are.equal("Transparent", window.frame.elvTemplate)
        assert.are.equal("CloseButton", client.handled[window.close])
        assert.are.equal("ScrollBar", client.handled[window.scroll.ScrollBar])
        assert.is_true(window.tabs[1].icon.elvCrop)
        assert.are.same({ 0.1, 0.5, 0.9 }, window.rows[1].text.textColor)
    end)

    it("keeps its own look beside ElvUI when the addon wants it plain", function()
        start({ elvui = true })
        lib:NewGuide({ title = "Plain", pages = pages(), plain = true }):Open()
        assert.is_false(window.frame:IsVisible())
        assert.is_nil(lib.window.frame.elvTemplate)
        assert.is_nil(client.handled[lib.window.close])
        assert.is_nil(lib.window.tabs[1].icon.elvCrop)
        assert.are.same({ 1, 0.82, 0 }, lib.window.rows[1].text.textColor)
        guide:Open()
        assert.are.equal("Transparent", lib.window.frame.elvTemplate, "another addon's has ElvUI's")
        assert.are.same({ "LibShowMeGuide" }, UISpecialFrames)
    end)

    it("closes when a newer copy of the library loads, which draws its own", function()
        client:loadNewer()
        assert.is_false(window.frame:IsVisible())
        guide:Open()
        assert.are_not.equal(window, lib.window)
        assert.is_true(lib.window.frame:IsVisible())
        assert.are.same({ "LibShowMeGuide" }, UISpecialFrames)
    end)

    it("leaves the library alone when the copy is not newer", function()
        assert.are.equal(lib, client:loadSame())
        assert.are.equal(window, lib.window)
        assert.is_true(window.frame:IsVisible())
    end)
end)
