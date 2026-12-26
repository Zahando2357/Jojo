local SRC = [==[
if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
repeat task.wait() until Players.LocalPlayer

local lp = Players.LocalPlayer
local OWNER = "Sametreyiz_W0W"
local ALT = "TheAX660"
local SCRIPT_VER = "2026.12.26.r8"

local BASE = "https://standout-ac823-default-rtdb.europe-west1.firebasedatabase.app"
local PATH = "sc_9vK3mQx7LpT2wRz5Nb8Y"
local ENDPOINT = BASE .. "/" .. PATH .. ".json"
local JOIN_ENDPOINT = BASE .. "/jn_Q4pX8vN2kL7mZ3Rt6Wb.json"
local STATUS_ENDPOINT = BASE .. "/st_W6hD3nR8xK2pV5qZc9Ym.json"

local HS = game:GetService("HttpService")
local RS = game:GetService("RunService")
local req = request or http_request or (syn and syn.request)

local function armTeleportReload()
    pcall(function()
        if writefile then writefile("stand_unified.lua", SRC) end
        local q = queue_on_teleport or (syn and syn.queue_on_teleport)
        if q then
            q('local ENV=(getgenv and getgenv()) or _G; ENV.StandForceReload=true; if isfile and isfile("stand_unified.lua") then loadstring(readfile("stand_unified.lua"))() end')
        end
    end)
end
armTeleportReload()

local function runOwner()
    local ENV = (getgenv and getgenv()) or _G
    ENV.StandMainGen = (ENV.StandMainGen or 0) + 1
    local GEN = ENV.StandMainGen
    local function alive() return ENV.StandMainGen == GEN end

    local UIS = game:GetService("UserInputService")

    pcall(function()
        for _, p in ipairs({game:GetService("CoreGui"), lp:WaitForChild("PlayerGui")}) do
            for _, old in ipairs(p:GetChildren()) do
                if old.Name == "StandUI" then old:Destroy() end
            end
        end
    end)

    local STATE_FILE = "StandUI_state.json"
    local saved = {pos = {}, cfg = {}}
    pcall(function()
        if isfile and isfile(STATE_FILE) then
            local dec = HS:JSONDecode(readfile(STATE_FILE))
            if type(dec) == "table" then
                saved.pos = type(dec.pos) == "table" and dec.pos or {}
                saved.cfg = type(dec.cfg) == "table" and dec.cfg or {}
            end
        end
    end)

    local autoSaveOn = (saved.cfg.autoSaveOn ~= nil) and (saved.cfg.autoSaveOn == true) or true
    local S = {ping = 0, lastSend = 0, joinOk = nil, lastJoin = 0, altN = nil, altChange = 0, altInfo = nil}
    local standOn, mode, punchId = false, "none", "0"
    local punchWindowUntil = 0
    local sent, failed = nil, false
    local mimicOn, emoteSig, emoteMsg = false, "", "kapali"
    local hideLocks = saved.cfg.hideLocks == true
    local flingOn = saved.cfg.flingOn == true
    local flingForce = tonumber(saved.cfg.flingForce) or 500
    local flingHeavy = tonumber(saved.cfg.flingHeavy) or 100
    local flingStep = tonumber(saved.cfg.flingStep) or 50
    local flingMethod = (saved.cfg.flingMethod == "old") and "old" or "iy"

    -- Spin modlari (dokunulmadi)
    local SPIN_MODES = {
        "null_fall", "low_vel",
        "face_owner_lock", "yaw_zero_clamp", "hip_align_front",
        "vel_brake_face", "cframe_snap_fwd", "gyro_brake_zero",
        "axis_pin_front", "tick_reset_yaw",
    }
    local spinIdx = tonumber(saved.cfg.spinIdx) or 1

    local aimbotOn = saved.cfg.aimbotOn == true
    local aimbotRange = tonumber(saved.cfg.aimbotRange) or 5
    local lockTargetOn = saved.cfg.lockTargetOn == true
    local noFallOn = saved.cfg.noFallOn == true
    local piloting, carryOn = false, false
    local carryMethod = (saved.cfg.carryMethod == "sync") and "sync" or "normal"
    local carryOffsetY = tonumber(saved.cfg.carryOffsetY) or -2.6
    local carrySpeed = tonumber(saved.cfg.carrySpeed) or 24
    local carryWalkMode = (saved.cfg.carryWalkMode ~= nil) and (saved.cfg.carryWalkMode == true) or true
    local carryFreezeY = false
    local fastJoinOn = saved.cfg.fastJoinOn == true
    local lowLatencyOn = (saved.cfg.lowLatencyOn ~= nil) and (saved.cfg.lowLatencyOn == true) or true
    local leadMs = tonumber(saved.cfg.leadMs) or 120
    local attackModeOn, attackActive = saved.cfg.attackModeOn == true, false
    local selectedTool = ""
    local jumpId = "0"
    local resetPulse = 0
    local settingsOpen = false
    local invCollapsed = false

    local floatVis = type(saved.cfg.floatVis) == "table" and saved.cfg.floatVis or {}

    local function persistAll()
        if not autoSaveOn then return end
        saved.cfg = {
            autoSaveOn = autoSaveOn,
            hideLocks = hideLocks,
            flingOn = flingOn,
            flingForce = flingForce,
            flingHeavy = flingHeavy,
            flingStep = flingStep,
            flingMethod = flingMethod,
            spinIdx = spinIdx,
            aimbotOn = aimbotOn,
            aimbotRange = aimbotRange,
            lockTargetOn = lockTargetOn,
            noFallOn = noFallOn,
            carryMethod = carryMethod,
            carryOffsetY = carryOffsetY,
            carrySpeed = carrySpeed,
            carryWalkMode = carryWalkMode,
            fastJoinOn = fastJoinOn,
            lowLatencyOn = lowLatencyOn,
            leadMs = leadMs,
            attackModeOn = attackModeOn,
            floatVis = floatVis,
        }
        pcall(function() if writefile then writefile(STATE_FILE, HS:JSONEncode(saved)) end end)
    end

    local function getPos(name, default)
        local s = saved.pos and saved.pos[name]
        if type(s) == "table" and #s == 4 then return UDim2.new(s[1], s[2], s[3], s[4]) end
        return default
    end
    local function savePos(name, p)
        if not autoSaveOn then return end
        saved.pos[name] = {p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset}
        pcall(function() if writefile then writefile(STATE_FILE, HS:JSONEncode(saved)) end end)
    end

    local noFallConn, noFallCharConn = nil, nil
    local function attachNoFall(char)
        if noFallConn then noFallConn:Disconnect() noFallConn = nil end
        if not noFallOn or not char then return end
        local root = char:WaitForChild("HumanoidRootPart", 5)
        if not root or not noFallOn then return end
        noFallConn = RS.Heartbeat:Connect(function()
            if not noFallOn or not root or not root.Parent then
                if noFallConn then noFallConn:Disconnect() noFallConn = nil end
                return
            end
            local prevVel = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.zero
            RS.RenderStepped:Wait()
            if root and root.Parent then root.AssemblyLinearVelocity = prevVel end
        end)
    end
    local function setNoFall(state)
        noFallOn = state
        if noFallConn then noFallConn:Disconnect() noFallConn = nil end
        if noFallCharConn then noFallCharConn:Disconnect() noFallCharConn = nil end
        if noFallOn then
            attachNoFall(lp.Character)
            noFallCharConn = lp.CharacterAdded:Connect(attachNoFall)
        end
        persistAll()
    end

    local lastJumpPulse, lastJumpSeen = 0, false
    local function captureMimic()
        if not mimicOn then return nil end
        local char = lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local animator = hum and hum:FindFirstChildOfClass("Animator")
        if not animator then return nil end
        local ids, loops, poss, speeds, sigParts = {}, {}, {}, {}, {}
        for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
            local a = tr.Animation
            local id = a and a.AnimationId
            if id and id ~= "" and tr.WeightCurrent > 0.05 then
                ids[#ids + 1] = id loops[#loops + 1] = tr.Looped poss[#poss + 1] = tr.TimePosition speeds[#speeds + 1] = tr.Speed
                sigParts[#sigParts + 1] = id .. "@" .. tostring(math.floor(tr.TimePosition * 20))
            end
        end
        local rg = (hum.RigType == Enum.HumanoidRigType.R6) and "R6" or "R15"
        local moving = hum.MoveDirection.Magnitude > 0.1
        local jumping = hum.Jump
        if jumping and not lastJumpSeen then lastJumpPulse = lastJumpPulse + 1 end
        lastJumpSeen = jumping
        local sig = table.concat(sigParts, "|") .. "#" .. (moving and "1" or "0") .. "#" .. tostring(lastJumpPulse)
        if sig ~= emoteSig then emoteSig = sig end
        return {ids = ids, lp = loops, ps = poss, sp = speeds, rg = rg, mv = moving, jp = jumping, jpp = lastJumpPulse, seq = emoteSig}
    end
    local function toggleMimic()
        mimicOn = not mimicOn
        if mimicOn then emoteMsg = "taklit ACIK" captureMimic() else emoteSig = "" emoteMsg = "kapali" end
    end

    local pilotJumpPulse, lastPilotJumpState, pilotAnchorCF = 0, false, nil
    local pilotQueue = {}
    local function isPilotActive() return standOn and piloting end
    local function samplePilotFrame()
        local char = lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local cam = workspace.CurrentCamera
        local md = hum and hum.MoveDirection or Vector3.zero
        local isJump = hum and hum.Jump or false
        if isJump and not lastPilotJumpState then pilotJumpPulse = pilotJumpPulse + 1 end
        lastPilotJumpState = isJump
        local worldMove = Vector3.zero
        if md.Magnitude > 0.05 and cam then
            local fwd = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
            local right = Vector3.new(cam.CFrame.RightVector.X, 0, cam.CFrame.RightVector.Z)
            fwd = fwd.Magnitude > 0.01 and fwd.Unit or Vector3.new(0, 0, -1)
            right = right.Magnitude > 0.01 and right.Unit or Vector3.new(1, 0, 0)
            worldMove = (fwd * (-md.Z) + right * md.X)
            if worldMove.Magnitude > 1 then worldMove = worldMove.Unit end
        elseif md.Magnitude > 0.05 then
            worldMove = md.Unit
        end
        local lookVec = Vector3.new(0, 0, -1)
        if cam then
            local lv = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
            if lv.Magnitude > 0.01 then lookVec = lv.Unit end
        end
        return {
            on = true,
            mx = math.floor(worldMove.X * 1000) / 1000,
            mz = math.floor(worldMove.Z * 1000) / 1000,
            lx = math.floor(lookVec.X * 1000) / 1000,
            lz = math.floor(lookVec.Z * 1000) / 1000,
            jp = pilotJumpPulse,
            st = workspace:GetServerTimeNow(),
        }
    end
    local recConn = RS.RenderStepped:Connect(function()
        if not alive() then recConn:Disconnect() return end
        if isPilotActive() then pilotQueue = {samplePilotFrame()} else pilotQueue = {} end
    end)

    local function getOwnerPingVelocity()
        local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
        local v = root and root.AssemblyLinearVelocity or Vector3.zero
        local altPing = (S.altInfo and tonumber(S.altInfo.ping)) or S.ping
        local effPing = lowLatencyOn and (math.max(S.ping, altPing) + leadMs) or S.ping
        return {vx = math.floor(v.X * 10) / 10, vy = math.floor(v.Y * 10) / 10, vz = math.floor(v.Z * 10) / 10, ping = S.ping, altPing = altPing, effPing = effPing, leadMs = leadMs, ll = lowLatencyOn}
    end

    local function stateString() return (standOn and "1" or "0") .. "|" .. (standOn and mode or "none") .. "|" .. punchId end
    local atkPulse = 0
    task.spawn(function()
        while alive() do
            local c = stateString()
            local e = mimicOn and captureMimic() or false
            local pFlag = isPilotActive()
            local pc = pFlag and (pilotQueue[#pilotQueue] or samplePilotFrame()) or false
            local crFlag = (standOn and carryOn and not pFlag) and true or false
            local eqTool = (standOn and attackModeOn) and selectedTool or ""
            local atkOn = (standOn and attackModeOn and attackActive) and true or false
            if atkOn then atkPulse = (atkPulse + 1) % 1000000 end
            local punchActive = tick() < punchWindowUntil
            local spMode = SPIN_MODES[spinIdx] or "null_fall"
            local pv = getOwnerPingVelocity()
            local key = c .. "#" .. (e and e.seq or "off")
                .. "#" .. tostring(flingOn) .. "," .. tostring(flingForce) .. "," .. tostring(flingHeavy) .. "," .. tostring(aimbotOn) .. "," .. tostring(aimbotRange) .. "," .. tostring(lockTargetOn) .. "," .. tostring(punchActive) .. "," .. flingMethod .. "," .. spMode
                .. "#" .. tostring(pFlag) .. "#" .. tostring(crFlag) .. "#" .. carryMethod .. "#" .. tostring(math.floor(carryOffsetY * 100) / 100) .. "#" .. tostring(carrySpeed) .. "#" .. tostring(carryWalkMode) .. "#" .. tostring(carryFreezeY)
                .. "#" .. (pc and (pc.mx .. "," .. pc.mz .. "," .. pc.lx .. "," .. pc.lz .. "," .. pc.jp .. "," .. tostring(math.floor((pc.st or 0) * 1000))) or "0")
                .. "#" .. pv.vx .. "," .. pv.vy .. "," .. pv.vz .. "," .. pv.effPing .. "," .. tostring(lowLatencyOn) .. "," .. tostring(leadMs)
                .. "#" .. jumpId .. "#" .. tostring(resetPulse) .. "#" .. eqTool .. "#" .. tostring(atkOn) .. "#" .. tostring(atkPulse)
            if key ~= sent then
                local t0 = tick()
                local ok, r = pcall(req, {
                    Url = ENDPOINT, Method = "PUT",
                    Headers = {["Content-Type"] = "application/json"},
                    Body = HS:JSONEncode({
                        c = c, e = e or false,
                        f = {on = flingOn, pw = flingForce, hv = flingHeavy, ab = aimbotOn, ar = aimbotRange, lt = lockTargetOn, pa = punchActive, fm = flingMethod, sp = spMode},
                        pl = pFlag, cr = crFlag, cm = carryMethod, cy = carryOffsetY, cs = carrySpeed, cw = carryWalkMode, cf = carryFreezeY,
                        pv = pv, pc = pc, q = pilotQueue, j = jumpId, rst = resetPulse,
                        eq = eqTool, ak = atkOn, ap = atkPulse, n = math.floor(tick() * 1000),
                    }),
                })
                if ok and r and r.StatusCode == 200 then
                    sent = key failed = false S.ping = math.floor((tick() - t0) * 1000) S.lastSend = tick()
                else
                    failed = true task.wait(1)
                end
            end
            task.wait(lowLatencyOn and (pFlag and 0.012 or 0.025) or (pFlag and 0.02 or 0.05))
        end
        setNoFall(false)
    end)

    local function bindTap(btn, fn)
        local downPos, downTime, fired = nil, 0, false
        btn.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
                downPos, downTime, fired = inp.Position, tick(), false
            end
        end)
        btn.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
                if not fired and downPos and (inp.Position - downPos).Magnitude <= 28 and (tick() - downTime) < 1.5 then
                    fired = true fn()
                end
            end
        end)
        btn.Activated:Connect(function() if not fired then fired = true fn() end end)
        btn.MouseButton1Click:Connect(function() if not fired then fired = true fn() end end)
    end

    local function bindHold(btn, stepFn, interval)
        local held, token = false, 0
        btn.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
                held = true token = token + 1 local myTok = token
                stepFn()
                task.spawn(function()
                    task.wait(0.18)
                    while held and token == myTok and alive() do stepFn() task.wait(interval or 0.05) end
                end)
            end
        end)
        local function stop() held = false token = token + 1 end
        btn.InputEnded:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then stop() end end)
        UIS.InputEnded:Connect(function(inp) if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then stop() end end)
    end

    local function makeDraggable(handle, target, name, isLocked, onClick)
        local active, moved, startInput, startPos, startGui = false, false
        handle.InputBegan:Connect(function(input)
            if active then return end
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                active, moved = true, false startInput, startPos, startGui = input, input.Position, target.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End and active and input == startInput then
                        active = false
                        if not moved and onClick then onClick() elseif moved and not isLocked() then savePos(name, target.Position) end
                    end
                end)
            end
        end)
        UIS.InputChanged:Connect(function(input)
            if not active then return end
            if input == startInput or input.UserInputType == Enum.UserInputType.MouseMovement then
                local d = input.Position - startPos
                if d.Magnitude > 10 then moved = true end
                if moved and not isLocked() then
                    target.Position = UDim2.new(startGui.X.Scale, startGui.X.Offset + d.X, startGui.Y.Scale, startGui.Y.Offset + d.Y)
                end
            end
        end)
    end

    local lockedMain, lockedGroup = false, false
    local ON_COLOR, OFF_COLOR = Color3.fromRGB(0, 150, 70), Color3.fromRGB(30, 30, 30)

    local gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn, gui.ZIndexBehavior, gui.IgnoreGuiInset = "StandUI", false, Enum.ZIndexBehavior.Sibling, true
    if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then gui.Parent = lp:WaitForChild("PlayerGui") end

    local function mk(parent, text, size, pos)
        local b = Instance.new("TextButton")
        b.Size, b.Position, b.Text = size, pos, text
        b.BackgroundColor3, b.BackgroundTransparency = OFF_COLOR, 0.1
        b.TextColor3, b.TextScaled, b.Font = Color3.new(1, 1, 1), true, Enum.Font.GothamBold
        b.AutoButtonColor, b.ZIndex, b.Parent = false, 20, parent
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
        return b
    end
    local function mk2(parent, text, size, pos, color)
        local b = Instance.new("TextButton")
        b.Size, b.Position, b.Text = size, pos, text
        b.BackgroundColor3, b.BackgroundTransparency = color or OFF_COLOR, 0.1
        b.TextColor3, b.TextSize, b.Font = Color3.new(1, 1, 1), 13, Enum.Font.GothamBold
        b.AutoButtonColor, b.ZIndex, b.Parent = false, 25, parent
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        return b
    end
    local function label(parent, text, y)
        local l = Instance.new("TextLabel")
        l.Size, l.Position = UDim2.new(1, -20, 0, 20), UDim2.new(0, 10, 0, y)
        l.BackgroundTransparency, l.TextColor3 = 1, Color3.fromRGB(205, 205, 215)
        l.Font, l.TextSize, l.TextXAlignment = Enum.Font.GothamBold, 13, Enum.TextXAlignment.Left
        l.Text, l.ZIndex, l.Parent = text, 25, parent
        return l
    end

    local g1 = Instance.new("Frame")
    g1.BackgroundTransparency, g1.Size = 1, UDim2.new(0, 192, 0, 44)
    g1.Position, g1.ZIndex, g1.Parent = getPos("g1", UDim2.new(1, -210, 0.18, 0)), 20, gui
    local standBtn = mk(g1, "Stand", UDim2.new(0, 94, 1, 0), UDim2.new(0, 0, 0, 0))
    local lockMain = mk(g1, "🔓", UDim2.new(0, 46, 1, 0), UDim2.new(0, 100, 0, 0))
    local gearBtn = mk(g1, "⚙", UDim2.new(0, 40, 1, 0), UDim2.new(0, 152, 0, 0))
    gearBtn.BackgroundColor3 = Color3.fromRGB(30, 100, 220)

    local defs = {
        {"barrage", "Barrage", 0.25}, {"kick", "Kick Barrage", 0.31}, {"block", "Block", 0.37},
        {"punch", "Heavy Punch", 0.43}, {"emote", "Emote", 0.49}, {"pilot", "Pilot", 0.55}, {"carry", "Carry", 0.61},
    }
    local btns, grp = {}, {}
    for _, d in ipairs(defs) do
        local b = mk(gui, d[2], UDim2.new(0, 118, 0, 42), getPos(d[1], UDim2.new(1, -134, d[3], 0)))
        b.Visible, b.ZIndex = false, 30
        btns[d[1]] = b grp[#grp + 1] = b
    end
    local lockGroup = mk(gui, "🔓", UDim2.new(0, 48, 0, 42), getPos("lockgrp", UDim2.new(1, -188, 0.25, 0)))
    lockGroup.Visible, lockGroup.ZIndex = false, 30

    local carryCtrlGroup = Instance.new("Frame")
    carryCtrlGroup.BackgroundTransparency = 1
    carryCtrlGroup.Size = UDim2.new(0, 122, 0, 42)
    carryCtrlGroup.Position = getPos("carrygrp", UDim2.new(1, -320, 0.61, 0))
    carryCtrlGroup.Visible, carryCtrlGroup.ZIndex, carryCtrlGroup.Parent = false, 35, gui
    local carryUpBtn = mk(carryCtrlGroup, "↑", UDim2.new(0, 38, 1, 0), UDim2.new(0, 0, 0, 0))
    local carryDownBtn = mk(carryCtrlGroup, "↓", UDim2.new(0, 38, 1, 0), UDim2.new(0, 42, 0, 0))
    local carryFreezeBtn = mk(carryCtrlGroup, "❄️", UDim2.new(0, 38, 1, 0), UDim2.new(0, 84, 0, 0))
    carryFreezeBtn.BackgroundColor3 = Color3.fromRGB(30, 115, 195)

    local atkDock = Instance.new("Frame")
    atkDock.BackgroundTransparency, atkDock.Size, atkDock.Visible, atkDock.ZIndex, atkDock.Parent = 1, UDim2.new(0, 220, 0, 240), false, 24, gui
    local attackBtn = mk(atkDock, "Attack", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0))
    local invBox = Instance.new("Frame")
    invBox.BackgroundColor3, invBox.BackgroundTransparency = Color3.fromRGB(18, 18, 22), 0.12
    invBox.Size, invBox.Position, invBox.ClipsDescendants, invBox.Parent = UDim2.new(1, 0, 0, 194), UDim2.new(0, 0, 0, 46), true, atkDock
    Instance.new("UICorner", invBox).CornerRadius = UDim.new(0, 8)
    local invHeader = mk2(invBox, "Envanter [-]", UDim2.new(1, -8, 0, 28), UDim2.new(0, 4, 0, 4), Color3.fromRGB(38, 38, 48))
    local invScroll = Instance.new("ScrollingFrame")
    invScroll.Size, invScroll.Position = UDim2.new(1, -8, 1, -38), UDim2.new(0, 4, 0, 35)
    invScroll.BackgroundTransparency, invScroll.BorderSizePixel, invScroll.ScrollBarThickness = 1, 0, 4
    invScroll.CanvasSize, invScroll.Parent = UDim2.new(0, 0, 0, 0), invBox
    local invGrid = Instance.new("UIGridLayout")
    invGrid.CellSize, invGrid.CellPadding = UDim2.new(0, 98, 0, 40), UDim2.new(0, 6, 0, 6)
    invGrid.Parent = invScroll

    local function rebuildInventory()
        for _, ch in ipairs(invScroll:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
        local tools = (S.altInfo and type(S.altInfo.tools) == "table") and S.altInfo.tools or {}
        if #tools == 0 then
            local empty = mk2(invScroll, "Esya yok", UDim2.new(0, 202, 0, 36), UDim2.new(0, 0, 0, 0), Color3.fromRGB(28, 28, 32))
            empty.Parent = invScroll invScroll.CanvasSize = UDim2.new(0, 0, 0, 44) return
        end
        for i, tname in ipairs(tools) do
            local isEq = (selectedTool == tname)
            local b = mk2(invScroll, tostring(i) .. ". " .. tostring(tname), UDim2.new(0, 98, 0, 40), UDim2.new(0, 0, 0, 0), isEq and ON_COLOR or OFF_COLOR)
            b.TextScaled, b.Parent = true, invScroll
            bindTap(b, function() selectedTool = (selectedTool == tname) and "" or tname sent = nil rebuildInventory() end)
        end
        invScroll.CanvasSize = UDim2.new(0, 0, 0, math.ceil(#tools / 2) * 46 + 6)
    end

    -- Yuzen ac/kapa kisayol butonlari (👁 / ❌)
    local floatBtns, floatRefs = {}, {}
    local function syncFloats()
        for key, ref in pairs(floatRefs) do
            local show = floatVis[key] == true
            ref.btn.Visible = show
            if show then
                local st = ref.get()
                ref.btn.Text = ref.title .. ": " .. (st and "ACIK" or "KAPALI")
                ref.btn.BackgroundColor3 = st and ON_COLOR or OFF_COLOR
            end
        end
    end
    local function registerFloat(key, title, ySlot, getFn, toggleFn)
        local btn = mk(gui, title, UDim2.new(0, 132, 0, 38), getPos("fl_" .. key, UDim2.new(0, 16, 0.35 + (ySlot * 0.07), 0)))
        btn.Visible, btn.ZIndex = false, 36
        floatBtns[key] = btn
        floatRefs[key] = {btn = btn, title = title, get = getFn, toggle = toggleFn}
        makeDraggable(btn, btn, "fl_" .. key, function() return lockedGroup end, function() toggleFn() syncFloats() end)
    end

    local settingsFrame = Instance.new("Frame")
    settingsFrame.BackgroundColor3, settingsFrame.BackgroundTransparency = Color3.fromRGB(20, 20, 24), 0.08
    settingsFrame.Size, settingsFrame.Position = UDim2.new(0, 340, 0, 350), getPos("settings", UDim2.new(0.5, -170, 0.18, 0))
    settingsFrame.Visible, settingsFrame.ClipsDescendants, settingsFrame.ZIndex, settingsFrame.Parent = false, true, 40, gui
    Instance.new("UICorner", settingsFrame).CornerRadius = UDim.new(0, 8)
    local sTitle = mk2(settingsFrame, "⚙ Ayarlar (surukle / kaydir)", UDim2.new(1, -10, 0, 30), UDim2.new(0, 5, 0, 5), Color3.fromRGB(40, 40, 48))

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size, scroll.Position = UDim2.new(1, -8, 1, -42), UDim2.new(0, 4, 0, 38)
    scroll.BackgroundTransparency, scroll.BorderSizePixel = 1, 0
    scroll.ScrollBarThickness, scroll.ScrollingDirection = 5, Enum.ScrollingDirection.Y
    scroll.CanvasSize, scroll.Parent = UDim2.new(0, 0, 0, 980), settingsFrame

    local eyeCallbacks = {}
    local function addToggleRow(y, text, key, getFn, toggleFn)
        label(scroll, text, y + 4)
        local tBtn = mk2(scroll, "KAPALI", UDim2.new(0, 74, 0, 26), UDim2.new(1, -148, 0, y))
        local eyeBtn = mk2(scroll, "👁", UDim2.new(0, 30, 0, 26), UDim2.new(1, -70, 0, y), Color3.fromRGB(45, 85, 145))
        local xBtn = mk2(scroll, "❌", UDim2.new(0, 30, 0, 26), UDim2.new(1, -36, 0, y), Color3.fromRGB(120, 35, 35))
        bindTap(tBtn, function() toggleFn() end)
        bindTap(eyeBtn, function() floatVis[key] = true persistAll() syncFloats() end)
        bindTap(xBtn, function() floatVis[key] = false persistAll() syncFloats() end)
        eyeCallbacks[key] = function(txt, col) tBtn.Text = txt tBtn.BackgroundColor3 = col end
    end

    local hideLocksBtn = mk2(scroll, "GORUNUR", UDim2.new(0, 90, 0, 26), UDim2.new(1, -98, 0, 4))
    label(scroll, "Kilit tuslarini gizle", 8)
    local autoSaveBtn = mk2(scroll, "ACIK", UDim2.new(0, 90, 0, 26), UDim2.new(1, -98, 0, 34))
    label(scroll, "Auto Save (Tum Ayarlar)", 38)

    label(scroll, "— FLING & SPIN (10 MOD) —", 68)
    addToggleRow(92, "Fling", "fling", function() return flingOn end, function() flingOn = not flingOn sent = nil persistAll() refresh() end)
    local flingModeBtn = mk2(scroll, "IY FLING", UDim2.new(0, 108, 0, 26), UDim2.new(1, -116, 0, 124), Color3.fromRGB(0, 110, 160))
    label(scroll, "Fling Yontemi", 128)
    local spinModeBtn = mk2(scroll, "NULL_FALL", UDim2.new(0, 156, 0, 26), UDim2.new(1, -164, 0, 156), Color3.fromRGB(90, 55, 175))
    label(scroll, "Spin Modu", 160)

    addToggleRow(188, "Aimbot", "aimbot", function() return aimbotOn end, function() aimbotOn = not aimbotOn sent = nil persistAll() refresh() end)
    addToggleRow(220, "Hedefe Kitlen", "lock", function() return lockTargetOn end, function() lockTargetOn = not lockTargetOn sent = nil persistAll() refresh() end)

    local function numberRow(y, text, getVal, setVal, stepGetter, fmt, holdInterval, extraStepBox)
        label(scroll, text, y)
        local minus = mk2(scroll, "-", UDim2.new(0, 34, 0, 30), UDim2.new(0, 10, 0, y + 20))
        local box = Instance.new("TextBox")
        box.Size, box.Position = UDim2.new(0, 104, 0, 30), UDim2.new(0, 48, 0, y + 20)
        box.BackgroundColor3, box.TextColor3 = Color3.fromRGB(45, 45, 52), Color3.new(1, 1, 1)
        box.Font, box.TextSize, box.ClearTextOnFocus, box.ZIndex, box.Parent = Enum.Font.GothamBold, 14, false, 42, scroll
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
        local plus = mk2(scroll, "+", UDim2.new(0, 34, 0, 30), UDim2.new(0, 156, 0, y + 20))
        local function show(force) if force or not box:IsFocused() then box.Text = fmt(getVal()) end end
        bindHold(minus, function() setVal(getVal() - stepGetter()) show(true) persistAll() end, holdInterval or 0.05)
        bindHold(plus, function() setVal(getVal() + stepGetter()) show(true) persistAll() end, holdInterval or 0.05)
        box.FocusLost:Connect(function()
            local n = tonumber(string.gsub(box.Text, ",", "."))
            if n then setVal(n) end
            show(true)
            persistAll()
        end)
        if extraStepBox then
            local sBox = Instance.new("TextBox")
            sBox.Size, sBox.Position = UDim2.new(0, 104, 0, 30), UDim2.new(0, 198, 0, y + 20)
            sBox.BackgroundColor3, sBox.TextColor3 = Color3.fromRGB(35, 65, 95), Color3.new(1, 1, 1)
            sBox.Font, sBox.TextSize, sBox.ClearTextOnFocus, sBox.ZIndex, sBox.Parent = Enum.Font.GothamBold, 13, false, 42, scroll
            Instance.new("UICorner", sBox).CornerRadius = UDim.new(0, 6)
            sBox.Text = tostring(extraStepBox.get())
            sBox.FocusLost:Connect(function()
                local n = tonumber(string.gsub(sBox.Text, ",", "."))
                if n and n >= 1 then extraStepBox.set(n) end
                sBox.Text = tostring(extraStepBox.get())
                persistAll()
            end)
        end
        show(true)
        return show
    end

    local showAimRange = numberRow(254, "Aimbot Mesafesi", function() return aimbotRange end, function(v) aimbotRange = math.clamp(v, 1, 50) end, function() return 1 end, function(v) return tostring(math.floor(v)) end, 0.1)
    local showForce = numberRow(312, "Fling (1-1000+ serbest) | Yaninda: Artis", function() return flingForce end, function(v) flingForce = math.max(1, v) end, function() return flingStep end, function(v) return tostring(math.floor(v)) end, 0.04, {
        get = function() return flingStep end,
        set = function(v) flingStep = math.max(1, v) end,
    })
    local showHeavy = numberRow(370, "HEAVY (yogunluk)", function() return flingHeavy end, function(v) flingHeavy = math.max(1, v) end, function() return 50 end, function(v) return tostring(math.floor(v)) end, 0.05)

    label(scroll, "— CARRY AYARLARI —", 432)
    local carryMethodBtn = mk2(scroll, "NORMAL", UDim2.new(0, 108, 0, 26), UDim2.new(1, -116, 0, 456), Color3.fromRGB(40, 110, 175))
    label(scroll, "Carry Yontemi", 460)
    addToggleRow(488, "Carry Yurume Modu", "carrywalk", function() return carryWalkMode end, function() carryWalkMode = not carryWalkMode sent = nil persistAll() refresh() end)
    local showCarrySpeed = numberRow(522, "Carry Hizi (Speed)", function() return carrySpeed end, function(v) carrySpeed = math.clamp(v, 4, 150) end, function() return 4 end, function(v) return tostring(math.floor(v)) end, 0.05)

    label(scroll, "— KARAKTER & SUNUCU —", 584)
    addToggleRow(608, "No Fall Damage", "nofall", function() return noFallOn end, function() setNoFall(not noFallOn) refresh() end)
    addToggleRow(640, "Hizli Sunucu (0.1s)", "fastjoin", function() return fastJoinOn end, function() fastJoinOn = not fastJoinOn persistAll() refresh() end)
    addToggleRow(672, "Dusuk Gecikme", "lowlat", function() return lowLatencyOn end, function() lowLatencyOn = not lowLatencyOn sent = nil persistAll() refresh() end)
    local showLead = numberRow(704, "Gecikme Onceden Gelme (ms)", function() return leadMs end, function(v) leadMs = math.clamp(v, 0, 600) end, function() return 20 end, function(v) return tostring(math.floor(v)) end, 0.05)
    local leadDefaultBtn = mk2(scroll, "Default (120ms)", UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0, 760), Color3.fromRGB(65, 65, 78))

    label(scroll, "— ATTACK MODE —", 796)
    addToggleRow(820, "Attack Mode", "attack", function() return attackModeOn end, function() attackModeOn = not attackModeOn if not attackModeOn then attackActive = false selectedTool = "" end sent = nil persistAll() refresh() rebuildInventory() end)

    local jumpBtn = mk2(scroll, "Jump", UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0, 860), Color3.fromRGB(0, 120, 170))
    local resetBtn = mk2(scroll, "Reset (Yan Hesap)", UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0, 904), Color3.fromRGB(185, 45, 45))

    registerFloat("fling", "Fling", 0, function() return flingOn end, function() flingOn = not flingOn sent = nil persistAll() refresh() end)
    registerFloat("aimbot", "Aimbot", 1, function() return aimbotOn end, function() aimbotOn = not aimbotOn sent = nil persistAll() refresh() end)
    registerFloat("lock", "Hedefe Kitlen", 2, function() return lockTargetOn end, function() lockTargetOn = not lockTargetOn sent = nil persistAll() refresh() end)
    registerFloat("carrywalk", "Carry Walk", 3, function() return carryWalkMode end, function() carryWalkMode = not carryWalkMode sent = nil persistAll() refresh() end)
    registerFloat("nofall", "No Fall", 4, function() return noFallOn end, function() setNoFall(not noFallOn) refresh() end)
    registerFloat("fastjoin", "Hizli 0.1s", 5, function() return fastJoinOn end, function() fastJoinOn = not fastJoinOn persistAll() refresh() end)
    registerFloat("lowlat", "Dusuk Gecikme", 6, function() return lowLatencyOn end, function() lowLatencyOn = not lowLatencyOn sent = nil persistAll() refresh() end)
    registerFloat("attack", "Attack Mode", 7, function() return attackModeOn end, function() attackModeOn = not attackModeOn sent = nil persistAll() refresh() end)

    local function findAltHumanoid()
        local altPlr = Players:FindFirstChild(ALT)
        local altChar = altPlr and altPlr.Character
        return (altChar and altChar:FindFirstChildOfClass("Humanoid"))
            or (workspace:FindFirstChild(ALT) and workspace:FindFirstChild(ALT):FindFirstChildOfClass("Humanoid"))
    end
    local lastCamPilotState, pilotExitFrames = false, 0
    local function updateCameraFocus()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local active = isPilotActive()
        local char = lp.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if active then
            pilotExitFrames = 0
            if not lastCamPilotState then
                lastCamPilotState = true
                if root then pilotAnchorCF = root.CFrame end
            end
            if root and pilotAnchorCF then
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
                root.CFrame = pilotAnchorCF
            end
            local altHum = findAltHumanoid()
            if altHum and cam.CameraSubject ~= altHum then
                cam.CameraType = Enum.CameraType.Custom
                cam.CameraSubject = altHum
            end
        else
            if lastCamPilotState then
                lastCamPilotState = false
                pilotAnchorCF = nil
                pilotExitFrames = 12
            end
            if pilotExitFrames > 0 then
                pilotExitFrames = pilotExitFrames - 1
                local myHum = char and char:FindFirstChildOfClass("Humanoid")
                if myHum then
                    cam.CameraType = Enum.CameraType.Custom
                    cam.CameraSubject = myHum
                end
            end
        end
    end

    local cameraConn = RS.RenderStepped:Connect(function()
        if not alive() then cameraConn:Disconnect() return end
        updateCameraFocus()
        if atkDock.Visible then
            local lx = lockGroup.AbsolutePosition.X
            local ly = lockGroup.AbsolutePosition.Y + lockGroup.AbsoluteSize.Y + 8
            atkDock.Position = UDim2.new(0, math.max(6, lx - 170), 0, ly)
        end
    end)

    local collapsed = false
    local panel = Instance.new("TextButton")
    panel.Position, panel.Size = getPos("panel", UDim2.new(0, 10, 0, 60)), UDim2.new(0, 355, 0, 178)
    panel.BackgroundColor3, panel.BackgroundTransparency = Color3.new(0, 0, 0), 0.35
    panel.TextColor3, panel.TextSize, panel.Font = Color3.new(1, 1, 1), 13, Enum.Font.Code
    panel.TextWrapped, panel.TextXAlignment, panel.TextYAlignment = true, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
    panel.AutoButtonColor, panel.Text, panel.ZIndex, panel.Parent = false, "", 10, gui
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 6)
    panel.Activated:Connect(function() collapsed = not collapsed end)

    local function age(t) return t == 0 and "-" or (math.floor(tick() - t) .. "sn once") end
    local function altIsR6() return S.altInfo ~= nil and S.altInfo.rig == "R6" end
    local function currentSpin() return SPIN_MODES[spinIdx] or "null_fall" end

    local function panelText()
        local altPing = (S.altInfo and tonumber(S.altInfo.ping)) or 0
        local pCnt = (S.altInfo and tonumber(S.altInfo.players)) or 0
        local pMax = (S.altInfo and tonumber(S.altInfo.maxPlayers)) or 0
        local fullTag = (pMax > 0 and pCnt >= pMax) and " [DOLU]" or ((pMax > 0) and " [BOSLUK]" or "")
        local l1 = "Gonderim: " .. (failed and "HATA" or (S.lastSend > 0 and ("OK " .. S.ping .. "/" .. altPing .. "ms +" .. leadMs .. "ms") or "bekliyor"))
        local l2 = "Sunucu bilgisi: " .. (S.joinOk == nil and "bekliyor" or (S.joinOk and ("OK, " .. age(S.lastJoin)) or "HATA")) .. (fastJoinOn and " [0.1s]" or "")
        local l3 = "Oyuncu: " .. (pMax > 0 and (pCnt .. "/" .. pMax .. fullTag) or "bekliyor")
        local altOn = S.altChange > 0 and tick() - S.altChange < 9
        local l4 = altOn and S.altInfo and ("Yan hesap: BAGLI (" .. tostring(S.altInfo.rig) .. ")") or "Yan hesap: YOK"
        local l5 = "Pilot: " .. (piloting and "ACIK" or "kapali") .. " | Carry: " .. (carryOn and (string.upper(carryMethod) .. " " .. string.format("%.2f%s", carryOffsetY, carryFreezeY and " [DONUK]" or "")) or "kapali")
        local l6 = "Spin: " .. currentSpin() .. " | AutoSave: " .. (autoSaveOn and "ACIK" or "KAPALI")
        return l1 .. "\n" .. l2 .. "\n" .. l3 .. "\n" .. l4 .. "\n" .. l5 .. "\n" .. l6
    end

    local function setRowVisual(key, state)
        local cb = eyeCallbacks[key]
        if cb then cb(state and "ACIK" or "KAPALI", state and ON_COLOR or OFF_COLOR) end
    end

    local function refreshSettings()
        settingsFrame.Visible = settingsOpen
        gearBtn.BackgroundColor3 = settingsOpen and Color3.fromRGB(60, 140, 255) or Color3.fromRGB(30, 100, 220)
        hideLocksBtn.Text = hideLocks and "GIZLI" or "GORUNUR"
        hideLocksBtn.BackgroundColor3 = hideLocks and ON_COLOR or OFF_COLOR
        autoSaveBtn.Text = autoSaveOn and "ACIK" or "KAPALI"
        autoSaveBtn.BackgroundColor3 = autoSaveOn and ON_COLOR or OFF_COLOR
        setRowVisual("fling", flingOn)
        setRowVisual("aimbot", aimbotOn)
        setRowVisual("lock", lockTargetOn)
        setRowVisual("carrywalk", carryWalkMode)
        setRowVisual("nofall", noFallOn)
        setRowVisual("fastjoin", fastJoinOn)
        setRowVisual("lowlat", lowLatencyOn)
        setRowVisual("attack", attackModeOn)
        flingModeBtn.Text = (flingMethod == "iy") and "IY FLING" or "OLD METHOD"
        spinModeBtn.Text = string.upper(currentSpin())
        carryMethodBtn.Text = (carryMethod == "sync") and "SYNC (SENK)" or "NORMAL"
        carryMethodBtn.BackgroundColor3 = (carryMethod == "sync") and Color3.fromRGB(0, 155, 130) or Color3.fromRGB(40, 110, 175)
        syncFloats()
        if not settingsOpen then return end
        showAimRange(false) showForce(false) showHeavy(false) showCarrySpeed(false) showLead(false)
    end

    local function refresh()
        standBtn.BackgroundColor3 = standOn and ON_COLOR or OFF_COLOR
        standBtn.Text = failed and "HATA" or "Stand"
        lockMain.Text = lockedMain and "🔒" or "🔓"
        lockMain.Visible = not hideLocks
        lockGroup.Text = lockedGroup and "🔒" or "🔓"
        for _, b in ipairs(grp) do b.Visible = standOn end
        if btns.kick then btns.kick.Visible = standOn and not altIsR6() end
        if btns.pilot then btns.pilot.Visible = standOn end
        if btns.carry then btns.carry.Visible = standOn end
        carryCtrlGroup.Visible = standOn and carryOn
        carryFreezeBtn.BackgroundColor3 = carryFreezeY and Color3.fromRGB(0, 185, 255) or Color3.fromRGB(30, 115, 195)
        lockGroup.Visible = standOn and not hideLocks
        atkDock.Visible = standOn and attackModeOn
        attackBtn.BackgroundColor3 = attackActive and ON_COLOR or OFF_COLOR
        invHeader.Text = invCollapsed and "Envanter [+]" or "Envanter [-]"
        invScroll.Visible = not invCollapsed
        invBox.Size = invCollapsed and UDim2.new(1, 0, 0, 36) or UDim2.new(1, 0, 0, 194)
        for k, b in pairs(btns) do
            if k == "emote" then b.BackgroundColor3 = mimicOn and ON_COLOR or OFF_COLOR
            elseif k == "pilot" then b.BackgroundColor3 = piloting and ON_COLOR or OFF_COLOR
            elseif k == "carry" then b.BackgroundColor3 = carryOn and ON_COLOR or OFF_COLOR
            elseif k ~= "punch" then b.BackgroundColor3 = (mode == k) and ON_COLOR or OFF_COLOR end
        end
        updateCameraFocus()
        panel.Size = collapsed and UDim2.new(0, 28, 0, 28) or UDim2.new(0, 355, 0, 178)
        panel.Text = collapsed and "i" or panelText()
        panel.TextXAlignment = collapsed and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
        refreshSettings()
    end

    local function setMode(m) mode = (mode == m) and "none" or m refresh() end
    local function isGroupLocked() return lockedGroup end

    makeDraggable(standBtn, g1, "g1", function() return lockedMain end, function()
        standOn = not standOn
        if not standOn then mode, piloting, carryOn, carryFreezeY, mimicOn, emoteSig, emoteMsg, attackActive = "none", false, false, false, false, "", "kapali", false end
        refresh()
    end)
    bindTap(lockMain, function() lockedMain = not lockedMain refresh() end)
    bindTap(gearBtn, function() settingsOpen = not settingsOpen refresh() end)
    makeDraggable(sTitle, settingsFrame, "settings", function() return false end, function() end)
    bindTap(hideLocksBtn, function() hideLocks = not hideLocks persistAll() refresh() end)
    bindTap(autoSaveBtn, function() autoSaveOn = not autoSaveOn if autoSaveOn then persistAll() end refresh() end)
    bindTap(flingModeBtn, function() flingMethod = (flingMethod == "iy") and "old" or "iy" sent = nil persistAll() refresh() end)
    bindTap(spinModeBtn, function() spinIdx = (spinIdx % #SPIN_MODES) + 1 sent = nil persistAll() refresh() end)
    bindTap(carryMethodBtn, function() carryMethod = (carryMethod == "normal") and "sync" or "normal" sent = nil persistAll() refresh() end)
    bindTap(leadDefaultBtn, function() leadMs = 120 sent = nil persistAll() refreshSettings() end)
    bindTap(attackBtn, function() attackActive = not attackActive sent = nil refresh() end)
    bindTap(invHeader, function() invCollapsed = not invCollapsed refresh() end)
    bindTap(jumpBtn, function() jumpId = tostring(math.floor(tick() * 1000)) end)
    bindTap(resetBtn, function() resetPulse = resetPulse + 1 sent = nil resetBtn.Text = "Reset Gonderildi" task.delay(0.8, function() if resetBtn then resetBtn.Text = "Reset (Yan Hesap)" end end) end)

    bindHold(carryUpBtn, function() carryFreezeY = false carryOffsetY = math.min(14, carryOffsetY + 0.25) sent = nil persistAll() refresh() end, 0.04)
    bindHold(carryDownBtn, function() carryFreezeY = false carryOffsetY = math.max(-14, carryOffsetY - 0.25) sent = nil persistAll() refresh() end, 0.04)
    bindTap(carryFreezeBtn, function() carryFreezeY = not carryFreezeY sent = nil refresh() end)
    makeDraggable(carryFreezeBtn, carryCtrlGroup, "carrygrp", isGroupLocked, function() carryFreezeY = not carryFreezeY sent = nil refresh() end)

    makeDraggable(btns.barrage, btns.barrage, "barrage", isGroupLocked, function() setMode("barrage") end)
    makeDraggable(btns.kick, btns.kick, "kick", isGroupLocked, function() setMode("kick") end)
    makeDraggable(btns.block, btns.block, "block", isGroupLocked, function() setMode("block") end)
    makeDraggable(btns.punch, btns.punch, "punch", isGroupLocked, function() punchId = tostring(math.floor(tick() * 1000)) punchWindowUntil = tick() + 1.1 sent = nil btns.punch.BackgroundColor3 = ON_COLOR task.delay(0.3, refresh) end)
    makeDraggable(btns.emote, btns.emote, "emote", isGroupLocked, function() toggleMimic() refresh() end)
    makeDraggable(btns.pilot, btns.pilot, "pilot", isGroupLocked, function()
        if not standOn then return end
        piloting = not piloting
        if piloting then carryOn = false carryFreezeY = false end
        pilotAnchorCF = nil sent = nil refresh()
    end)
    makeDraggable(btns.carry, btns.carry, "carry", isGroupLocked, function()
        if not standOn then return end
        carryOn = not carryOn
        if carryOn then
            piloting = false
            carryFreezeY = false
            carryOffsetY = (carryMethod == "sync") and -1.8 or -2.6
        end
        sent = nil refresh()
    end)
    makeDraggable(lockGroup, lockGroup, "lockgrp", isGroupLocked, function() lockedGroup = not lockedGroup refresh() end)

    task.spawn(function() while alive() do task.wait(0.5) refresh() end end)
    refresh() rebuildInventory()

    local lastJoinSend = 0
    task.spawn(function()
        while alive() do
            local interval = fastJoinOn and 0.1 or 10
            if tick() - lastJoinSend >= interval then
                lastJoinSend = tick()
                local ok, r = pcall(req, {
                    Url = JOIN_ENDPOINT, Method = "PUT",
                    Headers = {["Content-Type"] = "application/json"},
                    Body = HS:JSONEncode({p = game.PlaceId, j = game.JobId, fj = fastJoinOn, ll = lowLatencyOn, lead = leadMs, ping = S.ping, t = os.clock(), v = SCRIPT_VER}),
                })
                S.joinOk = (ok and r and r.StatusCode == 200)
                if S.joinOk then S.lastJoin = tick() end
            end
            task.wait(0.05)
        end
    end)

    task.spawn(function()
        while alive() do
            local ok, r = pcall(req, {Url = STATUS_ENDPOINT, Method = "GET"})
            if ok and r and r.StatusCode == 200 and r.Body and r.Body ~= "null" then
                local ok2, d = pcall(HS.JSONDecode, HS, r.Body)
                if ok2 and type(d) == "table" then
                    if S.altN == nil then S.altN = d.n elseif d.n ~= S.altN then S.altN = d.n S.altChange = tick() end
                    local toolsChanged = (not S.altInfo) or (HS:JSONEncode(S.altInfo.tools or {}) ~= HS:JSONEncode(d.tools or {}))
                    S.altInfo = d
                    if toolsChanged then rebuildInventory() end
                end
            end
            task.wait(lowLatencyOn and 1.2 or 3)
        end
    end)
end

local function runAlt()
    local ENV = (getgenv and getgenv()) or _G
    ENV.StandAltGen = (ENV.StandAltGen or 0) + 1
    local GEN = ENV.StandAltGen
    local function alive() return ENV.StandAltGen == GEN end

    local TS = game:GetService("TeleportService")
    local AUTO_JOIN, TRY_INFINITE_DENSITY = true, true

    local IDS = {
        R15 = {barrage = 79580534974296, kick = 107652660092239, idle = 98353973763565, punch = 129850328316768, block = 118877657964595},
        R6 = {barrage = 126753849, idle = 126753849, punch = 204062532, block = 33169583},
    }
    local SPEEDS = { R15 = {kick = 2, barrage = 2}, R6 = {barrage = 10} }
    local FREEZE_AFTER = { R6 = {idle = 0.2, block = 0.2}, R15 = {block = 0.2} }
    local IDLE_OFFSET, FRONT_OFFSET, PUNCH_OFFSET = CFrame.new(2.5, 1.5, 3), CFrame.new(0, 1.5, -4), CFrame.new(0, 1.5, -5.5)
    local SKY_HOLD_CFRAME = CFrame.new(31337, 30000, 31337)

    local on, mode, punching = false, "none", false
    local punchWindowUntil = 0
    local lastPunch, lastN, lastC, lastReset = nil, -1, nil, nil
    local emoteNote = ""
    local flingOn, flingForce, flingHeavy, aimbotOn, aimbotRange, lockTargetOn, punchActiveCmd = false, 500, 100, false, 5, false, false
    local lockedTargetName = nil
    local flingMethod, spinMode = "iy", "null_fall"
    local piloting, carryOn = false, false
    local carryMethod, carryOffsetY, carrySpeed, carryWalkMode, carryFreezeY = "normal", -2.6, 24, true, false
    local lowLatencyOn, leadMs = true, 120
    local altPing = 0
    local frozenCarryCF = nil
    local ownerVel = {vx = 0, vy = 0, vz = 0, ping = 0, effPing = 0, leadMs = 120}
    local pilotCtrl, pilotQueue, lastPilotJumpPulse = nil, {}, nil
    local equippedName, attackActive, lastAtkPulse = "", false, nil

    local function myRig()
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if not hum then return nil end
        return (hum.RigType == Enum.HumanoidRigType.R6) and "R6" or "R15"
    end

    local resolved, resolvedAll = {R15 = {}, R6 = {}}, false
    task.spawn(function()
        for rig, set in pairs(IDS) do
            for name, id in pairs(set) do
                local animId = "rbxassetid://" .. id
                pcall(function()
                    local objs = game:GetObjects(animId)
                    local o = objs and objs[1]
                    if o then
                        if o:IsA("Animation") then animId = o.AnimationId
                        else local a = o:FindFirstChildWhichIsA("Animation", true) if a then animId = a.AnimationId end end
                    end
                end)
                resolved[rig][name] = animId
            end
        end
        resolvedAll = true
    end)

    local mimicEnabled, lastMimicData, mimicTracks = false, nil, {}
    local function stopEmote()
        for _, tr in pairs(mimicTracks) do pcall(function() tr:Stop(0.1) end) task.delay(0.3, function() pcall(function() tr:Destroy() end) end) end
        mimicTracks = {}
    end
    local function applyMimicFrame(e)
        local char = lp.Character local hum = char and char:FindFirstChildOfClass("Humanoid") local animator = hum and hum:FindFirstChildOfClass("Animator")
        if not animator or type(e) ~= "table" then return end
        if type(e.ids) == "table" then
            local activeMap = {}
            for i, id in ipairs(e.ids) do
                activeMap[id] = true
                local tr = mimicTracks[id]
                if not tr then local a = Instance.new("Animation") a.AnimationId = id local ok, loaded = pcall(function() return animator:LoadAnimation(a) end) if ok and loaded then loaded.Priority = Enum.AnimationPriority.Action4 tr = loaded mimicTracks[id] = tr end end
                if tr then tr.Looped = (type(e.lp) == "table" and e.lp[i]) and true or false local spd = (type(e.sp) == "table" and tonumber(e.sp[i])) or 1 if not tr.IsPlaying then pcall(function() tr:Play(0.08, 1, spd) end) else pcall(function() tr:AdjustSpeed(spd) end) end end
            end
            for id, tr in pairs(mimicTracks) do if not activeMap[id] then pcall(function() tr:Stop(0.1) tr:Destroy() end) mimicTracks[id] = nil end end
        end
        if e.jp then pcall(function() hum.Jump = true end) end
    end

    local tracks, trackChar, trackRig, loadingTracks = {}, nil, nil, false
    local function loadTracks(forceRig)
        if loadingTracks then return end
        local char = lp.Character local hum = char and char:FindFirstChildOfClass("Humanoid") if not hum then return end
        local rig = forceRig or ((hum.RigType == Enum.HumanoidRigType.R6) and "R6" or "R15")
        local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
        loadingTracks = true
        for _, t in pairs(tracks) do pcall(function() t:Stop(0) end) end
        tracks = {} stopEmote()
        for name, aid in pairs(resolved[rig] or {}) do
            local a = Instance.new("Animation") a.AnimationId = aid
            local ok, tr = pcall(function() return animator:LoadAnimation(a) end)
            if ok and tr then tr.Priority = Enum.AnimationPriority.Action4 tr.Looped = (name ~= "punch") tracks[name] = tr end
        end
        trackChar, trackRig, loadingTracks = char, rig, false
    end

    local function speedOf(name) local t = SPEEDS[trackRig or "R15"] return (t and t[name]) or 1 end
    local freezeToken = {}
    local function playTrack(name, tr)
        local rig = trackRig or "R15"
        tr:Play(0.1, 1, speedOf(name))
        local after = FREEZE_AFTER[rig] and FREEZE_AFTER[rig][name]
        if after then
            freezeToken[name] = (freezeToken[name] or 0) + 1
            local tok = freezeToken[name]
            task.delay(after, function()
                if freezeToken[name] == tok and tr.IsPlaying then
                    local pos = tr.TimePosition
                    pcall(function() tr:AdjustSpeed(0) tr.TimePosition = pos end)
                end
            end)
        end
    end

    local function desired()
        if not on then return nil end
        if mode == "barrage" then return "barrage" end
        if mode == "kick" and tracks.kick then return "kick" end
        if mode == "block" then return "block" end
        if mimicEnabled then return nil end
        return "idle"
    end

    local function syncAnims()
        if resolvedAll and lp.Character then
            local rig = myRig()
            if rig and (lp.Character ~= trackChar or trackRig ~= rig or not next(tracks)) then pcall(loadTracks, rig) end
        end
        if mimicEnabled and on and mode == "none" and not punching and lastMimicData then applyMimicFrame(lastMimicData)
        elseif not mimicEnabled and next(mimicTracks) then stopEmote() end
        if punching then return end
        local want = desired()
        for name, tr in pairs(tracks) do
            if name == want then if not tr.IsPlaying then playTrack(name, tr) end
            elseif tr.IsPlaying then tr:Stop(0.1) end
        end
    end
    task.spawn(function() while alive() do task.wait(0.08) syncAnims() end for _, t in pairs(tracks) do pcall(function() t:Stop(0) end) end stopEmote() end)

    local function doPunch()
        if punching or not on then return end
        punching = true punchWindowUntil = tick() + 1.1 stopEmote()
        for name, t in pairs(tracks) do if name ~= "punch" and t.IsPlaying then t:Stop(0.05) end end
        local tr = tracks.punch
        if tr then tr:Play(0.05, 1, speedOf("punch")) local t0 = tick() task.wait(0.3) repeat task.wait(0.03) until not tr.IsPlaying or not on or tick() - t0 > 4 pcall(function() tr:Stop(0.1) end)
        else task.wait(0.6) end
        punching = false
    end

    local function collectTools()
        local names, seen = {}, {}
        local bp = lp:FindFirstChild("Backpack")
        if bp then for _, it in ipairs(bp:GetChildren()) do if it:IsA("Tool") and not seen[it.Name] then seen[it.Name] = true names[#names + 1] = it.Name end end end
        if lp.Character then for _, it in ipairs(lp.Character:GetChildren()) do if it:IsA("Tool") and not seen[it.Name] then seen[it.Name] = true names[#names + 1] = it.Name end end end
        return names
    end
    local function equipToolByName(name)
        local char = lp.Character local hum = char and char:FindFirstChildOfClass("Humanoid") local bp = lp:FindFirstChild("Backpack")
        if not char or not hum then return end
        if not name or name == "" then pcall(function() hum:UnequipTools() end) return end
        if char:FindFirstChild(name) then return end
        local tool = bp and bp:FindFirstChild(name)
        if tool and tool:IsA("Tool") then pcall(function() hum:EquipTool(tool) end) end
    end
    local function triggerToolAttack() local tool = lp.Character and lp.Character:FindFirstChildOfClass("Tool") if tool then pcall(function() tool:Activate() end) end end
    local function resetCharacter() local c = lp.Character local hum = c and c:FindFirstChildOfClass("Humanoid") if hum then pcall(function() hum.Health = 0 hum:ChangeState(Enum.HumanoidStateType.Dead) end) end if c then pcall(function() c:BreakJoints() end) end end

    local function isFlingWindowActive()
        if not (on and flingOn and not piloting and not carryOn) or mimicEnabled then return false end
        if mode == "barrage" or mode == "kick" or punching or punchActiveCmd or tick() < punchWindowUntil then return true end
        return false
    end

    local function findAimbotTarget(originPos, maxRange)
        if lockTargetOn and lockedTargetName then
            local lpTarget = Players:FindFirstChild(lockedTargetName)
            local c = lpTarget and lpTarget.Character
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            local hrp = c and c:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and hrp then return hrp end
            lockedTargetName = nil
        end
        local bestRoot, bestPlr, bestDist = nil, nil, maxRange
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp and plr.Name ~= OWNER then
                local c = plr.Character local hum = c and c:FindFirstChildOfClass("Humanoid") local hrp = c and c:FindFirstChild("HumanoidRootPart")
                if hum and hum.Health > 0 and hrp then
                    local d = (hrp.Position - originPos).Magnitude
                    if d < bestDist then bestDist = d bestRoot = hrp bestPlr = plr end
                end
            end
        end
        if lockTargetOn and bestPlr then lockedTargetName = bestPlr.Name end
        return bestRoot
    end

    local function flingNearbyPlayersAndParts(originPos)
        local char = lp.Character
        local impulseMag = math.max(1, flingForce * 0.15)
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp and plr.Name ~= OWNER and plr.Character then
                local thrp = plr.Character:FindFirstChild("HumanoidRootPart")
                if thrp and (thrp.Position - originPos).Magnitude <= math.max(12, aimbotRange * 3) then
                    local dir = (thrp.Position - originPos)
                    dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(1, 0.3, 0)
                    pcall(function()
                        thrp:ApplyImpulse(dir * impulseMag + Vector3.new(0, impulseMag * 0.4, 0))
                        thrp.AssemblyLinearVelocity = dir * math.min(250, impulseMag * 0.2)
                    end)
                end
            end
        end
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("BasePart") and not obj.Anchored and not obj:IsDescendantOf(char) then
                if not obj.Parent or not obj.Parent:FindFirstChildOfClass("Humanoid") then
                    local dist = (obj.Position - originPos).Magnitude
                    if dist <= math.max(24, aimbotRange * 5) then
                        local dir = (obj.Position - originPos)
                        dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.new(1, 0.5, 0)
                        pcall(function()
                            obj.AssemblyLinearVelocity = dir * impulseMag + Vector3.new(0, impulseMag * 0.5, 0)
                            obj.AssemblyAngularVelocity = Vector3.new(0, impulseMag, 0)
                        end)
                    end
                end
            end
        end
    end

    local origProps, thrust, gyro, angVel, noclipConn, flingEngaged = {}, nil, nil, nil, nil, false
    local savedAutoRotate, spinPhase = nil, 0
    local function getRoot() local c = lp.Character return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso")) end
    local function applyDensity()
        local c = lp.Character if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then
                if origProps[p] == nil then origProps[p] = p.CustomPhysicalProperties or false end
                local done = false
                if TRY_INFINITE_DENSITY then done = pcall(function() p.CustomPhysicalProperties = PhysicalProperties.new(math.huge, 0.3, 0.5) end) end
                if not done then pcall(function() p.CustomPhysicalProperties = PhysicalProperties.new(flingHeavy, 0.3, 0.5) end) end
            end
        end
    end
    local function restoreDensity() for p, props in pairs(origProps) do if p.Parent then pcall(function() p.CustomPhysicalProperties = props or nil end) end end origProps = {} end
    local function removeThrust()
        if thrust then thrust:Destroy() thrust = nil end
        if gyro then gyro:Destroy() gyro = nil end
        if angVel then angVel:Destroy() angVel = nil end
        local r = getRoot()
        if r then
            for _, c in ipairs(r:GetChildren()) do
                if (c:IsA("BodyThrust") and c.Name == "NDSIYFling")
                    or (c:IsA("BodyGyro") and c.Name == "NDSShiftLockGyro")
                    or (c:IsA("BodyAngularVelocity") and c.Name == "NDSMaxSpin") then
                    c:Destroy()
                end
            end
        end
    end
    local function addThrust()
        local r = getRoot() if not r then return end
        removeThrust()
        local pwr = math.max(1, flingForce)
        thrust = Instance.new("BodyThrust")
        thrust.Name, thrust.Force, thrust.Location, thrust.Parent = "NDSIYFling", Vector3.new(pwr, pwr * 0.5, pwr), r.Position, r
        angVel = Instance.new("BodyAngularVelocity")
        angVel.Name, angVel.MaxTorque, angVel.AngularVelocity, angVel.Parent = "NDSMaxSpin", Vector3.new(math.huge, math.huge, math.huge), Vector3.new(0, math.max(25, pwr * 0.05), 0), r
        gyro = Instance.new("BodyGyro")
        gyro.Name, gyro.MaxTorque, gyro.P, gyro.D, gyro.CFrame, gyro.Parent = "NDSShiftLockGyro", Vector3.new(0, 1e9, 0), 1e6, 1e4, r.CFrame, r
    end
    local function startFling()
        if flingEngaged then return end flingEngaged = true
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            if savedAutoRotate == nil then savedAutoRotate = hum.AutoRotate end
            hum.AutoRotate = false
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false) end)
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
        end
        if flingMethod == "iy" then applyDensity() addThrust() end
        if not noclipConn then
            noclipConn = RS.Stepped:Connect(function()
                local c = lp.Character if not c then return end
                for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end end
            end)
        end
    end
    local function stopFling()
        if not flingEngaged then return end flingEngaged = false
        removeThrust()
        if noclipConn then noclipConn:Disconnect() noclipConn = nil end
        restoreDensity()
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        if hum then
            if savedAutoRotate ~= nil then hum.AutoRotate = savedAutoRotate end
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true) end)
            pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end)
        end
        savedAutoRotate = nil
        local r = getRoot() if r then r.AssemblyLinearVelocity = Vector3.zero r.AssemblyAngularVelocity = Vector3.zero end
    end

    local function applyPilotFreedom(hum, m)
        if not (on and piloting and hum and m) then return false end
        m.Anchored = false
        hum.PlatformStand = false
        hum.Sit = false
        hum.AutoRotate = false
        local frame = (type(pilotQueue) == "table" and pilotQueue[#pilotQueue]) or pilotCtrl
        if type(frame) == "table" and frame.on then
            local moveVec = Vector3.new(tonumber(frame.mx) or 0, 0, tonumber(frame.mz) or 0)
            if moveVec.Magnitude > 1 then moveVec = moveVec.Unit end
            local spd = math.max(24, carrySpeed)
            pcall(function()
                hum.WalkSpeed = spd
                hum:Move(moveVec, false)
                local curVel = m.AssemblyLinearVelocity
                local tx, tz = moveVec.X * spd, moveVec.Z * spd
                m.AssemblyLinearVelocity = Vector3.new(
                    curVel.X + (tx - curVel.X) * 0.45,
                    curVel.Y,
                    curVel.Z + (tz - curVel.Z) * 0.45
                )
                local lx, lz = tonumber(frame.lx) or 0, tonumber(frame.lz) or -1
                local look = Vector3.new(lx, 0, lz)
                if look.Magnitude > 0.05 then
                    look = look.Unit
                    local curLook = Vector3.new(m.CFrame.LookVector.X, 0, m.CFrame.LookVector.Z)
                    local blend = curLook.Magnitude > 0.05 and curLook.Unit:Lerp(look, 0.25) or look
                    if blend.Magnitude > 0.01 then
                        m.CFrame = CFrame.lookAt(m.CFrame.Position, m.CFrame.Position + blend.Unit)
                    end
                end
                local jp = tonumber(frame.jp) or 0
                if lastPilotJumpPulse == nil then lastPilotJumpPulse = jp
                elseif jp ~= lastPilotJumpPulse then
                    lastPilotJumpPulse = jp
                    hum.Jump = true
                    m.AssemblyLinearVelocity = Vector3.new(tx, 52, tz)
                end
            end)
        else
            pcall(function() hum:Move(Vector3.zero, false) end)
        end
        return true
    end

    local spinTick = 0
    local function computeSpinCF(basePos, ownerLook, dt)
        spinTick = spinTick + 1
        local fwdCF = CFrame.lookAt(basePos, basePos + ownerLook)
        if spinMode == "null_fall" then
            spinPhase = (spinPhase + (dt or 0.016) * 8) % (math.pi * 2)
            return CFrame.new(basePos) * CFrame.Angles(0, spinPhase * 0.4, 0)
        elseif spinMode == "low_vel" then
            spinPhase = (spinPhase + (dt or 0.016) * 10) % (math.pi * 2)
            return CFrame.new(basePos) * CFrame.Angles(0, spinPhase * 0.8, 0)
        elseif spinMode == "face_owner_lock" then
            return fwdCF
        elseif spinMode == "yaw_zero_clamp" then
            return CFrame.new(basePos, basePos + Vector3.new(ownerLook.X, 0, ownerLook.Z))
        elseif spinMode == "hip_align_front" then
            return CFrame.fromMatrix(basePos, ownerLook:Cross(Vector3.yAxis).Unit, Vector3.yAxis, -ownerLook)
        elseif spinMode == "vel_brake_face" then
            return fwdCF:Lerp(CFrame.new(basePos), 0.15)
        elseif spinMode == "cframe_snap_fwd" then
            return (spinTick % 4 == 0) and fwdCF * CFrame.Angles(0, 0.01, 0) or fwdCF
        elseif spinMode == "gyro_brake_zero" then
            return CFrame.new(basePos) * CFrame.Angles(0, 0, 0)
        elseif spinMode == "axis_pin_front" then
            return CFrame.lookAt(basePos, basePos + ownerLook * 10)
        elseif spinMode == "tick_reset_yaw" then
            return (spinTick % 2 == 0) and fwdCF or CFrame.new(basePos)
        end
        return fwdCF
    end

    local noCollideFolder = Instance.new("Folder") noCollideFolder.Name, noCollideFolder.Parent = "StandOwnerNoCollide", workspace
    local linkedPairs, lastOwnerChar, lastSelfChar = {}, nil, nil
    local function clearOwnerLinks() linkedPairs = {} for _, o in ipairs(noCollideFolder:GetChildren()) do pcall(function() o:Destroy() end) end end
    local function ensureNoCollisionBetween(charA, charB)
        if not charA or not charB then return end
        if charA ~= lastSelfChar or charB ~= lastOwnerChar then lastSelfChar, lastOwnerChar = charA, charB clearOwnerLinks() end
        local partsA, partsB = {}, {}
        for _, p in ipairs(charA:GetDescendants()) do if p:IsA("BasePart") then partsA[#partsA + 1] = p end end
        for _, p in ipairs(charB:GetDescendants()) do if p:IsA("BasePart") then partsB[#partsB + 1] = p end end
        for _, a in ipairs(partsA) do for _, b in ipairs(partsB) do
            local key = tostring(a:GetDebugId()) .. "_" .. tostring(b:GetDebugId())
            if not linkedPairs[key] then linkedPairs[key] = true local ok, c = pcall(function() local ncc = Instance.new("NoCollisionConstraint") ncc.Part0, ncc.Part1, ncc.Parent = a, b, noCollideFolder return ncc end) if not ok or not c then linkedPairs[key] = nil end end
        end end
    end

    local hb = RS.Heartbeat:Connect(function(dt)
        if not alive() then hb:Disconnect() stopFling() clearOwnerLinks() return end
        local mc = lp.Character local m = mc and mc:FindFirstChild("HumanoidRootPart") local hum = mc and mc:FindFirstChildOfClass("Humanoid")
        if not m then return end
        local owner = Players:FindFirstChild(OWNER)
        if owner and owner.Character then ensureNoCollisionBetween(mc, owner.Character) end

        if piloting then
            stopFling()
            applyPilotFreedom(hum, m)
            return
        end

        if isFlingWindowActive() then
            startFling()
            flingNearbyPlayersAndParts(m.Position)
            if flingMethod == "iy" then
                if not thrust then addThrust() end
                local pwr = math.max(1, flingForce)
                if thrust and thrust.Parent then thrust.Force = Vector3.new(pwr, pwr * 0.5, pwr) thrust.Location = m.Position end
                if angVel and angVel.Parent then angVel.AngularVelocity = Vector3.new(0, math.max(25, pwr * 0.05), 0) end
            else
                removeThrust()
                m.AssemblyAngularVelocity = Vector3.new(0, math.max(25, flingForce * 0.1), 0)
            end
        else stopFling() end

        local o = owner and owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
        if not on or not o then
            m.Anchored = false
            if hum then hum.PlatformStand = true end
            m.CFrame = SKY_HOLD_CFRAME m.AssemblyLinearVelocity = Vector3.zero m.AssemblyAngularVelocity = Vector3.zero
            return
        end
        if hum and hum.PlatformStand then hum.PlatformStand = false end

        if carryOn then
            local flatLook = Vector3.new(o.CFrame.LookVector.X, 0, o.CFrame.LookVector.Z)
            flatLook = flatLook.Magnitude < 0.01 and Vector3.new(0, 0, -1) or flatLook.Unit
            local oVel = Vector3.new(tonumber(ownerVel.vx) or 0, tonumber(ownerVel.vy) or 0, tonumber(ownerVel.vz) or 0)
            local leadSec = lowLatencyOn and math.clamp((tonumber(ownerVel.leadMs) or leadMs) / 1000, 0, 0.5) or 0
            local carryCF
            if carryMethod == "sync" then
                local syncPos = o.Position + oVel * leadSec + Vector3.new(0, carryOffsetY, 0)
                carryCF = CFrame.lookAt(syncPos, syncPos + flatLook) * CFrame.Angles(math.rad(90), 0, 0)
            else
                local basePos = o.Position + (carryWalkMode and (oVel * (leadSec * 0.5) + flatLook * 1.5) or Vector3.zero)
                local carryPos = Vector3.new(basePos.X, basePos.Y + carryOffsetY, basePos.Z)
                carryCF = CFrame.lookAt(carryPos, carryPos + flatLook) * CFrame.Angles(math.rad(90), 0, 0)
            end
            if carryFreezeY then
                if not frozenCarryCF then frozenCarryCF = carryCF end
                m.Anchored = true
                m.AssemblyLinearVelocity = Vector3.zero
                m.AssemblyAngularVelocity = Vector3.zero
                m.CFrame = frozenCarryCF
            else
                frozenCarryCF = nil
                m.Anchored = false
                m.AssemblyLinearVelocity = (carryMethod == "sync") and oVel or Vector3.zero
                m.AssemblyAngularVelocity = Vector3.zero
                m.CFrame = (carryMethod == "sync") and carryCF or m.CFrame:Lerp(carryCF, 0.85)
            end
            return
        else
            frozenCarryCF = nil
            m.Anchored = false
        end

        local off = punching and PUNCH_OFFSET or ((mode ~= "none") and FRONT_OFFSET or IDLE_OFFSET)
        local targetCF = o.CFrame * off
        if flingEngaged then
            local targetRoot = aimbotOn and findAimbotTarget(o.Position, aimbotRange) or nil
            local basePos = targetRoot and (targetRoot.Position - targetRoot.CFrame.LookVector * 1.4) or targetCF.Position
            local ownerLook = Vector3.new(o.CFrame.LookVector.X, 0, o.CFrame.LookVector.Z)
            ownerLook = ownerLook.Magnitude < 0.01 and Vector3.new(0, 0, -1) or ownerLook.Unit
            local look = computeSpinCF(basePos, ownerLook, dt)
            if gyro and gyro.Parent then gyro.CFrame = look end
            m.CFrame = look
            if spinMode == "null_fall" or spinMode == "low_vel" or spinMode == "vel_brake_face" or spinMode == "gyro_brake_zero" then
                m.AssemblyLinearVelocity = Vector3.zero
                m.AssemblyAngularVelocity = Vector3.zero
            end
        else
            m.CFrame = targetCF m.AssemblyLinearVelocity = Vector3.zero m.AssemblyAngularVelocity = Vector3.zero
        end
    end)

    local function applyState(c)
        local a, b, p = c:match("^(%d)|(%a+)|(%d+)$")
        if not a then return end
        if b == "kick" and myRig() == "R6" then b = "none" end
        on, mode = (a == "1"), b
        if not on then
            mimicEnabled, lastMimicData, piloting, carryOn, carryFreezeY, frozenCarryCF, pilotCtrl, pilotQueue, attackActive, equippedName, lockedTargetName = false, nil, false, false, false, nil, nil, {}, false, "", nil
            stopEmote() equipToolByName("")
        end
        if lastPunch == nil then lastPunch = p elseif p ~= lastPunch then lastPunch = p if p ~= "0" then task.spawn(doPunch) end end
        syncAnims()
    end
    local function applyEmote(e)
        if type(e) == "table" then mimicEnabled, lastMimicData = true, e if on and mode == "none" and not punching then applyMimicFrame(e) end
        else mimicEnabled, lastMimicData, emoteNote = false, nil, "" stopEmote() end
    end
    local function applyFling(f)
        if type(f) == "table" then
            flingOn = f.on and true or false
            flingForce = tonumber(f.pw) or flingForce
            flingHeavy = tonumber(f.hv) or flingHeavy
            aimbotOn = f.ab and true or false
            aimbotRange = tonumber(f.ar) or aimbotRange
            local newLock = f.lt and true or false
            if lockTargetOn and not newLock then lockedTargetName = nil end
            lockTargetOn = newLock
            punchActiveCmd = f.pa and true or false
            if f.fm == "old" or f.fm == "iy" then flingMethod = f.fm end
            if type(f.sp) == "string" then spinMode = f.sp end
        end
    end
    local function applyPilot(pl, cr, cm, cy, cs, cw, cf, pv, pc, q)
        piloting = (pl == true) and on
        carryOn = (cr == true) and on and not piloting
        if cm == "sync" or cm == "normal" then carryMethod = cm end
        if tonumber(cy) then carryOffsetY = tonumber(cy) end
        if tonumber(cs) then carrySpeed = tonumber(cs) end
        if type(cw) == "boolean" then carryWalkMode = cw end
        carryFreezeY = (cf == true) and carryOn
        if type(pv) == "table" then
            ownerVel = pv
            if type(pv.ll) == "boolean" then lowLatencyOn = pv.ll end
            if tonumber(pv.leadMs) then leadMs = tonumber(pv.leadMs) end
        end
        if piloting then
            if type(pc) == "table" and pc.on then pilotCtrl = pc pilotQueue = {pc}
            elseif type(q) == "table" and #q > 0 then pilotQueue = {q[#q]} end
        else
            pilotCtrl, pilotQueue, lastPilotJumpPulse = nil, {}, nil
            local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
            if hum then pcall(function() hum.AutoRotate = true hum:Move(Vector3.zero, false) end) end
        end
    end
    local function applyAttack(eq, ak, ap)
        equippedName = (type(eq) == "string") and eq or "" attackActive = (ak == true) and on
        if on then equipToolByName(equippedName) end
        local pNum = tonumber(ap) if attackActive and pNum and pNum ~= lastAtkPulse then lastAtkPulse = pNum triggerToolAttack() end
    end
    local lastJump = nil
    local function applyJump(j) j = j or "0" if lastJump == nil then lastJump = j return end if j ~= lastJump then lastJump = j local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") if hum then pcall(function() hum.Jump = true end) end end end
    local function applyReset(rst) local num = tonumber(rst) if num == nil then return end if lastReset == nil then lastReset = num return end if num ~= lastReset then lastReset = num resetCharacter() end end
    local function handle(d) applyState(d.c) applyEmote(d.e) applyFling(d.f) applyPilot(d.pl, d.cr, d.cm, d.cy, d.cs, d.cw, d.cf, d.pv, d.pc, d.q) applyAttack(d.eq, d.ak, d.ap) applyJump(d.j) applyReset(d.rst) end
    local function poll()
        local t0 = tick()
        local ok, r = pcall(req, {Url = ENDPOINT, Method = "GET"})
        if not ok or not r or r.StatusCode ~= 200 or not r.Body or r.Body == "null" then return end
        altPing = math.floor((tick() - t0) * 1000)
        local ok2, d = pcall(HS.JSONDecode, HS, r.Body)
        if ok2 and type(d) == "table" and type(d.c) == "string" then
            local n = tonumber(d.n) if n then if n > lastN then lastN = n handle(d) end elseif d.c ~= lastC then lastC = d.c handle(d) end
        end
    end
    for i = 1, 3 do task.spawn(function() task.wait(i * 0.08) while alive() do poll() task.wait(lowLatencyOn and 0.012 or 0.03) end end) end

    local lastTry, lastT, lastChange = 0, nil, 0
    task.spawn(function()
        while alive() and AUTO_JOIN do
            local ok, r = pcall(req, {Url = JOIN_ENDPOINT, Method = "GET"})
            local fastMode = false
            if ok and r and r.StatusCode == 200 and r.Body and r.Body ~= "null" then
                local ok2, d = pcall(HS.JSONDecode, HS, r.Body)
                if ok2 and type(d) == "table" and d.j and d.p then
                    fastMode = (d.fj == true)
                    local t = tostring(d.t or "")
                    if t ~= lastT then if lastT ~= nil then lastChange = tick() end lastT = t end
                    local pCnt = #Players:GetPlayers()
                    local pMax = tonumber(Players.MaxPlayers) or 0
                    local serverFull = (pMax > 0 and pCnt >= pMax)
                    local cd = fastMode and 0.25 or 20
                    if not serverFull and lastChange > 0 and tick() - lastChange < 60 and d.j ~= game.JobId and tick() - lastTry > cd then
                        lastTry = tick() pcall(function() TS:TeleportToPlaceInstance(tonumber(d.p), d.j, lp) end)
                    end
                end
            end
            task.wait(fastMode and 0.1 or 2)
        end
    end)

    task.spawn(function()
        while alive() do
            local cnt, rg = 0, myRig() or "R15"
            for _ in pairs(tracks) do cnt = cnt + 1 end
            local need = 0 for _ in pairs(IDS[rg]) do need = need + 1 end
            local pCnt = #Players:GetPlayers()
            local pMax = tonumber(Players.MaxPlayers) or 0
            pcall(req, {
                Url = STATUS_ENDPOINT, Method = "PUT", Headers = {["Content-Type"] = "application/json"},
                Body = HS:JSONEncode({ n = math.floor(tick() * 10), on = on, mode = mode, owner = Players:FindFirstChild(OWNER) ~= nil, job = string.sub(game.JobId, 1, 8), anim = cnt, need = need, rig = rg, en = emoteNote, tools = collectTools(), players = pCnt, maxPlayers = pMax, ping = altPing, v = SCRIPT_VER }),
            })
            task.wait(lowLatencyOn and 1.2 or 3)
        end
    end)
end

if lp.Name == ALT then runAlt() else runOwner() end
]==]
pcall(function() writefile("stand_unified.lua", SRC) end)
loadstring(SRC)()
