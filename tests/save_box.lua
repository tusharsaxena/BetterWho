-- tests/save_box.lua: the player's hands on a save box (NS.MakeSaveBox) for the suites. The mock's edit box fires no
-- script of its own, so each act here fires what the client fires for it.
local W = _G.BW_TEST.mocks.LibStub("LibKa0s-Widgets-1.0")
local X = {}

--- Click into `box` and type `text`, which takes the place of what was there.
function X.type(box, text)
    box:SetFocus()
    box:SetText(text)
    box:__fire("OnTextChanged", true)
end

-- Each of these may set the text, and the client then says so.
local function told(box) box:__fire("OnTextChanged", false) end
function X.enter(box) box:__fire("OnEnterPressed") told(box) end
function X.escape(box) box:__fire("OnEscapePressed") told(box) end
function X.save(box) box.save:__fire("OnClick", "LeftButton") told(box) end

--- Click somewhere else.
function X.leave(box)
    box:ClearFocus()
    box:__fire("OnEditFocusLost")
end

--- "empty", "unsaved", "justSaved" or "saved".
function X.state(box) return W.SaveBoxState(box) end

return X
