

local BeBetter = {}
local Window = {}
local Tab = {}
BeBetter.__index = BeBetter
Window.__index = Window
Tab.__index = Tab


local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local CoreGui = game:GetService("CoreGui")


local DefaultFont = Enum.Font.SourceSansBold
local WINDOW_HEIGHT = 239
local WINDOW_WIDTH = 364
local TOP_OFFSET = 19
local CONTENT_HEIGHT = WINDOW_HEIGHT - TOP_OFFSET
local SHIMMER_WIDTH = 40
local SHIMMER_TRAVEL = 250
local SHIMMER_SPEED = 1.1
local SHIMMER_PAUSE = 0.7
local FLOW_DARK = Color3.fromRGB(0, 120, 210)
local FLOW_MID = Color3.fromRGB(40, 200, 255)
local FLOW_PEAK = Color3.fromRGB(190, 245, 255)
local FLOW_WAVES = 2
local FLOW_SAMPLES = 16
local FLOW_SPEED = 0.5
local FLOW_AMP = 0.85
local FLOW_FPS = 30
local NOTIF_WIDTH = 260
local NOTIF_SIDE_PAD = 12
local NOTIF_STAR_SIZE = 22
local NOTIF_STAR_GAP = 8
local NOTIF_STAR_CHAR = "★"
local NOTIF_STAR_LEFT = NOTIF_SIDE_PAD
local NOTIF_TEXT_LEFT = NOTIF_STAR_LEFT + NOTIF_STAR_SIZE + NOTIF_STAR_GAP
local NOTIF_TEXT_RIGHT = NOTIF_SIDE_PAD
local NOTIF_TEXT_W = NOTIF_WIDTH - NOTIF_TEXT_LEFT - NOTIF_TEXT_RIGHT
local NOTIF_BG_TRANSP = 0.12
local NOTIF_CONTENT_TRANSP = 0.18
local NOTIF_MAX_NOTIFICATIONS = 4
local NOTIF_DEFAULT_CORNER = "BottomRight"


local BB_CREATOR_METHODS = {
	CreateTab = true,
	CreateButton = true,
	CreateToggle = true,
	CreateTextBox = true,
	CreateLabel = true,
	CreateSlider = true,
	CreateColorPicker = true,
	CreateDropdown = true}
local CORNER_LAYOUT = {
	TopRight = {
		anchor = Vector2.new(1, 0), position = UDim2.new(1, -14, 0, 14),
		hAlign = Enum.HorizontalAlignment.Right,  vAlign = Enum.VerticalAlignment.Top},
	TopLeft = {
		anchor = Vector2.new(0, 0), position = UDim2.new(0, 14, 0, 14),
		hAlign = Enum.HorizontalAlignment.Left,   vAlign = Enum.VerticalAlignment.Top},
	BottomRight = {
		anchor = Vector2.new(1, 1), position = UDim2.new(1, -14, 1, -14),
		hAlign = Enum.HorizontalAlignment.Right,  vAlign = Enum.VerticalAlignment.Bottom},
	BottomLeft = {
		anchor = Vector2.new(0, 1), position = UDim2.new(0, 14, 1, -14),
		hAlign = Enum.HorizontalAlignment.Left,   vAlign = Enum.VerticalAlignment.Bottom}}
local CORNER_ALIAS = {
	topright = "TopRight", righttop = "TopRight", tr = "TopRight",
	topleft = "TopLeft", lefttop = "TopLeft", tl = "TopLeft",
	bottomright = "BottomRight", rightbottom = "BottomRight", br = "BottomRight",
	bottomleft = "BottomLeft", leftbottom = "BottomLeft", bl = "BottomLeft"}


if type(_G.BeBetterState) ~= "table" then _G.BeBetterState = { globalConnections = {}, activeGui = nil } end
local State = _G.BeBetterState
if type(State.globalConnections) ~= "table" then State.globalConnections = {} end
local configPromptToken = 0


local function trackConnection(conn)
    if conn then table.insert(State.globalConnections, conn) end
    return conn
end

local function cleanup()
    configPromptToken = configPromptToken + 1
    if State.activeGui then pcall(function() State.activeGui:Destroy() end) end

    local function cleanTarget(target)
        if target then
            for _, gui in ipairs(target:GetChildren()) do
                if gui:IsA("ScreenGui") and (gui.Name == "BeBetter" or gui.Name == "BeBetterConfigPrompt" or gui.Name == "BeBetterKeySystem") then
                    pcall(function() gui:Destroy() end)
                end
            end
        end
    end

    local __lp = game.Players.LocalPlayer
    if __lp then cleanTarget(__lp:FindFirstChild("PlayerGui")) end

    cleanTarget(CoreGui)

    for _, conn in ipairs(State.globalConnections) do
        if conn and conn.Connected then pcall(function() conn:Disconnect() end) end
    end
    State.globalConnections = {}
    State.activeGui = nil
end

local function bbWarn(api, message) warn("BeBetter | " .. tostring(api) .. ": " .. tostring(message)) end

local function bbSafeString(value, api, argName, fallback)
	if type(value) == "string" and value ~= "" then return value end
	if value ~= nil then bbWarn(api, "'" .. tostring(argName) .. "' must be a non-empty string. Using fallback '" .. tostring(fallback) .. "'.") end
	return fallback
end

local function bbSafeStringAllowEmpty(value, api, argName, fallback)
	if type(value) == "string" then return value end
	if value ~= nil then bbWarn(api, "'" .. tostring(argName) .. "' must be a string. Converting via tostring.") end
	return tostring(value ~= nil and value or fallback)
end

local function bbSafeNumber(value, api, argName, fallback)
	if type(value) == "number" and value == value then return value end
	if value ~= nil then bbWarn(api, "'" .. tostring(argName) .. "' must be a valid number. Using " .. tostring(fallback) .. ".") end
	return fallback
end

local function bbSafeBoolean(value, api, argName, fallback)
	if type(value) == "boolean" then return value end
	if value ~= nil then bbWarn(api, "'" .. tostring(argName) .. "' must be a boolean. Using " .. tostring(fallback) .. ".") end
	return fallback
end

local function bbSafeCallback(value, api)
	if type(value) == "function" then return value end
	if value ~= nil then bbWarn(api, "'Callback' must be a function. Using no-op callback.") end
	return function() end
end

local function bbSafeSettings(value, api)
	if type(value) == "table" then return value end
	if value ~= nil then bbWarn(api, "settings must be a table. Using empty settings.") end
	return {}
end

local function bbSafeTable(value, api, argName, fallback)
	if type(value) == "table" then return value end
	if value ~= nil then bbWarn(api, "'" .. tostring(argName) .. "' must be a table. Using default.") end
	return fallback or {}
end

local function bbSafeColor3(value, api, argName, fallback)
	if typeof(value) == "Color3" then return value end
	if value ~= nil then bbWarn(api, "'" .. tostring(argName) .. "' must be a Color3. Using default color.") end
	return fallback
end

local function bbSafeKeyCode(value, api, argName)
	if typeof(value) == "EnumItem" and value.EnumType == Enum.KeyCode then return value end
	if value ~= nil then bbWarn(api, "'" .. tostring(argName) .. "' must be Enum.KeyCode. Ignoring.") end
	return nil
end

local function bbMakeDummy(kind, reason)
	bbWarn(kind, "Control was not created because " .. tostring(reason) .. ". Returning dummy object.")

	local gui = Instance.new("ScreenGui")
	gui.Name = "BeBetterDummyGui"
	gui.Enabled = false

	local main = Instance.new("Frame")
	main.Name = "DummyMain"
	main.Parent = gui
	main.BackgroundTransparency = 1

	local shadow = Instance.new("Frame")
	shadow.Name = "DummyShadow"
	shadow.Parent = gui
	shadow.BackgroundTransparency = 1

	local chusFrame = Instance.new("ScrollingFrame")
	chusFrame.Name = "DummyChusFrame"
	chusFrame.Parent = main
	chusFrame.BackgroundTransparency = 1
	chusFrame.Size = UDim2.new(0, 0, 0, 0)

	local funcFrame = Instance.new("ScrollingFrame")
	funcFrame.Name = "DummyFuncFrame"
	funcFrame.Parent = main
	funcFrame.BackgroundTransparency = 1
	funcFrame.Size = UDim2.new(0, 0, 0, 0)

	local funcList = Instance.new("UIListLayout")
	funcList.Parent = funcFrame

	local button = Instance.new("TextButton")
	button.Name = "DummyButton"
	button.Parent = main
	button.BackgroundTransparency = 1
	button.Size = UDim2.new(0, 0, 0, 0)
	button.Text = ""

	local bgTarget = Instance.new("Frame")
	bgTarget.Name = "DummyBgTarget"
	bgTarget.Parent = button
	bgTarget.BackgroundTransparency = 1
	bgTarget.Size = UDim2.new(1, 0, 1, 0)

	local inputBox = Instance.new("TextBox")
	inputBox.Name = "DummyTextBox"
	inputBox.Parent = button
	inputBox.BackgroundTransparency = 1
	inputBox.Size = UDim2.new(1, 0, 1, 0)
	inputBox.Text = ""

	local keyButton = Instance.new("TextButton")
	keyButton.Name = "DummyKeyButton"
	keyButton.Parent = button
	keyButton.BackgroundTransparency = 1
	keyButton.Size = UDim2.new(0, 0, 0, 0)
	keyButton.Text = "..."

	local dummy = {
		IsDummy = true,
		Name = tostring(kind),
		Instance = button,
		Gui = gui,
		Main = main,
		Shadow = shadow,
		ChusFrame = chusFrame,
		FuncFrame = funcFrame,
		FuncList = funcList,
		Button = button,
		BgTarget = bgTarget,
		InputBox = inputBox,
		KeyButton = keyButton,
		Tabs = {},
		ActiveTab = nil,
		State = false,
		Value = 0,
		Color = Color3.fromRGB(255, 255, 255),
		CurrentOption = "",
		Waiting = false,
		Text = "",
		_configRegistry = {},
		_idUsed = {},
		_pendingConfig = nil,
		_configFile = "BeBetter_dummy.json",
	}

	dummy._window = dummy

	function dummy:Set(...) bbWarn(kind, "Dummy control method 'Set' ignored.") end
	function dummy:Get(...)
		bbWarn(kind, "Dummy control method 'Get' ignored.")
		return nil
	end

	function dummy:GetText(...) return "" end
	function dummy:GetValue(...) return nil end
	function dummy:GetType(...) return "string" end
	function dummy:Refresh(...) bbWarn(kind, "Dummy control method 'Refresh' ignored.") end

	return setmetatable(dummy, {
		__index = function(_, methodName)
			return function(_, ...)
				if BB_CREATOR_METHODS[methodName] then return bbMakeDummy(tostring(kind) .. ":" .. tostring(methodName), "called on dummy object") end
				bbWarn(kind, "Dummy control method '" .. tostring(methodName) .. "' ignored.")
				return nil
			end
		end,
	})
end

local function applyStroke(parent, thickness, color)
    if not parent or not parent.Parent then return nil end
    local stroke = Instance.new("UIStroke")
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Thickness = thickness or 1
    stroke.Transparency = 0
    stroke.Color = color or Color3.fromRGB(255, 255, 255)
    stroke.Parent = parent
    return stroke
end

local function applyCorner(parent, bl, br, tl, tr)
    if not parent then return nil end
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 4)
    if bl then corner.BottomLeftRadius = UDim.new(0, bl) end
    if br then corner.BottomRightRadius = UDim.new(0, br) end
    if tl then corner.TopLeftRadius = UDim.new(0, tl) end
    if tr then corner.TopRightRadius = UDim.new(0, tr) end
    corner.Parent = parent
    return corner
end

local function applyLensEffect(parent)
    if not parent then
        bbWarn("applyLensEffect", "parent is nil. Ignoring.")
        return nil
    end

    local target = parent
    local isTextElement = parent:IsA("TextButton") or parent:IsA("TextLabel") or parent:IsA("TextBox")

    if isTextElement then
        target = Instance.new("Frame")
        target.Name = "LensEffectBG"
        target.Parent = parent
        target.Size = UDim2.new(1, 0, 1, 0)
        target.BackgroundColor3 = parent.BackgroundColor3
        target.BackgroundTransparency = parent.BackgroundTransparency
        target.ZIndex = parent.ZIndex - 1
        parent.BackgroundTransparency = 1
        local existingCorner = parent:FindFirstChildOfClass("UICorner")
        if existingCorner then existingCorner.Parent = target end
        local existingStroke = parent:FindFirstChildOfClass("UIStroke")
        if existingStroke then existingStroke.Parent = target end
    end
    
    local highlight = Instance.new("UIGradient")
    highlight.Rotation = 45

    highlight.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.3, 0.7),
        NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(0.7, 0.7),
        NumberSequenceKeypoint.new(1, 0.9)
    })
    highlight.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(200, 220, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255))
    })

    highlight.Parent = target

    local aberration = Instance.new("UIGradient")
    aberration.Rotation = 135

    aberration.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.4, 0.95),
        NumberSequenceKeypoint.new(0.6, 0.95), NumberSequenceKeypoint.new(1, 0.8)
    })
    aberration.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 100, 100)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 100, 255))
    })

    aberration.Parent = target

    local innerShadow = Instance.new("ImageLabel")
    innerShadow.Name = "LensInnerShadow"
    innerShadow.Parent = target
    innerShadow.BackgroundTransparency = 1
    innerShadow.Size = UDim2.new(1, 0, 1, 0)
    innerShadow.Position = UDim2.new(0, 0, 0, 0)
    innerShadow.ScaleType = Enum.ScaleType.Slice
    innerShadow.SliceCenter = Rect.new(50, 50, 50, 50)
    innerShadow.Image = "rbxassetid://14236573"
    innerShadow.ImageTransparency = 0.7
    innerShadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
    innerShadow.ZIndex = target.ZIndex - 1

    if isTextElement then
        local textGradient = Instance.new("UIGradient")
        textGradient.Rotation = 90
        textGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(210, 235, 255)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 200, 255))})
        textGradient.Transparency = NumberSequence.new(0)
        textGradient.Parent = parent
    end

    return {Highlight = highlight, Aberration = aberration, InnerShadow = innerShadow, Background = target}
end

local function addPressAnimation(button)
    if not button or not button:IsA("GuiButton") then return end

    local originalTransparency = button.BackgroundTransparency
    local fadeInfo = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local downInfo = TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local upInfo = TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    local PRESS_SCALE = 0.92

    local uiScale = button:FindFirstChildOfClass("UIScale")
    if not uiScale then
        uiScale = Instance.new("UIScale")
        uiScale.Scale = 1
        uiScale.Parent = button
    end

    local basePX, basePY = 0, 0
    local compX, compY = 0, 0
    local armed = false

    local function press()
        local ax, ay = button.AbsoluteSize.X, button.AbsoluteSize.Y
        if ax <= 0 or ay <= 0 then return end
        basePX = button.Position.X.Offset; basePY = button.Position.Y.Offset
        compX = ax * (1 - PRESS_SCALE) / 2; compY = ay * (1 - PRESS_SCALE) / 2
        armed = true
        TweenService:Create(uiScale, downInfo, {Scale = PRESS_SCALE}):Play()
        TweenService:Create(button, downInfo, {Position = UDim2.new(button.Position.X.Scale, basePX + compX, button.Position.Y.Scale, basePY + compY)}):Play()
        TweenService:Create(button, fadeInfo, {BackgroundTransparency = math.clamp(originalTransparency - 0.2, 0, 1)}):Play()
    end

    local function release()
        if not armed then return end
        armed = false
        TweenService:Create(uiScale, upInfo, {Scale = 1}):Play()
        TweenService:Create(button, upInfo, {Position = UDim2.new(button.Position.X.Scale, basePX, button.Position.Y.Scale, basePY)}):Play()
        TweenService:Create(button, fadeInfo, {BackgroundTransparency = originalTransparency}):Play()
    end

    button.MouseButton1Down:Connect(press)
    button.MouseButton1Up:Connect(release)
    button.MouseLeave:Connect(release)
end

