local _, NS = ...
-- modules/Drafts.lua: NS.Drafts, what the player typed about a person and has not saved yet: a note, and a tag with
-- its tone. Session memory alone, gone at a logout or a /reload.
--
-- BY PERSON, NOT BY PLACE. The window card, the full card and the party summary read the same text, so a note begun
-- in one is there in the others. `notes` and `tags` are the tables the save boxes keep their unsaved text in
-- (LibKa0s-Widgets-1.0's SaveBox, `opts.drafts`), by Drafts.Slot.
--
-- A SLOT names the history too. Test mode and a simulation bring people of their own, and the same key names
-- another person there, so the key alone could hand text to somebody else. What was typed in a pretend history
-- goes with it (DropWorld).
--
-- THE LINE THAT ADDS A TAG is open for a person while they have a tag being typed, or since "+ tag" was pressed.
-- LeaveTag shuts one with no words in it.
--
-- A NEW TAG is green for NEW_SECS on every card and row that shows it (IsNew).
--
-- LOAD ORDER. Conventional but for modules/CardView.lua, modules/Card.lua and modules/PartySummary.lua, which read
-- NS.Drafts at FILE SCOPE.

NS.Drafts = NS.Drafts or {}
local D = NS.Drafts

D.notes, D.tags = {}, {}
D.NEW_SECS = 2

local open, tones, new = {}, {}, {}
local ids, last = setmetatable({}, { __mode = "k" }), 0   -- a number for each history seen

local trim = NS.Shared.Trim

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

--- Whether something typed about `key` is not saved, `note` being the stored one.
--- @param key string
--- @param note string|nil
--- @return boolean
function D.Unsaved(key, note)
    local slot = D.Slot(key)
    if not slot then return false end
    local typed, tag = D.notes[slot], D.tags[slot]
    return (typed ~= nil and trim(typed) ~= trim(note or "")) or (tag ~= nil and trim(tag) ~= "")
end

--- Whether a save meant for `slot`, `key`'s when their box was painted, may go on: not once another history came
--- under the box. A refusal has its debug line, `what` ("note", "tag") and never the words.
--- @param slot string|nil
--- @param key string
--- @param what string
--- @return boolean
function D.MaySave(slot, key, what)
    if slot and slot == D.Slot(key) then return true end
    NS.Debug("Store", "%s on %s not saved: another history is in view", what, key)
    return false
end

local function count(bag)
    local n = 0
    for _ in pairs(bag) do n = n + 1 end
    return n
end

--- How many notes and how many tags are typed and not saved, whichever history they are for (a box keeps none that
--- is what is stored).
--- @return number, number
function D.Counts() return count(D.notes), count(D.tags) end

-- ── a tag being typed ───────────────────────────────────────────────────────────────────────

--- @param key string
--- @return boolean
function D.TagOpen(key)
    local slot = D.Slot(key)
    return slot ~= nil and (open[slot] == true or D.tags[slot] ~= nil)
end

function D.OpenTag(key)
    local slot = D.Slot(key)
    if slot then open[slot] = true end
end

--- The tag was added or taken back: its words, its tone and the line go.
function D.CloseTag(key)
    local slot = D.Slot(key)
    if slot then open[slot], tones[slot], D.tags[slot] = nil, nil, nil end
end

--- The place that shows `key` goes: a line with no words in it is shut.
function D.LeaveTag(key)
    local slot = D.Slot(key)
    if slot and D.tags[slot] == nil then D.CloseTag(key) end
end

--- @return string
function D.Tone(key) return tones[D.Slot(key) or false] or "good" end

function D.SetTone(key, tone)
    local slot = D.Slot(key)
    if slot then tones[slot] = tone end
end

-- ── a tag just added ────────────────────────────────────────────────────────────────────────

--- `key`'s tag number `index`, `text`, is new: green for NEW_SECS. With no `text` none of theirs is (a refused one).
--- @param key string
--- @param text string|nil
--- @param index number|nil
function D.MarkNew(key, text, index)
    local slot = D.Slot(key)
    if not slot then return end
    if not text then
        new[slot] = nil
        return
    end
    local mark = { text = text, index = index, till = GetTime() + D.NEW_SECS }
    new[slot] = mark
    NS.addon:ScheduleTimer(function()
        if new[slot] ~= mark then return end
        new[slot] = nil
        NS.CardView.FlashTags()
    end, D.NEW_SECS)
end

-- By its number too: another tag may have the same words.
local function isMarked(mark, tag) return tag.index == mark.index and tag.text == mark.text end

--- Whether `tag` (one of CardData's, or the chip that stands for those of `tag.all` past `tag.shown`) is, or holds,
--- `key`'s new one.
--- @param key string
--- @param tag table
--- @return boolean
function D.IsNew(key, tag)
    local mark = next(new) and new[D.Slot(key) or false]
    if not mark or GetTime() >= mark.till then return false end
    if not tag.all then return isMarked(mark, tag) end
    for i = tag.shown + 1, #tag.all do
        if isMarked(mark, tag.all[i]) then return true end
    end
    return false
end

-- ── what goes ───────────────────────────────────────────────────────────────────────────────

--- Forget what was typed about `key` (Forget player): text saved after it would bring the person back.
--- @param key string
function D.Drop(key)
    local slot = D.Slot(key)
    if not slot then return end
    D.notes[slot], new[slot] = nil, nil
    D.CloseTag(key)
end

--- The history in view is about to go for good: what was typed over it goes too.
function D.DropWorld()
    local own = prefix()
    for _, bag in ipairs({ D.notes, D.tags, open, tones, new }) do
        for slot in pairs(bag) do
            if slot:sub(1, #own) == own then bag[slot] = nil end
        end
    end
end
