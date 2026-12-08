--!strict
-- Markdown read into blocks, for what draws a file as it reads: the note
-- organism (organisms/note.luau) and the release notes the settings cell
-- shows after an update (services/news.luau). Taken out of the note on
-- 2026-12-08, unchanged but for one thing: an indented line under a list
-- item, with no blank line between, goes on in that item, as GitHub reads it.
local typography = require("core/typography")

local M = {}

-- A line's marks taken out and kept as stretches of its text: links to
-- their words, then code, bold, italic and struck words, one inside another
-- as the line nests them. Returns the text and its stretches, characters
-- counted from 1 ({ from, to, bold, italic, code, strike }).
local MARKS = {
    { open = "`", style = "code", raw = true },
    { open = "**", style = "bold" },
    { open = "__", style = "bold", word = true },
    { open = "~~", style = "strike" },
    { open = "*", style = "italic" },
    { open = "_", style = "italic", word = true },
}
function M.styled(text: string): (string, { any })
    text = string.gsub(text, "%[%[([^%]|]+)|([^%]]+)%]%]", "%2")
    text = string.gsub(text, "%[%[([^%]]+)%]%]", "%1")
    text = string.gsub(text, "!?%[([^%]]*)%]%([^)]*%)", "%1")
    local out, runs, count = {}, {}, 0
    local function emit(piece: string)
        table.insert(out, piece)
        count += utf8.len(piece) or #piece
    end
    local function scan(line: string)
        local i, plain = 1, 1
        while i <= #line do
            local found = false
            for _, mark in MARKS do
                local open = mark.open
                if string.sub(line, i, i + #open - 1) ~= open then continue end
                local first = string.sub(line, i + #open, i + #open)
                if first == "" or string.match(first, "%s") or (not mark.raw and first == string.sub(open, 1, 1)) then continue end
                if mark.word and i > 1 and string.match(string.sub(line, i - 1, i - 1), "[%w]") then continue end
                local close = string.find(line, open, i + #open + 1, true)
                if not close then continue end
                if plain < i then emit(string.sub(line, plain, i - 1)) end
                local inner = string.sub(line, i + #open, close - 1)
                local run = { from = count + 1 }
                run[mark.style] = true
                table.insert(runs, run)
                if mark.raw then emit(inner) else scan(inner) end
                run.to = count
                i = close + #open
                plain = i
                found = true
                break
            end
            if not found then i += 1 end
        end
        if plain <= #line then emit(string.sub(line, plain)) end
    end
    scan(text)
    return table.concat(out), runs
end

-- The blocks of a text: `text` (a paragraph), `heading` (with its depth),
-- `item` (a list's, with its mark and depth), `quote`, `code` and `rule`,
-- each with the source lines it took. A first `#` heading before anything
-- else is the title, not a block; front matter between `---` lines is
-- skipped. At most `at_most` lines are read, and `unread` says how many
-- were left.
function M.parse(source: string, at_most: number?): any
    local lines = string.split(source, "\n")
    local total = #lines
    local n = math.min(#lines, at_most or #lines)
    local blocks, title = {}, ""
    local i = 1
    if lines[1] and string.match(lines[1], "^%s*%-%-%-%s*$") then
        for j = 2, n do
            if string.match(lines[j], "^%s*%-%-%-%s*$") then
                i = j + 1
                break
            end
        end
    end
    local paragraph = {}
    -- The item a following indented line goes on in: only right under it.
    local open_item: any = nil
    local function flush()
        if #paragraph > 0 then
            local text, runs = M.styled(table.concat(paragraph, " "))
            table.insert(blocks, { kind = "text", text = text, runs = runs, lines = #paragraph })
        end
        paragraph = {}
    end
    while i <= n do
        local line = string.gsub(lines[i], "%s+$", "")
        local trimmed = string.match(line, "^%s*(.-)$") or ""
        local continued = open_item
        open_item = nil
        if trimmed == "" then
            flush()
        elseif string.sub(trimmed, 1, 3) == "```" then
            flush()
            local code = {}
            i += 1
            while i <= n and string.sub(string.match(lines[i], "^%s*(.-)$") or "", 1, 3) ~= "```" do
                table.insert(code, lines[i])
                i += 1
            end
            table.insert(blocks, { kind = "code", text = table.concat(code, "\n"), lines = #code + 2 })
        elseif string.match(trimmed, "^#+%s") then
            flush()
            local hashes, rest = string.match(trimmed, "^(#+)%s+(.*)$")
            local text, runs = M.styled(rest)
            if #hashes == 1 and title == "" and #blocks == 0 then
                title = text
            else
                table.insert(blocks, { kind = "heading", text = text, runs = runs, depth = #hashes, lines = 1 })
            end
        elseif string.match(trimmed, "^%-%-%-+$") or string.match(trimmed, "^%*%*%*+$") or string.match(trimmed, "^___+$") then
            flush()
            table.insert(blocks, { kind = "rule", lines = 1 })
        elseif string.match(line, "^%s*[-*+]%s+") or string.match(line, "^%s*%d+[.)]%s+") then
            flush()
            local lead = string.match(line, "^(%s*)") or ""
            lead = string.gsub(lead, "\t", "    ")
            local body = string.match(line, "^%s*[-*+]%s+(.*)$") or string.match(line, "^%s*%d+[.)]%s+(.*)$") or ""
            local mark = "node"
            local box, rest = string.match(body, "^%[([ xX])%]%s+(.*)$")
            if box then
                mark = if box == " " then "open" else "done"
                body = rest
            end
            local text, runs = M.styled(body)
            open_item = { kind = "item", text = text, source = body, runs = runs, mark = mark, depth = math.min(#lead // 2, 4), lines = 1 }
            table.insert(blocks, open_item)
        elseif string.sub(trimmed, 1, 1) == ">" then
            flush()
            local text, runs = M.styled((string.gsub(trimmed, "^>%s?", "")))
            table.insert(blocks, { kind = "quote", text = text, runs = runs, lines = 1 })
        elseif continued and string.match(line, "^%s") then
            continued.source ..= " " .. trimmed
            continued.text, continued.runs = M.styled(continued.source)
            continued.lines += 1
            open_item = continued
        else
            table.insert(paragraph, trimmed)
        end
        i += 1
    end
    flush()
    return { title = title, blocks = blocks, unread = math.max(0, total - n) }
end

-- A block's stretches as a text node takes them: code in the technical
-- face at `code_size`.
function M.runs(b: any, code_size: number): { any }
    local out = {}
    for _, r in b.runs or {} do
        if r.to < r.from then continue end
        table.insert(out, {
            from = r.from, to = r.to,
            weight = if r.bold then 700 else nil,
            italic = if r.italic then true else nil,
            font = if r.code then typography.technical() else nil,
            size = if r.code then code_size else nil,
            strike = r.strike,
        })
    end
    return out
end

return M