local function addShimmer(parent)
    if not parent then return nil end
    parent.ClipsDescendants = true

    local bar = Instance.new("Frame")
    bar.Name = "Shimmer"
    bar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    bar.BackgroundTransparency = 0
    bar.BorderSizePixel = 0
    bar.Size = UDim2.new(0, SHIMMER_WIDTH, 1, 0)
    bar.Position = UDim2.new(0, -SHIMMER_WIDTH, 0, 0)
    bar.ZIndex = parent.ZIndex
    bar.Parent = parent

    local grad = Instance.new("UIGradient")
    grad.Rotation = 0
    grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 255, 255))
    grad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0,   1),
        NumberSequenceKeypoint.new(0.5, 0.4),
        NumberSequenceKeypoint.new(1,   1)})
    grad.Parent = bar

    local running = true
    local currentTween = nil

    local function stop()
        running = false
        if currentTween then pcall(function() currentTween:Cancel() end) end
    end

    task.spawn(function()
        while running do
            if not parent or not parent.Parent then break end

            bar.Position = UDim2.new(0, -SHIMMER_WIDTH, 0, 0)
            currentTween = TweenService:Create(bar,
                TweenInfo.new(SHIMMER_SPEED, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                {Position = UDim2.new(0, SHIMMER_TRAVEL, 0, 0)})
            currentTween:Play()
            currentTween.Completed:Wait()

            if not running then break end
            task.wait(SHIMMER_PAUSE)
        end

        pcall(function() bar:Destroy() end)
    end)

    return { Stop = stop, Instance = bar }
end

local function buildFlow(phi)
	local N = math.clamp(FLOW_SAMPLES, 1, 19)
	local kp = {}

	for i = 0, N do
		local x = i / N
		local w = 0.5 - 0.5 * math.cos(2 * math.pi * (FLOW_WAVES * x - phi))
		local base = FLOW_MID:Lerp(FLOW_DARK, x)
		local c = base:Lerp(FLOW_PEAK, w * FLOW_AMP)
		table.insert(kp, ColorSequenceKeypoint.new(x, c))
	end

	return ColorSequence.new(kp)
end

local function addFlowGradient(gradient)
	if not gradient then return nil end

	local running = true
	local phi = 0
	local last = tick()
	local function stop() running = false end

	task.spawn(function()
		while running do
			local now = tick()
			local dt = math.min(now - last, 0.1)
			last = now
			phi = (phi + dt * FLOW_SPEED) % 1
			if gradient and gradient.Parent then gradient.Color = buildFlow(phi)
            else break end
			task.wait(1 / FLOW_FPS)
		end
	end)

	return { Stop = stop }
end

local function setupScrolling(frame, listLayout, extraPadding)
	if not frame or not listLayout then return end
	if not frame:IsA("ScrollingFrame") then return end
	if frame:GetAttribute("BeBetterSmoothScroll") then return end
    
	frame:SetAttribute("BeBetterSmoothScroll", true)

    local screenGui = frame:FindFirstAncestorOfClass("ScreenGui")
    extraPadding = extraPadding or 18
	local wheelImpulse = 550
	local maxVel = 2500
	local damping = 5
	local position = 0
	local velocity = 0
	local lastObserved = 0
	local internal = false
	local hovered = false
	local lastWheelTime = -10
	local externalTweenUntil = -10

	local function isGuiActive()
		if not frame.Parent then return false end
		if screenGui and (not screenGui.Parent or not screenGui.Enabled) then return false end
		return true
	end

	local function getMaxScroll() return math.max(0, frame.CanvasSize.Y.Offset - frame.AbsoluteSize.Y) end

	local function writeCanvas(y)
		internal = true
		frame.CanvasPosition = Vector2.new(frame.CanvasPosition.X, y)
		internal = false
		lastObserved = y
	end

	local function syncFromFrame()
		local y = math.clamp(frame.CanvasPosition.Y, 0, getMaxScroll())
		position = y
		velocity = 0
		lastObserved = y
	end

	local function updateCanvas()
		if frame and frame.Parent and listLayout and listLayout.Parent then frame.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + extraPadding) end
	end

	trackConnection(listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas))
	task.delay(0.1, updateCanvas)

	trackConnection(frame.MouseEnter:Connect(function()
		if frame.Visible and isGuiActive() then hovered = true end
	end))

	trackConnection(frame.MouseLeave:Connect(function() hovered = false end))

	trackConnection(UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseWheel then return end
		if not hovered or not frame.Visible or not isGuiActive() then return end
		velocity = math.clamp(velocity + (-input.Position.Z * wheelImpulse), -maxVel, maxVel)
		lastWheelTime = tick()
		externalTweenUntil = -10
	end))

	trackConnection(frame:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if internal then return end

		local realY = frame.CanvasPosition.Y
		if not frame.Visible or not isGuiActive() then
			position = math.clamp(realY, 0, getMaxScroll())
			velocity = 0
			lastObserved = realY
			return
		end

		local dtWheel = tick() - lastWheelTime
		if tick() - lastWheelTime < 0.4 then lastObserved = realY
		else
			position = math.clamp(realY, 0, getMaxScroll())
			velocity = 0
			externalTweenUntil = tick() + 0.08
			lastObserved = realY
		end
	end))

	trackConnection(frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then syncFromFrame() end
	end))

	if screenGui then
		trackConnection(screenGui:GetPropertyChangedSignal("Enabled"):Connect(function()
			if screenGui.Enabled then syncFromFrame() end
		end))
	end

	trackConnection(RunService.RenderStepped:Connect(function(dt)
		if not isGuiActive() then return end
		if not frame.Visible or frame.AbsoluteSize.Y <= 0 then return end

		local maxScroll = getMaxScroll()

		velocity = velocity * math.exp(-damping * dt)
		if math.abs(velocity) < 0.5 then velocity = 0 end

		position = position + velocity * dt
		if position < 0 then
			position = 0
			if velocity < 0 then velocity = 0 end
		elseif position > maxScroll then
			position = maxScroll
			if velocity > 0 then velocity = 0 end
		end

		if tick() < externalTweenUntil then
			lastObserved = frame.CanvasPosition.Y
			return
		end

		local y = math.clamp(position, 0, maxScroll)
		if math.abs(frame.CanvasPosition.Y - y) > 0.01 then writeCanvas(y) end
	end))

	syncFromFrame()
end

local function fsAvailable() return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function" end
local function fsWrite(path, content) if type(writefile) == "function" then pcall(writefile, path, content) end end
local function fsRead(path)
	if type(readfile) == "function" then
		local ok, r = pcall(readfile, path)
		if ok then return r end
	end
	return nil
end
local function fsIs(path)
	if type(isfile) == "function" then
		local ok, r = pcall(isfile, path)
		return ok and r or false
	end
	return false
end
local function buildConfigFileName(name)
	local s = tostring(name or "Default"):gsub("[^A-Za-z0-9_%-]", "_")
	local place = tostring(game.PlaceId or 0)
	return "BeBetter_" .. place .. "_" .. s .. ".json"
end

local function askLoadConfig(fileName)
	local dialogState = "hidden"
	local wantLoad = false
	local guiDestroyed = false
	local restoring = false
	local requestOpen = nil
	local boxTween = nil
	local shadowTween = nil
    local animToken = 0

	pcall(function()
		for _, t in ipairs({CoreGui, game.Players.LocalPlayer:FindFirstChild("PlayerGui")}) do
			if t then
				for _, g in ipairs(t:GetChildren()) do
					if g.Name == "BeBetterConfigPrompt" then g:Destroy() end
				end
			end
		end
	end)

	local dg = Instance.new("ScreenGui")
	dg.Name = "BeBetterConfigPrompt"
	dg.ResetOnSpawn = false
	dg.IgnoreGuiInset = true
	dg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	dg.Enabled = false
	dg.DisplayOrder = 1000000
	local playerGui = game.Players.LocalPlayer:FindFirstChild("PlayerGui")
	local inCoreGui = false

	pcall(function()
		dg.Parent = CoreGui
		if dg.Parent == CoreGui then inCoreGui = true end
	end)

	if not inCoreGui or dg.Parent ~= CoreGui then
		if playerGui then dg.Parent = playerGui end
	end

	local function restoreGui()
		if restoring then return end
		if guiDestroyed or not dg or dg.Parent then return end

		restoring = true

		task.spawn(function()
			local success = pcall(function()
				if guiDestroyed or not dg or dg.Parent then return end

				if inCoreGui then dg.Parent = CoreGui
				else
					local pg = game.Players.LocalPlayer:WaitForChild("PlayerGui", 5)
					if pg then dg.Parent = pg end
				end
			end)

			if not success then guiDestroyed = true end
			restoring = false

			if not guiDestroyed and dg and dg.Parent and dialogState == "shown" and requestOpen then task.defer(requestOpen) end
		end)
	end

	local ancestryConn = trackConnection(dg.AncestryChanged:Connect(restoreGui))
	local parentConn = trackConnection(dg:GetPropertyChangedSignal("Parent"):Connect(restoreGui))
	local charConn = trackConnection(game.Players.LocalPlayer.CharacterAdded:Connect(function() task.delay(0.1, restoreGui) end))
	local destroyingConn

	pcall(function()
		destroyingConn = trackConnection(dg.Destroying:Connect(function() guiDestroyed = true end))
	end)

	local DIALOG_W, DIALOG_H = 270, 120
	local SHADOW_PAD = 12

	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Parent = dg
	shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	shadow.BackgroundTransparency = 0.85
	shadow.BorderSizePixel = 0
	shadow.AnchorPoint = Vector2.new(0.5, 0.5)
	shadow.Position = UDim2.new(0.5, 0, 0.5, 0)
	shadow.Size = UDim2.fromOffset(0, 0)
	shadow.ZIndex = 0
	applyCorner(shadow, 8, 8, 8, 8)

	local box = Instance.new("Frame")
	box.Parent = dg
	box.BackgroundColor3 = Color3.fromRGB(0, 35, 41)
	box.BackgroundTransparency = 0.1
	box.BorderSizePixel = 0
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.new(0.5, 0, 0.5, 0)
	box.Size = UDim2.fromOffset(0, 0)
	box.ZIndex = 1
	box.ClipsDescendants = true
	applyCorner(box, 8, 8, 8, 8)
	applyStroke(box, 3)

	local function setStrokesEnabled(parent, enabled)
		if not parent then return end

		for _, obj in ipairs(parent:GetDescendants()) do
			if obj:IsA("UIStroke") then obj.Enabled = enabled end
		end
	end

	local function cancelPromptTweens()
		if boxTween then
			pcall(function() boxTween:Cancel() end)
			boxTween = nil
		end

		if shadowTween then
			pcall(function() shadowTween:Cancel() end)
			shadowTween = nil
		end
	end

	local function playOpen()
		animToken = animToken + 1
		if guiDestroyed or not dg or not dg.Parent then return end

		cancelPromptTweens()

		dg.Enabled = true
		box.Visible = true
		shadow.Visible = true

		setStrokesEnabled(box, true)

		boxTween = TweenService:Create(
			box,
			TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{Size = UDim2.fromOffset(DIALOG_W, DIALOG_H)})

		shadowTween = TweenService:Create(
			shadow,
			TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{Size = UDim2.fromOffset(DIALOG_W + SHADOW_PAD * 2, DIALOG_H + SHADOW_PAD * 2)})

		boxTween:Play()
		shadowTween:Play()
	end

	local function playClose()
		animToken = animToken + 1
		local token = animToken
		if guiDestroyed or not dg or not dg.Parent then return end

		cancelPromptTweens()

		dg.Enabled = true
		box.Visible = true
		shadow.Visible = true

		setStrokesEnabled(box, true)

		boxTween = TweenService:Create(
			box,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{Size = UDim2.fromOffset(0, 0)})

		shadowTween = TweenService:Create(
			shadow,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{Size = UDim2.fromOffset(0, 0)})

		boxTween:Play()
		shadowTween:Play()

		task.delay(0.32, function()
			if token ~= animToken then return end
			if guiDestroyed or not dg or not dg.Parent then return end

			if dialogState == "hidden" or dialogState == "done" then
				pcall(function()
					cancelPromptTweens()

					box.Size = UDim2.fromOffset(0, 0)
					shadow.Size = UDim2.fromOffset(0, 0)
					box.Visible = false
					shadow.Visible = false

					setStrokesEnabled(box, false)
					dg.Enabled = false
				end)
			end
		end)
	end

	requestOpen = playOpen

	local bar = Instance.new("Frame")
	bar.Parent = box
	bar.BackgroundColor3 = Color3.fromRGB(0, 35, 41)
	bar.BackgroundTransparency = 0.5
	bar.BorderSizePixel = 0
	bar.Size = UDim2.new(1, 0, 0, 18)
	bar.ZIndex = 2
	applyCorner(bar, 0, 0, 8, 8)
	applyStroke(bar, 2)

	local ttl = Instance.new("TextLabel")
	ttl.Parent = bar
	ttl.BackgroundTransparency = 1
	ttl.Size = UDim2.new(1, 0, 1, 0)
	ttl.Font = DefaultFont
	ttl.Text = "Configuration"
	ttl.TextColor3 = Color3.fromRGB(255, 255, 255)
	ttl.TextSize = 15
	applyLensEffect(ttl)

	local msg = Instance.new("TextLabel")
	msg.Parent = box
	msg.BackgroundTransparency = 1
	msg.Position = UDim2.new(0, 0, 0, 26)
	msg.Size = UDim2.new(1, 0, 0, 40)
	msg.Font = DefaultFont
	msg.Text = "Load saved configuration?"
	msg.TextColor3 = Color3.fromRGB(255, 255, 255)
	msg.TextSize = 16
	msg.TextWrapped = true
	applyLensEffect(msg)

	local function mkBtn(text, x)
		local b = Instance.new("TextButton")
		b.Parent = box
		b.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
		b.BackgroundTransparency = 0.3
		b.BorderSizePixel = 0
		b.Position = UDim2.new(0, x, 0, 74)
		b.Size = UDim2.new(0, 110, 0, 32)
		b.Font = DefaultFont
		b.Text = text
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.TextSize = 16
		applyCorner(b)
		applyStroke(b, 2)
		applyLensEffect(b)
		addPressAnimation(b)

		return b
	end

	local yesBtn = mkBtn("Yes", 18)
	local noBtn = mkBtn("No", 140)

	yesBtn.MouseButton1Click:Connect(function()
		if dialogState ~= "shown" then return end
		wantLoad = true
		dialogState = "done"
	end)

	noBtn.MouseButton1Click:Connect(function()
		if dialogState ~= "shown" then return end
		wantLoad = false
		dialogState = "done"
	end)

	local rsConn = trackConnection(UserInputService.InputBegan:Connect(function(input, processed)
		if processed then return end
		if input.KeyCode ~= Enum.KeyCode.RightShift then return end
		if dialogState == "done" or guiDestroyed then return end

		if dialogState == "shown" then
			dialogState = "hidden"
			playClose()
		elseif dialogState == "hidden" then
			dialogState = "shown"
			playOpen()
		end
	end))

	local dragging = false
	local dragStart = nil
	local boxStartOffset = Vector2.new(0, 0)
	local targetOffset = Vector2.new(0, 0)

	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			boxStartOffset = targetOffset
		end
	end)

	local dragMoveConn = trackConnection(UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end

		local d = Vector2.new(input.Position.X, input.Position.Y) - dragStart
		targetOffset = boxStartOffset + d
	end))

	local dragEndConn = trackConnection(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end))

	local lerpConn = trackConnection(RunService.RenderStepped:Connect(function(dt)
		if guiDestroyed or not box or not box.Parent then return end

		local goal = UDim2.new(0.5, targetOffset.X, 0.5, targetOffset.Y)
		local alpha = math.clamp(dt * (dragging and 15 or 10), 0, 1)

		box.Position = box.Position:Lerp(goal, alpha)
		shadow.Position = box.Position
	end))

	UserInputService.MouseBehavior = Enum.MouseBehavior.Default

	dialogState = "shown"
	playOpen()

	while dialogState ~= "done" and not guiDestroyed do
		if dg and not dg.Parent then restoreGui() end
		task.wait()
	end

	local function disconnectAll()
		pcall(function() if ancestryConn then ancestryConn:Disconnect() end end)
		pcall(function() if parentConn then parentConn:Disconnect() end end)
		pcall(function() if charConn then charConn:Disconnect() end end)
		pcall(function() if destroyingConn then destroyingConn:Disconnect() end end)
		pcall(function() if rsConn then rsConn:Disconnect() end end)
		pcall(function() if dragMoveConn then dragMoveConn:Disconnect() end end)
		pcall(function() if dragEndConn then dragEndConn:Disconnect() end end)
		pcall(function() if lerpConn then lerpConn:Disconnect() end end)
	end

	if guiDestroyed or not dg or not dg.Parent then
		disconnectAll()
		return nil
	end

	playClose()
	task.wait(0.35)
	disconnectAll()
	pcall(function() dg:Destroy() end)

	if wantLoad then
		local ok, data = pcall(function() return HttpService:JSONDecode(fsRead(fileName)) end)
		if ok and type(data) == "table" then return data end
	end

	return nil
end

local bbRequestFunc
pcall(function()
    if type(request) == "function" then bbRequestFunc = request end
    if not bbRequestFunc and type(http_request) == "function" then bbRequestFunc = http_request end
    if not bbRequestFunc and type(http) == "table" and type(http.request) == "function" then bbRequestFunc = http.request end
    if not bbRequestFunc and type(syn) == "table" and type(syn.request) == "function" then bbRequestFunc = syn.request end
    if not bbRequestFunc and type(fluxus) == "table" and type(fluxus.request) == "function" then bbRequestFunc = fluxus.request
    end
end)

local function bbTrimString(value) return (tostring(value):gsub("^%s+", ""):gsub("%s+$", "")) end

local function bbKeyHash(value)
    local s = "BeBetterKey::" .. tostring(game.PlaceId or 0) .. "::" .. tostring(value)
    local h = 5381
    for i = 1, #s do h = ((h * 33) + string.byte(s, i)) % 2147483647 end
    return string.format("%08x", h)
end

local function bbEncodeSecret(value)
    local s = tostring(value)
    local t = {}
    for i = 1, #s do t[i] = (string.byte(s, i) + 171 + (i % 251)) % 256 end
    return t
end

local function bbDecodeSecret(t)
    if type(t) ~= "table" then return nil end

    local chars = {}

    for i = 1, #t do
        local v = tonumber(t[i])
        if not v then return nil end

        local b = (v - 171 - (i % 251)) % 256
        if b < 0 or b > 255 then return nil end

        table.insert(chars, string.char(b))
    end

    return table.concat(chars)
end

local function buildKeyFileName(name)
    local s = tostring(name or "Default"):gsub("[^A-Za-z0-9_%-]", "_")
    local place = tostring(game.PlaceId or 0)
    return "BeBetter_Key_" .. place .. "_" .. s .. ".key"
end

local function saveAcceptedKey(fileName, key)
    if not fsAvailable() then return end

    local ok, payload = pcall(function()
        return HttpService:JSONEncode({
            v = 2,
            h = bbKeyHash(key),
            d = bbEncodeSecret(key),
            t = os.time()})
    end)

    if ok and type(payload) == "string" then fsWrite(fileName, payload) end
end

local function loadAcceptedKeyData(fileName)
    if not fsAvailable() or not fsIs(fileName) then return nil end

    local raw = fsRead(fileName)
    if not raw then return nil end

    local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if ok and type(data) == "table" then return data end

    return nil
end

local function bbHttpGet(url)
    if type(bbRequestFunc) == "function" then
        local ok, res = pcall(function() return bbRequestFunc({Url = url, Method = "GET"}) end)
        if ok and type(res) == "table" and type(res.Body) == "string" and res.Body ~= "" then return res.Body end
    end

    local ok, body = pcall(function() return game:HttpGet(url) end)
    if ok and type(body) == "string" and body ~= "" then return body end

    return nil
end

