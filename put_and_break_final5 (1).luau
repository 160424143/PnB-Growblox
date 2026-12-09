-- =========================================================================
-- 🧱 PUT & BREAK (PnB) & AUTO CLAIM SCRIPT (PRO V7.1 - CLEAN & PURE ENGINE)
-- Game: Growblox (Place ID: 112863874972771)
-- Fitur: Auto Put & Break (1-Tile & 2-Far), 100% Native Drop Collection (Zero-Teleport / Zero-Jitter),
--        Auto Drop Seed Presisi Floating Item, Auto Restock Balok & Return to Stand Pos,
--        Filter Suara Alami (Bungkam Suara Besi/Bedrock & Play Suara Put Balok), Anti-Staff Guard
-- =========================================================================

-- 🛡️ AutoExec Safety Guard: Tunggu game siap & pastikan berada di game Growblox
if not game:IsLoaded() then
    game.Loaded:Wait()
end
if game.PlaceId ~= 112863874972771 then
    return
end

local set_id = (setthreadidentity or setidentity or function(_) end) :: any
local function elevate()
    pcall(set_id, 7)
end
elevate()

local genv = getgenv() :: any
if genv.PnB_Cleanup then
    pcall(genv.PnB_Cleanup)
elseif shared.PnB_Cleanup then
    pcall(shared.PnB_Cleanup)
end

-- 🧹 Bersihkan GUI lama yang mungkin masih menempel di CoreGui / PlayerGui
pcall(function()
    local CoreGui = game:GetService("CoreGui")
    local lp = game:GetService("Players").LocalPlayer or game:GetService("Players"):GetPlayers()[1]
    local pGui = lp and lp:FindFirstChild("PlayerGui")
    for _, parent in ipairs({CoreGui, pGui, gethui and gethui()}) do
        if parent then
            for _, ch in ipairs(parent:GetChildren()) do
                if ch:IsA("ScreenGui") and (ch.Name == "PnB_CleanGui" or ch.Name == "PnB_Gui" or ch.Name == "PutAndBreakGui" or string.find(ch.Name, "PnB") or string.find(ch.Name, "PutBreak")) then
                    pcall(function() ch:Destroy() end)
                end
            end
        end
    end
end)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local VirtualUser = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")

local function sendKeySafe(key: Enum.KeyCode, isDown: boolean)
    elevate()
    pcall(function()
        VirtualInputManager:SendKeyEvent(isDown, key, false, game)
    end)
end
local lp = Players.LocalPlayer or Players:GetPlayers()[1]

local r = require :: any
local getconns = (getconnections :: any)

-- 🛡️ Bulletproof Safe Upvalue Readers (Kebal terhadap C-closure & missing islclosure)
local function safeGetUpvalue(fn: any, index: number): any
    if typeof(fn) ~= "function" then return nil end
    if islclosure and not islclosure(fn) then return nil end
    local ok, val = pcall(debug.getupvalue, fn, index)
    if ok then return val end
    return nil
end

local function safeGetUpvalues(fn: any): {[any]: any}
    if typeof(fn) ~= "function" then return {} end
    if islclosure and not islclosure(fn) then return {} end
    local ok, val = pcall(debug.getupvalues, fn)
    if ok and type(val) == "table" then return val end
    return {}
end

-- Forward declarations to satisfy Luau static analysis
local state: any = nil
local dropsTable: any = nil
local hitFn: any = nil
local setTileFn: any = nil
local rehookWorldPointers: any = nil
local rejoinStatusLabel: any = nil
local updateStatusLabel: any = nil
local updatePickButton: any = nil
local isScanningDrops: boolean = false
local lastScanTime: number = 0

-- =========================================================================
-- 🛡️ BULLETPROOF ANTI-AFK & AUTO-RECONNECT ENGINE (100% UNBEATABLE)
-- =========================================================================
-- 1. Nonaktifkan SEMUA koneksi internal Roblox pada signal Idled (Mencegah Error 268/288 20 menit)
local function disableRobloxIdledConnections()
    pcall(function()
        local player = lp or Players.LocalPlayer or Players:GetPlayers()[1]
        if player and player.Idled then
            for _, conn in ipairs(getconns(player.Idled)) do
                if conn.Disable then
                    conn:Disable()
                elseif conn.Disconnect then
                    conn:Disconnect()
                end
            end
        end
    end)
end
disableRobloxIdledConnections()

-- Tangani jika engine Roblox mencoba menambahkan listener Idled baru
pcall(function()
    local player = lp or Players.LocalPlayer or Players:GetPlayers()[1]
    if player and player.Idled then
        player.Idled:Connect(function()
            elevate()
            disableRobloxIdledConnections()
            pcall(function()
                VirtualUser:CaptureController()
                local cam = workspace.CurrentCamera
                local cf = cam and cam.CFrame or CFrame.new()
                VirtualUser:Button2Down(Vector2.new(0, 0), cf)
                task.wait(0.04)
                VirtualUser:Button2Up(Vector2.new(0, 0), cf)
            end)
        end)
    end
end)

-- 2. Heartbeat Anti-AFK Aktif: Simulasi hardware input asli setiap 20 detik (Reset internal Roblox timer)
if not genv.PnB_AntiAFK_Active then
    genv.PnB_AntiAFK_Active = true
    task.spawn(function()
        while true do
            task.wait(20)
            elevate()
            disableRobloxIdledConnections()
            pcall(function()
                VirtualUser:CaptureController()
                local cam = workspace.CurrentCamera
                local cf = cam and cam.CFrame or CFrame.new()
                VirtualUser:Button2Down(Vector2.new(0, 0), cf)
                task.wait(0.04)
                VirtualUser:Button2Up(Vector2.new(0, 0), cf)
            end)
        end
    end)
end

-- 3. Auto-Reconnect saat Roblox Error Dialog muncul: DINONAKTIFKAN (Disabled)
local function setupAutoReconnectPrompt()
    -- Dinonaktifkan sesuai permintaan user agar tidak mengganggu reconnect manual
end
pcall(setupAutoReconnectPrompt)

-- 4. Micro-Movement Server Keep-Alive (Mencegah kick inactivity dari server world Growblox)
if not genv.PnB_WorldKeepAlive then
    genv.PnB_WorldKeepAlive = true
    task.spawn(function()
        while true do
            task.wait(35)
            elevate()
            -- Lakukan micro-twitch saat bot idle di world (tidak sedang autoPnB, tidak sedang relokasi drop seed atau rejoining)
            local curState = genv.PnB_State
            if curState and not curState.autoPnB and not curState.isRelocating and not curState.isRejoining then
                pcall(function()
                    sendKeySafe(Enum.KeyCode.D, true)
                    task.wait(0.02)
                    sendKeySafe(Enum.KeyCode.D, false)
                    task.wait(0.01)
                    sendKeySafe(Enum.KeyCode.A, true)
                    task.wait(0.02)
                    sendKeySafe(Enum.KeyCode.A, false)
                end)
            end
        end
    end)
end

-- =========================================================================
-- 🛡️ BULLETPROOF BYTENET GUARDIAN & AUTO-HEALER (V2 - GC & MODULE LEVEL)
-- =========================================================================
-- Mencegah & menyembuhkan error "ByteNet.process.client:71: attempt to index nil with 'cursor'"
-- Penyebab: Jika serializer paket error saat sendReliable/sendUnreliable, upvalue u33/u35 tertinggal nil.
-- Solusi:
--   1. Cari instance tabel ByteNet.process.client di memory via getgc(true).
--   2. Pulihkan upvalue u33 (reliable) & u35 (unreliable) ke valid writer table {cursor=0, size=256, references={}, buff=...}.
--   3. Karena Luau berbagi upvalue cell antar closure dalam modul yang sama, memulihkan u33 pada sendReliable
--      SECARA OTOMATIS & INSTAN memulihkan u33 pada RunService.Heartbeat (baris 71), menghentikan error seketika!
--   4. Pasang wrapper proteksi pcall pada sendReliable & sendUnreliable agar jika terjadi error serializer di masa depan,
--      u33/u35 langsung dipulihkan seketika sebelum frame Heartbeat berikutnya dieksekusi.
--   5. Pindai koneksi RunService.Heartbeat & closure getgc(false) sebagai fallback lapis kedua & ketiga.
local function createDefaultWriter()
    return {cursor = 0, size = 256, references = {}, buff = buffer.create(256)}
end

local function healByteNet(): boolean
    local healed = false

    -- 🌟 LAPIS 1: Direct Module Table Discovery & Protection via getgc(true)
    if getgc then
        pcall(function()
            local gcs = getgc(true)
            if type(gcs) == "table" then
                for _, t in ipairs(gcs) do
                    if type(t) == "table" and type(rawget(t, "sendReliable")) == "function" and type(rawget(t, "sendUnreliable")) == "function" and type(rawget(t, "start")) == "function" then
                        local sr = rawget(t, "sendReliable")
                        local su = rawget(t, "sendUnreliable")

                        -- Cek & Pulihkan Upvalue 1 pada sendReliable (u33)
                        local ok1, u1 = pcall(debug.getupvalue, sr, 1)
                        if ok1 and (u1 == nil or type(u1) ~= "table" or rawget(u1, "cursor") == nil) then
                            pcall(debug.setupvalue, sr, 1, createDefaultWriter())
                            healed = true
                        end

                        -- Cek & Pulihkan Upvalue 1 pada sendUnreliable (u35)
                        local ok2, u2 = pcall(debug.getupvalue, su, 1)
                        if ok2 and (u2 == nil or type(u2) ~= "table" or rawget(u2, "cursor") == nil) then
                            pcall(debug.setupvalue, su, 1, createDefaultWriter())
                            healed = true
                        end

                        -- Pasang Self-Healing Guard Wrapper (Mencegah error berulang selamanya)
                        if not rawget(t, "__pnb_guard_installed") then
                            rawset(t, "__pnb_guard_installed", true)
                            local origSR = sr
                            local origSU = su

                            t.sendReliable = function(a1, a2, a3)
                                local okCall, _ = pcall(origSR, a1, a2, a3)
                                if not okCall then
                                    local okU, curU = pcall(debug.getupvalue, origSR, 1)
                                    if not okU or curU == nil or type(curU) ~= "table" or rawget(curU, "cursor") == nil then
                                        pcall(debug.setupvalue, origSR, 1, createDefaultWriter())
                                    end
                                end
                                return okCall
                            end

                            t.sendUnreliable = function(a1, a2, a3)
                                local okCall, _ = pcall(origSU, a1, a2, a3)
                                if not okCall then
                                    local okU, curU = pcall(debug.getupvalue, origSU, 1)
                                    if not okU or curU == nil or type(curU) ~= "table" or rawget(curU, "cursor") == nil then
                                        pcall(debug.setupvalue, origSU, 1, createDefaultWriter())
                                    end
                                end
                                return okCall
                            end
                        end
                        break -- Modul ByteNet process.client unik (hanya 1 instance), selesai
                    end
                end
            end
        end)
    end

    -- 🌟 LAPIS 2: Scan RunService.Heartbeat Connections via getconnections
    if getconnections and RunService then
        pcall(function()
            local ok, hConns = pcall(getconnections, RunService.Heartbeat)
            if ok and type(hConns) == "table" then
                for _, conn in ipairs(hConns) do
                    local fn = conn.Function or (conn.State and conn.State.Function)
                    if fn and typeof(fn) == "function" and (islclosure == nil or islclosure(fn)) then
                        local okInfo, info = pcall(debug.getinfo, fn)
                        local nups = (okInfo and info and info.nups) or 0
                        for i = 1, nups do
                            local okVal, val = pcall(debug.getupvalue, fn, i)
                            if okVal then
                                if val == nil then
                                    local okAdj, adj = pcall(debug.getupvalue, fn, i + 1)
                                    if okAdj and typeof(adj) == "Instance" and (adj:IsA("RemoteEvent") or adj:IsA("UnreliableRemoteEvent")) then
                                        pcall(debug.setupvalue, fn, i, createDefaultWriter())
                                        healed = true
                                    end
                                elseif type(val) == "table" and rawget(val, "cursor") == nil and rawget(val, "buff") ~= nil then
                                    val.cursor = 0
                                    healed = true
                                end
                            end
                        end
                    end
                end
            end
        end)
    end

    -- 🌟 LAPIS 3: Deep Scan Function Closures via getgc(false)
    if getgc then
        pcall(function()
            local fns = getgc(false)
            if type(fns) == "table" then
                for _, fn in ipairs(fns) do
                    if typeof(fn) == "function" and (islclosure == nil or islclosure(fn)) then
                        local okInfo, info = pcall(debug.getinfo, fn)
                        local nups = (okInfo and info and info.nups) or 0
                        if nups >= 2 then
                            for i = 1, nups - 1 do
                                local okAdj, adj = pcall(debug.getupvalue, fn, i + 1)
                                if okAdj and typeof(adj) == "Instance" and (adj:IsA("RemoteEvent") or adj:IsA("UnreliableRemoteEvent")) then
                                    local okVal, val = pcall(debug.getupvalue, fn, i)
                                    if okVal and (val == nil or (type(val) == "table" and rawget(val, "cursor") == nil)) then
                                        pcall(debug.setupvalue, fn, i, createDefaultWriter())
                                        healed = true
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end)
    end

    return healed
end

healByteNet()

task.spawn(function()
    while true do
        task.wait(0.2)
        healByteNet()
    end
end)

local WorldRemotes = ReplicatedStorage:FindFirstChild("WorldRemotes") :: any

local function findWorldFromAnySource(): any
    if getgc then
        local ok, gcList = pcall(getgc, true)
        if ok and type(gcList) == "table" then
            for _, v in ipairs(gcList) do
                if type(v) == "table" and rawget(v, "fg") and rawget(v, "bg") and rawget(v, "goTo") and rawget(v, "touchBlocks") then
                    return v
                end
            end
        end
    end
    if getconnections and RunService then
        local ok, rConns = pcall(getconnections, RunService.RenderStepped)
        if ok and rConns then
            for _, c in ipairs(rConns) do
                local fn = c.Function
                if fn and typeof(fn) == "function" and (islclosure == nil or islclosure(fn)) then
                    local okInfo, info = pcall(debug.getinfo, fn)
                    local nups = (okInfo and info and info.nups) or 0
                    for i = 1, nups do
                        local up = safeGetUpvalue(fn, i)
                        if type(up) == "table" and rawget(up, "fg") and rawget(up, "bg") and rawget(up, "goTo") then
                            return up
                        elseif typeof(up) == "function" and (islclosure == nil or islclosure(up)) then
                            local okSubInfo, subInfo = pcall(debug.getinfo, up)
                            local subNups = (okSubInfo and subInfo and subInfo.nups) or 0
                            for j = 1, subNups do
                                local inUp = safeGetUpvalue(up, j)
                                if type(inUp) == "table" and rawget(inUp, "fg") and rawget(inUp, "bg") and rawget(inUp, "goTo") then
                                    return inUp
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if WorldRemotes and getconnections then
        for _, child in ipairs(WorldRemotes:GetChildren()) do
            if child:IsA("RemoteEvent") then
                local ok, conns = pcall(getconnections, child.OnClientEvent)
                if ok and conns and #conns > 0 then
                    for _, c in ipairs(conns) do
                        local fn = c.Function
                        if fn and typeof(fn) == "function" and (islclosure == nil or islclosure(fn)) then
                            local okInfo, info = pcall(debug.getinfo, fn)
                            local nups = (okInfo and info and info.nups) or 0
                            for i = 1, nups do
                                local up = safeGetUpvalue(fn, i)
                                if type(up) == "table" and rawget(up, "fg") and rawget(up, "bg") and rawget(up, "goTo") then
                                    return up
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local World = findWorldFromAnySource()
if not World then
    print("[PnB] Menunggu pemain masuk ke World...")
    -- PATCH: getgc di Delta kadang kosong di panggilan pertama, coba ulang
    for _ = 1, 15 do
        task.wait(1)
        World = findWorldFromAnySource()
        if World then break end
    end
end

-- 🛡️ Bypass 0.30s Placement Debounce:
-- Cegah setTile / tileChanged dari mengunci pukulan balok yang baru ditaruh
if World then
    local dummyFg = setmetatable({}, {__index = function() return 0 end, __newindex = function() end})
    local dummyBg = setmetatable({}, {__index = function() return 0 end, __newindex = function() end})
    World.placedAt = {fg = dummyFg, bg = dummyBg}
end

-- =========================================================================
-- 🌟 GROWBLOX CORE APP CONTEXT RESOLVER (v1210 & v1945 Compatible)
-- =========================================================================
-- Di Growblox, tabel context root permainan (u2224 / a1) disimpan sebagai Upvalue 1
-- pada method-method internal World (backpackNow, takeDrop, drawWeather, dll).
-- App context ini menyediakan akses langsung & instan (<0.001ms) ke:
--   .inv (live Inventory instance dengan .slots)
--   .Items (tabel ItemDB lengkap)
--   .ItemIcon (modul render ikon)
--   .px, .py (koordinat sub-tile live karakter)
--   .drops (tabel live seluruh drop di world)
--   .Sfx (modul sound effect)
--   .setDropCount, .touchesDrop, .flyToBackpack
local App: any = nil
local function resolveAppContext(): any
    if App and type(App) == "table" and (App.inv or App.Items or App.world) then
        return App
    end
    if World then
        local probeFns = {
            World.backpackNow,
            World.takeDrop,
            World.drawWeather,
            World.spliceSeed,
            World.displayPut,
            World.displayHere,
            World.useDoor,
            World.providerStage,
            World.dropArrived,
            World.touchBlocks,
            World.hit,
            World.place,
            World.goTo,
        }
        for _, fn in ipairs(probeFns) do
            if type(fn) == "function" and (islclosure == nil or islclosure(fn)) then
                for i = 1, 10 do
                    local u = safeGetUpvalue(fn, i)
                    if type(u) == "table" and (u.inv or u.Items or u.world) then
                        App = u
                        return App
                    end
                end
            end
        end
    end
    if getgc then
        local ok, objs = pcall(getgc, false)
        if ok and type(objs) == "table" then
            for _, v in ipairs(objs) do
                if type(v) == "table" and rawget(v, "px") and rawget(v, "py") and rawget(v, "inv") and rawget(v, "world") then
                    App = v
                    return App
                end
            end
        end
    end
    return nil
end

-- Posisi Pemain Sub-Tile Akurat (Langsung dari Game Context)
local function PnB_getPX(): number?
    local app = resolveAppContext()
    if app and type(app.px) == "number" then
        return app.px
    end
    if World and World.goTo then
        local ok, v = pcall(safeGetUpvalue, World.goTo, 1)
        if ok then
            if type(v) == "number" then return v end
            if type(v) == "table" and type(rawget(v, "px")) == "number" then return rawget(v, "px") end
        end
    end
    local char = lp and lp.Character
    local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
    if hrp and TileSize then
        return hrp.Position.X / TileSize
    end
    return nil
end

local function PnB_getPY(): number?
    local app = resolveAppContext()
    if app and type(app.py) == "number" then
        return app.py
    end
    if World and World.goTo then
        local ok, st = pcall(safeGetUpvalue, World.goTo, 1)
        if ok and type(st) == "table" and type(rawget(st, "py")) == "number" then
            return rawget(st, "py")
        end
        local ok2, v = pcall(safeGetUpvalue, World.goTo, 2)
        if ok2 and type(v) == "number" then return v end
    end
    local char = lp and lp.Character
    local hrp = char and (char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart)
    if hrp and TileSize then
        return hrp.Position.Y / TileSize
    end
    return nil
end

local function getLivePos(): (number, number)
    local px = PnB_getPX()
    local py = PnB_getPY()
    if px and py then return px, py end
    if state and state.standPos then
        return state.standPos.x + 0.50, state.standPos.y + 0.50
    end
    return 0, 0
end

-- Daftar Live Drop di World (100% Sinkron dengan Game Engine)
local function PnB_getDropList(): any
    local app = resolveAppContext()
    if app and type(app.drops) == "table" then
        return app.drops
    end
    if World and type(World.dropList) == "function" then
        local ok, res = pcall(World.dropList)
        if ok and type(res) == "table" then return res end
        local okU, st = pcall(safeGetUpvalue, World.dropList, 1)
        if okU and type(st) == "table" then
            if type(rawget(st, "drops")) == "table" then return rawget(st, "drops") end
            return st
        end
    end
    return dropsTable or (World and rawget(World, "drops")) or nil
end

local invUI: any = nil
local okInv, invModule = pcall(function()
    local pg = lp:FindFirstChild("PlayerGui") or lp:WaitForChild("PlayerGui", 5)
    local gg = pg and (pg:FindFirstChild("GameGui") or pg:WaitForChild("GameGui", 5))
    return gg and (gg:FindFirstChild("InventoryUI") or gg:WaitForChild("InventoryUI", 5))
end)
if okInv and invModule then
    pcall(function() invUI = r(invModule) end)
end

local backpack: any = nil
local function refreshBackpackReference(force: boolean?): any
    elevate()
    -- Instant Cache: jika backpack sudah ada dan valid, return seketika dalam 0.0001ms
    if not force and backpack and type(backpack.slots) == "table" then
        return backpack
    end

    -- Source 0: App Context live inventory (Growblox v1210, v1945 & v2003)
    local app = resolveAppContext()
    if app and type(app.inv) == "table" and type(app.inv.slots) == "table" then
        backpack = app.inv
        return backpack
    end

    -- Source 1: World.backpackNow upvalue 1 (Official Growblox Engine)
    if World and World.backpackNow then
        local ok, bp = pcall(debug.getupvalue, World.backpackNow, 1)
        if ok and type(bp) == "table" and type(rawget(bp, "slots")) == "table" then
            backpack = bp
            return backpack
        end
    end

    -- Source 2: World.goTo upvalue 1 (GameController / App context)
    if World and World.goTo then
        local ok, gc = pcall(debug.getupvalue, World.goTo, 1)
        if ok and type(gc) == "table" and gc.inv and type(gc.inv.slots) == "table" then
            backpack = gc.inv
            return backpack
        end
    end

    -- Source 3: hitFn & setTileFn upvalues
    for _, fn in ipairs({hitFn, setTileFn}) do
        if fn then
            for _, up in ipairs(safeGetUpvalues(fn)) do
                if type(up) == "table" and type(rawget(up, "slots")) == "table" and type(rawget(up, "capacity")) == "number" then
                    backpack = up
                    return backpack
                end
            end
        end
    end

    -- Source 4: World.inv direct reference
    if World and type(rawget(World, "inv")) == "table" and type(rawget(World.inv, "slots")) == "table" then
        backpack = World.inv
        return backpack
    end

    -- Source 5: invUI upvalues (onWear)
    if invUI and invUI.current and invUI.current.onWear then
        pcall(function()
            for _, up in pairs(safeGetUpvalues(invUI.current.onWear)) do
                if type(up) == "table" and up.slots and up.capacity then
                    backpack = up
                    return backpack
                end
            end
        end)
        if backpack and type(backpack.slots) == "table" then return backpack end
    end

    -- Source 6: getgc(true) matching slots & capacity
    if getgc then
        local ok, objs = pcall(getgc, true)
        if ok and type(objs) == "table" then
            for _, v in ipairs(objs) do
                if type(v) == "table" and type(rawget(v, "slots")) == "table" and type(rawget(v, "capacity")) == "number" and (rawget(v, "selected") ~= nil or v.select ~= nil) then
                    backpack = v
                    return backpack
                end
            end
        end
    end

    return backpack
end
refreshBackpackReference()

-- 🎒 UNIVERSAL ITEM COUNT (100% Kebal method nil, raw table, & missing slots)
local function PnB_getItemCount(itemId: number): number
    if not itemId or type(itemId) ~= "number" or itemId <= 0 then return 0 end
    local app = resolveAppContext()
    if app and app.inv and type(app.inv.count) == "function" then
        local ok, cnt = pcall(function() return app.inv:count(itemId) end)
        if ok and type(cnt) == "number" then return cnt end
    end
    local slots = nil
    if app and app.inv and type(app.inv.slots) == "table" then
        slots = app.inv.slots
    end
    if not slots then
        local bp = refreshBackpackReference()
        if bp then
            if type(bp.count) == "function" then
                local ok, cnt = pcall(function() return bp:count(itemId) end)
                if ok and type(cnt) == "number" then return cnt end
            end
            slots = bp.slots or (type(bp) == "table" and bp)
        end
    end
    if type(slots) == "table" then
        local total = 0
        for _, s in pairs(slots) do
            local sId = s and (s.id or s[1])
            local sCount = s and (s.n or s.count or s[2]) or 0
            if sId == itemId then
                total = total + sCount
            end
        end
        return total
    end
    return 0
end

-- 🛡️ UNIVERSAL MODULE RESOLVER (100% Kebal Obfuscasi & Unparenting Shared)
local ItemDB: any = nil
local ItemIcon: any = nil
local Sfx: any = nil
local Roles: any = nil
local AreaLock: any = nil
local Net: any = nil

