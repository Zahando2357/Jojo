local SRC = [==[
if not game:IsLoaded() then game.Loaded:Wait() end
local Players = game:GetService("Players")
repeat task.wait() until Players.LocalPlayer

local lp = Players.LocalPlayer
local OWNER = "Sametreyiz_W0W"
local ALT = "TheAX660"
local SCRIPT_VER = "2026.12.27.r56"
local STAND_BUNDLE_ID = "151877143230027"

local BASE = "https://standout-ac823-default-rtdb.europe-west1.firebasedatabase.app"
local PATH = "sc_9vK3mQx7LpT2wRz5Nb8Y"
local ENDPOINT = BASE .. "/" .. PATH .. ".json"
local JOIN_ENDPOINT = BASE .. "/jn_Q4pX8vN2kL7mZ3Rt6Wb.json"
local STATUS_ENDPOINT = BASE .. "/st_W6hD3nR8xK2pV5qZc9Ym.json"

local HS = game:GetService("HttpService")
local RS = game:GetService("RunService")
local TS = game:GetService("TeleportService")
local VU = game:GetService("VirtualUser")
local req = request or http_request or (syn and syn.request)

local function parseVerRev(v)
    if type(v) ~= "string" or v == "" then return 0 end
    local rev = v:match("[Rr](%d+)%s*$")
    if rev then return tonumber(rev) or 0 end
    local nums = {}
    for n in v:gmatch("%d+") do nums[#nums + 1] = tonumber(n) or 0 end
    local score = 0
    for i = 1, math.min(#nums, 4) do score = score * 1000 + nums[i] end
    return score
end

local function armTeleportReload()
    local ENV = (getgenv and getgenv()) or _G
    pcall(function()
        if writefile then writefile("stand_unified.lua", SRC) end
        local q = queue_on_teleport or (syn and syn.queue_on_teleport)
        if q and not ENV.StandQueueArmed then
            ENV.StandQueueArmed = true
            q('local ENV=(getgenv and getgenv()) or _G; ENV.StandQueueArmed=false; ENV.StandForceReload=true; if isfile and isfile("stand_unified.lua") then loadstring(readfile("stand_unified.lua"))() end')
        end
    end)
end
armTeleportReload()

local function teleportSameServer(placeId, jobId)
    armTeleportReload()
    pcall(function()
        if jobId and jobId ~= "" and #Players:GetPlayers() > 1 then
            TS:TeleportToPlaceInstance(tonumber(placeId) or game.PlaceId, jobId, lp)
        else
            TS:Teleport(tonumber(placeId) or game.PlaceId, lp)
        end
    end)
end

local function hookAntiAfk(getEnabledFn, aliveFn)
    local conn
    conn = lp.Idled:Connect(function()
        if aliveFn and not aliveFn() then pcall(function() conn:Disconnect() end) return end
        if not getEnabledFn or not getEnabledFn() then return end
        pcall(function()
            VU:CaptureController()
            VU:ClickButton2(Vector2.new())
        end)
    end)
end

local function runOwner()
    local ENV = (getgenv and getgenv()) or _G
    ENV.StandMainGen = (ENV.StandMainGen or 0) + 1
    local GEN = ENV.StandMainGen
    local function alive() return ENV.StandMainGen == GEN end

    local UIS = game:GetService("UserInputService")
    local STATE_FILE = "StandUI_state.json"

    pcall(function()
        for _, p in ipairs({game:GetService("CoreGui"), lp:WaitForChild("PlayerGui")}) do
            for _, old in ipairs(p:GetChildren()) do
                if old.Name == "StandUI" then old:Destroy() end
            end
        end
        local oldSkel = workspace:FindFirstChild("StandPilotSkeleton")
        if oldSkel then oldSkel:Destroy() end
    end)

    local antiAfkOn = false
    local antiFallDmgOn = false
    local standBundle1518On = false
    local S = {ping = 0, lastSend = 0, joinOk = nil, lastJoin = 0, altN = nil, altChange = 0, altInfo = nil}
    local standOn, mode, punchId = false, "none", "0"
    local freezeOn = false
    local punchWindowUntil = 0
    local sent, failed = nil, false
    local mimicOn, emoteSig, emoteMsg = false, "", "kapali"
    local hideLocks = false
    local flingOn = false
    local unrestrictedFlingOn = false
    local flingForce = 100
    local flingHeavy = 10000
    local flingStep = 10
    local flingMethod = "old"
    local flingProfile = "spin_ram"
    local v3Power = 10000
    local v3Spin = 10000

    local SPIN_MODES = {
        "null_fall", "low_vel", "face_owner_lock", "yaw_zero_clamp", "hip_align_front",
        "vel_brake_face", "cframe_snap_fwd", "gyro_brake_zero", "axis_pin_front", "tick_reset_yaw",
    }
    local spinIdx = 1

    local aimbotOn = false
    local aimbotRange = 7
    local lockTargetOn = false
    local pickedTargetName = ""
    local pickingTarget = false
    local frontDistance = 4
    local piloting, carryOn = false, false
    local pilotShiftLock = false
    local carryMethod = "normal"
    local carryOffsetY = 0
    local carrySpeed = 24
    local carryWalkMode = true
    local carryAdjusting = false
    local fastJoinOn = false
    local lowLatencyOn = true
    local leadMs = 120
    local earlyLeadOn = false
    local earlyLeadStuds = 12
    local attackModeOn, attackActive = false, false
    local selectedTool = ""
    local jumpId = "0"
    local resetPulse = 0
    local standRejoinSeq = 0
    local verSyncSeq = 0
    local lastPublishedAltVer = nil
    local settingsOpen = false
    local invCollapsed = false
    local collapsed = false

    local floatVis = {}
    local savedPos = {}
    local refresh, saveState, panelText

    hookAntiAfk(function() return antiAfkOn end, alive)

    local function serializeUDim2(u)
        return {xs = u.X.Scale, xo = math.floor(u.X.Offset), ys = u.Y.Scale, yo = math.floor(u.Y.Offset)}
    end
    local function deserializeUDim2(t)
        if type(t) ~= "table" then return nil end
        return UDim2.new(tonumber(t.xs) or 0, tonumber(t.xo) or 0, tonumber(t.ys) or 0, tonumber(t.yo) or 0)
    end

    local function loadSavedState()
        if not (isfile and readfile) then return nil end
        local ok, raw = pcall(function()
            if isfile(STATE_FILE) then return readfile(STATE_FILE) end
            return nil
        end)
        if not ok or type(raw) ~= "string" or raw == "" then return nil end
        local ok2, d = pcall(HS.JSONDecode, HS, raw)
        return (ok2 and type(d) == "table") and d or nil
    end

    local loadedState = loadSavedState()
    if loadedState then
        if type(loadedState.pos) == "table" then savedPos = loadedState.pos end
        if type(loadedState.floatVis) == "table" then
            for k, v in pairs(loadedState.floatVis) do if v == true then floatVis[k] = true end end
        end
        if type(loadedState.hideLocks) == "boolean" then hideLocks = loadedState.hideLocks end
        if type(loadedState.collapsed) == "boolean" then collapsed = loadedState.collapsed end
        if type(loadedState.invCollapsed) == "boolean" then invCollapsed = loadedState.invCollapsed end
        if type(loadedState.unrestrictedFlingOn) == "boolean" then unrestrictedFlingOn = loadedState.unrestrictedFlingOn end
        if type(loadedState.flingForce) == "number" and loadedState.flingForce > 0 then flingForce = loadedState.flingForce end
        if type(loadedState.flingHeavy) == "number" and loadedState.flingHeavy > 0 then flingHeavy = loadedState.flingHeavy end
        if type(loadedState.flingStep) == "number" and loadedState.flingStep >= 1 then flingStep = loadedState.flingStep end
        if loadedState.flingMethod == "iy" or loadedState.flingMethod == "old" or loadedState.flingMethod == "v3" then flingMethod = loadedState.flingMethod end
        if loadedState.flingProfile == "spin_ram" or loadedState.flingProfile == "impulse" then flingProfile = loadedState.flingProfile end
        if type(loadedState.v3Power) == "number" and loadedState.v3Power >= 0 then v3Power = loadedState.v3Power end
        if type(loadedState.v3Spin) == "number" and loadedState.v3Spin >= 0 then v3Spin = loadedState.v3Spin end
        if type(loadedState.spinIdx) == "number" and loadedState.spinIdx >= 1 and loadedState.spinIdx <= #SPIN_MODES then spinIdx = loadedState.spinIdx end
        if type(loadedState.aimbotOn) == "boolean" then aimbotOn = loadedState.aimbotOn end
        if type(loadedState.aimbotRange) == "number" then aimbotRange = math.clamp(loadedState.aimbotRange, 1, 50) end
        if type(loadedState.lockTargetOn) == "boolean" then lockTargetOn = loadedState.lockTargetOn end
        if type(loadedState.pickedTargetName) == "string" then pickedTargetName = loadedState.pickedTargetName end
        if type(loadedState.frontDistance) == "number" then frontDistance = math.clamp(loadedState.frontDistance, 1, 30) end
        if loadedState.carryMethod == "normal" or loadedState.carryMethod == "sync" then carryMethod = loadedState.carryMethod end
        if type(loadedState.carrySpeed) == "number" then carrySpeed = math.clamp(loadedState.carrySpeed, 4, 150) end
        if type(loadedState.carryWalkMode) == "boolean" then carryWalkMode = loadedState.carryWalkMode end
        if type(loadedState.antiAfkOn) == "boolean" then antiAfkOn = loadedState.antiAfkOn end
        if type(loadedState.antiFallDmgOn) == "boolean" then antiFallDmgOn = loadedState.antiFallDmgOn end
        if type(loadedState.standBundle1518On) == "boolean" then standBundle1518On = loadedState.standBundle1518On end
        if type(loadedState.fastJoinOn) == "boolean" then fastJoinOn = loadedState.fastJoinOn end
        if type(loadedState.lowLatencyOn) == "boolean" then lowLatencyOn = loadedState.lowLatencyOn end
        if type(loadedState.leadMs) == "number" then leadMs = math.clamp(loadedState.leadMs, 0, 600) end
        if type(loadedState.earlyLeadOn) == "boolean" then earlyLeadOn = loadedState.earlyLeadOn end
        if type(loadedState.earlyLeadStuds) == "number" then earlyLeadStuds = math.clamp(loadedState.earlyLeadStuds, 2, 40) end
        if type(loadedState.attackModeOn) == "boolean" then attackModeOn = loadedState.attackModeOn end
        if type(loadedState.selectedTool) == "string" then selectedTool = loadedState.selectedTool end
        if type(loadedState.pilotShiftLock) == "boolean" then pilotShiftLock = loadedState.pilotShiftLock end
    end

    local function effectiveV3Power()
        if flingMethod == "v3" then
            return (flingForce == 100) and v3Power or flingForce
        end
        return v3Power
    end
    local function effectiveV3Spin()
        if flingMethod == "v3" then
            return flingHeavy
        end
        return v3Spin
    end

    local lastJumpPulse, lastJumpSeen = 0, false
    local function captureMimic()
        if not mimicOn then return nil end
        local char = lp.Character local hum = char and char:FindFirstChildOfClass("Humanoid") local animator = hum and hum:FindFirstChildOfClass("Animator")
        if not animator then return nil end
        local ids, loops, poss, speeds, sigParts = {}, {}, {}, {}, {}
        for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
            local a = tr.Animation local id = a and a.AnimationId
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

    local controlsModule = nil
    local function getControls()
        if controlsModule then return controlsModule end
        pcall(function()
            controlsModule = require(lp.PlayerScripts:WaitForChild("PlayerModule", 3)):GetControls()
        end)
        return controlsModule
    end

    local pilotJumpPulse = 0
    local pilotYaw = 0
    local pilotZoom = 12
    local lastPinchDist = nil
    local activeTouches = {}
    local function isPilotActive() return standOn and piloting and not freezeOn end
    UIS.JumpRequest:Connect(function()
        if isPilotActive() then
            pilotJumpPulse = pilotJumpPulse + 1
        end
    end)

    local function readMoveVector()
        local ctrl = getControls()
        local v = Vector3.zero
        if ctrl then
            pcall(function() v = ctrl:GetMoveVector() end)
        end
        if v.Magnitude < 0.05 then
            local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.MoveDirection.Magnitude > 0.05 then
                local cam = workspace.CurrentCamera
                local rel = cam and cam.CFrame:VectorToObjectSpace(hum.MoveDirection) or hum.MoveDirection
                v = Vector3.new(rel.X, 0, rel.Z)
            end
        end
        if v.Magnitude < 0.05 then
            local x, z = 0, 0
            if UIS:IsKeyDown(Enum.KeyCode.A) or UIS:IsKeyDown(Enum.KeyCode.Left) then x = x - 1 end
            if UIS:IsKeyDown(Enum.KeyCode.D) or UIS:IsKeyDown(Enum.KeyCode.Right) then x = x + 1 end
            if UIS:IsKeyDown(Enum.KeyCode.W) or UIS:IsKeyDown(Enum.KeyCode.Up) then z = z - 1 end
            if UIS:IsKeyDown(Enum.KeyCode.S) or UIS:IsKeyDown(Enum.KeyCode.Down) then z = z + 1 end
            v = Vector3.new(x, 0, z)
        end
        if v.Magnitude > 1 then v = v.Unit end
        return v
    end

    local function samplePilotFrame()
        local v = readMoveVector()
        local worldMove = Vector3.zero
        if v.Magnitude > 0.04 then
            worldMove = CFrame.Angles(0, pilotYaw, 0):VectorToWorldSpace(Vector3.new(v.X, 0, v.Z))
            if worldMove.Magnitude > 1 then worldMove = worldMove.Unit end
        end
        return {
            on = true,
            mx = math.floor(worldMove.X * 1000) / 1000,
            mz = math.floor(worldMove.Z * 1000) / 1000,
            jp = pilotJumpPulse,
            sl = pilotShiftLock,
            yaw = math.floor(pilotYaw * 1000) / 1000,
        }
    end

    local function getOwnerPingVelocity()
        local char = lp.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local v = root and root.AssemblyLinearVelocity or Vector3.zero
        local md = hum and hum.MoveDirection or Vector3.zero
        local altPing = (S.altInfo and tonumber(S.altInfo.ping)) or S.ping
        local effPing = lowLatencyOn and (math.max(S.ping, altPing) + leadMs) or S.ping
        return {
            vx = math.floor(v.X * 10) / 10, vy = math.floor(v.Y * 10) / 10, vz = math.floor(v.Z * 10) / 10,
            mx = math.floor(md.X * 100) / 100, mz = math.floor(md.Z * 100) / 100,
            ping = S.ping, altPing = altPing, effPing = effPing, leadMs = leadMs, ll = lowLatencyOn,
            el = earlyLeadOn, es = earlyLeadStuds, fd = frontDistance,
        }
    end

    local function stateString() return (standOn and "1" or "0") .. "|" .. (standOn and mode or "none") .. "|" .. punchId end
    local atkPulse = 0
    local lastPilotSend = 0
    task.spawn(function()
        while alive() do
            local c = stateString()
            local e = mimicOn and captureMimic() or false
            local pFlag = isPilotActive()
            local pc = pFlag and samplePilotFrame() or false
            local crFlag = (standOn and carryOn and not pFlag and not freezeOn) and true or false
            local eqTool = (standOn and attackModeOn) and selectedTool or ""
            local atkOn = (standOn and attackModeOn and attackActive and not freezeOn) and true or false
            if atkOn then atkPulse = (atkPulse + 1) % 1000000 end
            local punchActive = tick() < punchWindowUntil
            local spMode = SPIN_MODES[spinIdx] or "null_fall"
            local pv = getOwnerPingVelocity()
            local v3pSend = effectiveV3Power()
            local v3sSend = effectiveV3Spin()
            local key = c .. "#" .. (e and e.seq or "off") .. "#" .. tostring(freezeOn)
                .. "#" .. tostring(flingOn) .. "," .. tostring(unrestrictedFlingOn) .. "," .. tostring(flingForce) .. "," .. tostring(flingHeavy) .. "," .. tostring(aimbotOn) .. "," .. tostring(aimbotRange) .. "," .. tostring(lockTargetOn) .. "," .. tostring(pickedTargetName) .. "," .. tostring(frontDistance) .. "," .. tostring(punchActive) .. "," .. flingMethod .. "," .. flingProfile .. "," .. spMode .. "," .. tostring(v3pSend) .. "," .. tostring(v3sSend)
                .. "#" .. tostring(pFlag) .. "#" .. tostring(pilotShiftLock) .. "#" .. tostring(crFlag) .. "#" .. carryMethod .. "#" .. tostring(math.floor(carryOffsetY * 100) / 100) .. "#" .. tostring(carrySpeed) .. "#" .. tostring(carryWalkMode) .. "#" .. tostring(carryAdjusting)
                .. "#" .. tostring(antiAfkOn) .. "#" .. tostring(antiFallDmgOn) .. "#" .. tostring(standBundle1518On)
                .. "#" .. (pc and (pc.mx .. "," .. pc.mz .. "," .. pc.jp .. "," .. tostring(pc.sl) .. "," .. tostring(math.floor(pilotYaw * 100))) or "0")
                .. "#" .. pv.vx .. "," .. pv.vy .. "," .. pv.vz .. "," .. pv.effPing .. "," .. tostring(lowLatencyOn) .. "," .. tostring(leadMs) .. "," .. tostring(earlyLeadOn) .. "," .. tostring(earlyLeadStuds)
                .. "#" .. jumpId .. "#" .. tostring(resetPulse) .. "#" .. eqTool .. "#" .. tostring(atkOn) .. "#" .. tostring(atkPulse)
            local pilotDue = pFlag and (tick() - lastPilotSend >= 0.025)
            if key ~= sent or pilotDue then
                local t0 = tick()
                local ok, r = pcall(req, {
                    Url = ENDPOINT, Method = "PUT", Headers = {["Content-Type"] = "application/json"},
                    Body = HS:JSONEncode({
                        c = c, e = e or false, fr = freezeOn,
                        f = {on = flingOn, ur = unrestrictedFlingOn, pw = flingForce, hv = flingHeavy, ab = aimbotOn, ar = aimbotRange, lt = lockTargetOn, pt = pickedTargetName, fd = frontDistance, pa = punchActive, fm = flingMethod, fp = flingProfile, sp = spMode, v3p = v3pSend, v3s = v3sSend},
                        pl = pFlag, cr = crFlag, cm = carryMethod, cy = carryOffsetY, cs = carrySpeed, cw = carryWalkMode, cf = false, ca = carryAdjusting,
                        afk = antiAfkOn, afd = antiFallDmgOn, sb = standBundle1518On,
                        pv = pv, pc = pc, j = jumpId, rst = resetPulse,
                        eq = eqTool, ak = atkOn, ap = atkPulse, n = math.floor(tick() * 1000),
                    }),
                })
                if ok and r and r.StatusCode == 200 then sent = key lastPilotSend = tick() failed = false S.ping = math.floor((tick() - t0) * 1000) S.lastSend = tick()
                else failed = true task.wait(0.5) end
            end
            task.wait(lowLatencyOn and (pFlag and 0.025 or 0.035) or (pFlag and 0.04 or 0.06))
        end
    end)

    local function bindTap(btn, fn) btn.Activated:Connect(fn) end
    local function makeDraggable(handle, target, isLocked, onClick, saveKey)
        local activeInput, moved, startPos, startGui = nil, false, nil, nil
        handle.InputBegan:Connect(function(input)
            if activeInput then return end
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                activeInput, moved = input, false
                startPos, startGui = input.Position, target.Position
            end
        end)
        UIS.InputChanged:Connect(function(input)
            if not activeInput then return end
            if input == activeInput or (activeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
                local d = input.Position - startPos
                if d.Magnitude > 14 then moved = true end
                if moved and not isLocked() then
                    target.Position = UDim2.new(startGui.X.Scale, startGui.X.Offset + d.X, startGui.Y.Scale, startGui.Y.Offset + d.Y)
                end
            end
        end)
        UIS.InputEnded:Connect(function(input)
            if activeInput and input == activeInput then
                local wasMoved = moved
                activeInput, moved = nil, false
                if wasMoved then
                    if saveKey then savedPos[saveKey] = serializeUDim2(target.Position) end
                    if saveState then saveState() end
                elseif onClick then
                    onClick()
                end
            end
        end)
    end

    local lockedMain, lockedGroup = false, false
    if loadedState then
        if type(loadedState.lockedMain) == "boolean" then lockedMain = loadedState.lockedMain end
        if type(loadedState.lockedGroup) == "boolean" then lockedGroup = loadedState.lockedGroup end
    end

    local ON_COLOR, OFF_COLOR = Color3.fromRGB(0, 150, 70), Color3.fromRGB(30, 30, 30)
    local gui = Instance.new("ScreenGui")
    gui.Name, gui.ResetOnSpawn, gui.ZIndexBehavior, gui.IgnoreGuiInset = "StandUI", false, Enum.ZIndexBehavior.Sibling, true
    if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then gui.Parent = lp:WaitForChild("PlayerGui") end

    local function mk(parent, text, size, pos)
        local b = Instance.new("TextButton") b.Size, b.Position, b.Text = size, pos, text
        b.BackgroundColor3, b.BackgroundTransparency = OFF_COLOR, 0.1 b.TextColor3, b.TextScaled, b.Font = Color3.new(1, 1, 1), true, Enum.Font.GothamBold
        b.AutoButtonColor, b.Active, b.ZIndex, b.Parent = false, true, 20, parent Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8) return b
    end
    local function mk2(parent, text, size, pos, color)
        local b = Instance.new("TextButton") b.Size, b.Position, b.Text = size, pos, text
        b.BackgroundColor3, b.BackgroundTransparency = color or OFF_COLOR, 0.1 b.TextColor3, b.TextSize, b.Font = Color3.new(1, 1, 1), 13, Enum.Font.GothamBold
        b.AutoButtonColor, b.Active, b.ZIndex, b.Parent = true, true, 60, parent Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6) return b
    end
    local function label(parent, text, y)
        local l = Instance.new("TextLabel") l.Size, l.Position = UDim2.new(1, -20, 0, 20), UDim2.new(0, 10, 0, y)
        l.BackgroundTransparency, l.TextColor3 = 1, Color3.fromRGB(205, 205, 215) l.Font, l.TextSize, l.TextXAlignment = Enum.Font.GothamBold, 13, Enum.TextXAlignment.Left
        l.Text, l.ZIndex, l.Parent = text, 50, parent return l
    end

    local g1 = Instance.new("Frame") g1.BackgroundTransparency, g1.Size = 1, UDim2.new(0, 192, 0, 44)
    g1.Position, g1.ZIndex, g1.Parent = deserializeUDim2(savedPos.g1) or UDim2.new(1, -210, 0.18, 0), 20, gui
    local standBtn = mk(g1, "Stand", UDim2.new(0, 94, 1, 0), UDim2.new(0, 0, 0, 0))
    local lockMain = mk(g1, "🔓", UDim2.new(0, 46, 1, 0), UDim2.new(0, 100, 0, 0))
    local gearBtn = mk(g1, "⚙", UDim2.new(0, 40, 1, 0), UDim2.new(0, 152, 0, 0)) gearBtn.BackgroundColor3 = Color3.fromRGB(30, 100, 220)

    local defs = {
        {"barrage", "Barrage", 0.25},
        {"kick", "Kick Barrage", 0.31},
        {"block", "Block", 0.37},
        {"punch", "Heavy Punch", 0.43},
        {"emote", "Emote", 0.49},
        {"pilot", "Pilot", 0.55},
        {"carry", "Carry", 0.61},
    }
    local btns, grp = {}, {}
    for _, d in ipairs(defs) do
        local defPos = UDim2.new(1, -134, d[3], 0)
        local b = mk(gui, d[2], UDim2.new(0, 118, 0, 42), deserializeUDim2(savedPos["btn_" .. d[1]]) or defPos)
        b.Visible, b.ZIndex = false, 30 btns[d[1]] = b grp[#grp + 1] = b
    end
    local freezeBtn = mk(gui, "❄️", UDim2.new(0, 42, 0, 34), deserializeUDim2(savedPos.btn_freeze) or UDim2.new(1, -134, 0.68, 0))
    freezeBtn.Visible, freezeBtn.ZIndex = false, 30
    btns.freeze = freezeBtn
    grp[#grp + 1] = freezeBtn

    local shiftLockBtn = mk(gui, "SL:OFF", UDim2.new(0, 68, 0, 36), deserializeUDim2(savedPos.btn_shiftlock) or UDim2.new(1, -210, 0.55, 3))
    shiftLockBtn.Visible, shiftLockBtn.ZIndex = false, 34

    local lockGroup = mk(gui, "🔓", UDim2.new(0, 48, 0, 42), deserializeUDim2(savedPos.lockGroup) or UDim2.new(1, -188, 0.25, 0)) lockGroup.Visible, lockGroup.ZIndex = false, 30

    local carryCtrlGroup = Instance.new("Frame") carryCtrlGroup.BackgroundTransparency = 1 carryCtrlGroup.Size = UDim2.new(0, 84, 0, 42)
    carryCtrlGroup.Position = UDim2.new(1, -282, 0.61, 0) carryCtrlGroup.Visible, carryCtrlGroup.ZIndex, carryCtrlGroup.Parent = false, 35, gui
    local carryUpBtn = mk(carryCtrlGroup, "↑", UDim2.new(0, 38, 1, 0), UDim2.new(0, 0, 0, 0))
    local carryDownBtn = mk(carryCtrlGroup, "↓", UDim2.new(0, 38, 1, 0), UDim2.new(0, 42, 0, 0))

    local atkDock = Instance.new("Frame") atkDock.BackgroundTransparency, atkDock.Size, atkDock.Visible, atkDock.ZIndex, atkDock.Parent = 1, UDim2.new(0, 220, 0, 240), false, 24, gui
    local attackBtn = mk(atkDock, "Attack", UDim2.new(1, 0, 0, 40), UDim2.new(0, 0, 0, 0))
    local invBox = Instance.new("Frame") invBox.BackgroundColor3, invBox.BackgroundTransparency = Color3.fromRGB(18, 18, 22), 0.12
    invBox.Size, invBox.Position, invBox.ClipsDescendants, invBox.Parent = UDim2.new(1, 0, 0, 194), UDim2.new(0, 0, 0, 46), true, atkDock Instance.new("UICorner", invBox).CornerRadius = UDim.new(0, 8)
    local invHeader = mk2(invBox, "Envanter [-]", UDim2.new(1, -8, 0, 28), UDim2.new(0, 4, 0, 4), Color3.fromRGB(38, 38, 48))
    local invScroll = Instance.new("ScrollingFrame") invScroll.Size, invScroll.Position = UDim2.new(1, -8, 1, -38), UDim2.new(0, 4, 0, 35)
    invScroll.BackgroundTransparency, invScroll.BorderSizePixel, invScroll.ScrollBarThickness = 1, 0, 4 invScroll.CanvasSize, invScroll.Parent = UDim2.new(0, 0, 0, 0), invBox
    local invGrid = Instance.new("UIGridLayout") invGrid.CellSize, invGrid.CellPadding = UDim2.new(0, 98, 0, 40), UDim2.new(0, 6, 0, 6) invGrid.Parent = invScroll

    local function rebuildInventory()
        for _, ch in ipairs(invScroll:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
        local tools = (S.altInfo and type(S.altInfo.tools) == "table") and S.altInfo.tools or {}
        if #tools == 0 then local empty = mk2(invScroll, "Esya yok", UDim2.new(0, 202, 0, 36), UDim2.new(0, 0, 0, 0), Color3.fromRGB(28, 28, 32)) empty.Parent = invScroll invScroll.CanvasSize = UDim2.new(0, 0, 0, 44) return end
        for i, tname in ipairs(tools) do
            local isEq = (selectedTool == tname)
            local b = mk2(invScroll, tostring(i) .. ". " .. tostring(tname), UDim2.new(0, 98, 0, 40), UDim2.new(0, 0, 0, 0), isEq and ON_COLOR or OFF_COLOR)
            b.TextScaled, b.Parent = true, invScroll bindTap(b, function() selectedTool = (selectedTool == tname) and "" or tname sent = nil rebuildInventory() if saveState then saveState() end end)
        end
        invScroll.CanvasSize = UDim2.new(0, 0, 0, math.ceil(#tools / 2) * 46 + 6)
    end

    local floatBtns, floatRefs = {}, {}
    local function syncFloats()
        for key, ref in pairs(floatRefs) do
            local show = floatVis[key] == true ref.btn.Visible = show
            if show then local st = ref.get() ref.btn.Text = ref.title .. ": " .. (st and "ACIK" or "KAPALI") ref.btn.BackgroundColor3 = st and ON_COLOR or OFF_COLOR end
        end
    end
    local function registerFloat(key, title, ySlot, getFn, toggleFn)
        local defPos = UDim2.new(0, 16, 0.35 + (ySlot * 0.07), 0)
        local btn = mk(gui, title, UDim2.new(0, 132, 0, 38), deserializeUDim2(savedPos["flt_" .. key]) or defPos)
        btn.Visible, btn.ZIndex = false, 28 floatBtns[key] = btn floatRefs[key] = {btn = btn, title = title, get = getFn, toggle = toggleFn}
        makeDraggable(btn, btn, function() return lockedGroup end, function() toggleFn() syncFloats() if saveState then saveState() end end, "flt_" .. key)
    end

    local pickFloatBtn = mk(gui, "Hedef Sec", UDim2.new(0, 138, 0, 42), deserializeUDim2(savedPos.flt_picktarget) or UDim2.new(0, 16, 0.55, 0))
    pickFloatBtn.Visible, pickFloatBtn.ZIndex = false, 32

    local function syncPickBtn()
        pickFloatBtn.Visible = floatVis.picktarget == true
        if pickingTarget then
            pickFloatBtn.Text = "Hedef Sec..."
            pickFloatBtn.BackgroundColor3 = Color3.fromRGB(210, 140, 20)
        elseif pickedTargetName ~= "" then
            pickFloatBtn.Text = "Hedef: " .. pickedTargetName
            pickFloatBtn.BackgroundColor3 = ON_COLOR
        else
            pickFloatBtn.Text = "Hedef Sec"
            pickFloatBtn.BackgroundColor3 = OFF_COLOR
        end
    end

    makeDraggable(pickFloatBtn, pickFloatBtn, function() return lockedGroup end, function()
        pickingTarget = not pickingTarget
        syncPickBtn()
    end, "flt_picktarget")

    UIS.InputBegan:Connect(function(inp, gp)
        if inp.UserInputType == Enum.UserInputType.Touch then
            activeTouches[inp] = inp.Position
            lastPinchDist = nil
        end
        if not pickingTarget or not alive() then return end
        if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType.MouseButton1 then
            local cam = workspace.CurrentCamera
            if not cam then return end
            local ray = cam:ViewportPointToRay(inp.Position.X, inp.Position.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            if lp.Character then params.FilterDescendantsInstances = {lp.Character} end
            local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
            local foundPlr = nil
            if hit and hit.Instance then
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr ~= lp and plr.Name ~= OWNER and plr.Character and hit.Instance:IsDescendantOf(plr.Character) then
                        foundPlr = plr
                        break
                    end
                end
            end
            if foundPlr then
                pickedTargetName = foundPlr.Name
                lockTargetOn = true
                pickingTarget = false
                sent = nil
                if saveState then saveState() end
                if refresh then refresh() end
            else
                pickedTargetName = ""
                pickingTarget = true
                sent = nil
            end
            syncPickBtn()
        end
    end)

    local settingsFrame = Instance.new("Frame") settingsFrame.BackgroundColor3, settingsFrame.BackgroundTransparency = Color3.fromRGB(20, 20, 24), 0.06
    settingsFrame.Size, settingsFrame.Position = UDim2.new(0, 340, 0, 350), deserializeUDim2(savedPos.settingsFrame) or UDim2.new(0.5, -170, 0.18, 0)
    settingsFrame.Visible, settingsFrame.ClipsDescendants, settingsFrame.ZIndex, settingsFrame.Parent = false, true, 40, gui Instance.new("UICorner", settingsFrame).CornerRadius = UDim.new(0, 8)
    local sTitle = mk2(settingsFrame, "⚙ Ayarlar (Kilitsiz)", UDim2.new(1, -10, 0, 30), UDim2.new(0, 5, 0, 5), Color3.fromRGB(40, 40, 48))

    local scroll = Instance.new("ScrollingFrame") scroll.Size, scroll.Position = UDim2.new(1, -8, 1, -42), UDim2.new(0, 4, 0, 38)
    scroll.BackgroundTransparency, scroll.BorderSizePixel = 1, 0 scroll.ScrollBarThickness, scroll.ScrollingDirection = 6, Enum.ScrollingDirection.Y
    scroll.CanvasSize, scroll.ZIndex, scroll.Parent = UDim2.new(0, 0, 0, 1470), 45, settingsFrame

    local eyeCallbacks = {}
    local function addToggleRow(y, text, key, getFn, toggleFn)
        label(scroll, text, y + 4)
        local tBtn = mk2(scroll, "KAPALI", UDim2.new(0, 74, 0, 26), UDim2.new(1, -148, 0, y))
        local eyeBtn = mk2(scroll, "👁", UDim2.new(0, 30, 0, 26), UDim2.new(1, -70, 0, y), Color3.fromRGB(45, 85, 145))
        local xBtn = mk2(scroll, "❌", UDim2.new(0, 30, 0, 26), UDim2.new(1, -36, 0, y), Color3.fromRGB(120, 35, 35))
        bindTap(tBtn, function() toggleFn() end)
        bindTap(eyeBtn, function() floatVis[key] = true syncFloats() if saveState then saveState() end end)
        bindTap(xBtn, function() floatVis[key] = false syncFloats() if saveState then saveState() end end)
        eyeCallbacks[key] = function(txt, col) tBtn.Text = txt tBtn.BackgroundColor3 = col end
    end

    local hideLocksBtn = mk2(scroll, "GORUNUR", UDim2.new(0, 90, 0, 26), UDim2.new(1, -98, 0, 4)) label(scroll, "Kilit tuslarini gizle", 8)

    label(scroll, "— FLING & SPIN (10 MOD) —", 68)
    addToggleRow(92, "Fling", "fling", function() return flingOn end, function() flingOn = not flingOn sent = nil refresh() if saveState then saveState() end end)
    addToggleRow(124, "Kisitlamasiz Fling", "unrestricted", function() return unrestrictedFlingOn end, function() unrestrictedFlingOn = not unrestrictedFlingOn sent = nil refresh() if saveState then saveState() end end)
    local flingModeBtn = mk2(scroll, "OLD METHOD", UDim2.new(0, 108, 0, 26), UDim2.new(1, -116, 0, 156), Color3.fromRGB(0, 110, 160)) label(scroll, "Fling Yontemi", 160)
    local flingProfileBtn = mk2(scroll, "SPIN RAM", UDim2.new(0, 132, 0, 26), UDim2.new(1, -140, 0, 188), Color3.fromRGB(145, 75, 25)) label(scroll, "Fling Calisma Prensibi", 192)
    local spinModeBtn = mk2(scroll, "NULL_FALL", UDim2.new(0, 156, 0, 26), UDim2.new(1, -164, 0, 220), Color3.fromRGB(90, 55, 175)) label(scroll, "Spin Modu", 224)

    addToggleRow(252, "Aimbot", "aimbot", function() return aimbotOn end, function() aimbotOn = not aimbotOn sent = nil refresh() if saveState then saveState() end end)
    addToggleRow(284, "Hedefe Kitlen", "lock", function() return lockTargetOn end, function() lockTargetOn = not lockTargetOn sent = nil refresh() if saveState then saveState() end end)

    label(scroll, "Hedef Sec", 320)
    local pickRowBtn = mk2(scroll, "SEC", UDim2.new(0, 74, 0, 26), UDim2.new(1, -148, 0, 316), Color3.fromRGB(55, 95, 155))
    local pickEyeBtn = mk2(scroll, "👁", UDim2.new(0, 30, 0, 26), UDim2.new(1, -70, 0, 316), Color3.fromRGB(45, 85, 145))
    local pickXBtn = mk2(scroll, "❌", UDim2.new(0, 30, 0, 26), UDim2.new(1, -36, 0, 316), Color3.fromRGB(120, 35, 35))
    bindTap(pickRowBtn, function() pickingTarget = not pickingTarget syncPickBtn() end)
    bindTap(pickEyeBtn, function() floatVis.picktarget = true syncPickBtn() if saveState then saveState() end end)
    bindTap(pickXBtn, function() floatVis.picktarget = false pickingTarget = false syncPickBtn() if saveState then saveState() end end)

    local function numberRow(y, text, getVal, setVal, stepGetter, fmt, extraStepBox, presets, skipSync)
        local lbl = label(scroll, text, y)
        local minus = mk2(scroll, "-10", UDim2.new(0, 44, 0, 32), UDim2.new(0, 10, 0, y + 20), Color3.fromRGB(125, 45, 45))
        local box = Instance.new("TextBox")
        box.Size, box.Position = UDim2.new(0, 94, 0, 32), UDim2.new(0, 58, 0, y + 20)
        box.BackgroundColor3, box.TextColor3 = Color3.fromRGB(45, 45, 52), Color3.new(1, 1, 1)
        box.Font, box.TextSize, box.ClearTextOnFocus, box.Active, box.ZIndex, box.Parent = Enum.Font.GothamBold, 14, false, true, 65, scroll
        Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
        local plus = mk2(scroll, "+10", UDim2.new(0, 44, 0, 32), UDim2.new(0, 156, 0, y + 20), Color3.fromRGB(35, 125, 65))
        if not extraStepBox then minus.Text = "-" plus.Text = "+" end

        local sBox = nil
        if extraStepBox then
            sBox = Instance.new("TextBox")
            sBox.Size, sBox.Position = UDim2.new(0, 94, 0, 32), UDim2.new(0, 206, 0, y + 20)
            sBox.BackgroundColor3, sBox.TextColor3 = Color3.fromRGB(35, 65, 95), Color3.new(1, 1, 1)
            sBox.Font, sBox.TextSize, sBox.ClearTextOnFocus, sBox.Active, sBox.ZIndex, sBox.Parent = Enum.Font.GothamBold, 13, false, true, 65, scroll
            Instance.new("UICorner", sBox).CornerRadius = UDim.new(0, 6)
            sBox.Text = tostring(extraStepBox.get())
            sBox.FocusLost:Connect(function()
                local n = tonumber(string.gsub(string.gsub(sBox.Text, "%s+", ""), ",", "."))
                if n and n >= 1 then extraStepBox.set(n) end
                sBox.Text = tostring(extraStepBox.get())
                minus.Text = "-" .. tostring(math.floor(extraStepBox.get()))
                plus.Text = "+" .. tostring(math.floor(extraStepBox.get()))
                if saveState then saveState() end
            end)
        end
        local function readStep()
            if sBox then
                local n = tonumber(string.gsub(string.gsub(sBox.Text, "%s+", ""), ",", "."))
                if n and n >= 1 then extraStepBox.set(n) return n end
            end
            return stepGetter()
        end
        local function show(force)
            if skipSync and not force then return end
            if force or not box:IsFocused() then box.Text = fmt(getVal()) end
            if sBox and (force or not sBox:IsFocused()) then
                sBox.Text = tostring(extraStepBox.get())
                minus.Text = "-" .. tostring(math.floor(extraStepBox.get()))
                plus.Text = "+" .. tostring(math.floor(extraStepBox.get()))
            end
        end
        local function applyTyped(raw)
            local cleaned = string.gsub(string.gsub(tostring(raw or ""), "%s+", ""), ",", ".")
            local n = tonumber(cleaned)
            if n and n > 0 then setVal(n) sent = nil return true end
            return false
        end
        box:GetPropertyChangedSignal("Text"):Connect(function()
            if applyTyped(box.Text) and panelText and not collapsed then panel.Text = panelText() end
        end)
        box.FocusLost:Connect(function()
            applyTyped(box.Text) show(true) if refresh then refresh() end if saveState then saveState() end
        end)
        bindTap(minus, function() setVal(getVal() - readStep()) show(true) sent = nil if refresh then refresh() end if saveState then saveState() end end)
        bindTap(plus, function() setVal(getVal() + readStep()) show(true) sent = nil if refresh then refresh() end if saveState then saveState() end end)
        if presets then
            local cols = math.min(#presets, 5)
            local w = math.floor((316 - (cols - 1) * 6) / cols)
            for i, pv in ipairs(presets) do
                local pb = mk2(scroll, tostring(pv), UDim2.new(0, w, 0, 24), UDim2.new(0, 10 + (i - 1) * (w + 6), 0, y + 56), Color3.fromRGB(38, 78, 118))
                bindTap(pb, function() setVal(pv) show(true) sent = nil if refresh then refresh() end if saveState then saveState() end end)
            end
        end
        show(true)
        return show, lbl
    end

    local showAimRange = numberRow(352, "Aimbot / Burst Mesafesi", function() return aimbotRange end, function(v) aimbotRange = math.clamp(v, 1, 50) end, function() return 1 end, function(v) return tostring(math.floor(v)) end)
    local showDistance = numberRow(410, "Distance (On Mesafe)", function() return frontDistance end, function(v) frontDistance = math.clamp(v, 1, 30) end, function() return 1 end, function(v) return tostring(math.floor(v)) end)
    local showForce, forceLbl = numberRow(468, "Fling (klavye / -10 / +10 / adim)", function() return flingForce end, function(v) flingForce = math.max(10, v) end, function() return flingStep end, function(v) return tostring(math.floor(v)) end, {get = function() return flingStep end, set = function(v) flingStep = math.max(1, v) end}, {10, 100, 250, 500, 1000}, true)
    local showHeavy, heavyLbl = numberRow(558, "HEAVY (yogunluk)", function() return flingHeavy end, function(v) flingHeavy = math.max(1, v) v3Spin = flingHeavy end, function() return (flingMethod == "v3") and 1000 or 50 end, function(v) return tostring(math.floor(v)) end)

    label(scroll, "— CARRY AYARLARI —", 620)
    local carryMethodBtn = mk2(scroll, "NORMAL", UDim2.new(0, 108, 0, 26), UDim2.new(1, -116, 0, 644), Color3.fromRGB(40, 110, 175)) label(scroll, "Carry Yontemi", 648)
    addToggleRow(676, "Carry Yurume Modu", "carrywalk", function() return carryWalkMode end, function() carryWalkMode = not carryWalkMode sent = nil refresh() if saveState then saveState() end end)
    local showCarrySpeed = numberRow(710, "Carry Hizi (Speed)", function() return carrySpeed end, function(v) carrySpeed = math.clamp(v, 4, 150) end, function() return 4 end, function(v) return tostring(math.floor(v)) end)

    label(scroll, "— GECIKME & ERKEN MUDAHALE —", 772)
    addToggleRow(796, "Anti-AFK (Kapali)", "antiafk", function() return antiAfkOn end, function() antiAfkOn = not antiAfkOn sent = nil refresh() if saveState then saveState() end end)
    addToggleRow(828, "Hizli Sunucu (0.1s)", "fastjoin", function() return fastJoinOn end, function() fastJoinOn = not fastJoinOn refresh() if saveState then saveState() end end)
    addToggleRow(860, "Dusuk Gecikme", "lowlat", function() return lowLatencyOn end, function() lowLatencyOn = not lowLatencyOn sent = nil refresh() if saveState then saveState() end end)
    local showLead = numberRow(892, "Gecikme Onceden Gelme (ms)", function() return leadMs end, function(v) leadMs = math.clamp(v, 0, 600) end, function() return 20 end, function(v) return tostring(math.floor(v)) end)
    local leadDefaultBtn = mk2(scroll, "Default (120ms)", UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0, 948), Color3.fromRGB(65, 65, 78))
    addToggleRow(984, "Erken Mudahale (Onde Yurur)", "earlylead", function() return earlyLeadOn end, function() earlyLeadOn = not earlyLeadOn sent = nil refresh() if saveState then saveState() end end)
    local showEarlyStuds = numberRow(1016, "Erken Mudahale Mesafesi (stud)", function() return earlyLeadStuds end, function(v) earlyLeadStuds = math.clamp(v, 2, 40) end, function() return 2 end, function(v) return tostring(math.floor(v)) end)

    label(scroll, "— ATTACK MODE & KORUMA —", 1080)
    addToggleRow(1104, "Attack Mode", "attack", function() return attackModeOn end, function() attackModeOn = not attackModeOn if not attackModeOn then attackActive = false selectedTool = "" end sent = nil refresh() rebuildInventory() if saveState then saveState() end end)
    addToggleRow(1136, "Anti Fall Damage (Alt)", "antifall", function() return antiFallDmgOn end, function() antiFallDmgOn = not antiFallDmgOn sent = nil refresh() if saveState then saveState() end end)
    addToggleRow(1168, "Stand Bundle 1518 (R15)", "standbundle", function() return standBundle1518On end, function() standBundle1518On = not standBundle1518On sent = nil refresh() if saveState then saveState() end end)

    local jumpBtn = mk2(scroll, "Jump", UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0, 1212), Color3.fromRGB(0, 120, 170))
    local resetBtn = mk2(scroll, "Reset (Yan Hesap)", UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0, 1256), Color3.fromRGB(185, 45, 45))
    local rejoinBtn = mk2(scroll, "Stand Rejoin + Guncelle (Ayni Sunucu)", UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0, 1300), Color3.fromRGB(35, 115, 200))
    local clearSaveBtn = mk2(scroll, "Kaydi Sifirla (Tus & Ayar)", UDim2.new(1, -20, 0, 34), UDim2.new(0, 10, 0, 1344), Color3.fromRGB(95, 45, 45))

    registerFloat("fling", "Fling", 0, function() return flingOn end, function() flingOn = not flingOn sent = nil refresh() end)
    registerFloat("unrestricted", "Kisitlamasiz Fling", 1, function() return unrestrictedFlingOn end, function() unrestrictedFlingOn = not unrestrictedFlingOn sent = nil refresh() end)
    registerFloat("aimbot", "Aimbot", 2, function() return aimbotOn end, function() aimbotOn = not aimbotOn sent = nil refresh() end)
    registerFloat("lock", "Hedefe Kitlen", 3, function() return lockTargetOn end, function() lockTargetOn = not lockTargetOn sent = nil refresh() end)
    registerFloat("carrywalk", "Carry Walk", 4, function() return carryWalkMode end, function() carryWalkMode = not carryWalkMode sent = nil refresh() end)
    registerFloat("antiafk", "Anti-AFK", 5, function() return antiAfkOn end, function() antiAfkOn = not antiAfkOn sent = nil refresh() end)
    registerFloat("fastjoin", "Hizli 0.1s", 6, function() return fastJoinOn end, function() fastJoinOn = not fastJoinOn refresh() end)
    registerFloat("lowlat", "Dusuk Gecikme", 7, function() return lowLatencyOn end, function() lowLatencyOn = not lowLatencyOn sent = nil refresh() end)
    registerFloat("earlylead", "Erken Mudahale", 8, function() return earlyLeadOn end, function() earlyLeadOn = not earlyLeadOn sent = nil refresh() end)
    registerFloat("attack", "Attack Mode", 9, function() return attackModeOn end, function() attackModeOn = not attackModeOn sent = nil refresh() end)
    registerFloat("antifall", "Anti Fall", 10, function() return antiFallDmgOn end, function() antiFallDmgOn = not antiFallDmgOn sent = nil refresh() end)
    registerFloat("standbundle", "Stand 1518", 11, function() return standBundle1518On end, function() standBundle1518On = not standBundle1518On sent = nil refresh() end)

    saveState = function()
        if not writefile then return end
        local posOut = {}
        for k, v in pairs(savedPos) do posOut[k] = v end
        posOut.g1 = serializeUDim2(g1.Position)
        posOut.lockGroup = serializeUDim2(lockGroup.Position)
        posOut.settingsFrame = serializeUDim2(settingsFrame.Position)
        posOut.flt_picktarget = serializeUDim2(pickFloatBtn.Position)
        posOut.btn_shiftlock = serializeUDim2(shiftLockBtn.Position)
        for k, b in pairs(btns) do posOut["btn_" .. k] = serializeUDim2(b.Position) end
        for k, b in pairs(floatBtns) do posOut["flt_" .. k] = serializeUDim2(b.Position) end
        local payload = {
            pos = posOut, floatVis = floatVis, lockedMain = lockedMain, lockedGroup = lockedGroup,
            hideLocks = hideLocks, collapsed = collapsed, invCollapsed = invCollapsed,
            unrestrictedFlingOn = unrestrictedFlingOn,
            flingForce = flingForce, flingHeavy = flingHeavy, flingStep = flingStep,
            flingMethod = flingMethod, flingProfile = flingProfile, v3Power = v3Power, v3Spin = v3Spin, spinIdx = spinIdx,
            aimbotOn = aimbotOn, aimbotRange = aimbotRange, lockTargetOn = lockTargetOn,
            pickedTargetName = pickedTargetName, frontDistance = frontDistance,
            carryMethod = carryMethod, carrySpeed = carrySpeed, carryWalkMode = carryWalkMode,
            antiAfkOn = antiAfkOn, antiFallDmgOn = antiFallDmgOn, standBundle1518On = standBundle1518On,
            fastJoinOn = fastJoinOn, lowLatencyOn = lowLatencyOn,
            leadMs = leadMs, earlyLeadOn = earlyLeadOn, earlyLeadStuds = earlyLeadStuds,
            attackModeOn = attackModeOn, selectedTool = selectedTool, pilotShiftLock = pilotShiftLock,
        }
        pcall(function() writefile(STATE_FILE, HS:JSONEncode(payload)) end)
    end

    local pilotBound = false
    local savedOwnerCam = {}
    local savedOwnerChar = {}
    local hiddenAltParts = {}
    local lastStream = 0
    local camPitch = 0.12
    local lastTouchPos = nil
    local ghostFx = {}
    local extShiftlockWasHidden = false

    local function setExternalShiftlockSuppressed(suppressed)
        local bridge = ENV.StandShiftlockBridge
        if suppressed then
            if extShiftlockWasHidden then return end
            extShiftlockWasHidden = true
            if bridge and type(bridge.suppress) == "function" then
                pcall(bridge.suppress, true)
            end
            for _, parent in ipairs({game:GetService("CoreGui"), lp:FindFirstChild("PlayerGui")}) do
                local g = parent and parent:FindFirstChild("MobileShiftlockGUI")
                if g and g:IsA("ScreenGui") then g.Enabled = false end
            end
        else
            if not extShiftlockWasHidden then return end
            extShiftlockWasHidden = false
            if bridge and type(bridge.suppress) == "function" then
                pcall(bridge.suppress, false)
            end
            for _, parent in ipairs({game:GetService("CoreGui"), lp:FindFirstChild("PlayerGui")}) do
                local g = parent and parent:FindFirstChild("MobileShiftlockGUI")
                if g and g:IsA("ScreenGui") then g.Enabled = true end
            end
        end
    end

    local function getCam() return workspace.CurrentCamera or workspace:FindFirstChildOfClass("Camera") end
    local function clearGhostFx() for _, o in ipairs(ghostFx) do pcall(function() o:Destroy() end) end table.clear(ghostFx) end
    local function restoreAltParts() for p in pairs(hiddenAltParts) do if p and p.Parent then pcall(function() p.LocalTransparencyModifier = 0 end) end end table.clear(hiddenAltParts) end
    local function setOwnerAnchored(freeze)
        local c = lp.Character local hrp = c and c:FindFirstChild("HumanoidRootPart") local hum = c and c:FindFirstChildOfClass("Humanoid")
        if freeze then
            if savedOwnerChar.walk == nil and hum then savedOwnerChar.walk = hum.WalkSpeed savedOwnerChar.jump = hum.JumpPower savedOwnerChar.auto = hum.AutoRotate end
            if hrp then hrp.AssemblyLinearVelocity = Vector3.zero hrp.AssemblyAngularVelocity = Vector3.zero hrp.Anchored = true end
            if hum then hum.WalkSpeed = 0.001 hum.JumpPower = 0 hum.AutoRotate = false end
        else
            if hrp then hrp.Anchored = false end
            if hum then
                if savedOwnerChar.walk ~= nil then hum.WalkSpeed = savedOwnerChar.walk end
                if savedOwnerChar.jump ~= nil then hum.JumpPower = savedOwnerChar.jump end
                if savedOwnerChar.auto ~= nil then hum.AutoRotate = savedOwnerChar.auto end
            end
            savedOwnerChar = {}
        end
    end
    local function applyShiftLockMouse(enable)
        pcall(function()
            if enable and isPilotActive() and pilotShiftLock then UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
            elseif UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then UIS.MouseBehavior = Enum.MouseBehavior.Default end
        end)
    end

    UIS.InputChanged:Connect(function(inp, gp)
        if inp.UserInputType == Enum.UserInputType.Touch then
            activeTouches[inp] = inp.Position
            lastPinchDist = nil
        end
        if not pilotBound or not isPilotActive() then return end
        if inp.UserInputType == Enum.UserInputType.MouseWheel then
            pilotZoom = math.clamp(pilotZoom - inp.Position.Z * 2.2, 0.5, 45)
        elseif inp.UserInputType == Enum.UserInputType.MouseMovement then
            pilotYaw = pilotYaw - inp.Delta.X * 0.0045
            camPitch = math.clamp(camPitch + inp.Delta.Y * 0.0045, -1.25, 1.25)
        elseif inp.UserInputType == Enum.UserInputType.Touch and not gp then
            if lastTouchPos then
                local d = inp.Position - lastTouchPos
                pilotYaw = pilotYaw - d.X * 0.0075
                camPitch = math.clamp(camPitch + d.Y * 0.0065, -1.25, 1.25)
            end
            lastTouchPos = inp.Position
        end
    end)

    UIS.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.Touch then
            activeTouches[inp] = nil
            lastPinchDist = nil
            lastTouchPos = nil
        end
    end)

    local function findAltChar()
        local altPlr = Players:FindFirstChild(ALT)
        if altPlr and altPlr.Character then return altPlr.Character end
        for _, plr in ipairs(Players:GetPlayers()) do
            if string.lower(plr.Name) == string.lower(ALT) and plr.Character then return plr.Character end
        end
        return workspace:FindFirstChild(ALT)
    end

    local function forceCamToAlt(cam)
        if not cam then return end
        local char = findAltChar()
        local head = char and char:FindFirstChild("Head")
        local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not (char and (head or root) and hum) then return end
        if head and os.clock() - lastStream > 1 then
            lastStream = os.clock()
            local pos = head.Position
            task.spawn(function() pcall(function() lp:RequestStreamAroundAsync(pos) end) end)
        end
        clearGhostFx()
        cam.CameraType = Enum.CameraType.Scriptable
        cam.CameraSubject = hum
        local focusPos = (head and head.Position or root.Position) + Vector3.new(0, 0.8, 0)
        local yawCF = CFrame.Angles(0, pilotYaw, 0)
        local pitchCF = CFrame.Angles(-camPitch, 0, 0)
        local lookDir = (yawCF * pitchCF).LookVector
        local shoulderOffset = pilotShiftLock and (yawCF.RightVector * 1.45 + Vector3.new(0, 0.45, 0)) or Vector3.zero
        local dist = math.clamp(pilotZoom, 0.5, 45)
        local desiredPos = focusPos + shoulderOffset - lookDir * dist
        if dist > 2.5 then
            local rp = RaycastParams.new()
            rp.FilterType = Enum.RaycastFilterType.Exclude
            local ex = {char}
            if lp.Character then ex[#ex + 1] = lp.Character end
            rp.FilterDescendantsInstances = ex
            local hit = workspace:Raycast(focusPos, desiredPos - focusPos, rp)
            if hit then
                desiredPos = hit.Position + lookDir * 0.6
            end
        end
        cam.CFrame = CFrame.lookAt(desiredPos, focusPos + shoulderOffset + lookDir * 2)
        local fade = (dist <= 1.8) and 1 or 0
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then
                d.LocalTransparencyModifier = fade
                hiddenAltParts[d] = (fade == 1) or nil
            end
        end
    end

    local function pilotRenderStep()
        if not alive() then return end
        local cam = getCam() if not cam or not pilotBound then return end
        applyShiftLockMouse(pilotShiftLock)
        forceCamToAlt(cam)
    end

    local wasPiloting, returnUntil = false, 0
    local function updateCameraFocus()
        local now = isPilotActive()
        if wasPiloting and not now and standOn and not freezeOn then returnUntil = tick() + 1.8 end
        wasPiloting = now
        local active = now or (standOn and not freezeOn and tick() < returnUntil)
        local cam = getCam()
        if active and not pilotBound then
            pilotBound = true
            pilotZoom = 12
            lastPinchDist = nil
            table.clear(activeTouches)
            setExternalShiftlockSuppressed(true)
            local altChar = findAltChar()
            local altRoot = altChar and altChar:FindFirstChild("HumanoidRootPart")
            local refRoot = altRoot or (lp.Character and lp.Character:FindFirstChild("HumanoidRootPart"))
            if refRoot then local lv = refRoot.CFrame.LookVector pilotYaw = math.atan2(-lv.X, -lv.Z) end
            if cam then
                savedOwnerCam.min = lp.CameraMinZoomDistance
                savedOwnerCam.max = lp.CameraMaxZoomDistance
                savedOwnerCam.mode = lp.CameraMode
                lp.CameraMode = Enum.CameraMode.Classic
                cam.CameraType = Enum.CameraType.Scriptable
                forceCamToAlt(cam)
            end
            pcall(function() RS:UnbindFromRenderStep("StandPilotCam") end)
            RS:BindToRenderStep("StandPilotCam", Enum.RenderPriority.Camera.Value + 40, pilotRenderStep)
        elseif active and pilotBound then
            if cam then forceCamToAlt(cam) end
        elseif not active and pilotBound then
            pilotBound = false setExternalShiftlockSuppressed(false) lastTouchPos = nil lastPinchDist = nil table.clear(activeTouches)
            pcall(function() RS:UnbindFromRenderStep("StandPilotCam") end)
            pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.Default end)
            restoreAltParts() clearGhostFx() setOwnerAnchored(false)
            if cam then local myHum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") cam.CameraType = Enum.CameraType.Custom if myHum then cam.CameraSubject = myHum end if savedOwnerCam.max then lp.CameraMaxZoomDistance = math.max(savedOwnerCam.max, savedOwnerCam.min or 0.5) end if savedOwnerCam.min then lp.CameraMinZoomDistance = savedOwnerCam.min end if savedOwnerCam.max then lp.CameraMaxZoomDistance = savedOwnerCam.max end if savedOwnerCam.mode then lp.CameraMode = savedOwnerCam.mode end end
            savedOwnerCam = {}
        end
    end

    local cameraConn = RS.RenderStepped:Connect(function()
        if not alive() then cameraConn:Disconnect() setExternalShiftlockSuppressed(false) if pilotBound then pcall(function() RS:UnbindFromRenderStep("StandPilotCam") end) end pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.Default end) restoreAltParts() clearGhostFx() setOwnerAnchored(false) return end
        updateCameraFocus()
        if pilotBound then local cam = getCam() if cam then forceCamToAlt(cam) end end
        if atkDock.Visible then local anchor = lockGroup.Visible and lockGroup or g1 local lx = anchor.AbsolutePosition.X local ly = anchor.AbsolutePosition.Y + anchor.AbsoluteSize.Y + 8 atkDock.Position = UDim2.new(0, math.max(6, lx - 170), 0, ly) end
    end)

    local panel = Instance.new("TextButton") panel.Position, panel.Size = UDim2.new(0, 10, 0, 60), UDim2.new(0, 355, 0, 198)
    panel.BackgroundColor3, panel.BackgroundTransparency = Color3.new(0, 0, 0), 0.35 panel.TextColor3, panel.TextSize, panel.Font = Color3.new(1, 1, 1), 13, Enum.Font.Code
    panel.TextWrapped, panel.TextXAlignment, panel.TextYAlignment = true, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
    panel.AutoButtonColor, panel.Text, panel.ZIndex, panel.Parent = false, "", 10, gui Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 6)
    panel.Activated:Connect(function() collapsed = not collapsed if saveState then saveState() end end)

    local function age(t) return t == 0 and "-" or (math.floor(tick() - t) .. "sn once") end
    local function altIsR6() return S.altInfo ~= nil and S.altInfo.rig == "R6" end
    local function currentSpin() return SPIN_MODES[spinIdx] or "null_fall" end
    local function verStatusLine()
        local altVer = S.altInfo and tostring(S.altInfo.v or "") or ""
        if altVer == "" then return "Surum: " .. SCRIPT_VER .. " | Yan: -" end
        if parseVerRev(altVer) < parseVerRev(SCRIPT_VER) then
            return "Surum: ESKI (" .. altVer .. " -> " .. SCRIPT_VER .. ", oto rejoin)"
        end
        return "Surum: GUNCEL (" .. SCRIPT_VER .. ")"
    end

    panelText = function()
        local altPing = (S.altInfo and tonumber(S.altInfo.ping)) or 0
        local pCnt = (S.altInfo and tonumber(S.altInfo.players)) or 0
        local pMax = (S.altInfo and tonumber(S.altInfo.maxPlayers)) or 0
        local fullTag = (pMax > 0 and pCnt >= pMax) and " [DOLU]" or ((pMax > 0) and " [BOSLUK]" or "")
        local l1 = "Gonderim: " .. (failed and "HATA" or (S.lastSend > 0 and ("OK " .. S.ping .. "/" .. altPing .. "ms +" .. leadMs .. "ms") or "bekliyor"))
        local l2 = "Sunucu bilgisi: " .. (S.joinOk == nil and "bekliyor" or (S.joinOk and ("OK, " .. age(S.lastJoin)) or "HATA")) .. (fastJoinOn and " [0.1s]" or "")
        local l3 = "Oyuncu: " .. (pMax > 0 and (pCnt .. "/" .. pMax .. fullTag) or "bekliyor")
        local altOn = S.altChange > 0 and tick() - S.altChange < 9
        local l4 = altOn and S.altInfo and ("Yan hesap: BAGLI (" .. tostring(S.altInfo.rig) .. ")") or "Yan hesap: YOK"
        local l5 = "Freeze: " .. (freezeOn and "ACIK" or "kapali") .. " | SL: " .. (pilotShiftLock and "ACIK" or "KAPALI") .. " | Hedef: " .. (pickedTargetName ~= "" and pickedTargetName or "-")
        local l6 = "AFK: " .. (antiAfkOn and "ACIK" or "KAPALI") .. " | Fall: " .. (antiFallDmgOn and "ACIK" or "KAPALI") .. " | 1518: " .. (standBundle1518On and "R15" or "KAPALI")
        return l1 .. "\n" .. l2 .. "\n" .. l3 .. "\n" .. l4 .. "\n" .. l5 .. "\n" .. l6 .. "\n" .. verStatusLine()
    end

    local function setRowVisual(key, state) local cb = eyeCallbacks[key] if cb then cb(state and "ACIK" or "KAPALI", state and ON_COLOR or OFF_COLOR) end end
    local function refreshSettings()
        settingsFrame.Visible = settingsOpen gearBtn.BackgroundColor3 = settingsOpen and Color3.fromRGB(60, 140, 255) or Color3.fromRGB(30, 100, 220)
        hideLocksBtn.Text = hideLocks and "GIZLI" or "GORUNUR" hideLocksBtn.BackgroundColor3 = hideLocks and ON_COLOR or OFF_COLOR
        setRowVisual("fling", flingOn) setRowVisual("unrestricted", unrestrictedFlingOn) setRowVisual("aimbot", aimbotOn) setRowVisual("lock", lockTargetOn) setRowVisual("carrywalk", carryWalkMode)
        setRowVisual("antiafk", antiAfkOn) setRowVisual("antifall", antiFallDmgOn) setRowVisual("standbundle", standBundle1518On) setRowVisual("fastjoin", fastJoinOn) setRowVisual("lowlat", lowLatencyOn) setRowVisual("earlylead", earlyLeadOn) setRowVisual("attack", attackModeOn)
        pickRowBtn.Text = pickingTarget and "SEC..." or (pickedTargetName ~= "" and pickedTargetName or "SEC")
        pickRowBtn.BackgroundColor3 = (pickedTargetName ~= "") and ON_COLOR or Color3.fromRGB(55, 95, 155)
        flingModeBtn.Text = (flingMethod == "v3") and "V3 FLING" or ((flingMethod == "iy") and "IY FLING" or "OLD METHOD")
        flingModeBtn.BackgroundColor3 = (flingMethod == "v3") and Color3.fromRGB(95, 65, 205) or ((flingMethod == "iy") and Color3.fromRGB(0, 145, 115) or Color3.fromRGB(0, 110, 160))
        if forceLbl then
            forceLbl.Text = (flingMethod == "v3") and "FLING (V3 GUC / -10 / +10 / adim)" or "Fling (klavye / -10 / +10 / adim)"
        end
        if heavyLbl then
            heavyLbl.Text = (flingMethod == "v3") and "DONUS (V3 Spin)" or "HEAVY (yogunluk)"
        end
        flingProfileBtn.Text = (flingProfile == "impulse") and "IMPULSE RAM" or "SPIN RAM"
        spinModeBtn.Text = string.upper(currentSpin())
        carryMethodBtn.Text = (carryMethod == "sync") and "SYNC (YATAY)" or "NORMAL (YATAY)"
        carryMethodBtn.BackgroundColor3 = (carryMethod == "sync") and Color3.fromRGB(0, 155, 130) or Color3.fromRGB(40, 110, 175)
        syncFloats() syncPickBtn()
        if not settingsOpen then return end
        showAimRange(false) showDistance(false) showHeavy(false) showCarrySpeed(false) showLead(false) showEarlyStuds(false)
    end
    refresh = function()
        standBtn.BackgroundColor3 = standOn and ON_COLOR or OFF_COLOR standBtn.Text = failed and "HATA" or "Stand"
        lockMain.Text = lockedMain and "🔒" or "🔓" lockMain.Visible = not hideLocks lockGroup.Text = lockedGroup and "🔒" or "🔓"
        for _, b in ipairs(grp) do b.Visible = standOn end
        if btns.kick then btns.kick.Visible = standOn and not altIsR6() end
        if btns.pilot then btns.pilot.Visible = standOn end if btns.carry then btns.carry.Visible = standOn end
        if btns.freeze then btns.freeze.Visible = standOn end
        shiftLockBtn.Visible = standOn and piloting
        shiftLockBtn.Text = pilotShiftLock and "SL:ON" or "SL:OFF"
        shiftLockBtn.BackgroundColor3 = pilotShiftLock and Color3.fromRGB(220, 140, 20) or OFF_COLOR
        carryCtrlGroup.Visible = standOn and carryOn and not freezeOn
        lockGroup.Visible = standOn and not hideLocks atkDock.Visible = standOn and attackModeOn
        attackBtn.BackgroundColor3 = attackActive and ON_COLOR or OFF_COLOR
        invHeader.Text = invCollapsed and "Envanter [+]" or "Envanter [-]" invScroll.Visible = not invCollapsed
        invBox.Size = invCollapsed and UDim2.new(1, 0, 0, 36) or UDim2.new(1, 0, 0, 194)
        for k, b in pairs(btns) do
            if k == "emote" then b.BackgroundColor3 = mimicOn and ON_COLOR or OFF_COLOR
            elseif k == "pilot" then b.BackgroundColor3 = piloting and ON_COLOR or OFF_COLOR
            elseif k == "carry" then b.BackgroundColor3 = carryOn and ON_COLOR or OFF_COLOR
            elseif k == "freeze" then b.BackgroundColor3 = freezeOn and Color3.fromRGB(40, 165, 255) or OFF_COLOR
            elseif k ~= "punch" then b.BackgroundColor3 = (mode == k) and ON_COLOR or OFF_COLOR end
        end
        updateCameraFocus()
        panel.Size = collapsed and UDim2.new(0, 28, 0, 28) or UDim2.new(0, 355, 0, 198)
        panel.Text = collapsed and "i" or panelText() panel.TextXAlignment = collapsed and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
        refreshSettings()
    end

    local function setMode(m) mode = (mode == m) and "none" or m refresh() end
    local function isGroupLocked() return lockedGroup end
    makeDraggable(standBtn, g1, function() return lockedMain end, function() standOn = not standOn if not standOn then mode, piloting, carryOn, carryAdjusting, mimicOn, emoteSig, emoteMsg, attackActive, freezeOn, pickingTarget = "none", false, false, false, false, "", "kapali", false, false, false end refresh() end, "g1")
    bindTap(lockMain, function() lockedMain = not lockedMain refresh() saveState() end)
    bindTap(gearBtn, function() settingsOpen = not settingsOpen refresh() end)
    makeDraggable(sTitle, settingsFrame, function() return false end, function() end, "settingsFrame")
    bindTap(hideLocksBtn, function() hideLocks = not hideLocks refresh() saveState() end)
    bindTap(flingModeBtn, function()
        flingMethod = (flingMethod == "old") and "iy" or ((flingMethod == "iy") and "v3" or "old")
        if flingMethod == "v3" and flingHeavy == 400 then flingHeavy = 10000 v3Spin = 10000 end
        sent = nil refresh() saveState()
    end)
    bindTap(flingProfileBtn, function() flingProfile = (flingProfile == "impulse") and "spin_ram" or "impulse" sent = nil refresh() saveState() end)
    bindTap(spinModeBtn, function() spinIdx = (spinIdx % #SPIN_MODES) + 1 sent = nil refresh() saveState() end)
    bindTap(carryMethodBtn, function() carryMethod = (carryMethod == "normal") and "sync" or "normal" sent = nil refresh() saveState() end)
    bindTap(leadDefaultBtn, function() leadMs = 120 sent = nil refreshSettings() saveState() end)
    bindTap(attackBtn, function() attackActive = not attackActive sent = nil refresh() end)
    bindTap(invHeader, function() invCollapsed = not invCollapsed refresh() saveState() end)
    bindTap(jumpBtn, function() jumpId = tostring(math.floor(tick() * 1000)) end)
    bindTap(resetBtn, function() resetPulse = resetPulse + 1 sent = nil resetBtn.Text = "Reset Gonderildi" task.delay(0.8, function() if resetBtn then resetBtn.Text = "Reset (Yan Hesap)" end end) end)
    bindTap(clearSaveBtn, function()
        pcall(function() if delfile and isfile and isfile(STATE_FILE) then delfile(STATE_FILE) end end)
        savedPos = {} floatVis = {} lockedMain = false lockedGroup = false hideLocks = false collapsed = false invCollapsed = false unrestrictedFlingOn = false pickedTargetName = "" frontDistance = 4 pilotShiftLock = false antiFallDmgOn = false standBundle1518On = false
        g1.Position = UDim2.new(1, -210, 0.18, 0) lockGroup.Position = UDim2.new(1, -188, 0.25, 0) settingsFrame.Position = UDim2.new(0.5, -170, 0.18, 0)
        for _, d in ipairs(defs) do if btns[d[1]] then btns[d[1]].Position = UDim2.new(1, -134, d[3], 0) end end
        freezeBtn.Position = UDim2.new(1, -134, 0.68, 0) shiftLockBtn.Position = UDim2.new(1, -210, 0.55, 3)
        local idx = 0 for k, b in pairs(floatBtns) do b.Position = UDim2.new(0, 16, 0.35 + (idx * 0.07), 0) idx = idx + 1 end
        refresh() clearSaveBtn.Text = "Kayit Silindi" task.delay(0.9, function() if clearSaveBtn then clearSaveBtn.Text = "Kaydi Sifirla (Tus & Ayar)" end end)
    end)
    bindTap(rejoinBtn, function()
        saveState() rejoinBtn.Text = "Stand Rejoin Gonderiliyor..." ENV.StandQueueArmed = false armTeleportReload() standRejoinSeq = math.floor(tick() * 1000)
        pcall(req, { Url = JOIN_ENDPOINT, Method = "PUT", Headers = {["Content-Type"] = "application/json"}, Body = HS:JSONEncode({p = game.PlaceId, j = game.JobId, fj = true, ll = lowLatencyOn, lead = leadMs, ping = S.ping, t = os.clock(), rj = standRejoinSeq, tv = SCRIPT_VER, vs = verSyncSeq, v = SCRIPT_VER}) })
        task.delay(0.35, function() teleportSameServer(game.PlaceId, game.JobId) end)
    end)

    local function bindHoldOffset(btn, delta)
        local held, tok = false, 0
        btn.InputBegan:Connect(function(inp)
            if inp.UserInputType ~= Enum.UserInputType.Touch and inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
            held = true tok = tok + 1 local myTok = tok carryAdjusting = true
            task.spawn(function() while held and tok == myTok and alive() do carryOffsetY = math.clamp(carryOffsetY + delta, -8, 12) sent = nil refresh() task.wait(0.06) end end)
        end)
        btn.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then held = false tok = tok + 1 carryAdjusting = false sent = nil refresh() end
        end)
    end
    bindHoldOffset(carryUpBtn, 0.25)
    bindHoldOffset(carryDownBtn, -0.25)

    makeDraggable(btns.barrage, btns.barrage, isGroupLocked, function() setMode("barrage") end, "btn_barrage")
    makeDraggable(btns.kick, btns.kick, isGroupLocked, function() setMode("kick") end, "btn_kick")
    makeDraggable(btns.block, btns.block, isGroupLocked, function() setMode("block") end, "btn_block")
    makeDraggable(btns.punch, btns.punch, isGroupLocked, function() punchId = tostring(math.floor(tick() * 1000)) punchWindowUntil = tick() + 1.1 sent = nil btns.punch.BackgroundColor3 = ON_COLOR task.delay(0.3, refresh) end, "btn_punch")
    makeDraggable(btns.emote, btns.emote, isGroupLocked, function() toggleMimic() refresh() end, "btn_emote")
    makeDraggable(btns.pilot, btns.pilot, isGroupLocked, function() if not standOn then return end piloting = not piloting if piloting then carryOn = false carryAdjusting = false end sent = nil refresh() end, "btn_pilot")
    makeDraggable(shiftLockBtn, shiftLockBtn, isGroupLocked, function() pilotShiftLock = not pilotShiftLock applyShiftLockMouse(pilotShiftLock) sent = nil refresh() saveState() end, "btn_shiftlock")
    makeDraggable(btns.carry, btns.carry, isGroupLocked, function() if not standOn then return end carryOn = not carryOn if carryOn then piloting = false carryAdjusting = false carryOffsetY = 0 end sent = nil refresh() end, "btn_carry")
    makeDraggable(freezeBtn, freezeBtn, isGroupLocked, function() if not standOn then return end freezeOn = not freezeOn sent = nil refresh() end, "btn_freeze")
    makeDraggable(lockGroup, lockGroup, isGroupLocked, function() lockedGroup = not lockedGroup refresh() saveState() end, "lockGroup")

    task.spawn(function() while alive() do task.wait(0.8) refresh() end end)
    refresh() rebuildInventory()

    local lastJoinSend = 0
    task.spawn(function()
        while alive() do
            local interval = fastJoinOn and 0.1 or 10
            local altVer = S.altInfo and tostring(S.altInfo.v or "") or ""
            local altOutdated = (altVer ~= "" and parseVerRev(altVer) < parseVerRev(SCRIPT_VER))
            local needVerPublish = altOutdated and (lastPublishedAltVer ~= altVer)
            if needVerPublish then lastPublishedAltVer = altVer verSyncSeq = math.floor(tick() * 1000) end
            if tick() - lastJoinSend >= interval or needVerPublish then
                lastJoinSend = tick()
                local ok, r = pcall(req, { Url = JOIN_ENDPOINT, Method = "PUT", Headers = {["Content-Type"] = "application/json"}, Body = HS:JSONEncode({p = game.PlaceId, j = game.JobId, fj = fastJoinOn, ll = lowLatencyOn, lead = leadMs, ping = S.ping, t = os.clock(), rj = standRejoinSeq, tv = SCRIPT_VER, vs = verSyncSeq, v = SCRIPT_VER}) })
                S.joinOk = (ok and r and r.StatusCode == 200) if S.joinOk then S.lastJoin = tick() end
            end
            task.wait(0.08)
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
                    S.altInfo = d if toolsChanged then rebuildInventory() end
                end
            end
            task.wait(lowLatencyOn and 1.5 or 3)
        end
    end)
end

local function runAlt()
    local ENV = (getgenv and getgenv()) or _G
    ENV.StandAltGen = (ENV.StandAltGen or 0) + 1
    local GEN = ENV.StandAltGen
    local function alive() return ENV.StandAltGen == GEN end
    local AUTO_JOIN = true

    local IDS = { R15 = {barrage = 79580534974296, kick = 107652660092239, idle = 98353973763565, punch = 129850328316768, block = 118877657964595}, R6 = {barrage = 126753849, idle = 126753849, punch = 204062532, block = 33169583} }
    local SPEEDS = { R15 = {kick = 2, barrage = 2}, R6 = {barrage = 10} }
    local FREEZE_AFTER = { R6 = {idle = 0.2, block = 0.2}, R15 = {block = 0.2} }
    local IDLE_OFFSET = CFrame.new(2.5, 1.5, 3)
    local SKY_HOLD_CFRAME = CFrame.new(31337, 30000, 31337)

    local on, mode, punching = false, "none", false
    local freezeOn = false
    local punchWindowUntil = 0
    local lastPunch, lastN, lastC, lastReset = nil, -1, nil, nil
    local emoteNote = ""
    local flingOn, unrestrictedFlingOn, flingForce, flingHeavy, aimbotOn, aimbotRange, lockTargetOn, punchActiveCmd = false, false, 100, 10000, false, 7, false, false
    local pickedTargetName, lockedTargetName = "", nil
    local frontDistance = 4
    local flingMethod, flingProfile, spinMode = "old", "spin_ram", "null_fall"
    local v3Power, v3Spin = 10000, 10000
    local v3Flip = 1
    local lastSafeCF = nil
    local piloting, carryOn = false, false
    local carryMethod, carryOffsetY, carrySpeed, carryWalkMode, carryAdjusting = "normal", 0, 24, true, false
    local altAntiAfkOn = false
    local antiFallDmgOn = false
    local standBundle1518On = false
    local fallGuardBusy = false
    local lowLatencyOn, leadMs = true, 120
    local earlyLeadOn, earlyLeadStuds = false, 12
    local altPing = 0
    local ownerVel = {vx = 0, vy = 0, vz = 0, mx = 0, mz = 0, ping = 0, effPing = 0, leadMs = 120}
    local pilotCtrl, lastPilotJumpPulse = nil, nil
    local pilotPhase, pilotSince, pilotExitDir = nil, 0, Vector3.zero
    local pilotChar, pilotNoclip, pilotCollide = nil, nil, {}
    local equippedName, attackActive, lastAtkPulse = "", false, nil

    hookAntiAfk(function() return altAntiAfkOn end, alive)

    local function protectChar(char)
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            pcall(function()
                hum.MaxHealth = 100
                if hum.Health < 100 then hum.Health = 100 end
                hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
                if hum.SeatPart or hum.Sit then hum.Sit = false end
            end)
        end
    end

    local function myRig() local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") if not hum then return nil end return (hum.RigType == Enum.HumanoidRigType.R6) and "R6" or "R15" end

    local bundleTrack = nil
    local function syncBundle1518()
        if not standBundle1518On or myRig() ~= "R15" then
            if bundleTrack then pcall(function() bundleTrack:Stop(0.1) end) bundleTrack = nil end
            return
        end
        local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
        local animator = hum and hum:FindFirstChildOfClass("Animator")
        if not animator or bundleTrack then return end
        pcall(function()
            local anim = Instance.new("Animation")
            anim.AnimationId = "rbxassetid://" .. STAND_BUNDLE_ID
            local tr = animator:LoadAnimation(anim)
            tr.Priority = Enum.AnimationPriority.Idle
            tr.Looped = true
            tr:Play(0.15)
            bundleTrack = tr
        end)
    end

    local altNoFallConn, altNoFallCharConn, altHpConn, altDiedConn = nil, nil, nil, nil
    local fallHbConn, fallCharConn = nil, nil

    local function attachAltNoFall(char)
        if altNoFallConn then altNoFallConn:Disconnect() altNoFallConn = nil end
        if altHpConn then altHpConn:Disconnect() altHpConn = nil end
        if altDiedConn then altDiedConn:Disconnect() altDiedConn = nil end
        if not char then return end
        protectChar(char)
        local root = char:WaitForChild("HumanoidRootPart", 5)
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not root then return end
        if hum then
            local function restoreLife()
                if not alive() then return end
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
                    hum.MaxHealth = 100
                    hum.Health = 100
                    if root and root.Parent and (flingMethod ~= "v3" or not flingOn) then
                        root.AssemblyLinearVelocity = Vector3.zero
                        root.AssemblyAngularVelocity = Vector3.zero
                        if lastSafeCF then root.CFrame = lastSafeCF end
                    end
                end)
            end
            altHpConn = hum.HealthChanged:Connect(function(hp)
                if hp < 100 then restoreLife() end
            end)
            altDiedConn = hum.Died:Connect(restoreLife)
        end
        altNoFallConn = RS.Heartbeat:Connect(function()
            if not alive() or not root or not root.Parent then
                if altNoFallConn then altNoFallConn:Disconnect() altNoFallConn = nil end
                return
            end
            protectChar(char)
            local vMag = root.AssemblyLinearVelocity.Magnitude
            local avMag = root.AssemblyAngularVelocity.Magnitude
            if vMag < 250 and avMag < 120 and not root.Anchored then
                lastSafeCF = root.CFrame
            elseif flingMethod ~= "v3" or not flingOn then
                root.AssemblyLinearVelocity = Vector3.zero
                root.AssemblyAngularVelocity = Vector3.zero
                if lastSafeCF then root.CFrame = lastSafeCF end
            end
        end)
    end
    attachAltNoFall(lp.Character)
    altNoFallCharConn = lp.CharacterAdded:Connect(attachAltNoFall)

    local function bindAntiFall(char)
        if fallHbConn then fallHbConn:Disconnect() fallHbConn = nil end
        if not char then return end
        local root = char:WaitForChild("HumanoidRootPart", 5)
        if not root then return end
        fallHbConn = RS.Heartbeat:Connect(function()
            if not alive() then if fallHbConn then fallHbConn:Disconnect() fallHbConn = nil end return end
            if not antiFallDmgOn or freezeOn or fallGuardBusy or flingMethod == "v3" then return end
            if not root.Parent or root.Anchored then return end
            fallGuardBusy = true
            local prevVel = root.AssemblyLinearVelocity
            root.AssemblyLinearVelocity = Vector3.zero
            RS.RenderStepped:Wait()
            if root.Parent and not root.Anchored and antiFallDmgOn and not freezeOn then root.AssemblyLinearVelocity = prevVel end
            fallGuardBusy = false
        end)
    end
    bindAntiFall(lp.Character)
    fallCharConn = lp.CharacterAdded:Connect(bindAntiFall)

    local resolved, resolvedAll = {R15 = {}, R6 = {}}, false
    task.spawn(function()
        for rig, set in pairs(IDS) do for name, id in pairs(set) do
            local animId = "rbxassetid://" .. id
            pcall(function() local objs = game:GetObjects(animId) local o = objs and objs[1] if o then if o:IsA("Animation") then animId = o.AnimationId else local a = o:FindFirstChildWhichIsA("Animation", true) if a then animId = a.AnimationId end end end end)
            resolved[rig][name] = animId
        end end
        resolvedAll = true
    end)

    local mimicEnabled, lastMimicData, mimicTracks = false, nil, {}
    local function stopEmote() for _, tr in pairs(mimicTracks) do pcall(function() tr:Stop(0.1) end) task.delay(0.3, function() pcall(function() tr:Destroy() end) end) end mimicTracks = {} end
    local function applyMimicFrame(e)
        local char = lp.Character local hum = char and char:FindFirstChildOfClass("Humanoid") local animator = hum and hum:FindFirstChildOfClass("Animator")
        if not animator or type(e) ~= "table" then return end
        if type(e.ids) == "table" then
            local activeMap = {}
            for i, id in ipairs(e.ids) do activeMap[id] = true local tr = mimicTracks[id]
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
        loadingTracks = true for _, t in pairs(tracks) do pcall(function() t:Stop(0) end) end tracks = {} stopEmote() bundleTrack = nil
        for name, aid in pairs(resolved[rig] or {}) do local a = Instance.new("Animation") a.AnimationId = aid local ok, tr = pcall(function() return animator:LoadAnimation(a) end) if ok and tr then tr.Priority = Enum.AnimationPriority.Action4 tr.Looped = (name ~= "punch") tracks[name] = tr end end
        trackChar, trackRig, loadingTracks = char, rig, false
        syncBundle1518()
    end
    local function speedOf(name) local t = SPEEDS[trackRig or "R15"] return (t and t[name]) or 1 end
    local freezeToken = {}
    local function playTrack(name, tr)
        local rig = trackRig or "R15" tr:Play(0.1, 1, speedOf(name)) local after = FREEZE_AFTER[rig] and FREEZE_AFTER[rig][name]
        if after then freezeToken[name] = (freezeToken[name] or 0) + 1 local tok = freezeToken[name] task.delay(after, function() if freezeToken[name] == tok and tr.IsPlaying then local pos = tr.TimePosition pcall(function() tr:AdjustSpeed(0) tr.TimePosition = pos end) end end) end
    end
    local function desired() if not on or freezeOn then return nil end if pilotPhase and mode == "none" then return nil end if mode == "barrage" then return "barrage" end if mode == "kick" and tracks.kick then return "kick" end if mode == "block" then return "block" end if mimicEnabled then return nil end return "idle" end
    local function syncAnims()
        if resolvedAll and lp.Character then local rig = myRig() if rig and (lp.Character ~= trackChar or trackRig ~= rig or not next(tracks)) then pcall(loadTracks, rig) end end
        syncBundle1518()
        if mimicEnabled and on and not freezeOn and mode == "none" and not punching and lastMimicData then applyMimicFrame(lastMimicData) elseif not mimicEnabled and next(mimicTracks) then stopEmote() end
        if punching then return end local want = desired()
        for name, tr in pairs(tracks) do if name == want then if not tr.IsPlaying then playTrack(name, tr) end elseif tr.IsPlaying then tr:Stop(0.1) end end
    end
    task.spawn(function() while alive() do task.wait(0.08) syncAnims() end for _, t in pairs(tracks) do pcall(function() t:Stop(0) end) end stopEmote() end)

    local function doPunch()
        if punching or not on or freezeOn then return end punching = true punchWindowUntil = tick() + 1.1 stopEmote()
        for name, t in pairs(tracks) do if name ~= "punch" and t.IsPlaying then t:Stop(0.05) end end
        local tr = tracks.punch if tr then tr:Play(0.05, 1, speedOf("punch")) local t0 = tick() task.wait(0.3) repeat task.wait(0.03) until not tr.IsPlaying or not on or freezeOn or tick() - t0 > 4 pcall(function() tr:Stop(0.1) end) else task.wait(0.6) end
        punching = false
    end

    local function collectTools() local names, seen = {}, {} local bp = lp:FindFirstChild("Backpack") if bp then for _, it in ipairs(bp:GetChildren()) do if it:IsA("Tool") and not seen[it.Name] then seen[it.Name] = true names[#names + 1] = it.Name end end end if lp.Character then for _, it in ipairs(lp.Character:GetChildren()) do if it:IsA("Tool") and not seen[it.Name] then seen[it.Name] = true names[#names + 1] = it.Name end end end return names end
    local function equipToolByName(name) local char = lp.Character local hum = char and char:FindFirstChildOfClass("Humanoid") local bp = lp:FindFirstChild("Backpack") if not char or not hum then return end if not name or name == "" then pcall(function() hum:UnequipTools() end) return end if char:FindFirstChild(name) then return end local tool = bp and bp:FindFirstChild(name) if tool and tool:IsA("Tool") then pcall(function() hum:EquipTool(tool) end) end end
    local function triggerToolAttack() local tool = lp.Character and lp.Character:FindFirstChildOfClass("Tool") if tool then pcall(function() tool:Activate() end) end end
    local function resetCharacter() local c = lp.Character local hum = c and c:FindFirstChildOfClass("Humanoid") if hum then pcall(function() hum.Health = 0 hum:ChangeState(Enum.HumanoidStateType.Dead) end) end if c then pcall(function() c:BreakJoints() end) end end

    local function isCombatFlingWindow()
        return mode == "barrage" or mode == "kick" or punching or punchActiveCmd or tick() < punchWindowUntil
    end

    local function isFlingWindowActive()
        if not flingOn then return false end
        if unrestrictedFlingOn then return true end
        if not (on and not freezeOn and not piloting and not carryOn) or mimicEnabled then return false end
        return isCombatFlingWindow()
    end

    local function findAimbotTarget(originPos, maxRange)
        if lockTargetOn and pickedTargetName ~= "" then local lpPicked = Players:FindFirstChild(pickedTargetName) local c = lpPicked and lpPicked.Character local hum = c and c:FindFirstChildOfClass("Humanoid") local hrp = c and c:FindFirstChild("HumanoidRootPart") if hum and hum.Health > 0 and hrp then return hrp end end
        if lockTargetOn and lockedTargetName then local lpTarget = Players:FindFirstChild(lockedTargetName) local c = lpTarget and lpTarget.Character local hum = c and c:FindFirstChildOfClass("Humanoid") local hrp = c and c:FindFirstChild("HumanoidRootPart") if hum and hum.Health > 0 and hrp then return hrp end lockedTargetName = nil end
        local bestRoot, bestPlr, bestDist = nil, nil, maxRange
        for _, plr in ipairs(Players:GetPlayers()) do if plr ~= lp and (unrestrictedFlingOn or plr.Name ~= OWNER) then local c = plr.Character local hum = c and c:FindFirstChildOfClass("Humanoid") local hrp = c and c:FindFirstChild("HumanoidRootPart") if hum and hum.Health > 0 and hrp then local d = (hrp.Position - originPos).Magnitude if d < bestDist then bestDist = d bestRoot = hrp bestPlr = plr end end end end
        if lockTargetOn and bestPlr then lockedTargetName = bestPlr.Name end return bestRoot
    end

    local origProps, thrust, angVel, noclipConn, flingEngaged = {}, nil, nil, nil, false
    local savedAutoRotate, spinPhase = nil, 0
    local function getRoot() local c = lp.Character return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso")) end
    local function applyDensity()
        local c = lp.Character if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then
                if origProps[p] == nil then origProps[p] = p.CustomPhysicalProperties or false end
                pcall(function() p.CustomPhysicalProperties = PhysicalProperties.new(100, 0.0, 0.0, 100, 100) end)
            end
        end
    end
    local function restoreDensity() for p, props in pairs(origProps) do if p.Parent then pcall(function() p.CustomPhysicalProperties = props or nil end) end end origProps = {} end
    local function removeThrust() if thrust then thrust:Destroy() thrust = nil end if angVel then angVel:Destroy() angVel = nil end local r = getRoot() if r then for _, c in ipairs(r:GetChildren()) do if (c:IsA("BodyThrust") and c.Name == "NDSIYFling") or (c:IsA("BodyGyro") and c.Name == "NDSShiftLockGyro") or (c:IsA("BodyAngularVelocity") and c.Name == "NDSMaxSpin") then c:Destroy() end end end end
    local function addThrust()
        local r = getRoot() if not r then return end
        removeThrust()
        local pwr = math.max(100, tonumber(flingForce) or 100)
        local spinSpeed = math.clamp(pwr * 85, 18000, 99999)
        angVel = Instance.new("BodyAngularVelocity")
        angVel.Name, angVel.MaxTorque, angVel.AngularVelocity, angVel.P, angVel.Parent = "NDSMaxSpin", Vector3.new(math.huge, math.huge, math.huge), Vector3.new(0, spinSpeed, 0), 125000, r
        thrust = Instance.new("BodyThrust")
        thrust.Name, thrust.Force, thrust.Location, thrust.Parent = "NDSIYFling", Vector3.new(pwr * 95, pwr * 45, pwr * 95), Vector3.zero, r
    end
    local function startFling() if flingEngaged then return end flingEngaged = true local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") if hum then if savedAutoRotate == nil then savedAutoRotate = hum.AutoRotate end hum.AutoRotate = false pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false) end) pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end) end applyDensity() addThrust() if not noclipConn then noclipConn = RS.Stepped:Connect(function() local c = lp.Character if not c then return end for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.CanCollide then p.CanCollide = false end end end) end end
    local function stopFling() if not flingEngaged then return end flingEngaged = false removeThrust() if noclipConn then noclipConn:Disconnect() noclipConn = nil end restoreDensity() local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") if hum then if savedAutoRotate ~= nil then hum.AutoRotate = savedAutoRotate end pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true) end) pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true) end) end savedAutoRotate = nil local r = getRoot() if r then r.AssemblyLinearVelocity = Vector3.zero r.AssemblyAngularVelocity = Vector3.zero end end

    local function applyV3Burst(root, basePos, lookDir)
        v3Flip = v3Flip * -1
        local pwr = math.clamp(tonumber(v3Power) or 10000, 0, 100000)
        local spn = math.clamp(tonumber(v3Spin) or 10000, 0, 100000) * 0.75
        local dir = (lookDir and lookDir.Magnitude > 0.05) and lookDir.Unit or Vector3.new(1, 0, 0)
        root.AssemblyLinearVelocity = Vector3.new(pwr * v3Flip, pwr * 0.45 * v3Flip, pwr * v3Flip)
        root.AssemblyAngularVelocity = Vector3.new(0, spn * v3Flip, 0)
        pcall(function()
            root:ApplyImpulse(dir * math.clamp(pwr * 80, 12000, 250000) + Vector3.new(0, math.clamp(pwr * 35, 6000, 120000), 0))
        end)
        local target = findAimbotTarget(basePos, unrestrictedFlingOn and math.huge or math.max(aimbotRange, 10))
        if target and target:IsA("BasePart") and not target.Anchored then
            local tDir = (target.Position - basePos)
            tDir = tDir.Magnitude > 0.05 and tDir.Unit or dir
            pcall(function()
                target:ApplyImpulse(tDir * math.clamp(pwr * 140, 20000, 350000) + Vector3.new(0, 45000, 0))
            end)
        end
    end

    local burstBusy, burstNextHit = false, 0
    local cachedNpcs, cachedParts, lastWorldScan = {}, {}, 0
    local function scanWorldTargets()
        local npcList, partList = {}, {}
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("Humanoid") and d.Health > 0 then
                local model = d.Parent
                if model and model ~= lp.Character and not Players:GetPlayerFromCharacter(model) then
                    local r = model:FindFirstChild("HumanoidRootPart")
                    if r then npcList[#npcList + 1] = r end
                end
            elseif d:IsA("BasePart") and not d.Anchored and d.Size.Magnitude >= 1.5 then
                local model = d:FindFirstAncestorOfClass("Model")
                if not (model and Players:GetPlayerFromCharacter(model)) and not d:IsDescendantOf(lp.Character or workspace) then
                    partList[#partList + 1] = d
                end
            end
        end
        cachedNpcs = npcList
        cachedParts = partList
    end

    local function findBurstTarget(hrp, range, unrestricted)
        local best, bestDist = nil, unrestricted and math.huge or range
        if os.clock() - lastWorldScan > 1 then lastWorldScan = os.clock() scanWorldTargets() end
        if unrestricted then
            for _, pt in ipairs(cachedParts) do
                if pt and pt.Parent and pt:IsA("BasePart") and not pt.Anchored then
                    local d = (pt.Position - hrp.Position).Magnitude
                    if d <= bestDist then bestDist = d best = pt end
                end
            end
        end
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp and (unrestricted or p.Name ~= OWNER) and p.Character then
                local t = p.Character:FindFirstChild("HumanoidRootPart")
                if t then
                    local d = (t.Position - hrp.Position).Magnitude
                    if d <= bestDist then bestDist = d best = t end
                end
            end
        end
        for _, t in ipairs(cachedNpcs) do
            if t and t.Parent then
                local d = (t.Position - hrp.Position).Magnitude
                if d <= bestDist then bestDist = d best = t end
            end
        end
        return best
    end

    local function startBurstFling(hrp, thrp, unrestricted)
        if burstBusy then return end
        burstBusy = true
        local origin = hrp.CFrame
        local oldProps = hrp.CustomPhysicalProperties
        local pwr = math.max(100, tonumber(flingForce) or 100)
        local spinAmt = math.clamp(pwr * 90, 20000, 99999)
        local duration = unrestricted and 0.45 or 0.65
        local cooldown = unrestricted and 0.05 or 0.35
        pcall(function() hrp.CustomPhysicalProperties = PhysicalProperties.new(100, 0.0, 0.0, 100, 100) end)

        local bav = Instance.new("BodyAngularVelocity")
        bav.Name = "StandBurstSpin"
        bav.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
        bav.AngularVelocity = Vector3.new(spinAmt * 0.35, spinAmt, spinAmt * 0.35)
        bav.P = 125000
        bav.Parent = hrp

        local t0 = os.clock()
        local hbConn
        hbConn = RS.Heartbeat:Connect(function()
            local cancel = (not alive()) or (not flingOn) or (flingMethod ~= "old") or (os.clock() - t0 >= duration) or (not hrp.Parent) or (not thrp) or (not thrp.Parent)
            if cancel then
                if hbConn then hbConn:Disconnect() end
                pcall(function() bav:Destroy() end)
                if hrp and hrp.Parent then
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    if not unrestricted then hrp.CFrame = origin end
                    pcall(function() hrp.CustomPhysicalProperties = oldProps end)
                end
                burstBusy = false
                burstNextHit = os.clock() + cooldown
                return
            end
            local toTarget = thrp.Position - hrp.Position
            local dist = toTarget.Magnitude
            local dir = dist > 0.05 and toTarget.Unit or origin.LookVector
            if dist > 9 then
                hrp.CFrame = CFrame.new(thrp.Position - dir * 2.2, thrp.Position)
            end
            hrp.AssemblyAngularVelocity = Vector3.new(spinAmt * 0.35, spinAmt, spinAmt * 0.35)
            hrp.AssemblyLinearVelocity = dir * math.clamp(pwr * 4.5, 450, 6500) + Vector3.new(0, 65, 0)
            if thrp:IsA("BasePart") and not thrp.Anchored then
                pcall(function()
                    thrp.AssemblyAngularVelocity = Vector3.new(0, spinAmt * 0.5, 0)
                    thrp.AssemblyLinearVelocity = dir * math.clamp(pwr * 5, 600, 8000) + Vector3.new(0, 120, 0)
                    thrp:ApplyImpulse(dir * math.clamp(pwr * 120, 8000, 150000) + Vector3.new(0, 25000, 0))
                end)
            end
        end)
    end

    local spinTick = 0
    local function computeSpinCF(basePos, ownerLook, dt)
        spinTick = spinTick + 1 local fwdCF = CFrame.lookAt(basePos, basePos + ownerLook)
        if spinMode == "null_fall" then spinPhase = (spinPhase + (dt or 0.016) * 8) % (math.pi * 2) return CFrame.new(basePos) * CFrame.Angles(0, spinPhase * 0.4, 0)
        elseif spinMode == "low_vel" then spinPhase = (spinPhase + (dt or 0.016) * 10) % (math.pi * 2) return CFrame.new(basePos) * CFrame.Angles(0, spinPhase * 0.8, 0)
        elseif spinMode == "face_owner_lock" then return fwdCF
        elseif spinMode == "yaw_zero_clamp" then return CFrame.new(basePos, basePos + Vector3.new(ownerLook.X, 0, ownerLook.Z))
        elseif spinMode == "hip_align_front" then return CFrame.fromMatrix(basePos, ownerLook:Cross(Vector3.yAxis).Unit, Vector3.yAxis, -ownerLook)
        elseif spinMode == "vel_brake_face" then return fwdCF:Lerp(CFrame.new(basePos), 0.15)
        elseif spinMode == "cframe_snap_fwd" then return (spinTick % 4 == 0) and fwdCF * CFrame.Angles(0, 0.01, 0) or fwdCF
        elseif spinMode == "gyro_brake_zero" then return CFrame.new(basePos) * CFrame.Angles(0, 0, 0)
        elseif spinMode == "axis_pin_front" then return CFrame.lookAt(basePos, basePos + ownerLook * 10)
        elseif spinMode == "tick_reset_yaw" then return (spinTick % 2 == 0) and fwdCF or CFrame.new(basePos) end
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
        for _, a in ipairs(partsA) do for _, b in ipairs(partsB) do local key = tostring(a:GetDebugId()) .. "_" .. tostring(b:GetDebugId()) if not linkedPairs[key] then linkedPairs[key] = true local ok, c = pcall(function() local ncc = Instance.new("NoCollisionConstraint") ncc.Part0, ncc.Part1, ncc.Parent = a, b, noCollideFolder return ncc end) if not ok or not c then linkedPairs[key] = nil end end end end
    end

    local function groundYAt(pos, ignoreChar)
        local params = RaycastParams.new() params.FilterType = Enum.RaycastFilterType.Exclude local ex = {}
        if lp.Character then ex[#ex + 1] = lp.Character end if ignoreChar then ex[#ex + 1] = ignoreChar end
        params.FilterDescendantsInstances = ex
        local hit = workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), params)
        return hit and hit.Position.Y or nil
    end

    local function endPilot()
        if not pilotPhase then return end pilotPhase = nil
        pcall(function() RS:UnbindFromRenderStep("StandGhostMove") end)
        if pilotNoclip then pilotNoclip:Disconnect() pilotNoclip = nil end
        for part, v in pairs(pilotCollide) do if part.Parent then part.CanCollide = v end end table.clear(pilotCollide)
        local hum = pilotChar and pilotChar:FindFirstChildOfClass("Humanoid") if hum then hum:Move(Vector3.zero, false) end
    end
    local function ownerBody() local p = Players:FindFirstChild(OWNER) return p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") end

    local function pilotMove()
        if not alive() then endPilot() return end
        local hum = pilotChar and pilotChar:FindFirstChildOfClass("Humanoid") local root = pilotChar and pilotChar:FindFirstChild("HumanoidRootPart")
        if not (hum and root) then return end
        protectChar(pilotChar)
        hum.PlatformStand = false if hum.WalkSpeed < 16 then hum.WalkSpeed = 16 end
        if pilotPhase == "cik" then hum:Move(pilotExitDir, false) if tick() - pilotSince > 0.25 then pilotPhase = "acik" end
        elseif pilotPhase == "don" then local body = ownerBody() if body then root.Anchored = false root.AssemblyLinearVelocity = Vector3.zero root.AssemblyAngularVelocity = Vector3.zero root.CFrame = body.CFrame * IDLE_OFFSET end endPilot()
        elseif pilotPhase == "acik" then
            local mx, mz = 0, 0
            if type(pilotCtrl) == "table" then mx = tonumber(pilotCtrl.mx) or 0 mz = tonumber(pilotCtrl.mz) or 0 end
            local moveVec = Vector3.new(mx, 0, mz) hum:Move(moveVec, false)
            if moveVec.Magnitude > 0.05 then local v = root.AssemblyLinearVelocity if Vector2.new(v.X, v.Z).Magnitude < 4 then root.AssemblyLinearVelocity = Vector3.new(moveVec.X * hum.WalkSpeed, v.Y, moveVec.Z * hum.WalkSpeed) end end
            if type(pilotCtrl) == "table" and pilotCtrl.sl and tonumber(pilotCtrl.yaw) then local yaw = tonumber(pilotCtrl.yaw) local dir = Vector3.new(-math.sin(yaw), 0, -math.cos(yaw)) root.CFrame = CFrame.lookAt(root.Position, root.Position + dir) end
            local jp = type(pilotCtrl) == "table" and (tonumber(pilotCtrl.jp) or 0) or 0
            if lastPilotJumpPulse == nil then lastPilotJumpPulse = jp elseif jp ~= lastPilotJumpPulse then lastPilotJumpPulse = jp hum.Jump = true end
        end
    end

    local GROUND_SAFE_PARTS = {HumanoidRootPart = true, LowerTorso = true, LeftFoot = true, RightFoot = true, ["Left Leg"] = true, ["Right Leg"] = true}
    local function beginPilot(char)
        pilotChar = char
        pilotNoclip = RS.Stepped:Connect(function() for _, d in ipairs(char:GetDescendants()) do if d:IsA("BasePart") and not GROUND_SAFE_PARTS[d.Name] and d.CanCollide then pilotCollide[d] = true d.CanCollide = false end end end)
        RS:BindToRenderStep("StandGhostMove", Enum.RenderPriority.Input.Value + 1, pilotMove)
    end

    local hb = RS.Heartbeat:Connect(function(dt)
        if not alive() then hb:Disconnect() stopFling() clearOwnerLinks() if altNoFallConn then altNoFallConn:Disconnect() end if altHpConn then altHpConn:Disconnect() end if altDiedConn then altDiedConn:Disconnect() end if altNoFallCharConn then altNoFallCharConn:Disconnect() end if fallHbConn then fallHbConn:Disconnect() end if fallCharConn then fallCharConn:Disconnect() end return end
        local mc = lp.Character local m = mc and mc:FindFirstChild("HumanoidRootPart") local hum = mc and mc:FindFirstChildOfClass("Humanoid")
        if not m then return end
        protectChar(mc)
        local owner = Players:FindFirstChild(OWNER) if owner and owner.Character then ensureNoCollisionBetween(mc, owner.Character) end
        if freezeOn then endPilot() stopFling() m.Anchored = true m.AssemblyLinearVelocity = Vector3.zero m.AssemblyAngularVelocity = Vector3.zero if hum then hum.PlatformStand = true end return end
        if pilotPhase and pilotChar ~= mc then endPilot() end
        local wantPilot = piloting and hum ~= nil local body = ownerBody()
        if wantPilot and (pilotPhase == nil or pilotPhase == "don") then
            if not pilotPhase then beginPilot(mc) end
            if hum.SeatPart then hum.Sit = false hum.Jump = true end
            stopFling()
            local flat = body and Vector3.new(body.CFrame.LookVector.X, 0, body.CFrame.LookVector.Z) or Vector3.new(0, 0, -1)
            pilotExitDir = flat.Magnitude < 0.01 and Vector3.new(0, 0, -1) or flat.Unit
            m.Anchored = false m.AssemblyLinearVelocity = Vector3.zero
            if body and (m.Position - body.Position).Magnitude > 12 then m.CFrame = CFrame.lookAt(body.Position + pilotExitDir * 3, body.Position + pilotExitDir * 4) end
            pilotPhase, pilotSince = "cik", tick()
        elseif not wantPilot and (pilotPhase == "cik" or pilotPhase == "acik") then pilotPhase, pilotSince = "don", tick() end
        if pilotPhase == "don" then if body then m.Anchored = false m.AssemblyLinearVelocity = Vector3.zero m.AssemblyAngularVelocity = Vector3.zero m.CFrame = body.CFrame * IDLE_OFFSET end endPilot() end
        if pilotPhase then stopFling() m.Anchored = false if hum then hum.PlatformStand = false hum.AutoRotate = not (pilotCtrl and pilotCtrl.sl) end return end
        local o = owner and owner.Character and owner.Character:FindFirstChild("HumanoidRootPart")
        if not on or not o then
            if unrestrictedFlingOn and flingOn then
                if flingMethod == "v3" then
                    stopFling()
                    applyV3Burst(m, m.Position, m.CFrame.LookVector)
                    return
                elseif flingMethod == "old" then
                    stopFling()
                    if not burstBusy and os.clock() >= burstNextHit then
                        local t = findBurstTarget(m, math.max(1, tonumber(aimbotRange) or 7), true)
                        if t then startBurstFling(m, t, true) return end
                    end
                else
                    startFling()
                    local targetRoot = findAimbotTarget(m.Position, math.huge)
                    local pwr = math.max(100, tonumber(flingForce) or 100)
                    local spinY = math.clamp(pwr * 90, 20000, 99999)
                    if targetRoot then
                        local delta = targetRoot.Position - m.Position
                        local dist = delta.Magnitude
                        local unitDir = dist > 0.05 and delta.Unit or Vector3.new(0, 0, -1)
                        if dist > 8 then m.CFrame = CFrame.new(targetRoot.Position - unitDir * 2.0, targetRoot.Position) end
                        m.AssemblyAngularVelocity = Vector3.new(0, spinY, 0)
                        m.AssemblyLinearVelocity = unitDir * math.clamp(pwr * 4.5, 500, 6500) + Vector3.new(0, 70, 0)
                        if angVel then angVel.AngularVelocity = Vector3.new(0, spinY, 0) end
                    end
                    return
                end
            end
            stopFling() m.Anchored = false if hum then hum.PlatformStand = true end m.CFrame = SKY_HOLD_CFRAME m.AssemblyLinearVelocity = Vector3.zero m.AssemblyAngularVelocity = Vector3.zero return
        end
        if carryOn then
            stopFling() m.Anchored = false if hum then hum.PlatformStand = true hum.AutoRotate = false end
            local flatLook = Vector3.new(o.CFrame.LookVector.X, 0, o.CFrame.LookVector.Z) flatLook = flatLook.Magnitude < 0.01 and Vector3.new(0, 0, -1) or flatLook.Unit
            local originPos = o.Position
            if earlyLeadOn then
                local moveDir = Vector3.new(tonumber(ownerVel.mx) or 0, 0, tonumber(ownerVel.mz) or 0)
                if moveDir.Magnitude < 0.1 then local hv = Vector3.new(o.AssemblyLinearVelocity.X, 0, o.AssemblyLinearVelocity.Z) if hv.Magnitude > 1.5 then moveDir = hv.Unit end else moveDir = moveDir.Unit end
                if moveDir.Magnitude > 0.1 then
                    local pingSec = (tonumber(ownerVel.effPing) or (tonumber(leadMs) or 0)) / 1000
                    local speedEst = math.max(o.AssemblyLinearVelocity.Magnitude, tonumber(carrySpeed) or 24)
                    local leadDist = math.clamp(math.max(earlyLeadStuds, speedEst * pingSec), 2, 40)
                    originPos = originPos + moveDir * leadDist flatLook = moveDir
                end
            end
            local footPos = originPos + Vector3.new(0, -2.7 + carryOffsetY, 0)
            m.CFrame = CFrame.lookAt(footPos, footPos + flatLook) * CFrame.Angles(math.rad(90), 0, 0)
            m.AssemblyLinearVelocity = o.AssemblyLinearVelocity m.AssemblyAngularVelocity = Vector3.zero
            return
        elseif hum and hum.PlatformStand then hum.PlatformStand = false hum.AutoRotate = true end

        local baseCF = o.CFrame
        if earlyLeadOn then
            local moveDir = Vector3.new(tonumber(ownerVel.mx) or 0, 0, tonumber(ownerVel.mz) or 0)
            if moveDir.Magnitude < 0.1 then local hv = Vector3.new(o.AssemblyLinearVelocity.X, 0, o.AssemblyLinearVelocity.Z) if hv.Magnitude > 1.5 then moveDir = hv.Unit end else moveDir = moveDir.Unit end
            if moveDir.Magnitude > 0.1 then local aheadPos = o.Position + moveDir * math.clamp(earlyLeadStuds, 2, 40) baseCF = CFrame.lookAt(aheadPos, aheadPos + moveDir) end
        end

        if isFlingWindowActive() then
            if flingMethod == "v3" then
                stopFling()
                local dist = math.clamp(frontDistance, 1, 30)
                local off = (mode == "barrage") and CFrame.new(0, 1.5, -(dist + 2.0)) or CFrame.new(0, 1.5, -dist)
                m.CFrame = baseCF * off
                applyV3Burst(m, baseCF.Position, baseCF.LookVector)
                return
            elseif flingMethod == "old" then
                stopFling()
                if not burstBusy and os.clock() >= burstNextHit then
                    local t = findBurstTarget(m, math.max(1, tonumber(aimbotRange) or 7), unrestrictedFlingOn)
                    if t then startBurstFling(m, t, unrestrictedFlingOn) return end
                end
            else
                startFling()
                local targetRoot = aimbotOn and findAimbotTarget(baseCF.Position, unrestrictedFlingOn and math.huge or aimbotRange) or nil
                local pwr = math.max(100, tonumber(flingForce) or 100)
                local spinY = math.clamp(pwr * 90, 20000, 99999)
                if targetRoot then
                    local delta = targetRoot.Position - m.Position
                    local dist = delta.Magnitude
                    local unitDir = dist > 0.05 and delta.Unit or Vector3.new(0, 0, -1)
                    if dist > 8 then m.CFrame = CFrame.new(targetRoot.Position - unitDir * 2.0, targetRoot.Position) end
                    if unrestrictedFlingOn then
                        m.AssemblyAngularVelocity = Vector3.new(0, spinY, 0)
                        m.AssemblyLinearVelocity = unitDir * math.clamp(pwr * 4.5, 500, 6500) + Vector3.new(0, 70, 0)
                    elseif flingProfile == "impulse" then
                        pcall(function() m:ApplyImpulse(unitDir * math.clamp(pwr * 120, 8000, 150000)) end)
                    else
                        m.AssemblyAngularVelocity = Vector3.new(0, spinY, 0)
                        m.AssemblyLinearVelocity = unitDir * math.clamp(pwr * 3.5, 450, 4500)
                    end
                    if angVel then angVel.AngularVelocity = Vector3.new(0, spinY, 0) end
                else
                    local ownerLook = Vector3.new(baseCF.LookVector.X, 0, baseCF.LookVector.Z) ownerLook = ownerLook.Magnitude < 0.01 and Vector3.new(0, 0, -1) or ownerLook.Unit
                    local look = computeSpinCF(baseCF.Position + ownerLook * 2.8, ownerLook, dt)
                    if (m.Position - look.Position).Magnitude > 5.5 then m.CFrame = look end
                    if angVel then angVel.AngularVelocity = Vector3.new(0, spinY, 0) end
                end
                return
            end
        else stopFling() end

        if burstBusy then return end

        if mimicEnabled and mode == "none" and not punching then
            local sidePos = (baseCF * CFrame.new(2.6, 0, 1.5)).Position local gy = groundYAt(sidePos, owner and owner.Character) local targetY = gy and (gy + 2.75) or o.Position.Y
            local flatLook = Vector3.new(baseCF.LookVector.X, 0, baseCF.LookVector.Z) flatLook = flatLook.Magnitude < 0.01 and Vector3.new(0, 0, -1) or flatLook.Unit
            local p = Vector3.new(sidePos.X, targetY, sidePos.Z) m.CFrame = CFrame.lookAt(p, p + flatLook) m.AssemblyLinearVelocity = Vector3.zero m.AssemblyAngularVelocity = Vector3.zero return
        end
        local dist = math.clamp(frontDistance, 1, 30)
        local off = punching and CFrame.new(0, 1.5, -(dist + 1.5)) or ((mode == "barrage") and CFrame.new(0, 1.5, -(dist + 2.0)) or ((mode ~= "none") and CFrame.new(0, 1.5, -dist) or IDLE_OFFSET))
        m.CFrame = baseCF * off m.AssemblyLinearVelocity = Vector3.zero m.AssemblyAngularVelocity = Vector3.zero
    end)

    local function applyState(c) local a, b, p = c:match("^(%d)|(%a+)|(%d+)$") if not a then return end if b == "kick" and myRig() == "R6" then b = "none" end on, mode = (a == "1"), b if not on then mimicEnabled, lastMimicData, piloting, carryOn, carryAdjusting, pilotCtrl, attackActive, equippedName, lockedTargetName = false, nil, false, false, false, nil, false, "", nil stopEmote() equipToolByName("") end if lastPunch == nil then lastPunch = p elseif p ~= lastPunch then lastPunch = p if p ~= "0" then task.spawn(doPunch) end end syncAnims() end
    local function applyEmote(e) if type(e) == "table" then mimicEnabled, lastMimicData = true, e if on and not freezeOn and mode == "none" and not punching then applyMimicFrame(e) end else mimicEnabled, lastMimicData, emoteNote = false, nil, "" stopEmote() end end
    local function applyFling(f) if type(f) == "table" then flingOn = f.on and true or false unrestrictedFlingOn = f.ur and true or false flingForce = tonumber(f.pw) or flingForce flingHeavy = tonumber(f.hv) or flingHeavy aimbotOn = f.ab and true or false aimbotRange = tonumber(f.ar) or aimbotRange local newLock = f.lt and true or false if lockTargetOn and not newLock then lockedTargetName = nil end lockTargetOn = newLock pickedTargetName = type(f.pt) == "string" and f.pt or "" if tonumber(f.fd) then frontDistance = math.clamp(tonumber(f.fd), 1, 30) end punchActiveCmd = f.pa and true or false if f.fm == "old" or f.fm == "iy" or f.fm == "v3" then flingMethod = f.fm end if tonumber(f.v3p) then v3Power = tonumber(f.v3p) end if tonumber(f.v3s) then v3Spin = tonumber(f.v3s) end if f.fp == "impulse" or f.fp == "spin_ram" then flingProfile = f.fp end if type(f.sp) == "string" then spinMode = f.sp end end end
    local function applyPilot(pl, cr, cm, cy, cs, cw, cf, ca, pv, pc) piloting = (pl == true) and on and not freezeOn carryOn = (cr == true) and on and not piloting and not freezeOn if cm == "sync" or cm == "normal" then carryMethod = cm end if tonumber(cy) then carryOffsetY = tonumber(cy) end if tonumber(cs) then carrySpeed = tonumber(cs) end if type(cw) == "boolean" then carryWalkMode = cw end carryAdjusting = (ca == true) and carryOn if type(pv) == "table" then ownerVel = pv if type(pv.ll) == "boolean" then lowLatencyOn = pv.ll end if tonumber(pv.leadMs) then leadMs = tonumber(pv.leadMs) end if type(pv.el) == "boolean" then earlyLeadOn = pv.el end if tonumber(pv.es) then earlyLeadStuds = tonumber(pv.es) end if tonumber(pv.fd) then frontDistance = math.clamp(tonumber(pv.fd), 1, 30) end end if piloting and type(pc) == "table" and pc.on then pilotCtrl = pc elseif not piloting then pilotCtrl, lastPilotJumpPulse = nil, nil end end
    local function applyAttack(eq, ak, ap) equippedName = (type(eq) == "string") and eq or "" attackActive = (ak == true) and on and not freezeOn if on then equipToolByName(equippedName) end local pNum = tonumber(ap) if attackActive and pNum and pNum ~= lastAtkPulse then lastAtkPulse = pNum triggerToolAttack() end end
    local lastJump = nil
    local function applyJump(j) j = j or "0" if lastJump == nil then lastJump = j return end if j ~= lastJump then lastJump = j local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") if hum then pcall(function() hum.Jump = true end) end end end
    local function applyReset(rst) local num = tonumber(rst) if num == nil then return end if lastReset == nil then lastReset = num return end if num ~= lastReset then lastReset = num resetCharacter() end end
    local function handle(d)
        freezeOn = (d.fr == true) applyState(d.c) applyEmote(d.e) applyFling(d.f)
        if d.afk ~= nil then altAntiAfkOn = (d.afk == true) end
        if d.afd ~= nil then antiFallDmgOn = (d.afd == true) end
        if d.sb ~= nil then standBundle1518On = (d.sb == true) syncBundle1518() end
        applyPilot(d.pl, d.cr, d.cm, d.cy, d.cs, d.cw, d.cf, d.ca, d.pv, d.pc)
        applyAttack(d.eq, d.ak, d.ap) applyJump(d.j) applyReset(d.rst)
    end
    local polling = false
    local function poll() if polling then return end polling = true local t0 = tick() local ok, r = pcall(req, {Url = ENDPOINT, Method = "GET"}) if not ok or not r or r.StatusCode ~= 200 or not r.Body or r.Body == "null" then polling = false return end altPing = math.floor((tick() - t0) * 1000) local ok2, d = pcall(HS.JSONDecode, HS, r.Body) if ok2 and type(d) == "table" and type(d.c) == "string" then local n = tonumber(d.n) if n then if n > lastN then lastN = n handle(d) end elseif d.c ~= lastC then lastC = d.c handle(d) end end polling = false end
    task.spawn(function() while alive() do poll() task.wait(lowLatencyOn and 0.015 or 0.045) end end)

    local lastTry, lastT, lastChange, lastStandRj, lastVerSync = 0, nil, 0, nil, nil
    task.spawn(function()
        while alive() and AUTO_JOIN do
            local ok, r = pcall(req, {Url = JOIN_ENDPOINT, Method = "GET"}) local fastMode = false
            if ok and r and r.StatusCode == 200 and r.Body and r.Body ~= "null" then
                local ok2, d = pcall(HS.JSONDecode, HS, r.Body)
                if ok2 and type(d) == "table" and d.j and d.p then
                    fastMode = (d.fj == true)
                    local t = tostring(d.t or "") if t ~= lastT then if lastT ~= nil then lastChange = tick() end lastT = t end
                    local targetVer = tostring(d.tv or d.v or "") local vsSeq = tonumber(d.vs)
                    local myRev, targetRev = parseVerRev(SCRIPT_VER), parseVerRev(targetVer)
                    if targetRev > myRev and tick() - lastTry > 15 then
                        lastTry = tick()
                        teleportSameServer(d.p, d.j)
                        task.wait(2)
                    elseif vsSeq and vsSeq ~= lastVerSync then
                        if lastVerSync == nil then lastVerSync = vsSeq else lastVerSync = vsSeq end
                    end
                    local rjSeq = tonumber(d.rj)
                    if rjSeq and rjSeq ~= lastStandRj then
                        if lastStandRj == nil then lastStandRj = rjSeq
                        elseif tick() - lastTry > 12 then
                            lastStandRj = rjSeq
                            lastTry = tick()
                            teleportSameServer(d.p, d.j)
                            task.wait(2)
                        end
                    end
                    local pCnt, pMax = #Players:GetPlayers(), tonumber(Players.MaxPlayers) or 0
                    local serverFull = (pMax > 0 and pCnt >= pMax) local cd = fastMode and 0.25 or 20
                    if not serverFull and lastChange > 0 and tick() - lastChange < 60 and d.j ~= game.JobId and tick() - lastTry > cd then lastTry = tick() teleportSameServer(d.p, d.j) end
                end
            end
            task.wait(fastMode and 0.1 or 2)
        end
    end)
    task.spawn(function()
        while alive() do
            local cnt, rg = 0, myRig() or "R15" for _ in pairs(tracks) do cnt = cnt + 1 end local need = 0 for _ in pairs(IDS[rg]) do need = need + 1 end
            local pCnt, pMax = #Players:GetPlayers(), tonumber(Players.MaxPlayers) or 0
            pcall(req, { Url = STATUS_ENDPOINT, Method = "PUT", Headers = {["Content-Type"] = "application/json"}, Body = HS:JSONEncode({ n = math.floor(tick() * 10), on = on, mode = mode, owner = Players:FindFirstChild(OWNER) ~= nil, job = string.sub(game.JobId, 1, 8), anim = cnt, need = need, rig = rg, en = emoteNote, tools = collectTools(), players = pCnt, maxPlayers = pMax, ping = altPing, v = SCRIPT_VER }) })
            task.wait(lowLatencyOn and 1.5 or 3)
        end
    end)
end

if lp.Name == ALT then runAlt() else runOwner() end
]==]
pcall(function() writefile("stand_unified.lua", SRC) end)
loadstring(SRC)()