local function runKeySystem(windowSettings)
    local ks = bbSafeTable(windowSettings.KeySettings, "CreateWindow.KeySystem", "KeySettings", {})
    local title = bbSafeString(ks.Title or windowSettings.Name, "KeySystem", "Title", "Key System")
    local subtitle = bbSafeStringAllowEmpty(ks.Subtitle, "KeySystem", "Subtitle", "Enter the key to run the script.")
    local note = bbSafeStringAllowEmpty(ks.Note, "KeySystem", "Note", "a standard key entry window ;)")
    local fileName = bbSafeStringAllowEmpty(ks.FileName or windowSettings.ConfigName or windowSettings.Name, "KeySystem", "FileName", "Default")
    local maxAttempts = bbSafeNumber(ks.MaxAttempts, "KeySystem", "MaxAttempts", 5)
    maxAttempts = math.floor(math.clamp(maxAttempts, 1, 999))
    local saveKey = bbSafeBoolean(ks.SaveKey, "KeySystem", "SaveKey", true)
    local allowClose = bbSafeBoolean(ks.AllowClose, "KeySystem", "AllowClose", true)
    local kickOnFail = bbSafeBoolean(ks.KickOnFail, "KeySystem", "KickOnFail", true)
    local grabKeyFromSite = bbSafeBoolean(ks.GrabKeyFromSite, "KeySystem", "GrabKeyFromSite", false)
    local keyFile = buildKeyFileName(fileName)
    local keyValidator = nil
    local keyList = {}

    if type(ks.Key) == "function" then keyValidator = ks.Key
    else
        local rawKeys = ks.Key

        if type(rawKeys) == "string" then rawKeys = { rawKeys } end

        if type(rawKeys) == "table" then
            for _, k in ipairs(rawKeys) do
                local keyString = tostring(k)
                if keyString ~= "" then table.insert(keyList, keyString) end
            end
        end

        if grabKeyFromSite then
            local fetched = {}

            for _, url in ipairs(keyList) do
                local body = bbHttpGet(tostring(url))
                if body then
                    for line in body:gmatch("[^\r\n]+") do
                        line = bbTrimString(line)
                        if line ~= "" then table.insert(fetched, line) end
                    end
                else bbWarn("KeySystem", "Could not fetch key list from URL: " .. tostring(url)) end
            end

            keyList = fetched
        end
    end

    local function isValidKey(input)
        input = bbTrimString(input)
        if input == "" then return false end

        if keyValidator then
            local ok, result = pcall(keyValidator, input)
            return ok and result == true
        end

        for _, k in ipairs(keyList) do if input == k then return true end end

        return false
    end

    if not keyValidator and #keyList == 0 then
        bbWarn("KeySystem", "No keys were provided. Blocking script.")
        return false
    end

    if saveKey then
        local saved = loadAcceptedKeyData(keyFile)

        if saved and type(saved.d) == "table" and type(saved.h) == "string" then
            local savedKey = bbDecodeSecret(saved.d)
            if savedKey and saved.h == bbKeyHash(savedKey) and isValidKey(savedKey) then return true end

            pcall(function() fsWrite(keyFile, HttpService:JSONEncode({ invalid = true })) end)
        end
    end

    local localPlayer = game.Players.LocalPlayer
    if not localPlayer then
        local deadline = tick() + 10
        while not localPlayer and tick() < deadline do
            task.wait(0.1)
            localPlayer = game.Players.LocalPlayer
        end
    end

    local function cleanOld(target)
        if target then
            for _, gui in ipairs(target:GetChildren()) do
                if gui:IsA("ScreenGui") and gui.Name == "BeBetterKeySystem" then pcall(function() gui:Destroy() end) end
            end
        end
    end

    pcall(function() if localPlayer then cleanOld(localPlayer:FindFirstChild("PlayerGui")) end end)
    pcall(function() cleanOld(CoreGui) end)

    local passed = false
    local closed = false
    local guiDestroyed = false
    local acceptedKey = nil
    local attempts = maxAttempts

    local dg = Instance.new("ScreenGui")
    dg.Name = "BeBetterKeySystem"
    dg.ResetOnSpawn = false
    dg.IgnoreGuiInset = true
    dg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    dg.DisplayOrder = 1000000
    dg.Enabled = false

    local inCoreGui = false
    pcall(function()
        dg.Parent = CoreGui
        if dg.Parent == CoreGui then inCoreGui = true end
    end)

    if not inCoreGui or dg.Parent ~= CoreGui then
        local playerGui = localPlayer and localPlayer:FindFirstChild("PlayerGui")
        if playerGui then dg.Parent = playerGui end
    end

    if not dg or not dg.Parent then
        bbWarn("KeySystem", "Could not create key system GUI.")
        pcall(function() dg:Destroy() end)
        return false
    end

    local conns = {}
    local function track(conn)
        if conn then table.insert(conns, conn) end
        return conn
    end

    local function disconnectAll()
        for _, conn in ipairs(conns) do pcall(function() conn:Disconnect() end) end
        conns = {}
    end

    local restoring = false
    local function restoreGui()
        if restoring or guiDestroyed or not dg or dg.Parent then return end
        restoring = true

        task.spawn(function()
            pcall(function()
                if guiDestroyed or not dg or dg.Parent then return end
                if inCoreGui then dg.Parent = CoreGui
                else
                    local pg = game.Players.LocalPlayer and game.Players.LocalPlayer:WaitForChild("PlayerGui", 5)
                    if pg then dg.Parent = pg end
                end
            end)

            restoring = false
        end)
    end

    track(dg.AncestryChanged:Connect(restoreGui))
    track(dg:GetPropertyChangedSignal("Parent"):Connect(restoreGui))
    track(dg:GetPropertyChangedSignal("Enabled"):Connect(function()
        if not dg.Enabled and not passed and not closed and not guiDestroyed then dg.Enabled = true end
    end))

    pcall(function() track(dg.Destroying:Connect(function() guiDestroyed = true end)) end)

    if localPlayer then
        pcall(function()
            track(localPlayer.CharacterAdded:Connect(function() task.delay(0.1, restoreGui) end))
        end)
    end

    local KEY_W, KEY_H = 330, 215
    local SHADOW_PAD = 12
    local normalColor = Color3.fromRGB(255, 255, 255)
    local errorColor = Color3.fromRGB(255, 90, 90)
    local successColor = Color3.fromRGB(130, 255, 180)

    local shadow = Instance.new("Frame")
    shadow.Name = "Shadow"
    shadow.Parent = dg
    shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    shadow.BackgroundTransparency = 0.85
    shadow.BorderSizePixel = 0
    shadow.AnchorPoint = Vector2.new(0.5, 0.5)
    shadow.Position = UDim2.new(0.5, 0, 0.5, 0)
    shadow.Size = UDim2.fromOffset(0, 0)
    shadow.ZIndex = 0
    applyCorner(shadow)

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Parent = dg
    main.BackgroundColor3 = Color3.fromRGB(0, 35, 41)
    main.BackgroundTransparency = 0.1
    main.BorderSizePixel = 0
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.Size = UDim2.fromOffset(0, 0)
    main.ZIndex = 1
    main.ClipsDescendants = true
    applyCorner(main)
    local mainStroke = applyStroke(main, 3)

    pcall(function() track(main.Destroying:Connect(function() guiDestroyed = true end)) end)

    local topBar = Instance.new("Frame")
    topBar.Name = "TopBar"
    topBar.Parent = main
    topBar.BackgroundColor3 = Color3.fromRGB(0, 35, 41)
    topBar.BackgroundTransparency = 0.5
    topBar.BorderSizePixel = 0
    topBar.Size = UDim2.new(1, 0, 0, 18)
    topBar.ZIndex = 2
    applyCorner(topBar)
    applyStroke(topBar, 2)

    local topTitle = Instance.new("TextLabel")
    topTitle.Parent = topBar
    topTitle.BackgroundTransparency = 1
    topTitle.Position = UDim2.new(0, 6, 0, 0)
    topTitle.Size = UDim2.new(1, -40, 1, 0)
    topTitle.Font = DefaultFont
    topTitle.Text = title
    topTitle.TextColor3 = normalColor
    topTitle.TextSize = 15
    topTitle.TextXAlignment = Enum.TextXAlignment.Left
    topTitle.TextTruncate = Enum.TextTruncate.AtEnd
    topTitle.ZIndex = 4
    applyLensEffect(topTitle)

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Parent = topBar
    closeBtn.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
    closeBtn.BackgroundTransparency = 0.3
    closeBtn.BorderSizePixel = 0
    closeBtn.Size = UDim2.new(0, 28, 0, 14)
    closeBtn.Position = UDim2.new(1, -32, 0.5, -7)
    closeBtn.Font = DefaultFont
    closeBtn.Text = "X"
    closeBtn.TextColor3 = normalColor
    closeBtn.TextSize = 13
    closeBtn.ZIndex = 5
    closeBtn.Visible = allowClose
    applyCorner(closeBtn)
    applyStroke(closeBtn, 1.5)
    applyLensEffect(closeBtn)
    addPressAnimation(closeBtn)

    local subtitleLabel = Instance.new("TextLabel")
    subtitleLabel.Parent = main
    subtitleLabel.BackgroundTransparency = 1
    subtitleLabel.Position = UDim2.new(0, 10, 0, 26)
    subtitleLabel.Size = UDim2.new(1, -20, 0, 18)
    subtitleLabel.Font = DefaultFont
    subtitleLabel.Text = subtitle
    subtitleLabel.TextColor3 = normalColor
    subtitleLabel.TextSize = 16
    subtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    subtitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
    subtitleLabel.ZIndex = 3
    applyLensEffect(subtitleLabel)

    local noteLabel = Instance.new("TextLabel")
    noteLabel.Parent = main
    noteLabel.BackgroundTransparency = 1
    noteLabel.Position = UDim2.new(0, 10, 0, 48)
    noteLabel.Size = UDim2.new(1, -20, 0, 32)
    noteLabel.Font = DefaultFont
    noteLabel.Text = note
    noteLabel.TextColor3 = Color3.fromRGB(210, 235, 255)
    noteLabel.TextSize = 13
    noteLabel.TextWrapped = true
    noteLabel.TextXAlignment = Enum.TextXAlignment.Left
    noteLabel.TextYAlignment = Enum.TextYAlignment.Top
    noteLabel.ZIndex = 3
    applyLensEffect(noteLabel)

    local inputFrame = Instance.new("Frame")
    inputFrame.Name = "InputFrame"
    inputFrame.Parent = main
    inputFrame.BackgroundColor3 = Color3.fromRGB(0, 25, 60)
    inputFrame.BackgroundTransparency = 0.2
    inputFrame.BorderSizePixel = 0
    inputFrame.Position = UDim2.new(0, 10, 0, 88)
    inputFrame.Size = UDim2.new(1, -20, 0, 30)
    inputFrame.ClipsDescendants = true
    inputFrame.ZIndex = 3
    applyCorner(inputFrame)
    applyLensEffect(inputFrame)
    local inputStroke = applyStroke(inputFrame, 2, Color3.fromRGB(255, 255, 255))

    local inputBox = Instance.new("TextBox")
    inputBox.Name = "InputBox"
    inputBox.Parent = inputFrame
    inputBox.BackgroundTransparency = 1
    inputBox.Position = UDim2.new(0, 8, 0, 0)
    inputBox.Size = UDim2.new(1, -16, 1, 0)
    inputBox.Font = DefaultFont
    inputBox.PlaceholderText = "Key..."
    inputBox.PlaceholderColor3 = Color3.fromRGB(120, 180, 255)
    inputBox.Text = ""
    inputBox.TextColor3 = normalColor
    inputBox.TextSize = 15
    inputBox.TextXAlignment = Enum.TextXAlignment.Left
    inputBox.ClearTextOnFocus = false
    inputBox.ZIndex = 5
    applyLensEffect(inputBox)

    pcall(function() inputBox.Password = true end)

    local submitBtn = Instance.new("TextButton")
    submitBtn.Name = "SubmitBtn"
    submitBtn.Parent = main
    submitBtn.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
    submitBtn.BackgroundTransparency = 0.3
    submitBtn.BorderSizePixel = 0
    submitBtn.Position = UDim2.new(0, 10, 0, 126)
    submitBtn.Size = UDim2.new(1, -20, 0, 32)
    submitBtn.Font = DefaultFont
    submitBtn.Text = "Confirm"
    submitBtn.TextColor3 = normalColor
    submitBtn.TextSize = 16
    submitBtn.ZIndex = 3
    applyCorner(submitBtn)
    applyStroke(submitBtn, 2)
    applyLensEffect(submitBtn)
    addPressAnimation(submitBtn)

    local statusLabel = Instance.new("TextLabel")
    statusLabel.Parent = main
    statusLabel.BackgroundTransparency = 1
    statusLabel.Position = UDim2.new(0, 10, 0, 166)
    statusLabel.Size = UDim2.new(1, -20, 0, 18)
    statusLabel.Font = DefaultFont
    statusLabel.Text = ""
    statusLabel.TextColor3 = normalColor
    statusLabel.TextSize = 14
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
    statusLabel.ZIndex = 3
    applyLensEffect(statusLabel)

    local function setStatus(text, color)
        statusLabel.Text = tostring(text)
        statusLabel.TextColor3 = color or normalColor
    end

    local flashToken = 0
    local busy = false

    local function flashError()
        flashToken = flashToken + 1
        local my = flashToken

        if inputStroke then TweenService:Create(inputStroke, TweenInfo.new(0.1), { Color = errorColor }):Play() end
        if mainStroke then TweenService:Create(mainStroke, TweenInfo.new(0.1), { Color = errorColor }):Play() end

        task.delay(0.35, function()
            if my ~= flashToken then return end
            if inputStroke and inputStroke.Parent then TweenService:Create(inputStroke, TweenInfo.new(0.3), { Color = Color3.fromRGB(255, 255, 255) }):Play() end
            if mainStroke and mainStroke.Parent then TweenService:Create(mainStroke, TweenInfo.new(0.3), { Color = Color3.fromRGB(255, 255, 255) }):Play() end
        end)
    end

    local function submit()
        if busy or passed or closed or guiDestroyed then return end
        busy = true

        local value = bbTrimString(inputBox.Text)
        if value == "" then
            flashError()
            setStatus("Enter key.", errorColor)
            busy = false
            return
        end

        if closed or guiDestroyed then return end

        local valid = isValidKey(value)
        if valid then
            acceptedKey = value
            passed = true
            setStatus("Key accepted.", successColor)
            return
        end

        attempts = attempts - 1
        flashError()
        inputBox.Text = ""

        if attempts <= 0 then
            setStatus("The attempts are over.", errorColor)

            if kickOnFail then
                task.delay(0.35, function()
                    pcall(function() if game.Players.LocalPlayer then game.Players.LocalPlayer:Kick("BeBetter | Wrong Key") end end)
                    pcall(function() game:Shutdown() end)
                    closed = true
                end)
            else task.delay(0.35, function() closed = true end) end
        else
            setStatus("Invalid key, attempts left: " .. attempts, errorColor)
            busy = false
        end
    end

    submitBtn.MouseButton1Click:Connect(submit)
    inputBox.FocusLost:Connect(function(enterPressed) if enterPressed then submit() end end)

    if allowClose then closeBtn.MouseButton1Click:Connect(function() if not passed then closed = true end end) end

    local dragging = false
    local dragStart = nil
    local startPos = nil
    local targetPos = main.Position

    topBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = targetPos
        end
    end)

    track(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            if not dragStart or not startPos then return end

            local current = Vector2.new(input.Position.X, input.Position.Y)
            local delta = current - dragStart

            targetPos = UDim2.new(0.5, startPos.X.Offset + delta.X, 0.5, startPos.Y.Offset + delta.Y)
        end
    end))

    track(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end))

    local function safeClamp(value, minValue, maxValue)
        if minValue > maxValue then return (minValue + maxValue) * 0.5 end
        return math.clamp(value, minValue, maxValue)
    end

    track(RunService.RenderStepped:Connect(function(dt)
        if guiDestroyed or not dg or not dg.Parent or not main or not main.Parent then
            if main and not main.Parent then guiDestroyed = true end
            return
        end

        local camera = workspace.CurrentCamera

        if camera then
            local viewportSize = camera.ViewportSize
            local halfW = main.Size.X.Offset / 2
            local halfH = main.Size.Y.Offset / 2

            local minOffsetX = halfW - (viewportSize.X * 0.5)
            local maxOffsetX = (viewportSize.X * 0.5) - halfW

            local minOffsetY = halfH - (viewportSize.Y * 0.5)
            local maxOffsetY = (viewportSize.Y * 0.5) - halfH

            local x = safeClamp(targetPos.X.Offset, minOffsetX, maxOffsetX)
            local y = safeClamp(targetPos.Y.Offset, minOffsetY, maxOffsetY)

            targetPos = UDim2.new(0.5, x, 0.5, y)
        end

        local alpha = math.clamp(dt * (dragging and 15 or 10), 0, 1)

        main.Position = main.Position:Lerp(targetPos, alpha)
        shadow.Position = main.Position
    end))

    local function playOpen()
        if guiDestroyed or not dg or not dg.Parent then return end

        dg.Enabled = true
        main.Visible = true
        shadow.Visible = true

        TweenService:Create(
            main,
            TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            { Size = UDim2.fromOffset(KEY_W, KEY_H) }
        ):Play()

        TweenService:Create(
            shadow,
            TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            { Size = UDim2.fromOffset(KEY_W + SHADOW_PAD * 2, KEY_H + SHADOW_PAD * 2) }
        ):Play()
    end

    local function playClose()
        if guiDestroyed or not dg or not dg.Parent then return end

        TweenService:Create(
            main,
            TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { Size = UDim2.fromOffset(0, 0) }
        ):Play()

        TweenService:Create(
            shadow,
            TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { Size = UDim2.fromOffset(0, 0) }
        ):Play()

        task.delay(0.32, function() pcall(function() if dg then dg.Enabled = false end end) end)
    end

    setStatus("Attempts left: " .. attempts)
    playOpen()

    pcall(function() UserInputService.MouseBehavior = Enum.MouseBehavior.Default end)

    while not passed and not closed and not guiDestroyed do
        if dg and not dg.Parent then restoreGui() end
        task.wait()
    end

    if passed and saveKey and acceptedKey and fsAvailable() then saveAcceptedKey(keyFile, acceptedKey) end
    playClose()
    task.wait(0.35)
    disconnectAll()

    pcall(function() if dg then dg:Destroy() end end)

    return passed
end