local function ensureItemDB(): any
    if ItemDB and rawget(ItemDB, 2) then return ItemDB end

    -- Source 0: App Context (Instant <0.001ms di Growblox v1210 / v1945 / v2003)
    local app = resolveAppContext()
    if app and type(app.Items) == "table" and rawget(app.Items, 2) then
        ItemDB = app.Items
        return ItemDB
    end

    -- Source 1: SharedFolder (ReplicatedStorage.Shared.ItemDB - Direct & Instant require)
    local SharedFolder = ReplicatedStorage:FindFirstChild("Shared") or ReplicatedStorage:WaitForChild("Shared", 2)
    if SharedFolder and SharedFolder:FindFirstChild("ItemDB") then
        pcall(function() ItemDB = r(SharedFolder.ItemDB) end)
        if ItemDB and rawget(ItemDB, 2) then return ItemDB end
    end

    -- Source 2: World.goTo upvalue 1 (GameController.Items)
    if World and World.goTo then
        local ok, gc = pcall(debug.getupvalue, World.goTo, 1)
        if ok and type(gc) == "table" and gc.Items and rawget(gc.Items, 2) then
            ItemDB = gc.Items
            return ItemDB
        end
    end

    -- Source 3: shared table scan (Direct & Instant)
    for _, sTable in pairs(shared) do
        if type(sTable) == "table" then
            pcall(function()
                local mod = rawget(sTable, "ItemDB") or (sTable.FindFirstChild and sTable:FindFirstChild("ItemDB")) or rawget(sTable, "RnyflzPbj74") or rawget(sTable, "wqntdn4Z81w")
                if mod then
                    local req = r(mod)
                    if type(req) == "table" and rawget(req, 2) then ItemDB = req end
                end
                if not ItemDB and rawget(sTable, 2) and type(rawget(sTable, 2)) == "table" and rawget(rawget(sTable, 2), "name") == "Dirt" then
                    ItemDB = sTable
                end
            end)
            if ItemDB and rawget(ItemDB, 2) then return ItemDB end
        end
    end

    -- Source 4: InventoryUI.mount upvalue 15
    if not invUI then
        local pg = lp:FindFirstChild("PlayerGui")
        local gg = pg and pg:FindFirstChild("GameGui")
        local im = gg and gg:FindFirstChild("InventoryUI")
        if im then pcall(function() invUI = r(im) end) end
    end
    if invUI and invUI.mount then
        pcall(function()
            local u15 = safeGetUpvalue(invUI.mount, 15)
            if type(u15) == "table" and rawget(u15, 2) and rawget(rawget(u15, 2), "name") == "Dirt" then
                ItemDB = u15
            end
        end)
        if ItemDB and rawget(ItemDB, 2) then return ItemDB end
    end

    -- Source 5: hitFn upvalues (live game engine)
    if hitFn then
        for _, up in ipairs(safeGetUpvalues(hitFn)) do
            if type(up) == "table" and rawget(up, 2) and type(rawget(up, 2)) == "table" and rawget(rawget(up, 2), "name") == "Dirt" then
                ItemDB = up
                return ItemDB
            end
        end
    end

    -- Source 6: shared[Qz]
    local qz = ReplicatedStorage:GetAttribute("Qz")
    if qz and shared[qz] then
        local sTable = shared[qz]
        pcall(function()
            local mod = sTable.ItemDB or (sTable.FindFirstChild and sTable:FindFirstChild("ItemDB")) or sTable.RnyflzPbj74 or sTable.wqntdn4Z81w
            if mod then ItemDB = r(mod) end
        end)
        if ItemDB and rawget(ItemDB, 2) then return ItemDB end
    end

    -- Source 7: getgc(false) closure search (turning, set, pop - fast fallback)
    if getgc then
        local okF, fns = pcall(getgc, false)
        if okF and type(fns) == "table" then
            for _, fn in ipairs(fns) do
                if typeof(fn) == "function" and (islclosure == nil or islclosure(fn)) then
                    local okInfo, info = pcall(debug.getinfo, fn)
                    local n = okInfo and info and info.name
                    if n == "turning" or n == "set" or n == "pop" then
                        local nups = (okInfo and info and info.nups) or 0
                        for i = 1, nups do
                            local u = safeGetUpvalue(fn, i)
                            if type(u) == "table" and rawget(u, 2) and type(rawget(u, 2)) == "table" and rawget(rawget(u, 2), "name") == "Dirt" then
                                ItemDB = u
                                return ItemDB
                            end
                        end
                    end
                end
            end
        end
    end

    -- Source 8: getgc(true) dengan rawget (100% Kebal Metamethod / Signal Error)
    if getgc then
        local ok, gcList = pcall(getgc, true)
        if ok and type(gcList) == "table" then
            for _, v in ipairs(gcList) do
                if type(v) == "table" then
                    local d = rawget(v, 2)
                    if type(d) == "table" and rawget(d, "name") == "Dirt" then
                        local l = rawget(v, 4)
                        if type(l) == "table" and rawget(l, "name") == "Lava" then
                            ItemDB = v
                            return ItemDB
                        end
                    end
                end
            end
        end
    end
    return ItemDB
end

local function ensureItemIcon(): any
    if ItemIcon and type(ItemIcon.new) == "function" then return ItemIcon end

    -- Source 0: App Context (Instant <0.001ms di Growblox v2003)
    local app = resolveAppContext()
    if app and type(app.ItemIcon) == "table" and type(rawget(app.ItemIcon, "new")) == "function" then
        ItemIcon = app.ItemIcon
        return ItemIcon
    end

    -- Source 1: SharedFolder
    local SharedFolder = ReplicatedStorage:FindFirstChild("Shared") or ReplicatedStorage:WaitForChild("Shared", 2)
    if SharedFolder and SharedFolder:FindFirstChild("ItemIcon") then
        pcall(function() ItemIcon = r(SharedFolder.ItemIcon) end)
        if ItemIcon and type(ItemIcon.new) == "function" then return ItemIcon end
    end

    -- Source 2: shared table scan
    for _, sTable in pairs(shared) do
        if type(sTable) == "table" then
            pcall(function()
                local mod = rawget(sTable, "ItemIcon") or (sTable.FindFirstChild and sTable:FindFirstChild("ItemIcon")) or rawget(sTable, "XvvW1zTmyjk")
                if mod then
                    local req = r(mod)
                    if type(req) == "table" and type(rawget(req, "new")) == "function" then ItemIcon = req end
                end
                if not ItemIcon and type(rawget(sTable, "new")) == "function" and type(rawget(sTable, "set")) == "function" then
                    ItemIcon = sTable
                end
            end)
            if ItemIcon and type(ItemIcon.new) == "function" then return ItemIcon end
        end
    end

    -- Source 3: Direct getgc(true) table scan (Paling ampuh di v2003 seperti di auto_harvest.luau)
    if getgc then
        local ok, gcList = pcall(getgc, true)
        if ok and type(gcList) == "table" then
            for _, v in ipairs(gcList) do
                if type(v) == "table" and type(rawget(v, "new")) == "function" and type(rawget(v, "set")) == "function" then
                    ItemIcon = v
                    return ItemIcon
                end
            end
        end
    end

    return ItemIcon
end
ensureItemIcon()

local function ensureNet(): any
    if Net and rawget(Net, "drop") then return Net end
    if getgc then
        local ok, gcList = pcall(getgc, true)
        if ok and type(gcList) == "table" then
            for _, v in ipairs(gcList) do
                if type(v) == "table" and rawget(v, "treeChanged") and rawget(v, "tileChanged") and rawget(v, "drop") then
                    Net = v
                    return Net
                end
            end
        end
    end
    local SharedFolder = ReplicatedStorage:FindFirstChild("Shared")
    if SharedFolder and SharedFolder:FindFirstChild("Net") then
        pcall(function() Net = r(SharedFolder.Net) end)
        if Net then return Net end
    end
    return Net
end

-- Inisialisasi awal
pcall(ensureItemDB)
pcall(ensureItemIcon)
pcall(ensureNet)

-- PATCH: fungsi-fungsi ini memindai getgc (100 ribu+ fungsi, 500 ribu+ tabel) tiap dipanggil
-- kalau hasil cache tidak valid. Dipanggil di tiap klaim/put, ini penyebab FPS drop.
-- Wrapper: pakai cache selama valid, dan batasi scan ulang saat gagal.
-- Panggil dengan argumen true untuk memaksa scan ulang (dipakai setelah rejoin).
local function PnB_throttle(fn: any, getCached: any, isValid: any, okTtl: number, missTtl: number): any
    local last = os.clock()
    return function(...)
        local force = select(1, ...) == true
        local cached = getCached()
        local valid = false
        if cached ~= nil then
            local okV, res = pcall(isValid, cached)
            valid = okV and res == true
        end
        local gap = valid and okTtl or missTtl
        if not force and (os.clock() - last) < gap then
            return cached
        end
        last = os.clock()
        return fn(...)
    end
end

-- refreshBackpackReference tidak lagi di-throttle agar pembacaan tas selalu real-time & instan
ensureItemDB = PnB_throttle(
    ensureItemDB,
    function() return ItemDB end,
    function(d) return (d and (rawget(d, 2) ~= nil or d[2] ~= nil)) end,
    1e9, 15) :: any
ensureItemIcon = PnB_throttle(
    ensureItemIcon,
    function() return ItemIcon end,
    function(d) return (d and type(d.new) == "function") end,
    1e9, 15) :: any
ensureNet = PnB_throttle(
    ensureNet,
    function() return Net end,
    function(d) return (d and rawget(d, "drop") ~= nil) end,
    1e9, 15) :: any

-- Resolusi Sfx, Net, Roles, AreaLock via plantSeed (Direct & Instant)
if getgc then
    local okF, fns = pcall(getgc, false)
    if okF and type(fns) == "table" then
        for _, fn in ipairs(fns) do
            if type(fn) == "function" and (islclosure == nil or islclosure(fn)) then
                local okInfo, info = pcall(debug.getinfo, fn)
                if okInfo and info and info.name == "plantSeed" and info.nups then
                    for i = 1, info.nups do
                        local u = safeGetUpvalue(fn, i)
                        if type(u) == "table" then
                            if not Sfx and (rawget(u, "playAt") or rawget(u, "play")) and (rawget(u, "IDS") or rawget(u, "ITEM")) then
                                Sfx = u
                            end
                        end
                    end
                    break
                end
            end
        end
    end
end

if getgc then
    local ok, gcList = pcall(getgc, true)
    if ok and type(gcList) == "table" then
        for _, v in ipairs(gcList) do
            if type(v) == "table" then
                if not Net and rawget(v, "treeChanged") and rawget(v, "tileChanged") and rawget(v, "tile") then
                    Net = v
                end
                if not Roles and rawget(v, "isModerator") and rawget(v, "isDeveloper") and rawget(v, "isStaff") then
                    Roles = v
                end
                if not AreaLock and rawget(v, "hasAccess") and rawget(v, "canBreak") then
                    AreaLock = v
                end
                if not Sfx and rawget(v, "play") and rawget(v, "playAt") then
                    Sfx = v
                end
            end
        end
    end
end

local qz = ReplicatedStorage:GetAttribute("Qz")
if qz and shared[qz] then
    local sTable = shared[qz]
    if not Net then
        pcall(function()
            local mod = sTable.Net or sTable.j1PKXTgzz or sTable.FdScbWqyz
            if mod then Net = r(mod) end
        end)
    end
    if not Roles then
        pcall(function()
            local mod = sTable.Roles or sTable.rbmTYTEGG
            if mod then Roles = r(mod) end
        end)
    end
    if not AreaLock then
        pcall(function()
            local mod = sTable.AreaLock
            if mod then AreaLock = r(mod) end
        end)
    end
    if not Sfx then
        pcall(function()
            local mod = sTable.Sfx
            if mod then Sfx = r(mod) end
        end)
    end
end

local SharedFolder = ReplicatedStorage:FindFirstChild("Shared")
if SharedFolder then
    if not Sfx and SharedFolder:FindFirstChild("Sfx") then pcall(function() Sfx = r(SharedFolder.Sfx) end) end
    if not Roles and SharedFolder:FindFirstChild("Roles") then pcall(function() Roles = r(SharedFolder.Roles) end) end
    if not AreaLock and SharedFolder:FindFirstChild("AreaLock") then pcall(function() AreaLock = r(SharedFolder.AreaLock) end) end
    if not Net and SharedFolder:FindFirstChild("Net") then pcall(function() Net = r(SharedFolder.Net) end) end
end

-- 🔇 Filter Suara Mengganggu (Bungkam suara pukulan besi / bedrock: cant_place_tile, punch_locked, weird_hit, metal_hit, metal_destroy)
local SoundService = game:GetService("SoundService")
local origSfxPlay = Sfx and Sfx.play
local origSfxPlayAt = Sfx and Sfx.playAt

local mutedSfx = {
    cant_place_tile = true,
    punch_locked = true,
    weird_hit = true,
    metal_hit = true,
    metal_destroy = true,
}

if Sfx and Sfx.play then
    Sfx.play = function(id, ...)
        if mutedSfx[id] then
            return -- Bungkam suara pukulan besi/bedrock yang annoying
        end
        return origSfxPlay(id, ...)
    end
end
if Sfx and Sfx.playAt then
    Sfx.playAt = function(x, y, id, ...)
        if mutedSfx[id] then
            return
        end
        return origSfxPlayAt(x, y, id, ...)
    end
end

for sName in pairs(mutedSfx) do
    local snd = SoundService:FindFirstChild(sName)
    if snd and snd:IsA("Sound") then
        snd.Volume = 0
    end
end

pcall(function()
    SoundService.DescendantAdded:Connect(function(child)
        if child:IsA("Sound") and mutedSfx[child.Name] then
            child.Volume = 0
        end
    end)
end)

-- 🛡️ Zero Packet Teleport / Pure Stealth: sendServerPos dinonaktifkan total agar posisi karakter 100% natural
local function sendServerPos(nx: number, ny: number)
    -- Disabled demi keamanan (Anti-Teleport / Anti-Flicker)
end

-- 🛡️ Permission, Lock, & Staff Boundary Helpers (Anti-Kick & Anti-Grief)
-- Mendukung World Owner, Public World, serta Admin / Member dengan akses lock
local function canBuildAt(tx: number, ty: number): boolean
    if not World then return false end
    if tx < 0 or tx >= (World.w or 100) or ty < 0 or ty >= (World.h or 60) then
        return false
    end

    -- 1. Game engine areas & builder check per-tile
    if World.areas and type(World.areas.canEdit) == "function" then
        local okA, canEd = pcall(World.areas.canEdit, tx, ty)
        if okA and canEd == false then
            return false
        end
    end
    if type(World.builderOk) == "function" then
        local okB, bOk = pcall(World.builderOk, tx, ty, true)
        if okB and bOk == false then
            return false
        end
    end

    -- 2. AreaLock / World Lock permission check
    if World.lock then
        -- Cek via module resmi AreaLock (otomatis menangani owner, public, dan admin access list)
        if AreaLock and AreaLock.hasAccess then
            local ok, hasAcc = pcall(AreaLock.hasAccess, World.lock, lp.UserId)
            if ok and hasAcc ~= nil then
                if not hasAcc and not World.lock.open then
                    return false
                end
                return true
            end
        end

        -- Fallback pemeriksaan manual: menangani format array tuple {{userId, name}} maupun integer {userId}
        local myUid = lp and lp.UserId
        if World.lock.owner and myUid and World.lock.owner ~= myUid then
            local hasAccess = false
            if World.lock.access and type(World.lock.access) == "table" then
                for _, entry in ipairs(World.lock.access) do
                    if type(entry) == "table" and entry[1] == myUid then
                        hasAccess = true
                        break
                    elseif entry == myUid then
                        hasAccess = true
                        break
                    end
                end
            end
            if not hasAccess and not World.lock.open then
                return false
            end
        end
    end

    return true
end

local function canPunchAt(tx: number, ty: number): boolean
    return canBuildAt(tx, ty)
end

local function isStaffMember(p: any): boolean
    if not p then return false end
    local uid = p.UserId
    if not uid then return false end

    -- 1. Deteksi Group Rank resmi Growblox Developer Group (ID 5796263, rank >= 200)
    local okRank, rankVal = pcall(function() return p:GetRankInGroup(5796263) end)
    if okRank and rankVal and rankVal >= 200 then return true end

    -- 2. Deteksi lewat Attribute langsung pada instance Player (Tag, Rank, StillTag, IsMod)
    local tag = p:GetAttribute("Tag")
    if tag ~= nil and tostring(tag) ~= "" then return true end
    local rank = p:GetAttribute("Rank")
    if rank ~= nil and tostring(rank) ~= "" then return true end
    if p:GetAttribute("StillTag") == true or p:GetAttribute("IsMod") == true then return true end

    -- 3. Deteksi Nama Akun (Pola Moderator / Admin / Staff)
    local pName = string.lower(p.Name or "")
    if string.find(pName, "mod_") or string.find(pName, "admin_") or string.find(pName, "growblox_") or string.find(pName, "staff_") then
        return true
    end

    -- 4. Deteksi lewat modul Roles resmi menggunakan UserId
    if Roles then
        local ok1, isStaff = pcall(Roles.isStaff, uid)
        if ok1 and isStaff then return true end
        local ok2, isMod = pcall(Roles.isModerator, uid)
        if ok2 and isMod then return true end
        local ok3, isDev = pcall(Roles.isDeveloper, uid)
        if ok3 and isDev then return true end
        if Roles.showsStaff then
            local ok4, sStaff = pcall(Roles.showsStaff, uid)
            if ok4 and sStaff then return true end
        end
    end
    return false
end

local function checkAnyStaffPresent(): (boolean, string?)
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and isStaffMember(p) then
            return true, p.Name
        end
    end
    return false, nil
end

-- ⚡ Ekstraksi fungsi engine langsung secara dinamis (Anti-Shift / Self-Healing)
local updateDropsFn: any
local dropsTable: any
local TileSize: number = 64
local Frame: any
local gemAnims: any
local flyToBackpack: any
local gm: any
local setDropCount: any

-- 💎 Ekstraksi dropsTable resmi langsung dari World.dropList (100% akurat & anti-shift)
if World and World.dropList then
    pcall(function()
        dropsTable = PnB_getDropList()
    end)
end

-- Method A: getgc(false) direct search for hit / setTile
-- PATCH: game update memindahkan upvalue hit/setTile ke tabel state tanpa fg/bg.
-- Filter baru: tabel state dengan exitWorld + playerView, dibedakan lewat jumlah parameter
-- (hit = 4 param, setTile = 6 param). hit lain (efek partikel) punya param/upvalue beda.
local function isMainState(t: any): boolean
    if type(t) ~= "table" then return false end
    if rawget(t, "exitWorld") ~= nil and rawget(t, "playerView") ~= nil then return true end
    if rawget(t, "fg") ~= nil and rawget(t, "bg") ~= nil then return true end
    if rawget(t, "px") ~= nil and rawget(t, "py") ~= nil and rawget(t, "drops") ~= nil then return true end
    return false
end

local function paramCount(fn: any): number
    local okA, n = pcall(function() return (debug.info :: any)(fn, "a") end)
    if okA and type(n) == "number" then return n end
    return -1
end

local function scanHitSetTile()
    -- Cek langsung pada World jika tersedia
    if World then
        if not hitFn and type(rawget(World, "hit")) == "function" then
            hitFn = rawget(World, "hit")
        end
        if not setTileFn and type(rawget(World, "setTile")) == "function" then
            setTileFn = rawget(World, "setTile")
        end
        -- Source A: World.goTo upvalue 1 (GameController / App context) — PRIORITAS UTAMA
        if (not hitFn or not setTileFn) and World.goTo then
            local ok, gc = pcall(debug.getupvalue, World.goTo, 1)
            if ok and type(gc) == "table" then
                if not hitFn and type(gc.hit) == "function" then hitFn = gc.hit end
                if not setTileFn and type(gc.setTile) == "function" then setTileFn = gc.setTile end
            end
        end
        -- Source B: World.ride upvalues (Official Engine functions)
        if (not hitFn or not setTileFn) and type(World.ride) == "function" then
            pcall(function()
                local rInfo = debug.getinfo(World.ride)
                local nups = rInfo and rInfo.nups or 0
                for i = 1, nups do
                    local u = debug.getupvalue(World.ride, i)
                    if typeof(u) == "function" then
                        local n = debug.getinfo(u).name
                        if n == "hit" and not hitFn then hitFn = u
                        elseif n == "setTile" and not setTileFn then setTileFn = u end
                    elseif type(u) == "table" then
                        if not hitFn and type(rawget(u, "hit")) == "function" then hitFn = rawget(u, "hit") end
                        if not setTileFn and type(rawget(u, "setTile")) == "function" then setTileFn = rawget(u, "setTile") end
                    end
                end
            end)
        end
    end

    local ok, funcs = pcall(function() return (getgc :: any)(false) end)
    if ok and type(funcs) == "table" and #funcs > 0 then
        for _, fn in ipairs(funcs) do
            if typeof(fn) == "function" and (islclosure == nil or islclosure(fn)) then
                local okI, info = pcall(function() return debug.getinfo(fn) end)
                local fnName = okI and info and info.name
                local nups = okI and info and info.nups or 0
                if fnName == "hit" and not hitFn then
                    -- Filter ketat: nups >= 20 (sama seperti auto_harvest yang sudah terbukti berhasil)
                    -- Mencegah menangkap fungsi hit efek visual / partikel yang nups-nya lebih rendah
                    if nups >= 20 then
                        hitFn = fn
                    else
                        local okU, ups = pcall(function() return debug.getupvalues(fn) end)
                        if okU and type(ups) == "table" then
                            for _, up in ipairs(ups) do
                                if type(up) == "table" and rawget(up, "fg") and rawget(up, "bg") then
                                    hitFn = fn
                                    if not World then World = up end
                                    break
                                elseif isMainState(up) and (paramCount(fn) == 4 or paramCount(fn) == 3 or paramCount(fn) == -1) then
                                    hitFn = fn
                                    break
                                end
                            end
                        end
                    end
                elseif fnName == "setTile" and not setTileFn then
                    local okU, ups = pcall(function() return debug.getupvalues(fn) end)
                    if okU and type(ups) == "table" then
                        for _, up in ipairs(ups) do
                            if type(up) == "table" and rawget(up, "fg") and rawget(up, "bg") then
                                setTileFn = fn
                                break
                            elseif isMainState(up) and (paramCount(fn) == 6 or paramCount(fn) == 5 or paramCount(fn) == -1) then
                                setTileFn = fn
                                break
                            end
                        end
                    end
                end
                if hitFn and setTileFn then break end
            end
        end
    end

    -- Fallback: setTileFn SELALU via Net.tile.send agar tidak bergantung pada ByteNet closure
    if not setTileFn then
        setTileFn = function(layer, x, y, id, a5, flip)
            local netObj = ensureNet()
            if netObj and netObj.tile and netObj.tile.send then
                pcall(function()
                    local cleanX = math.clamp(math.floor(tonumber(x) or 0), 0, 65535)
                    local cleanY = math.clamp(math.floor(tonumber(y) or 0), 0, 65535)
                    local cleanId = math.clamp(math.floor(tonumber(id) or 0), 0, 65535)
                    local cleanLayer = if layer ~= "fg" then if layer ~= "bg" then 0 else 2 else 1
                    netObj.tile.send({
                        layer = cleanLayer,
                        x = cleanX,
                        y = cleanY,
                        id = cleanId,
                        flip = flip == true,
                    })
                end)
            end
        end
    end

    return hitFn ~= nil and setTileFn ~= nil
end

if getgc then
    pcall(scanHitSetTile)
end

-- Method B: Scan RenderStepped connections (100% kebal nama modul)
local renderConns = getconns(RunService.RenderStepped)
local gameStepFn: any
for _, c in ipairs(renderConns) do
    local f = c.Function
    if f and typeof(f) == "function" then
        local nups = debug.getinfo(f).nups
        local isMain = false
        for i = 1, nups do
            local okU, up = pcall(function() return debug.getupvalue(f, i) end)
            if okU and type(up) == "table" and ((rawget(up, "fg") and rawget(up, "bg")) or isMainState(up)) then
                isMain = true
                if not World and rawget(up, "fg") then World = up end
                break
            end
        end
        if isMain then
            gameStepFn = f
            break
        end
    end
end

if gameStepFn and (islclosure == nil or islclosure(gameStepFn)) then
    local okInfo, stepInfo = pcall(debug.getinfo, gameStepFn)
    local nups = (okInfo and stepInfo and stepInfo.nups) or 0
    for i = 1, nups do
        local up = safeGetUpvalue(gameStepFn, i)
        local t = typeof(up)
        if t == "function" and (islclosure == nil or islclosure(up)) then
            local okUinfo, uinfo = pcall(debug.getinfo, up)
            local subNups = (okUinfo and uinfo and uinfo.nups) or 0
            -- Deteksi updateDropsFn (fungsi internal pengelola render drop yang memegang dropsTable sebagai upvalue 1)
            if dropsTable and subNups >= 10 then
                pcall(function()
                    if safeGetUpvalue(up, 1) == dropsTable then
                        updateDropsFn = up
                    end
                end)
            end
            for j = 1, subNups do
                local inUp = safeGetUpvalue(up, j)
                local inT = typeof(inUp)
                if inT == "function" then
                    local okName, name = pcall(function() return debug.getinfo(inUp).name end)
                    if okName and name then
                        if name == "hit" and not hitFn then hitFn = inUp
                        elseif name == "setTile" and not setTileFn then setTileFn = inUp
                        elseif name == "flyToBackpack" and not flyToBackpack then flyToBackpack = inUp
                        elseif name == "setDropCount" and not setDropCount then setDropCount = inUp end
                    end
                elseif inT == "table" then
                    if inUp.bubble or inUp.console then
                        gm = inUp
                    end
                end
            end
        elseif t == "table" and (up.bubble or up.console) then
            gm = up
        elseif t == "number" and (up == 64 or up == 32) then
            TileSize = up
        elseif t == "Instance" and (up.Name == "Camera" or up.Name == "World") then
            Frame = up
        end
    end
end

-- Ekstraksi referensi visual dari updateDropsFn jika ditemukan
if updateDropsFn then
    pcall(function()
        if not flyToBackpack then flyToBackpack = safeGetUpvalue(updateDropsFn, 14) end
        if not setDropCount then setDropCount = safeGetUpvalue(updateDropsFn, 16) end
        if not Frame then Frame = safeGetUpvalue(updateDropsFn, 12) or safeGetUpvalue(updateDropsFn, 18) end
        if not gemAnims then gemAnims = safeGetUpvalue(updateDropsFn, 13) end
    end)
end

-- Fallback jika dropsTable belum didapatkan
if not dropsTable and World and World.drops then
    dropsTable = World.drops
