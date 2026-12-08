--!strict
-- The sheet over every other monitor while a cell is open
-- (structure/InputSurface.qml). The membrane holding the open cell catches
-- on its own output; on the others this does, so a press anywhere closes
-- the cell, and Escape reaches it wherever the keyboard is.
--
-- It catches everything on its output except what the shell's other
-- surfaces there take: Genoma cuts those out of a catching surface's input,
-- so a press on another membrane's cell still reaches that cell.
local g = require("@genoma")
local focus = require("structure/focus")

local M = {}

function M.node(output: string, size: { width: number, height: number }): any
    -- Not while the cell open lets presses through to what is under it.
    local function catching(): boolean
        if not focus.any_open() or focus.output() == output then return false end
        local open = focus.open_cell()
        return not (open and open.spec and open.spec.passes_presses)
    end
    return g.box {
        width = size.width,
        height = size.height,
        g.box {
            overlay = true,
            attach = "corner",
            width = size.width,
            height = size.height,
            present = catching,
            catch = catching,
            -- The press is the moment the attention moved: the cell closes
            -- then, not on release.
            on_press = function() focus.dismiss() end,
            on_key = function(name: string, text: string?, mods: any) focus.key(name, text, mods) end,
        },
        -- For the moment a cell that comes to the pointer is looking for it:
        -- the whole screen takes input, and niri says where the pointer is
        -- by entering it (structure/focus.luau, `seek`).
        g.box {
            overlay = true,
            attach = "corner",
            width = size.width,
            height = size.height,
            present = focus.seeking,
            on_move = function(x: number, y: number) focus.found(output, x, y) end,
        },
    }
end

return M