function BeBetter:CreateWindow(arg1, arg2)
    if self ~= BeBetter then return bbMakeDummy("Window", "BeBetter:CreateWindow must be called as BeBetter:CreateWindow(name) or BeBetter:CreateWindow(settings)") end

    local settings
    if type(arg1) == "table" then settings = bbSafeSettings(arg1, "CreateWindow")
    else
        settings = bbSafeSettings(arg2, "CreateWindow")
        settings.Name = arg1
    end

    local name = bbSafeString(settings.Name, "CreateWindow", "Name", "BeBetter")

    cleanup()

    if type(settings.KeySystem) == "table" and type(settings.KeySettings) ~= "table" then settings.KeySettings = settings.KeySystem end

    local keySystemEnabled = (
        settings.KeySystem == true
        or settings.KeySystem == 1
        or tostring(settings.KeySystem) == "true"
        or tostring(settings.KeySystem) == "1"
        or type(settings.KeySystem) == "table")

    if keySystemEnabled then
        local keyPassed = runKeySystem(settings)
        if not keyPassed then return bbMakeDummy("Window", "Key system was not completed") end
    end

    local localPlayer = game.Players.LocalPlayer
    if not localPlayer then
        bbWarn("CreateWindow", "LocalPlayer is not available yet. Waiting up to 10 seconds...")
        local deadline = tick() + 10
        while not localPlayer and tick() < deadline do
            task.wait(0.1)
            localPlayer = game.Players.LocalPlayer
        end
    end

    if not localPlayer then return bbMakeDummy("Window", "LocalPlayer is not available") end

    local self = setmetatable({}, Window)

    local gui = Instance.new("ScreenGui")
    gui.Name = "BeBetter"
    gui.ResetOnSpawn = false

    local playerGui = localPlayer:FindFirstChild("PlayerGui")
    if not playerGui then
        local ok, pg = pcall(function() return localPlayer:WaitForChild("PlayerGui", 10) end)
        if ok then playerGui = pg end
    end

    local inCoreGui = false

    pcall(function()
        gui.Parent = CoreGui
        if gui.Parent == CoreGui then inCoreGui = true end
    end)

    if not inCoreGui then
        if playerGui then gui.Parent = playerGui
        else bbWarn("CreateWindow", "PlayerGui/CoreGui is not available. Window may not be visible.") end
    end
    
    local function restoreGui()
        if not gui or gui.Parent then return end

        task.spawn(function()
            pcall(function()
                if inCoreGui then gui.Parent = CoreGui
                else
                    local pg = game.Players.LocalPlayer:WaitForChild("PlayerGui", 5)
                    if pg then gui.Parent = pg end
                end
            end)
        end)
    end

    trackConnection(gui.AncestryChanged:Connect(restoreGui))
    trackConnection(gui:GetPropertyChangedSignal("Parent"):Connect(restoreGui))

    if not gui.Parent then restoreGui() end

    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Enabled = true
    gui.IgnoreGuiInset = true
    self.Gui = gui
    State.activeGui = gui
    local SHADOW_PADDING = 12

    local shadow = Instance.new("Frame")
    shadow.Name = "Shadow"
    shadow.Parent = gui
    shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    shadow.BackgroundTransparency = 0.85
    shadow.BorderSizePixel = 0
    shadow.AnchorPoint = Vector2.new(0.5, 0.5)
    shadow.Position = UDim2.new(0.5, 0, 0.5, 0)
    shadow.Size = UDim2.fromOffset(0, 0)
    shadow.ZIndex = 998
    applyCorner(shadow, 8, 8, 8, 8)
    self.Shadow = shadow

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Parent = gui
    main.BackgroundColor3 = Color3.fromRGB(0, 35, 41)
    main.BackgroundTransparency = 0.2
    main.BorderSizePixel = 0
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.new(0.5, 0, 0.5, 0)
    main.Size = UDim2.fromOffset(0, 0)
    main.ZIndex = 999
    main.ClipsDescendants = true
    self.Main = main
    applyCorner(main, 8, 8, 8, 8)
    applyStroke(main, 4)

    local fireflyContainer = Instance.new("Frame")
    fireflyContainer.Name = "Fireflies"
    fireflyContainer.Parent = main
    fireflyContainer.BackgroundTransparency = 1
    fireflyContainer.Size = UDim2.new(1, 0, 1, 0)
    fireflyContainer.ZIndex = 999
    fireflyContainer.ClipsDescendants = true

    local fireflies = {}
    local maxX = math.max(10, WINDOW_WIDTH - 10)
    local maxY = math.max(10, WINDOW_HEIGHT - 10)

    local function createFirefly()
        local fly = Instance.new("Frame")
        fly.Size = UDim2.fromOffset(3, 3)
        fly.BackgroundColor3 = Color3.fromRGB(255, 220, 100)
        fly.BackgroundTransparency = 1
        fly.BorderSizePixel = 0
        fly.ZIndex = 999

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(1, 0)
        corner.Parent = fly

        local stroke = Instance.new("UIStroke")
        stroke.Thickness = 2
        stroke.Transparency = 1
        stroke.Color = Color3.fromRGB(255, 180, 50)
        stroke.Parent = fly
        fly.Parent = fireflyContainer

        local data = {
            Instance = fly, Stroke = stroke,
            Pos = Vector2.new(math.random(10, maxX), math.random(10, maxY)),
            Target = Vector2.new(math.random(10, maxX), math.random(10, maxY)),
            Speed = math.random(10, 25) / 100, Life = math.random() * 5, MaxLife = math.random(3, 6)}
        
        fly.Position = UDim2.fromOffset(data.Pos.X, data.Pos.Y)
        table.insert(fireflies, data)
    end

    for i = 1, 30 do createFirefly() end

    local isDragging = false
    local targetMainPos = main.Position

    trackConnection(RunService.RenderStepped:Connect(function(dt)
        if not gui or not gui.Parent then return end
        if not gui.Enabled then return end
        local camera = workspace.CurrentCamera
        if not camera then return end

        local viewportSize = camera.ViewportSize
        local halfW = main.Size.X.Offset / 2
        local halfH = main.Size.Y.Offset / 2
        local minOffsetX = halfW - (viewportSize.X * 0.5)
        local maxOffsetX = (viewportSize.X * 0.5) - halfW
        local minOffsetY = halfH - (viewportSize.Y * 0.5)
        local maxOffsetY = (viewportSize.Y * 0.5) - halfH
        local clampedX = math.clamp(targetMainPos.X.Offset, minOffsetX, maxOffsetX)
        local clampedY = math.clamp(targetMainPos.Y.Offset, minOffsetY, maxOffsetY)
        targetMainPos = UDim2.new(0.5, clampedX, 0.5, clampedY)

        if isDragging then
            local alpha = math.clamp(dt * 15, 0, 1)
            main.Position = main.Position:Lerp(targetMainPos, alpha)
        else
            if main.Position.X.Offset ~= targetMainPos.X.Offset or main.Position.Y.Offset ~= targetMainPos.Y.Offset then
                local alpha = math.clamp(dt * 10, 0, 1)
                main.Position = main.Position:Lerp(targetMainPos, alpha)
            end
        end

        shadow.Position = main.Position

        for _, data in ipairs(fireflies) do
            data.Life = data.Life + dt
            if data.Life >= data.MaxLife then
                data.Life = 0; data.MaxLife = math.random(3, 6)
                data.Pos = Vector2.new(math.random(10, maxX), math.random(10, maxY))
                data.Target = Vector2.new(math.random(10, maxX), math.random(10, maxY))
                data.Speed = math.random(10, 25) / 100
            end

            local alpha = 1

            if data.Life < 0.8 then alpha = data.Life / 0.8
            elseif data.Life > data.MaxLife - 0.8 then alpha = (data.MaxLife - data.Life) / 0.8 end

            alpha = math.clamp(alpha, 0, 1)
            local dist = (data.Target - data.Pos).Magnitude

            if dist < 5 then data.Target = Vector2.new(math.random(10, 354), math.random(10, 169)) end

            local dir = (data.Target - data.Pos).Unit
            data.Pos = data.Pos + dir * data.Speed * dt * 60
            data.Instance.Position = UDim2.fromOffset(data.Pos.X, data.Pos.Y)
            data.Instance.BackgroundTransparency = 1 - (alpha * 0.7)
            data.Stroke.Transparency = 1 - (alpha * 0.5)
        end
    end))

    local topBar = Instance.new("Frame")
    topBar.Name = "TopBar"
    topBar.Parent = main
    topBar.BackgroundColor3 = Color3.fromRGB(0, 35, 41)
    topBar.BackgroundTransparency = 0.6
    topBar.BorderSizePixel = 0
    topBar.Size = UDim2.new(0, WINDOW_WIDTH, 0, 17)
    topBar.ZIndex = 1000
    applyCorner(topBar, 0, 0, 8, 8)
    applyStroke(topBar, 2)

    local btnSize = 70
    local rightPadding = 8

    local closeBtn = Instance.new("TextButton")
    closeBtn.Name = "CloseBtn"
    closeBtn.Parent = topBar
    closeBtn.BackgroundTransparency = 1
    closeBtn.BorderSizePixel = 0
    closeBtn.Size = UDim2.new(0, btnSize, 0, 17)
    closeBtn.Position = UDim2.new(1, -(btnSize + rightPadding), 0.5, -9.3)
    closeBtn.Font = DefaultFont
    closeBtn.Text = "RightShift"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 17
    closeBtn.TextWrapped = true
    closeBtn.ZIndex = 1002
    applyCorner(closeBtn)
    applyStroke(closeBtn, 1.5)
    applyLensEffect(closeBtn)
    addPressAnimation(closeBtn)

    local windowName = name

    local configFileName = buildConfigFileName(settings.ConfigName or windowName)
    self._configFile = configFileName
    self._configRegistry = {}
    self._idUsed = {}
    self._applyingConfig = false
    self._dirtyScheduled = false
    self._pendingConfig = nil

    function self:_makeConfigId(tabName, kind, rawName, explicitId)
        self._idUsed = self._idUsed or {}
        local base = tostring(tabName or "?") .. "/" .. ((type(explicitId) == "string" and explicitId ~= "") and explicitId or tostring(rawName ~= nil and rawName or kind))
        local key = kind .. ":" .. base
        local n = self._idUsed[key] or 0
        self._idUsed[key] = n + 1

        return (n == 0) and key or (key .. "#" .. (n + 1))
    end

    function self:_registerConfig(id, get, set)
        self._configRegistry[id] = { get = get, set = set }
        if self._pendingConfig and self._pendingConfig[id] ~= nil then
            self._applyingConfig = true
            pcall(set, self._pendingConfig[id])
            self._applyingConfig = false
        end
    end

    function self:_markDirty()
        if self._applyingConfig or self._dirtyScheduled then return end
        self._dirtyScheduled = true
        task.delay(0.6, function()
            self._dirtyScheduled = false
            self:_saveConfig()
        end)
    end

    function self:_saveConfig()
        if not fsAvailable() then return end

        local t = {}
        for id, rec in pairs(self._configRegistry) do
            local ok, val = pcall(rec.get)
            if ok then t[id] = val end
        end

        fsWrite(self._configFile, HttpService:JSONEncode(t))
    end

    gui.Enabled = false
    if fsAvailable() and fsIs(configFileName) then self._pendingConfig = askLoadConfig(configFileName) end

    pcall(function() game:BindToClose(function() self:_saveConfig() end) end)

    local SCRIPT_NAME_WIDTH = 170

    local scriptName = Instance.new("TextLabel")
    scriptName.Parent = topBar
    scriptName.BackgroundTransparency = 1
    scriptName.Position = UDim2.new(0, 3, 0, 0)
    scriptName.Size = UDim2.new(0, SCRIPT_NAME_WIDTH, 0, 17)
    scriptName.Font = DefaultFont
    scriptName.Text = windowName
    scriptName.TextColor3 = Color3.fromRGB(255, 255, 255)
    scriptName.TextSize = 17
    scriptName.TextXAlignment = Enum.TextXAlignment.Left
    scriptName.TextYAlignment = Enum.TextYAlignment.Center
    scriptName.TextWrapped = false
    scriptName.TextTruncate = Enum.TextTruncate.AtEnd
    scriptName.ZIndex = 1001
    applyLensEffect(scriptName)

    local function ToggleGui()
        if gui.Enabled then
            TweenService:Create(main, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Size = UDim2.fromOffset(0, 0)}):Play()
            TweenService:Create(shadow, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Size = UDim2.fromOffset(0, 0)}):Play()
            task.delay(0.3, function()
                gui.Enabled = false
                UserInputService.MouseBehavior = Enum.MouseBehavior.Default
                self:_saveConfig()
            end)
        else
            gui.Enabled = true
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            main.Size = UDim2.fromOffset(0, 0)
            shadow.Size = UDim2.fromOffset(0, 0)
            TweenService:Create(main, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.fromOffset(WINDOW_WIDTH, WINDOW_HEIGHT)}):Play()
            TweenService:Create(shadow, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.fromOffset(WINDOW_WIDTH + SHADOW_PADDING * 2, WINDOW_HEIGHT + SHADOW_PADDING * 2)}):Play()
        end
    end

    closeBtn.MouseButton1Click:Connect(ToggleGui)
    trackConnection(UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.KeyCode == Enum.KeyCode.RightShift then ToggleGui() end
    end))

    local dragStartMouse = nil
    local startPos = nil

    topBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = true
            dragStartMouse = Vector2.new(input.Position.X, input.Position.Y)
            startPos = main.Position
        end
    end)

    trackConnection(UserInputService.InputChanged:Connect(function(input)
        if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local currentMouse = Vector2.new(input.Position.X, input.Position.Y)
            local delta = currentMouse - dragStartMouse
            targetMainPos = UDim2.new(0.5, startPos.X.Offset + delta.X, 0.5, startPos.Y.Offset + delta.Y)
        end
    end))

    trackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then isDragging = false end
    end))

    local chusFrame = Instance.new("ScrollingFrame")
    chusFrame.Name = "ChusFrame"
    chusFrame.Parent = main
    chusFrame.Active = true
    chusFrame.BackgroundTransparency = 1
    chusFrame.BorderSizePixel = 0
    chusFrame.Position = UDim2.new(0, 0, 0, TOP_OFFSET)
    chusFrame.Size = UDim2.new(0, 129, 0, CONTENT_HEIGHT)
    chusFrame.ScrollBarThickness = 5
    chusFrame.ScrollBarImageTransparency = 1
    chusFrame.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left
    chusFrame.ZIndex = 1000
    self.ChusFrame = chusFrame
    applyCorner(chusFrame, 8, 0, 0, 0)
    applyStroke(chusFrame, 2)

    local chusList = Instance.new("UIListLayout")
    chusList.Parent = chusFrame
    chusList.HorizontalAlignment = Enum.HorizontalAlignment.Center
    chusList.SortOrder = Enum.SortOrder.LayoutOrder
    chusList.Padding = UDim.new(0, 9)

    local chusPadding = Instance.new("UIPadding")
    chusPadding.Parent = chusFrame
    chusPadding.PaddingTop = UDim.new(0, 9)
    setupScrolling(self.ChusFrame, chusList, 18)

    self.Tabs = {}
    self.ActiveTab = nil

    gui.Enabled = true
    main.Size = UDim2.fromOffset(0, 0)
    shadow.Size = UDim2.fromOffset(0, 0)
    TweenService:Create(main, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.fromOffset(WINDOW_WIDTH, WINDOW_HEIGHT)}):Play()
    TweenService:Create(shadow, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.fromOffset(WINDOW_WIDTH + SHADOW_PADDING * 2, WINDOW_HEIGHT + SHADOW_PADDING * 2)}):Play()
    UserInputService.MouseBehavior = Enum.MouseBehavior.Default

    return self
end

function Window:CreateTab(tabName)
    if type(self) ~= "table" or self.IsDummy or not self.ChusFrame or not self.Main or not self.Tabs then return bbMakeDummy("Tab", "Window:CreateTab must be called on a valid Window object") end

    tabName = bbSafeString(tabName, "CreateTab", "tabName", "Tab")

    local function tabNameExists(n)
        for _, t in ipairs(self.Tabs) do if t.Name == n then return true end end
        return false
    end

    if tabNameExists(tabName) then
        local base = tabName
        local i = 1

        while tabNameExists(tabName) do
            i = i + 1
            tabName = base .. " (" .. i .. ")"
        end

        bbWarn("CreateTab", "Duplicate tab name detected. Using '" .. tabName .. "'.")
    end

    tabName = (type(tabName) == "string" and tabName ~= "") and tabName or "Tab"
    local self_tab = setmetatable({}, Tab)
    self_tab._window = self
    self_tab.Name = tabName

    local btn = Instance.new("TextButton")
    btn.Name = tabName
    btn.Parent = self.ChusFrame
    btn.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
    btn.BackgroundTransparency = 0.3
    btn.BorderSizePixel = 0
    btn.Size = UDim2.new(0, 114, 0, 35)
    btn.Font = DefaultFont
    btn.Text = tabName
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 18
    btn.TextWrapped = true
    applyCorner(btn)
    applyStroke(btn, 2)
    local effects = applyLensEffect(btn)
    local bgTarget = effects.Background
    addPressAnimation(btn)

    local funcFrame = Instance.new("ScrollingFrame")
    funcFrame.Name = tabName .. "_Frame"
    funcFrame.Parent = self.Main
    funcFrame.Active = true
    funcFrame.BackgroundTransparency = 1
    funcFrame.BorderSizePixel = 0
    funcFrame.Position = UDim2.new(0.363, 0, 0, TOP_OFFSET)
    funcFrame.Size = UDim2.new(0, 232, 0, CONTENT_HEIGHT)
    funcFrame.ScrollBarThickness = 5
    funcFrame.ScrollBarImageTransparency = 1
    funcFrame.VerticalScrollBarPosition = Enum.VerticalScrollBarPosition.Left
    funcFrame.Visible = false
    funcFrame.ZIndex = 1000
    applyCorner(funcFrame, 0, 8, 0, 0)
    applyStroke(funcFrame, 2)

    local funcList = Instance.new("UIListLayout")
    funcList.Parent = funcFrame
    funcList.HorizontalAlignment = Enum.HorizontalAlignment.Center
    funcList.SortOrder = Enum.SortOrder.LayoutOrder
    funcList.Padding = UDim.new(0, 9)

    local funcPadding = Instance.new("UIPadding")
    funcPadding.Parent = funcFrame
    funcPadding.PaddingTop = UDim.new(0, 9)

    setupScrolling(funcFrame, funcList, 18)

    btn.MouseButton1Click:Connect(function()
        if self.ActiveTab == tabName then return end
        for i = 1, #self.Tabs do
            local tab = self.Tabs[i]
            if tab.FuncFrame.Visible then tab.FuncFrame.Visible = false end
            local targetTransparency = (tab.Name == tabName) and 0.1 or 0.3
            TweenService:Create(tab.BgTarget, TweenInfo.new(0.2), {BackgroundTransparency = targetTransparency}):Play()
        end
        funcFrame.Visible = true
        self.ActiveTab = tabName
    end)

    if not self.ActiveTab then
        funcFrame.Visible = true
        self.ActiveTab = tabName
        bgTarget.BackgroundTransparency = 0.1
    end

    table.insert(self.Tabs, {Name = tabName, FuncFrame = funcFrame, FuncList = funcList, Button = btn, BgTarget = bgTarget})
    self_tab.FuncFrame = funcFrame
    self_tab.FuncList = funcList
    return self_tab
end

function Tab:CreateButton(text, callback)
    if type(self) ~= "table" or self.IsDummy or not self.FuncFrame then return bbMakeDummy("Button", "Tab:CreateButton must be called on a valid Tab object") end

    text = bbSafeString(text, "CreateButton", "text", "Button")
    callback = bbSafeCallback(callback, "CreateButton")

    local btn = Instance.new("TextButton")
    btn.Name = text
    btn.Parent = self.FuncFrame
    btn.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
    btn.BackgroundTransparency = 0.3
    btn.BorderSizePixel = 0
    btn.Size = UDim2.new(0, 208, 0, 35)
    btn.Font = DefaultFont
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 18
    btn.TextWrapped = false
    btn.TextTruncate = Enum.TextTruncate.AtEnd
    btn.TextYAlignment = Enum.TextYAlignment.Center
    applyCorner(btn)
    applyStroke(btn, 2)
    applyLensEffect(btn)
    addPressAnimation(btn)

    if callback then
        btn.MouseButton1Click:Connect(function()
            local ok, err = pcall(callback)
            if not ok then warn("BeBetter | Button '" .. tostring(text) .. "' Callback Error: " .. tostring(err)) end
        end)
    end

    local btnObj = { Instance = btn }

    btnObj.Set = function(self, newText)
        if type(newText) ~= "string" then warn("BeBetter | Button:Set expected string") return end
        btn.Text = newText
    end

    return btnObj
