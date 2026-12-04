if getgenv().DeofFischLoaded then
    return
end
getgenv().DeofFischLoaded = true

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 15)
if not PlayerGui then
    return
end

local CFG = {
    castPowerMin = 88,
    castPowerMax = 100,
    reelFastMin = 88,
    reelFastMax = 100,
    sellMin = 360,
    sellMax = 660,
    biteTimeout = 32,
}

local state = {
    autoFish = false,
    autoSell = true,
    mode = "Legit",
}

local COL = {
    bg = Color3.fromRGB(24, 22, 19),
    card = Color3.fromRGB(34, 31, 26),
    gold = Color3.fromRGB(233, 196, 102),
    text = Color3.fromRGB(238, 232, 220),
    sub = Color3.fromRGB(150, 143, 130),
    off = Color3.fromRGB(58, 54, 46),
}

local function rand(a, b)
    return a + math.random() * (b - a)
end

local function getRoot()
    local ch = LocalPlayer.Character
    return ch and ch:FindFirstChild("HumanoidRootPart")
end

local function objectPosition(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    local ok, pivot = pcall(function() return obj:GetPivot().Position end)
    if ok and pivot then return pivot end
    local part = obj:FindFirstChildWhichIsA("BasePart", true)
    return part and part.Position or nil
end

local function tpToPosition(pos)
    local root = getRoot()
    if not root or not pos then return false end
    root.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))
    return true
end

local function guiChild(name)
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    return pg and pg:FindFirstChild(name)
end

local function mouseDown()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, true, game, 1)
    end)
end

local function mouseUp()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, false, game, 1)
    end)
end

local function clickButton(btn)
    if not btn then return end
    if firesignal then
        pcall(firesignal, btn.MouseButton1Click)
        return
    end
    pcall(function()
        GuiService.SelectedObject = btn
        VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
    end)
end

local function firePrompt(prompt)
    if not prompt then return false end
    if fireproximityprompt then
        pcall(fireproximityprompt, prompt)
        return true
    end
    pcall(function()
        prompt:InputHoldBegin()
        task.wait(prompt.HoldDuration or 0.2)
        prompt:InputHoldEnd()
    end)
    return true
end

local function equippedTool()
    local ch = LocalPlayer.Character
    if not ch then return nil end
    return ch:FindFirstChildOfClass("Tool")
end

local function rodEvents()
    local tool = equippedTool()
    if tool then
        local ev = tool:FindFirstChild("events")
        if ev then return ev end
    end
    return ReplicatedStorage:FindFirstChild("events")
end

local function doCast()
    local ev = rodEvents()
    local cast = ev and ev:FindFirstChild("cast")
    if cast and cast:IsA("RemoteEvent") then
        local perfect = math.random() < 0.9 and 1 or 0
        pcall(function()
            cast:FireServer(math.random(CFG.castPowerMin, CFG.castPowerMax), perfect)
        end)
        return true
    end
    local cam = workspace.CurrentCamera
    if not cam then return false end
    local vp = cam.ViewportSize
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, true, game, 1)
        task.wait(rand(0.9, 1.4))
        VirtualInputManager:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, false, game, 1)
    end)
    return true
end

local function waitForBite(timeout)
    local t0 = os.clock()
    while os.clock() - t0 < timeout do
        if guiChild("reel") or guiChild("shakeui") then
            return true
        end
        task.wait(0.1)
    end
    return false
end

local function handleShake()
    local shake = guiChild("shakeui")
    if not shake then return end
    local safe = shake:FindFirstChild("safezone")
    local btn = safe and safe:FindFirstChild("button")
    local t0 = os.clock()
    while guiChild("shakeui") and os.clock() - t0 < 14 do
        if btn and btn:IsA("GuiButton") then
            clickButton(btn)
        end
        task.wait(rand(0.08, 0.2))
    end
end

local function handleReelLegit()
    local reel = guiChild("reel")
    if not reel then return end
    local bar = reel:FindFirstChild("bar")
    if not bar then return end
    local fish = bar:FindFirstChild("fish")
    local pb = bar:FindFirstChild("playerbar")
    if not (fish and pb) then return end

    local holding = false
    local conn
    conn = RunService.Heartbeat:Connect(function()
        if not guiChild("reel") then
            if conn then conn:Disconnect() end
            return
        end
        local fc = fish.AbsolutePosition.X + fish.AbsoluteSize.X / 2
        local pc = pb.AbsolutePosition.X + pb.AbsoluteSize.X / 2
        local want = pc < fc
        if want and not holding then
            holding = true
            mouseDown()
        elseif not want and holding then
            holding = false
            mouseUp()
        end
    end)

    local t0 = os.clock()
    while guiChild("reel") and os.clock() - t0 < 45 do
        task.wait(0.1)
    end
    if conn then conn:Disconnect() end
    if holding then mouseUp() end
