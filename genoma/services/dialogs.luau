--!strict
-- Programs' Open and Save dialogs: Rizoma's, when Rizoma is installed.
--
-- At each login (a Bioma started, not a reload) `rizoma --portal-auto`
-- makes Rizoma the portal's file chooser, unless the person switched it off
-- in Rizoma (View → Dialogs, or `rizoma --portal-off`), which Rizoma
-- remembers; it does nothing when Rizoma already is. While it is,
-- scripts/launch starts programs through the portal. Rizoma does the
-- writing: what the portal's files become, and how they go back, are its own
-- (Akusen's choice, 2026-12-14, over a switch left for each person to find).
--
-- A Rizoma older than 1.2.0 has no --portal-auto and would open it as a
-- file, in a window: its launcher is read for the option first.
local g = require("@genoma")

local M = {}

local asked = g.state("dialogs.asked", false)

function M.start()
    if asked.value then return end
    asked.value = true
    g.process {
        command = {
            "sh", "-c",
            'r=$(command -v rizoma) && grep -q -e "--portal-auto)" "$r" && exec "$r" --portal-auto',
        },
    }
end

return M
