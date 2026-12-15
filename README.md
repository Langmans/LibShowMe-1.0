# LibShowMe-1.0

[![CI](https://github.com/Langmans/LibShowMe-1.0/actions/workflows/ci.yml/badge.svg)](https://github.com/Langmans/LibShowMe-1.0/actions/workflows/ci.yml)
![Coverage](https://img.shields.io/badge/coverage-100%25-brightgreen)
![WoW: Forever](https://img.shields.io/badge/WoW-Forever%20%2816001%29-c79c6e)
![WoW: Classic Era](https://img.shields.io/badge/WoW-Classic%20Era%20%2811509%29-c79c6e)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow)](https://github.com/Langmans/LibShowMe-1.0/blob/main/LICENSE)

Shows players how a World of Warcraft addon works, in two ways:

- **A tour**: an arrow points at what to click, with a few words next to it. It
  goes on once the player did it.
- **A guide**: a window with pages to read, with icons and coloured text, for
  who wants no tour.

> [!NOTE]
> **Inspiration:** Lightsworn's tutorial. There was no library for a tour with an arrow, and ElvUI
> hides the game's own help tips, so I made one.

With [ElvUI](https://tukui.org/elvui) loaded both take its look, unless
the addon gives `NewTour` and `NewGuide` `plain = true`. All addons share one
arrow and one window.

## A tour

```lua
local LibShowMe = LibStub("LibShowMe-1.0")

local tour
tour = LibShowMe:NewTour({
    title = "MyAddon",
    steps = {
        {
            key = "open",
            title = "The window", -- and an icon before it: both may be left out
            icon = "Interface\\Icons\\INV_Misc_Book_09",
            text = "Click here to open the window.",
            Target = function() return MyAddonButton end,
        },
        {
            key = "drag",
            text = "Drag the bar to where you want it.",
            Enter = function() MyAddonBar:Show() end,
            Target = function() return MyAddonBar end,
        },
    },
    OnStop = function(finished) end, -- finished: it got past its last step
})

tour:Start()     -- from the first step, also when it was up already
tour:Start("drag") -- or from this one
tour:Did("open") -- in the button's OnClick: goes on, if the tour is at that step
tour:At("open")  -- is it up and at that step?
tour:Stop()
```

Call `Did` from wherever the thing really happens; it does nothing at any other
time. *Next* passes over a step, *Close* ends the tour.

- `Target` is asked ten times a second, so it may return another frame later. A
  step whose `Target` gives nil when the tour gets there is skipped. While the
  target is hidden, so is the arrow.
- `Enter` runs once, before `Target`, to get things ready.
- In combat the tour is away. A next step waits for the end of it, so `Enter`
  may touch protected frames.
- The text stands under what is in the upper half of the screen and above what
  is in the lower half.

A step without a `Target` function stands in the middle of the screen. With its
own words on the buttons it is a question to begin with:

```lua
{
    key = "ask",
    text = "Shall I show you around?",
    yes = "Show me",
    no = "I'd rather read",
    No = function() guide:Open() end,
}
```

## A guide

```lua
local guide = LibShowMe:NewGuide({
    title = "MyAddon",
    pages = {
        {
            key = "bar",
            title = "The bar",
            icon = 135928,
            Lines = function()
                return {
                    { heading = "Casting" },
                    { icon = 135906, text = "Left-click a square to bless the class." },
                    { text = "Your key is |cffffd100" .. (GetBindingKey("MYKEY") or "not set") .. "|r." },
                }
            end,
        },
    },
})

guide:Open()      -- at the first page
guide:Open("bar") -- at this one
```

`Lines` is asked each time the page opens, so it can say how things are now.

A line with `cells` is a row of a table:

```lua
{ cells = { "Warrior", "Might", "Kings" } },
{ cells = { "Priest", "Wisdom", "Kings" } },
```

Every column is as wide as its widest cell on the page. The last cell of a row
has the rest of the line, and goes on below when that is too little.

Escape closes the window.

## Embedding

In `.pkgmeta`:

```yaml
externals:
  Libs/LibShowMe-1.0:
    url: https://github.com/Langmans/LibShowMe-1.0.git
    tag: 2
```

and include `Libs\LibShowMe-1.0\lib.xml` after LibStub. LibStub keeps the newest
copy, and a newer copy takes over the tours and guides of an older one.
The `.toc` also lets it load on its own, from the AddOns folder.

## Versions

The major version is in the name: a change that breaks the API becomes
`LibShowMe-2.0`. Within it, `MINOR` (in `LibShowMe-1.0.lua`) goes up by one with
every new feature, and a release's tag is the MINOR it ships; CI fails on
another.

## Development

busted and luacov on Lua 5.1, StyLua, WoW Lua LS, all through
`lua tests/check.lua` (`tests\setup-lua.ps1` builds the tools on Windows). Line
and type coverage are held at 100%. `tests/wow.lua` simulates the client.

## License

MIT, see [LICENSE](https://github.com/Langmans/LibShowMe-1.0/blob/main/LICENSE).
ElvUI is only called, never copied.