end

function Tab:CreateToggle(text, callback, defaultKey)
    if type(self) ~= "table" or self.IsDummy or not self.FuncFrame then return bbMakeDummy("Toggle", "Tab:CreateToggle must be called on a valid Tab object") end

    text = bbSafeString(text, "CreateToggle", "text", "Toggle")
    callback = bbSafeCallback(callback, "CreateToggle")
    defaultKey = bbSafeKeyCode(defaultKey, "CreateToggle", "defaultKey")

    local KEY_ABBR = {
		LeftShift = "LShift", RightShift = "RShift",
		LeftControl = "LCtrl", RightControl = "RCtrl",
		LeftAlt = "LAlt", RightAlt = "RAlt",
		LeftMeta = "LWin", RightMeta = "RWin",
		Backspace = "Bksp", CapsLock = "Caps",
		Return = "Enter", Tab = "Tab", Escape = "Esc",
		Insert = "Ins", Delete = "Del",
		PageUp = "PgUp", PageDown = "PgDn",
		ScrollLock = "ScrLk", NumLock = "NumLk", PrintScreen = "PrtSc",
		LeftArrow = "←", RightArrow = "→", UpArrow = "↑", DownArrow = "↓",
		Zero = "0", One = "1", Two = "2", Three = "3", Four = "4",
		Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9",
		KeypadZero = "KP0", KeypadOne = "KP1", KeypadTwo = "KP2", KeypadThree = "KP3", KeypadFour = "KP4",
		KeypadFive = "KP5", KeypadSix = "KP6", KeypadSeven = "KP7", KeypadEight = "KP8", KeypadNine = "KP9",
		KeypadPeriod = "KP.", KeypadDivide = "KP/", KeypadMultiply = "KP*",
		KeypadMinus = "KP-", KeypadPlus = "KP+", KeypadEnter = "KPEnt", KeypadEquals = "KP="}

	local function formatKey(kc)
		if not kc then return "..." end
		return KEY_ABBR[kc.Name] or kc.Name
	end

	local function applyTextGradient(lbl)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(210, 235, 255)),
			ColorSequenceKeypoint.new(1,   Color3.fromRGB(160, 200, 255))})
		g.Transparency = NumberSequence.new(0)
		g.Parent = lbl
	end

	local toggleObj = { State = false, Key = defaultKey, Waiting = false }

	local container = Instance.new("Frame")
	container.Name = "Toggle_" .. text
	container.Parent = self.FuncFrame
	container.BackgroundTransparency = 1
	container.Size = UDim2.new(0, 208, 0, 35)

	local containerList = Instance.new("UIListLayout")
	containerList.Parent = container
	containerList.FillDirection = Enum.FillDirection.Horizontal
	containerList.SortOrder = Enum.SortOrder.LayoutOrder
	containerList.Padding = UDim.new(0, 4)

	local btn = Instance.new("TextButton")
	btn.Name = text
	btn.Parent = container
	btn.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
	btn.BackgroundTransparency = 0.3
	btn.BorderSizePixel = 0
	btn.Size = UDim2.new(1, -60, 1, 0)
	btn.Font = DefaultFont
	btn.Text = ""
	btn.TextSize = 18
	applyCorner(btn)
	applyStroke(btn, 2)
	applyLensEffect(btn)
	addPressAnimation(btn)

	local LEFT_PAD, STATE_W, GAP = 6, 44, 4

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Parent = btn
	nameLabel.BackgroundTransparency = 1
	nameLabel.Position = UDim2.new(0, LEFT_PAD, 0, 0)
	nameLabel.Size = UDim2.new(1, -(LEFT_PAD + STATE_W + GAP), 1, 0)
	nameLabel.Font = DefaultFont
	nameLabel.Text = text
	nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLabel.TextSize = 18
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.TextYAlignment = Enum.TextYAlignment.Center
	nameLabel.TextWrapped = false
	nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	nameLabel.ZIndex = btn.ZIndex + 2
	applyTextGradient(nameLabel)

	local stateLabel = Instance.new("TextLabel")
	stateLabel.Parent = btn
	stateLabel.BackgroundTransparency = 1
	stateLabel.Position = UDim2.new(1, -STATE_W, 0, 0)
	stateLabel.Size = UDim2.new(0, STATE_W, 1, 0)
	stateLabel.Font = DefaultFont
	stateLabel.Text = ": OFF"
	stateLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	stateLabel.TextSize = 18
	stateLabel.TextXAlignment = Enum.TextXAlignment.Right
	stateLabel.TextYAlignment = Enum.TextYAlignment.Center
	stateLabel.TextWrapped = false
	stateLabel.TextTruncate = Enum.TextTruncate.AtEnd
	stateLabel.ZIndex = btn.ZIndex + 2
	applyTextGradient(stateLabel)

	local keyBtn = Instance.new("TextButton")
	keyBtn.Name = "Keybind"
	keyBtn.Parent = container
	keyBtn.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
	keyBtn.BackgroundTransparency = 0.3
	keyBtn.BorderSizePixel = 0
	keyBtn.Size = UDim2.new(0, 56, 1, 0)
	keyBtn.Font = DefaultFont
	keyBtn.Text = formatKey(defaultKey)
	keyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	keyBtn.TextSize = 16
	keyBtn.TextWrapped = false
	keyBtn.TextTruncate = Enum.TextTruncate.AtEnd
	applyCorner(keyBtn)
	applyStroke(keyBtn, 2.2)
	applyLensEffect(keyBtn)
	addPressAnimation(keyBtn)

    local function updateState(newState)
        toggleObj.State = newState
        stateLabel.Text = ": " .. (newState and "ON" or "OFF")
        if callback then
            local ok, err = pcall(callback, newState)
            if not ok then warn("BeBetter | Toggle '" .. tostring(text) .. "' Callback Error: " .. tostring(err)) end
        end
        if self._window then self._window:_markDirty() end
    end

	btn.MouseButton1Click:Connect(function() if not toggleObj.Waiting then updateState(not toggleObj.State) end end)

	keyBtn.MouseButton1Click:Connect(function()
		toggleObj.Waiting = true
		keyBtn.Text = "..."
	end)

	trackConnection(UserInputService.InputBegan:Connect(function(input)
		if toggleObj.Waiting then
			if UserInputService:GetFocusedTextBox() then return end
			if input.KeyCode == Enum.KeyCode.Unknown then return end

			if input.KeyCode == Enum.KeyCode.Backspace then
				toggleObj.Waiting, toggleObj.Key = false, nil
				keyBtn.Text = "..."
			elseif input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.RightShift then
				toggleObj.Waiting = false
				keyBtn.Text = formatKey(toggleObj.Key)
			elseif input.UserInputType == Enum.UserInputType.Keyboard then
				toggleObj.Waiting, toggleObj.Key = false, input.KeyCode
				keyBtn.Text = formatKey(input.KeyCode)
			end

			return
		end

		if input.UserInputType == Enum.UserInputType.Keyboard and toggleObj.Key and input.KeyCode == toggleObj.Key then
			if UserInputService:GetFocusedTextBox() then return end
			updateState(not toggleObj.State)
		end
	end))

	toggleObj.Instance = btn
	toggleObj.KeyButton = keyBtn
	toggleObj.Set = function(self, newState) updateState(newState) end
    local _cfgId = self._window:_makeConfigId(self.Name, "Toggle", text, nil)

    self._window:_registerConfig(_cfgId,
        function() return { state = toggleObj.State, key = toggleObj.Key and ("Enum.KeyCode." .. toggleObj.Key.Name) or nil } end,
        function(v)
            if type(v) ~= "table" then return end
            if type(v.key) == "string" then
                local nm = v.key:match("^Enum%.KeyCode%.(.+)$") or v.key
                pcall(function()
                    local k = Enum.KeyCode[nm]
                    if k then toggleObj.Key = k; keyBtn.Text = formatKey(k) else toggleObj.Key = nil; keyBtn.Text = "..." end
                end)
            else toggleObj.Key = nil; keyBtn.Text = "..." end
            local st = v.state and true or false
            toggleObj.State = st
            stateLabel.Text = ": " .. (st and "ON" or "OFF")
            if callback then pcall(callback, st) end
        end)

	return toggleObj
end

function Tab:CreateTextBox(arg1, arg2, arg3)
    if type(self) ~= "table" or self.IsDummy or not self.FuncFrame then return bbMakeDummy("TextBox", "Tab:CreateTextBox must be called on a valid Tab object") end

	local TYPE_SET = {string = true, number = true, integer = true, boolean = true, alnum = true, alpha = true}
    
	local function isIntermediate(text, t)
		if t == "string"  then return true end
		if t == "number"  then return text:match("^%-?%d*%.?%d*$") ~= nil end
		if t == "integer" then return text:match("^%-?%d*$") ~= nil end
		if t == "alnum"   then return text:match("^[A-Za-z0-9]*$") ~= nil end
		if t == "alpha"   then return text:match("^[A-Za-z]*$") ~= nil end
		if t == "boolean" then
			local low = text:lower()
			if low == "" then return true end
			return ("true"):sub(1, #low) == low or ("false"):sub(1, #low) == low
		end

		return true
	end

	local function isFinal(text, t)
		if t == "string"  then return true end
		if t == "number"  then return text ~= "" and text ~= "-" and text ~= "." and text ~= "-." and tonumber(text) ~= nil end
		if t == "integer" then return text:match("^%-?%d+$") ~= nil end
		if t == "alnum"   then return text == "" or text:match("^[A-Za-z0-9]+$") ~= nil end
		if t == "alpha"   then return text == "" or text:match("^[A-Za-z]+$") ~= nil end
		if t == "boolean" then local low = text:lower(); return low == "true" or low == "false" end

		return true
	end

	local function coerceValue(text, t)
		if t == "number" or t == "integer" then return tonumber(text) end
		if t == "boolean" then return text:lower() == "true" end

		return text
	end

	local function displayValue(text, t)
		if t == "number" or t == "integer" then local n = tonumber(text); return n ~= nil and tostring(n) or text end
		if t == "boolean" then return text:lower() == "true" and "true" or "false" end

		return text
	end
    
	local function defaultForType(t)
		if t == "number" or t == "integer" then return "0"
		elseif t == "boolean" then return "false"
		else return "" end
	end

	local settings = {}

	if type(arg1) == "table" then settings = arg1
	else
		settings.Name = arg1
		if type(arg2) == "string" and TYPE_SET[arg2] then settings.Type = arg2; settings.Callback = arg3
		elseif type(arg2) == "string" then
			warn("BeBetter | TextBox: unknown Type '" .. tostring(arg2) .. "' (2nd arg), using 'string'. Did you mean a quoted type like \"number\"?")
			settings.Callback = arg3
		elseif type(arg2) == "function" then settings.Callback = arg2
		elseif arg2 == nil and type(arg3) == "function" then
			warn("BeBetter | TextBox '" .. tostring(arg1) .. "': 2nd arg is nil but 3rd is a function — type must be a QUOTED string (e.g. \"number\"). Type ignored, callback taken from 3rd arg.")
			settings.Callback = arg3
            else settings.Callback = arg2
		end
	end

    settings.Name = bbSafeString(settings.Name, "CreateTextBox", "Name", "Input")
    settings.PlaceholderText = bbSafeStringAllowEmpty(settings.PlaceholderText, "CreateTextBox '" .. settings.Name .. "'", "PlaceholderText", "Enter text...")
    settings.Callback = bbSafeCallback(settings.Callback, "CreateTextBox '" .. settings.Name .. "'")
    settings.RemoveTextAfterFocusLost = bbSafeBoolean(settings.RemoveTextAfterFocusLost, "CreateTextBox '" .. settings.Name .. "'", "RemoveTextAfterFocusLost", false)

	if type(settings.Type) ~= "string" or not TYPE_SET[settings.Type] then
		if settings.Type ~= nil then warn("BeBetter | TextBox '" .. tostring(settings.Name) .. "': unknown Type '" .. tostring(settings.Type) .. "', using 'string'") end
		settings.Type = "string"
	end

	local T = settings.Type
	local cv = settings.CurrentValue
	local cvStr

	if T == "number" then
		if type(cv) == "number" then cvStr = tostring(cv)
		elseif type(cv) == "string" and isFinal(cv, T) then cvStr = displayValue(cv, T)
		else if cv ~= nil then warn("BeBetter | TextBox '" .. settings.Name .. "': CurrentValue not a valid number, using 0") end; cvStr = defaultForType(T) end
	elseif T == "integer" then
		if type(cv) == "number" then cvStr = tostring(math.floor(cv))
		elseif type(cv) == "string" and isFinal(cv, T) then cvStr = cv
		else if cv ~= nil then warn("BeBetter | TextBox '" .. settings.Name .. "': CurrentValue not a valid integer, using 0") end; cvStr = defaultForType(T) end
	elseif T == "boolean" then
		if type(cv) == "boolean" then cvStr = tostring(cv)
		elseif type(cv) == "string" and isFinal(cv, T) then cvStr = displayValue(cv, T)
		else if cv ~= nil then warn("BeBetter | TextBox '" .. settings.Name .. "': CurrentValue not a valid boolean, using false") end; cvStr = defaultForType(T) end
	else
		if type(cv) == "string" then
			if not isFinal(cv, T) then warn("BeBetter | TextBox '" .. settings.Name .. "': CurrentValue has chars not allowed for '" .. T .. "', using default"); cvStr = defaultForType(T)
			else cvStr = cv end
		else
			if cv ~= nil then warn("BeBetter | TextBox '" .. settings.Name .. "': CurrentValue must be a string, converting") end
			cvStr = tostring(cv ~= nil and cv or "")
		end
	end

	settings.CurrentValue = cvStr

	local container = Instance.new("Frame")
	container.Name = "Input_" .. settings.Name
	container.Parent = self.FuncFrame
	container.BackgroundTransparency = 1
	container.Size = UDim2.new(0, 208, 0, 55)

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Parent = container
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, 0, 0, 20)
	title.Font = DefaultFont
	title.Text = settings.Name
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextSize = 16
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextYAlignment = Enum.TextYAlignment.Bottom
	title.TextWrapped = false
	title.TextTruncate = Enum.TextTruncate.AtEnd
	applyLensEffect(title)

	local inputFrame = Instance.new("Frame")
	inputFrame.Name = "InputFrame"
	inputFrame.Parent = container
	inputFrame.BackgroundColor3 = Color3.fromRGB(0, 25, 60)
	inputFrame.BackgroundTransparency = 0.2
	inputFrame.BorderSizePixel = 0
	inputFrame.Size = UDim2.new(0, 208, 0, 30)
	inputFrame.Position = UDim2.new(0, 0, 0, 22)
	inputFrame.ClipsDescendants = true
	applyCorner(inputFrame, 6, 6, 6, 6)
	local stroke = applyStroke(inputFrame, 2, Color3.fromRGB(255, 255, 255))
	local effects = applyLensEffect(inputFrame)
	local bgTarget = effects.Background

	local fillGlow = Instance.new("UIGradient")
	fillGlow.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 240, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 180, 255))})
	fillGlow.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, 0.85)})
	fillGlow.Parent = bgTarget

	local inputBox = Instance.new("TextBox")
	inputBox.Name = "InputBox"
	inputBox.Parent = inputFrame
	inputBox.BackgroundTransparency = 1
	inputBox.Size = UDim2.new(1, -10, 1, 0)
	inputBox.Position = UDim2.new(0, 5, 0, 0)
	inputBox.Font = DefaultFont
	inputBox.PlaceholderText = settings.PlaceholderText
	inputBox.PlaceholderColor3 = Color3.fromRGB(120, 180, 255)
	inputBox.Text = settings.CurrentValue
	inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	inputBox.TextSize = 16
	inputBox.TextXAlignment = Enum.TextXAlignment.Left
	inputBox.ClearTextOnFocus = false
	inputBox.ZIndex = bgTarget.ZIndex + 2
	applyLensEffect(inputBox)

	local originalStrokeColor = Color3.fromRGB(255, 255, 255)
	local hoverColor = Color3.fromRGB(220, 245, 255)
	local focusColor = Color3.fromRGB(50, 220, 255)
	local errorColor = Color3.fromRGB(255, 80, 80)

	local function updateSize()
		local textBounds = inputBox.TextBounds.X
		local targetWidth = math.clamp(textBounds + 24, 60, 208)
		TweenService:Create(inputFrame, TweenInfo.new(0.4, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, targetWidth, 0, 30)
		}):Play()
	end

	inputBox:GetPropertyChangedSignal("Text"):Connect(updateSize)
	task.delay(0.1, updateSize)

	inputFrame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			TweenService:Create(stroke, TweenInfo.new(0.2), {Color = hoverColor}):Play()
			TweenService:Create(bgTarget, TweenInfo.new(0.2), {BackgroundTransparency = 0.1}):Play()
		end
	end)

	inputFrame.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			if not inputBox:IsFocused() then
				TweenService:Create(stroke, TweenInfo.new(0.2), {Color = originalStrokeColor}):Play()
				TweenService:Create(bgTarget, TweenInfo.new(0.2), {BackgroundTransparency = 0.2}):Play()
			end
		end
	end)

	inputBox.Focused:Connect(function()
		TweenService:Create(stroke, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {Color = focusColor, Thickness = 2}):Play()
		TweenService:Create(bgTarget, TweenInfo.new(0.3), {BackgroundTransparency = 0.05}):Play()
	end)

	local applyingFilter = false
	local lastValid = inputBox.Text
	local lastGood = isFinal(inputBox.Text, T) and inputBox.Text or defaultForType(T)
	local restoreToken = 0
	local flashToken = 0

	local function flashInvalid()
		flashToken = flashToken + 1
		local my = flashToken
		TweenService:Create(stroke, TweenInfo.new(0.1), {Color = errorColor}):Play()
		task.delay(0.25, function()
			if my ~= flashToken then return end
			if stroke and stroke.Parent then
				local c = (inputBox and inputBox:IsFocused()) and focusColor or originalStrokeColor
				TweenService:Create(stroke, TweenInfo.new(0.3), {Color = c}):Play()
			end
		end)
	end

	local function showError(msg)
		flashToken = flashToken + 1
		restoreToken = restoreToken + 1
		local my = restoreToken
		TweenService:Create(stroke, TweenInfo.new(0.2), {Color = errorColor}):Play()
		title.Text = settings.Name .. " (" .. msg .. ")"
		title.TextColor3 = errorColor
		task.delay(1.5, function()
			if my ~= restoreToken then return end
			if title and title.Parent then
				TweenService:Create(stroke, TweenInfo.new(0.5), {Color = originalStrokeColor}):Play()
				title.Text = settings.Name
				title.TextColor3 = Color3.fromRGB(255, 255, 255)
			end
		end)
	end

	inputBox:GetPropertyChangedSignal("Text"):Connect(function()
		if applyingFilter then return end
		local newText = inputBox.Text
		if isIntermediate(newText, T) then
			lastValid = newText
			if isFinal(newText, T) then lastGood = newText end
		else
			applyingFilter = true
			inputBox.Text = lastValid
			applyingFilter = false
			flashInvalid()
		end
	end)

	inputBox.FocusLost:Connect(function(enterPressed)
		TweenService:Create(stroke, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {Color = originalStrokeColor, Thickness = 1.5}):Play()
		TweenService:Create(bgTarget, TweenInfo.new(0.3), {BackgroundTransparency = 0.2}):Play()

		local text = inputBox.Text
		if T ~= "string" and not isFinal(text, T) then
			showError("Invalid " .. T)
			warn("BeBetter | Input '" .. settings.Name .. "': '" .. tostring(text) .. "' is not a valid " .. T .. ", reverted to '" .. tostring(lastGood) .. "'")
			applyingFilter = true; inputBox.Text = lastGood; applyingFilter = false
			lastValid = lastGood
			return
		end

		local normalized = displayValue(text, T)
		if normalized ~= text then
			applyingFilter = true; inputBox.Text = normalized; applyingFilter = false
			lastValid = normalized; lastGood = normalized; text = normalized
		end

		local ok, err = pcall(settings.Callback, coerceValue(text, T))
		if not ok then
			showError("Callback Error")
			warn("BeBetter | Input '" .. settings.Name .. "' Callback Error: " .. tostring(err))
		end
		if settings.RemoveTextAfterFocusLost then
			applyingFilter = true; inputBox.Text = ""; applyingFilter = false
			lastValid = ""
		end

        if self._window then self._window:_markDirty() end
	end)

	local inputObj = { Instance = container, InputBox = inputBox }
    local _tab = self

	inputObj.Set = function(self, newText)
		if type(newText) ~= "string" then
			if T == "number" or T == "integer" then
				if type(newText) == "number" then newText = tostring(newText)
				else warn("BeBetter | TextBox:Set expected number for '" .. T .. "'"); return end
			elseif T == "boolean" then
				if type(newText) == "boolean" then newText = tostring(newText)
				else warn("BeBetter | TextBox:Set expected boolean"); return end
			else warn("BeBetter | TextBox:Set expected string"); return end
		end

		if T ~= "string" and not isFinal(newText, T) then warn("BeBetter | TextBox:Set '" .. tostring(newText) .. "' is not a valid " .. T .. ", ignored"); return end
		
        local norm = displayValue(newText, T)
		applyingFilter = true; inputBox.Text = norm; applyingFilter = false
		lastValid = norm; lastGood = norm
        if _tab._window then _tab._window:_markDirty() end
	end

	inputObj.GetText = function(self) return inputBox.Text end
	inputObj.GetValue = function(self)
		local t = inputBox.Text
		if T ~= "string" and not isFinal(t, T) then return nil end

		return coerceValue(t, T)
	end

	inputObj.GetType = function(self) return T end

    local _cfgId = self._window:_makeConfigId(self.Name, "TextBox", settings.Name, settings.ConfigId)
    self._window:_registerConfig(_cfgId,
        function() return { text = inputBox.Text } end,
        function(v)
            if type(v) ~= "table" then return end
            local t = v.text
            if type(t) ~= "string" then return end
            inputObj:Set(t)
            if isFinal(t, T) and settings.Callback then pcall(settings.Callback, coerceValue(t, T)) end
        end)

	return inputObj
