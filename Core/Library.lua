-- The account-wide guide library and each character's active guide, kept in
-- plain saved-variable tables. Pure Lua: no game calls.
local addonName, ns = ...

local Library = {}
Library.__index = Library
ns.Library = Library

-- A Guide is identified by Source page URL + Variant (ADR 0003).
function Library.Key(guide)
  return guide.url .. "#" .. guide.variant
end

-- db: account-wide saved table; char: per-character saved table.
function Library.New(db, char)
  db.guides = db.guides or {}
  return setmetatable({ db = db, char = char }, Library)
end

-- The name shown for a guide: the player's custom name, else its title.
function Library.DisplayName(guide)
  return guide.customName or guide.title
end

local function applyName(guide, customName, previous)
  customName = customName and customName:match("^%s*(.-)%s*$")
  if customName and customName ~= "" then
    guide.customName = customName
  elseif previous then
    guide.customName = previous.customName
  end
end

-- Returns key, "added" | "updated", previous guide (when updated).
-- customName (optional) is a display name; blank keeps the previous one.
function Library:Add(guide, customName)
  local key = Library.Key(guide)
  local previous = self.db.guides[key]
  applyName(guide, customName, previous)
  self.db.guides[key] = guide
  self:setActive(key)
  return key, previous and "updated" or "added", previous
end

-- Stores guide in place of the guide at oldKey, even when its Source page or
-- Variant changed (an updated guide). Characters that had the old guide active
-- or pinned follow it (db.moved). Returns like Add.
function Library:Replace(oldKey, guide, customName)
  local previous = self.db.guides[oldKey]
  if not previous then return self:Add(guide, customName) end
  local key = Library.Key(guide)
  if key ~= oldKey then
    self.db.guides[oldKey] = nil
    self.db.moved = self.db.moved or {}
    self.db.moved[key] = nil
    self.db.moved[oldKey] = key
  end
  applyName(guide, customName, previous)
  self.db.guides[key] = guide
  self:follow()
  self:setActive(key)
  return key, "updated", previous
end

-- Where a guide went after updates (nil when it is gone).
function Library:resolve(key)
  local moved, steps = self.db.moved or {}, 0
  while key and not self.db.guides[key] and steps < 50 do
    key, steps = moved[key], steps + 1
  end
  return key and self.db.guides[key] and key or nil
end

-- Points this character's active guide and Pin at updated guides.
function Library:follow()
  local active = self.char.active
  if not active or self.db.guides[active] then return end
  local key = self:resolve(active)
  if not key then return end
  self.char.active = key
  local pin = self.char.pin
  if pin and pin.guide == active then pin.guide = key end
end

function Library:Get(key)
  return self.db.guides[key]
end

function Library:Active()
  self:follow()
  return self.char.active and self.db.guides[self.char.active] or nil
end

function Library:setActive(key)
  if self.char.active ~= key and self.char.pin then
    self.char.pin.guide, self.char.pin.section = nil, nil
  end
  self.char.active = key
  self:remember(key)
end

function Library:SetActive(key)
  if key == nil or self.db.guides[key] then self:setActive(key) end
end

function Library:Delete(key)
  self.db.guides[key] = nil
  for from, to in pairs(self.db.moved or {}) do
    if to == key then self.db.moved[from] = nil end
  end
  if self.char.active == key then self.char.active = nil end
  for _, link in pairs(self.char.specs or {}) do
    if link.guide == key then link.guide, link.section = nil, nil end
  end
end

-- Entries { key, guide }: guides of firstClass first, then by title and Variant.
function Library:List(firstClass)
  local list = {}
  for key, guide in pairs(self.db.guides) do list[#list + 1] = { key = key, guide = guide } end
  table.sort(list, function(a, b)
    local ga, gb = a.guide, b.guide
    local fa, fb = ga.class == firstClass, gb.class == firstClass
    if fa ~= fb then return fa end
    local na, nb = Library.DisplayName(ga), Library.DisplayName(gb)
    if na ~= nb then return na < nb end
    return ga.variant < gb.variant
  end)
  return list
end

-- The Pin (per character): one section of the active guide, by title, so it
-- survives re-importing the guide. Choosing another guide drops it.
function Library:Pin(sectionTitle)
  local state = self:PinState()
  state.guide, state.section = self.char.active, sectionTitle
end

function Library:Pinned()
  local state, guide = self:PinState(), self:Active()
  if not guide or state.guide ~= self.char.active then return nil end
  for _, section in ipairs(guide.sections) do
    if section.title == state.section then return section end
  end
end

-- Saved frame state of the Pin: shown, nextLine, position, size.
function Library:PinState()
  self.char.pin = self.char.pin or {}
  return self.char.pin
end

-- The library grouped by class: { { class, entries = { {key, guide}, ... } } },
-- firstClass first, then the other classes alphabetically. Entries within a
-- class are ordered as in List.
function Library:Groups(firstClass)
  local groups, byClass = {}, {}
  for _, entry in ipairs(self:List(firstClass)) do
    local class = entry.guide.class
    local group = byClass[class]
    if not group then
      group = { class = class, entries = {} }
      byClass[class] = group
      groups[#groups + 1] = group
    end
    group.entries[#group.entries + 1] = entry
  end
  table.sort(groups, function(a, b)
    if (a.class == firstClass) ~= (b.class == firstClass) then return a.class == firstClass end
    return a.class < b.class
  end)
  return groups
end

-- Sets a guide's custom name; a blank name goes back to the guide's title.
function Library:Rename(key, name)
  local guide = self.db.guides[key]
  if not guide then return end
  name = name and name:match("^%s*(.-)%s*$") or ""
  guide.customName = name ~= "" and name or nil
end

-- Dual spec (per character): each spec group (1 or 2) remembers the last
-- guide used in it and the Section it had pinned; switching back brings both
-- back. char.specs[group] = { guide = key, section = title },
-- char.specGroup = the group the character is in.
function Library:specs()
  self.char.specs = self.char.specs or {}
  return self.char.specs
end

-- The key of the guide last used in a spec group (follows updated guides).
function Library:SpecGuide(group)
  local link = self:specs()[group]
  local key = link and self:resolve(link.guide)
  if link then link.guide = key end
  return key
end

-- { [group] = true } for each spec group whose guide is the one at key.
function Library:SpecsOf(key)
  local groups = {}
  for group in pairs(self:specs()) do
    if self:SpecGuide(group) == key then groups[group] = true end
  end
  return groups
end

-- Records key as the current spec group's guide (keeps its pinned Section
-- when the guide is the same).
function Library:remember(key)
  local group = self.char.specGroup
  if not group then return end
  local specs = self:specs()
  if not key then specs[group] = nil
  elseif not specs[group] or specs[group].guide ~= key then specs[group] = { guide = key } end
end

-- Called with the character's spec group at login and on every switch.
-- Saves the Pin's Section for the group left, then makes the entered group's
-- guide active and restores its Section. A group with no guide yet takes the
-- one in use. Returns true when the active guide or the Pin changed.
function Library:EnterSpec(group)
  local from = self.char.specGroup
  self.char.specGroup = group
  local active = self:Active() and self.char.active
  if from == group then return false end
  local specs, pin = self:specs(), self:PinState()
  if from and specs[from] and self:SpecGuide(from) == active then
    specs[from].section = pin.guide == active and pin.section or nil
  end
  local key = self:SpecGuide(group)
  if not key then
    self:remember(active)
    return false
  end
  local section = specs[group].section
  self:setActive(key)
  if from == nil then return false end
  pin.guide, pin.section = key, section
  return true
end
