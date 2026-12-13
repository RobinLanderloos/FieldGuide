-- Dual spec: each spec group remembers the last Guide used in it, which comes
-- back when the character switches to that group (Library:EnterSpec). On WoW
-- Forever, C_SpecializationInfo.GetActiveSpecGroup() reads 1 or 2 and a switch
-- fires ACTIVE_TALENT_GROUP_CHANGED (as EllesmereUI reads them).
local addonName, ns = ...

local DualSpec = {}
ns.DualSpec = DualSpec

local L = ns.L

-- The character's active spec group (1 or 2), or nil when the client has none.
function DualSpec.Group()
  local SI = C_SpecializationInfo
  local group = SI and SI.GetActiveSpecGroup and SI.GetActiveSpecGroup()
  return tonumber(group)
end

-- True once the character has learned dual spec.
function DualSpec.Learned()
  local count = GetNumSpecGroups and GetNumSpecGroups()
  return (tonumber(count) or 1) >= 2
end

local function refresh()
  if ns.GuideWindow then ns.GuideWindow.Refresh() end
  if ns.Pin then ns.Pin.Refresh() end
end

-- Records the current spec group; after a switch, brings back its guide.
function DualSpec.Enter(announce)
  local group = DualSpec.Group()
  if not (group and ns.library) then return end
  if ns.library:EnterSpec(group) then
    refresh()
    local guide = ns.library:Active()
    if announce and guide then
      print(("|cff40c0ffFieldGuide:|r " .. L.SPEC_SWITCHED):format(group,
        (ns.Library.DisplayName(guide):gsub("|", "||")), (guide.variant:gsub("|", "||"))))
    end
  end
end

-- Runs before the other talent listeners (this file loads right after
-- Talents.lua), so they redraw with the new guide already active.
ns.Talents.OnChange(function(event)
  if event == "ACTIVE_TALENT_GROUP_CHANGED" then DualSpec.Enter(true) end
end)
