---@meta
-- Editor-only types: the library's own, and the parts of ElvUI it uses, as ElvUI's own code defines
-- them. Not listed in the .toc, not in releases.

---The library, from LibStub("LibShowMe-1.0").
---@class LibShowMe
---@field NewTour fun(self: LibShowMe, info: LibShowMeInfo): LibShowMeTour
---@field NewGuide fun(self: LibShowMe, info: LibShowMeGuideInfo): LibShowMeGuide
---@field pending? boolean a copy is loading: its files may add to the library
---@field plain? boolean what is drawn now is for an addon that wants the plain look
---@field Accent fun(): number[]
---@field NewBox fun(name: string?): Frame
---@field NewText fun(parent: Frame, size: number): FontString
---@field NewIcon fun(parent: Frame, size: number): Texture
---@field Skin fun(frame: Frame, kind: "Button"|"CloseButton"|"ScrollBar")
---@field tourMeta {__index: LibShowMeTour}
---@field guideMeta {__index: LibShowMeGuide}
---@field watcher Frame looks after the target and combat while a tour is up
---@field current? LibShowMeTour the tour that is up
---@field tip? LibShowMeTip
---@field fighting? boolean
---@field window? LibShowMeWindow
---@field escape? boolean the guide's window is listed to close on Escape

---What NewTour takes.
---@class LibShowMeInfo
---@field title string
---@field steps LibShowMeStep[]
---@field OnStop? fun(finished: boolean) the tour is over; finished: it got past its last step
---@field plain? boolean the library's own look, also when ElvUI is loaded

---@class LibShowMeStep
---@field key string what Did must be called with to go on
---@field text string what to do, and why
---@field title? string above the text
---@field icon? string|number before that title: a texture's path or file id
---@field Target? fun(): Frame? what to point at now; nil when there is none, which skips the step. Without this function the step stands in the middle of the screen, as a question or a word first
---@field Enter? fun() gets things ready for the step, before its Target is asked; never in combat
---@field yes? string the button that goes on, instead of Next
---@field no? string the button that stops, instead of Close
---@field No? fun() after that button stopped the tour at this step

---@class LibShowMeTour
---@field title string
---@field steps LibShowMeStep[]
---@field OnStop? fun(finished: boolean)
---@field plain? boolean
---@field index? number the step it is at; nil when it is not up
---@field entered boolean the step has begun, not only been chosen during combat
---@field Start fun(self: LibShowMeTour, key: string?)
---@field Stop fun(self: LibShowMeTour)
---@field Did fun(self: LibShowMeTour, key: string)
---@field At fun(self: LibShowMeTour, key: string): boolean
---@field Go fun(self: LibShowMeTour, index: number) for the library itself
---@field Update fun(self: LibShowMeTour) for the library itself
---@field Finish fun(self: LibShowMeTour, finished: boolean) for the library itself

---@class LibShowMeArrow: Frame
---@field lines Texture[]
---@field bob Translation

---What a tour has on the screen.
---@class LibShowMeTip
---@field plain? boolean it has the plain look
---@field frame Frame the box with the text; the light and the arrow are its children
---@field title FontString
---@field count FontString
---@field text FontString
---@field icon Texture
---@field subtitle FontString the step's own title
---@field next Button
---@field stop Button
---@field light Frame
---@field arrow LibShowMeArrow
---@field target? Frame what it points at
---@field under? boolean it is under the target, else above it
---@field step? LibShowMeStep whose text it has

---What NewGuide takes.
---@class LibShowMeGuideInfo
---@field title string
---@field pages LibShowMePage[]
---@field plain? boolean the library's own look, also when ElvUI is loaded

---@class LibShowMePage
---@field key string for Open
---@field title string
---@field icon? string|number a texture's path or file id
---@field Lines fun(): LibShowMeLine[] what it says now, asked each time the page opens

---A line of a page: a heading, a text or a row of a table, the last two with or without an icon before it. Texts may have the game's
---own colour and texture codes.
---@class LibShowMeLine
---@field heading? string
---@field text? string
---@field cells? string[] texts that line up with those of the page's other rows; the last has the rest of the line
---@field icon? string|number

---@class LibShowMeGuide
---@field title string
---@field pages LibShowMePage[]
---@field plain? boolean
---@field Open fun(self: LibShowMeGuide, key: string?)

---The guide's window.
---@class LibShowMeWindow
---@field plain? boolean it has the plain look
---@field frame Frame
---@field title FontString
---@field close Button
---@field scroll LibShowMeScroll
---@field content Frame
---@field tabs LibShowMeTab[]
---@field rows LibShowMeRow[]
---@field guide LibShowMeGuide whose pages it has

---@class LibShowMeScroll: ScrollFrame
---@field ScrollBar Frame

---@class LibShowMeTab: Button
---@field icon Texture
---@field label FontString
---@field light Texture

---@class LibShowMeRow
---@field icon Texture
---@field text FontString the first of its cells
---@field cells FontString[]

---@class ElvUIFrame: Frame
---@field SetTemplate fun(self: ElvUIFrame, template: "Default"|"Transparent"?)

---@class ElvUITexture: Texture
---@field SetTexCoords fun(self: ElvUITexture) ElvUI's icon crop

---@class ElvUIFontString: FontString
---@field FontTemplate fun(self: ElvUIFontString, font: string?, size: number?, style: string?)

---@class ElvUIEngine
---@field media? {rgbvaluecolor: number[]?}
---@field GetModule fun(self: ElvUIEngine, name: string): table

---ElvUI's global: its engine in [1]; nil when it is not loaded.
---@type ElvUIEngine[]?
ElvUI = nil
