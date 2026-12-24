-- tests/prose_waivers.lua — what the kit's US-English gate MUST NOT correct here (localization-§5).
-- Read by tests/_kit/test_prose.lua; nothing loads this file in the client. Per FILE and per WORD,
-- each entry with its reason.
return {
    waived = {
        -- The library's icon is `libs/LibKa0s/media/icons/minimise.tga`, cataloged as `minimise`: the
        -- CLAUDE.md `LibKa0s icons:` line must name the catalog key so the prune keeps the file. The
        -- library's spelling, not ours.
        ["CLAUDE.md"] = { minimis = true },
    },
}
