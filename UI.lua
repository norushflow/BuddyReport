local addonName, ns = ...
local de = GetLocale() == "deDE"
local window, reportBox, errorCount, captureStatus, scroll
local displayedErrorCount
local minimapIcon, minimapBorder, minimapHasErrors
local report = ""
local fontPath
local white = "Interface\\Buttons\\WHITE8X8"
-- With NoRushFlow loaded the window follows the design of its menus: Aurora, Aurora Dark or Gold with
-- the font it ships, or the standard Blizzard look (Forever). Without it the bronze look and
-- the client font stay.
-- The first file that loads wins; older NoRushFlow versions only ship the condensed one.
-- Only the first one, Inter, also covers Cyrillic.
local barlow = {"Interface\\AddOns\\NoRushFlow\\Shared\\Media\\Inter-SemiBold.ttf",
    "Interface\\AddOns\\NoRushFlow\\Shared\\Media\\BarlowSemiCondensed-SemiBold.ttf"}
local palettes = {
    bronze = {window = {.048, .035, .024, .98}, inset = {.026, .021, .016, 1}, header = {.20, .12, .055, .74},
        border = {.56, .40, .22, .83}, gold = {1, .82, .44, 1}, text = {.96, .91, .81, 1},
        muted = {.76, .70, .61, 1}, button = {.23, .16, .09, 1}, pushed = {.32, .22, .12, 1},
        highlight = {1, .74, .35, .16}},
    aurora = {window = {.030, .075, .080, .98}, inset = {.035, .090, .095, 1}, header = {.115, .270, .255, .9},
        border = {.25, .46, .40, .9}, gold = {.973, .851, .584, 1}, text = {.95, .96, .92, 1},
        muted = {.68, .79, .76, 1}, button = {.075, .185, .180, 1}, pushed = {.115, .270, .255, 1},
        highlight = {.58, .93, .80, .16}, glyph = {.74, .88, .83, 1}},
    blizzard = {native = true, window = {.04, .035, .03, .96}, inset = {.02, .018, .015, .94},
        header = {0, 0, 0, 0}, border = {.42, .38, .30, 1}, gold = {1, .82, 0, 1}, text = {1, 1, 1, 1},
        muted = {.78, .72, .6, 1}},
}
palettes.dark = setmetatable({window = {.012, .020, .024, .98}, inset = {.016, .026, .030, 1},
    header = {.060, .090, .095, .9}, border = {.20, .34, .31, .9}, button = {.060, .090, .095, 1},
    pushed = {.095, .140, .145, 1}}, {__index = palettes.aurora})
local theme = palettes.bronze
local gold, textColor, muted = theme.gold, theme.text, theme.muted
local expressway

local function opaque(color, value)
    return {color[1], color[2], color[3], value or 1}
end

-- Builds a palette from NoRushFlow's own colours, so the window matches without a second copy of them.
local function fromColors(name, c)
    return {window = opaque(c.night, .98), inset = opaque(c.inset), header = opaque(c.raised, .9),
        border = c.rim, gold = c.amber, text = c.ink, muted = c.muted, button = c.surface,
        pushed = c.raised, highlight = opaque(c.mint, .16), glyph = c.glyph,
        -- Gold is flat with one accent: a line on top of the window and under each button.
        accent = name == "gold" and c.amber or nil}
end

-- NoRushFlow before NoRushFlow_GetDesign: read its saved Aurora choice.
local function savedDesign()
    local db = type(NoRushFlowDB) == "table" and NoRushFlowDB or {}
    local ui = type(db.Retail) == "table" and type(db.Retail.ui) == "table" and db.Retail.ui or {}
    local retail = WOW_PROJECT_ID == nil or WOW_PROJECT_ID == WOW_PROJECT_MAINLINE
    return (retail and ui.auroraVariant == "dark") and "dark" or "aurora"
end

local function applyTheme()
    local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    if not (isLoaded and isLoaded("NoRushFlow")) then return end
    local name, colors
    if type(NoRushFlow_GetDesign) == "function" then
        local ok, first, second = pcall(NoRushFlow_GetDesign)
        if ok then name, colors = first, second end
    end
    if name == "blizzard" then
        theme = palettes.blizzard
    elseif type(colors) == "table" then
        theme = fromColors(name, colors)
    else
        name = savedDesign()
        theme = palettes[name]
    end
    ns.design, ns.theme = name, theme
    gold, textColor, muted = theme.gold, theme.text, theme.muted
    expressway = not theme.native and barlow or nil
    fontPath = nil
