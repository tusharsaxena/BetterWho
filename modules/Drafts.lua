local _, NS = ...
-- modules/Drafts.lua: NS.Drafts, what the player typed about a person and has not saved yet: a note.
-- Session memory alone, gone at a logout or a /reload.
--
-- BY PERSON, NOT BY PLACE. The window card, the full card and the party summary read the same text, so a note begun
-- in one is there in the others. `notes` is the table the save boxes keep their unsaved text in
-- (LibKa0s-Widgets-1.0's SaveBox, `opts.drafts`), by Drafts.Slot.
--
-- A SLOT names the history too. Test mode and a simulation bring people of their own, and the same key names
-- another person there, so the key alone could hand text to somebody else. What was typed in a pretend history
-- goes with it (DropWorld).
--
-- LOAD ORDER. Conventional but for modules/CardView.lua, which reads NS.Drafts at FILE SCOPE.

NS.Drafts = NS.Drafts or {}
local D = NS.Drafts

D.notes = {}

local ids, last = setmetatable({}, { __mode = "k" }), 0   -- a number for each history seen

local function prefix()
    local world = NS.Store.World()
    if not ids[world] then
        last = last + 1
        ids[world] = last
    end
    return ids[world] .. "|"
end

--- Where `key`'s unsaved text is kept: the person, in the history in view. Nil for a name that cannot be read.
--- @param key string|nil
--- @return string|nil
function D.Slot(key)
    if NS.Compat.IsSecret(key) or type(key) ~= "string" then return nil end
    return prefix() .. key
end

--- Forget what was typed about `key` (Forget player): text saved after it would bring the person back.
--- @param key string
function D.Drop(key)
    local slot = D.Slot(key)
    if slot then D.notes[slot] = nil end
end

--- The history in view is about to go for good: what was typed over it goes too.
function D.DropWorld()
    local own = prefix()
    for slot in pairs(D.notes) do
        if slot:sub(1, #own) == own then D.notes[slot] = nil end
    end
end