end

function Tab:CreateLabel(text)
    if type(self) ~= "table" or self.IsDummy or not self.FuncFrame then return bbMakeDummy("Label", "Tab:CreateLabel must be called on a valid Tab object") end

    text = bbSafeString(text, "CreateLabel", "text", "Label")

	local SIDE_PAD = 10
	local VERTICAL_PAD = 8
	local MIN_HEIGHT = 30
	local NOMINAL_W = 208

	local frame = Instance.new("Frame")
	frame.Name = "Label_" .. text
	frame.Parent = self.FuncFrame
	frame.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
	frame.BackgroundTransparency = 0.5
	frame.BorderSizePixel = 0
	frame.Size = UDim2.new(0, 208, 0, 35)
	applyCorner(frame)
	applyStroke(frame, 2)
	applyLensEffect(frame)

	local label = Instance.new("TextLabel")
	label.Parent = frame
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Size = UDim2.new(1, -10, 1, 0)
	label.Position = UDim2.new(0, 5, 0, 0)
	label.Font = DefaultFont
	label.Text = text
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextSize = 18
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.ClipsDescendants = false
	label.ZIndex = frame.ZIndex + 1
	applyLensEffect(label)

    local function buildLineGradient(numLines)
        local N = math.max(1, numLines)

        if 3 * N <= 20 then
            local eps = 0.0005
            local kp = {}
            for i = 0, N - 1 do
                local t0 = i / N
                local tmid = (i + 0.5) / N
                table.insert(kp, ColorSequenceKeypoint.new(t0,   Color3.fromRGB(255, 255, 255)))
                table.insert(kp, ColorSequenceKeypoint.new(tmid, Color3.fromRGB(210, 235, 255)))
                if i == N - 1 then table.insert(kp, ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 200, 255)))
                else table.insert(kp, ColorSequenceKeypoint.new(math.min((i + 1) / N - eps, 0.9999), Color3.fromRGB(160, 200, 255))) end
            end

            return ColorSequence.new(kp)
        end

        local WHITE = Color3.fromRGB(255, 255, 255)
        local MID = Color3.fromRGB(210, 235, 255)
        local BLUE = Color3.fromRGB(160, 200, 255)
        local SAMPLES = 19
        local kp = {}

        for i = 0, SAMPLES - 1 do
            local x = i / SAMPLES
            local p = (N * x) % 1
            local c = (p < 0.5) and WHITE:Lerp(MID, p / 0.5) or MID:Lerp(BLUE, (p - 0.5) / 0.5)
            table.insert(kp, ColorSequenceKeypoint.new(x, c))
        end

        table.insert(kp, ColorSequenceKeypoint.new(1, BLUE))

        return ColorSequence.new(kp)
    end

	local function updateSize()
		if not (label and label.Parent and frame and frame.Parent) then return end
		local absX = frame.AbsoluteSize.X
		local useW = (absX > 0) and absX or NOMINAL_W
		local wrapWidth = math.max(useW - SIDE_PAD, 1)

		local bounds = TextService:GetTextSize(label.Text, 18, DefaultFont, Vector2.new(wrapWidth, math.huge))
		local contentH = bounds.Y
		local lineH = TextService:GetTextSize("Ay", 18, DefaultFont, Vector2.new(100000, 100000)).Y
		local numLines = math.max(1, math.floor(contentH / lineH + 0.5))

		local frameH = math.max(contentH + VERTICAL_PAD, MIN_HEIGHT)
		local topPad = (frameH - contentH) / 2

		label.Size = UDim2.new(1, -SIDE_PAD, 0, contentH)
		label.Position = UDim2.new(0, SIDE_PAD / 2, 0, topPad)
		frame.Size = UDim2.new(0, 208, 0, frameH)

		local tg = label:FindFirstChildOfClass("UIGradient")
		if tg then
			tg.Color = buildLineGradient(numLines)
			tg.Rotation = 90
			tg.Transparency = NumberSequence.new(0)
		end
	end

	label:GetPropertyChangedSignal("Text"):Connect(updateSize)
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSize)
	updateSize()

	local labelObj = { Instance = frame }
	labelObj.Set = function(self, newText)
		if type(newText) ~= "string" then warn("BeBetter | Label:Set expected string") return end
		label.Text = newText
	end

	return labelObj
end

function Tab:CreateSlider(settings)
    if type(self) ~= "table" or self.IsDummy or not self.FuncFrame then return bbMakeDummy("Slider", "Tab:CreateSlider must be called on a valid Tab object") end

    settings = bbSafeSettings(settings, "CreateSlider")
    settings.Name = bbSafeString(settings.Name, "CreateSlider", "Name", "Slider")

    if type(settings.Range) ~= "table"
        or type(settings.Range[1]) ~= "number"
        or type(settings.Range[2]) ~= "number"
        or settings.Range[1] == settings.Range[2] then
        if settings.Range ~= nil then bbWarn("CreateSlider '" .. settings.Name .. "'", "'Range' must be two different numbers. Using default {0, 100}.") end

        settings.Range = {0, 100}
    end

    settings.Increment = bbSafeNumber(settings.Increment, "CreateSlider '" .. settings.Name .. "'", "Increment", 1)
    if settings.Increment <= 0 then
        bbWarn("CreateSlider '" .. settings.Name .. "'", "'Increment' must be a positive number. Using 1.")
        settings.Increment = 1
    end

    settings.Suffix = bbSafeStringAllowEmpty(settings.Suffix, "CreateSlider '" .. settings.Name .. "'", "Suffix", "")
    settings.CurrentValue = bbSafeNumber(settings.CurrentValue, "CreateSlider '" .. settings.Name .. "'", "CurrentValue", settings.Range[1])
    settings.Callback = bbSafeCallback(settings.Callback, "CreateSlider '" .. settings.Name .. "'")

    local container = Instance.new("Frame")
    container.Name = "Slider_" .. settings.Name
    container.Parent = self.FuncFrame
    container.BackgroundTransparency = 1
    container.Size = UDim2.new(0, 208, 0, 55)

    local VALUE_GAP = 6
    local MAX_VAL_W = 168

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Parent = container
    nameLabel.BackgroundTransparency = 1
    nameLabel.Size = UDim2.new(1, 0, 0, 20)
    nameLabel.Font = DefaultFont
    nameLabel.Text = settings.Name
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextSize = 18
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.TextYAlignment = Enum.TextYAlignment.Center
    nameLabel.TextWrapped = false
    nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
    applyLensEffect(nameLabel)

    local valueLabel = Instance.new("TextLabel")
    valueLabel.Parent = container
    valueLabel.BackgroundTransparency = 1
    valueLabel.AnchorPoint = Vector2.new(1, 0)
    valueLabel.Position = UDim2.new(1, 0, 0, 0)
    valueLabel.Size = UDim2.new(0, 0, 0, 20)
    valueLabel.Font = DefaultFont
    valueLabel.Text = tostring(settings.CurrentValue) .. settings.Suffix
    valueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    valueLabel.TextSize = 18
    valueLabel.TextXAlignment = Enum.TextXAlignment.Right
    valueLabel.TextYAlignment = Enum.TextYAlignment.Center
    valueLabel.TextWrapped = false
    valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
    applyLensEffect(valueLabel)

    local function layoutTitle()
        local bounds = TextService:GetTextSize(valueLabel.Text, 18, DefaultFont, Vector2.new(1000, 20))
        local valW = math.min(math.ceil(bounds.X), MAX_VAL_W)
        valueLabel.Size = UDim2.new(0, valW, 0, 20)
        nameLabel.Size = UDim2.new(1, -(valW + VALUE_GAP), 0, 20)
    end
    layoutTitle()

    local bg = Instance.new("Frame")
    bg.Parent = container
    bg.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
    bg.BackgroundTransparency = 0.3
    bg.BorderSizePixel = 0
    bg.Size = UDim2.new(1, 0, 0, 25)
    bg.Position = UDim2.new(0, 0, 0, 25)
    applyCorner(bg)
    applyStroke(bg, 2)
    applyLensEffect(bg)

    local fill = Instance.new("Frame")
    fill.Parent = bg
    fill.BackgroundColor3 = Color3.fromRGB(50, 220, 255)
    fill.BackgroundTransparency = 0
    fill.BorderSizePixel = 0
    fill.Size = UDim2.new(0, 0, 1, 0)
    applyCorner(fill)
    applyLensEffect(fill)

    local fillGlow = Instance.new("UIGradient")
    fillGlow.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 240, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 180, 255))})
    fillGlow.Parent = fill
    addFlowGradient(fillGlow)
    addShimmer(fill)

    local sliderObj = {Value = settings.CurrentValue}

    local function updateVisual(val)
        local min, max = settings.Range[1], settings.Range[2]
        local percent = (val - min) / (max - min)
        fill.Size = UDim2.new(math.clamp(percent, 0, 1), 0, 1, 0)
        valueLabel.Text = tostring(val) .. settings.Suffix
        layoutTitle()
    end

    local function setValue(val)
        local min, max = settings.Range[1], settings.Range[2]

        val = math.clamp(val, min, max)
        val = math.floor(val / settings.Increment + 0.5) * settings.Increment

        local decimals = select(2, string.gsub(tostring(settings.Increment), "%.", "")) > 0 and 2 or 0

        val = tonumber(string.format("%." .. decimals .. "f", val))
        sliderObj.Value = val
        updateVisual(val)

        local ok, err = pcall(settings.Callback, val)
        if not ok then warn("BeBetter | Slider '" .. tostring(settings.Name) .. "' Callback Error: " .. tostring(err)) end
        
        if self._window then self._window:_markDirty() end
    end

    local dragging = false

    bg.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if bg.AbsoluteSize.X <= 0 then return end

            dragging = true
            local mousePos = UserInputService:GetMouseLocation()
            local rel = (mousePos.X - bg.AbsolutePosition.X) / bg.AbsoluteSize.X
            local min, max = settings.Range[1], settings.Range[2]
            setValue(min + (max - min) * rel)
        end
    end)

    trackConnection(UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            if bg.AbsoluteSize.X <= 0 then return end

            local mousePos = UserInputService:GetMouseLocation()
            local rel = math.clamp((mousePos.X - bg.AbsolutePosition.X) / bg.AbsoluteSize.X, 0, 1)
            local min, max = settings.Range[1], settings.Range[2]
            setValue(min + (max - min) * rel)
        end
    end))

    trackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
    end))

    updateVisual(settings.CurrentValue)
    sliderObj.Instance = container

    sliderObj.Set = function(self, newVal)
        if type(newVal) ~= "number" then warn("BeBetter | Slider:Set expected number") return end
        setValue(newVal)
    end

    local _cfgId = self._window:_makeConfigId(self.Name, "Slider", settings.Name, settings.ConfigId)

    self._window:_registerConfig(_cfgId,
        function() return { value = sliderObj.Value } end,
        function(v) if type(v) == "table" and type(v.value) == "number" then sliderObj:Set(v.value) end end)

    return sliderObj
end