end

-- 🛡️ SAFE HIT & SAFE PLACE: Wrapper anti-crash ByteNet (100% Fallback ke Net.tile.send)
-- Semua aksi hit/place WAJIB melewati wrapper ini. Tidak boleh panggil hitFn/setTileFn langsung.
local realHitFn: any = hitFn    -- simpan referensi asli engine
local realSetTileFn: any = setTileFn -- simpan referensi asli engine

local function safeHit(tx: number, ty: number, isFg: boolean?): boolean
    elevate()
    -- Reset debounce placedAt agar engine hitFn tidak menolak pukulan balok yang baru ditaruh (< 0.3s)
    if World and World.placedAt then
        pcall(function()
            if World.placedAt.fg then table.clear(World.placedAt.fg) end
            if World.placedAt.bg then table.clear(World.placedAt.bg) end
        end)
    end
    if World then
        World.actAt = 0
        World.punchReady = 0
    end

    local cleanX = math.clamp(math.floor(tonumber(tx) or 0), 0, 65535)
    local cleanY = math.clamp(math.floor(tonumber(ty) or 0), 0, 65535)
    local hitFg = (isFg ~= false)

    local punched = false
    -- 1. Panggil native engine hit (memicu sound, animasi tangan, crack visual, dan kirim sendHit)
    if realHitFn then
        local okH = pcall(realHitFn, cleanX, cleanY, hitFg)
        if okH then punched = true end
    end
    -- 2. Fallback jika engine hitFn belum siap / gagal: kirim Net.act.send langsung
    if not punched then
        local netObj = ensureNet()
        if netObj and netObj.act and netObj.act.send then
            local okA = pcall(function()
                netObj.act.send({
                    kind = 6,
                    x = cleanX + 0.50,
                    y = cleanY + 0.50,
                })
            end)
            if okA then punched = true end
        end
    end
    if not punched then
        pcall(healByteNet)
    end
    return punched
end

local function safePlaceTile(layer: string, tx: number, ty: number, blockId: number, flip: boolean?): boolean
    elevate()
    local cleanX = math.clamp(math.floor(tonumber(tx) or 0), 0, 65535)
    local cleanY = math.clamp(math.floor(tonumber(ty) or 0), 0, 65535)
    local cleanId = math.clamp(math.floor(tonumber(blockId) or 0), 0, 65535)
    local iLayer = (layer == "bg") and 2 or 1
    local isFlip = (flip == true)

    local placed = false
    -- 1. Coba engine setTileFn langsung (update lokal + kirim Net.tile.send)
    if realSetTileFn then
        local okS = pcall(realSetTileFn, layer, cleanX, cleanY, cleanId, false, isFlip)
        if okS then placed = true end
    end
    -- 2. Fallback jika engine setTileFn belum siap / gagal: kirim Net.tile.send langsung
    if not placed then
        local netObj = ensureNet()
        if netObj and netObj.tile and netObj.tile.send then
            local okN = pcall(function()
                netObj.tile.send({
                    layer = iLayer,
                    x = cleanX,
                    y = cleanY,
                    id = cleanId,
                    flip = isFlip,
                })
            end)
            if okN then placed = true end
        end
    end
    -- 3. Pastikan tile terpasang pada data lokal agar visual & loop sinkron
    if placed and World then
        pcall(function()
            local tw = (layer == "bg") and World.bg or World.fg
            if tw and tw[cleanY] then
                tw[cleanY][cleanX] = cleanId
            end
        end)
    end

    -- 4. 🎒 Sinkronisasi Inventory Live: Kurangi 1 balok dari tas & perbarui UI hotbar
    if placed then
        pcall(function()
            local app = resolveAppContext()
            local bp = refreshBackpackReference()
            local removed = false

            if app and app.inv and type(app.inv.remove) == "function" then
                local okR, res = pcall(function() return app.inv:remove(cleanId, 1) end)
                if okR and res == true then removed = true end
            end

            if not removed and bp and type(bp.remove) == "function" then
                pcall(function() bp:remove(cleanId, 1) end)
            end

            if app and app.inv and app.inv.changed then
                pcall(function() app.inv.changed:Fire() end)
            end

            if app and app.invUI and type(app.invUI.refresh) == "function" then
                pcall(app.invUI.refresh)
            end
        end)

        if updatePickButton then
            pcall(updatePickButton)
        end
    end

    if not placed then
        pcall(healByteNet)
    end
    return placed
end

if not hitFn then
    warn("[PnB] hitFn belum ditemukan saat start, akan menggunakan Net fallback...")
end
if not setTileFn then
    warn("[PnB] setTileFn belum ditemukan saat start, akan menggunakan Net fallback...")
end

-- Background scanner untuk auto-binding ketika world telah selesai dimuat
task.spawn(function()
    for _ = 1, 20 do
        if hitFn and setTileFn and World then break end
        task.wait(1.0)
        rehookWorldPointers()
        if scanHitSetTile then scanHitSetTile() end
        -- Sinkronkan referensi real setelah scan berhasil
        if hitFn then realHitFn = hitFn end
        if setTileFn then realSetTileFn = setTileFn end
    end
end)

local state = {
    isWalkingToStand = false :: boolean,
    selectedBlockId = nil :: number?,
    selectedBlockName = nil :: string?,
    autoPnB = false,
    autoClaim = true, -- 💎 Auto Claim SELALU aktif (tidak ada toggle)
    direction = "Kanan",
    mode = "Custom (1-Blok)",
    -- Default tile terpilih: baris Tengah + Bawah (Kiri, Badan/Tengah, Kanan); baris Atas tidak dipilih
    customTiles = {
        ["-1,-1"] = true, ["0,-1"] = true, ["1,-1"] = true,
        ["-1,0"] = true, ["0,0"] = true, ["1,0"] = true,
    } :: {[string]: boolean},
    offsetY = 0,
    placeDelay = 0.16,
    keepAliveTwitch = false, -- true = goyang D/A kecil tiap 2.5 menit (anti-inactivity)
    punchDelay = 0.18, -- Kecepatan pukul default: responsif & aman (140ms)
    maxCollectRange = 1.85, -- Radius 1-Blok Presisi (Kiri, Kanan, Atas Kepala, Diagonal 1-Blok, 2-Blok Ditolak)
    seedDropPos = (genv.AutoBreakCustom and genv.AutoBreakCustom.SeedDropPos and {x = math.floor(genv.AutoBreakCustom.SeedDropPos.x), y = math.floor(genv.AutoBreakCustom.SeedDropPos.y)}) :: {x: number, y: number}?,
    targetSeedId = (genv.AutoBreakCustom and tonumber(genv.AutoBreakCustom.TargetSeedID)) :: number?,
    seedDropThreshold = 195,
    nextDropAttempt = 0,
    lastPlaceAt = 0, -- waktu terakhir menaruh blok (untuk jeda put -> pukul)
    deferVacuumUntil = 0, -- selama os.clock() < nilai ini, vacuum otomatis DITAHAN (fase taruh+hancurkan)
    standPos = (genv.AutoBreakCustom and genv.AutoBreakCustom.StandPos and {x = math.floor(genv.AutoBreakCustom.StandPos.x), y = math.floor(genv.AutoBreakCustom.StandPos.y)}) :: {x: number, y: number}?,
    stockPos = (genv.AutoBreakCustom and genv.AutoBreakCustom.StockPos and {x = math.floor(genv.AutoBreakCustom.StockPos.x), y = math.floor(genv.AutoBreakCustom.StockPos.y)}) :: {x: number, y: number}?,
    doorPos = nil :: {x: number, y: number}?,
    isRelocating = false,
    isRejoining = false,
    pnbThread = nil :: thread?,
    claimThread = nil :: thread?,
    rejoinThread = nil :: thread?,
    savedWorldName = nil :: string?,
    autoRejoinWorld = true :: boolean,
    wasRunningBeforeDisconnect = false :: boolean,
    walkTo = nil :: any,
    startWorker = nil :: any,
    connections = {} :: {any}
}

-- Integrasi kompatibilitas global dengan setup script teman (AutoBreakCustom)
genv.AutoBreakCustom = genv.AutoBreakCustom or {}
-- Posisi (StandPos, StockPos, SeedDropPos) tidak di-load otomatis dari sesi lama
-- agar bot tidak berjalan ke koordinat usang dari world lain tanpa sepengetahuan user.

-- 🌍 Resolusi Fungsi Navigasi World (enterWorld, currentWorld, warp)
local currentWorldFn: any = nil
local enterWorldFn: any = nil
local warpFn: any = nil

-- PATCH: throttle scan getgc saat fungsi navigasi belum ketemu (dipanggil berulang di loop)
local lastNavScan = 0
local enterFn: any = nil

local function resolveWorldNavFunctions()
    if currentWorldFn and (enterWorldFn or warpFn or enterFn) then return end
    if lastNavScan ~= 0 and (os.clock() - lastNavScan) < 15 then return end
    lastNavScan = os.clock()
    if getgc then
        local ok, fns = pcall(function() return (getgc :: any)(false) end)
        if ok and type(fns) == "table" then
            for _, fn in ipairs(fns) do
                if type(fn) == "function" then
                    local okI, info = pcall(function() return debug.getinfo(fn) end)
                    local name = okI and info and info.name
                    if name == "currentWorld" and not currentWorldFn then
                        currentWorldFn = fn
                    elseif name == "enterWorld" and not enterWorldFn then
                        enterWorldFn = fn
                    elseif name == "warp" and not warpFn then
                        warpFn = fn
                    elseif name == "enter" and not enterFn then
                        enterFn = fn
                    end
                end
            end
        end
    end
end
resolveWorldNavFunctions()