end

local function handleReelFast()
    local reel = guiChild("reel")
    if not reel then return end
    task.wait(rand(0.5, 1.3))
    local ev = rodEvents()
    local fin = ev and ev:FindFirstChild("reelfinished")
    if fin and fin:IsA("RemoteEvent") then
        pcall(function()
            fin:FireServer(math.random(CFG.reelFastMin, CFG.reelFastMax), true)
        end)
    end
    local t0 = os.clock()
    while guiChild("reel") and os.clock() - t0 < 8 do
        task.wait(0.1)
    end
end

local function findRemoteExact(name)
    for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
        if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction")) and d.Name:lower() == name then
            return d
        end
    end
    return nil
end

local function sellAll()
    local remote = findRemoteExact("sellall")
    if not remote then
        for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
            if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction"))
                and string.find(d.Name:lower(), "sellall", 1, true) then
                remote = d
                break
            end
        end
    end
    if not remote then return false end
    local ok = pcall(function()
        if remote:IsA("RemoteFunction") then
            remote:InvokeServer()
        else
            remote:FireServer()
        end
    end)
    return ok
end

local WP_FILE = "deof_fisch_waypoints.json"
local waypoints = {}
pcall(function()
    if isfile and isfile(WP_FILE) then
        waypoints = HttpService:JSONDecode(readfile(WP_FILE))
    end
end)

local function saveWaypoints()
    pcall(function()
        if writefile then
            writefile(WP_FILE, HttpService:JSONEncode(waypoints))
        end
    end)
end

