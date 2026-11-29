-- Silver Hand Libram: small reusable UI pieces
--
-- Same idea as The Earthen Shrink: helpers that every tab uses, so each tab
-- file stays short. More pieces (lists, sliders) get added as tabs need them.

local _, ns = ...
local W = {}
ns.Widgets = W

-- Colors as { red, green, blue }, each from 0 to 1.
W.GOLD  = { 1, 0.82, 0 }
W.WHITE = { 1, 1, 1 }
W.PINK  = { 0.96, 0.55, 0.73 }   -- the Paladin class color
W.GREEN = { 0.12, 1, 0 }
W.GREY  = { 0.6, 0.6, 0.6 }
W.HOLY  = { 1, 0.93, 0.7 }       -- soft warm white, for Holy glows

-- Tries a list of templates and uses the first one this client has.
function W.Create(kind, name, parent, templates)
    for _, t in ipairs(templates or {}) do
        local ok, f = pcall(CreateFrame, kind, name, parent, t)
        if ok and f then return f, t end
    end
    return CreateFrame(kind, name, parent)
end

-- A piece of text. font = a game font name, size = number (optional).
function W.Text(parent, font, size, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    if justify then fs:SetJustifyH(justify) end
    if size then
        local path, _, flags = fs:GetFont()
        if path then fs:SetFont(path, size, flags) end
    end
    return fs
end

-- Keeps a text on ONE line. If it's too long it ends in "..." instead of
-- wrapping onto the line below.
function W.OneLine(fs)
    if fs.SetWordWrap then fs:SetWordWrap(false) end
    if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(false) end
    if fs.SetMaxLines then fs:SetMaxLines(1) end
    return fs
end

function W.Button(parent, text, width)
    local b = W.Create("Button", nil, parent, { "UIPanelButtonTemplate" })
    b:SetSize(width or 120, 22)
    b:SetText(text)
    return b
end

-- A dark box with a thin gold edge.
function W.Panel(parent)
    local f = W.Create("Frame", nil, parent, { "BackdropTemplate" })
    if f.SetBackdrop then
        f:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1,
        })
        f:SetBackdropColor(0.05, 0.04, 0.03, 0.9)
        f:SetBackdropBorderColor(0.45, 0.38, 0.2, 1)
    end
    return f
end
