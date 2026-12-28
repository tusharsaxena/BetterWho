local addonName, NS = ...
-- core/Bus.lua — every message name, declared once (architecture-§4), and the bus record that
-- stands subscriptions down and back up with the addon (LibKa0s-Bus-1.0).
--
-- A misspelled literal is a message nobody receives and nothing goes red; through these constants
-- the same typo is a nil name, and the Catalog makes a publisher's typo raise too.

local Bus = LibStub and LibStub("LibKa0s-Bus-1.0", true)
if not Bus then
    -- Degrade, never error: a target stub with the library table's surface. It keeps its targets,
    -- so the stand-down still takes every event and message down (slash-commands-§7, review
    -- F-010); the degraded load re-registers nothing on stand-up (a /reload brings it back).
    Bus = {
        New = function(_, d)
            local targets = {}
            return {
                name = d and d.name,
                NewTarget = function()
                    local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
                    if not AceEvent then return nil end
                    local t = {}
                    AceEvent:Embed(t)
                    targets[#targets + 1] = t
                    return t
                end,
                StandDown = function()
                    for _, t in ipairs(targets) do
                        t:UnregisterAllEvents()
                        t:UnregisterAllMessages()
                    end
                    return #targets
                end,
                StandUp   = function() return 0, {} end,
            }
        end,
        Catalog = function(_, messages) return messages end,
    }
end
NS.__busLib = Bus   -- the surface-parity case reads the stub through this

-- The one publisher target (SendMessage fans out to every receiver).
NS.bus = NS.bus or {}
LibStub("AceEvent-3.0"):Embed(NS.bus)

-- Every consumer registers on its OWN target from here (CallbackHandler keys by message+target).
NS.busRecord = Bus:New{ name = addonName, isDown = function() return NS.IsStoodDown() end }
function NS.NewBusTarget() return NS.busRecord:NewTarget() end
function NS.BusStandDown() return NS.busRecord:StandDown() end
function NS.BusStandUp()
    local replayed, rejected = NS.busRecord:StandUp()
    if #rejected > 0 and NS.State.debug then NS.Debug("Bus", "rejected on stand-up: %s", table.concat(rejected, ", ")) end
    return replayed
end

-- <Event> is PascalCase and names what happened (naming-cheatsheet). Senders and payloads:
NS.MSG = Bus.Catalog(addonName, {
    -- modules/Groups.lua after a roster pass that knew who is in the group. Payload: none; Groups.Open() lists them.
    GROUP_SYNCED = "Ka0s_BetterWho_GroupSynced",
    -- core/BetterWho.lua NS.ToggleTestMode and the combat end of test mode. Payload: on (boolean).
    TEST_MODE_CHANGED = "Ka0s_BetterWho_TestModeChanged",
    -- modules/Store.lua on any change to a person (a sighting, a dedupe's lastSeen, a note, a tag,
    -- contact, forget). Payload: key (string), or nil when many people changed at once (prune, purge).
    PERSON_UPDATED = "Ka0s_BetterWho_PersonUpdated",
    -- modules/WhoRunner.lua after each /who send, reply and timeout, a search held for the gap, and each step of the
    -- guild list's. Payload: i (queries sent), n
    -- (queries known so far), found (people merged).
    WHO_PROGRESS = "Ka0s_BetterWho_WhoProgress",
    -- modules/WhoRunner.lua after each reply is merged into the results. No payload.
    WHO_RESULTS = "Ka0s_BetterWho_WhoResults",
    -- modules/WhoRunner.lua when the search runs out of queries or is stopped. Payload: floorHit
    -- (boolean: a query still at the cap could not be split further).
    WHO_DONE = "Ka0s_BetterWho_WhoDone",
    -- modules/PersonFacts.lua when the counts over everyone (the item levels by level, the members met by guild) are
    -- ready to answer. No payload.
    FACTS_READY = "Ka0s_BetterWho_FactsReady",
})