local function promptIndex()
    local list = {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            local names = {}
            local cur = d.Parent
            local depth = 0
            while cur and cur ~= workspace and depth < 5 do
                table.insert(names, cur.Name:lower())
                cur = cur.Parent
                depth = depth + 1
            end
            table.insert(list, { prompt = d, names = names, obj = d.Parent })
        end
    end
    return list
end

local function matches(names, patterns)
    for _, n in ipairs(names) do
        for _, p in ipairs(patterns) do
            if string.find(n, p, 1, true) then return true end
        end
    end
    return false
end

local function findPromptByNames(patterns)
    for _, entry in ipairs(promptIndex()) do
        if matches(entry.names, patterns) then
            return entry.prompt, entry.obj
        end
    end
    return nil, nil
end

local function promptsNear(pos, radius)
    local out = {}
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            local p = objectPosition(d.Parent)
            if p and (p - pos).Magnitude <= radius then
                table.insert(out, d)
            end
        end
    end
    return out
end

local OBJECTIVES = {
    { label = "Wooden Plank - Castaway Cliffs", patterns = { "plank", "wooden" } },
    { label = "Radio - Shady Bazaar", patterns = { "radio" } },
    { label = "Light - The Depths", patterns = { "light", "lantern" } },
    { label = "Letter - Birch Cay bunker", patterns = { "letter", "note" } },
    { label = "Great Blade - Olympian Fissure", patterns = { "great blade", "blade" } },
}

local function collectObjective(t)
    local wp = waypoints[t.label]
    if wp then
        tpToPosition(Vector3.new(wp.x, wp.y, wp.z))
        task.wait(0.7)
        local root = getRoot()
        if root then
            for _, p in ipairs(promptsNear(root.Position, 16)) do
                firePrompt(p)
                task.wait(rand(0.3, 0.7))
            end
        end
        return true
    end
    local prompt, obj = findPromptByNames(t.patterns)
    if not prompt then return false end
    local pos = objectPosition(obj)
    if pos then
        tpToPosition(pos)
        task.wait(0.6)
    end
    firePrompt(prompt)
    task.wait(rand(0.4, 0.9))
    return true
end

local function clickDialogue(patterns)
    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if not pg then return false end
    local clicked = false
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("GuiButton") and d.Visible then
            local txt = ""
            pcall(function() txt = d.Text end)
            txt = tostring(txt):lower()
            for _, p in ipairs(patterns) do
                if string.find(txt, p, 1, true) then
                    clickButton(d)
                    clicked = true
                    break
                end
            end
        end
    end
    return clicked
end

local function talkDraven()
    local prompt, obj = findPromptByNames({ "draven" })
    if prompt then
        local pos = objectPosition(obj)
        if pos then
            tpToPosition(pos)
            task.wait(0.7)
        end
        firePrompt(prompt)
        task.wait(1.0)
    end
    for _ = 1, 6 do
        if not clickDialogue({ "help", "find it", "accept", "yes", "continue" }) then
            break
        end
        task.wait(rand(0.6, 1.2))
    end
end

local STAGES = {
    {
        title = "1 - Where Roots Dream",
        lines = {
            "Translucent Rotwood Perch (Ghastly/Spiritbinder)",
            "Mossy Ancient Wood (Elder Mossripper)",
            "Rotting Gem Blobfish (Splitbranch Twig)",
            "Shiny The Depths Key (Blessed+Glittered)",
            "Ocean's Ruin Rotbloom",
            "Wooden Plank - Castaway Cliffs",
        },
    },
    {
        title = "2 - Voices From Afar",
        lines = {
            "Decayed Abyssal Slickhead",
            "Bioluminescent Abyssal Devourer",
            "Crimson Abyssal Bearded Seadevil (Scarlet Spincaster)",
            "Sparkling Unlucky Abyssacuda",
            "Shiny Shady Ancient Megalodon (Shady Rod)",
            "Radio - Shady Bazaar",
        },
    },
    {
        title = "3 - Lights For The Lost",
        lines = {
            "Shiny Glowy Voidglow Ghostfish",
            "Sparkling Heavenly Obsidian Swordfish",
            "Sunlit Midnight Axolotl",
            "Jackpot Bigfin Squid",
            "Crystalline Monstrous Cusk",
            "Light - The Depths",
        },
    },
    {
        title = "4 - A Letter Left Behind",
        lines = {
            "Moon-Kissed Harmonic Dove",
            "Plagued Fairy Penguin",
            "Blighted Wyvern",
            "Letter - Birch Cay bunker",
        },
    },
    {
        title = "5 - The Great Blade",
        lines = {
            "Sanguine Skolopendra (Sanguine Spire)",
            "Veiled Charybdis (Flimsy Rod)",
            "Oscar Rusty Bolt (Great Rod of Oscar)",
            "Great Blade - Olympian Fissure",
            "Pay 53,000,000 C$ to Draven",
        },
    },
}

local parentGui
pcall(function()
    if gethui then parentGui = gethui() end
end)
parentGui = parentGui or PlayerGui

local screen = Instance.new("ScreenGui")
screen.Name = "DeofFisch"
screen.ResetOnSpawn = false
screen.IgnoreGuiInset = true
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = parentGui

local win = Instance.new("Frame")
win.Name = "Window"
win.Size = UDim2.fromOffset(400, 560)
win.Position = UDim2.new(0.5, -200, 0.5, -280)
win.BackgroundColor3 = COL.bg
win.BorderSizePixel = 0
win.Active = true
win.Parent = screen
Instance.new("UICorner", win).CornerRadius = UDim.new(0, 14)

local stroke = Instance.new("UIStroke")
stroke.Color = COL.gold
stroke.Transparency = 0.65
stroke.Thickness = 1
stroke.Parent = win

local bar = Instance.new("Frame")
bar.Size = UDim2.new(1, 0, 0, 46)
bar.BackgroundTransparency = 1
bar.Parent = win

local brand = Instance.new("TextLabel")
brand.Text = "deof.wtf"
brand.Font = Enum.Font.GothamBlack
brand.TextSize = 18
brand.TextColor3 = COL.gold
brand.BackgroundTransparency = 1
brand.Size = UDim2.fromOffset(120, 24)
brand.Position = UDim2.fromOffset(14, 8)
brand.TextXAlignment = Enum.TextXAlignment.Left
brand.Parent = bar

local sub = Instance.new("TextLabel")
sub.Text = "FISCH / BLACK FAIRY"
sub.Font = Enum.Font.GothamMedium
sub.TextSize = 10
sub.TextColor3 = COL.sub
sub.BackgroundTransparency = 1
sub.Size = UDim2.fromOffset(200, 14)
sub.Position = UDim2.fromOffset(15, 28)
sub.TextXAlignment = Enum.TextXAlignment.Left
sub.Parent = bar

local hide = Instance.new("TextButton")
hide.Text = "-"
hide.Font = Enum.Font.GothamBold
hide.TextSize = 16
hide.TextColor3 = COL.sub
hide.BackgroundTransparency = 1
hide.Size = UDim2.fromOffset(30, 30)
hide.Position = UDim2.new(1, -40, 0, 8)
hide.Parent = bar
hide.MouseButton1Click:Connect(function()
    win.Visible = false
end)

local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, -20, 1, -100)
content.Position = UDim2.fromOffset(10, 48)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 3
content.ScrollBarImageColor3 = COL.gold
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.Parent = win

