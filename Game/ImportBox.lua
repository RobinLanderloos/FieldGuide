-- The paste box for Guide Imports (ADR 0002: pasting is the only way in).
local addonName, ns = ...

local ImportBox = {}
ns.ImportBox = ImportBox

local L = ns.L
local frame, edit, nameBox, result, hint, replaceKey, importButton, scroll
local filled -- the box holds a guide's text put there by Edit
-- Resize bounds: below the minimum the name row and the buttons overlap.
local MIN_W, MIN_H, MAX_W, MAX_H = 480, 340, 1400, 1000
local DEFAULT_W, DEFAULT_H = 520, 460

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- Size and position live account-wide in FieldGuideDB.importBox.
local function saveLayout()
  if not FieldGuideDB then return end
  FieldGuideDB.importBox = {
    left = frame:GetLeft(), top = frame:GetTop(),
    width = frame:GetWidth(), height = frame:GetHeight(),
  }
end

local function restoreLayout()
  local s = FieldGuideDB and FieldGuideDB.importBox or {}
  frame:SetSize(clamp(tonumber(s.width) or DEFAULT_W, MIN_W, MAX_W),
    clamp(tonumber(s.height) or DEFAULT_H, MIN_H, MAX_H))
  frame:ClearAllPoints()
  if tonumber(s.left) and tonumber(s.top) then
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", s.left, s.top)
  else
    frame:SetPoint("CENTER", 0, 40)
  end
end

-- Bottom-right grip, sized by hand from the cursor (StartSizing doubled
-- heights in another addon). The top-left corner is pinned first.
local function addGrip()
  local grip = CreateFrame("Button", "FieldGuideImportGrip", frame)
  ns.Skin.Grip(grip)
  grip:SetPoint("BOTTOMRIGHT", -3, 3)
  if grip.SetFrameLevel and frame.GetFrameLevel then grip:SetFrameLevel((frame:GetFrameLevel() or 0) + 10) end
  grip:SetScript("OnMouseDown", function()
    local left, top = frame:GetLeft(), frame:GetTop()
    if left and top then
      frame:ClearAllPoints()
      frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
    local scale = frame:GetEffectiveScale() or 1
    local startX, startY = GetCursorPosition()
    local startW, startH = frame:GetWidth(), frame:GetHeight()
    grip:SetScript("OnUpdate", function()
      local x, y = GetCursorPosition()
      frame:SetSize(clamp(startW + (x - startX) / scale, MIN_W, MAX_W),
        clamp(startH + (startY - y) / scale, MIN_H, MAX_H))
    end)
  end)
  grip:SetScript("OnMouseUp", function()
    grip:SetScript("OnUpdate", nil)
    saveLayout()
  end)
end

-- Keeps the text cursor in view while typing or moving through a long import.
-- Applied a frame later, once the edit box has grown to fit new lines.
local cursorY, cursorH
local function followCursor()
  if not cursorY then return end
  local y, h = cursorY, cursorH
  cursorY = nil
  if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
  local top, view = scroll:GetVerticalScroll() or 0, scroll:GetHeight() or 0
  if y < top then
    scroll:SetVerticalScroll(y)
  elseif view > 0 and y + h > top + view then
    scroll:SetVerticalScroll(y + h - view)
  end
end

local function import()
  -- The client's edit box escapes a pasted "|" as "||"; read it back as written.
  local pasted = (edit:GetText():gsub("||", "|"))
  local name = ((nameBox:GetText() or ""):gsub("||", "|"))
  local ok, lines = ns.ImportReport.Import(pasted, ns.library,
    { class = ns.Talents.PlayerClass(), live = ns.Talents.Live() }, name, replaceKey)
  if ok then
    edit:SetText("")
    nameBox:SetText("")
    result:SetText("")
    frame:Hide()
    ns.GuideWindow.Show()
    ns.GuideWindow.SetStatus(table.concat(lines, "  "))
    for _, line in ipairs(lines) do print("|cff40c0ffFieldGuide:|r " .. line) end
  else
    result:SetText("|cffff6060" .. table.concat(lines, "\n") .. "|r")
  end
end

