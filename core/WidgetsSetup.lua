local addonName, NS = ...
-- core/WidgetsSetup.lua — NS.Widgets from LibKa0s-Widgets-1.0, and this addon's thin wrappers over
-- it: the Better Who window's search box, footer, popup menus and selection color (each stamped
-- with this addon's skin owner), with honest degraded answers when the library is absent. Reached
-- too: TestStrip (the window's test and sim strips, `dock = "title"`), HeaderButtons with HEADER
-- (the window's title-bar marks) and Fold (the window's fold to its title bar; absent here, so no
-- fold).

local W = LibStub and LibStub("LibKa0s-Widgets-1.0", true)

-- Degrade, never error: no strip and no marks; the window keeps a plain close control
-- (modules/Window.lua) and says "Test mode" in its title instead of drawing the strip.
NS.Widgets = W or {
    TestStrip     = function() return nil end,
    HeaderButtons = function() return nil end,
    HEADER        = { PAD = 6, GAP = 6, SIZE = 18 },
    CloseMenu     = function() end,
}

-- ── the fade (standalone-windows, *Fading in and out*) ───────────────────────────────────────
-- The Better Who window shows and hides through the library's fader (WidgetsFade): a fade-in on
-- show, a fade-out before the real Hide, a press during a fade-out reverses it. The owner is this
-- addon's folder; its config is the profile's General > Window tab (`general`, defaults/Profile.lua),
-- read at every show and hide, so a write or a profile switch needs nothing else. With no library
-- (or a copy before the fader) the plain Show and Hide.

local function fader() return W and type(W.FadeShow) == "function" and W or nil end

--- Register this addon's fade config with the library (OnInitialize): the library's own windows (the
--- debug console, the copy window, the perf panel, the sim panel) follow it too.
function NS.RegisterFadeConfig()
    local F = fader()
    if not F then return end
    F.RegisterFade(addonName, function()
        local p = NS.db and NS.db.profile
        return p and p.general or nil
    end)
end

--- Attach the fader to `frame` with `alpha` its resting alpha (the window's opacity setting).
--- Answers the fader, or nil with no library.
function NS.Fader(frame, alpha)
    local F = fader()
    if not (F and type(F.Fader) == "function") then return nil end
    return F.Fader(frame, { owner = addonName, alpha = alpha })
end

--- Show `frame` with a fade (a fade-out under way reverses).
function NS.FadeShow(frame)
    local F = fader()
    if F then return F.FadeShow(frame, addonName) end
    frame:Show()
    return true
end

--- Hide `frame` after a fade-out.
function NS.FadeHide(frame)
    local F = fader()
    if F then return F.FadeHide(frame, addonName) end
    frame:Hide()
    return true
end

--- Whether `frame` is LOGICALLY shown: false from the start of a fade-out (C5).
function NS.FadeShown(frame)
    local F = fader()
    if F then return F.FadeShown(frame) == true end
    return frame:IsShown() == true
end

--- The flat filter-bar search box (the library's W.SearchBox: the dropdown's fill and line, the hint
--- while empty, the gold line while focused, Escape and Enter let go of the keys), or nil when the
--- library is absent. The caller extends it with HookScript, never SetScript. No icon is passed:
--- the box draws its own.
--- @param parent table the frame to parent it to
--- @param width number|nil the box's width
--- @param opts table|nil { hint, onChange } (W.SearchBox's opts)
--- @return table|nil
function NS.MakeSearchBox(parent, width, opts)
    if not W then return nil end
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.owner = addonName
    return W.SearchBox(parent, width, o)
end

--- A list whose rows are dragged into order by a handle (the library's W.ReorderPool, options-ui-§18), in this addon's
--- skin, or nil when the library is absent: then there is no settings page to draw it on either. It owns its rows, made
--- once by `opts.create(row, rl)` and filled by `opts.bind(row, index, rl)` at every `rl:Refresh()`.
--- @param parent table the frame its rows stack on, from the top edge
--- @param opts table W.ReorderPool's opts; `owner` is always this addon
--- @return table|nil
function NS.MakeReorderPool(parent, opts)
    if not W or type(W.ReorderPool) ~= "function" then return nil end
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.owner = addonName
    return W.ReorderPool(parent, o)
end

--- How wide the handle's gutter at the left of each of those rows is (W.ROW_BOX.HANDLE_W), 0 without the library.
--- @return number
function NS.ReorderGutter()
    return W and W.ROW_BOX and W.ROW_BOX.HANDLE_W or 0
end

--- A window footer (the library's W.Footer, Widgets minor 27; standalone-windows' *The footer*): no
--- fill, a hairline in the skin's `divider` along its top, `FOOTER.HEIGHT` tall across `parent`'s
--- bottom edge, born shown, painted for this addon's skin owner. Nil when the library is absent.
--- @param parent table the frame whose bottom edge it spans
--- @param opts table|nil W.Footer's opts; `owner` is always this addon
--- @return table|nil
function NS.MakeFooter(parent, opts)
    if not W or type(W.Footer) ~= "function" then return nil end
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.owner = addonName
    return W.Footer(parent, o)
end

-- What a footer measures with no library: the published figures at Widgets minor 27, so a degraded
-- window lays its rows out the same (it draws no hairline and no grip).
local FOOTER_FALLBACK = { HEIGHT = 24, PAD = 8, GRIP = 22, MARK = 16, MARK_ART = 12, MARK_GAP = 4 }

-- One bare mark: a Button FOOTER.MARK square with its art centered, pressing `spec.onClick`.
local function bareMark(foot, spec)
    local F = FOOTER_FALLBACK
    local b = CreateFrame("Button", nil, foot)
    b:SetSize(F.MARK, F.MARK)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(F.MARK_ART, F.MARK_ART)
    b.icon:SetPoint("CENTER", b, "CENTER", 0, 0)
    if spec.icon ~= nil then b.icon:SetTexture(spec.icon) end
    local onClick = spec.onClick
    b:SetScript("OnClick", function(self, button)
        if type(onClick) == "function" then onClick(self, button) end
    end)
    return b
end

--- Lay the bare footer's marks right to left from the corner, a hidden mark taking no slot, then its
--- right line left of the last shown mark and its left line up to the right line: W.Footer's own
--- layout from Widgets minor 30 (LibKa0s#94, SD-DW-94).
local function layBare(foot)
    local pad = FOOTER_FALLBACK.PAD
    local anchor, point, x = foot, "RIGHT", -pad
    for _, b in ipairs(foot.marks) do
        b:ClearAllPoints()
        b:SetPoint("RIGHT", anchor, point, x, 0)
        if b:IsShown() then anchor, point, x = b, "LEFT", -FOOTER_FALLBACK.MARK_GAP end
    end
    if anchor ~= foot then x = -pad end
    foot.right:ClearAllPoints()
    foot.right:SetPoint("RIGHT", anchor, point, x, 0)
    foot.left:ClearAllPoints()
    foot.left:SetPoint("LEFT", foot, "LEFT", pad, 0)
    foot.left:SetPoint("RIGHT", foot.right, "LEFT", -pad, 0)
end

--- A footer with no library (a degraded install only; with the library every footer is W.Footer,
--- anti-pattern #118): a bare frame of the same height across `parent`'s bottom edge with W.Footer's
--- two lines and setters and its marks (`opts.marks`, the same specs, laid right to left from the
--- corner at the published size and pitch, the right line left of them; RX-30), and no hairline and
--- no grip corner, so a host's paint runs unchanged and its controls stay in reach. As W.Footer
--- does from Widgets minor 30, a hidden mark takes no slot: each mark's show and hide, and the
--- footer's own show, lay it again (`layBare`).
--- @param parent table
--- @param opts table|nil { marks = { { icon, onClick(btn, button) }, ... } }
--- @return table { left, right, marks, SetLeft, SetRight, SetGrip }
function NS.BareFooter(parent, opts)
    local foot = CreateFrame("Frame", nil, parent)
    foot:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
    foot:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    foot:SetHeight(FOOTER_FALLBACK.HEIGHT)
    foot.marks = {}
    for _, spec in ipairs(type(opts) == "table" and type(opts.marks) == "table" and opts.marks or {}) do
        foot.marks[#foot.marks + 1] = bareMark(foot, spec)
    end
    foot.right = foot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    foot.left = foot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    local function relay() layBare(foot) end
    for _, b in ipairs(foot.marks) do
        b:HookScript("OnShow", relay)
        b:HookScript("OnHide", relay)
    end
    foot:HookScript("OnShow", relay)
    layBare(foot)
    for _, fs in ipairs({ foot.left, foot.right }) do
        fs:SetWordWrap(false)
        NS.Skin.Text(fs, "text.muted")
    end
    foot.left:SetJustifyH("LEFT")
    foot.right:SetJustifyH("RIGHT")
    foot.SetLeft = function(self, text) self.left:SetText(type(text) == "string" and text or "") end
    foot.SetRight = function(self, text) self.right:SetText(type(text) == "string" and text or "") end
    foot.SetGrip = function() end
    return foot
end

-- How far a pane's loading words stand from its edges: where its other empty words are.
local LOADING_X, LOADING_Y = 12, 24

--- Say `words` in `pane` while it waits for its rows (the library's W.LoadingState, performance-§13), or take
--- them down for nil. Made on the pane's first wait, as `pane.loading`; the words wrap inside the pane. Without
--- the library every read runs at once (modules/Reads.lua), so nothing waits and nothing is drawn.
--- @param pane table the pane or list it covers
--- @param words string|nil
function NS.SetLoading(pane, words)
    local ls = pane.loading
    if not words then
        if ls then ls:Hide() end
        return
    end
    if not ls then
        if not (W and W.LoadingState) then return end
        ls = W.LoadingState(pane, { owner = addonName, anchor = "TOP" })
        ls.label:ClearAllPoints()
        ls.label:SetPoint("TOPLEFT", ls.frame, "TOPLEFT", LOADING_X, -LOADING_Y)
        ls.label:SetPoint("TOPRIGHT", ls.frame, "TOPRIGHT", -LOADING_X, -LOADING_Y)
        ls.label:SetWordWrap(true)
        pane.loading = ls
    end
    ls:Show(words)
end

local exportHandle   -- NS.ExportWindow's one handle, made on the first ask

--- The addon's ONE export modal handle (LibKa0s-Export-1.0's Window, LibKa0s v1.129.0): the Data set
--- and Format pickers and the copy window, nothing built until the first Open. Nil without the
--- major. `peek` answers the handle only when it was already made (the stand-down's hide).
--- @param peek boolean|nil
--- @return table|nil
function NS.ExportWindow(peek)
    if exportHandle or peek then return exportHandle end
    local X = LibStub and LibStub("LibKa0s-Export-1.0", true)
    if not (X and type(X.Window) == "function") then return nil end
    local C = NS.Constants
    exportHandle = X.Window({
        addonName = addonName,
        name      = "BetterWhoExportWindow",
        copyName  = "BetterWhoExportCopyWindow",
        font      = C.FONT_MONO,
        fontSize  = 10,
        -- the modal tier (frame-layering-§4): above the MEDIUM window that opens it
        strata    = C.LAYERS.STRATA.MODAL,
        anchorTo  = function() return NS.Window and NS.Window.Frame() or nil end,
        isLocked  = function() return NS.db ~= nil and NS.db.profile.locked == true end,
        lifecycle = NS.Lifecycle,
        -- in test mode or a simulation a strip says the rows are samples, in the library's words
        -- (LibKa0s#171); W.RefreshStrips has an open dialog ask again
        marker    = function() return NS.Window and NS.Window.Mode() or nil end,
        -- the export flow's one line (debug-logging-§8): which data set and format, how big; never the text
        onExport  = function(info)
            if NS.Debug then
                NS.Debug("UI", "export %s: data set=%s, %d chars", info.format, info.dataset, info.chars or 0)
            end
        end,
        debug     = function(tag, message) if NS.Debug then NS.Debug(tag, message) end end,
    })
    return exportHandle
end

--- A footer figure (`HEIGHT`, `PAD`, `GRIP`), read from W.FOOTER, the library's published geometry.
--- @param key string
--- @return number
function NS.FooterMetric(key)
    local F = W and W.FOOTER
    return F and F[key] or FOOTER_FALLBACK[key]
end

--- Open the shared popup menu on `rows` from `anchor` (W.ContextMenu, Widgets minor 21; `submenu`,
--- `radio` and `selected` rows minor 23), in this addon's skin. A second call on the same anchor
--- closes it, as a dropdown's second click does. Nil when the library is absent: the caller draws no
--- menu.
--- @param anchor table the control the menu drops from (a press on it is no outside press)
--- @param rows table the menu's rows
--- @param opts table|nil W.ContextMenu's opts; `owner` is always this addon
--- @return table|nil the menu
function NS.ContextMenu(anchor, rows, opts)
    if not W then return nil end
    local o = {}
    for k, v in pairs(opts or {}) do o[k] = v end
    o.owner = addonName
    o.check = o.check or NS.Icon("confirm")
    return W.ContextMenu(anchor, rows, o)
end

--- Close the shared popup menu behind every dropdown in the process, if one is open. Safe when none
--- ever opened, and a no-op on a degraded install.
function NS.CloseMenu()
    if W then W.CloseMenu() end
end

--- The color a selected row reads in (W.SelectedColor, WidgetsDropdown minor 4; the owner's ruling
--- of 2026-11-24: Ka0s Default's gold in every skin, a skin's own selection color only where the gold
--- sits too near its text). Without the library, the skin's selection color (`list.sel`).
--- Answers r, g, b.
--- @return number, number, number
function NS.SelectedColor()
    if W and type(W.SelectedColor) == "function" then return W.SelectedColor(addonName) end
    local r, g, b = NS.SkinColor("list.sel")
    return r, g, b
end