function Tab:CreateColorPicker(settings)
    if type(self) ~= "table" or self.IsDummy or not self.FuncFrame then return bbMakeDummy("ColorPicker", "Tab:CreateColorPicker must be called on a valid Tab object") end

    settings = bbSafeSettings(settings, "CreateColorPicker")
    settings.Name = bbSafeString(settings.Name, "CreateColorPicker", "Name", "Color Picker")
    settings.Color = bbSafeColor3(settings.Color, "CreateColorPicker '" .. settings.Name .. "'", "Color", Color3.fromRGB(255, 255, 255))
    settings.Callback = bbSafeCallback(settings.Callback, "CreateColorPicker '" .. settings.Name .. "'")

    local container = Instance.new("Frame")
    container.Name = "ColorPicker_" .. settings.Name
    container.Parent = self.FuncFrame
    container.BackgroundTransparency = 1
    container.Size = UDim2.new(0, 208, 0, 55)

    local title = Instance.new("TextLabel")
    title.Parent = container
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, -40, 0, 20)
    title.Font = DefaultFont
    title.Text = settings.Name
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 18
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextWrapped = false
    title.TextTruncate = Enum.TextTruncate.AtEnd
    applyLensEffect(title)

    local preview = Instance.new("TextButton")
    preview.Parent = container
    preview.BackgroundColor3 = settings.Color
    preview.BorderSizePixel = 0
    preview.Size = UDim2.new(0, 30, 0, 20)
    preview.Position = UDim2.new(1, -35, 0, 0)
    preview.Text = ""
    applyCorner(preview)
    applyStroke(preview, 2)
    addPressAnimation(preview)

    local inputsFrame = Instance.new("Frame")
    inputsFrame.Parent = container
    inputsFrame.BackgroundTransparency = 1
    inputsFrame.Size = UDim2.new(1, 0, 0, 25)
    inputsFrame.Position = UDim2.new(0, 0, 0, 25)

    local list = Instance.new("UIListLayout")
    list.Parent = inputsFrame
    list.FillDirection = Enum.FillDirection.Horizontal
    list.Padding = UDim.new(0, 5)

    local r, g, b = math.floor(settings.Color.R * 255), math.floor(settings.Color.G * 255), math.floor(settings.Color.B * 255)
    
    local function createInput(channel, val)
        local frame = Instance.new("Frame")
        frame.Parent = inputsFrame
        frame.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
        frame.BackgroundTransparency = 0.3
        frame.BorderSizePixel = 0
        frame.Size = UDim2.new(0, 64, 1, 0)
        frame.ClipsDescendants = true
        applyCorner(frame)
        applyStroke(frame, 2)
        applyLensEffect(frame)

        local label = Instance.new("TextLabel")
        label.Parent = frame
        label.BackgroundTransparency = 1
        label.Size = UDim2.new(0, 20, 1, 0)
        label.Font = DefaultFont
        label.Text = channel
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextSize = 16
        applyLensEffect(label)

        local box = Instance.new("TextBox")
        box.Parent = frame
        box.BackgroundTransparency = 1
        box.Size = UDim2.new(1, -20, 1, 0)
        box.Position = UDim2.new(0, 20, 0, 0)
        box.Font = DefaultFont
        box.Text = tostring(val)
        box.TextColor3 = Color3.fromRGB(255, 255, 255)
        box.TextSize = 16
        box.ClearTextOnFocus = false
        applyLensEffect(box)

        local overlay = Instance.new("TextLabel")
        overlay.Name = "ValueOverlay"
        overlay.Parent = frame
        overlay.BackgroundTransparency = 1
        overlay.Size = UDim2.new(1, -20, 1, 0)
        overlay.Position = UDim2.new(0, 20, 0, 0)
        overlay.Font = DefaultFont
        overlay.Text = box.Text
        overlay.TextColor3 = Color3.fromRGB(255, 255, 255)
        overlay.TextSize = 16
        overlay.TextXAlignment = Enum.TextXAlignment.Center
        overlay.TextYAlignment = Enum.TextYAlignment.Center
        overlay.TextTruncate = Enum.TextTruncate.AtEnd
        overlay.ZIndex = 0

        local ovGrad = Instance.new("UIGradient")
        ovGrad.Rotation = 90
        ovGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 255, 255)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(210, 235, 255)),
            ColorSequenceKeypoint.new(1,   Color3.fromRGB(160, 200, 255))})
        ovGrad.Transparency = NumberSequence.new(0)
        ovGrad.Parent = overlay

        box.TextTransparency = 1
        box:GetPropertyChangedSignal("Text"):Connect(function() overlay.Text = box.Text end)

        box.Focused:Connect(function()
            overlay.Visible = false
            box.TextTransparency = 0
        end)

        box.FocusLost:Connect(function()
            overlay.Visible = true
            box.TextTransparency = 1
        end)

        return box
    end

    local rBox = createInput("R", r)
    local gBox = createInput("G", g)
    local bBox = createInput("B", b)
    local colorPickerOpen = false

    local colorPickerFrame = Instance.new("Frame")
    colorPickerFrame.Name = "ColorPickerPopup"
    colorPickerFrame.Parent = container
    colorPickerFrame.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
    colorPickerFrame.BackgroundTransparency = 0.3
    colorPickerFrame.BorderSizePixel = 0
    colorPickerFrame.Size = UDim2.new(0, 180, 0, 120)
    colorPickerFrame.Position = UDim2.new(0, 0, 0, 55)
    colorPickerFrame.Visible = false
    applyCorner(colorPickerFrame)
    applyStroke(colorPickerFrame, 2)
    applyLensEffect(colorPickerFrame)

    local colorArea = Instance.new("Frame")
    colorArea.Name = "ColorArea"
    colorArea.Parent = colorPickerFrame
    colorArea.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
    colorArea.BorderSizePixel = 0
    colorArea.Size = UDim2.new(1, -10, 0, 80)
    colorArea.Position = UDim2.new(0, 5, 0, 5)
    applyCorner(colorArea)

    local satOverlay = Instance.new("Frame")
    satOverlay.Name = "SatOverlay"
    satOverlay.Parent = colorArea
    satOverlay.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    satOverlay.BorderSizePixel = 0
    satOverlay.Size = UDim2.new(1, 0, 1, 0)
    satOverlay.ZIndex = colorArea.ZIndex + 1
    applyCorner(satOverlay)

    local satGrad = Instance.new("UIGradient")
    satGrad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 255, 255))
    satGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(1, 1)})
    satGrad.Rotation = 0
    satGrad.Parent = satOverlay

    local valOverlay = Instance.new("Frame")
    valOverlay.Name = "ValOverlay"
    valOverlay.Parent = colorArea
    valOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    valOverlay.BorderSizePixel = 0
    valOverlay.Size = UDim2.new(1, 0, 1, 0)
    valOverlay.BackgroundTransparency = 0
    valOverlay.ZIndex = colorArea.ZIndex + 2
    applyCorner(valOverlay)

    local valGrad = Instance.new("UIGradient")
    valGrad.Color = ColorSequence.new(Color3.fromRGB(0, 0, 0), Color3.fromRGB(0, 0, 0))
    valGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(1, 0)})
    valGrad.Rotation = 90
    valGrad.Parent = valOverlay

    local colorPoint = Instance.new("Frame")
    colorPoint.Name = "ColorPoint"
    colorPoint.Parent = colorArea
    colorPoint.Size = UDim2.new(0, 8, 0, 8)
    colorPoint.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    colorPoint.BorderSizePixel = 0
    applyCorner(colorPoint, 4, 4, 4, 4)
    applyStroke(colorPoint, 1.5, Color3.fromRGB(0, 0, 0))
    colorPoint.AnchorPoint = Vector2.new(0.5, 0.5)
    colorPoint.ZIndex = colorArea.ZIndex + 3

    local hueSlider = Instance.new("Frame")
    hueSlider.Name = "HueSlider"
    hueSlider.Parent = colorPickerFrame
    hueSlider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hueSlider.BorderSizePixel = 0
    hueSlider.Size = UDim2.new(1, -10, 0, 15)
    hueSlider.Position = UDim2.new(0, 5, 0, 90)
    applyCorner(hueSlider)

    local hueGradient = Instance.new("UIGradient")
    hueGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
        ColorSequenceKeypoint.new(1/6, Color3.fromRGB(255, 255, 0)),
        ColorSequenceKeypoint.new(2/6, Color3.fromRGB(0, 255, 0)),
        ColorSequenceKeypoint.new(3/6, Color3.fromRGB(0, 255, 255)),
        ColorSequenceKeypoint.new(4/6, Color3.fromRGB(0, 0, 255)),
        ColorSequenceKeypoint.new(5/6, Color3.fromRGB(255, 0, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0))})
    hueGradient.Rotation = 0
    hueGradient.Parent = hueSlider

    local huePoint = Instance.new("Frame")
    huePoint.Name = "HuePoint"
    huePoint.Parent = hueSlider
    huePoint.Size = UDim2.new(0, 4, 1, 0)
    huePoint.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    huePoint.BorderSizePixel = 0
    applyStroke(huePoint, 1, Color3.fromRGB(0, 0, 0))
    huePoint.AnchorPoint = Vector2.new(0.5, 0.5)

    local cpObj = {Color = settings.Color}
    local currentHue = 0
    local currentSat = 1
    local currentVal = 1

    local function getMousePos(input)
        if input and input.Position then return Vector2.new(input.Position.X, input.Position.Y)
        else return UserInputService:GetMouseLocation() end
    end

    local function updateColorFromHSV()
        local newColor = Color3.fromHSV(currentHue, currentSat, currentVal)
        cpObj.Color = newColor
        preview.BackgroundColor3 = newColor
        rBox.Text = tostring(math.floor(newColor.R * 255))
        gBox.Text = tostring(math.floor(newColor.G * 255))
        bBox.Text = tostring(math.floor(newColor.B * 255))
        pcall(settings.Callback, newColor)
        if self._window then self._window:_markDirty() end
    end

    local function updateColorArea()
        local hueColor = Color3.fromHSV(currentHue, 1, 1)
        colorArea.BackgroundColor3 = hueColor
        colorPoint.Position = UDim2.new(0, currentSat * colorArea.AbsoluteSize.X, 0, (1 - currentVal) * colorArea.AbsoluteSize.Y)
        colorPoint.BackgroundColor3 = Color3.fromHSV(currentHue, currentSat, currentVal)
    end

    local function updateHueSlider() huePoint.Position = UDim2.new(0, currentHue * hueSlider.AbsoluteSize.X, 0.5, 0) end

    local function updateHSVFromRGB()
        local h, s, v = cpObj.Color:ToHSV()
        currentHue = h; currentSat = s; currentVal = v
        updateColorArea()
        updateHueSlider()
    end

    local colorAreaDragging = false
    colorArea.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            colorAreaDragging = true
            local mousePos = getMousePos(input)
            currentSat = math.clamp((mousePos.X - colorArea.AbsolutePosition.X) / colorArea.AbsoluteSize.X, 0, 1)
            currentVal = 1 - math.clamp((mousePos.Y - colorArea.AbsolutePosition.Y) / colorArea.AbsoluteSize.Y, 0, 1)
            updateColorArea(); updateColorFromHSV()
        end
    end)

    colorArea.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then colorAreaDragging = false end end)

    local hueDragging = false

    hueSlider.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            hueDragging = true
            local mousePos = getMousePos(input)
            currentHue = math.clamp((mousePos.X - hueSlider.AbsolutePosition.X) / hueSlider.AbsoluteSize.X, 0, 1)
            updateHueSlider(); updateColorArea(); updateColorFromHSV()
        end
    end)

    hueSlider.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then hueDragging = false end end)

    trackConnection(UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            colorAreaDragging = false
            hueDragging = false
        end
    end))

    trackConnection(UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if colorAreaDragging then
            local mousePos = getMousePos(input)
            currentSat = math.clamp((mousePos.X - colorArea.AbsolutePosition.X) / colorArea.AbsoluteSize.X, 0, 1)
            currentVal = 1 - math.clamp((mousePos.Y - colorArea.AbsolutePosition.Y) / colorArea.AbsoluteSize.Y, 0, 1)
            updateColorArea(); updateColorFromHSV()
        elseif hueDragging then
            local mousePos = getMousePos(input)
            currentHue = math.clamp((mousePos.X - hueSlider.AbsolutePosition.X) / hueSlider.AbsoluteSize.X, 0, 1)
            updateHueSlider(); updateColorArea(); updateColorFromHSV()
        end
    end))

    preview.MouseButton1Click:Connect(function()
        colorPickerOpen = not colorPickerOpen
        colorPickerFrame.Visible = colorPickerOpen
        container.Size = colorPickerOpen and UDim2.new(0, 208, 0, 180) or UDim2.new(0, 208, 0, 55)
    end)

    local function updateColor()
        local rv = math.clamp(math.floor(tonumber(rBox.Text) or 0), 0, 255)
        local gv = math.clamp(math.floor(tonumber(gBox.Text) or 0), 0, 255)
        local bv = math.clamp(math.floor(tonumber(bBox.Text) or 0), 0, 255)

        rBox.Text = tostring(rv); gBox.Text = tostring(gv); bBox.Text = tostring(bv)
        cpObj.Color = Color3.fromRGB(rv, gv, bv)
        preview.BackgroundColor3 = cpObj.Color
        updateHSVFromRGB()
        pcall(settings.Callback, cpObj.Color)
        if self._window then self._window:_markDirty() end
    end

    rBox.FocusLost:Connect(updateColor)
    gBox.FocusLost:Connect(updateColor)
    bBox.FocusLost:Connect(updateColor)
    cpObj.Instance = container

    local _tab = self

    cpObj.Set = function(self, newColor)
        if typeof(newColor) ~= "Color3" then warn("BeBetter | ColorPicker:Set expected Color3") return end
        cpObj.Color = newColor
        preview.BackgroundColor3 = newColor
        rBox.Text = tostring(math.floor(newColor.R * 255))
        gBox.Text = tostring(math.floor(newColor.G * 255))
        bBox.Text = tostring(math.floor(newColor.B * 255))
        updateHSVFromRGB()
        pcall(settings.Callback, newColor)
        if _tab._window then _tab._window:_markDirty() end
    end

    updateHSVFromRGB()

    local _cfgId = self._window:_makeConfigId(self.Name, "Color", settings.Name, settings.ConfigId)

    self._window:_registerConfig(_cfgId,
        function() return { r = cpObj.Color.R, g = cpObj.Color.G, b = cpObj.Color.B } end,
        function(v)
            if type(v) == "table" and type(v.r) == "number" and type(v.g) == "number" and type(v.b) == "number" then cpObj:Set(Color3.new(math.clamp(v.r, 0, 1), math.clamp(v.g, 0, 1), math.clamp(v.b, 0, 1))) end
        end)

    return cpObj
end

function Tab:CreateDropdown(settings)
    if type(self) ~= "table" or self.IsDummy or not self.FuncFrame then return bbMakeDummy("Dropdown", "Tab:CreateDropdown must be called on a valid Tab object") end

    settings = bbSafeSettings(settings, "CreateDropdown")
    settings.Name = bbSafeString(settings.Name, "CreateDropdown", "Name", "Dropdown")
    settings.Options = bbSafeTable(settings.Options, "CreateDropdown '" .. settings.Name .. "'", "Options", {})
    settings.Callback = bbSafeCallback(settings.Callback, "CreateDropdown '" .. settings.Name .. "'")

    if settings.CurrentOption == nil then settings.CurrentOption = settings.Options[1] or "" end
    settings.CurrentOption = tostring(settings.CurrentOption)

    if #settings.Options > 0 then
        local found = false

        for _, opt in ipairs(settings.Options) do
            if tostring(opt) == settings.CurrentOption then
                found = true
                break
            end
        end

        if not found then
            bbWarn("CreateDropdown '" .. settings.Name .. "'", "CurrentOption was not found in Options. Using first option.")
            settings.CurrentOption = tostring(settings.Options[1])
        end
    end

    local function formatMainText(value) return settings.Name .. ": " end

	local container = Instance.new("Frame")
	container.Name = "Dropdown_" .. settings.Name
	container.Parent = self.FuncFrame
	container.BackgroundTransparency = 1
	container.Size = UDim2.new(0, 208, 0, 35)
	container.ClipsDescendants = true
	
	local mainBtn = Instance.new("TextButton")
	mainBtn.Parent = container
	mainBtn.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
	mainBtn.BackgroundTransparency = 0.3
	mainBtn.BorderSizePixel = 0
	mainBtn.Size = UDim2.new(1, -4, 0, 31)
	mainBtn.Position = UDim2.new(0, 2, 0, 2)
    mainBtn.Font = DefaultFont
    mainBtn.Text = ""
    mainBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    mainBtn.TextSize = 18
    mainBtn.TextWrapped = false
    mainBtn.TextXAlignment = Enum.TextXAlignment.Left
    applyCorner(mainBtn)
    applyStroke(mainBtn, 2)
    applyLensEffect(mainBtn)
    addPressAnimation(mainBtn)

    local LEFT_PAD = 10
    local RIGHT_GAP = 26

    local mainLabel = Instance.new("TextLabel")
    mainLabel.Name = "MainLabel"
    mainLabel.Parent = mainBtn
    mainLabel.BackgroundTransparency = 1
    mainLabel.Position = UDim2.new(0, LEFT_PAD, 0, 0)
    mainLabel.Size = UDim2.new(1, -(LEFT_PAD + RIGHT_GAP), 1, 0)
    mainLabel.Font = DefaultFont
    mainLabel.Text = formatMainText(settings.CurrentOption)
    mainLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    mainLabel.TextSize = 18
    mainLabel.TextWrapped = false
    mainLabel.TextXAlignment = Enum.TextXAlignment.Left
    mainLabel.TextYAlignment = Enum.TextYAlignment.Center
    mainLabel.TextTruncate = Enum.TextTruncate.AtEnd
    mainLabel.ZIndex = mainBtn.ZIndex + 2

    local mainTextGradient = Instance.new("UIGradient")
    mainTextGradient.Rotation = 90
    mainTextGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(210, 235, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 200, 255))})
    mainTextGradient.Transparency = NumberSequence.new(0)
    mainTextGradient.Parent = mainLabel

	local arrow = Instance.new("TextLabel")
	arrow.Parent = mainBtn
	arrow.BackgroundTransparency = 1
	arrow.Size = UDim2.new(0, 20, 1, 0)
	arrow.Position = UDim2.new(1, -22, 0, 0)
	arrow.Font = DefaultFont
	arrow.Text = "▼"
	arrow.TextColor3 = Color3.fromRGB(255, 255, 255)
	arrow.TextSize = 14
	arrow.ZIndex = mainBtn.ZIndex + 3
	
	local optionsFrame = Instance.new("Frame")
	optionsFrame.Parent = container
	optionsFrame.BackgroundTransparency = 1
	optionsFrame.Size = UDim2.new(1, 0, 0, 0)
	optionsFrame.Position = UDim2.new(0, 0, 0, 37)
	optionsFrame.Visible = false
	optionsFrame.ClipsDescendants = true
	
	local optPadding = Instance.new("UIPadding")
	optPadding.Parent = optionsFrame
	optPadding.PaddingLeft = UDim.new(0, 6)
	optPadding.PaddingRight = UDim.new(0, 6)
	optPadding.PaddingTop = UDim.new(0, 4)
	optPadding.PaddingBottom = UDim.new(0, 4)
	
	local listLayout = Instance.new("UIListLayout")
	listLayout.Parent = optionsFrame
	listLayout.Padding = UDim.new(0, 4)
	listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	
	local isOpen = false
	local ddObj = {CurrentOption = settings.CurrentOption}

    local shimmerHandles = {}

    local function startSelectedShimmer()
        if not optionsFrame.Visible then return end
        for _, child in ipairs(optionsFrame:GetChildren()) do
            if child:IsA("TextButton") then
                local bg = child:FindFirstChild("LensEffectBG") or child
                if child.Text == tostring(ddObj.CurrentOption) then
                    if not shimmerHandles[child] then shimmerHandles[child] = addShimmer(bg) end
                end
            end
        end
    end

    local function stopAllShimmer()
        for _, h in pairs(shimmerHandles) do h.Stop() end
        shimmerHandles = {}
    end
	
	local function updateSelectionVisuals()
		for _, child in ipairs(optionsFrame:GetChildren()) do
			if child:IsA("TextButton") then
				local bg = child:FindFirstChild("LensEffectBG") or child
				if child.Text == tostring(ddObj.CurrentOption) then
					bg.BackgroundColor3 = Color3.fromRGB(50, 150, 255)
					bg.BackgroundTransparency = 0
				else
					bg.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
					bg.BackgroundTransparency = 0.3
				end
			end
		end
	end

	local function calculateHeight()
		local count = #settings.Options
		if count == 0 then return 0 end
		local padV = optPadding.PaddingTop.Offset + optPadding.PaddingBottom.Offset
		return count * 30 + (count - 1) * 4 + padV
	end
	
	local function animateOpen()
		optionsFrame.Visible = true
		optionsFrame.Size = UDim2.new(1, 0, 0, 0)
		local targetH = calculateHeight()
		TweenService:Create(arrow, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Rotation = 180}):Play()
		TweenService:Create(container, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(0, 208, 0, 37 + targetH)}):Play()
		TweenService:Create(optionsFrame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(1, 0, 0, targetH)}):Play()
		
		local optBtns = {}
		for _, child in ipairs(optionsFrame:GetChildren()) do if child:IsA("TextButton") then table.insert(optBtns, child) end end
		
		for i, optBtn in ipairs(optBtns) do
			local bgTarget = optBtn:FindFirstChild("LensEffectBG") or optBtn
			local isSelected = (optBtn.Text == tostring(ddObj.CurrentOption))
			
			bgTarget.BackgroundTransparency = 1
			bgTarget.Size = UDim2.new(0.8, 0, 0, 20)
			bgTarget.Position = UDim2.new(0.1, 0, 0, 8)
			optBtn.TextTransparency = 1
			
			task.delay(0.04 * (i - 1), function()
				if not optBtn or not optBtn.Parent then return end
				TweenService:Create(bgTarget, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					Size = UDim2.new(1, 0, 0, 30), 
					Position = UDim2.new(0, 0, 0, 0), 
					BackgroundTransparency = isSelected and 0 or 0.3,
					BackgroundColor3 = isSelected and Color3.fromRGB(50, 150, 255) or Color3.fromRGB(0, 35, 102)
				}):Play()
				TweenService:Create(optBtn, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
			end)
		end
		
		task.delay(0.4, function()
            if not container or not container.Parent then return end

            local funcFrame = self.FuncFrame
            local funcList = self.FuncList

            if not funcFrame or not funcList then return end
			local containerAbsY = container.AbsolutePosition.Y + container.AbsoluteSize.Y
			local funcFrameBottom = funcFrame.AbsolutePosition.Y + funcFrame.AbsoluteSize.Y
			if containerAbsY > funcFrameBottom then
				local scrollNeeded = containerAbsY - funcFrameBottom
				TweenService:Create(funcFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {CanvasPosition = Vector2.new(0, funcFrame.CanvasPosition.Y + scrollNeeded)}):Play()
			end
			funcFrame.CanvasSize = UDim2.new(0, 0, 0, funcList.AbsoluteContentSize.Y + 18)
            startSelectedShimmer()
		end)
	end
	
	local function animateClose()
		TweenService:Create(arrow, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Rotation = 0}):Play()
		for _, child in ipairs(optionsFrame:GetChildren()) do
			if child:IsA("TextButton") then
				local bgTarget = child:FindFirstChild("LensEffectBG") or child
				TweenService:Create(bgTarget, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
					Size = UDim2.new(0.6, 0, 0, 0), BackgroundTransparency = 1
				}):Play()
				TweenService:Create(child, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), {TextTransparency = 1}):Play()
			end
		end

		TweenService:Create(optionsFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Size = UDim2.new(1, 0, 0, 0)}):Play()
		TweenService:Create(container, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Size = UDim2.new(0, 208, 0, 35)}):Play()
		
        task.delay(0.3, function()
			optionsFrame.Visible = false
            stopAllShimmer()
			for _, child in ipairs(optionsFrame:GetChildren()) do
				if child:IsA("TextButton") then
					local bgTarget = child:FindFirstChild("LensEffectBG") or child
					bgTarget.Size = UDim2.new(1, 0, 0, 30)
					bgTarget.Position = UDim2.new(0, 0, 0, 0)
				end
			end
		end)
	end
	
	local function buildOptions()
        stopAllShimmer()
		for _, child in ipairs(optionsFrame:GetChildren()) do if child:IsA("TextButton") or child:IsA("TextLabel") then child:Destroy() end end
		for _, opt in ipairs(settings.Options) do
			local optBtn = Instance.new("TextButton")
			optBtn.Parent = optionsFrame
			optBtn.BackgroundColor3 = Color3.fromRGB(0, 35, 102)
			optBtn.BackgroundTransparency = 0.3
			optBtn.BorderSizePixel = 0
			optBtn.Size = UDim2.new(1, 0, 0, 30)
			optBtn.Font = DefaultFont
			optBtn.Text = tostring(opt)
			optBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
			optBtn.TextSize = 16
            optBtn.TextWrapped = false
            optBtn.TextXAlignment = Enum.TextXAlignment.Center
            optBtn.TextTruncate = Enum.TextTruncate.AtEnd
			
			applyCorner(optBtn)
			applyStroke(optBtn, 1.5)
			applyLensEffect(optBtn)
			addPressAnimation(optBtn)
			
            optBtn.MouseButton1Click:Connect(function()
                ddObj.CurrentOption = opt
                mainLabel.Text = formatMainText(opt)
                updateSelectionVisuals()
                isOpen = false
                animateClose()
                pcall(settings.Callback, opt)
                if self._window then self._window:_markDirty() end
            end)
		end
		updateSelectionVisuals()
	end
	
	buildOptions()
	
	mainBtn.MouseButton1Click:Connect(function()
		isOpen = not isOpen
		if isOpen then animateOpen() else animateClose() end
	end)
	
	ddObj.Instance = container
    local _tab = self

    ddObj.Set = function(self, newOpt)
        ddObj.CurrentOption = newOpt
        mainLabel.Text = formatMainText(newOpt)
        buildOptions()
        pcall(settings.Callback, newOpt)
        if _tab._window then _tab._window:_markDirty() end
    end

	ddObj.Refresh = function(self, newOptions)
		if type(newOptions) ~= "table" then warn("BeBetter | Dropdown:Refresh expected table") return end
		settings.Options = newOptions
		buildOptions()
	end

	local _cfgId = self._window:_makeConfigId(self.Name, "Dropdown", settings.Name, settings.ConfigId)
    
    self._window:_registerConfig(_cfgId,
        function() return { option = tostring(ddObj.CurrentOption) } end,
        function(v)
            if type(v) ~= "table" then return end
            local s = v.option
            if s == nil then return end
            local found = nil
            for _, opt in ipairs(settings.Options) do if tostring(opt) == tostring(s) then found = opt break end end
            ddObj:Set(found ~= nil and found or s)
        end)

	return ddObj
