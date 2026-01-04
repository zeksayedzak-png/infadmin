-- ============================================
-- 📱 RESOURCE CONTROLLER PRO - تحكم كامل في الموارد
-- للهاتف: loadstring(game:HttpGet(""))()
-- ============================================

local Players = game:GetService("Players")
local localPlayer = Players.LocalPlayer
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

print("🎮 RESOURCE CONTROLLER PRO LOADING...")

-- قاعدة بيانات الموارد
local RESOURCE_DATABASE = {
    Tools = {},
    Items = {},
    Currency = {},
    Materials = {},
    Weapons = {},
    Armor = {},
    Consumables = {},
    Custom = {}
}

-- إحصائيات التعديل
local MODIFICATION_STATS = {
    Added = 0,
    Removed = 0,
    Modified = 0,
    TotalValue = 0
}

-- 🔍 فحص شامل للموارد
function SCAN_ALL_RESOURCES()
    print("🔍 Scanning all resources...")
    
    -- إعادة تهيئة
    for category, _ in pairs(RESOURCE_DATABASE) do
        RESOURCE_DATABASE[category] = {}
    end
    
    MODIFICATION_STATS = {Added = 0, Removed = 0, Modified = 0, TotalValue = 0}
    
    -- 1. فحص Backpack كامل
    if localPlayer:FindFirstChild("Backpack") then
        for _, item in pairs(localPlayer.Backpack:GetChildren()) do
            local itemData = {
                Name = item.Name,
                Class = item.ClassName,
                Original = item:Clone(),
                Value = 1, -- قيمة افتراضية
                Properties = {}
            }
            
            -- استخراج الخصائص
            for _, prop in pairs({"Value", "Amount", "Quantity", "Count", "Points", "Coins", "Gold", "Cash", "Money"}) do
                if item:FindFirstChild(prop) then
                    itemData.Value = item[prop].Value or item[prop]
                end
            end
            
            -- تصنيف العنصر
            if item:IsA("Tool") then
                table.insert(RESOURCE_DATABASE.Tools, itemData)
            elseif item.Name:lower():find("sword") or item.Name:lower():find("gun") or item.Name:lower():find("weapon") then
                table.insert(RESOURCE_DATABASE.Weapons, itemData)
            elseif item.Name:lower():find("armor") or item.Name:lower():find("shield") then
                table.insert(RESOURCE_DATABASE.Armor, itemData)
            else
                table.insert(RESOURCE_DATABASE.Items, itemData)
            end
            
            MODIFICATION_STATS.TotalValue = MODIFICATION_STATS.TotalValue + itemData.Value
        end
    end
    
    -- 2. فحص PlayerGui للعملات
    if localPlayer:FindFirstChild("PlayerGui") then
        for _, gui in pairs(localPlayer.PlayerGui:GetDescendants()) do
            if gui:IsA("TextLabel") or gui:IsA("TextButton") then
                local text = gui.Text
                if text and (string.find(text, "%d+") or 
                   string.find(text:lower(), "coin") or 
                   string.find(text:lower(), "gold") or
                   string.find(text:lower(), "cash") or
                   string.find(text:lower(), "money")) then
                    
                    local value = tonumber(string.match(text, "%d+")) or 0
                    if value > 0 then
                        table.insert(RESOURCE_DATABASE.Currency, {
                            Name = gui.Name,
                            Type = gui.ClassName,
                            Value = value,
                            Object = gui
                        })
                        MODIFICATION_STATS.TotalValue = MODIFICATION_STATS.TotalValue + value
                    end
                end
            end
        end
    end
    
    -- 3. فحص Leaderstats (إذا موجود)
    if localPlayer:FindFirstChild("leaderstats") then
        for _, stat in pairs(localPlayer.leaderstats:GetChildren()) do
            if tonumber(stat.Value) then
                table.insert(RESOURCE_DATABASE.Currency, {
                    Name = stat.Name,
                    Type = "Leaderstat",
                    Value = stat.Value,
                    Object = stat
                })
                MODIFICATION_STATS.TotalValue = MODIFICATION_STATS.TotalValue + stat.Value
            end
        end
    end
    
    print("✅ Scan complete! Found:")
    for category, items in pairs(RESOURCE_DATABASE) do
        if #items > 0 then
            print("   • " .. category .. ": " .. #items)
        end
    end
    print("   • Total Value: " .. MODIFICATION_STATS.TotalValue)
    
    return RESOURCE_DATABASE
end

-- 🔧 تعديل الموارد
function MODIFY_RESOURCE(category, itemName, operation, amount)
    amount = tonumber(amount) or 1
    
    for _, item in pairs(RESOURCE_DATABASE[category] or {}) do
        if string.find(item.Name:lower(), itemName:lower()) or item.Name == itemName then
            local success = false
            
            if operation == "ADD" or operation == "INCREASE" then
                if item.Object and item.Object:IsA("IntValue") then
                    item.Object.Value = item.Object.Value + amount
                    item.Value = item.Value + amount
                    MODIFICATION_STATS.Added = MODIFICATION_STATS.Added + amount
                    MODIFICATION_STATS.TotalValue = MODIFICATION_STATS.TotalValue + amount
                    success = true
                elseif item.Class == "Tool" then
                    -- تكرار الأدوات
                    for i = 1, amount do
                        local clone = item.Original:Clone()
                        clone.Parent = localPlayer.Backpack
                    end
                    success = true
                end
                
            elseif operation == "REMOVE" or operation == "DECREASE" then
                if item.Object and item.Object:IsA("IntValue") then
                    item.Object.Value = math.max(0, item.Object.Value - amount)
                    item.Value = math.max(0, item.Value - amount)
                    MODIFICATION_STATS.Removed = MODIFICATION_STATS.Removed + amount
                    MODIFICATION_STATS.TotalValue = MODIFICATION_STATS.TotalValue - amount
                    success = true
                elseif item.Class == "Tool" then
                    -- إزالة الأدوات
                    local tools = localPlayer.Backpack:GetChildren()
                    local removed = 0
                    for _, tool in pairs(tools) do
                        if tool.Name == item.Name and removed < amount then
                            tool:Destroy()
                            removed = removed + 1
                        end
                    end
                    success = true
                end
                
            elseif operation == "SET" then
                if item.Object and item.Object:IsA("IntValue") then
                    item.Object.Value = amount
                    item.Value = amount
                    MODIFICATION_STATS.Modified = MODIFICATION_STATS.Modified + 1
                    success = true
                end
            end
            
            if success then
                print("✅ Modified: " .. item.Name .. " (" .. operation .. " " .. amount .. ")")
                return true
            end
        end
    end
    
    print("❌ Resource not found: " .. itemName)
    return false
end

-- 🎨 واجهة هاتف متحركة
function CREATE_MOBILE_CONTROL_UI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "ResourceControllerMobile"
    gui.ResetOnSpawn = false
    gui.Parent = localPlayer:WaitForChild("PlayerGui")
    
    -- الإطار الرئيسي (متعلق في منتصف الشاشة)
    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "ControlPanel"
    mainFrame.Size = UDim2.new(0.85, 0, 0.8, 0)
    mainFrame.Position = UDim2.new(0.075, 0, 0.1, 0)
    mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
    mainFrame.BackgroundTransparency = 0.1
    mainFrame.BorderSizePixel = 0
    mainFrame.ClipsDescendants = true
    mainFrame.Parent = gui
    
    -- جعل الإطار قابل للسحب بالأصابع
    local dragButton = Instance.new("TextButton")
    dragButton.Name = "DragHandle"
    dragButton.Text = "≡ RESOURCE CONTROLLER ≡"
    dragButton.Size = UDim2.new(1, 0, 0.08, 0)
    dragButton.Position = UDim2.new(0, 0, 0, 0)
    dragButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    dragButton.TextColor3 = Color3.new(1, 1, 1)
    dragButton.Font = Enum.Font.GothamBlack
    dragButton.TextSize = 14
    dragButton.TextScaled = true
    dragButton.BorderSizePixel = 0
    dragButton.Parent = mainFrame
    
    -- إحصائيات سريعة
    local statsFrame = Instance.new("Frame")
    statsFrame.Size = UDim2.new(1, 0, 0.15, 0)
    statsFrame.Position = UDim2.new(0, 0, 0.09, 0)
    statsFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 70)
    statsFrame.BorderSizePixel = 0
    statsFrame.Parent = mainFrame
    
    local statsText = Instance.new("TextLabel")
    statsText.Name = "StatsDisplay"
    statsText.Text = "📊 Total Value: 0\n📦 Items: 0 | 🛠️ Tools: 0"
    statsText.Size = UDim2.new(0.95, 0, 0.9, 0)
    statsText.Position = UDim2.new(0.025, 0, 0.05, 0)
    statsText.BackgroundTransparency = 1
    statsText.TextColor3 = Color3.new(0, 1, 1)
    statsText.Font = Enum.Font.GothamBold
    statsText.TextSize = 12
    statsText.TextXAlignment = Enum.TextXAlignment.Left
    statsText.Parent = statsFrame
    
    -- منطقة التحكم
    local controlArea = Instance.new("Frame")
    controlArea.Size = UDim2.new(1, 0, 0.5, 0)
    controlArea.Position = UDim2.new(0, 0, 0.25, 0)
    controlArea.BackgroundTransparency = 1
    controlArea.Parent = mainFrame
    
    -- خيارات التحكم
    local controls = {
        {Name = "🔍 SCAN", Color = Color3.fromRGB(0, 150, 200), Action = function()
            SCAN_ALL_RESOURCES()
            UPDATE_STATS()
        end},
        
        {Name = "➕ ADD ALL", Color = Color3.fromRGB(0, 200, 100), Action = function()
            BATCH_MODIFY("ADD", 100)
        end},
        
        {Name = "➖ REMOVE HALF", Color = Color3.fromRGB(200, 100, 0), Action = function()
            BATCH_MODIFY("REMOVE", 0.5)
        end},
        
        {Name = "💰 MAX CURRENCY", Color = Color3.fromRGB(255, 215, 0), Action = function()
            MAXIMIZE_CURRENCY()
        end},
        
        {Name = "🔄 DUPLICATE TOOLS", Color = Color3.fromRGB(100, 100, 200), Action = function()
            DUPLICATE_ALL_TOOLS()
        end},
        
        {Name = "📋 COPY IDs", Color = Color3.fromRGB(150, 0, 150), Action = function()
            COPY_ALL_IDS()
        end}
    }
    
    -- إنشاء أزرار التحكم
    local buttonSize = UDim2.new(0.48, 0, 0.18, 0)
    local buttonSpacing = 0.02
    
    for i, control in ipairs(controls) do
        local row = math.floor((i-1)/2)
        local col = (i-1) % 2
        
        local btn = Instance.new("TextButton")
        btn.Name = "Control_" .. control.Name
        btn.Text = control.Name
        btn.Size = buttonSize
        btn.Position = UDim2.new(col * 0.5 + buttonSpacing, 0, row * 0.2 + buttonSpacing, 0)
        btn.BackgroundColor3 = control.Color
        btn.TextColor3 = Color3.new(1, 1, 1)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.TextScaled = true
        btn.BorderSizePixel = 0
        btn.Parent = controlArea
        
        -- تأثير عند الضغط
        btn.MouseButton1Down:Connect(function()
            btn.BackgroundTransparency = 0.3
        end)
        
        btn.MouseButton1Up:Connect(function()
            btn.BackgroundTransparency = 0
            control.Action()
        end)
    end
    
    -- منطقة الإدخال اليدوي
    local inputFrame = Instance.new("Frame")
    inputFrame.Size = UDim2.new(1, 0, 0.3, 0)
    inputFrame.Position = UDim2.new(0, 0, 0.76, 0)
    inputFrame.BackgroundColor3 = Color3.fromRGB(50, 50, 80)
    inputFrame.Parent = mainFrame
    
    local inputBox = Instance.new("TextBox")
    inputBox.Name = "CommandInput"
    inputBox.PlaceholderText = "Enter command: ADD Sword 10  OR  REMOVE Gold 100"
    inputBox.Size = UDim2.new(0.9, 0, 0.25, 0)
    inputBox.Position = UDim2.new(0.05, 0, 0.1, 0)
    inputBox.BackgroundColor3 = Color3.fromRGB(30, 30, 50)
    inputBox.TextColor3 = Color3.new(1, 1, 1)
    inputBox.Font = Enum.Font.Gotham
    inputBox.TextSize = 12
    inputBox.ClearTextOnFocus = false
    inputBox.Parent = inputFrame
    
    local executeBtn = Instance.new("TextButton")
    executeBtn.Text = "⚡ EXECUTE COMMAND"
    executeBtn.Size = UDim2.new(0.9, 0, 0.25, 0)
    executeBtn.Position = UDim2.new(0.05, 0, 0.4, 0)
    executeBtn.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
    executeBtn.TextColor3 = Color3.new(1, 1, 1)
    executeBtn.Font = Enum.Font.GothamBlack
    executeBtn.TextSize = 14
    executeBtn.Parent = inputFrame
    
    executeBtn.MouseButton1Click:Connect(function()
        local command = inputBox.Text
        if command ~= "" then
            EXECUTE_COMMAND(command)
            inputBox.Text = ""
        end
    end)
    
    -- زر الإغلاق
    local closeBtn = Instance.new("TextButton")
    closeBtn.Text = "✕"
    closeBtn.Size = UDim2.new(0.08, 0, 0.08, 0)
    closeBtn.Position = UDim2.new(0.92, 0, 0, 0)
    closeBtn.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
    closeBtn.TextColor3 = Color3.new(1, 1, 1)
    closeBtn.Font = Enum.Font.GothamBlack
    closeBtn.TextSize = 16
    closeBtn.Parent = mainFrame
    
    closeBtn.MouseButton1Click:Connect(function()
        gui:Destroy()
    end)
    
    -- وظيفة تحديث الإحصائيات
    function UPDATE_STATS()
        local tools = #RESOURCE_DATABASE.Tools
        local items = #RESOURCE_DATABASE.Items + #RESOURCE_DATABASE.Weapons + #RESOURCE_DATABASE.Armor
        local currency = #RESOURCE_DATABASE.Currency
        
        statsText.Text = string.format(
            "📊 Total Value: %d\n📦 Items: %d | 🛠️ Tools: %d | 💰 Currency: %d",
            MODIFICATION_STATS.TotalValue, items, tools, currency
        )
    end
    
    -- وظيفة تعديل جماعي
    function BATCH_MODIFY(operation, amount)
        for category, items in pairs(RESOURCE_DATABASE) do
            for _, item in pairs(items) do
                if operation == "ADD" then
                    MODIFY_RESOURCE(category, item.Name, "ADD", amount)
                elseif operation == "REMOVE" then
                    if amount == 0.5 then
                        local removeAmount = math.floor(item.Value * 0.5)
                        if removeAmount > 0 then
                            MODIFY_RESOURCE(category, item.Name, "REMOVE", removeAmount)
                        end
                    end
                end
            end
        end
        UPDATE_STATS()
    end
    
    -- تعظيم العملات
    function MAXIMIZE_CURRENCY()
        for _, currency in pairs(RESOURCE_DATABASE.Currency) do
            MODIFY_RESOURCE("Currency", currency.Name, "SET", 999999)
        end
        UPDATE_STATS()
    end
    
    -- تكرار الأدوات
    function DUPLICATE_ALL_TOOLS()
        for _, tool in pairs(RESOURCE_DATABASE.Tools) do
            for i = 1, 5 do
                local clone = tool.Original:Clone()
                clone.Parent = localPlayer.Backpack
            end
        end
        UPDATE_STATS()
    end
    
    -- نسخ IDs
    function COPY_ALL_IDS()
        local allText = ""
        for category, items in pairs(RESOURCE_DATABASE) do
            if #items > 0 then
                allText = allText .. "📁 " .. category .. ":\n"
                for _, item in pairs(items) do
                    allText = allText .. "• " .. item.Name .. " = " .. item.Value .. "\n"
                end
                allText = allText .. "\n"
            end
        end
        
        -- عرض للنسخ
        local copyGui = Instance.new("ScreenGui")
        copyGui.Parent = localPlayer.PlayerGui
        
        local copyFrame = Instance.new("Frame")
        copyFrame.Size = UDim2.new(0.9, 0, 0.7, 0)
        copyFrame.Position = UDim2.new(0.05, 0, 0.15, 0)
        copyFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 40)
        copyFrame.Parent = copyGui
        
        local copyBox = Instance.new("TextBox")
        copyBox.Text = allText
        copyBox.Size = UDim2.new(0.95, 0, 0.8, 0)
        copyBox.Position = UDim2.new(0.025, 0, 0.05, 0)
        copyBox.MultiLine = true
        copyBox.TextWrapped = true
        copyBox.BackgroundTransparency = 1
        copyBox.TextColor3 = Color3.new(1, 1, 1)
        copyBox.Font = Enum.Font.Code
        copyBox.TextSize = 11
        copyBox.Parent = copyFrame
        
        copyBox:CaptureFocus()
        copyBox.SelectionStart = 1
        copyBox.CursorPosition = #allText
        
        local closeCopy = Instance.new("TextButton")
        closeCopy.Text = "✓ COPIED"
        closeCopy.Size = UDim2.new(0.9, 0, 0.1, 0)
        closeCopy.Position = UDim2.new(0.05, 0, 0.88, 0)
        closeCopy.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
        closeCopy.TextColor3 = Color3.new(1, 1, 1)
        closeCopy.Font = Enum.Font.GothamBold
        closeCopy.Parent = copyFrame
        
        closeCopy.MouseButton1Click:Connect(function()
            copyGui:Destroy()
        end)
    end
    
    -- تنفيذ الأوامر النصية
    function EXECUTE_COMMAND(command)
        local parts = {}
        for part in string.gmatch(command, "%S+") do
            table.insert(parts, part)
        end
        
        if #parts >= 3 then
            local operation = parts[1]:upper()
            local itemName = parts[2]
            local amount = tonumber(parts[3]) or 1
            
            -- البحث في كل الفئات
            for category, items in pairs(RESOURCE_DATABASE) do
                if MODIFY_RESOURCE(category, itemName, operation, amount) then
                    UPDATE_STATS()
                    return
                end
            end
            
            -- إذا لم يتم العثور
            print("❌ Command failed: " .. command)
        else
            print("❌ Invalid command format")
        end
    end
    
    -- جعل الإطار قابل للسحب
    local dragging = false
    local dragStart, frameStart
    
    dragButton.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            frameStart = mainFrame.Position
            
            local connection
            connection = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    connection:Disconnect()
                end
            end)
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
            local delta = input.Position - dragStart
            mainFrame.Position = UDim2.new(
                frameStart.X.Scale, 
                frameStart.X.Offset + delta.X,
                frameStart.Y.Scale,
                frameStart.Y.Offset + delta.Y
            )
        end
    end)
    
    -- مسح تلقائي عند التحميل
    task.spawn(function()
        wait(1)
        SCAN_ALL_RESOURCES()
        UPDATE_STATS()
    end)
    
    return gui
end

-- ============================================
-- 🚀 التشغيل الفوري
-- ============================================

CREATE_MOBILE_CONTROL_UI()

print("\n" .. string.rep("🎮", 60))
print("🎮 RESOURCE CONTROLLER PRO LOADED!")
print("📱 Mobile Touch Interface Ready")
print("✨ Features:")
print("   • Scan all resources automatically")
print("   • Add/Remove resources with buttons")
print("   • Manual command input")
print("   • Draggable interface")
print("   • Real-time stats")
print(string.rep("🎮", 60))

print("\n📝 Commands Examples:")
print("   ADD Sword 5")
print("   REMOVE Gold 100")
print("   SET Coins 999999")
