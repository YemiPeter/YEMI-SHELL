-- ═════════════════════════════════════════════════════════════════════════════
-- Hyprland Lua config linter — dry-runs every module under a stubbed hl.* API
-- ═════════════════════════════════════════════════════════════════════════════
-- WHY
--   Hyprland 0.56/0.57 use the Lua entrypoint (hyprland.lua) and abort on the
--   FIRST error, so a single bad value breaks the whole config — no binds, no
--   rules, no autostart. `hyprctl configerrors` only shows what a reload
--   already hit, so mistakes go unnoticed until then. This catches them first.
--
-- WHAT IT CHECKS
--   * syntax + runtime errors, module by module, under LuaJIT — the same engine
--     Hyprland embeds, so the dialect matches exactly
--   * every hl.* argument for nil: the signature of an unquoted value such as
--     hl.env("XCURSOR_THEME", Adwaita), which parses but evaluates to nil
--   * the hl.* API surface the config actually calls (printed as an inventory)
--
-- USAGE
--   luajit ~/.config/hypr/scripts/lint-config.lua
--   Prints PASS/FAIL, exits non-zero on failure (usable from install.sh).
-- ═════════════════════════════════════════════════════════════════════════════

local home = os.getenv("RICE_HOME")
local confDir = (home and (home .. "/hypr")) or ((os.getenv("HOME") or "") .. "/.config/hypr")

package.path = confDir .. '/?.lua;' .. confDir .. '/?/init.lua;' .. package.path

local calls = {}
local makeStub
local depth = 0
local function callStub(path, ...)
    local n = select('#', ...)
    for i = 1, n do
        if select(i, ...) == nil then
            error(("[lint] hl.%s: argument #%d is nil (unquoted value -> undefined global?)"):format(path, i), 2)
        end
    end
    calls[path] = (calls[path] or 0) + 1
    for i = 1, n do
        if type(select(i, ...)) == 'function' then   -- e.g. hl.on(event, cb): run cb
            depth = depth + 1
            local ok, e = pcall(select(i, ...))
            depth = depth - 1
            if not ok then error(e, 0) end
        end
    end
    return makeStub(path)
end
makeStub = function(path)
    if depth > 12 then return nil end
    return setmetatable({}, {
        __call  = function(_, ...) return callStub(path, ...) end,
        __index = function(_, k) return makeStub(path .. '.' .. k) end,
    })
end
hl = makeStub('hl')

local realRequire = require
require = function(name)
    local ok, r = pcall(realRequire, name)
    if not ok then error(r, 0) end
    print('  required: ' .. name)
    return r
end

local ok, err = xpcall(function() require('hyprland') end, function(e) return e end)
if not ok then
    io.stderr:write('FAIL: ' .. tostring(err) .. '\n')
    os.exit(1)
end

local names = {}
for k in pairs(calls) do names[#names + 1] = k end
table.sort(names)
print('PASS: config dry-runs clean under LuaJIT')
for _, k in ipairs(names) do print(('  %-26s x%d'):format(k, calls[k])) end