end

local function resolveCorner(value, api)
	if type(value) ~= "string" or value == "" then
		if value ~= nil then bbWarn(api, "'Corner' must be a string like \"BottomRight\". Using default '" .. NOTIF_DEFAULT_CORNER .. "'.") end
		return NOTIF_DEFAULT_CORNER
	end

	local normalized = value:lower():gsub("[^a-z]", "")
	local corner = CORNER_ALIAS[normalized]
	
    if not corner then
		bbWarn(api, "Unknown Corner '" .. tostring(value) .. "'. Using default '" .. NOTIF_DEFAULT_CORNER .. "'.")
		return NOTIF_DEFAULT_CORNER
	end

	return corner
end

local function makeNotifDummy(reason)
	bbWarn("Notify", tostring(reason) .. " Returning safe no-op notification.")
	return { Instance = nil, Dismiss = function() end }
end

local function addNotificationTextGradient(label)
	if not label then return end
	local old = label:FindFirstChildOfClass("UIGradient")
	if old then old:Destroy() end

	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(210, 235, 255)),
		ColorSequenceKeypoint.new(1,   Color3.fromRGB(160, 200, 255))})
	gradient.Transparency = NumberSequence.new(0)
	gradient.Parent = label
end

local function ensureNotificationsScreenGui()
	if State.notificationsGui and State.notificationsGui.Parent then return State.notificationsGui end

	local function removeOld(target)
		if not target then return end
		pcall(function()
			for _, g in ipairs(target:GetChildren()) do
				if g:IsA("ScreenGui") and g.Name == "BeBetterNotifications" then g:Destroy() end
			end
		end)
	end

	local localPlayer = game.Players.LocalPlayer
	if not localPlayer then
		local deadline = tick() + 5
		while not localPlayer and tick() < deadline do
			task.wait(0.05)
			localPlayer = game.Players.LocalPlayer
		end
	end

	pcall(function() if localPlayer then removeOld(localPlayer:FindFirstChild("PlayerGui")) end end)
	pcall(function() removeOld(CoreGui) end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "BeBetterNotifications"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 1000001
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local parented = pcall(function() gui.Parent = CoreGui end)
	if not parented or gui.Parent ~= CoreGui then
		local playerGui = localPlayer and localPlayer:FindFirstChild("PlayerGui")
		if playerGui then gui.Parent = playerGui end
	end

	State.notificationsGui = gui
	State.notificationsContainers = {}
	State.notificationsOrder = State.notificationsOrder or 0
	State.notificationsActive = State.notificationsActive or {}

	return gui
end

local function getContainerForCorner(corner)
	local gui = ensureNotificationsScreenGui()
	State.notificationsContainers = State.notificationsContainers or {}

	local cached = State.notificationsContainers[corner]
	if cached and cached.Parent then return cached end

	local layout = CORNER_LAYOUT[corner]

	local container = Instance.new("Frame")
	container.Name = "NotificationsContainer_" .. corner
	container.BackgroundTransparency = 1
	container.AnchorPoint = layout.anchor
	container.Position = layout.position
	container.Size = UDim2.new(0, NOTIF_WIDTH + 24, 1, -28)
	container.ClipsDescendants = false
	container.Parent = gui

	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = layout.hAlign
	list.VerticalAlignment = layout.vAlign
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 10)
	list.Parent = container

	State.notificationsContainers[corner] = container

	return container
end

function BeBetter:Notify(arg1, arg2, arg3)
	local _note, _dismiss

	local ok, err = pcall(function()
		local settings
		if type(arg1) == "table" then settings = arg1
        else settings = { Title = arg1, Content = arg2, Duration = arg3 } end
		settings = bbSafeSettings(settings, "Notify")

		local title = bbSafeString(settings.Title, "Notify", "Title", "BeBetter")
		local content = bbSafeStringAllowEmpty(settings.Content, "Notify", "Content", "")
		local duration = bbSafeNumber(settings.Duration, "Notify", "Duration", 4)
		local accent = bbSafeColor3(settings.Color, "Notify", "Color", Color3.fromRGB(50, 220, 255))
		local maxNotifications = bbSafeNumber(settings.MaxNotifications, "Notify", "MaxNotifications", NOTIF_MAX_NOTIFICATIONS)

		local cornerRaw = settings.Corner
		if cornerRaw == nil then cornerRaw = settings.Position end
		local corner = resolveCorner(cornerRaw, "Notify")
		local layout = CORNER_LAYOUT[corner]

		if duration ~= duration then duration = 4 end
		if duration < 0 then
			bbWarn("Notify", "'Duration' is negative. Using fallback 4.")
			duration = 4
		end

		maxNotifications = math.clamp(math.floor(maxNotifications), 0, 50)

		local container = getContainerForCorner(corner)
		if not container then error("notification container unavailable", 0) end

		State.notificationsOrder = (State.notificationsOrder or 0) + 1

		local order = State.notificationsOrder
		State.notificationsActive = State.notificationsActive or {}

		local titleHeight = TextService:GetTextSize(title, 16, DefaultFont, Vector2.new(NOTIF_TEXT_W, 10000)).Y
		local contentHeight = 0

		if content ~= "" then contentHeight = TextService:GetTextSize(content, 14, DefaultFont, Vector2.new(NOTIF_TEXT_W, 10000)).Y + 4 end

		local innerH = (content ~= "") and (titleHeight + 4 + contentHeight) or titleHeight
		local targetHeight = math.max(NOTIF_STAR_SIZE + NOTIF_SIDE_PAD * 2, innerH + NOTIF_SIDE_PAD * 2)

		local titleY
		if content == "" then titleY = (targetHeight - titleHeight) / 2
        else titleY = NOTIF_SIDE_PAD end
		local contentY = titleY + titleHeight + 4

		local Z_NOTE = 20
		local Z_BG = 20
		local Z_FX2 = 22
		local Z_TEXT = 23

		local note = Instance.new("TextButton")
		note.Name = "BeBetterNotification"
		note.AutoButtonColor = false
		note.BackgroundColor3 = Color3.fromRGB(0, 35, 41)
		note.BackgroundTransparency = NOTIF_BG_TRANSP
		note.BorderSizePixel = 0
		note.Text = ""
		note.ClipsDescendants = false
		note.Size = UDim2.new(0, NOTIF_WIDTH, 0, 0)
		note.LayoutOrder = (layout.vAlign == Enum.VerticalAlignment.Bottom) and order or -order
		note:SetAttribute("BeBetterOrder", order)
		note.ZIndex = Z_NOTE
		note.Parent = container
		_note = note
		applyCorner(note, 8, 8, 8, 8)
		local stroke = applyStroke(note, 2, Color3.fromRGB(255, 255, 255))
		local lens = applyLensEffect(note)
		local background = (lens and lens.Background) or note

		if lens then
			pcall(function() if lens.Background  then lens.Background.ZIndex = Z_BG  end end)
			pcall(function() if lens.InnerShadow then lens.InnerShadow.ZIndex = Z_FX2 end end)
		end

		local star = Instance.new("TextLabel")
		star.Name = "Star"
		star.BackgroundTransparency = 1
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.new(0, NOTIF_STAR_LEFT + NOTIF_STAR_SIZE / 2, 0.5, 0)
		star.Size = UDim2.new(0, NOTIF_STAR_SIZE, 0, NOTIF_STAR_SIZE)
		star.Font = DefaultFont
		star.Text = NOTIF_STAR_CHAR
		star.TextColor3 = accent
		star.TextSize = 18
		star.TextXAlignment = Enum.TextXAlignment.Center
		star.TextYAlignment = Enum.TextYAlignment.Center
		star.ZIndex = Z_TEXT
		star.Parent = note

		local titleLabel = Instance.new("TextLabel")
		titleLabel.Name = "Title"
		titleLabel.BackgroundTransparency = 1
		titleLabel.Position = UDim2.new(0, NOTIF_TEXT_LEFT, 0, titleY)
		titleLabel.Size = UDim2.new(0, NOTIF_TEXT_W, 0, titleHeight)
		titleLabel.Font = DefaultFont
		titleLabel.Text = title
		titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		titleLabel.TextSize = 16
		titleLabel.TextXAlignment = Enum.TextXAlignment.Left
		titleLabel.TextYAlignment = Enum.TextYAlignment.Top
		titleLabel.TextWrapped = true
		titleLabel.ZIndex = Z_TEXT
		titleLabel.Parent = note
		addNotificationTextGradient(titleLabel)

		local contentLabel = nil
		if content ~= "" then
			contentLabel = Instance.new("TextLabel")
			contentLabel.Name = "Content"
			contentLabel.BackgroundTransparency = 1
			contentLabel.Position = UDim2.new(0, NOTIF_TEXT_LEFT, 0, contentY)
			contentLabel.Size = UDim2.new(0, NOTIF_TEXT_W, 0, math.max(10, contentHeight - 4))
			contentLabel.Font = DefaultFont
			contentLabel.Text = content
			contentLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
			contentLabel.TextSize = 14
			contentLabel.TextXAlignment = Enum.TextXAlignment.Left
			contentLabel.TextYAlignment = Enum.TextYAlignment.Top
			contentLabel.TextWrapped = true
			contentLabel.ZIndex = Z_TEXT
			contentLabel.Parent = note
			addNotificationTextGradient(contentLabel)
		end

		background.BackgroundTransparency = 1
		if stroke then stroke.Transparency = 1 end
		titleLabel.TextTransparency = 1
		star.TextTransparency = 1
		if contentLabel then contentLabel.TextTransparency = 1 end
		if lens and lens.InnerShadow then lens.InnerShadow.ImageTransparency = 1 end

		local dismissed = false
		local openTween = nil
		local spinTween = nil
		local timerTween = nil

		local function dismiss()
			if dismissed then return end
			dismissed = true

			pcall(function() note:SetAttribute("Closing", true) end)
			State.notificationsActive[note] = nil

			if openTween  then pcall(function() openTween:Cancel()  end) end
			if spinTween  then pcall(function() spinTween:Cancel()  end) end
			if timerTween then pcall(function() timerTween:Cancel() end) end

			pcall(function()
				TweenService:Create(note, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Size = UDim2.new(0, NOTIF_WIDTH, 0, 0) }):Play()
				TweenService:Create(background, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ BackgroundTransparency = 1 }):Play()
				if stroke and stroke.Parent then
					TweenService:Create(stroke, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
						{ Transparency = 1 }):Play()
				end
				TweenService:Create(titleLabel, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ TextTransparency = 1 }):Play()
				TweenService:Create(star, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ TextTransparency = 1 }):Play()
				if contentLabel then
					TweenService:Create(contentLabel, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
						{ TextTransparency = 1 }):Play()
				end
				if lens then
					if lens.InnerShadow then
						TweenService:Create(lens.InnerShadow, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
							{ ImageTransparency = 1 }):Play()
					end
					if lens.Highlight  then lens.Highlight.Transparency = NumberSequence.new(1) end
					if lens.Aberration then lens.Aberration.Transparency = NumberSequence.new(1) end
				end
			end)

			task.delay(0.28, function() pcall(function() note:Destroy() end) end)
		end
		_dismiss = dismiss

		State.notificationsActive[note] = dismiss
		pcall(function() note.MouseButton1Click:Connect(dismiss) end)

		openTween = TweenService:Create(note, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = UDim2.new(0, NOTIF_WIDTH, 0, targetHeight) })

		pcall(function()
			TweenService:Create(background, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ BackgroundTransparency = NOTIF_BG_TRANSP }):Play()
			if stroke then
				TweenService:Create(stroke, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Transparency = 0 }):Play()
			end
			TweenService:Create(titleLabel, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ TextTransparency = 0 }):Play()
			TweenService:Create(star, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ TextTransparency = 0 }):Play()
			if contentLabel then
				TweenService:Create(contentLabel, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ TextTransparency = NOTIF_CONTENT_TRANSP }):Play()
			end
			if lens and lens.InnerShadow then
				TweenService:Create(lens.InnerShadow, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ ImageTransparency = 0.7 }):Play()
			end
		end)
		openTween:Play()

		spinTween = TweenService:Create(star,
			TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false, 0),
			{ Rotation = 360 })
		spinTween:Play()

		if maxNotifications > 0 then
			local active = {}
			for activeNote, dismissFunc in pairs(State.notificationsActive) do
				if activeNote and activeNote.Parent == container and not activeNote:GetAttribute("Closing") then
					table.insert(active, {
						note = activeNote,
						order = activeNote:GetAttribute("BeBetterOrder") or 0,
						dismiss = dismissFunc,
					})
				end
			end
			table.sort(active, function(a, b) return a.order < b.order end)
			while #active > maxNotifications do
				local oldest = table.remove(active, 1)
				if oldest and oldest.dismiss then pcall(oldest.dismiss) end
			end
		end

		if duration > 0 then
			local timerObj = Instance.new("Frame")
			timerObj.Name = "Timer"
			timerObj.BackgroundTransparency = 1
			timerObj.Size = UDim2.new(1, 0, 0, 0)
			timerObj.Parent = note

			timerTween = TweenService:Create(timerObj,
				TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out),
				{ Size = UDim2.new(0, 0, 0, 0) })

			pcall(function()
				note.MouseEnter:Connect(function() if not dismissed and timerTween then pcall(function() timerTween:Pause() end) end end)
				note.MouseLeave:Connect(function() if not dismissed and timerTween then pcall(function() timerTween:Resume() end) end end)
			end)

			timerTween:Play()
			timerTween.Completed:Connect(dismiss)
		end
	end)

	if not ok then
		bbWarn("Notify", "Internal error while creating notification: " .. tostring(err))
		if _dismiss then pcall(_dismiss)
		elseif _note then pcall(function() _note:Destroy() end) end

		return makeNotifDummy("notification could not be created")
	end

	return { Instance = _note, Dismiss = _dismiss or function() end }
end

function BeBetter:ClearNotifications()
	pcall(function()
		if not State.notificationsActive then return end
		local active = {}
		for _, dismissFunc in pairs(State.notificationsActive) do if type(dismissFunc) == "function" then table.insert(active, dismissFunc) end end
		for _, dismissFunc in ipairs(active) do pcall(dismissFunc) end
	end)
end

function Window:Notify(...) return BeBetter:Notify(...) end
function Window:ClearNotifications(...) return BeBetter:ClearNotifications(...) end

if type(getgenv) == "function" then pcall(function() if getgenv().BeBetter == nil then getgenv().BeBetter = BeBetter end end) end

return BeBetter