local pad = Instance.new("UIPadding")
pad.PaddingBottom = UDim.new(0, 10)
pad.Parent = content

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = content

local status = Instance.new("TextLabel")
status.Text = "idle"
status.Font = Enum.Font.GothamMedium
status.TextSize = 11
status.TextColor3 = COL.sub
status.BackgroundTransparency = 1
status.Size = UDim2.new(1, -20, 0, 20)
status.Position = UDim2.new(0, 12, 1, -26)
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = win

local function setStatus(text)
    status.Text = tostring(text)
end

local notifyCount = 0
local function notify(msg)
    notifyCount = notifyCount + 1
    local f = Instance.new("Frame")
    f.Size = UDim2.fromOffset(280, 30)
    f.Position = UDim2.new(1, -300, 1, -80 - (notifyCount % 4) * 36)
    f.BackgroundColor3 = COL.card
    f.BorderSizePixel = 0
    f.Parent = screen
    Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
    local t = Instance.new("TextLabel")
    t.Text = msg
    t.Font = Enum.Font.GothamMedium
    t.TextSize = 11
    t.TextColor3 = COL.text
    t.BackgroundTransparency = 1
    t.Size = UDim2.new(1, -16, 1, 0)
    t.Position = UDim2.fromOffset(8, 0)
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = f
    task.delay(3, function()
        local tw = TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
        local tw2 = TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 })
        tw:Play()
        tw2:Play()
        tw.Completed:Wait()
        f:Destroy()
    end)
end

local function addSection(text)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 24)
    f.BackgroundTransparency = 1
    f.Parent = content
    local t = Instance.new("TextLabel")
    t.Text = text
    t.Font = Enum.Font.GothamBold
    t.TextSize = 11
    t.TextColor3 = COL.gold
    t.BackgroundTransparency = 1
    t.Size = UDim2.new(1, 0, 1, 0)
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.Parent = f
end

local function addToggle(text, default, cb)
    local on = default
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 32)
    row.BackgroundColor3 = COL.card
    row.BorderSizePixel = 0
    row.Parent = content
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Text = text
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextColor3 = COL.text
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(1, -80, 1, 0)
    lbl.Position = UDim2.fromOffset(12, 0)
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local pill = Instance.new("Frame")
    pill.Size = UDim2.fromOffset(42, 20)
    pill.Position = UDim2.new(1, -54, 0.5, -10)
    pill.BackgroundColor3 = on and COL.gold or COL.off
    pill.BorderSizePixel = 0
    pill.Parent = row
    Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(14, 14)
    dot.Position = on and UDim2.new(1, -18, 0.5, -7) or UDim2.new(0, 4, 0.5, -7)
    dot.BackgroundColor3 = on and COL.bg or COL.sub
    dot.BorderSizePixel = 0
    dot.Parent = pill
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

    local btn = Instance.new("TextButton")
    btn.Text = ""
    btn.BackgroundTransparency = 1
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.Parent = row

    local function render()
        pill.BackgroundColor3 = on and COL.gold or COL.off
        dot.Position = on and UDim2.new(1, -18, 0.5, -7) or UDim2.new(0, 4, 0.5, -7)
        dot.BackgroundColor3 = on and COL.bg or COL.sub
    end

    btn.MouseButton1Click:Connect(function()
        on = not on
        render()
        if cb then cb(on) end
    end)
    render()
    return { set = function(v) on = v; render() end, get = function() return on end }
end

local function addButton(text, cb, accent)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 30)
    btn.BackgroundColor3 = accent and COL.gold or COL.card
    btn.TextColor3 = accent and COL.bg or COL.text
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 12
    btn.Text = text
    btn.AutoButtonColor = true
    btn.BorderSizePixel = 0
    btn.Parent = content
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
    btn.MouseButton1Click:Connect(function()
        pcall(cb)
    end)
    return btn
end

