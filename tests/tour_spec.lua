-- The tours: their steps, what makes them go on, and where the arrow and the text are.

describe("a tour", function()
    local client, lib, tip, one, two, three, tour, entered, stopped

    ---What the arrow points at; nil while there is none.
    local function at()
        return tip.frame:IsVisible() and tip.target or nil
    end
    local function steps()
        return {
            {
                key = "one",
                text = "Click one",
                Target = function()
                    return one
                end,
            },
            {
                key = "two",
                text = "Drag two",
                Target = function()
                    return two
                end,
                Enter = function()
                    entered[#entered + 1] = "two"
                end,
            },
            {
                key = "three",
                text = "Look at three",
                Target = function()
                    return three
                end,
            },
        }
    end
    local function start(opts)
        client = NewClient(opts)
        lib = client.lib
        one, two, three = client:frame(), client:frame(), client:frame()
        entered, stopped = {}, {}
        tour = lib:NewTour({
            title = "Tester",
            steps = steps(),
            OnStop = function(finished)
                stopped[#stopped + 1] = finished
            end,
        })
        tour:Start()
        tip = lib.tip
    end

    before_each(function()
        start()
    end)

    it("points at one thing, and says what to do", function()
        assert.are.equal(one, at())
        assert.are.equal("Tester", tip.title.text)
        assert.are.equal("Click one", tip.text.text)
        assert.are.equal("1/3", tip.count.text)
        assert.is_true(tour:At("one"))
        assert.is_false(tour:At("two"))
        assert.are.same({}, client.errors)
    end)

    it("goes on when that is done, not for something else", function()
        tour:Did("two")
        assert.are.equal(one, at())
        tour:Did("one")
        assert.are.equal(two, at())
        assert.are.same({ "two" }, entered)
        tour:Did("two")
        tour:Did("three")
        assert.is_nil(at())
        assert.are.same({ true }, stopped, "all the way")
        assert.is_false(tour:At("three"))
        tour:Did("three")
        tour:Stop()
        assert.are.same({ true }, stopped, "once")
    end)

    it("goes on with Next, and stops with Close; the last step has only Okay", function()
        assert.are.equal("Next", tip.next.text)
        client:click(tip.next)
        assert.are.equal(two, at())
        client:click(tip.stop)
        assert.is_nil(at())
        assert.are.same({ false }, stopped)
        tour:Start()
        client:click(tip.next):click(tip.next)
        assert.are.equal("Okay", tip.next.text)
        assert.is_false(tip.stop.shown)
        client:click(tip.next)
        assert.are.same({ false, true }, stopped)
    end)

    it("starts at the step asked for", function()
        tour:Start("two")
        assert.are.equal(two, at())
        tour:Start("nothing like it")
        assert.are.equal(one, at())
    end)

    it("passes over a step without anything to point at", function()
        two = nil
        tour:Did("one")
        assert.are.equal(three, at())
        one, three = nil, nil
        tour:Start()
        assert.is_nil(at())
        assert.are.same({ false, true }, stopped, "started anew, and done at once")
    end)

    it("is away while its target is, and follows it to another frame", function()
        one:Hide()
        client:animate(0.2)
        assert.is_nil(at())
        one:Show()
        client:animate(0.2)
        assert.are.equal(one, at())
        one = client:frame()
        client:animate(0.2)
        assert.are.equal(one, at())
        one = nil
        client:animate(0.2)
        assert.is_nil(at())
    end)

    it("waits for the end of combat, also with the next step", function()
        client:combat(true)
        assert.is_nil(at())
        client:animate(0.2)
        assert.is_nil(at())
        tour:Did("one")
        assert.are.same({}, entered, "it may touch what combat locks")
        tour:Did("two")
        client:combat(false)
        assert.are.equal(two, at())
        client:combat(true)
        tour:Stop()
        tour:Start()
        assert.is_nil(at())
        client:combat(false)
        assert.are.equal(one, at())
        tour:Stop()
        client:combat(true):combat(false)
        assert.is_nil(at())
    end)

    it("makes room for another addon's", function()
        local other = lib:NewTour({
            title = "Other",
            steps = {
                {
                    key = "x",
                    text = "X",
                    Target = function()
                        return three
                    end,
                },
            },
        })
        other:Start()
        assert.are.same({ false }, stopped)
        assert.are.equal(three, at())
        assert.are.equal("Other", tip.title.text)
        tour:Did("one")
        tour:Stop()
        assert.are.equal(three, at())
        other:Stop()
        assert.is_nil(at())
    end)

    it("may be stopped or started by its own step", function()
        tour.steps[2].Enter = function()
            tour:Stop()
        end
        tour:Did("one")
        assert.is_nil(at())
        assert.are.same({ false }, stopped)
    end)

    it("stops at a step that fails, with one error", function()
        tour.steps[2].Enter = function()
            error("broken")
        end
        tour:Did("one")
        assert.are.equal(1, #client.errors)
        assert.is_nil(at())
        assert.are.same({ false }, stopped)
        tour.steps[1].Target = function()
            error("broken")
        end
        tour:Start()
        client:animate(1)
        assert.are.equal(2, #client.errors)
        tour.steps[1].Target = function()
            return one
        end
        tour:Start()
        tour.steps[1].Target = function()
            error("broken")
        end
        client:animate(1)
        assert.are.equal(3, #client.errors, "also while it is up")
        assert.is_nil(at())
    end)

    it("can begin with a question, in the middle of the screen", function()
        local noes = 0
        table.insert(tour.steps, 1, {
            key = "ask",
            text = "Shall I show you around?",
            yes = "Show me around, please",
            no = "No",
            No = function()
                assert.is_nil(lib.current, "over by then")
                noes = noes + 1
            end,
        })
        tour:Start()
        assert.is_true(tip.frame:IsVisible())
        assert.are.equal("CENTER", tip.frame.points[1][1])
        assert.is_false(tip.arrow:IsVisible() or tip.light:IsVisible())
        assert.are.equal("", tip.count.text)
        assert.are.equal("Show me around, please", tip.next.text)
        assert.is_true(tip.next.width > tip.stop.width, "room for its label")
        client:click(tip.next)
        assert.are.equal(one, at())
        assert.is_true(tip.arrow:IsVisible() and tip.light:IsVisible())
        assert.are.equal("1/3", tip.count.text, "the question is no step")
        assert.are.equal("Close", tip.stop.text)
        tour:Start()
        client:click(tip.stop)
        assert.is_false(tip.frame:IsVisible())
        assert.are.equal(1, noes)
        tour:Start()
        client:click(tip.next):click(tip.stop)
        assert.are.equal(1, noes)
    end)

    it("has its text where there is room: under what is high, above what is low", function()
        one.center = { 500, 700 }
        client:animate(0.2)
        assert.are.same({ "TOP", one, "BOTTOM" }, { unpack(tip.frame.points[1], 1, 3) })
        assert.is_true(tip.arrow.lines[1].width < tip.arrow.lines[12].width, "pointing up")
        one.center = { 500, 100 }
        client:animate(0.2)
        assert.are.same({ "BOTTOM", one, "TOP" }, { unpack(tip.frame.points[1], 1, 3) })
        assert.are.equal(1, #tip.frame.points)
        assert.is_true(tip.arrow.lines[1].width > tip.arrow.lines[12].width, "pointing down")
        one.scale = 5
        client:animate(0.2)
        assert.are.equal("TOP", tip.frame.points[1][1], "its scale counts")
        one.center = nil
        client:animate(0.2)
        assert.are.equal("BOTTOM", tip.frame.points[1][1], "no place yet")
    end)

    it("has an arrow that moves and a light that pulses, each time they come up", function()
        assert.is_true(tip.arrow.pulse.playing and tip.light.pulse.playing)
        tip.arrow.pulse.playing = false
        one:Hide()
        client:animate(0.2)
        one:Show()
        client:animate(0.2)
        assert.is_true(tip.arrow.pulse.playing)
    end)

    it("shows a step's own title and icon, when it has them", function()
        assert.is_false(tip.icon.shown or tip.subtitle.shown)
        local height = tip.frame.height
        tour.steps[2].title, tour.steps[2].icon = "The second", 123
        tour:Did("one")
        assert.are.equal("Tester", tip.title.text)
        assert.are.equal("The second", tip.subtitle.text)
        assert.are.equal(123, tip.icon.texture)
        assert.is_true(tip.icon.shown and tip.subtitle.shown)
        assert.is_true(tip.frame.height > height, "room for them")
        tour.steps[3].title = "Without an icon"
        tour:Did("two")
        assert.is_false(tip.icon.shown)
        assert.is_true(tip.subtitle.shown)
        tour.steps[1].icon = 456
        tour:Start()
        assert.is_true(tip.icon.shown)
        assert.are.equal("", tip.subtitle.text)
    end)

    it("is tall enough for its text", function()
        local height = tip.frame.height
        tour.steps[2].text = ("long "):rep(40)
        tour:Did("one")
        assert.is_true(tip.frame.height > height)
    end)

    it("takes ElvUI's look when it is there", function()
        assert.is_nil(tip.frame.elvTemplate)
        assert.are.same({ 1, 0.82, 0, 1 }, tip.light.borderColor)
        start({ elvui = true })
        assert.are.equal("Transparent", tip.frame.elvTemplate)
        assert.is_number(tip.text.elvFont)
        assert.are.equal("Button", client.handled[tip.next])
        assert.are.equal("Button", client.handled[tip.stop])
        assert.are.same({ 0.1, 0.5, 0.9, 1 }, tip.light.borderColor)
        assert.are.same({ 0.1, 0.5, 0.9, 1 }, tip.arrow.lines[1].color)
    end)

    it("keeps its own look beside ElvUI when the addon wants it plain", function()
        start({ elvui = true })
        local skinned = lib.tip
        local plain = lib:NewTour({ title = "Plain", steps = steps(), plain = true })
        plain:Start()
        assert.is_false(skinned.frame:IsVisible())
        assert.are.equal(one, lib.tip.target)
        assert.is_nil(lib.tip.frame.elvTemplate)
        assert.is_nil(lib.tip.text.elvFont)
        assert.is_nil(client.handled[lib.tip.next])
        assert.are.same({ 1, 0.82, 0, 1 }, lib.tip.light.borderColor)
        tour:Start()
        assert.are.equal("Transparent", lib.tip.frame.elvTemplate, "another addon's has ElvUI's")
        assert.are.same({}, client.errors)
    end)

    it("goes on when a newer copy of the library loads", function()
        assert.are.equal(lib, client:loadNewer())
        assert.is_nil(at(), "the old copy's")
        tip = lib.tip
        assert.are.equal(one, at())
        tour:Did("one")
        assert.are.equal(two, at())
        client:combat(true):combat(false):animate(0.2)
        assert.are.equal(two, at())
        assert.are.same({}, client.errors)
    end)
end)
