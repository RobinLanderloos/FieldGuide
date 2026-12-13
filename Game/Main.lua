-- Loads the saved variables and builds the library once they are restored.
local addonName, ns = ...

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, name)
  if name ~= addonName then return end
  FieldGuideDB = FieldGuideDB or {}
  -- No saved table yet: the addon has never run on this character (a new
  -- character). Once saved, even empty, the table is there on every later login.
  local newCharacter = FieldGuideCharDB == nil
  FieldGuideCharDB = FieldGuideCharDB or {}
  ns.library = ns.Library.New(FieldGuideDB, FieldGuideCharDB)
  self:UnregisterEvent("ADDON_LOADED")
  self:RegisterEvent("PLAYER_LOGIN")
  self:SetScript("OnEvent", function()
    -- Remember the spec group, or follow a switch made while logged out.
    ns.DualSpec.Enter(false)
    ns.Pin.Restore()
    -- Offer the Import box once, on a new character's first login.
    if newCharacter and not ns.library:Active() then ns.ImportBox.Show() end
  end)
end)