local function isPlayerInWorld(): boolean
    local pGui = lp:FindFirstChild("PlayerGui")
    if pGui then
        local mGui = pGui:FindFirstChild("MenuGui")
        if mGui and (mGui :: any).Enabled == true then
            local mFrame = mGui:FindFirstChild("Menu")
            if mFrame and (mFrame :: any).Visible == true then
                return false
            end
        end
        local gGui = pGui:FindFirstChild("GameGui")
        if gGui then
            -- GameGui ada: ikuti statusnya. Tabel World lama masih tersimpan di memori
            -- setelah keluar world, jadi tidak boleh dipakai sebagai bukti masih di world.
            return (gGui :: any).Enabled == true
        end
    end

    local w = World or findWorldFromAnySource()
    if w and ((w.w and w.w > 0) or (type(w.name) == "string" and #w.name > 0)) then
        return true
    end

    local app = resolveAppContext()
    if app and app.world and ((app.world.w and app.world.w > 0) or (type(app.world.name) == "string" and #app.world.name > 0)) then
        return true
    end

    if currentWorldFn then
        local ok, wName = pcall(function() return currentWorldFn() end)
        if ok and type(wName) == "string" and #wName > 0 then
            return true
        end
    end

    return false
end

local function getCurrentWorldName(): string?
    local w = World or findWorldFromAnySource()
    if w and type(w.name) == "string" and #w.name > 0 then return w.name end
    local app = resolveAppContext()
    if app and app.world and type(app.world.name) == "string" and #app.world.name > 0 then
        return app.world.name
    end
    resolveWorldNavFunctions()
    if currentWorldFn then
        local ok, wName = pcall(function() return currentWorldFn() end)
        if ok and type(wName) == "string" and #wName > 0 then return wName end
    end
    return state.savedWorldName
end

local function isPlayerCurrentlyInTargetWorld(targetWorld: string?): boolean
    if not isPlayerInWorld() then return false end
    if not targetWorld or #targetWorld == 0 then return true end
    local cur = getCurrentWorldName()
    if not cur or #cur == 0 then return true end
    return string.upper(cur) == string.upper(targetWorld)
end

local function attemptWarpWorld(targetWorld: string?)
    if not targetWorld or #targetWorld == 0 then return end
    elevate()
    resolveWorldNavFunctions()

    -- Layer 1: RemoteFunction Resmi Growblox Engine (WorldRemotes.EnterWorld)
    task.spawn(function()
        pcall(function()
            local rep = game:GetService("ReplicatedStorage")
            local wr = rep:FindFirstChild("WorldRemotes")
            local ew = wr and wr:FindFirstChild("EnterWorld")
            if ew and ew:IsA("RemoteFunction") then
                ew:InvokeServer(targetWorld)
            elseif ew and ew:IsA("RemoteEvent") then
                ew:FireServer(targetWorld)
            end
        end)
    end)

    -- Layer 2: Panggilan fungsi engine resmi (World.enter, World.warp, enterWorld, warp, enter)
    local w = World or findWorldFromAnySource()
    if w and w.enter then pcall(function() w.enter(targetWorld) end) end
    if w and w.warp then pcall(function() w.warp(targetWorld) end) end
    if enterWorldFn then pcall(function() enterWorldFn(targetWorld) end) end
    if warpFn then pcall(function() warpFn(targetWorld) end) end
    if enterFn then pcall(function() enterFn(targetWorld) end) end

    -- Layer 3: Chat warp command (/warp <world>)
    pcall(function()
        local tcs = game:GetService("TextChatService")
        if tcs and tcs.TextChannels and tcs.TextChannels:FindFirstChild("RBXGeneral") then
            (tcs.TextChannels.RBXGeneral :: any):SendAsync("/warp " .. targetWorld)
        end
    end)
    pcall(function()
        local rep = game:GetService("ReplicatedStorage")
        local say = rep:FindFirstChild("DefaultChatSystemChatEvents") and rep.DefaultChatSystemChatEvents:FindFirstChild("SayMessageRequest")
        if say then
            (say :: any):FireServer("/warp " .. targetWorld, "All")
        end
    end)

    -- Layer 4: UI otomatis jika di MenuGui
    pcall(function()
        local pGui = lp:FindFirstChild("PlayerGui")
        local mGui = pGui and pGui:FindFirstChild("MenuGui")
        if mGui then
            local box: any = mGui:FindFirstChild("WorldName", true) or mGui:FindFirstChild("SearchBox", true) or mGui:FindFirstChild("WorldInput", true) or mGui:FindFirstChild("TextBox", true)
            if not box then
                for _, desc in ipairs(mGui:GetDescendants()) do
                    if desc:IsA("TextBox") and desc.Visible and desc.AbsoluteSize.X > 50 then
                        box = desc
                        break
                    end
                end
            end
            if box and box:IsA("TextBox") then
                box.Text = targetWorld
                local joinBtn: any = mGui:FindFirstChild("Join", true) or mGui:FindFirstChild("Warp", true) or mGui:FindFirstChild("Play", true) or mGui:FindFirstChild("Enter", true)
                if not joinBtn then
                    for _, desc in ipairs(mGui:GetDescendants()) do
                        if (desc:IsA("TextButton") or desc:IsA("ImageButton")) and desc.Visible and desc.AbsoluteSize.X > 40 then
                            local t = string.lower(desc.Name .. " " .. (desc:IsA("TextButton") and desc.Text or ""))
                            if string.find(t, "join") or string.find(t, "warp") or string.find(t, "play") or string.find(t, "enter") then
                                joinBtn = desc
                                break
                            end
                        end
                    end
                end
                if joinBtn and (joinBtn:IsA("TextButton") or joinBtn:IsA("ImageButton")) then
                    pcall(function()
                        if type(firesignal) == "function" then
                            pcall(firesignal, joinBtn.MouseButton1Click)
                            pcall(firesignal, joinBtn.Activated)
                        end
                        VirtualInputManager:SendMouseButtonEvent(joinBtn.AbsolutePosition.X + 10, joinBtn.AbsolutePosition.Y + 10, 0, true, game, 1)
                        task.wait(0.05)
                        VirtualInputManager:SendMouseButtonEvent(joinBtn.AbsolutePosition.X + 10, joinBtn.AbsolutePosition.Y + 10, 0, false, game, 1)
                    end)
                end
            end
        end
    end)
end

rehookWorldPointers = function()
    World = findWorldFromAnySource()
    if World and World.dropList then
        pcall(function()
            dropsTable = PnB_getDropList()
        end)
    end
    refreshBackpackReference(true)
    ensureItemDB()
    ensureItemIcon()
end

-- 🔁 Bind ulang hitFn/setTileFn + bypass debounce setelah masuk world baru (dipakai Auto Rejoin)
local function rebindEngineHooks()
    if World then
        pcall(function()
            local dummyFg = setmetatable({}, {__index = function() return 0 end, __newindex = function() end})
            local dummyBg = setmetatable({}, {__index = function() return 0 end, __newindex = function() end})
            World.placedAt = {fg = dummyFg, bg = dummyBg}
        end)
    end
    local oldHit, oldSet = hitFn, setTileFn
    hitFn = nil
    setTileFn = nil
    pcall(scanHitSetTile)
    hitFn = hitFn or oldHit
    setTileFn = setTileFn or oldSet
    realHitFn = hitFn
    realSetTileFn = setTileFn
end

-- 🌍 Simpan dan lacak nama world
local curW = getCurrentWorldName()
if curW and #curW > 0 then
    state.savedWorldName = curW
    genv.PnB_SavedWorld = curW
end

-- Forward declaration fungsi watchdog rejoin
local startRejoinWatchdog: any = nil

-- Expose global state for diagnostics and control
genv.PnB_State = state
shared.PnB_State = state
_G.PnB_State = state

local function findMatchingSeedId(blockId: number): number?
    if not ItemDB or not ItemDB[blockId] then return nil end
    local rawName = ItemDB[blockId].name or ""
    local cleanName = string.lower((string.gsub(rawName, "`(%S)", "")))
    for id, item in pairs(ItemDB) do
        if type(item) == "table" and item.name then
            local iname = string.lower((string.gsub(item.name, "`(%S)", "")))
            if iname == cleanName .. " seed" or iname == cleanName .. " seeds" then
                return id
            end
        end
    end
    if ItemDB[blockId + 1] and string.find(string.lower(ItemDB[blockId + 1].name or ""), "seed") then
        return blockId + 1
    end
    return nil
end

local function walkToTile(targetX: number, targetY: number?, timeoutSec: number?): boolean
    local maxTime = os.clock() + (timeoutSec or 6.0)
    local targetSafeX = targetX + 0.50
    elevate()
    while os.clock() < maxTime and (state.autoPnB or state.isRelocating or state.isRejoining or state.isWalkingToStand) do
        local curX = PnB_getPX() or targetSafeX
        local curY = PnB_getPY() or ((targetY or 0) + 0.999)
        local diffX = targetSafeX - curX
        local curTileY = math.floor(curY)

        -- Lompat HANYA jika target berada di platform lebih tinggi (targetY < curTileY)
        if targetY and (curTileY > targetY) then
            sendKeySafe(Enum.KeyCode.W, true)
            task.wait(0.18)
            sendKeySafe(Enum.KeyCode.W, false)
        end

        local isArrivedY = true
        if targetY then
            isArrivedY = (math.abs(curTileY - targetY) <= 1)
        end

        if math.abs(diffX) <= 0.30 and isArrivedY then
            sendKeySafe(Enum.KeyCode.A, false)
            sendKeySafe(Enum.KeyCode.D, false)
            return true
        end

        local moveKey = (diffX > 0) and Enum.KeyCode.D or Enum.KeyCode.A
        local stopKey = (diffX > 0) and Enum.KeyCode.A or Enum.KeyCode.D
        sendKeySafe(stopKey, false)
        sendKeySafe(moveKey, true)

        task.wait(0.02)
    end
    sendKeySafe(Enum.KeyCode.A, false)
    sendKeySafe(Enum.KeyCode.D, false)
    local finalX = PnB_getPX() or targetSafeX
    return math.abs(targetSafeX - finalX) <= 0.40
end

local function getOptimalStandX(tileX: number, dirStr: string): number
    if dirStr == "Kanan" then
        return tileX + 0.35 -- Geser ke sisi kiri tile saat hadap Kanan agar hitbox tidak menabrak tile depan
    elseif dirStr == "Kiri" then
        return tileX + 0.65 -- Geser ke sisi kanan tile saat hadap Kiri agar hitbox tidak menabrak tile depan
    end
    return tileX + 0.50
end

local function alignToStand(targetTileX: number, dirStr: string)
    elevate()
    local optimalX = getOptimalStandX(targetTileX, dirStr)
    local curX = PnB_getPX() or optimalX
    if math.abs(curX - optimalX) > 0.08 then
        local key = (curX < optimalX) and Enum.KeyCode.D or Enum.KeyCode.A
        local maxT = os.clock() + 0.30
        sendKeySafe(key, true)
        while os.clock() < maxT do
            local live = PnB_getPX() or optimalX
            if (key == Enum.KeyCode.D and live >= optimalX) or (key == Enum.KeyCode.A and live <= optimalX) then
                break
            end
            task.wait(0.02)
        end
        sendKeySafe(key, false)
        task.wait(0.03)
    end
end

-- 🎯 BALIK KE POS BERDIRI PRESISI (dipakai setelah ambil stok / drop seed)
-- walkToTile berhenti saat selisih <= 0.30 dan langsung lepas tombol, jadi momentum bikin karakter
-- meleset. Di sini: jalan kasar, tunggu karakter diam, koreksi halus dengan tap pendek ke X stand
-- optimal, ulangi sampai selisih <= 0.10 (maks 4 putaran).
local function waitPlayerSettled(maxWait: number)
    local tEnd = os.clock() + maxWait
    local last = PnB_getPX() or 0
    task.wait(0.04)
    while os.clock() < tEnd do
        local now = PnB_getPX() or last
        if math.abs(now - last) < 0.01 then return end
        last = now
        task.wait(0.04)
    end
end

local function returnToStand(tileX: number, tileY: number, dirStr: string): boolean
    elevate()
    local optimalX = getOptimalStandX(tileX, dirStr)
    do
        -- Sudah pas: JANGAN gerak sama sekali
        local x0 = PnB_getPX() or optimalX
        local y0 = PnB_getPY() or (tileY + 0.5)
        if math.abs(x0 - optimalX) <= 0.10 and math.abs(math.floor(y0) - tileY) <= 1 then
            return true
        end
    end
    for _ = 1, 4 do
        local curX = PnB_getPX() or optimalX
        local curY = PnB_getPY() or (tileY + 0.5)
        local offY = math.abs(math.floor(curY) - tileY) > 1

        -- 1. Jauh / beda tinggi: jalan kasar dulu
        if math.abs(curX - optimalX) > 0.50 or offY then
            walkToTile(tileX, tileY, 6.0)
        end
        sendKeySafe(Enum.KeyCode.A, false)
        sendKeySafe(Enum.KeyCode.D, false)
        waitPlayerSettled(0.40)

        -- 2. Koreksi halus: tap pendek, tunggu diam, cek ulang
        local fineEnd = os.clock() + 1.2
        while os.clock() < fineEnd and (state.autoPnB or state.isRelocating) do
            local live = PnB_getPX() or optimalX
            local diff = optimalX - live
            if math.abs(diff) <= 0.08 then break end
            local key = (diff > 0) and Enum.KeyCode.D or Enum.KeyCode.A
            local other = (diff > 0) and Enum.KeyCode.A or Enum.KeyCode.D
            sendKeySafe(other, false)
            sendKeySafe(key, true)
            task.wait(math.abs(diff) > 0.30 and 0.04 or 0.015)
            sendKeySafe(key, false)
            waitPlayerSettled(0.20)
        end

        local fx = PnB_getPX() or optimalX
        local fy = PnB_getPY() or (tileY + 0.5)
        if math.abs(fx - optimalX) <= 0.12 and math.abs(math.floor(fy) - tileY) <= 1 then
            return true
        end
    end
    sendKeySafe(Enum.KeyCode.A, false)
    sendKeySafe(Enum.KeyCode.D, false)
    local ex = PnB_getPX() or optimalX
    print(string.format("[PnB] returnToStand meleset: live X %.2f vs target %.2f", ex, optimalX))
    return false
end

-- Ada drop belum diambil di sekitar tile far-2 (di luar jarak ambil dari Pos Berdiri)?
local function farDropPending(far2X: number, targetY: number): boolean
    local list = PnB_getDropList()
    if not list then return false end
    local cx, cy = far2X + 0.5, targetY + 0.5
    for i = 1, #list do
        local d = list[i]
        if d and not d.taken and not d.taking and (d.n or 0) > 0 and d.x and d.y
            and math.abs(d.x - cx) <= 1.0 and math.abs(d.y - cy) <= 2.5 then
            return true
        end
    end
    return false
end

local function getItemLayer(id: number): string
    if not ItemDB then ensureItemDB() end
    local item = ItemDB and ItemDB[id]
    if item and item.background then
        return "bg"
    end
    return "fg"
end

local function isPlaceableFarmableItem(itemId: number): boolean
    if not itemId or type(itemId) ~= "number" or itemId <= 0 or itemId == 18 or itemId == 32 then return false end
    if not ItemDB then ensureItemDB() end
    local item = ItemDB and ItemDB[itemId]
    if item and type(item) == "table" then
        if item.tool or item.cloth or item.seed or item.consumable or item.wrench then
            return false
        end
        if item.kind == "tool" or item.kind == "cloth" or item.kind == "seed" then
            return false
        end
        local rawName = string.lower(item.name or "")
        if string.find(rawName, "seed") or string.find(rawName, "wrench") or string.find(rawName, "fist") then
            return false
        end
        return true
    end
    -- Fallback jika ItemDB belum siap / item tidak di DB: bolehkan semua ID selain tool (18, 32) dan gem (112)
    return (itemId ~= 18 and itemId ~= 32 and itemId ~= 112)
end

local function removeColorAndSymbols(str: string)
    if not str then return "" end
    local s = string.gsub(str, "`(%S)", "")
    s = string.gsub(s, "Dr%.%s*", "")
    s = string.gsub(s, "%s*%[BOOST%]", "")
    s = string.gsub(s, "%(%d+%)", "")
    s = string.gsub(s, "`{2}|(~{2})", "")
    s = string.gsub(s, "^%s*(.-)%s*$", "%1")
    return s
end

local function sendChat(text: string)
    elevate()
    local tcs = TextChatService :: any
    local channel = tcs:FindFirstChild("TextChannels") and tcs.TextChannels:FindFirstChild("RBXGeneral")
    if channel then
        pcall(function() channel:SendAsync(text) end)
    end
end

local pickerModal: any = nil
local searchBox: any = nil
local populateBlockPicker: any = nil
updatePickButton = nil
updateStatusLabel = nil
local updatePnBButton: any = nil
local updateClaimButton: any = nil
local seedIdInput: any = nil
local seedXInput: any = nil
local seedYInput: any = nil
local standXInput: any = nil
local standYInput: any = nil
local stockXInput: any = nil
local stockYInput: any = nil
local updateSeedUI: any = nil
local updatePosUI: any = nil

-- =========================================================================
-- 🔗 Set Berdiri otomatis mengisi Pos Stok & Pos Drop Seed (Y sama).
-- Stok di KANAN: stok x+2, seed x-2. Stok di KIRI: stok x-2, seed x+2.
-- =========================================================================
state.stockSide = state.stockSide or "Kanan"

local function applyStandOffsets(x: number, y: number)
    local sgn = (state.stockSide == "Kiri") and -1 or 1
    state.stockPos = {x = math.clamp(x + 2 * sgn, 0, 99), y = y}
    state.seedDropPos = {x = math.clamp(x - 2 * sgn, 0, 99), y = y}
    if genv.AutoBreakCustom then
        genv.AutoBreakCustom.StockPos = state.stockPos
        genv.AutoBreakCustom.SeedDropPos = state.seedDropPos
    end
    if updateSeedUI then updateSeedUI() end
    if updatePosUI then updatePosUI() end
end

-- =========================================================================
-- 🧱 MULTI-BLOCK: daftar block terpilih (urutan = prioritas ganti).
-- state.selectedBlockId = block AKTIF yang sedang di-PnB. Kalau stoknya habis,
-- otomatis pindah ke block terpilih berikutnya yang masih ada stok.
-- =========================================================================
state.selectedBlocks = state.selectedBlocks or {}

local function blockSelIndex(id: number?): number?
    for i, b in ipairs(state.selectedBlocks) do
        if b.id == id then return i end
    end
    return nil
end

-- block aktif yang dipilih lewat jalur lain (auto-select / API) ikut masuk daftar
local function syncActiveIntoList()
    if state.selectedBlockId and not blockSelIndex(state.selectedBlockId) then
        table.insert(state.selectedBlocks, 1, {id = state.selectedBlockId, name = state.selectedBlockName or ("Item " .. state.selectedBlockId)})
    end
end

local function setActiveBlock(id: number?, name: string?)
    state.selectedBlockId = id
    state.selectedBlockName = name
    local matchSeed = id and findMatchingSeedId(id) or nil
    state.targetSeedId = matchSeed
    if genv.AutoBreakCustom then genv.AutoBreakCustom.TargetSeedID = matchSeed and tostring(matchSeed) or nil end
    if seedIdInput then seedIdInput.Text = matchSeed and tostring(matchSeed) or "" end
    if updateSeedUI then updateSeedUI() end
    if updatePickButton then updatePickButton() end
end

-- klik di picker: pilih / batal pilih (bisa banyak)
local function toggleSelectedBlock(id: number, name: string)
    syncActiveIntoList()
    local idx = blockSelIndex(id)
    if idx then
        table.remove(state.selectedBlocks, idx)
        if state.selectedBlockId == id then
            local nxt = state.selectedBlocks[1]
            setActiveBlock(nxt and nxt.id or nil, nxt and nxt.name or nil)
        elseif updatePickButton then
            updatePickButton()
        end
    else
        table.insert(state.selectedBlocks, {id = id, name = name})
        if not state.selectedBlockId then
            setActiveBlock(id, name)
        elseif updatePickButton then
            updatePickButton()
        end
    end
end

-- block aktif habis -> pindah ke block terpilih lain yang masih ada stok. return true kalau pindah
local function switchToNextSelectedBlock(): boolean
    syncActiveIntoList()
    local list = state.selectedBlocks
    if #list < 2 then return false end
    refreshBackpackReference(true)
    local curIdx = blockSelIndex(state.selectedBlockId) or 0
    for step = 1, #list - 1 do
        local b = list[((curIdx - 1 + step) % #list) + 1]
        if b and b.id ~= state.selectedBlockId and PnB_getItemCount(b.id) > 0 then
            print(string.format("[PnB] %s habis -> ganti ke %s (x%d)", tostring(state.selectedBlockName), tostring(b.name), PnB_getItemCount(b.id)))
            setActiveBlock(b.id, b.name)
            return true
        end
    end
    return false
end

-- =========================================================================
-- ⚡ ULTRA CLEAN DROP COLLECTION (100% Native - ZERO Teleport & ZERO Glitch)
-- =========================================================================
local function collectDropSync(u13: any): boolean
    if not u13 or u13.taking or type(u13.uid) ~= "number" or (u13.n or 0) <= 0 then return false end
    local now = os.clock()
    if u13.failedUntil and now < u13.failedUntil then return false end
    -- 🛡️ Cooldown readyAt (1.0s delay setelah balok pecah, cegah server menolak take packet)
    if u13.readyAt and now < u13.readyAt then return false end

    elevate()
    u13.pending = nil
    u13.armed = true

    local bp = refreshBackpackReference()
    local n = u13.n or 1
    if u13.id ~= 112 and bp then
        local currentCount = PnB_getItemCount(u13.id)
        local room = (bp.room and bp:room(u13.id)) or (200 - currentCount)
        n = math.min(u13.n, room)
    end

    if n <= 0 then
        u13.failedUntil = now + 1.0
        local app = resolveAppContext()
        if app and app.invUI and app.invUI.bubble then
            pcall(app.invUI.bubble, "(backpack full)")
        end
        return false
    end

    u13.taking = true

    -- 💎 Non-blocking spawn: takeDrop me-yield coroutine menunggu respon server ("took")
    task.spawn(function()
        local cleanUid = math.clamp(math.floor(tonumber(u13.uid) or 0), 0, 4294967295)
        local cleanN = math.clamp(math.floor(tonumber(n) or 1), 1, 65535)
        local success, err = pcall(World.takeDrop, cleanUid, cleanN)
        u13.taking = false
        if not success then
            pcall(healByteNet)
        end

        if success and type(err) == "number" and err > 0 then
            local app = resolveAppContext()

            -- 🌟 Sfx & Animasi terbang ke tas (resmi game engine)
            pcall(function()
                if Sfx and Sfx.play then
                    if u13.id == 112 then
                        Sfx.play("gem_pickup", "object_collect")
                    else
                        Sfx.play("object_collect")
                    end
                end
                if app and type(app.flyToBackpack) == "function" and not u13.flown then
                    u13.flown = true
                    local px = app.PX or 64
                    local vl = app.viewLeft or 0
                    local vt = app.viewTop or 0
                    app.flyToBackpack(u13.id, Vector2.new((u13.x - vl) * px, (u13.y - vt) * px))
                end
            end)

            -- 🎒 Update tas lokal & console log resmi
            pcall(function()
                if u13.id ~= 112 then
                    local added = false
                    if app and app.inv and type(app.inv.add) == "function" then
                        local okA, res = pcall(function() return app.inv:add(u13.id, err) end)
                        if okA then added = true end
                    end
                    if not added and bp and type(bp.add) == "function" then
                        pcall(function() bp:add(u13.id, err) end)
                    end
                    if app and app.inv and app.inv.changed then
                        pcall(function() app.inv.changed:Fire() end)
                    end
                    if app and app.invUI and type(app.invUI.refresh) == "function" then
                        pcall(app.invUI.refresh)
                    end
                    local v1 = ItemDB and ItemDB[u13.id]
                    if v1 and app and app.invUI and app.invUI.console then
                        pcall(app.invUI.console, string.format("`5[``Collect`5]`` You collected `w%d %s``!", err, v1.name))
                    end
                else
                    if app and app.invUI and app.invUI.addGems then
                        pcall(app.invUI.addGems, err)
                    end
                end
            end)

            if updatePickButton then
                pcall(updatePickButton)
            end

            -- 🧹 Bersihkan drop dari dunia game (menghilangkan bug visual klaim berulang-ulang)
            pcall(function()
                local remainingN = (u13.n or err) - err
                if app and type(app.setDropCount) == "function" then
                    pcall(app.setDropCount, u13, remainingN)
                elseif setDropCount then
                    pcall(setDropCount, u13, remainingN)
                end

                if remainingN <= 0 then
                    local dList = PnB_getDropList()
                    if dList then
                        local idx = table.find(dList, u13)
                        if idx then table.remove(dList, idx) end
                    end
                    if dropsTable then
                        local idx2 = table.find(dropsTable, u13)
                        if idx2 then table.remove(dropsTable, idx2) end
                    end
                    u13.n = 0
                    u13.taken = true
                    if u13.frame then
                        pcall(function() u13.frame:Destroy() end)
                        u13.frame = nil
                    end
                else
                    u13.n = remainingN
                    u13.flown = nil
                    if u13.frame then u13.frame.Visible = not u13.culled end
                end
            end)
        else
            -- Refused oleh server: beri cooldown jeda agar tidak spamming
            u13.failCount = (u13.failCount or 0) + 1
            if u13.failCount >= 3 then
                -- Drop ditolak server 3x: JANGAN dihapus dari layar (drop masih ada di server, nanti muncul lagi
                -- saat rejoin). Cukup dilewati 10 detik lalu dicoba lagi.
                local nowRef = os.clock()
                if nowRef - (u13.lastRefuseLog or 0) > 10 then
                    u13.lastRefuseLog = nowRef
                    print(string.format("[PnB] drop id=%s uid=%s x=%.1f y=%.1f jml=%s ditolak server 3x, dilewati 10 detik (tidak dihapus).",
                        tostring(u13.id), tostring(u13.uid), tonumber(u13.x) or 0, tonumber(u13.y) or 0, tostring(u13.n)))
                end
                u13.failCount = 0
                u13.refused = nowRef
                u13.failedUntil = nowRef + 10
                u13.skipUntil = nowRef + 10
                u13.flown = nil
                if u13.frame then
                    u13.frame.Visible = not u13.culled
                end
            else
                u13.refused = os.clock()
                u13.failedUntil = os.clock() + 0.15
                u13.flown = nil
                if u13.frame then
                    u13.frame.Visible = not u13.culled
                end
            end
        end
    end)

    return true
end

local isScanningDrops = false
local lastScanTime = 0
local function vacuumNearbyDrops()
    if not state.autoClaim then return end
    -- ⏸️ Fase taruh+hancurkan batch: JANGAN ambil drop dulu (cegah ghost item). Diambil di collectDropsAfterBreak.
    if os.clock() < (state.deferVacuumUntil or 0) then return end
    local now = os.clock()
    -- Perlindungan terhadap thread deadlock: reset jika scan berjalan > 0.30s
    if isScanningDrops and (now - lastScanTime) < 0.30 then return end
    isScanningDrops = true
    lastScanTime = now
    elevate()

    pcall(function()
        local curX = PnB_getPX() or (state.standPos and (state.standPos.x + 0.50)) or 0
        local curY = PnB_getPY() or (state.standPos and (state.standPos.y + 0.50)) or 0
        if curX == 0 then return end

        local list = PnB_getDropList()
        if not list then return end
        local totalDrops = #list
        if totalDrops == 0 then return end

        local maxRange = state.maxCollectRange or 2.20
        local maxRangeSq = maxRange * maxRange
        local sPos = state.seedDropPos or (genv.AutoBreakCustom and genv.AutoBreakCustom.SeedDropPos)
        local sId = state.targetSeedId 
            or (genv.AutoBreakCustom and tonumber(genv.AutoBreakCustom.TargetSeedID))
            or findMatchingSeedId(state.selectedBlockId)

        local targets = {}
        for i = 1, totalDrops do
            local d = list[i]
            if d and not d.taking and not d.taken and type(d.uid) == "number" and (d.n or 0) > 0 and d.x and d.y then
                if not d.readyAt or now >= d.readyAt then
                    local isFailed = d.failedUntil and now < d.failedUntil
                    if not isFailed then
                        local dx = d.x - curX
                        if dx <= 2.8 and dx >= -2.8 then
                            local dy = d.y - curY
                            if dy <= 2.8 and dy >= -3.5 then
                                -- 🛡️ EXCLUDE SEED DROP PILE: HANYA abaikan jika item ini memang seed target
                                local isSeedDropPile = false
                                if sPos and sId and d.id == sId then
                                    local sx = d.x - (sPos.x + 0.50)
                                    local sy = d.y - (sPos.y + 0.50)
                                    if (sx * sx + sy * sy) <= 0.36 then -- FIX: radius 1.5 -> 0.6 tile, seed di tile sebelah Pos Drop tidak lagi diabaikan
                                        isSeedDropPile = true
                                    end
                                end

                                if not isSeedDropPile then
                                    local clampedY = math.clamp(d.y, curY - 2.0, curY)
                                    local cdy = d.y - clampedY
                                    local distSq = dx * dx + cdy * cdy
                                    if distSq <= maxRangeSq then
                                        table.insert(targets, {drop = d, distSq = distSq})
                                        if #targets >= 12 then break end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        if #targets > 0 then
            if #targets > 1 then
                table.sort(targets, function(a, b) return a.distSq < b.distSq end)
            end
            for _, entry in ipairs(targets) do
                if not state.autoClaim then break end
                collectDropSync(entry.drop)
            end
        end
    end)

    isScanningDrops = false
end

-- Drop yang layak diambil dari posisi pemain sekarang (aturan sama dengan vacuumNearbyDrops)
local function getCollectableDrops(curX: number, curY: number): {any}
    local out = {}
    local list = PnB_getDropList()
    if not list then return out end
    local maxRange = state.maxCollectRange or 2.20
    local maxRangeSq = maxRange * maxRange
    local sPos = state.seedDropPos or (genv.AutoBreakCustom and genv.AutoBreakCustom.SeedDropPos)
    local sId = state.targetSeedId
        or (genv.AutoBreakCustom and tonumber(genv.AutoBreakCustom.TargetSeedID))
        or findMatchingSeedId(state.selectedBlockId)
    for i = 1, #list do
        local d = list[i]
        if d and not d.taken and type(d.uid) == "number" and (d.n or 0) > 0 and d.x and d.y
            and not (d.skipUntil and os.clock() < d.skipUntil) then
            local dx = d.x - curX
            local dy = d.y - curY
            if dx <= 2.8 and dx >= -2.8 and dy <= 2.8 and dy >= -3.5 then
                local isSeedPile = false
                if sPos and sId and d.id == sId then
                    local sx = d.x - (sPos.x + 0.50)
                    local sy = d.y - (sPos.y + 0.50)
                    if (sx * sx + sy * sy) <= 0.36 then isSeedPile = true end
                end
                if not isSeedPile then
                    local cdy = d.y - math.clamp(d.y, curY - 2.0, curY)
                    if dx * dx + cdy * cdy <= maxRangeSq then
                        table.insert(out, d)
                    end
                end
            end
        end
    end
    return out
end

-- 📦 AMBIL DROP SETELAH SEMUA BLOK HANCUR (anti ghost-item)
-- Dipanggil SETELAH seluruh blok batch (1 / 2 / 3 / 6 / custom) selesai dihancurkan.
-- Drop diambil SATU PER SATU, dikelompokkan per tile (urutan = urutan tile), tiap take ditunggu
-- sampai selesai. Diulang sampai tidak ada drop yang masih mengambang, baru loop berikutnya jalan.
local function collectDropsAfterBreak(tiles: {{x: number, y: number}}?)
    if not state.autoClaim then
        state.deferVacuumUntil = 0
        return
    end
    state.deferVacuumUntil = os.clock() + 12 -- tahan vacuum otomatis selama batch collect
    task.wait(0.03) -- beri waktu drop muncul / mendarat

    local deadline = os.clock() + 6.0
    local lastCount = math.huge
    local stall = 0
    local round = 0

    while state.autoPnB and state.autoClaim and os.clock() < deadline do
        local curX = PnB_getPX() or 0
        local curY = PnB_getPY() or 0
        local eligible = getCollectableDrops(curX, curY)
        if #eligible == 0 then break end
        round += 1

        -- urutkan per tile: drop yang paling dekat kolom tile 1, lalu tile 2, dst.; sisanya di akhir
        local ordered, used = {}, {}
        for _, t in ipairs(tiles or {}) do
            local cx, cy = t.x + 0.5, t.y + 0.5
            local bucket = {}
            for _, d in ipairs(eligible) do
                if not used[d] and math.abs(d.x - cx) <= 1.0 then
                    used[d] = true
                    table.insert(bucket, d)
                end
            end
            table.sort(bucket, function(a, b)
                return (a.x - cx)^2 + (a.y - cy)^2 < (b.x - cx)^2 + (b.y - cy)^2
            end)
            for _, d in ipairs(bucket) do table.insert(ordered, d) end
        end
        for _, d in ipairs(eligible) do
            if not used[d] then table.insert(ordered, d) end
        end

        if updateStatusLabel then
            updateStatusLabel(string.format("📦 Ambil %d drop satu per satu (putaran %d)...", #ordered, round))
        end

        for _, d in ipairs(ordered) do
            if not (state.autoPnB and state.autoClaim) then break end
            if not d.taken and (d.n or 0) > 0 then
                -- tunggu drop siap diambil (cooldown readyAt), maks 1.2 detik
                local readyWait = os.clock() + 1.2
                while d.readyAt and os.clock() < d.readyAt and os.clock() < readyWait do
                    task.wait(0.01)
                end
                d.failedUntil = nil
                if collectDropSync(d) then
                    -- tunggu respon server untuk drop ini sebelum lanjut ke drop berikutnya
                    local t0 = os.clock()
                    while d.taking and os.clock() - t0 < 1.0 do task.wait(0.01) end
                    task.wait(0.01)
                end
            end
        end

        -- verifikasi: kalau jumlah drop tersisa tidak berkurang 3 putaran berturut-turut, berhenti menunggu
        local remaining = #getCollectableDrops(PnB_getPX() or curX, PnB_getPY() or curY)
        if remaining >= lastCount then stall += 1 else stall = 0 end
        lastCount = remaining
        if remaining == 0 then break end
        if stall >= 3 then
            print(string.format("[PnB] %d drop masih mengambang & tidak bisa diambil, lanjut loop.", remaining))
            break
        end
        task.wait(0.02)
    end

    state.deferVacuumUntil = 0 -- lepas tahanan: vacuum otomatis jalan lagi
    vacuumNearbyDrops()        -- sapu terakhir (gems / sisa)
end

local function startClaimWorker()
    isScanningDrops = false
    if state.claimThread then
        task.cancel(state.claimThread)
        state.claimThread = nil
    end

    state.claimThread = task.spawn(function()
        elevate()
        print("[PnB AutoClaim] Background Claim Worker berjalan (Optimized 0.15s).")
        while state.autoClaim do
            vacuumNearbyDrops()
            task.wait(0.15)
        end
        print("[PnB AutoClaim] Background Claim Worker berhenti.")
    end)
end

local function checkCaptchaClaim(rawText: string)
    if not state.autoClaim or not rawText or type(rawText) ~= "string" then return end
    local match = string.match(rawText, "/claim%s+([%w%d%p]+)") or string.match(rawText, "claim%s+([%w%d%p]+)")
    if match then
        local code = removeColorAndSymbols(match)
        if code and #code > 0 then
            print("[PnB AutoClaim] Captcha /claim terdeteksi. Kode:", code)
            task.delay(0.35, function()
                sendChat("/claim " .. code)
            end)
        end
    end
end

if WorldRemotes and WorldRemotes:FindFirstChild("WorldNotice") then
    local noticeConn = WorldRemotes.WorldNotice.OnClientEvent:Connect(function(msg)
        elevate()
        if type(msg) == "string" then
            checkCaptchaClaim(msg)
        end
    end)
    table.insert(state.connections, noticeConn)
end

if (TextChatService :: any):FindFirstChild("MessageReceived") then
    local chatConn = (TextChatService :: any).MessageReceived:Connect(function(textChatMessage: any)
        elevate()
        if textChatMessage and textChatMessage.Text then
            checkCaptchaClaim(textChatMessage.Text)
        end
    end)
    table.insert(state.connections, chatConn)
end

if WorldRemotes and WorldRemotes:FindFirstChild("DropAdded") then
    local dropConn = WorldRemotes.DropAdded.OnClientEvent:Connect(function(...)
        elevate()
        if state.autoClaim and not state.autoPnB then
            task.spawn(vacuumNearbyDrops)
        end
    end)
    table.insert(state.connections, dropConn)
end

local function handleInventoryUpdate()
    refreshBackpackReference()
    task.defer(function()
        if updatePickButton then updatePickButton() end
        if pickerModal and pickerModal.Visible and populateBlockPicker then
            populateBlockPicker(searchBox and searchBox.Text or "")
        end
    end)
end

if WorldRemotes and WorldRemotes:FindFirstChild("InventorySync") then
    local invConn = WorldRemotes.InventorySync.OnClientEvent:Connect(function(...)
        elevate()
        handleInventoryUpdate()
    end)
    table.insert(state.connections, invConn)
end

if WorldRemotes and WorldRemotes:FindFirstChild("ItemsGiven") then
    local itemsGivenConn = WorldRemotes.ItemsGiven.OnClientEvent:Connect(function(...)
        elevate()
        handleInventoryUpdate()
    end)
    table.insert(state.connections, itemsGivenConn)
end

-- 🛡️ Staff Join Listener (Otomatis matikan bot jika ada staff/moderator masuk world)
local playerAddedConn = Players.PlayerAdded:Connect(function(player)
    elevate()
    task.wait(0.5)
    if isStaffMember(player) then
        if state.autoPnB then
            state.autoPnB = false
            if updatePnBButton then updatePnBButton() end
            if updateStatusLabel then updateStatusLabel("🚨 STAFF MASUK: " .. player.Name .. "! PnB STOP!") end
            print("[PnB Shield] Staff terdeteksi masuk (" .. player.Name .. ")! Auto PnB dinonaktifkan.")
        end
    end
end)
table.insert(state.connections, playerAddedConn)

-- 🛡️ ModNotice Listener (Otomatis matikan bot jika ada peringatan moderator)
if WorldRemotes and WorldRemotes:FindFirstChild("ModNotice") then
    local modNoticeConn = WorldRemotes.ModNotice.OnClientEvent:Connect(function(noticeText)
        elevate()
        if state.autoPnB then
            state.autoPnB = false
            if updatePnBButton then updatePnBButton() end
            if updateStatusLabel then updateStatusLabel("🚨 MOD NOTICE DITERIMA! PnB STOP!") end
            print("[PnB Shield] ModNotice diterima! Auto PnB dihentikan.")
        end
    end)
    table.insert(state.connections, modNoticeConn)
end

-- 🛡️ World Closed & Leave World Listeners
if WorldRemotes and WorldRemotes:FindFirstChild("WorldClosed") then
    local wcConn = WorldRemotes.WorldClosed.OnClientEvent:Connect(function()
        elevate()
        if state.autoPnB then
            state.wasRunningBeforeDisconnect = true
            state.autoPnB = false
            if updatePnBButton then updatePnBButton() end
            if updateStatusLabel then updateStatusLabel("World Ditutup! PnB Dihentikan.") end
        end
    end)
    table.insert(state.connections, wcConn)
end

if WorldRemotes and WorldRemotes:FindFirstChild("LeaveWorld") then
    local lwConn = WorldRemotes.LeaveWorld.OnClientEvent:Connect(function()
        elevate()
        if state.autoPnB then
            state.wasRunningBeforeDisconnect = true
            state.autoPnB = false
            if updatePnBButton then updatePnBButton() end
            if updateStatusLabel then updateStatusLabel("Keluar World! PnB Dihentikan.") end
        end
    end)
    table.insert(state.connections, lwConn)
end

local function placeTile(tx: number, ty: number, blockId: number): boolean
    if not state.autoPnB or not blockId then return false end
    if PnB_getItemCount(blockId) <= 0 then
        refreshBackpackReference(true)
        if PnB_getItemCount(blockId) <= 0 then return false end
    end
    elevate()

    -- 🛡️ Cek batas dan izin build sebelum menaruh
    if not canBuildAt(tx, ty) then
        return false
    end

    local layer = getItemLayer(blockId)
    local targetWorld = (layer == "bg") and World.bg or World.fg
    -- Jangan taruh jika tile sudah terisi pada layer ini
    if targetWorld and targetWorld[ty] and targetWorld[ty][tx] and targetWorld[ty][tx] ~= 0 then
        return false
    end

    -- 🛡️ Reset action debounce engine sebelum menaruh
    if World then
        World.actAt = 0
        World.punchReady = 0
    end

    local bp = refreshBackpackReference()
    if bp and type(bp.select) == "function" then
        pcall(function() bp:select(blockId) end)
    end
    local app = resolveAppContext()
    if app and app.inv and type(app.inv.select) == "function" then
        pcall(function() app.inv:select(blockId) end)
    end

    -- Beri jeda mikro 30ms agar game server & engine mencatat item aktif di tangan
    task.wait(0.03)

    local placedOk = safePlaceTile(layer, tx, ty, blockId, false)
    state.lastPlaceAt = os.clock()

    -- 🔊 Suara menaruh (put) balok normal pada umumnya
    if Sfx and origSfxPlay then
        origSfxPlay("tile_created")
    end

    -- 🛡️ Humanized Place Delay (+ variasi acak natural 12-35ms)
    task.wait(state.placeDelay + (math.random(12, 35) / 1000))

    local placedTile = targetWorld and targetWorld[ty] and targetWorld[ty][tx] or 0
    return (placedTile == blockId) or (placedOk == true)
end

local function placeTileFast(tx: number, ty: number, blockId: number): boolean
    if not state.autoPnB or not blockId then return false end
    if PnB_getItemCount(blockId) <= 0 then
        refreshBackpackReference(true)
        if PnB_getItemCount(blockId) <= 0 then return false end
    end
    elevate()

    -- 🛡️ Cek batas dan izin build sebelum menaruh
    if not canBuildAt(tx, ty) then
        return false
    end

    local layer = getItemLayer(blockId)
    local targetWorld = (layer == "bg") and World.bg or World.fg
    if targetWorld and targetWorld[ty] and targetWorld[ty][tx] and targetWorld[ty][tx] ~= 0 then
        return false
    end

    -- 🛡️ Reset action debounce engine sebelum menaruh
    if World then
        World.actAt = 0
        World.punchReady = 0
    end

    local bp = refreshBackpackReference()
    if bp and type(bp.select) == "function" then
        pcall(function() bp:select(blockId) end)
    end
    local app = resolveAppContext()
    if app and app.inv and type(app.inv.select) == "function" then
        pcall(function() app.inv:select(blockId) end)
    end
    task.wait(0.03)

    local placedOk = safePlaceTile(layer, tx, ty, blockId, false)
    state.lastPlaceAt = os.clock()

    -- 🔊 Suara menaruh (put) balok normal pada umumnya
    if Sfx and origSfxPlay then
        origSfxPlay("tile_created")
    end
    return true
end

-- ⏱️ Jeda minimum put -> pukul. Pukulan pada blok yang baru ditaruh (< ~0.3s) bisa diabaikan server,
-- tapi client sudah menganggap blok hancur -> blok "balik lagi" saat server mengirim koreksi.
local PLACE_TO_HIT_DELAY = 0.35
local function waitPlaceDebounce()
    local need = (state.lastPlaceAt or 0) + PLACE_TO_HIT_DELAY - os.clock()
    if need > 0 then task.wait(need) end
end

-- ✅ Pastikan blok benar-benar hancur. Tunggu koreksi server, cek ulang data tile, pukul ulang kalau balik lagi.
local function ensureTilesBroken(tiles: {{x: number, y: number}}, layer: string): boolean
    for round = 1, 3 do
        task.wait(0.18) -- beri waktu server mengirim koreksi (rollback) sebelum dicek
        local tw = (layer == "bg") and World.bg or World.fg
        local remaining = {}
        for _, t in ipairs(tiles) do
            if tw and tw[t.y] and (tw[t.y][t.x] or 0) ~= 0 then
                table.insert(remaining, t)
            end
        end
        if #remaining == 0 then return true end

        print(string.format("[PnB] %d blok balik lagi / belum hancur (cek %d/3), pukul ulang.", #remaining, round))
        waitPlaceDebounce()
        local bpFist = refreshBackpackReference()
        if bpFist and type(bpFist.select) == "function" then pcall(function() bpFist:select(18) end) end
        for _, t in ipairs(remaining) do
            local hits = 0
            while state.autoPnB and hits < 12 do
                local cur = tw and tw[t.y] and tw[t.y][t.x] or 0
                if cur == 0 then break end
                if World then
                    World.actAt = 0
                    World.punchReady = 0
                end
                safeHit(t.x, t.y, true)
                hits += 1
                task.wait(math.max(0.06, state.punchDelay))
            end
        end
        if not state.autoPnB then return false end
    end
    task.wait(0.18)
    local tw = (layer == "bg") and World.bg or World.fg
    for _, t in ipairs(tiles) do
        if tw and tw[t.y] and (tw[t.y][t.x] or 0) ~= 0 then return false end
    end
    return true
end

local function breakTile(tx: number, ty: number, blockId: number?)
    if not state.autoPnB then return end
    elevate()

    if not canPunchAt(tx, ty) then
        return
    end

    local bp = refreshBackpackReference()
    if bp and type(bp.select) == "function" then
        pcall(function() bp:select(18) end) -- Fist
    end
    local app = resolveAppContext()
    if app and app.inv and type(app.inv.select) == "function" then
        pcall(function() app.inv:select(18) end)
    end
    task.wait(0.03)

    local layer = blockId and getItemLayer(blockId) or "fg"
    waitPlaceDebounce()
    local maxAttempts = 35
    local attempts = 0
    while attempts < maxAttempts and state.autoPnB do
        local targetWorld = (layer == "bg") and World.bg or World.fg
        local currentBlock = targetWorld and targetWorld[ty] and targetWorld[ty][tx] or 0
        if currentBlock == 0 then
            if attempts == 0 then
                task.wait(0.04)
                currentBlock = targetWorld and targetWorld[ty] and targetWorld[ty][tx] or 0
                if currentBlock == 0 then break end
            else
                break
            end
        end

        -- 🛡️ Bypass punch cooldown internal game engine (reset debounce)
        if World then
            World.actAt = 0
            World.punchReady = 0
        end

        local punchedOk = safeHit(tx, ty, true)
        attempts = attempts + 1
        
        -- ⚡ Instant vacuum jika ada gem / drop keluar saat memukul (non-blocking)
        if state.autoClaim then
            task.spawn(vacuumNearbyDrops)
        end
        
        -- ⚡ Break Delay Snappy & Aman
        task.wait(math.max(0.06, state.punchDelay))
    end

    -- ✅ Verifikasi blok benar-benar hancur di server (dulu tile dipaksa 0 lokal -> blok balik lagi saat server koreksi)
    ensureTilesBroken({{x = tx, y = ty}}, layer)

    -- ⚡ Instant vacuum seketika balok pecah (mencegah penumpukan)
    if state.autoClaim then
        task.spawn(vacuumNearbyDrops)
    end

    -- 🛡️ Post-Break Cooldown Humanis (140ms + jitter): Beri jeda wajar agar cooldown punch server selesai sebelum put berikutnya
    task.wait(0.14 + (math.random(10, 25) / 1000))
end

-- PATCH: cache hasil getgc agar tidak scan ratusan ribu fungsi di tiap put (penyebab FPS drop)
local cachedPutDown: any = nil
local lastPutDownScan = 0
local function getNativePutDown(): any
    if cachedPutDown then return cachedPutDown end
    if lastPutDownScan ~= 0 and (os.clock() - lastPutDownScan) < 15 then return nil end
    lastPutDownScan = os.clock()
    if getgc then
        local okF, fns = pcall(getgc, false)
        if okF and type(fns) == "table" then
            for _, fn in ipairs(fns) do
                if typeof(fn) == "function" and (islclosure == nil or islclosure(fn)) and debug.getinfo(fn).name == "putDown" then
                    cachedPutDown = fn
                    return fn
                end
            end
        end
    end
    return nil
end

local function performDrop(id: number, count: number, targetX: number, targetY: number): boolean
    local dropAmount = math.min(count, 200)
    if dropAmount <= 0 then return false end

    elevate()
    local tileX = math.floor(targetX)
    local tileY = math.floor(targetY)
    local dropX = tileX + 0.50
    local dropY = tileY + 0.50
    local netObj = ensureNet()
    local bp = refreshBackpackReference()
    local startCount = PnB_getItemCount(id)

    -- 1. Cek apakah target tile adalah Display Box
    local isDisplay = false
    if World then
        if World.displays and type(World.displays.get) == "function" then
            local ok, disp = pcall(World.displays.get, tileX, tileY)
            if ok and disp ~= nil then
                isDisplay = true
            end
        end
        if not isDisplay and World.fg and World.fg[tileY] then
            local fgId = World.fg[tileY][tileX]
            if fgId and fgId > 0 then
                local item = ItemDB and ItemDB[fgId]
                if item and item.display then
                    isDisplay = true
                end
            end
        end
    end

    if isDisplay then
        -- 🌟 Eksekusi resmi game engine: World.displayPut(tileX, tileY, itemId, count, dropX)
        -- Sesuai dekompilasi baris 7371 / 18694:
        -- a1 = tileX, a2 = tileY, a3 = id, a4 = count, a5 = dropX
        if World and type(World.displayPut) == "function" then
            pcall(World.displayPut, tileX, tileY, id, dropAmount, dropX)
            task.wait(0.25)
            local curCount = PnB_getItemCount(id)
            if curCount < startCount then
                print(string.format("[PnB Drop] Sukses deposit %d item (%d) ke Display Box (%d,%d). Sisa di tas: %d", dropAmount, id, tileX, tileY, curCount))
                return true
            end
        end
    end

    -- 2. Fallback: Native putDown game client (Drop Player Asli ke lantai)
    -- Sesuai baris 1071 / 2085: putDown(id, count, x, y)
    local putDown = getNativePutDown()
    if putDown then
        local ok = pcall(putDown, id, dropAmount, dropX, dropY)
        if ok then
            pcall(function()
                local app = resolveAppContext()
                local curBp = refreshBackpackReference()
                local removed = false
                if app and app.inv and type(app.inv.remove) == "function" then
                    local okR, res = pcall(function() return app.inv:remove(id, dropAmount) end)
                    if okR and res == true then removed = true end
                end
                if not removed and curBp and curBp.remove then
                    curBp:remove(id, dropAmount)
                end
                if app and app.inv and app.inv.changed then
                    pcall(function() app.inv.changed:Fire() end)
                end
                if app and app.invUI and type(app.invUI.refresh) == "function" then
                    pcall(app.invUI.refresh)
                end
            end)
            if updatePickButton then pcall(updatePickButton) end
            if updateSeedUI then pcall(updateSeedUI) end
            print(string.format("[PnB Drop] Sukses putDown %d seed (ID %d) di (%.1f, %.1f).", dropAmount, id, dropX, dropY))
            return true
        end
    end

    -- 3. Fallback langsung via Net.drop.send
    if netObj and netObj.drop and netObj.drop.send then
        local cleanDropId = math.clamp(math.floor(tonumber(id) or 0), 0, 65535)
        local cleanDropN = math.clamp(math.floor(tonumber(dropAmount) or 1), 1, 65535)
        local okSend = pcall(function()
            netObj.drop.send({
                id = cleanDropId,
                n = cleanDropN,
                x = dropX,
                y = dropY,
            })
        end)
        if not okSend then
            pcall(healByteNet)
        end
        task.wait(0.15)
        pcall(function()
            local app = resolveAppContext()
            local curBp = refreshBackpackReference()
            local removed = false
            if app and app.inv and type(app.inv.remove) == "function" then
                local okR, res = pcall(function() return app.inv:remove(id, dropAmount) end)
                if okR and res == true then removed = true end
            end
            if not removed and curBp and curBp.remove then
                curBp:remove(id, dropAmount)
            end
            if app and app.inv and app.inv.changed then
                pcall(function() app.inv.changed:Fire() end)
            end
            if app and app.invUI and type(app.invUI.refresh) == "function" then
                pcall(app.invUI.refresh)
            end
        end)
        if updatePickButton then pcall(updatePickButton) end
        if updateSeedUI then pcall(updateSeedUI) end
        print(string.format("[PnB Drop] Sukses Net.drop.send %d item (%d) ke lantai (%d,%d).", dropAmount, id, tileX, tileY))
        return true
    end

    return false
end

local function startPnBWorker()
    if state.pnbThread then
        task.cancel(state.pnbThread)
        state.pnbThread = nil
    end

    state.pnbThread = task.spawn(function()
        elevate()
        print("[PnB] Auto PnB dimulai...")

        -- 🛡️ 1. Staff Check on Start:
        local hasStaff, staffName = checkAnyStaffPresent()
        if hasStaff then
            state.autoPnB = false
            if updatePnBButton then updatePnBButton() end
            if updateStatusLabel then updateStatusLabel("🚨 STAFF TERDETEKSI: " .. (staffName or "Staff") .. "!") end
            print("[PnB Shield] Ada staff di world saat start (" .. tostring(staffName) .. ")! Membatalkan.")
            return
        end

        -- 🎯 Posisi Berdiri: Jika belum ditentukan di state, ambil dari input UI atau genv
        if not state.standPos then
            if standXInput and standYInput then
                local sx = tonumber(standXInput.Text)
                local sy = tonumber(standYInput.Text)
                if sx and sy then
                    state.standPos = {x = math.floor(sx), y = math.floor(sy)}
                end
            end
            if not state.standPos and genv.AutoBreakCustom and genv.AutoBreakCustom.StandPos then
                local sp = genv.AutoBreakCustom.StandPos
                if sp and sp.x and sp.y then
                    state.standPos = {x = math.floor(sp.x), y = math.floor(sp.y)}
                end
            end
        end

        local startAnchorX = PnB_getPX() or 0
        local startAnchorY = PnB_getPY() or 0
        local anchorTileX = math.floor(startAnchorX)
        local anchorTileY = math.floor(startAnchorY)
        local initialWorldName = getCurrentWorldName()
        local dir = (state.direction == "Kiri") and -1 or 1

        -- 🎯 Posisi Berdiri: Jika sudah ditentukan oleh user, PERTAHANKAN dan jalan ke sana!
        -- JANGAN PERNAH menimpa StandPos yang sudah ada dengan posisi start saat ini.
        if state.standPos then
            anchorTileX = state.standPos.x
            anchorTileY = state.standPos.y
            local curLiveX = PnB_getPX() or (anchorTileX + 0.50)
            local curLiveY = PnB_getPY() or (anchorTileY + 0.50)
            local curDist = math.abs(curLiveX - (anchorTileX + 0.50))
            if curDist > 0.45 or math.abs(math.floor(curLiveY) - anchorTileY) > 1 then
                if updateStatusLabel then updateStatusLabel(string.format("🚶 Menuju Pos Berdiri (%d,%d)...", anchorTileX, anchorTileY)) end
                walkToTile(anchorTileX, anchorTileY, 6.0)
            end
        else
            state.standPos = {x = anchorTileX, y = anchorTileY}
            if genv.AutoBreakCustom then genv.AutoBreakCustom.StandPos = state.standPos end
            if updatePosUI then updatePosUI() end
        end

        -- 🛡️ Kalibrasi posisi berdiri yang presisi dan aman agar tidak overlap tile depan
        alignToStand(anchorTileX, state.direction)
        local safeAnchorX = getOptimalStandX(anchorTileX, state.direction)

        local consecutiveFails = 0
        local lastWorldKeepAlive = os.clock()

        while state.autoPnB do
            elevate()

            -- 🛡️ Micro-Movement Keep-Alive (Setiap 2.5 menit untuk mereset Inactivity Watchdog server world Growblox)
            if state.keepAliveTwitch == true and os.clock() - lastWorldKeepAlive >= 150 then
                lastWorldKeepAlive = os.clock()
                pcall(function()
                    sendKeySafe(Enum.KeyCode.D, true)
                    task.wait(0.02)
                    sendKeySafe(Enum.KeyCode.D, false)
                    task.wait(0.01)
                    sendKeySafe(Enum.KeyCode.A, true)
                    task.wait(0.02)
                    sendKeySafe(Enum.KeyCode.A, false)
                end)
            end

            -- 🛡️ Real-Time Staff Guard (Pemeriksaan berkala setiap putaran PnB):
            local hasStaffNow, staffNameNow = checkAnyStaffPresent()
            if hasStaffNow then
                state.autoPnB = false
                sendKeySafe(Enum.KeyCode.A, false)
                sendKeySafe(Enum.KeyCode.D, false)
                if updatePnBButton then updatePnBButton() end
                if updateStatusLabel then updateStatusLabel("🚨 STAF TERDETEKSI: " .. (staffNameNow or "Staff") .. "! (Safe Stop)") end
                print("[PnB Shield] Staf terdeteksi di world (" .. tostring(staffNameNow) .. ")! Menghentikan PnB seketika demi keamanan.")
                break
            end

            -- 🛡️ 2. World Change / Exit Check:
            local liveW = getCurrentWorldName()
            if initialWorldName and liveW and liveW ~= initialWorldName then
                state.autoPnB = false
                if updatePnBButton then updatePnBButton() end
                if updateStatusLabel then updateStatusLabel("⚠️ World berganti! PnB Dihentikan.") end
                print("[PnB Shield] World berubah dari " .. tostring(initialWorldName) .. " ke " .. tostring(liveW))
                break
            end

            -- 🛡️ 3. Safety Boundary & Displacement Recovery:
            if not state.isRelocating then
                local liveX = PnB_getPX() or anchorTileX
                local liveY = PnB_getPY() or anchorTileY
                if math.abs(liveX - anchorTileX) > 4 or math.abs(liveY - anchorTileY) > 4 then
                    -- Alih-alih langsung mematikan bot saat tergeser / respawn ke White Door, otomatis berjalan kembali ke Pos Berdiri!
                    local st = state.standPos or {x = anchorTileX, y = anchorTileY}
                    if updateStatusLabel then updateStatusLabel(string.format("🚶 Karakter bergeser! Kembali ke Pos Berdiri (%d,%d)...", st.x, st.y)) end
                    print(string.format("[PnB Recovery] Karakter bergeser (live: %.1f,%.1f vs anchor: %d,%d). Berjalan kembali...", liveX, liveY, anchorTileX, anchorTileY))
                    state.isRelocating = true
                    local arrived = walkToTile(st.x, st.y, 8.0)
                    state.isRelocating = false
                    if not arrived then
                        state.autoPnB = false
                        if updatePnBButton then updatePnBButton() end
                        if updateStatusLabel then updateStatusLabel("⚠️ Gagal kembali ke posisi berdiri! PnB Stop.") end
                        print("[PnB Shield] Gagal kembali ke anchor! Auto PnB dimatikan.")
                        break
                    else
                        anchorTileX = st.x
                        anchorTileY = st.y
                        alignToStand(st.x, state.direction)
                        safeAnchorX = getOptimalStandX(st.x, state.direction)
                    end
                end
            end

            if not state.selectedBlockId or not state.selectedBlockName then
                if updateStatusLabel then updateStatusLabel("Pilih item block terlebih dahulu!") end
                state.autoPnB = false
                if updatePnBButton then updatePnBButton() end
                break
            end

            local bp = refreshBackpackReference()

            -- 🌱 FITUR AUTO DROP SEED (Drop saat seed mencapai 200 / ambang batas di koordinat tujuan)
            local sId = state.targetSeedId 
                or (genv.AutoBreakCustom and tonumber(genv.AutoBreakCustom.TargetSeedID))
                or findMatchingSeedId(state.selectedBlockId)

            -- Auto scan jika sId masih belum terdeteksi: cari seed apa saja yang >= threshold (default 195/200)
            if not sId and bp and bp.slots then
                for _, slot in ipairs(bp.slots) do
                    local slotId = slot.id or slot[1]
                    local slotCount = slot.n or slot.count or slot[2] or 0
                    if slotId and slotId > 0 and slotCount >= (state.seedDropThreshold or 195) then
                        local item = ItemDB and ItemDB[slotId]
                        if item and (item.kind == "seed" or string.find(item.name:lower(), "seed")) then
                            sId = slotId
                            break
                        end
                    end
                end
            end

            local sPos = state.seedDropPos or (genv.AutoBreakCustom and genv.AutoBreakCustom.SeedDropPos)
            local stPos = state.standPos or (genv.AutoBreakCustom and genv.AutoBreakCustom.StandPos) or {x = anchorTileX, y = anchorTileY}

            if sId and sPos then
                local sCount = PnB_getItemCount(sId)
                if sCount >= (state.seedDropThreshold or 195) and (not state.nextDropAttempt or os.clock() >= state.nextDropAttempt) then
                    if updateStatusLabel then updateStatusLabel(string.format("🌱 Menuju Pos Drop Seed (%d pcs)...", sCount)) end
                    state.isRelocating = true

                    -- 🛑 Matikan Auto Claim sementara agar seed yang di-drop tidak langsung terhisap kembali
                    local prevAutoClaim = state.autoClaim
                    state.autoClaim = false
                    if updateClaimButton then updateClaimButton() end
                    if state.claimThread then
                        task.cancel(state.claimThread)
                        state.claimThread = nil
                    end

                    -- 1. Karakter berjalan tepat ke tile sPos
                    walkToTile(sPos.x, sPos.y, 6.0)
                    task.wait(0.15)

                    -- 2. Drop semua stack seed yang >= threshold selagi berada di sPos
                    local dropAttempts = 0
                    while dropAttempts < 5 do
                        local curSeeds = PnB_getItemCount(sId)
                        if curSeeds < (state.seedDropThreshold or 195) then break end

                        local dropAmount = math.min(curSeeds, 200)
                        if updateStatusLabel then updateStatusLabel(string.format("🌱 Drop Seed (%d pcs) di (%d,%d)...", dropAmount, sPos.x, sPos.y)) end
                        local dropOk = performDrop(sId, dropAmount, sPos.x, sPos.y)
                        task.wait(0.35)
                        dropAttempts = dropAttempts + 1

                        local remaining = PnB_getItemCount(sId)
                        if remaining >= curSeeds then
                            -- Jumlah seed tidak berkurang (Display Box penuh atau gagal drop)
                            print(string.format("[PnB Drop] Seed tidak berkurang setelah drop (Display Box penuh?). Menghentikan drop."))
                            break
                        end
                    end

                    -- 3. Karakter berjalan KEMBALI ke Pos Berdiri
                    if updateStatusLabel then updateStatusLabel(string.format("📍 Balik ke Pos Berdiri (%d,%d)...", stPos.x, stPos.y)) end
                    returnToStand(stPos.x, stPos.y, state.direction)
                    anchorTileX = stPos.x
                    anchorTileY = stPos.y
                    safeAnchorX = getOptimalStandX(anchorTileX, state.direction)
                    state.isRelocating = false
                    isScanningDrops = false

                    -- Refresh backpack dan cek sisa seed
                    local remainingSeeds = PnB_getItemCount(sId)
                    if remainingSeeds >= (state.seedDropThreshold or 195) then
                        state.nextDropAttempt = os.clock() + 5.0
                        print(string.format("[PnB Drop] Perhatian: Seed masih tersisa %d (Display Box penuh atau Drop gagal). Cooldown 5s.", remainingSeeds))
                    else
                        state.nextDropAttempt = 0
                    end

                    -- Bersihkan flag taking yang mungkin tersangkut agar Auto Claim tidak macet di loop berikutnya
                    pcall(function()
                        local dList = (World and World.dropList and (World.dropList() or PnB_getDropList())) or dropsTable
                        if dList then
                            for _, d in ipairs(dList) do
                                if d and d.taking then d.taking = nil end
                            end
                        end
                    end)

                    -- ✨ Aktifkan kembali Auto Claim setelah karakter kembali ke posisi berdiri
                    if prevAutoClaim then
                        state.autoClaim = true
                        if updateClaimButton then updateClaimButton() end
                        startClaimWorker()
                    end
                    task.wait(0.10)
                end
            end

            -- 📦 FITUR AUTO RESTOCK POS & DROP RECOVERY
            local skPos = state.stockPos or (genv.AutoBreakCustom and genv.AutoBreakCustom.StockPos)
            local stock = PnB_getItemCount(state.selectedBlockId)

            -- 🛡️ Grace period untuk menghisap drop yang baru saja pecah dari balok sebelumnya
            if stock <= 0 then
                local graceEnd = os.clock() + 1.2
                while os.clock() < graceEnd and stock <= 0 and state.autoPnB do
                    if state.autoClaim then vacuumNearbyDrops() end
                    task.wait(0.10)
                    refreshBackpackReference(true)
                    stock = PnB_getItemCount(state.selectedBlockId)
                end
            end

            -- 🔁 MULTI-BLOCK: block aktif habis -> ganti ke block terpilih lain yang masih ada stok
            if stock <= 0 and switchToNextSelectedBlock() then
                stock = PnB_getItemCount(state.selectedBlockId)
                sId = state.targetSeedId or sId
                if updateStatusLabel then updateStatusLabel(string.format("🔁 Ganti block: %s (%d)", state.selectedBlockName, stock)) end
            end

            -- Jika stok benar-benar habis dan ada Pos Stok, baru jalan ke Pos Stok
            if stock <= 0 and skPos then
                if updateStatusLabel then updateStatusLabel(string.format("📦 Jalan ke Pos Stok (%d,%d)...", skPos.x, skPos.y)) end
                state.isRelocating = true
                walkToTile(skPos.x, skPos.y, 6.0)
                task.wait(0.15)

                if updateStatusLabel then updateStatusLabel("📦 Mengambil stok di Pos Stok...") end
                local restockTimeout = os.clock() + 3.0
                while os.clock() < restockTimeout and state.autoPnB do
                    local curLiveX = PnB_getPX() or (skPos.x + 0.5)
                    local curLiveY = PnB_getPY() or (skPos.y + 0.5)
                    local list = (World and World.dropList and PnB_getDropList()) or dropsTable or {}
                    
                    -- Reset failedUntil agar drop di area stok langsung diambil tanpa terblokir cooldown
                    for _, d in ipairs(list) do
                        d.failedUntil = nil
                    end

                    for _, d in ipairs(list) do
                        if type(d.uid) == "number" and d.n > 0 and (d.id == state.selectedBlockId or blockSelIndex(d.id)) then
                            local dDistSk = math.sqrt((d.x - (skPos.x + 0.5))^2 + (d.y - (skPos.y + 0.5))^2)
                            local dDistPlayer = math.sqrt((d.x - curLiveX)^2 + (d.y - curLiveY)^2)
                            if dDistSk <= 2.5 or dDistPlayer <= 2.5 then
                                collectDropSync(d)
                            end
                        end
                    end
                    vacuumNearbyDrops()
                    local curStock = PnB_getItemCount(state.selectedBlockId)
                    if curStock >= 190 then break end
                    task.wait(0.08)
                end

                if updateStatusLabel then updateStatusLabel(string.format("📍 Balik ke Pos Berdiri (%d,%d)...", stPos.x, stPos.y)) end
                returnToStand(stPos.x, stPos.y, state.direction)
                anchorTileX = stPos.x
                anchorTileY = stPos.y
                safeAnchorX = getOptimalStandX(anchorTileX, state.direction)
                state.isRelocating = false
                task.wait(0.1)

                stock = PnB_getItemCount(state.selectedBlockId)
                if stock <= 0 and switchToNextSelectedBlock() then
                    stock = PnB_getItemCount(state.selectedBlockId)
                    sId = state.targetSeedId or sId
                end
                if stock <= 0 then
                    state.autoPnB = false
                    if updatePnBButton then updatePnBButton() end
                    if updateStatusLabel then updateStatusLabel("📦 Stok di Pos Stok habis!") end
                    print("[PnB] Stok di Pos Stok kosong. Put and Break dihentikan.")
                    break
                end
            end

            if stock <= 0 then
                if updateStatusLabel then updateStatusLabel("Block habis di backpack!") end
                print("[PnB] Block habis di backpack!")
                state.autoPnB = false
                if updatePnBButton then updatePnBButton() end
                break
            end

            -- 🎒 Cek SEED (bukan blok): seed hasil break menumpuk di tas. Kalau penuh, drop seed baru tidak muat
            -- dan menumpuk di tanah. Normalnya Auto Drop Seed (Pos Drop) yang mengosongkan di ambang 195.
            -- Berhenti hanya kalau: seed sudah 200 (Auto Drop gagal/tertahan), atau seed >= ambang tapi Pos Drop belum diset.
            if sId then
                local seedNow = PnB_getItemCount(sId)
                local seedThr = state.seedDropThreshold or 195
                if seedNow >= 200 or (seedNow >= seedThr and not sPos) then
                    state.autoPnB = false
                    if updatePnBButton then updatePnBButton() end
                    local why = sPos and "Auto Drop Seed tidak jalan" or "Pos Drop belum diset"
                    if updateStatusLabel then updateStatusLabel(string.format("🎒 Seed penuh (%d/200) - %s, berhenti!", seedNow, why)) end
                    print(string.format("[PnB] Seed id=%s = %d (ambang %d, %s). Berhenti supaya drop tidak menumpuk.", tostring(sId), seedNow, seedThr, why))
                    break
                end
            end

            if updatePickButton then updatePickButton() end

            local px = anchorTileX
            local py = anchorTileY
            local layer = getItemLayer(state.selectedBlockId)
            local targetWorld = (layer == "bg") and World.bg or World.fg

            if state.mode == "1-Tile" then
                local tx = px + dir
                local ty = py + state.offsetY

                -- 🛡️ 4. Build Permission & Lock Check:
                if not canBuildAt(tx, ty) then
                    state.autoPnB = false
                    if updatePnBButton then updatePnBButton() end
                    if updateStatusLabel then updateStatusLabel("⛔ World/Area Terkunci (Tak Ada Akses)!") end
                    print("[PnB Shield] Area tile (" .. tx .. "," .. ty .. ") terkunci! Stop.")
                    break
                end

                -- 🛡️ Kalibrasi micro-posisi karakter agar tidak menabrak / overlap tile depan
                local optimalX = getOptimalStandX(anchorTileX, state.direction)
                local curLiveX = PnB_getPX() or optimalX
                if (state.direction == "Kanan" and curLiveX > anchorTileX + 0.45) or (state.direction == "Kiri" and curLiveX < anchorTileX + 0.55) then
                    alignToStand(anchorTileX, state.direction)
                end

                state.deferVacuumUntil = os.clock() + 15 -- tahan vacuum: ambil drop SETELAH blok hancur
                local currentB = targetWorld and targetWorld[ty] and targetWorld[ty][tx] or 0
                if currentB == 0 then
                    if updateStatusLabel then updateStatusLabel("Menaruh: " .. state.selectedBlockName .. " (" .. stock .. ")") end
                    local placed = placeTile(tx, ty, state.selectedBlockId)
                    if not placed then
                        consecutiveFails = consecutiveFails + 1
                        alignToStand(anchorTileX, state.direction)
                        task.wait(0.08)
                    else
                        consecutiveFails = 0
                    end
                else
                    consecutiveFails = 0
                end

                if consecutiveFails >= 5 then
                    state.autoPnB = false
                    if updatePnBButton then updatePnBButton() end
                    if updateStatusLabel then updateStatusLabel("⛔ Gagal Menaruh Balok (Cek Izin / Isi Tas)!") end
                    print("[PnB Shield] 5x gagal menaruh balok di (" .. tx .. "," .. ty .. "). Stop.")
                    break
                end

                if updateStatusLabel then updateStatusLabel("Memukul balok di (" .. tx .. "," .. ty .. ")...") end
                breakTile(tx, ty, state.selectedBlockId)

                -- 3. Setelah blok hancur: ambil drop satu per satu, pastikan tidak ada yang mengambang
                collectDropsAfterBreak({{x = tx, y = ty}})
            elseif state.mode == "2-Far" then
                local far1X = px + (dir * 1)
                local far2X = px + (dir * 2)
                local targetY = py + state.offsetY

                -- 🛡️ 4. Build Permission & Lock Check for 2 tiles:
                if not canBuildAt(far1X, targetY) or not canBuildAt(far2X, targetY) then
                    state.autoPnB = false
                    if updatePnBButton then updatePnBButton() end
                    if updateStatusLabel then updateStatusLabel("⛔ Area Terkunci (Tak Ada Akses)!") end
                    print("[PnB Shield] Area 2-Far terkunci! Stop.")
                    break
                end

                -- 🛡️ Pastikan posisi karakter tetap aman di safeAnchorX sebelum menaruh balok
                local curLiveX = PnB_getPX() or safeAnchorX
                if (dir == 1 and curLiveX > anchorTileX + 0.45) or (dir == -1 and curLiveX < anchorTileX + 0.55) then
                    local backKey = (curLiveX > safeAnchorX) and Enum.KeyCode.A or Enum.KeyCode.D
                    local retTimeout = os.clock() + 0.35
                    sendKeySafe(backKey, true)
                    while os.clock() < retTimeout do
                        local live = PnB_getPX() or safeAnchorX
                        if (backKey == Enum.KeyCode.A and live <= safeAnchorX + 0.05) or (backKey == Enum.KeyCode.D and live >= safeAnchorX - 0.05) then
                            break
                        end
                        task.wait(0.02)
                    end
                    sendKeySafe(backKey, false)
                    task.wait(0.03)
                end

                state.deferVacuumUntil = os.clock() + 15 -- tahan vacuum: ambil drop SETELAH kedua blok hancur
                -- 1. Taruh balok 1 & balok 2 (hanya jika kosong pada layernya)
                local b1 = targetWorld and targetWorld[targetY] and targetWorld[targetY][far1X] or 0
                if b1 == 0 and PnB_getItemCount(state.selectedBlockId) > 0 then
                    if updateStatusLabel then updateStatusLabel("Menaruh: " .. state.selectedBlockName .. " (" .. stock .. ")") end
                    local p1 = placeTile(far1X, targetY, state.selectedBlockId)
                    if not p1 then consecutiveFails = consecutiveFails + 1 else consecutiveFails = 0 end
                end

                local b2 = targetWorld and targetWorld[targetY] and targetWorld[targetY][far2X] or 0
                if b2 == 0 and PnB_getItemCount(state.selectedBlockId) > 0 then
                    local p2 = placeTile(far2X, targetY, state.selectedBlockId)
                    if not p2 then consecutiveFails = consecutiveFails + 1 else consecutiveFails = 0 end
                end

                if consecutiveFails >= 4 then
                    state.autoPnB = false
                    if updatePnBButton then updatePnBButton() end
                    if updateStatusLabel then updateStatusLabel("⛔ Gagal Menaruh Balok (Area Terkunci)!") end
                    print("[PnB Shield] 4x gagal menaruh balok. Stop.")
                    break
                end

                -- 2. Pukul balok 1 & balok 2 secara paralel (Simultan)
                waitPlaceDebounce()
                if updateStatusLabel then updateStatusLabel("Memukul 2 balok di depan...") end
                local bpFist = refreshBackpackReference()
                if bpFist then bpFist:select(18) end

                local farTargets = {{x = far1X, y = targetY}, {x = far2X, y = targetY}}
                local farCycles = 0
                while farCycles < 40 and state.autoPnB do
                    local remainingFar = 0
                    for _, ft in ipairs(farTargets) do
                        if not state.autoPnB then break end
                        local curB = targetWorld and targetWorld[ft.y] and targetWorld[ft.y][ft.x] or 0
                        if curB ~= 0 then
                            remainingFar = remainingFar + 1
                            if World then
                                World.actAt = 0
                                World.punchReady = 0
                            end
                            safeHit(ft.x, ft.y, true)
                            if state.autoClaim then task.spawn(vacuumNearbyDrops) end
                            task.wait(math.max(0.06, state.punchDelay))
                        end
                    end
                    if remainingFar == 0 then break end
                    farCycles = farCycles + 1
                end

                ensureTilesBroken({{x = far1X, y = targetY}, {x = far2X, y = targetY}}, layer)

                -- 3. Klaim seluruh drop: Maju alami saat kedua tile kosong, lalu kembali ke anchor
                if state.autoClaim then
                    task.wait(0.04)

                    -- Bersihkan status failedUntil agar drop balok ke-2 langsung siap diambil
                    local dList = (World and World.dropList and PnB_getDropList()) or dropsTable
                    if dList then
                        for _, d in ipairs(dList) do
                            d.failedUntil = nil
                        end
                    end

                    -- Maju hanya kalau ada drop di tile far-2 (di luar jarak ambil). Tidak ada drop = tidak gerak.
                    local needStep = false
                    local pollEnd = os.clock() + 0.10
                    repeat
                        needStep = farDropPending(far2X, targetY)
                        if needStep then break end
                        task.wait(0.02)
                    until os.clock() >= pollEnd

                    -- Langkah maju menuju tile yang sekarang kosong untuk menyerap drop balok 2
                    local fwdKey = (dir == 1) and Enum.KeyCode.D or Enum.KeyCode.A
                    local backKey = (dir == 1) and Enum.KeyCode.A or Enum.KeyCode.D
                    local targetFwdX = safeAnchorX + (dir * 1.50)

                    if needStep then
                        local fwdTimeout = os.clock() + 0.40
                        sendKeySafe(fwdKey, true)
                        while os.clock() < fwdTimeout and state.autoPnB do
                            local live = PnB_getPX() or safeAnchorX
                            if dir == 1 and live >= targetFwdX then break end
                            if dir == -1 and live <= targetFwdX then break end
                            task.wait(0.02)
                        end
                        sendKeySafe(fwdKey, false)
                    end

                    -- Kedua blok sudah hancur: ambil drop satu per satu (balok 1 lalu balok 2), pastikan bersih
                    collectDropsAfterBreak({{x = far1X, y = targetY}, {x = far2X, y = targetY}})

                    -- Mundur kembali ke safeAnchorX sebelum balok ditaruh pada cycle berikutnya
                    if needStep then
                        returnToStand(anchorTileX, anchorTileY, state.direction)
                    end
                end
            else
                -- 🔲 Custom Mode (5x5 Tile Matrix Selector)
                local activeTiles = {}
                for key, active in pairs(state.customTiles) do
                    if active then
                        local sx, sy = string.match(key, "^([%-%d]+),([%-%d]+)$")
                        if sx and sy then
                            local dx = tonumber(sx)
                            local dy = tonumber(sy)
                            if dx and dy then
                                table.insert(activeTiles, {dx = dx, dy = dy, dist = math.sqrt(dx*dx + dy*dy)})
                            end
                        end
                    end
                end

                if #activeTiles == 0 then
                    if updateStatusLabel then updateStatusLabel("Pilih minimal 1 tile pada 5x5 Matrix!") end
                    task.wait(0.35)
                else
                    table.sort(activeTiles, function(a, b)
                        if a.dy ~= b.dy then return a.dy > b.dy end
                        return math.abs(a.dx) < math.abs(b.dx)
                    end)

                    local allAllowed = true
                    for _, t in ipairs(activeTiles) do
                        local tx = px + t.dx
                        local ty = py + t.dy
                        if not canBuildAt(tx, ty) or not canPunchAt(tx, ty) then
                            allAllowed = false
                            break
                        end
                    end

                    if not allAllowed then
                        state.autoPnB = false
                        if updatePnBButton then updatePnBButton() end
                        if updateStatusLabel then updateStatusLabel("⛔ Area Terkunci (Tak Ada Akses)!") end
                        break
                    end

                    local hasRight = false
                    local hasLeft = false
                    local needsSweep = false
                    local sweepDir = (state.direction == "Kiri") and -1 or 1

                    for _, t in ipairs(activeTiles) do
                        if t.dx > 0 and (t.dy == 0 or t.dy == -1) then hasRight = true end
                        if t.dx < 0 and (t.dy == 0 or t.dy == -1) then hasLeft = true end
                        if math.abs(t.dx) >= 2 then
                            needsSweep = true
                            sweepDir = (t.dx > 0) and 1 or -1
                        end
                    end

                    local targetAnchorX = anchorTileX + 0.50
                    if hasRight and not hasLeft then
                        targetAnchorX = anchorTileX + 0.35
                    elseif hasLeft and not hasRight then
                        targetAnchorX = anchorTileX + 0.65
                    end

                    local curLiveX = PnB_getPX() or targetAnchorX
                    -- Koreksi SATU ARAH seperti mode 1-Tile: geser hanya kalau badan menindih tile target.
                    -- (Toleransi simetris 0.12 bikin karakter overshoot -> koreksi balik -> bergerak tiap loop)
                    local needAlign: boolean
                    if hasRight and not hasLeft then
                        needAlign = curLiveX > anchorTileX + 0.45
                    elseif hasLeft and not hasRight then
                        needAlign = curLiveX < anchorTileX + 0.55
                    else
                        needAlign = math.abs(curLiveX - targetAnchorX) > 0.30
                    end
                    if needAlign then
                        local backKey = (curLiveX > targetAnchorX) and Enum.KeyCode.A or Enum.KeyCode.D
                        local retTimeout = os.clock() + 0.30
                        sendKeySafe(backKey, true)
                        while os.clock() < retTimeout do
                            local live = PnB_getPX() or targetAnchorX
                            if (backKey == Enum.KeyCode.A and live <= targetAnchorX + 0.05) or (backKey == Enum.KeyCode.D and live >= targetAnchorX - 0.05) then
                                break
                            end
                            task.wait(0.02)
                        end
                        sendKeySafe(backKey, false)
                        task.wait(0.02)
                    end

                    state.deferVacuumUntil = os.clock() + 20 -- tahan vacuum: ambil drop SETELAH semua blok hancur
                    -- ⚡ 1. TARUH BALOK TARGET SATU PER SATU
                    for _, t in ipairs(activeTiles) do
                        if not state.autoPnB then break end
                        local tx = px + t.dx
                        local ty = py + t.dy
                        local curB = targetWorld and targetWorld[ty] and targetWorld[ty][tx] or 0
                        if curB == 0 and PnB_getItemCount(state.selectedBlockId) > 0 then
                            if updateStatusLabel then updateStatusLabel("Menaruh: " .. state.selectedBlockName .. " (" .. stock .. ")") end
                            placeTile(tx, ty, state.selectedBlockId)
                        end
                    end

                    -- ⚡ 2. SETELAH SEMUA DITARUH, PUKUL SEMUA BALOK TARGET SECARA PARALEL (SIMULTAN)
                    waitPlaceDebounce()
                    local bpFist = refreshBackpackReference()
                    if bpFist then
                        bpFist:select(18) -- Fist
                    end

                    -- 🛡️ Pastikan debounce placedAt tetap bersih agar tidak ada penolakan pukulan dari engine
                    if World and World.placedAt then
                        pcall(function()
                            if World.placedAt.fg then table.clear(World.placedAt.fg) end
                            if World.placedAt.bg then table.clear(World.placedAt.bg) end
                        end)
                    end

                    local maxPunchCycles = 40
                    local punchCycles = 0
                    while punchCycles < maxPunchCycles and state.autoPnB do
                        local remainingBlocks = 0
                        for _, t in ipairs(activeTiles) do
                            if not state.autoPnB then break end
                            local tx = px + t.dx
                            local ty = py + t.dy
                            local curB = targetWorld and targetWorld[ty] and targetWorld[ty][tx] or 0
                            if curB ~= 0 then
                                remainingBlocks = remainingBlocks + 1
                                if World then
                                    World.actAt = 0
                                    World.punchReady = 0
                                end
                                local punchedOk = safeHit(tx, ty, true)

                                if state.autoClaim then
                                    task.spawn(vacuumNearbyDrops)
                                end

                                -- ⚡ Break Delay Snappy
                                task.wait(math.max(0.06, state.punchDelay))
                            end
                        end

                        if remainingBlocks == 0 then
                            break
                        end

                        punchCycles = punchCycles + 1
                    end

                    -- ⚡ 3. Semua blok sudah hancur: ambil drop satu per satu per tile, pastikan tidak ada yang mengambang
                    local brokenTiles = {}
                    for _, t in ipairs(activeTiles) do
                        table.insert(brokenTiles, {x = px + t.dx, y = py + t.dy})
                    end
                    ensureTilesBroken(brokenTiles, layer)
                    collectDropsAfterBreak(brokenTiles)
                end
            end

            task.wait(0.04 + (math.random(10, 25) / 1000))
        end

        sendKeySafe(Enum.KeyCode.A, false)
        sendKeySafe(Enum.KeyCode.D, false)
        state.deferVacuumUntil = 0
        state.autoPnB = false
        if updatePnBButton then updatePnBButton() end
        if updateStatusLabel then updateStatusLabel("Status: Berhenti (Idle)") end
        print("[PnB] Auto PnB dihentikan.")
    end)
end

startRejoinWatchdog = function()
    if state.rejoinThread then
        task.cancel(state.rejoinThread)
        state.rejoinThread = nil
    end

    if not state.autoRejoinWorld then return end

    state.rejoinThread = task.spawn(function()
        elevate()
        print("[PnB AutoRejoin] Watchdog Auto Rejoin & StandPos aktif.")

        local OUTSIDE_THRESHOLD = 6      -- detik di luar world sebelum rejoin
        local WARP_RETRY_EVERY = 8       -- detik antar percobaan warp
        local WARP_TIMEOUT = 90          -- detik maksimal per siklus rejoin
        local outsideSeconds = 0
        local idleInWorldSeconds = 0
        local resumeIntent = (state.autoPnB == true)
        local lastDebug = ""

        local function setRejoinUI(text: string)
            if rejoinStatusLabel then
                pcall(function() rejoinStatusLabel.Text = text end)
            end
        end

        local function releaseKeys()
            sendKeySafe(Enum.KeyCode.A, false)
            sendKeySafe(Enum.KeyCode.D, false)
        end

        -- Warp berulang sampai benar-benar berada di world target
        local function waitUntilInWorld(target: string, timeoutSec: number): boolean
            local deadline = os.clock() + timeoutSec
            local nextWarp = 0
            while os.clock() < deadline and state.autoRejoinWorld do
                if os.clock() >= nextWarp then
                    nextWarp = os.clock() + WARP_RETRY_EVERY
                    attemptWarpWorld(target)
                end
                task.wait(1.0)
                if isPlayerCurrentlyInTargetWorld(target) then
                    return true
                end
            end
            return false
        end

        -- Tunggu karakter & data world siap (posisi live tersedia)
        local function waitWorldLoaded(timeoutSec: number)
            local deadline = os.clock() + timeoutSec
            while os.clock() < deadline do
                local okPx, px = pcall(PnB_getPX)
                if okPx and px ~= nil and isPlayerInWorld() then
                    return true
                end
                task.wait(0.5)
            end
            return false
        end

        local function doRejoin(target: string): boolean
            state.isRejoining = true
            local ok, result = pcall(function()
                if updateStatusLabel then
                    updateStatusLabel(string.format("🔄 Rejoining world %s...", target))
                end
                setRejoinUI(string.format("Rejoin: %s ...", target))

                -- Hentikan worker lama + lepas tombol agar tidak tertahan
                if state.pnbThread then
                    task.cancel(state.pnbThread)
                    state.pnbThread = nil
                end
                releaseKeys()
                task.wait(1.5)

                -- 1. Warp sampai masuk world target
                if not waitUntilInWorld(target, WARP_TIMEOUT) then
                    print("[PnB AutoRejoin] Gagal masuk world dalam " .. WARP_TIMEOUT .. "s, akan dicoba lagi.")
                    return false
                end

                -- 2. Tunggu load, lalu bind ulang pointer engine
                waitWorldLoaded(12)
                task.wait(2.0)
                rehookWorldPointers()
                rebindEngineHooks()
                pcall(healByteNet)
                task.wait(0.5)

                -- 3. Jalan dari Spawn/Door ke StandPos (maks 3x coba)
                local stPos = state.standPos or (genv.AutoBreakCustom and genv.AutoBreakCustom.StandPos)
                if stPos then
                    local curX, curY = getLivePos()
                    print(string.format("[PnB AutoRejoin] Masuk %s. Spawn: (%.1f, %.1f). Menuju StandPos: (%d, %d)...", target, curX, curY, stPos.x, stPos.y))
                    if updateStatusLabel then
                        updateStatusLabel(string.format("🚶 Menuju Pos Berdiri (%d, %d)...", stPos.x, stPos.y))
                    end
                    for _ = 1, 3 do
                        state.isWalkingToStand = true
                        local arrived = walkToTile(stPos.x, stPos.y, 15.0)
                        state.isWalkingToStand = false
                        if arrived then break end
                        task.wait(0.5)
                    end
                    releaseKeys()
                    task.wait(0.3)
                end
                return true
            end)
            state.isRejoining = false
            state.isWalkingToStand = false
            releaseKeys()
            if not ok then
                warn("[PnB AutoRejoin] Error saat rejoin: " .. tostring(result))
                return false
            end
            return result == true
        end

        while state.autoRejoinWorld do
            task.wait(1.0)
            if not state.autoRejoinWorld then break end

            local okTick, errTick = pcall(function()
                local inWorld = isPlayerInWorld()

                local dbg = inWorld and "IN" or "OUT"
                if dbg ~= lastDebug then
                    lastDebug = dbg
                    print(string.format("[PnB AutoRejoin] Status: %s | world=%s | autoPnB=%s | resume=%s",
                        dbg, tostring(state.savedWorldName), tostring(state.autoPnB), tostring(resumeIntent)))
                end

                if inWorld then
                    outsideSeconds = 0

                    if not state.isRejoining then
                        local currentW = getCurrentWorldName()
                        if currentW and #currentW > 0 then
                            state.savedWorldName = currentW
                            genv.PnB_SavedWorld = currentW
                            setRejoinUI(string.format("World: %s | auto-warp Door -> Stand", currentW))
                        end
                    end

                    -- Lacak niat user: bot sedang jalan = lanjutkan nanti setelah rejoin.
                    -- Listener WorldClosed/LeaveWorld menyetel autoPnB=false + wasRunningBeforeDisconnect.
                    if state.autoPnB then
                        resumeIntent = true
                        idleInWorldSeconds = 0
                        state.wasRunningBeforeDisconnect = false
                    elseif not state.isRejoining then
                        if state.wasRunningBeforeDisconnect then
                            resumeIntent = true
                        end
                        idleInWorldSeconds = idleInWorldSeconds + 1
                        local limit = state.wasRunningBeforeDisconnect and 20 or 10
                        if idleInWorldSeconds >= limit then
                            -- Berhenti sengaja (user stop / stok habis / staff) -> jangan auto-resume
                            resumeIntent = false
                            state.wasRunningBeforeDisconnect = false
                        end
                    end
                else
                    outsideSeconds = outsideSeconds + 1
                    idleInWorldSeconds = 0

                    -- Worker mungkin masih hidup saat keluar world
                    if state.autoPnB or state.wasRunningBeforeDisconnect then
                        resumeIntent = true
                    end

                    local targetWorld = state.savedWorldName or genv.PnB_SavedWorld
                    if outsideSeconds >= OUTSIDE_THRESHOLD and targetWorld and #targetWorld > 0 and not state.isRejoining then
                        print(string.format("[PnB AutoRejoin] Keluar dari world! Target: %s | resume=%s", targetWorld, tostring(resumeIntent)))

                        local rejoined = doRejoin(targetWorld)
                        if rejoined then
                            outsideSeconds = 0
                            state.wasRunningBeforeDisconnect = false
                            if resumeIntent and state.selectedBlockId then
                                print("[PnB AutoRejoin] Melanjutkan Auto PnB...")
                                state.autoPnB = true
                                if updatePnBButton then pcall(updatePnBButton) end
                                startPnBWorker()
                            else
                                if updateStatusLabel then updateStatusLabel("✅ Rejoin selesai (Idle)") end
                            end
                        else
                            -- coba lagi cepat, tanpa menunggu threshold penuh
                            outsideSeconds = math.max(0, OUTSIDE_THRESHOLD - 2)
                        end
                    end
                end
            end)

            if not okTick then
                warn("[PnB AutoRejoin] Error watchdog: " .. tostring(errTick))
                state.isRejoining = false
                state.isWalkingToStand = false
            end
        end
        print("[PnB AutoRejoin] Watchdog Rejoin dihentikan.")
    end)
end

state.walkTo = walkToTile
state.startWorker = startPnBWorker
state.rejoinWatchdog = startRejoinWatchdog

-- =========================================================================
-- 🖥️ USER INTERFACE (GUI) - versi minimalis
-- Hanya tampilan. Semua fungsi, state, dan alur worker tidak diubah.
-- =========================================================================

-- dipakai di luar blok UI (PnB_Actions / Cleanup)
local sg: any = nil
local modeBtn: any = nil
local dirBtn: any = nil
local applyModePreset: any = nil
local refreshMatrixUI: any = nil
local updateClaimButton: any = nil

do
    local UIS = game:GetService("UserInputService")
    local T = {
        bg = Color3.fromRGB(17, 19, 25), card = Color3.fromRGB(26, 29, 38), btn = Color3.fromRGB(39, 42, 54),
        line = Color3.fromRGB(44, 49, 63), text = Color3.fromRGB(232, 235, 242), sub = Color3.fromRGB(135, 142, 160),
        accent = Color3.fromRGB(99, 102, 241), blue = Color3.fromRGB(59, 130, 246), red = Color3.fromRGB(239, 68, 68),
        white = Color3.fromRGB(255, 255, 255),
    }
    local DEF: any = {
        Frame = {BorderSizePixel = 0, BackgroundColor3 = T.card},
        ScrollingFrame = {BorderSizePixel = 0, BackgroundTransparency = 1},
        TextLabel = {BackgroundTransparency = 1, TextColor3 = T.sub, Font = Enum.Font.Gotham, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left},
        TextButton = {BorderSizePixel = 0, BackgroundColor3 = T.btn, TextColor3 = T.text, Font = Enum.Font.GothamBold, TextSize = 11},
        TextBox = {BorderSizePixel = 0, BackgroundColor3 = T.btn, TextColor3 = T.text, PlaceholderColor3 = T.sub, Font = Enum.Font.GothamMedium, TextSize = 10},
    }

    -- urutan pembuatan = urutan tampil (LayoutOrder otomatis)
    local ord = 0
    local function mk(cls: string, parent: Instance, props: any?, rad: number?): any
        local o: any = Instance.new(cls)
        for k, v in pairs(DEF[cls] or {}) do o[k] = v end
        for k, v in pairs(props or {}) do o[k] = v end
        if o:IsA("GuiObject") and not (props and props.LayoutOrder) then
            ord += 1
            o.LayoutOrder = ord
        end
        if rad then
            local c = Instance.new("UICorner")
            c.CornerRadius = UDim.new(0, rad)
            pcall(function() c.Parent = o end)
        end
        pcall(function() o.Parent = parent end)
        return o
    end
    local function stroke(o: any, col: Color3?): any
        local s = Instance.new("UIStroke")
        s.Color = col or T.line
        s.Thickness = 1
        pcall(function() s.Parent = o end)
        return s
    end
    local function vlist(o: any, gap: number, pad: number?)
        local l = Instance.new("UIListLayout")
        l.SortOrder = Enum.SortOrder.LayoutOrder
        l.Padding = UDim.new(0, gap)
        l.Parent = o
        if pad then
            local p = Instance.new("UIPadding")
            p.PaddingTop, p.PaddingBottom = UDim.new(0, pad), UDim.new(0, pad)
            p.PaddingLeft, p.PaddingRight = UDim.new(0, pad), UDim.new(0, pad)
            p.Parent = o
        end
    end
    -- baris horizontal; ws = lebar proporsional tiap sel (jumlah 1)
    local function row(parent: Instance, h: number, ws: {number})
        local f = mk("Frame", parent, {Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1})
        local l = Instance.new("UIListLayout")
        l.FillDirection = Enum.FillDirection.Horizontal
        l.SortOrder = Enum.SortOrder.LayoutOrder
        l.Padding = UDim.new(0, 4)
        l.Parent = f
        local n, i = #ws, 0
        return function(cls: string, props: any?, rad: number?): any
            i += 1
            local p: any = props or {}
            p.Size = UDim2.new(ws[i], -4 * (n - 1) * ws[i], 1, 0)
            return mk(cls, f, p, rad or 6)
        end
    end
    local function track(c: any) table.insert(state.connections, c) end
    local function isPress(i: any) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
    local function isMove(i: any) return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch end

    local function drawIcon(parent: Instance, id: number, px: number)
        pcall(function()
            if not ItemIcon then ensureItemIcon() end
            if ItemIcon and type(ItemIcon.new) == "function" and id and id > 0 then
                local ic = ItemIcon.new(parent, UDim2.fromOffset(px, px), 2)
                ItemIcon.set(ic, id)
                if ic then
                    local fr = (type(ic) == "table" and ic.frame) or (typeof(ic) == "Instance" and ic)
                    if fr then
                        fr.AnchorPoint = Vector2.new(0.5, 0.5)
                        fr.Position = UDim2.fromScale(0.5, 0.5)
                        fr.ZIndex = 4
                        fr.Visible = true
                    end
                    if type(ic) == "table" and ic.base then
                        ic.base.ZIndex = 4
                        ic.base.Visible = true
                    end
                end
            end
        end)
    end

    -- ---------- window ----------
    local uiParent = lp:WaitForChild("PlayerGui")
    local old = uiParent:FindFirstChild("PlantAndBreakGUI")
    if old then old:Destroy() end

    sg = mk("ScreenGui", uiParent, {Name = "PlantAndBreakGUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})

    local sz = genv.PnB_UISize
    local mainFrame = mk("Frame", sg, {
        Name = "MainFrame", Size = UDim2.fromOffset(sz and sz.w or 280, sz and sz.h or 320), -- 480 diubah menjadi 320
        Position = UDim2.new(0, 70, 0.16, 0), BackgroundColor3 = T.bg, Active = true, ClipsDescendants = true,
    }, 12)
    stroke(mainFrame)

    local header = mk("Frame", mainFrame, {Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, Active = true})
    mk("TextLabel", header, {
        Size = UDim2.new(1, -64, 1, 0), Position = UDim2.fromOffset(12, 0), Text = "🧱 Put & Break",
        TextColor3 = T.text, Font = Enum.Font.GothamBold, TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd,
    })

    local pill = mk("Frame", sg, {
        Name = "PnBPill", Size = UDim2.fromOffset(220, 32), Position = UDim2.new(0, 25, 0.40, 0),
        BackgroundColor3 = T.bg, Active = true, Draggable = true, Visible = false,
    }, 16)
    stroke(pill, T.accent)
    local pillLayout = Instance.new("UIListLayout", pill)
    pillLayout.FillDirection = Enum.FillDirection.Horizontal
    pillLayout.SortOrder = Enum.SortOrder.LayoutOrder
    pillLayout.Padding = UDim.new(0, 4)
    local pillPad = Instance.new("UIPadding", pill)
    pillPad.PaddingLeft = UDim.new(0, 6)
    pillPad.PaddingRight = UDim.new(0, 6)
    pillPad.PaddingTop = UDim.new(0, 4)
    pillPad.PaddingBottom = UDim.new(0, 4)

    local pillRestoreBtn = mk("TextButton", pill, {
        Size = UDim2.new(1, -74, 1, 0), BackgroundTransparency = 1,
        Text = "🧱 PnB [IDLE] ↗", TextColor3 = T.text, Font = Enum.Font.GothamBold, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    local pillToggleBtn = mk("TextButton", pill, {
        Size = UDim2.fromOffset(70, 24), BackgroundColor3 = Color3.fromRGB(34, 197, 94),
        Text = "▶ START", TextColor3 = T.white, Font = Enum.Font.GothamBold, TextSize = 10
    }, 6)

    local function hbtn(txt: string, x: number, hover: Color3): any
        local b = mk("TextButton", header, {Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, x, 0, 3), BackgroundTransparency = 1, Text = txt, TextColor3 = T.sub, TextSize = 14})
        b.MouseEnter:Connect(function() b.TextColor3 = hover end)
        b.MouseLeave:Connect(function() b.TextColor3 = T.sub end)
        return b
    end
    local minBtn = hbtn("−", -54, T.text)
    local closeBtn = hbtn("✕", -28, T.red)
    minBtn.MouseButton1Click:Connect(function()
        mainFrame.Visible = false
        pill.Visible = true
    end)
    pillRestoreBtn.MouseButton1Click:Connect(function()
        pill.Visible = false
        mainFrame.Visible = true
    end)
    closeBtn.MouseButton1Click:Connect(function()
        elevate()
        sg:Destroy()
        if genv.PnB_Cleanup then genv.PnB_Cleanup() end
    end)

    local statusLabel = mk("TextLabel", mainFrame, {Size = UDim2.new(1, -24, 0, 16), Position = UDim2.fromOffset(12, 30), Text = "Status: Idle (Siap)", TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd})
    updateStatusLabel = function(text: string)
        pcall(function()
            if statusLabel and statusLabel.Parent then statusLabel.Text = text end
        end)
    end
    genv.PnB_UpdateStatusFn = updateStatusLabel
    mk("Frame", mainFrame, {Position = UDim2.fromOffset(12, 50), Size = UDim2.new(1, -24, 0, 1), BackgroundColor3 = T.line})

    -- drag lewat header, resize lewat grip
    local dragging, dStart, dPos = false, nil, nil
    track(header.InputBegan:Connect(function(i)
        if isPress(i) then dragging, dStart, dPos = true, i.Position, mainFrame.Position end
    end))
    local grip = mk("TextButton", mainFrame, {Name = "ResizeGrip", Size = UDim2.fromOffset(22, 22), Position = UDim2.new(1, -22, 1, -22), BackgroundTransparency = 1, Text = "◢", TextColor3 = T.sub, TextSize = 12, AutoButtonColor = false, ZIndex = 20})
    local resizing, rStart, rSize = false, nil, nil
    track(grip.InputBegan:Connect(function(i)
        if isPress(i) then
            resizing, rStart = true, i.Position
            rSize = Vector2.new(mainFrame.Size.X.Offset, mainFrame.Size.Y.Offset)
        end
    end))
    track(UIS.InputChanged:Connect(function(i)
        if dragging and isMove(i) then
            local d = i.Position - dStart
            mainFrame.Position = UDim2.new(dPos.X.Scale, dPos.X.Offset + d.X, dPos.Y.Scale, dPos.Y.Offset + d.Y)
        elseif resizing and isMove(i) then
            local d = i.Position - rStart
            local cam = workspace.CurrentCamera
            local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
            local w = math.clamp(rSize.X + d.X, 240, math.max(240, vp.X - 20))
            local h = math.clamp(rSize.Y + d.Y, 170, math.max(170, vp.Y - 20))
            mainFrame.Size = UDim2.fromOffset(w, h)
            genv.PnB_UISize = {w = w, h = h}
        end
    end))
    track(UIS.InputEnded:Connect(function(i)
        if isPress(i) then dragging, resizing = false, false end
    end))

    local scrollFrame = mk("ScrollingFrame", mainFrame, {
        Name = "ScrollContainer", Size = UDim2.new(1, 0, 1, -54), Position = UDim2.fromOffset(0, 54),
        ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.fromRGB(80, 86, 108),
        ScrollingDirection = Enum.ScrollingDirection.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
    })
    do
        vlist(scrollFrame, 6)
        local p = Instance.new("UIPadding")
        p.PaddingTop, p.PaddingBottom = UDim.new(0, 6), UDim.new(0, 26)
        p.PaddingLeft, p.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
        p.Parent = scrollFrame
    end
    local function card(): any
        local c = mk("Frame", scrollFrame, {Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y}, 8)
        stroke(c)
        vlist(c, 4, 6)
        return c
    end

    -- ---------- pilih item ----------
    local function buildItemPickerSection()
        local pickBtn = mk("TextButton", scrollFrame, {Name = "PickItemButton", Size = UDim2.new(1, 0, 0, 36), Text = ""}, 8)
        local pickStroke = stroke(pickBtn)
        local iconContainer = mk("Frame", pickBtn, {Name = "IconSlot", Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(6, 3), BackgroundTransparency = 1, ZIndex = 3})
        local pickLabel = mk("TextLabel", pickBtn, {Name = "PickLabel", Size = UDim2.new(1, -46, 1, 0), Position = UDim2.fromOffset(42, 0), Text = "📦 Pilih Item (Block)", TextColor3 = T.text, Font = Enum.Font.GothamBold, TextSize = 12, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left})
    
        updatePickButton = function()
            elevate()
            ensureItemIcon()
            if state.selectedBlockId and state.selectedBlockName then
                syncActiveIntoList()
                local stock = PnB_getItemCount(state.selectedBlockId)
                local extra = (#state.selectedBlocks > 1) and string.format(" +%d block", #state.selectedBlocks - 1) or ""
                pickLabel.Text = string.format("%s (x%d)%s", state.selectedBlockName, stock, extra)
                pickStroke.Color = T.blue
                if iconContainer:GetAttribute("RenderedId") ~= state.selectedBlockId or #iconContainer:GetChildren() == 0 then
                    iconContainer:ClearAllChildren()
                    iconContainer:SetAttribute("RenderedId", state.selectedBlockId)
                    drawIcon(iconContainer, state.selectedBlockId, 26)
                end
            else
                pickLabel.Text = "📦 Pilih Item (Block)"
                pickStroke.Color = T.line
                iconContainer:ClearAllChildren()
                iconContainer:SetAttribute("RenderedId", nil)
            end
        end
    
        -- Auto-select item farmable stok terbanyak jika belum ada yang dipilih
        task.defer(function()
            local bp = refreshBackpackReference()
            if bp and not state.selectedBlockId then
                local slots = bp.slots or (type(bp) == "table" and bp)
                if slots then
                    local bestSlot = nil
                    for _, slot in pairs(slots) do
                        local id = slot and (slot.id or slot[1])
                        local cnt = slot and (slot.n or slot.count or slot[2]) or 0
                        if id and isPlaceableFarmableItem(id) and cnt > 0 then
                            local curBestCnt = bestSlot and (bestSlot.n or bestSlot.count or bestSlot[2] or 0) or 0
                            if not bestSlot or cnt > curBestCnt then
                                bestSlot = slot
                            end
                        end
                    end
                    if bestSlot then
                        local bId = bestSlot.id or bestSlot[1]
                        state.selectedBlockId = bId
                        local it = ItemDB and ItemDB[bId]
                        state.selectedBlockName = it and it.name or ("Item " .. bId)
                        local matchSeed = findMatchingSeedId(bId)
                        state.targetSeedId = matchSeed
                        if genv.AutoBreakCustom then genv.AutoBreakCustom.TargetSeedID = matchSeed and tostring(matchSeed) or nil end
                        if seedIdInput then seedIdInput.Text = matchSeed and tostring(matchSeed) or "" end
                        if updateSeedUI then updateSeedUI() end
                        if updatePickButton then updatePickButton() end
                    end
                end
            end
        end)
    
            -- ---------- modal picker ----------
        pickerModal = mk("Frame", sg, {Name = "ItemPickerModal", Size = UDim2.fromOffset(260, 300), Position = UDim2.new(0, 300, 0.35, 0), BackgroundColor3 = T.bg, Active = true, Draggable = true, Visible = false}, 10)
        stroke(pickerModal)
        mk("TextLabel", pickerModal, {Size = UDim2.new(1, -70, 0, 30), Position = UDim2.fromOffset(10, 0), Text = "📦 Pilih Block (bisa banyak)", TextColor3 = T.text, Font = Enum.Font.GothamBold, TextSize = 12})
        local refreshBtn = mk("TextButton", pickerModal, {Size = UDim2.fromOffset(24, 22), Position = UDim2.new(1, -56, 0, 4), Text = "🔄", TextSize = 11}, 5)
        local modalCloseBtn = mk("TextButton", pickerModal, {Size = UDim2.fromOffset(24, 22), Position = UDim2.new(1, -30, 0, 4), Text = "✕", TextSize = 11}, 5)
        modalCloseBtn.MouseButton1Click:Connect(function() pickerModal.Visible = false end)
    
        searchBox = mk("TextBox", pickerModal, {Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 32), PlaceholderText = "🔍 Cari nama block / farmable...", Text = "", Font = Enum.Font.Gotham, TextSize = 11, ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left}, 6)
        stroke(searchBox)
        local scroll = mk("ScrollingFrame", pickerModal, {Size = UDim2.new(1, -16, 1, -66), Position = UDim2.fromOffset(8, 62), ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.fromRGB(80, 86, 108), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new()})
        vlist(scroll, 4)
    
        populateBlockPicker = function(query: string?)
            elevate()
            if not ItemDB then ensureItemDB() end
            if not ItemIcon then ensureItemIcon() end
    
            for _, child in ipairs(scroll:GetChildren()) do
                if child:IsA("TextButton") or child:IsA("TextLabel") or child:IsA("Frame") then child:Destroy() end
            end
    
            local q = query or (searchBox and searchBox.Text) or ""
            local cleanQuery = string.lower(q):gsub("%s+", "")
    
            local bp = refreshBackpackReference()
            local app = resolveAppContext()
            local bagStock, bagSlots, seenIds = {}, {}, {}
            local slotsArray = nil
            if bp and type(bp.slots) == "table" then
                slotsArray = bp.slots
            elseif app and app.inv and type(app.inv.slots) == "table" then
                slotsArray = app.inv.slots
            elseif World and World.backpackNow then
                local ok, b = pcall(debug.getupvalue, World.backpackNow, 1)
                if ok and type(b) == "table" and type(rawget(b, "slots")) == "table" then
                    slotsArray = rawget(b, "slots")
                end
            end
            if not slotsArray and bp then
                if type(rawget(bp, "slots")) == "table" then
                    slotsArray = rawget(bp, "slots")
                elseif type(bp.slots) == "table" then
                    slotsArray = bp.slots
                elseif type(bp) == "table" and #bp > 0 then
                    slotsArray = bp
                end
            end
    
            -- Fallback jika bp.slots belum ketemu lewat cara biasa
            if not slotsArray and invUI and invUI.current and invUI.current.onWear then
                pcall(function()
                    for _, up in pairs(safeGetUpvalues(invUI.current.onWear)) do
                        if type(up) == "table" and up.slots and up.capacity then
                            backpack = up
                            slotsArray = up.slots
                            break
                        end
                    end
                end)
            end
    
            if slotsArray then
                for _, slot in pairs(slotsArray) do
                    local id = slot and (slot.id or slot[1])
                    local cnt = slot and (slot.n or slot.count or slot[2]) or 0
                    if id and type(id) == "number" and id > 0 and cnt > 0 then
                        bagStock[id] = (bagStock[id] or 0) + cnt
                        if not seenIds[id] and isPlaceableFarmableItem(id) then
                            seenIds[id] = true
                            table.insert(bagSlots, id)
                        end
                    end
                end
            end
    
            local candidateList, addedIds = {}, {}
            local function addCandidate(id: number, inBagCount: number, fromDB: boolean)
                if not id or addedIds[id] then return end
                if not isPlaceableFarmableItem(id) and not fromDB then return end
                local it = ItemDB and ItemDB[id]
                local rawName = (it and it.name) or ("Item " .. id)
                local cleanName = removeColorAndSymbols(rawName):lower():gsub("%s+", "")
                local rawLower = string.lower(rawName):gsub("%s+", "")
                if cleanQuery ~= "" then
                    if not string.find(rawLower, cleanQuery, 1, true) and not string.find(cleanName, cleanQuery, 1, true) then return end
                end
                addedIds[id] = true
                table.insert(candidateList, {id = id, item = it, name = rawName, count = inBagCount, isBg = it and it.background == true, fromDB = fromDB == true})
            end
    
            -- 1. item aktif di paling atas, 2. item farmable dari tas
            syncActiveIntoList()
            if state.selectedBlockId then addCandidate(state.selectedBlockId, bagStock[state.selectedBlockId] or PnB_getItemCount(state.selectedBlockId), false) end
            for _, b in ipairs(state.selectedBlocks) do addCandidate(b.id, bagStock[b.id] or 0, false) end
            for _, id in ipairs(bagSlots) do addCandidate(id, bagStock[id] or 0, false) end
            table.sort(candidateList, function(a, b)
                if a.id == state.selectedBlockId then return true end
                if b.id == state.selectedBlockId then return false end
                local ia, ib = blockSelIndex(a.id), blockSelIndex(b.id)
                if (ia ~= nil) ~= (ib ~= nil) then return ia ~= nil end
                if ia and ib then return ia < ib end
                return a.count > b.count
            end)
    
            -- 3. pencarian ke database ItemDB
            if cleanQuery ~= "" and ItemDB then
                local dbMatches = {}
                for id, it in pairs(ItemDB) do
                    if type(id) == "number" and type(it) == "table" and it.name and not addedIds[id] then
                        if isPlaceableFarmableItem(id) then
                            local rawName = it.name
                            local cleanName = removeColorAndSymbols(rawName):lower():gsub("%s+", "")
                            local rawLower = string.lower(rawName):gsub("%s+", "")
                            if string.find(rawLower, cleanQuery, 1, true) or string.find(cleanName, cleanQuery, 1, true) then
                                table.insert(dbMatches, id)
                                if #dbMatches >= 30 then break end
                            end
                        end
                    end
                end
                table.sort(dbMatches)
                for _, id in ipairs(dbMatches) do addCandidate(id, bagStock[id] or 0, true) end
            end
    
            -- 🛡️ GUARANTEED SAFETY-NET: Jika tas memiliki item non-seed/non-tool apapun, wajib ditampilkan!
            if #candidateList == 0 and slotsArray and cleanQuery == "" then
                for _, slot in pairs(slotsArray) do
                    local id = slot and (slot.id or slot[1])
                    local cnt = slot and (slot.n or slot.count or slot[2]) or 0
                    if id and type(id) == "number" and id > 0 and cnt > 0 and id ~= 18 and id ~= 32 and not addedIds[id] then
                        local it = ItemDB and ItemDB[id]
                        local rawName = (it and it.name) or ("Item " .. id)
                        if not string.find(string.lower(rawName), "seed") then
                            addedIds[id] = true
                            table.insert(candidateList, {id = id, item = it, name = rawName, count = cnt, isBg = it and it.background == true, fromDB = false})
                        end
                    end
                end
            end
    
            -- 🌟 Fallback ItemDB Default jika tas kosong dan pencarian kosong: Tampilkan block populer agar pemain bisa memilih sebelum ambil stok
            if #candidateList == 0 and cleanQuery == "" and ItemDB then
                local popularBlockIds = {2, 4, 10, 12, 14, 20, 26, 30, 48, 102, 106, 108, 148, 150}
                for _, pId in ipairs(popularBlockIds) do
                    if ItemDB[pId] and not addedIds[pId] then
                        addCandidate(pId, bagStock[pId] or 0, true)
                    end
                end
            end
    
            if #candidateList == 0 then
                mk("TextLabel", scroll, {Size = UDim2.new(1, 0, 0, 48), Text = if cleanQuery == "" then "🎒 Tas tidak memiliki block farmable!\n(Beli / ambil block dari stok lalu klik 🔄)" else ("🔍 Tidak ada block cocok dengan '" .. q .. "'"), TextWrapped = true})
                return
            end
    
            for _, c in ipairs(candidateList) do
                local id, itemName, count = c.id, c.name, c.count
                local selIdx = blockSelIndex(id)
                local sel = selIdx ~= nil
                local itemBtn = mk("TextButton", scroll, {Name = "Item_" .. id, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = sel and Color3.fromRGB(38, 52, 75) or T.card, Text = ""}, 6)
                if sel then stroke(itemBtn, T.blue) end
                local iconF = mk("Frame", itemBtn, {Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(5, 4), BackgroundTransparency = 1, ZIndex = 3})
                drawIcon(iconF, id, 24)
                mk("TextLabel", itemBtn, {Name = "ItemNameLabel", Size = UDim2.new(1, -125, 1, 0), Position = UDim2.fromOffset(36, 0), Text = (sel and (string.format("%s%d ", id == state.selectedBlockId and "▶" or "✓", selIdx)) or "") .. itemName, TextColor3 = count > 0 and T.text or T.sub, Font = Enum.Font.GothamMedium, TextSize = 11, TextTruncate = Enum.TextTruncate.AtEnd})
                mk("TextLabel", itemBtn, {
                    Size = UDim2.fromOffset(28, 16), Position = UDim2.new(1, -78, 0.5, -8), Text = c.isBg and "BG" or "BLK",
                    TextColor3 = c.isBg and Color3.fromRGB(192, 132, 252) or Color3.fromRGB(56, 189, 248),
                    BackgroundTransparency = 0, BackgroundColor3 = c.isBg and Color3.fromRGB(48, 28, 64) or Color3.fromRGB(24, 44, 64),
                    Font = Enum.Font.GothamBold, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Center,
                }, 4)
                mk("TextLabel", itemBtn, {
                    Name = "ItemCountLabel", Size = UDim2.fromOffset(42, 34), Position = UDim2.new(1, -46, 0, 0),
                    Text = if c.fromDB then "DB" else ("x" .. count),
                    TextColor3 = if c.fromDB then T.sub elseif count > 0 then Color3.fromRGB(34, 197, 94) else T.red,
                    Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
                })
                pcall(function()
                    itemBtn.MouseButton1Click:Connect(function()
                        -- klik = pilih / batal pilih (bisa banyak). Modal tetap terbuka, tutup dengan ✕
                        local keepPos = scroll.CanvasPosition
                        toggleSelectedBlock(id, itemName)
                        populateBlockPicker(searchBox and searchBox.Text or "")
                        task.defer(function() pcall(function() scroll.CanvasPosition = keepPos end) end)
                    end)
                end)
            end
        end
    
        searchBox:GetPropertyChangedSignal("Text"):Connect(function() populateBlockPicker(searchBox.Text) end)
        refreshBtn.MouseButton1Click:Connect(function()
            elevate()
            refreshBackpackReference(true)
            populateBlockPicker(searchBox and searchBox.Text or "")
        end)
    
        -- Auto sync jika modal picker sedang terbuka
        task.spawn(function()
            while sg and sg.Parent do
                task.wait(2.0)
                if pickerModal and pickerModal.Visible and populateBlockPicker and not searchBox:IsFocused() then
                    populateBlockPicker(searchBox and searchBox.Text or "")
                end
                if updatePickButton then updatePickButton() end
            end
        end)
    
        pickBtn.MouseButton1Click:Connect(function()
            elevate()
            pickerModal.Visible = not pickerModal.Visible
            if pickerModal.Visible then
                pickerModal.Position = UDim2.new(mainFrame.Position.X.Scale, mainFrame.Position.X.Offset + mainFrame.Size.X.Offset + 8, mainFrame.Position.Y.Scale, mainFrame.Position.Y.Offset)
                refreshBackpackReference()
                populateBlockPicker(searchBox and searchBox.Text or "")
            end
        end)
    end
    buildItemPickerSection()


    -- ---------- START & CLAIM (satu baris) ----------
    local function buildControlButtonsSection()
        local cell = row(scrollFrame, 32, {1})
        local pnbBtn = cell("TextButton", {Name = "AutoPnBButton", Text = "▶ START PnB", TextSize = 12}, 8)
    
        updatePnBButton = function()
            pnbBtn.Text = state.autoPnB and "⏹ STOP PnB" or "▶ START PnB"
            pnbBtn.BackgroundColor3 = state.autoPnB and Color3.fromRGB(34, 197, 94) or T.btn
            pnbBtn.TextColor3 = state.autoPnB and T.white or T.text
            if pillToggleBtn then
                pillToggleBtn.Text = state.autoPnB and "⏹ STOP" or "▶ START"
                pillToggleBtn.BackgroundColor3 = state.autoPnB and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(34, 197, 94)
            end
            if pillRestoreBtn then
                pillRestoreBtn.Text = state.autoPnB and "🧱 PnB [RUN] ↗" or "🧱 PnB [IDLE] ↗"
            end
        end
        updateClaimButton = function() end -- Auto Claim selalu aktif, tidak ada tombol
    
        local function togglePnB()
            elevate()
            if not state.selectedBlockId then
                updateStatusLabel("Pilih item block terlebih dahulu!")
                if pill and pill.Visible then
                    pill.Visible = false
                    mainFrame.Visible = true
                end
                pickerModal.Visible = true
                refreshBackpackReference()
                populateBlockPicker()
                return
            end
            state.autoPnB = not state.autoPnB
            updatePnBButton()
            if state.autoPnB then
                if standXInput and standYInput then
                    local sx = tonumber(standXInput.Text)
                    local sy = tonumber(standYInput.Text)
                    if sx and sy then
                        state.standPos = {x = math.floor(sx), y = math.floor(sy)}
                        if genv.AutoBreakCustom then genv.AutoBreakCustom.StandPos = state.standPos end
                    end
                end
                if stockXInput and stockYInput then
                    local sx = tonumber(stockXInput.Text)
                    local sy = tonumber(stockYInput.Text)
                    if sx and sy then
                        state.stockPos = {x = math.floor(sx), y = math.floor(sy)}
                        if genv.AutoBreakCustom then genv.AutoBreakCustom.StockPos = state.stockPos end
                    end
                end
                if seedXInput and seedYInput then
                    local sx = tonumber(seedXInput.Text)
                    local sy = tonumber(seedYInput.Text)
                    if sx and sy then
                        state.seedDropPos = {x = math.floor(sx), y = math.floor(sy)}
                        if genv.AutoBreakCustom then genv.AutoBreakCustom.SeedDropPos = state.seedDropPos end
                    end
                end
                startPnBWorker()
            else
                if state.pnbThread then
                    task.cancel(state.pnbThread)
                    state.pnbThread = nil
                end
                updateStatusLabel("Status: Berhenti (Idle)")
            end
        end
    
        pnbBtn.MouseButton1Click:Connect(togglePnB)
        pillToggleBtn.MouseButton1Click:Connect(togglePnB)
    
    end
    buildControlButtonsSection()


    -- ---------- POSISI (di atas grid): Berdiri, Door, Stok, Drop Seed ----------
    local function buildPositionControlsSection()
        local function getAccurateTilePos(): (number, number)
            local curX = PnB_getPX() or 0
            local curY = PnB_getPY() or 0
            return math.floor(curX), math.floor(curY)
        end
    
        local posCard = card()
        local function posRow(text: string, col: Color3, pos: any, id: string?)
            local c = row(posCard, 22, id and {0.32, 0.17, 0.17, 0.34} or {0.40, 0.30, 0.30})
            local b = c("TextButton", {Text = text, BackgroundColor3 = col, TextColor3 = T.white, TextSize = 10}, 5)
            local x = c("TextBox", {PlaceholderText = "X", Text = pos and tostring(pos.x) or ""}, 5)
            local y = c("TextBox", {PlaceholderText = "Y", Text = pos and tostring(pos.y) or ""}, 5)
            local i = id and c("TextBox", {PlaceholderText = "Seed ID", Text = id}, 5)
            return b, x, y, i
        end
    
        local standBtn, stockBtn, seedDropBtn
        standBtn, standXInput, standYInput = posRow("📍 Set Berdiri", Color3.fromRGB(88, 66, 150), state.standPos)
        stockBtn, stockXInput, stockYInput = posRow("📦 Set Stok", Color3.fromRGB(170, 95, 25), state.stockPos)
        seedDropBtn, seedXInput, seedYInput, seedIdInput = posRow("🌱 Set Drop", Color3.fromRGB(40, 120, 70), state.seedDropPos,
            tostring(state.targetSeedId or (genv.AutoBreakCustom and genv.AutoBreakCustom.TargetSeedID) or ""))
        local seedPosLabel = mk("TextLabel", posCard, {Size = UDim2.new(1, 0, 0, 14), TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd})

        -- Sisi Pos Stok relatif Pos Berdiri (menentukan arah isi otomatis saat Set Berdiri)
        local sideCell = row(posCard, 22, {1})
        local sideBtn = sideCell("TextButton", {Text = "", BackgroundColor3 = Color3.fromRGB(52, 58, 76), TextColor3 = T.white, TextSize = 10}, 5)
        local function updateSideBtn()
            sideBtn.Text = (state.stockSide == "Kiri")
                and "↔ Stok di KIRI  (Stok x-2 | Seed x+2)"
                or "↔ Stok di KANAN  (Stok x+2 | Seed x-2)"
        end
        updateSideBtn()
        sideBtn.MouseButton1Click:Connect(function()
            elevate()
            state.stockSide = (state.stockSide == "Kiri") and "Kanan" or "Kiri"
            updateSideBtn()
            if state.standPos then applyStandOffsets(state.standPos.x, state.standPos.y) end
        end)
    
        local function sync(p: any, xb: any, yb: any)
            if p and xb and yb then
                if not xb:IsFocused() then xb.Text = tostring(p.x) end
                if not yb:IsFocused() then yb.Text = tostring(p.y) end
            end
        end
        updateSeedUI = function()
            local ab = genv.AutoBreakCustom
            local sp = state.seedDropPos or (ab and ab.SeedDropPos)
            local sId = state.targetSeedId or (ab and ab.TargetSeedID)
            local seedName = (sId and ItemDB and ItemDB[tonumber(sId)]) and (" (" .. removeColorAndSymbols(ItemDB[tonumber(sId)].name) .. ")") or ""
            if sp then
                seedPosLabel.Text = string.format("Seed%s | auto-drop tas >= %d", seedName, state.seedDropThreshold or 195)
                sync(sp, seedXInput, seedYInput)
            else
                seedPosLabel.Text = "Drop Seed: belum diatur (ketik X,Y / klik Set)"
            end
        end
        updatePosUI = function()
            local ab = genv.AutoBreakCustom
            sync(state.standPos or (ab and ab.StandPos), standXInput, standYInput)
            sync(state.stockPos or (ab and ab.StockPos), stockXInput, stockYInput)
        end
        updateSeedUI()
        updatePosUI()
    
        -- tombol = posisi karakter sekarang; ketik X,Y = posisi manual
        local function bindPos(b: any, xb: any, yb: any, sKey: string, abKey: string, refresh: () -> ())
            local function apply(x: number, y: number)
                state[sKey] = {x = x, y = y}
                if genv.AutoBreakCustom then genv.AutoBreakCustom[abKey] = state[sKey] end
                if sKey == "standPos" then
                    applyStandOffsets(x, y)
                end
                refresh()
            end
            b.MouseButton1Click:Connect(function()
                elevate()
                apply(getAccurateTilePos())
            end)
            local function manual()
                elevate()
                local nx, ny = tonumber(xb.Text), tonumber(yb.Text)
                if nx and ny then apply(math.floor(nx), math.floor(ny)) end
            end
            xb.FocusLost:Connect(manual)
            yb.FocusLost:Connect(manual)
        end
        bindPos(standBtn, standXInput, standYInput, "standPos", "StandPos", updatePosUI)
        bindPos(stockBtn, stockXInput, stockYInput, "stockPos", "StockPos", updatePosUI)
        bindPos(seedDropBtn, seedXInput, seedYInput, "seedDropPos", "SeedDropPos", updateSeedUI)
    
        seedIdInput.FocusLost:Connect(function()
            elevate()
            local val = seedIdInput.Text
            state.targetSeedId = tonumber(val)
            if genv.AutoBreakCustom then genv.AutoBreakCustom.TargetSeedID = val end
            updateSeedUI()
        end)
    end
    buildPositionControlsSection()


    -- ---------- ARAH & MODE ----------
    local function buildDirectionAndMatrixSection()
        local PNB_MODES = {"1-Tile", "2-Far", "3-Block", "6-Block", "Custom"}
        local function dirText(): string
            return (state.direction == "Kiri") and "Arah: ◀ Kiri" or "Arah: Kanan ▶"
        end
        applyModePreset = function()
            local dirNum = (state.direction == "Kiri") and -1 or 1
            if state.mode == "3-Block" then
                state.customTiles = {[dirNum .. ",0"] = true, [dirNum .. ",-1"] = true, [dirNum .. ",-2"] = true}
            elseif state.mode == "6-Block" then
                state.customTiles = {
                    [dirNum .. ",0"] = true, [dirNum .. ",-1"] = true, [dirNum .. ",-2"] = true,
                    [(dirNum * 2) .. ",0"] = true, [(dirNum * 2) .. ",-1"] = true, [(dirNum * 2) .. ",-2"] = true,
                }
            end
        end
    
        local dm = row(scrollFrame, 26, {0.5, 0.5})
        dirBtn = dm("TextButton", {Text = dirText(), TextColor3 = Color3.fromRGB(209, 213, 219), Font = Enum.Font.GothamMedium})
        modeBtn = dm("TextButton", {Text = "Mode: " .. state.mode, TextColor3 = Color3.fromRGB(209, 213, 219), Font = Enum.Font.GothamMedium})
    
        dirBtn.MouseButton1Click:Connect(function()
            elevate()
            state.direction = (state.direction == "Kanan") and "Kiri" or "Kanan"
            dirBtn.Text = dirText()
            applyModePreset()
            refreshMatrixUI()
        end)
        modeBtn.MouseButton1Click:Connect(function()
            elevate()
            local curIdx = 1
            for idx, m in ipairs(PNB_MODES) do
                if state.mode == m then curIdx = idx; break end
            end
            state.mode = PNB_MODES[(curIdx % #PNB_MODES) + 1]
            modeBtn.Text = "Mode: " .. state.mode
            applyModePreset()
            refreshMatrixUI()
        end)
    
        -- ---------- GRID TILE 3x3 ----------
        local grid = mk("Frame", scrollFrame, {Name = "MatrixContainer", Size = UDim2.new(1, 0, 0, 110), BackgroundTransparency = 1})
        do
            local gl = Instance.new("UIGridLayout")
            gl.CellSize = UDim2.new(1 / 3, -3, 0, 34)
            gl.CellPadding = UDim2.fromOffset(4, 4)
            gl.SortOrder = Enum.SortOrder.LayoutOrder
            gl.Parent = grid
        end
        local cellButtons: {[string]: any} = {}
        local cellDefaultLabels: {[string]: string} = {
            ["-1,-2"] = "Kiri\nAtas", ["0,-2"] = "Tengah\nAtas", ["1,-2"] = "Kanan\nAtas",
            ["-1,-1"] = "Kiri\nTengah", ["0,-1"] = "👤 Badan\n(Non-Solid)", ["1,-1"] = "Kanan\nTengah",
            ["-1,0"] = "Kiri\nBawah", ["0,0"] = "👤 Kaki\n(Non-Solid)", ["1,0"] = "Kanan\nBawah",
        }
        refreshMatrixUI = function()
            for key, btn in pairs(cellButtons) do
                local nonSolid = key == "0,-1" or key == "0,0"
                if state.customTiles[key] then
                    btn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
                    btn.Text = "✓"
                    btn.TextColor3 = T.white
                    btn.TextSize = 16
                else
                    btn.BackgroundColor3 = nonSolid and Color3.fromRGB(30, 38, 52) or T.btn
                    btn.Text = cellDefaultLabels[key] or ""
                    btn.TextColor3 = nonSolid and Color3.fromRGB(130, 175, 220) or Color3.fromRGB(150, 155, 170)
                    btn.TextSize = nonSolid and 9 or 10
                end
            end
        end
        for _, key in ipairs({"-1,-2", "0,-2", "1,-2", "-1,-1", "0,-1", "1,-1", "-1,0", "0,0", "1,0"}) do
            local b = mk("TextButton", grid, {Name = "Tile_" .. key}, 6)
            b.MouseButton1Click:Connect(function()
                elevate()
                state.customTiles[key] = not state.customTiles[key]
                if not state.customTiles[key] then state.customTiles[key] = nil end
                state.mode = "Custom (1-Blok)"
                if modeBtn then modeBtn.Text = "Mode: Custom (1-Blok)" end
                refreshMatrixUI()
            end)
            cellButtons[key] = b
        end
        refreshMatrixUI()
    
        -- ---------- PRESET ----------
        local pc = row(scrollFrame, 24, {0.2, 0.2, 0.2, 0.2, 0.2})
        for _, p in ipairs({
            {"Kanan", {"1,0", "1,-1"}, "Kanan"},
            {"Kiri", {"-1,0", "-1,-1"}, "Kiri"},
            {"Atas", {"-1,-2", "0,-2", "1,-2"}},
            {"6-Tile", {"-1,-2", "0,-2", "1,-2", "1,-1", "1,0", "-1,-1"}},
            {"Reset"},
        }) do
            pc("TextButton", {Name = "Preset_" .. p[1], Text = p[1], TextSize = 9}, 6).MouseButton1Click:Connect(function()
                elevate()
                table.clear(state.customTiles)
                if p[2] then
                    for _, k in ipairs(p[2]) do state.customTiles[k] = true end
                    if p[3] then
                        state.direction = p[3]
                        dirBtn.Text = dirText()
                    end
                    state.mode = "Custom (1-Blok)"
                    modeBtn.Text = "Mode: Custom (1-Blok)"
                end
                refreshMatrixUI()
            end)
        end
    end
    buildDirectionAndMatrixSection()


    -- ---------- KECEPATAN PUKUL ----------
    local function buildSpeedAndRejoinSection()
        local speedCard = card()
        local sp1 = row(speedCard, 20, {0.25, 0.25, 0.25, 0.25})
        local sp2 = row(speedCard, 22, {0.12, 0.76, 0.12})
        local spMinus = sp2("TextButton", {Text = "−", TextSize = 13}, 5)
        local speedValLabel = sp2("TextLabel", {TextColor3 = Color3.fromRGB(56, 189, 248), Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Center}, 0)
        speedValLabel.BackgroundTransparency = 1
        local spPlus = sp2("TextButton", {Text = "+", TextSize = 13}, 5)
    
        local function updateSpeedLabel()
            local d = state.punchDelay
            state.placeDelay = math.clamp(d + 0.02, 0.10, 0.22)
            local note = if d <= 0.10 then "Super Cepat" elseif d <= 0.14 then "Cepat" elseif d <= 0.18 then "Normal" else "Aman"
            speedValLabel.Text = string.format("Break Delay: %.2fs (%s)", d, note)
        end
        for _, p in ipairs({{"⚡ 0.10s", 0.10}, {"🚀 0.14s", 0.14}, {"🎯 0.18s", 0.18}, {"🛡️ 0.24s", 0.24}}) do
            sp1("TextButton", {Text = p[1], TextSize = 9, Font = Enum.Font.GothamMedium}, 5).MouseButton1Click:Connect(function()
                elevate()
                state.punchDelay = p[2]
                updateSpeedLabel()
            end)
        end
        spMinus.MouseButton1Click:Connect(function()
            elevate()
            state.punchDelay = math.max(0.06, state.punchDelay - 0.02)
            updateSpeedLabel()
        end)
        spPlus.MouseButton1Click:Connect(function()
            elevate()
            state.punchDelay = math.min(0.40, state.punchDelay + 0.02)
            updateSpeedLabel()
        end)
        updateSpeedLabel()
    
        -- ---------- AUTO REJOIN ----------
        local rejoinToggleBtn = mk("TextButton", scrollFrame, {Size = UDim2.new(1, 0, 0, 24), TextSize = 10}, 6)
        rejoinStatusLabel = mk("TextLabel", scrollFrame, {Size = UDim2.new(1, 0, 0, 14), TextSize = 9, TextTruncate = Enum.TextTruncate.AtEnd})
        local function updateRejoinUI()
            rejoinToggleBtn.Text = state.autoRejoinWorld and "🔄 Auto Rejoin & Resume: ON" or "🔄 Auto Rejoin & Resume: OFF"
            rejoinToggleBtn.BackgroundColor3 = state.autoRejoinWorld and Color3.fromRGB(38, 166, 91) or T.btn
            rejoinToggleBtn.TextColor3 = state.autoRejoinWorld and T.white or T.text
            rejoinStatusLabel.Text = string.format("World: %s | warp Door -> Stand", state.savedWorldName or "---")
        end
        updateRejoinUI()
        rejoinToggleBtn.MouseButton1Click:Connect(function()
            elevate()
            state.autoRejoinWorld = not state.autoRejoinWorld
            local wName = getCurrentWorldName()
            if wName and #wName > 0 then state.savedWorldName = wName end
            updateRejoinUI()
            if state.autoRejoinWorld then
                if startRejoinWatchdog then startRejoinWatchdog() end
            elseif state.rejoinThread then
                task.cancel(state.rejoinThread)
                state.rejoinThread = nil
            end
        end)
    end
    buildSpeedAndRejoinSection()


    mk("TextLabel", scrollFrame, {Size = UDim2.new(1, 0, 0, 14), Text = "🛡️ Shield: Anti-AFK (20m) + Anti-Staff", TextColor3 = Color3.fromRGB(52, 211, 153), TextSize = 9, TextXAlignment = Enum.TextXAlignment.Center})

    -- pill ikut status
    task.spawn(function()
        while sg and sg.Parent do
            if pillRestoreBtn and pillRestoreBtn.Parent then
                pillRestoreBtn.Text = state.autoPnB and "🧱 PnB [RUN] ↗" or "🧱 PnB [IDLE] ↗"
            end
            if pillToggleBtn and pillToggleBtn.Parent then
                pillToggleBtn.Text = state.autoPnB and "⏹ STOP" or "▶ START"
                pillToggleBtn.BackgroundColor3 = state.autoPnB and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(34, 197, 94)
            end
            task.wait(0.5)
        end
    end)
end

-- Action helpers untuk testing dan integrasi programmatic
genv.PnB_Actions = {
    selectBlock = function(id: number)
        local meta = ItemDB[id]
        if meta then
            state.selectedBlockId = id
            state.selectedBlockName = meta.name
            if updatePickButton then updatePickButton() end
            return true
        end
        return false
    end,
    setMode = function(m: string)
        if m == "1-Tile" or m == "2-Far" or m == "3-Block" or m == "6-Block" or m == "Custom" or m == "Custom (1-Blok)" then
            state.mode = m
            if applyModePreset then applyModePreset() end
            if refreshMatrixUI then refreshMatrixUI() end
            if modeBtn then modeBtn.Text = "Mode: " .. m end
            return true
        end
        return false
    end,
    setDirection = function(d: string)
        if d == "Kanan" or d == "Kiri" then
            state.direction = d
            if dirBtn then dirBtn.Text = (d == "Kanan") and "Arah: Kanan ▶" or "Arah: ◀ Kiri" end
            return true
        end
        return false
    end,
    setCustomTile = function(dx: number, dy: number, enabled: boolean)
        local key = dx .. "," .. dy
        if enabled then
            state.customTiles[key] = true
        else
            state.customTiles[key] = nil
        end
        refreshMatrixUI()
        return true
    end,
    applyPreset = function(name: string)
        if name == "Kanan" then
            table.clear(state.customTiles)
            state.customTiles["1,0"] = true
            state.customTiles["1,-1"] = true
            state.direction = "Kanan"
        elseif name == "Kiri" then
            table.clear(state.customTiles)
            state.customTiles["-1,0"] = true
            state.customTiles["-1,-1"] = true
            state.direction = "Kiri"
        elseif name == "Atas" or name == "Atas (3)" then
            table.clear(state.customTiles)
            state.customTiles["-1,-2"] = true
            state.customTiles["0,-2"] = true
            state.customTiles["1,-2"] = true
        elseif name == "6-Tile" or name == "6-Blok" then
            table.clear(state.customTiles)
            state.customTiles["-1,-2"] = true
            state.customTiles["0,-2"] = true
            state.customTiles["1,-2"] = true
            state.customTiles["1,-1"] = true
            state.customTiles["1,0"] = true
            state.customTiles["-1,-1"] = true
        elseif name == "Non-Solid" or name == "Sugarcane" or name == "FishTank" then
            table.clear(state.customTiles)
            state.customTiles["0,-1"] = true
            state.customTiles["0,0"] = true
            state.customTiles["1,-1"] = true
            state.customTiles["1,0"] = true
            state.customTiles["0,-2"] = true
        elseif name == "Full" or name == "Full (9)" then
            table.clear(state.customTiles)
            state.customTiles["-1,-2"] = true
            state.customTiles["0,-2"] = true
            state.customTiles["1,-2"] = true
            state.customTiles["-1,-1"] = true
            state.customTiles["0,-1"] = true
            state.customTiles["1,-1"] = true
            state.customTiles["-1,0"] = true
            state.customTiles["0,0"] = true
            state.customTiles["1,0"] = true
        elseif name == "Reset" then
            table.clear(state.customTiles)
        end
        state.mode = "Custom (1-Blok)"
        if modeBtn then modeBtn.Text = "Mode: Custom (1-Blok)" end
        if dirBtn then dirBtn.Text = (state.direction == "Kanan") and "Arah: Kanan ▶" or "Arah: ◀ Kiri" end
        refreshMatrixUI()
        return true
    end,
    getCustomTiles = function()
        return state.customTiles
    end,
    refreshMatrix = refreshMatrixUI,
    toggleClaim = function(on: boolean?)
        -- Auto Claim selalu aktif, tidak bisa dimatikan
        return true
    end,
    togglePnB = function(on: boolean?)
        if on == nil then
            state.autoPnB = not state.autoPnB
        else
            state.autoPnB = on
        end
        updatePnBButton()
        if state.autoPnB then
            startPnBWorker()
        elseif state.pnbThread then
            sendKeySafe(Enum.KeyCode.A, false)
            sendKeySafe(Enum.KeyCode.D, false)
            task.cancel(state.pnbThread)
            state.pnbThread = nil
            if updateStatusLabel then updateStatusLabel("Status: Berhenti (Idle)") end
        end
        return state.autoPnB
    end,
    setSeedDropPos = function(x: number, y: number)
        state.seedDropPos = {x = x, y = y}
        if genv.AutoBreakCustom then genv.AutoBreakCustom.SeedDropPos = state.seedDropPos end
        if updateSeedUI then updateSeedUI() end
        return true
    end,
    setTargetSeed = function(id: number)
        state.targetSeedId = id
        if genv.AutoBreakCustom then genv.AutoBreakCustom.TargetSeedID = tostring(id) end
        if seedIdInput then seedIdInput.Text = tostring(id) end
        if updateSeedUI then updateSeedUI() end
        return true
    end,
    setStandPos = function(x: number, y: number)
        state.standPos = {x = x, y = y}
        if genv.AutoBreakCustom then genv.AutoBreakCustom.StandPos = state.standPos end
        applyStandOffsets(x, y)
        return true
    end,
    setStockPos = function(x: number, y: number)
        state.stockPos = {x = x, y = y}
        if genv.AutoBreakCustom then genv.AutoBreakCustom.StockPos = state.stockPos end
        if updatePosUI then updatePosUI() end
        return true
    end,
    save = function()
        return true
    end
}
shared.PnB_Actions = genv.PnB_Actions

genv.PnB_Cleanup = function()
    state.autoPnB = false
    state.autoClaim = false
    state.autoRejoinWorld = false
    if state.rejoinThread then
        task.cancel(state.rejoinThread)
        state.rejoinThread = nil
    end
    sendKeySafe(Enum.KeyCode.A, false)
    sendKeySafe(Enum.KeyCode.D, false)
    if state.pnbThread then
        task.cancel(state.pnbThread)
        state.pnbThread = nil
    end
    if state.claimThread then
        task.cancel(state.claimThread)
        state.claimThread = nil
    end
    for _, c in ipairs(state.connections) do
        pcall(function() c:Disconnect() end)
    end
    state.connections = {}
    if sg and sg.Parent then
        sg:Destroy()
    end
    if pickerModal and pickerModal.Parent then
        pickerModal:Destroy()
    end
    if Sfx and origSfxPlay then
        Sfx.play = origSfxPlay
    end
    if Sfx and origSfxPlayAt then
        Sfx.playAt = origSfxPlayAt
    end
    genv.PnB_State = nil
    genv.PnB_Actions = nil
    shared.PnB_State = nil
    shared.PnB_Actions = nil
    print("[PnB] Selesai di-cleanup.")
end
shared.PnB_Cleanup = genv.PnB_Cleanup

-- Inisialisasi otomatis Rejoin Watchdog jika autoRejoinWorld aktif
if state.autoRejoinWorld and startRejoinWatchdog then
    task.spawn(function()
        task.wait(1.0)
        startRejoinWatchdog()
    end)
end

-- 💎 Auto Claim langsung aktif saat script dijalankan dan tidak bisa dimatikan
state.autoClaim = true
startClaimWorker()
task.spawn(vacuumNearbyDrops)

print("[PnB] Put and Break & Auto Claim (Pro V7.1 - Clean & Pure Engine) siap digunakan!")