end
local isSecret = issecretvalue or function() return false end

local function setFont(widget, size, color)
    if not fontPath then
        local locale = GetLocale()
        if expressway and locale ~= "koKR" and locale ~= "zhCN" and locale ~= "zhTW" then
            for index, file in ipairs(expressway) do
                if index > 1 and locale == "ruRU" then break end
                local ok, loaded = pcall(widget.SetFont, widget, file, size, "")
                if ok and loaded then
                    fontPath = file
                    break
                end
            end
        end
        fontPath = fontPath or GameFontNormal:GetFont()
    end
    widget:SetFont(fontPath, size, "")
    widget:SetTextColor(unpack(color))
end

local function panel(parent, color)
    local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    frame:SetBackdrop({bgFile = white, edgeFile = white, edgeSize = 1})
    frame:SetBackdropColor(unpack(color))
    frame:SetBackdropBorderColor(unpack(theme.border))
    return frame
end

local function label(parent, value, size, color)
    local widget = parent:CreateFontString(nil, "OVERLAY")
    setFont(widget, size, color)
    widget:SetText(value)
    return widget
end

local function button(parent, value, action)
    if theme.native then
        local native = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
        native:SetSize(150, 26)
        native:SetText(value)
        native:SetScript("OnClick", action)
        return native
    end
    local widget = CreateFrame("Button", nil, parent)
    widget:SetSize(150, 26)
    for _, kind in ipairs({
        {"SetNormalTexture", "GetNormalTexture", unpack(theme.button)},
        {"SetPushedTexture", "GetPushedTexture", unpack(theme.pushed)},
        {"SetHighlightTexture", "GetHighlightTexture", unpack(theme.highlight)},
    }) do
        widget[kind[1]](widget, white)
        widget[kind[2]](widget):SetVertexColor(unpack(kind, 3))
    end
    if theme.accent then
        local foot = widget:CreateTexture(nil, "OVERLAY")
        foot:SetPoint("BOTTOMLEFT", 1, 0)
        foot:SetPoint("BOTTOMRIGHT", -1, 0)
        foot:SetHeight(2)
        foot:SetColorTexture(unpack(theme.accent))
    end
    local caption = label(widget, value, 13, textColor)
    caption:SetPoint("CENTER")
    widget:SetScript("OnClick", action)
    return widget
end

local function setReport(value)
    report = value
    reportBox:SetText(value)
    reportBox:SetCursorPosition(0)
    scroll:UpdateScrollChildRect()
    scroll:SetVerticalScroll(0)
end

function ns.RefreshCount()
    local count = ns.GetErrorCount()
    if window and window:IsShown() and displayedErrorCount ~= count then
        errorCount:SetText((de and "Unterschiedliche Fehler: %d" or "Distinct errors: %d"):format(count))
        displayedErrorCount = count
    end
    local hasErrors = count > 0
    if minimapIcon and minimapHasErrors ~= hasErrors then
        if hasErrors then
            minimapIcon:SetVertexColor(1, .42, .40)
            minimapBorder:SetVertexColor(1, .24, .21, 1)
        else
            minimapIcon:SetVertexColor(1, 1, 1)
            minimapBorder:SetVertexColor(unpack(gold))
        end
        minimapHasErrors = hasErrors
    end
end

local function refreshCaptureStatus()
    local mode = ns.GetCaptureMode()
    local text = ""
    if mode == "unavailable" then
        text = de and "Fehlererfassung nicht verfügbar" or "Error capture unavailable"
    elseif mode == "BugGrabber" then
        text = de and "Fehlerquelle: BugGrabber" or "Error source: BugGrabber"
    end
    captureStatus:SetText(text)
end