local function addLabel(text)
    local lbl = Instance.new("TextLabel")
    lbl.Text = text
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 10
    lbl.TextColor3 = COL.sub
    lbl.TextWrapped = true
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(1, -8, 0, 14 * math.max(1, math.ceil(#text / 52)))
    lbl.Parent = content
    return lbl
end

local function addObjectiveRow(t)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30)
    row.BackgroundTransparency = 1
    row.Parent = content

    local go = Instance.new("TextButton")
    go.Size = UDim2.new(1, -74, 1, 0)
    go.BackgroundColor3 = COL.card
    go.TextColor3 = COL.text
    go.Font = Enum.Font.GothamMedium
    go.TextSize = 11
    go.Text = "Collect / " .. t.label
    go.BorderSizePixel = 0
    go.Parent = row
    Instance.new("UICorner", go).CornerRadius = UDim.new(0, 8)
    go.MouseButton1Click:Connect(function()
        task.spawn(function()
            setStatus("collecting: " .. t.label)
            local ok = collectObjective(t)
            notify(ok and ("collected: " .. t.label) or ("not found: " .. t.label))
            setStatus("idle")
        end)
    end)

    local setBtn = Instance.new("TextButton")
    setBtn.Size = UDim2.fromOffset(66, 30)
    setBtn.Position = UDim2.new(1, -66, 0, 0)
    setBtn.BackgroundColor3 = COL.card
    setBtn.TextColor3 = COL.gold
    setBtn.Font = Enum.Font.GothamMedium
    setBtn.TextSize = 11
    setBtn.Text = "Set"
    setBtn.BorderSizePixel = 0
    setBtn.Parent = row
    Instance.new("UICorner", setBtn).CornerRadius = UDim.new(0, 8)
    setBtn.MouseButton1Click:Connect(function()
        local root = getRoot()
        if root then
            waypoints[t.label] = { x = root.Position.X, y = root.Position.Y, z = root.Position.Z }
            saveWaypoints()
            notify("waypoint set: " .. t.label)
        end
    end)
end

addSection("FISHING")
addToggle("Auto Fish", false, function(on)
    state.autoFish = on
    setStatus(on and "auto fish on" or "idle")
end)
addToggle("Auto Sell", true, function(on)
    state.autoSell = on
end)
local modeBtn
modeBtn = addButton("Mode: Legit (click to switch)", function()
    state.mode = state.mode == "Legit" and "Fast" or "Legit"
    modeBtn.Text = "Mode: " .. state.mode .. " (click to switch)"
    notify("reel mode: " .. state.mode)
end)
addButton("Sell Now", function()
    local ok = sellAll()
    notify(ok and "sell fired" or "sell remote not found")
end)

addSection("QUEST / DRAVEN")
addButton("Talk to Draven (auto-dialogue)", function()
    task.spawn(function()
        setStatus("finding Draven")
        talkDraven()
        setStatus("idle")
        notify("Draven dialogue attempted")
    end)
end, true)
addButton("Sweep all quest objects", function()
    task.spawn(function()
        for _, t in ipairs(OBJECTIVES) do
            setStatus("sweeping: " .. t.label)
            local ok = collectObjective(t)
            notify(ok and ("collected: " .. t.label) or ("not found: " .. t.label))
            task.wait(rand(0.5, 1.1))
        end
        setStatus("idle")
    end)
end)

addSection("OBJECTIVES / GO - SET")
for _, t in ipairs(OBJECTIVES) do
    addObjectiveRow(t)
end

addSection("QUEST CHECKLIST")
for _, st in ipairs(STAGES) do
    addLabel(st.title)
    for _, line in ipairs(st.lines) do
        addLabel("  - " .. line)
    end
end

addSection("NOTES")
addLabel("Rod is server-granted: finish the 5 stages, pay 53M, walk the Foggy Path.")
addLabel("RightShift hides this window. Waypoints persist to deof_fisch_waypoints.json.")

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        win.Visible = not win.Visible
    end
end)

local dragging, dragStart, startPos
bar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = win.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        win.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end
end)

LocalPlayer.Idled:Connect(function()
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end)
end)

task.spawn(function()
    while true do
        if state.autoFish and getRoot() then
            setStatus("casting")
            local casted = doCast()
            if casted then
                local bit = waitForBite(CFG.biteTimeout)
                if bit then
                    handleShake()
                    if state.mode == "Fast" then
                        setStatus("reeling (fast)")
                        handleReelFast()
                    else
                        setStatus("reeling")
                        handleReelLegit()
                    end
                    setStatus("caught")
                    task.wait(rand(0.8, 1.8))
                else
                    setStatus("no bite, recast")
                    task.wait(rand(0.5, 1.2))
                end
            else
                task.wait(1)
            end
        else
            task.wait(0.5)
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(rand(CFG.sellMin, CFG.sellMax))
        if state.autoSell then
            local ok = sellAll()
            if ok then
                notify("auto-sold")
            end
        end
    end
end)

if game.PlaceId ~= 16732694052 then
    notify("not Fisch (place " .. tostring(game.PlaceId) .. ")")
else
    notify("deof.wtf fisch loaded")
end
