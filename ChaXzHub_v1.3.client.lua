--[[
    ChaXz Hub UI Framework v1.3
    Single client-side LocalScript
    Place in: StarterPlayer > StarterPlayerScripts

    Includes:
      - Dark/Cyan theme, draggable responsive window
      - Sidebar + pages
      - Toggle, Dropdown, Slider, Button
      - PC RightControl hide/show shortcut
      - Mobile floating CX button (draggable)
      - Touch-friendly controls
      - Config Save/Load via ReplicatedStorage.ChaXzConfigRemote

    IMPORTANT:
      DataStore must be handled by a separate server Script in
      ServerScriptService. A LocalScript cannot access DataStoreService.
      This UI expects a RemoteFunction named ChaXzConfigRemote with
      InvokeServer("Save", table) and InvokeServer("Load") contracts.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local old = PlayerGui:FindFirstChild("ChaXzHub")
if old then old:Destroy() end

local Theme = {
    Background = Color3.fromRGB(27, 29, 32),
    Sidebar = Color3.fromRGB(31, 33, 36),
    Panel = Color3.fromRGB(39, 42, 46),
    Element = Color3.fromRGB(47, 50, 54),
    Accent = Color3.fromRGB(80, 200, 245),
    Text = Color3.fromRGB(240, 240, 240),
    SubText = Color3.fromRGB(160, 165, 170),
}

local function Create(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function Corner(parent, radius)
    return Create("UICorner", {
        CornerRadius = UDim.new(0, radius or 6)
    }, parent)
end

local function Tween(object, properties, duration)
    local tween = TweenService:Create(
        object,
        TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        properties
    )
    tween:Play()
    return tween
end

local Screen = Create("ScreenGui", {
    Name = "ChaXzHub",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = false,
}, PlayerGui)

local Main = Create("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(760, 470),
    Position = UDim2.new(0.5, -380, 0.5, -235),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, Screen)
Corner(Main, 9)

local Topbar = Create("Frame", {
    Name = "Topbar",
    Size = UDim2.new(1, 0, 0, 44),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
    Active = true,
}, Main)

local Title = Create("TextLabel", {
    Name = "Title",
    Size = UDim2.new(1, -65, 1, 0),
    Position = UDim2.fromOffset(14, 0),
    BackgroundTransparency = 1,
    Text = "ChaXz Hub Premium | Maps: SUWANA",
    TextColor3 = Theme.SubText,
    Font = Enum.Font.Gotham,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Topbar)

local Close = Create("TextButton", {
    Name = "HideButton",
    Size = UDim2.fromOffset(42, 36),
    Position = UDim2.new(1, -46, 0, 4),
    BackgroundTransparency = 1,
    Text = "×",
    TextColor3 = Theme.Text,
    Font = Enum.Font.Gotham,
    TextSize = 25,
    AutoButtonColor = false,
}, Topbar)

local Sidebar = Create("Frame", {
    Name = "Sidebar",
    Size = UDim2.new(0, 180, 1, -54),
    Position = UDim2.fromOffset(0, 50),
    BackgroundColor3 = Theme.Sidebar,
    BorderSizePixel = 0,
}, Main)

Create("UIPadding", {
    PaddingTop = UDim.new(0, 10),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
}, Sidebar)

Create("UIListLayout", {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, Sidebar)

local Content = Create("Frame", {
    Name = "Content",
    Size = UDim2.new(1, -190, 1, -54),
    Position = UDim2.fromOffset(190, 50),
    BackgroundTransparency = 1,
}, Main)

local PageTitle = Create("TextLabel", {
    Name = "PageTitle",
    Size = UDim2.new(1, -20, 0, 42),
    Position = UDim2.fromOffset(10, 0),
    BackgroundTransparency = 1,
    Text = "",
    TextColor3 = Theme.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 24,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Content)

local PageContainer = Create("Frame", {
    Name = "PageContainer",
    Size = UDim2.new(1, -10, 1, -48),
    Position = UDim2.fromOffset(5, 45),
    BackgroundTransparency = 1,
}, Content)

local Pages = {}
local IsMobile = false
local SidebarWidth = 180
local Hub = { Controls = {} }

local function NewRow(page, height)
    local row = Create("Frame", {
        Size = UDim2.new(1, -5, 0, height),
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
    }, page.Frame)
    Corner(row, 6)
    return row
end

local function MakeLabel(parent, text, widthOffset)
    return Create("TextLabel", {
        Size = UDim2.new(1, widthOffset or -150, 1, 0),
        Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.Text,
        Font = Enum.Font.Gotham,
        TextSize = IsMobile and 11 or 12,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
end

function Hub:RegisterControl(key, controlType, control)
    assert(type(key) == "string" and key ~= "", "A unique ConfigKey is required")
    assert(not self.Controls[key], "Duplicate ConfigKey: " .. key)
    self.Controls[key] = {
        Type = controlType,
        Set = control.Set,
        Get = control.Get,
    }
end

function Hub:SelectPage(data)
    for _, page in ipairs(Pages) do
        local selected = page == data
        page.Frame.Visible = selected
        page.Accent.Visible = selected
        Tween(page.Button, {
            BackgroundColor3 = selected and Theme.Panel or Theme.Sidebar
        })
    end
    PageTitle.Text = data.Name
end

function Hub:AddPage(name, iconText)
    local pageFrame = Create("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = Theme.Accent,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(),
        Visible = false,
    }, PageContainer)

    Create("UIPadding", {
        PaddingRight = UDim.new(0, 4),
        PaddingBottom = UDim.new(0, 8),
    }, pageFrame)

    Create("UIListLayout", {
        Padding = UDim.new(0, 7),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, pageFrame)

    local button = Create("TextButton", {
        Name = name .. "Button",
        Size = UDim2.new(1, 0, 0, 38),
        BackgroundColor3 = Theme.Sidebar,
        Text = (iconText or "•") .. "   " .. name,
        TextColor3 = Theme.Text,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
    }, Sidebar)
    Corner(button, 7)

    local accent = Create("Frame", {
        Size = UDim2.new(0, 3, 0.55, 0),
        Position = UDim2.new(0, 0, 0.225, 0),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Visible = false,
    }, button)
    Corner(accent, 4)

    local data = {
        Name = name,
        Frame = pageFrame,
        Button = button,
        Accent = accent,
    }
    table.insert(Pages, data)

    button.Activated:Connect(function()
        Hub:SelectPage(data)
    end)

    if #Pages == 1 then
        Hub:SelectPage(data)
    end

    return data
end

function Hub:AddToggle(page, text, default, callback, configKey)
    local value = default == true
    local row = NewRow(page, IsMobile and 50 or 42)
    MakeLabel(row, text)

    local switch = Create("TextButton", {
        Size = UDim2.fromOffset(IsMobile and 50 or 42, IsMobile and 28 or 22),
        Position = UDim2.new(1, IsMobile and -60 or -52, 0.5, IsMobile and -14 or -11),
        BackgroundColor3 = value and Theme.Accent or Theme.Element,
        Text = "",
        AutoButtonColor = false,
    }, row)
    Corner(switch, 20)

    local circle = Create("Frame", {
        Size = UDim2.fromOffset(IsMobile and 22 or 16, IsMobile and 22 or 16),
        Position = value and UDim2.new(1, IsMobile and -25 or -19, 0.5, IsMobile and -11 or -8)
            or UDim2.fromOffset(3, IsMobile and 3 or 3),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, switch)
    Corner(circle, 20)

    local function set(newValue)
        if typeof(newValue) ~= "boolean" then return end
        value = newValue
        Tween(switch, { BackgroundColor3 = value and Theme.Accent or Theme.Element })
        Tween(circle, {
            Position = value and UDim2.new(1, IsMobile and -25 or -19, 0.5, IsMobile and -11 or -8)
                or UDim2.fromOffset(3, 3)
        })
        if callback then callback(value) end
    end

    switch.Activated:Connect(function() set(not value) end)

    local control = { Set = set, Get = function() return value end }
    if configKey then Hub:RegisterControl(configKey, "Toggle", control) end
    return control
end

function Hub:AddDropdown(page, text, options, default, callback, configKey)
    assert(type(options) == "table" and #options > 0, "Dropdown options cannot be empty")
    local selected = default or options[1]
    local expanded = false
    local optionButtons = {}
    local row = NewRow(page, IsMobile and 66 or 58)

    Create("TextLabel", {
        Size = UDim2.new(1, -20, 0, 24),
        Position = UDim2.fromOffset(12, 2),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.Text,
        Font = Enum.Font.Gotham,
        TextSize = IsMobile and 11 or 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)

    local selectButton = Create("TextButton", {
        Size = UDim2.new(1, -20, 0, IsMobile and 36 or 30),
        Position = UDim2.fromOffset(10, IsMobile and 27 or 25),
        BackgroundColor3 = Theme.Element,
        Text = tostring(selected) .. "   ▼",
        TextColor3 = Theme.Text,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        AutoButtonColor = false,
    }, row)
    Corner(selectButton, 6)

    local function validOption(value)
        for _, option in ipairs(options) do
            if option == value then return true end
        end
        return false
    end

    local set

    local function refresh()
        for _, button in ipairs(optionButtons) do button:Destroy() end
        table.clear(optionButtons)

        local baseHeight = IsMobile and 66 or 58
        local optionHeight = IsMobile and 38 or 32
        row.Size = UDim2.new(1, -5, 0, expanded and (baseHeight + #options * optionHeight) or baseHeight)
        if not expanded then return end

        for index, option in ipairs(options) do
            local button = Create("TextButton", {
                Size = UDim2.new(1, -20, 0, optionHeight - 4),
                Position = UDim2.fromOffset(10, baseHeight + (index - 1) * optionHeight),
                BackgroundColor3 = Theme.Element,
                Text = tostring(option),
                TextColor3 = Theme.Text,
                Font = Enum.Font.Gotham,
                TextSize = 11,
                AutoButtonColor = true,
            }, row)
            Corner(button, 5)
            table.insert(optionButtons, button)
            button.Activated:Connect(function()
                set(option)
                expanded = false
                refresh()
            end)
        end
    end

    set = function(value)
        if not validOption(value) then return end
        selected = value
        selectButton.Text = tostring(selected) .. "   ▼"
        if callback then callback(selected) end
    end

    selectButton.Activated:Connect(function()
        expanded = not expanded
        refresh()
    end)

    local control = { Set = set, Get = function() return selected end }
    if configKey then Hub:RegisterControl(configKey, "Dropdown", control) end
    return control
end

function Hub:AddSlider(page, text, minimum, maximum, default, callback, configKey)
    assert(maximum > minimum, "Slider maximum must exceed minimum")
    local value = math.clamp(tonumber(default) or minimum, minimum, maximum)
    local row = NewRow(page, IsMobile and 66 or 58)

    Create("TextLabel", {
        Size = UDim2.new(1, -75, 0, 25),
        Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.Text,
        Font = Enum.Font.Gotham,
        TextSize = IsMobile and 11 or 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)

    local valueLabel = Create("TextLabel", {
        Size = UDim2.fromOffset(60, 25),
        Position = UDim2.new(1, -68, 0, 0),
        BackgroundTransparency = 1,
        Text = string.format("%.2f", value),
        TextColor3 = Theme.SubText,
        Font = Enum.Font.Gotham,
        TextSize = 11,
    }, row)

    local bar = Create("Frame", {
        Size = UDim2.new(1, -30, 0, IsMobile and 8 or 5),
        Position = UDim2.fromOffset(15, IsMobile and 43 or 39),
        BackgroundColor3 = Theme.Element,
        BorderSizePixel = 0,
        Active = true,
    }, row)
    Corner(bar, 5)

    local fill = Create("Frame", {
        Size = UDim2.new((value - minimum) / (maximum - minimum), 0, 1, 0),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
    }, bar)
    Corner(fill, 5)

    local knobSize = IsMobile and 20 or 14
    local knob = Create("Frame", {
        Size = UDim2.fromOffset(knobSize, knobSize),
        Position = UDim2.new((value - minimum) / (maximum - minimum), -knobSize / 2, 0.5, -knobSize / 2),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
    }, bar)
    Corner(knob, 20)

    local function set(newValue)
        newValue = tonumber(newValue)
        if not newValue then return end
        value = math.clamp(newValue, minimum, maximum)
        local percent = (value - minimum) / (maximum - minimum)
        fill.Size = UDim2.new(percent, 0, 1, 0)
        knob.Position = UDim2.new(percent, -knobSize / 2, 0.5, -knobSize / 2)
        valueLabel.Text = string.format("%.2f", value)
        if callback then callback(value) end
    end

    local dragging = false
    local activeTouch = nil

    local function updateFromInput(input)
        local width = bar.AbsoluteSize.X
        if width <= 0 then return end
        local percent = math.clamp(
            (input.Position.X - bar.AbsolutePosition.X) / width,
            0, 1
        )
        set(minimum + (maximum - minimum) * percent)
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            updateFromInput(input)
        elseif input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            activeTouch = input
            updateFromInput(input)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement then
            updateFromInput(input)
        elseif input.UserInputType == Enum.UserInputType.Touch and input == activeTouch then
            updateFromInput(input)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        elseif input == activeTouch then
            dragging = false
            activeTouch = nil
        end
    end)

    local control = { Set = set, Get = function() return value end }
    if configKey then Hub:RegisterControl(configKey, "Slider", control) end
    return control
end

function Hub:AddButton(page, text, callback)
    local row = NewRow(page, IsMobile and 48 or 40)
    local button = Create("TextButton", {
        Size = UDim2.new(1, -12, 1, -8),
        Position = UDim2.fromOffset(6, 4),
        BackgroundColor3 = Theme.Element,
        Text = text,
        TextColor3 = Theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        AutoButtonColor = true,
    }, row)
    Corner(button, 5)
    button.Activated:Connect(function()
        if callback then callback() end
    end)
    return button
end

-- Config API: requires the server RemoteFunction described in the header.
local function getConfigRemote()
    local remote = ReplicatedStorage:FindFirstChild("ChaXzConfigRemote")
    if remote and remote:IsA("RemoteFunction") then return remote end
    return nil
end

function Hub:SaveConfig()
    local remote = getConfigRemote()
    if not remote then
        warn("[ChaXz] ChaXzConfigRemote is missing. Add the server config Script.")
        return false
    end

    local data = {}
    for key, control in pairs(self.Controls) do
        data[key] = control.Get()
    end

    local ok, success, message = pcall(function()
        return remote:InvokeServer("Save", data)
    end)

    if not ok then
        warn("[ChaXz] Save request failed:", success)
        return false
    end
    if not success then
        warn("[ChaXz] Save failed:", message)
        return false
    end
    print("[ChaXz] Config saved")
    return true
end

function Hub:LoadConfig()
    local remote = getConfigRemote()
    if not remote then
        warn("[ChaXz] ChaXzConfigRemote is missing. Add the server config Script.")
        return false
    end

    local ok, success, dataOrMessage = pcall(function()
        return remote:InvokeServer("Load")
    end)

    if not ok then
        warn("[ChaXz] Load request failed:", success)
        return false
    end
    if not success or typeof(dataOrMessage) ~= "table" then
        warn("[ChaXz] Load failed:", dataOrMessage)
        return false
    end

    for key, value in pairs(dataOrMessage) do
        local control = self.Controls[key]
        if control then
            local validType =
                (control.Type == "Toggle" and typeof(value) == "boolean") or
                (control.Type == "Dropdown" and typeof(value) == "string") or
                (control.Type == "Slider" and typeof(value) == "number")
            if validType then control.Set(value) end
        end
    end

    print("[ChaXz] Config loaded")
    return true
end

-- Responsive layout
local Camera = workspace.CurrentCamera
local function UpdateResponsive()
    Camera = workspace.CurrentCamera
    if not Camera then return end

    local viewport = Camera.ViewportSize
    IsMobile = viewport.X < 600

    local width = math.max(280, math.min(760, viewport.X * 0.94))
    local height = math.max(300, math.min(700, viewport.Y * 0.82))
    SidebarWidth = IsMobile and math.clamp(math.floor(width * 0.29), 88, 118) or 180

    Main.Size = UDim2.fromOffset(width, height)
    Main.Position = UDim2.new(0.5, -width / 2, 0.5, -height / 2)

    Title.Size = UDim2.new(1, -65, 1, 0)
    Title.TextSize = IsMobile and 10 or 13

    Sidebar.Size = UDim2.new(0, SidebarWidth, 1, -54)
    Sidebar.Position = UDim2.fromOffset(0, 50)
    local padding = Sidebar:FindFirstChildOfClass("UIPadding")
    if padding then
        padding.PaddingLeft = UDim.new(0, IsMobile and 4 or 8)
        padding.PaddingRight = UDim.new(0, IsMobile and 4 or 8)
    end

    for _, page in ipairs(Pages) do
        page.Button.Size = UDim2.new(1, 0, 0, IsMobile and 44 or 38)
        page.Button.TextSize = IsMobile and 10 or 12
    end

    Content.Position = UDim2.fromOffset(SidebarWidth + 5, 50)
    Content.Size = UDim2.new(1, -(SidebarWidth + 10), 1, -54)
    PageTitle.TextSize = IsMobile and 18 or 24
    PageContainer.Position = UDim2.fromOffset(5, 45)
    PageContainer.Size = UDim2.new(1, -10, 1, -48)
end

-- Window drag: mouse and touch
local windowDragging = false
local windowDragInput = nil
local windowDragStart = nil
local windowStartPosition = nil

Topbar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        windowDragging = true
        windowDragInput = input
        windowDragStart = input.Position
        windowStartPosition = Main.AbsolutePosition
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not windowDragging then return end
    local isMouseMove = input.UserInputType == Enum.UserInputType.MouseMovement
    local isActiveTouch = input.UserInputType == Enum.UserInputType.Touch and input == windowDragInput
    if not isMouseMove and not isActiveTouch then return end

    local camera = workspace.CurrentCamera
    if not camera then return end
    local delta = input.Position - windowDragStart
    local viewport = camera.ViewportSize
    local maxX = math.max(0, viewport.X - Main.AbsoluteSize.X)
    local maxY = math.max(0, viewport.Y - Main.AbsoluteSize.Y)
    local x = math.clamp(windowStartPosition.X + delta.X, 0, maxX)
    local y = math.clamp(windowStartPosition.Y + delta.Y, 0, maxY)
    Main.Position = UDim2.fromOffset(x, y)
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input == windowDragInput then
        windowDragging = false
        windowDragInput = nil
    end
end)

-- Visibility controller and mobile floating button
local Visibility = { Visible = true }
local FloatButton = Create("TextButton", {
    Name = "ChaXzFloatingButton",
    Size = UDim2.fromOffset(54, 54),
    Position = UDim2.new(1, -74, 0.72, 0),
    BackgroundColor3 = Theme.Background,
    Text = "CX",
    TextColor3 = Theme.Accent,
    TextSize = 18,
    Font = Enum.Font.GothamBold,
    Visible = false,
    AutoButtonColor = false,
    ZIndex = 20,
}, Screen)
Corner(FloatButton, 100)
Create("UIStroke", { Color = Theme.Accent, Thickness = 2 }, FloatButton)

function Visibility:SetVisible(state)
    self.Visible = state
    Main.Visible = state
    FloatButton.Visible = not state
end

function Visibility:Toggle()
    self:SetVisible(not self.Visible)
end

Close.Activated:Connect(function()
    Visibility:SetVisible(false)
end)

local floatDragging = false
local floatInput = nil
local floatStart = nil
local floatStartPosition = nil
local floatMoved = false
local suppressFloatClick = false

FloatButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
        or input.UserInputType == Enum.UserInputType.MouseButton1 then
        floatDragging = true
        floatInput = input
        floatStart = input.Position
        floatStartPosition = FloatButton.AbsolutePosition
        floatMoved = false
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not floatDragging then return end
    local isMouseMove = input.UserInputType == Enum.UserInputType.MouseMovement
    local isActiveTouch = input.UserInputType == Enum.UserInputType.Touch and input == floatInput
    if not isMouseMove and not isActiveTouch then return end

    local delta = input.Position - floatStart
    if delta.Magnitude > 8 then floatMoved = true end
    if not floatMoved then return end

    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    local x = math.clamp(floatStartPosition.X + delta.X, 0, viewport.X - FloatButton.AbsoluteSize.X)
    local y = math.clamp(floatStartPosition.Y + delta.Y, 0, viewport.Y - FloatButton.AbsoluteSize.Y)
    FloatButton.Position = UDim2.fromOffset(x, y)
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input == floatInput then
        suppressFloatClick = floatMoved
        floatDragging = false
        floatInput = nil
        task.delay(0.05, function() suppressFloatClick = false end)
    end
end)

FloatButton.Activated:Connect(function()
    if suppressFloatClick then return end
    Visibility:SetVisible(true)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.RightControl then
        Visibility:Toggle()
    end
end)

-- Example pages and controls. Replace/add your own pages and callbacks.
local Mining = Hub:AddPage("ขุดแร่", "⛏")
local Wood = Hub:AddPage("ตัดไม้ & กวาดสนาม", "🌳")
local Farming = Hub:AddPage("นาบัว & ช้าง", "🌱")
local Fishing = Hub:AddPage("ตกปลา", "🎣")
local Activities = Hub:AddPage("ฝึกกาย / สมาธิ / พระ", "✦")
local Rewards = Hub:AddPage("ขาย / รางวัล / หวย", "$ ")
local Utility = Hub:AddPage("กินดื่ม & ESP", "♡")
local Teleport = Hub:AddPage("จุดต่างๆ", "➤")
local Settings = Hub:AddPage("ตั้งค่า", "⚙")

Hub:AddToggle(Mining, "เปิดฟาร์มขุดแร่อัตโนมัติ", false, function(value)
    print("[ChaXz] Auto Mining:", value)
end, "auto_mining")

Hub:AddDropdown(Mining, "เลือกแร่ที่ต้องการขุด", {
    "Copper", "Iron", "Gold", "Diamond"
}, "Copper", function(value)
    print("[ChaXz] Selected Ore:", value)
end, "selected_ore")

Hub:AddToggle(Mining, "ถืออีโต้ตัดอัตโนมัติ", false, function(value)
    print("[ChaXz] Auto Tool:", value)
end, "auto_tool")

Hub:AddToggle(Mining, "ล็อกทิศทางตัวละคร", false, function(value)
    print("[ChaXz] Lock Direction:", value)
end, "lock_direction")

Hub:AddSlider(Mining, "จำนวนครั้งก่อนเปลี่ยนก้อน", 1, 10, 5, function(value)
    print("[ChaXz] Hit Count:", value)
end, "hit_count")

Hub:AddSlider(Mining, "ระยะหยุดก่อนทำงาน", 0, 10, 3.5, function(value)
    print("[ChaXz] Stop Distance:", value)
end, "stop_distance")

Hub:AddToggle(Wood, "เปิดตัวอย่างระบบตัดไม้", false, function(v)
    print("[ChaXz] Woodcutting:", v)
end, "woodcutting_demo")

Hub:AddToggle(Farming, "เปิดตัวอย่างระบบฟาร์ม", false, function(v)
    print("[ChaXz] Farming:", v)
end, "farming_demo")

Hub:AddToggle(Fishing, "เปิดตัวอย่างระบบตกปลา", false, function(v)
    print("[ChaXz] Fishing:", v)
end, "fishing_demo")

Hub:AddToggle(Activities, "เปิดตัวอย่างกิจกรรม", false, function(v)
    print("[ChaXz] Activities:", v)
end, "activities_demo")

Hub:AddToggle(Rewards, "แสดงตัวอย่างรางวัล", false, function(v)
    print("[ChaXz] Rewards:", v)
end, "rewards_demo")

Hub:AddToggle(Utility, "แสดงข้อมูล UI ตัวอย่าง", false, function(v)
    print("[ChaXz] UI Info:", v)
end, "ui_info_demo")

Hub:AddToggle(Teleport, "แสดงรายการจุดที่บันทึกไว้", false, function(v)
    print("[ChaXz] Saved Locations:", v)
end, "saved_locations_demo")

Hub:AddButton(Settings, "SAVE CONFIG", function()
    Hub:SaveConfig()
end)

Hub:AddButton(Settings, "LOAD CONFIG", function()
    Hub:LoadConfig()
end)

Hub:AddButton(Settings, "HIDE WINDOW", function()
    Visibility:SetVisible(false)
end)

-- Initial responsive pass and update newly-created pages.
UpdateResponsive()

local function bindCamera(camera)
    if not camera then return end
    camera:GetPropertyChangedSignal("ViewportSize"):Connect(UpdateResponsive)
end

bindCamera(workspace.CurrentCamera)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = workspace.CurrentCamera
    bindCamera(Camera)
    UpdateResponsive()
end)

-- Keep the selected page and initial visibility predictable.
Hub:SelectPage(Mining)

-- Optional auto-load: uncomment if you want config loaded on startup.
-- task.spawn(function()
--     task.wait(2)
--     Hub:LoadConfig()
-- end)

print("[ChaXz] Hub UI Framework v1.3 loaded")