local function createWindow()
    applyTheme()
    local width = math.min(660, UIParent:GetWidth() - 32)
    local height = math.min(430, UIParent:GetHeight() - 32)
    window = CreateFrame("Frame", "BuddyReportWindow", UIParent)
    window:SetSize(width, height)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    window:Hide()
    tinsert(UISpecialFrames, window:GetName())

    -- Blizzard's own frame with its title bar, where the client has the layout. The layout uses the
    -- same piece names as BackdropTemplate and hides its centre, so that frame gets no backdrop and
    -- an own background inside the metal rim (insets as in Blizzard's DefaultPanelTemplate).
    local layout = theme.native and NineSliceUtil and NineSliceUtil.GetLayout
        and NineSliceUtil.GetLayout("ButtonFrameTemplateNoPortrait")
    local framed = layout and NineSliceUtil.ApplyLayout and true or false
    local background
    if framed then
        background = CreateFrame("Frame", nil, window)
        local fill = background:CreateTexture(nil, "BACKGROUND", nil, -6)
        fill:SetPoint("TOPLEFT", 6, -21)
        fill:SetPoint("BOTTOMRIGHT", -2, 2)
        fill:SetColorTexture(unpack(theme.window))
        NineSliceUtil.ApplyLayout(background, layout)
    else
        background = panel(window, theme.window)
    end
    background:SetAllPoints(window)
    local header = background:CreateTexture(nil, "ARTWORK")
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(35)
    header:SetColorTexture(unpack(theme.header))
    if theme.accent then
        local line = background:CreateTexture(nil, "OVERLAY")
        line:SetPoint("TOPLEFT", 1, -1)
        line:SetPoint("TOPRIGHT", -1, -1)
        line:SetHeight(3)
        line:SetColorTexture(unpack(theme.accent))
    end
    local title = label(background, "BuddyReport", framed and 13 or 20, gold)
    if framed then title:SetPoint("TOP", 0, -5) else title:SetPoint("TOPLEFT", 14, -9) end
    local close = CreateFrame("Button", nil, background, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", framed and 2 or -2, framed and 1 or -1)
    if not theme.native and close.CreateLine then
        -- Same close button as NoRushFlow's menus: a plate with a one-pixel rim and a drawn cross,
        -- amber on hover. The template's red art is hidden.
        for _, getter in ipairs({"GetNormalTexture", "GetPushedTexture", "GetDisabledTexture",
            "GetHighlightTexture"}) do
            local texture = close[getter] and close[getter](close)
            if texture and texture.SetAlpha then texture:SetAlpha(0) end
        end
        close:SetSize(24, 24)
        close:ClearAllPoints()
        close:SetPoint("TOPRIGHT", -6, -6)
        local plate = panel(close, theme.button)
        plate:SetPoint("TOPLEFT", 0, 0)
        plate:SetPoint("BOTTOMRIGHT", 0, 0)
        plate:SetFrameLevel(close:GetFrameLevel())
        plate:EnableMouse(false)
        local glyph = theme.glyph or textColor
        local cross = {}
        for index, corner in ipairs({{"TOPLEFT", "BOTTOMRIGHT", -1}, {"BOTTOMLEFT", "TOPRIGHT", 1}}) do
            local line = close:CreateLine(nil, "OVERLAY", nil, 2)
            line:SetThickness(1.6)
            line:SetStartPoint(corner[1], close, 8, 8 * corner[3])
            line:SetEndPoint(corner[2], close, -8, -8 * corner[3])
            cross[index] = line
        end
        local function state(hovered)
            local color = hovered and gold or glyph
            for _, line in ipairs(cross) do line:SetColorTexture(unpack(color)) end
            plate:SetBackdropBorderColor(unpack(hovered and gold or theme.border))
        end
        close:HookScript("OnEnter", function() state(true) end)
        close:HookScript("OnLeave", function() state(false) end)
        state(false)
    end
    close:SetScript("OnClick", function() window:Hide() end)

    errorCount = label(background, "", 13, textColor)
    errorCount:SetPoint("TOPLEFT", 14, -47)
    captureStatus = label(background, "", 12, muted)
    captureStatus:SetPoint("TOPRIGHT", -14, -47)

    local inset = panel(background, theme.inset)
    inset:SetPoint("TOPLEFT", 13, -69)
    inset:SetPoint("BOTTOMRIGHT", -13, 75)
    scroll = CreateFrame("ScrollFrame", nil, inset, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 5, -5)
    scroll:SetPoint("BOTTOMRIGHT", -26, 5)

    reportBox = CreateFrame("EditBox", nil, scroll)
    reportBox:SetWidth(width - 57)
    reportBox:SetMultiLine(true)
    reportBox:SetAutoFocus(false)
    reportBox:SetAltArrowKeyMode(false)
    reportBox:SetMaxBytes(0)
    reportBox:SetMaxLetters(0)
    reportBox:SetTextInsets(2, 2, 2, 2)
    reportBox:SetScript("OnEscapePressed", function() window:Hide() end)
    reportBox:SetScript("OnTextChanged", function(self, userInput)
        if userInput then self:SetText(report) end
    end)
    reportBox:SetScript("OnCursorChanged", function(_, _, y, _, lineHeight)
        local top = scroll:GetVerticalScroll()
        local bottom = top + scroll:GetHeight()
        y = -y
        if y < top or y + lineHeight > bottom then
            local offset = y < top and y or y + lineHeight - scroll:GetHeight()
            scroll:SetVerticalScroll(math.max(0, math.min(offset, scroll:GetVerticalScrollRange())))
        end
    end)
    setFont(reportBox, 12, textColor)
    scroll:SetScrollChild(reportBox)

    local hint = label(background, de and "Strg+A, Strg+C · Bericht vor dem Teilen prüfen."
        or "Ctrl+A, Ctrl+C · Review the report before sharing.", 12, muted)
    hint:SetPoint("BOTTOMLEFT", 14, 50)

    local generate = button(background, de and "Bericht erstellen" or "Create report", function()
        setReport(ns.CreateReport())
        refreshCaptureStatus()
        reportBox:SetFocus()
        reportBox:HighlightText(0)
    end)
    generate:SetPoint("BOTTOMLEFT", 13, 13)

    local clear = button(background, de and "Fehler löschen" or "Clear errors", function()
        ns.ClearErrors()
        setReport("")
        reportBox:ClearFocus()
        refreshCaptureStatus()
    end)
    clear:SetPoint("BOTTOMRIGHT", -13, 13)

    window:SetScript("OnShow", function()
        ns.RefreshCount()
        refreshCaptureStatus()
    end)
    window:SetScript("OnHide", function()
        reportBox:ClearFocus()
    end)
end

local function toggleWindow()
    if not window then createWindow() end
    if window:IsShown() then window:Hide() else window:Show() end
end

SLASH_BUDDYREPORT1 = "/br"
SlashCmdList.BUDDYREPORT = toggleWindow

local function isNumber(value)
    return not isSecret(value) and type(value) == "number"
end

function ns.CreateMinimapButton()
    applyTheme()
    local map = Minimap
    if not map or map:IsForbidden() then return end

    local button = CreateFrame("Button", "BuddyReportMinimapButton", map)
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetClampedToScreen(true)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    minimapIcon = button:CreateTexture(nil, "ARTWORK")
    minimapIcon:SetSize(18, 18)
    minimapIcon:SetPoint("CENTER")
    minimapIcon:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Media\\Icon.tga")

    minimapBorder = button:CreateTexture(nil, "OVERLAY")
    minimapBorder:SetSize(52, 52)
    minimapBorder:SetPoint("TOPLEFT")
    minimapBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    local function place()
        local width, height = map:GetSize()
        if not (isNumber(width) and isNumber(height)) or width <= 0 or height <= 0 then return end
        local angle = BuddyReportDB.minimapAngle
        local x, y = math.cos(angle), math.sin(angle)
        local mask = map.GetMaskTexture and map:GetMaskTexture()
        local shape = GetMinimapShape and GetMinimapShape()
        if (not isSecret(shape) and shape == "SQUARE") or (not isSecret(mask) and mask == white) then
            local edge = math.max(math.abs(x), math.abs(y))
            x, y = x / edge, y / edge
        end
        button:SetPoint("CENTER", map, "CENTER", x * width / 2, y * height / 2)
    end

    local function drag()
        local centerX, centerY = map:GetCenter()
        local width, height = map:GetSize()
        local scale = map:GetEffectiveScale()
        if not (isNumber(centerX) and isNumber(centerY) and isNumber(width) and isNumber(height)
            and isNumber(scale)) or width <= 0 or height <= 0 or scale <= 0 then return end
        local cursorX, cursorY = GetCursorPosition()
        if not (isNumber(cursorX) and isNumber(cursorY)) then return end
        local x = (cursorX / scale - centerX) / width
        local y = (cursorY / scale - centerY) / height
        if x == 0 and y == 0 then return end
        BuddyReportDB.minimapAngle = math.atan2(y, x)
        place()
    end

    button:SetScript("OnClick", toggleWindow)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("BuddyReport (/br)")
        GameTooltip:AddLine(de and "Ziehen: Position ändern" or "Drag to move", unpack(muted, 1, 3))
        GameTooltip:Show()
    end)
    local function hideTooltip(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    button:SetScript("OnLeave", hideTooltip)
    button:SetScript("OnDragStart", function(self)
        hideTooltip(self)
        self:SetScript("OnUpdate", drag)
        drag()
    end)
    local function stopDrag(self)
        self:SetScript("OnUpdate", nil)
    end
    button:SetScript("OnDragStop", stopDrag)
    button:SetScript("OnHide", function(self)
        stopDrag(self)
        hideTooltip(self)
    end)
    map:HookScript("OnSizeChanged", place)
    button:SetScript("OnShow", place)
    place()
    ns.RefreshCount()
end