local function create()
  frame = ns.Skin.Window(ns.Skin.Create("Frame", "FieldGuideImportBox", UIParent, ns.Skin.TEMPLATES.Window))
  restoreLayout()
  frame:SetMovable(true)
  frame:SetResizable(true)
  if frame.SetResizeBounds then frame:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H) end
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function() frame:StopMovingOrSizing(); saveLayout() end)
  frame:SetFrameStrata("DIALOG")
  frame:Hide()
  tinsert(UISpecialFrames, "FieldGuideImportBox")

  hint = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  hint:SetPoint("TOPLEFT", 16, -32)
  hint:SetPoint("RIGHT", -16, 0)
  hint:SetJustifyH("LEFT")
  hint:SetWordWrap(false)

  scroll = CreateFrame("ScrollFrame", "FieldGuideImportScroll", frame, "UIPanelScrollFrameTemplate")
  ns.Skin.ScrollBar(scroll)
  scroll:SetPoint("TOPLEFT", 16, -52)
  scroll:SetPoint("BOTTOMRIGHT", -24, 140)
  ns.Skin.Panel(scroll, ns.Skin.colors.input)
  edit = CreateFrame("EditBox", "FieldGuideImportEditBox", scroll)
  edit:SetMultiLine(true)
  edit:SetAutoFocus(false)
  edit:SetMaxLetters(0)
  edit:SetFontObject(ChatFontNormal)
  edit:SetWidth(DEFAULT_W - 40)
  edit:SetTextInsets(6, 6, 6, 6)
  edit:SetScript("OnEscapePressed", function() frame:Hide() end)
  edit:SetScript("OnCursorChanged", function(_, _, y, _, h) cursorY, cursorH = -(y or 0), h or 0 end)
  edit:SetScript("OnUpdate", followCursor)
  scroll:SetScrollChild(edit)
  -- The text wraps to the box's width, which follows the window's size.
  scroll:SetScript("OnSizeChanged", function(_, w) if w and w > 0 then edit:SetWidth(w) end end)
  scroll:EnableMouse(true)
  scroll:SetScript("OnMouseDown", function() edit:SetFocus() end)

  result = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  result:SetPoint("TOPLEFT", scroll, "BOTTOMLEFT", 0, -8)
  result:SetPoint("RIGHT", -16, 0)
  result:SetJustifyH("LEFT")
  result:SetJustifyV("TOP")
  result:SetHeight(60)

  importButton = ns.Skin.Button(ns.Skin.Create("Button", "FieldGuideImportButton", frame, ns.Skin.TEMPLATES.Button))
  importButton:SetSize(120, 24)
  importButton:SetPoint("BOTTOMRIGHT", -22, 12)
  importButton:SetText(L.IMPORT_BUTTON)
  importButton:SetScript("OnClick", import)

  -- Optional display name for the guide (ADR 0003: identity stays URL + Variant).
  nameBox = ns.Skin.Input(ns.Skin.Create("EditBox", "FieldGuideImportNameBox", frame, ns.Skin.TEMPLATES.Input))
  -- Its own row above the buttons, label on the left, field filling the rest.
  nameBox:SetHeight(22)
  nameBox:SetPoint("BOTTOMLEFT", 132, 46)
  nameBox:SetPoint("BOTTOMRIGHT", -18, 46)
  nameBox:SetAutoFocus(false)
  nameBox:SetMaxLetters(60)
  nameBox:SetScript("OnEscapePressed", function() frame:Hide() end)
  nameBox:SetScript("OnEnterPressed", import)
  local nameLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  nameLabel:SetPoint("RIGHT", nameBox, "LEFT", -10, 0)
  nameLabel:SetJustifyH("RIGHT")
  nameLabel:SetText(L.IMPORT_NAME)

  local prompt = ns.Skin.Button(ns.Skin.Create("Button", "FieldGuideImportPromptButton", frame, ns.Skin.TEMPLATES.Button))
  prompt:SetSize(120, 24)
  prompt:SetPoint("BOTTOMLEFT", 16, 12)
  prompt:SetText(L.PROMPT_BUTTON)
  prompt:SetScript("OnClick", function() ns.CopyBox.ShowText(L.PROMPT_TITLE, ns.AIPrompt.TEXT) end)
  addGrip()
end

-- key (optional): the library guide to edit (Edit button). Its Guide Import
-- is filled in to change in place, or to replace with a newly pasted one.
function ImportBox.Show(key)
  if not frame then create() end
  local target = key and ns.library:Get(key)
  replaceKey = target and key or nil
  if frame.TitleText then frame.TitleText:SetText(target and L.UPDATE_TITLE or L.IMPORT_TITLE) end
  hint:SetText(target and L.UPDATE_HINT:format((ns.Library.DisplayName(target):gsub("|", "||")))
    or L.IMPORT_HINT)
  importButton:SetText(target and L.SAVE or L.IMPORT_BUTTON)
  if target or filled then
    -- A plain import after Edit starts empty, not with the edited guide.
    edit:SetText(target and (ns.ImportParser.Write(target):gsub("|", "||")) or "")
    edit:SetCursorPosition(0)
    scroll:SetVerticalScroll(0)
  end
  filled = target ~= nil
  result:SetText("")
  frame:Show()
  edit:SetFocus()
end
