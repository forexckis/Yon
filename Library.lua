local RunService = game:GetService("RunService")
local input = game:GetService("UserInputService")
local mouse = game:GetService("Players").LocalPlayer:GetMouse()
local inset = game:GetService("GuiService"):GetGuiInset()

local function EmptyFunction() end

--//Utils
local util = {} do
    function util.new(type, options, children)
        local instance = Instance.new(type)
        
        if instance:IsA("GuiObject") then instance.BorderSizePixel = 0 end

        if instance:IsA("TextLabel") then
            instance.TextXAlignment = Enum.TextXAlignment.Left
            instance.TextYAlignment = Enum.TextYAlignment.Top
        end

        if instance:IsA("TextButton") or instance:IsA("ImageButton") then
            instance.AutoButtonColor = false
            if instance:IsA("TextButton") then instance.Text = "" end
        end
        
        for i,v in pairs(options) do
            instance[i] = v
        end

        if not children then return instance end

        local toReturn = {instance}

        for i,v in pairs(children) do
            v.Parent = instance
            table.insert(toReturn, v)
        end

        return unpack(toReturn)
    end

    function util.children(parent, children)
        local toReturn = {}

        for _,child in pairs(children) do
            child.Parent = parent
            table.insert(toReturn, child)
        end

        return unpack(toReturn)
    end

    local TweenService = game:GetService("TweenService")
    function util.tween(instance, properties, duration)
        TweenService:Create(instance, TweenInfo.new(duration, Enum.EasingStyle.Linear), properties):Play()
    end
end

--//Classes
local library = { values = {} } --> values is a table of positions of all interactables on the UI
library.__index = library
local tab = {}
tab.__index = tab
local panel = {}
panel.__index = panel
local interactable = {}
interactable.__index = interactable

--//Theme
local theme = getgenv().theme or {
    BackColor = Color3.fromRGB(45, 45, 50),
    TopBar = Color3.fromRGB(50, 50, 58),

    UpperContainer = Color3.fromRGB(50, 50, 58),
    InnerContainer = Color3.fromRGB(55, 55, 62),

    InteractableBackground = Color3.fromRGB(45, 45, 58),
    InteractableOutline = Color3.fromRGB(100, 100, 100),

    Accent = Color3.fromRGB(130, 130, 180), --> Used for hover outlines, selected tab

    NotSelectedTab = Color3.fromRGB(70, 70, 100), --> shows on all OTHER tabs

    TextColor = Color3.fromRGB(255,255,255),
    SubTextColor = Color3.fromRGB(200,200,200),


    ButtonTop = Color3.fromRGB(50, 50, 64), --Top color layer of the button.
    ButtonBottom = Color3.fromRGB(58, 58, 85), --Under layer of the button -> reveals as tranparency lowers
}

--//Library
do
    function library.init(title, version, id, position, size)
        local position = position or UDim2.new(0.2, 0, 0.2, 0)
        local size = size or UDim2.new(0, 720, 0, 420)

        local ScreenGui,MasterContainer = util.new("ScreenGui", { Parent = game:GetService("CoreGui"), Name=id }, {
            util.new("Frame", { --MasterContainer
                Size = size,
                Position = position,
                BackgroundColor3 = theme.BackColor,
                ClipsDescendants = true,
                Name = "MasterContainer"
            })
        })

        --//Remove & Disconnect pre-existing UI's under same ID
        local preexisting = getgenv()[id]
        if preexisting then
            for i,v in pairs(preexisting.connections) do
                v:Disconnect()
            end
            preexisting.GUI:Destroy()
        end

        local connections = {}
        getgenv()[id] = {
            connections = connections,
            GUI = ScreenGui
        }

        --//Tip bar
        local TipBar = util.new("TextLabel", {
            Parent = MasterContainer,
            Size = UDim2.new(0,0,0,12),
            Position = UDim2.new(0,0,1,-12),
            ZIndex = 50,
            TextColor3 = theme.TextColor,
            Font = Enum.Font.Gotham,
            TextSize = 10,
            BackgroundColor3 = theme.BackColor,
        })

        --//Main containers
        local TopBarContainer, ContentContainer = util.children(MasterContainer, {
            util.new("Frame", { --> TopBarContainer
                Size = UDim2.new(1, 0, 0, 30),
                BackgroundColor3 = theme.TopBar,
                Name = "TopBarContainer"
            }),
            util.new("Frame", { --> ContentContainer
                Size = UDim2.new(1, 0, 1, -30),
                Position = UDim2.new(0,0,0,30),
                BackgroundTransparency = 1,
                Name = "ContentContainer"
            })
        })

        --//TopBar
        local TopBarTitle = util.children(TopBarContainer, {
            util.new("TextLabel", { -->TopBarTitle
                Text = title,
                TextColor3 = theme.TextColor,
                TextSize = 14,
                Font = Enum.Font.GothamBold,
                Position = UDim2.new(0, 8, 0, 8),
                Name = "TopBarTitle"
            }),
        })
        -- TopBarTitle.Size = UDim2.new(0,TopBarTitle.TextBounds.X, 0, 0)
        --//TopBar 
        local TopBarVersion = util.new("TextLabel", { -->version
            Parent = TopBarContainer,
            Text = version,
            TextColor3 = theme.SubTextColor,
            TextXAlignment = Enum.TextXAlignment.Right,
            TextSize = 10,
            Font = Enum.Font.Gotham,
            Position = UDim2.new(1,-7,0,3),
            Name = "Version"
        })

        --//Content Containers
        local TabSelectContainer, TabContentContainer = util.children(ContentContainer, {
            util.new("Frame", { --> TabSelectContainer
                Size = UDim2.new(0, 150, 1, -14), --> X: 157
                Position = UDim2.new(0, 7, 0, 7),
                BackgroundColor3 = theme.UpperContainer,
                Name = "TabSelectContainer"
            }, {
                util.new("UIListLayout", { --> Layout for left-side tab selectors
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0,7),
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                }),
                util.new("Frame", { --So UIListLayout leaves gap at top
                    BackgroundTransparency = 1,
                    LayoutOrder = 0,
                    Size = UDim2.new(1,0,0,-2), --> padding 7, -2 = 5 which is uniform :+1:
                    Name = "gap"
                })
            }),
            util.new("Frame", { --> TabContentContainer
                Size = UDim2.new(1, -171, 1, -14),
                Position = UDim2.new(0, 164, 0, 7),
                BackgroundColor3 = theme.UpperContainer,
                Name = "TabContentContainer"
            })
        })

        --// Dragability
        local isDragging = false
        local draggingOffset --distance from topleft corner to mouse

        table.insert(connections, input.InputBegan:Connect(function(inp, gpe)
            if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and not gpe then
                local mouse = input:GetMouseLocation() - inset
                local topLeft = MasterContainer.AbsolutePosition
                local bottomRight = topLeft + Vector2.new(MasterContainer.AbsoluteSize.X, 30) -- of topbar -> for click area

                if mouse.X > topLeft.X and mouse.X < bottomRight.X then
                    if mouse.Y > topLeft.Y and mouse.Y < bottomRight.Y then
                        isDragging = true
                        draggingOffset = mouse - topLeft
                    end
                end
            end
        end))
        table.insert(connections, input.InputEnded:Connect(function(inp, gpe)
            if isDragging and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and not gpe  then
                isDragging = false
            end
        end))
        table.insert(connections, input.InputChanged:Connect(function(inp, gpe)
            if isDragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) and not gpe  then
                local guiPos = input:GetMouseLocation() - draggingOffset - inset
                MasterContainer.Position = UDim2.new(0, guiPos.X, 0, guiPos.Y)
            end
        end))

        --// External click "signal" -> Used for dropdowns to detect if someone clicks outside of the dropdown -> close dropdown
        local externalClickFunctions = {}
        local function registerExternalClickFunction(f) table.insert(externalClickFunctions, f) end
        MasterContainer.InputBegan:Connect(function(inp, gpe)
            if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and not gpe  then
                for _,f in pairs(externalClickFunctions) do f(inp) end
            end
        end)


        local self = setmetatable({
            _connections = connections,
            
            size = size,
            keybind = Enum.KeyCode.RightControl,
            visible = true,
            tabs = {},
            selectedTab = 1,

            MasterContainer = MasterContainer,
            TopBarContainer = TopBarContainer,
            ContentContainer = ContentContainer,
            TabSelectContainer = TabSelectContainer,
            TabContentContainer = TabContentContainer,
            TipBar = TipBar,

            TopBarTitle = TopBarTitle,
            TopBarVersion = TopBarVersion,

            registerExternalClickFunction = registerExternalClickFunction,
        }, library):_registerKeybind()

        self:_setupMobileToggle(ScreenGui)

        return self
    end

    function library:AddTab(title, desc)
        local newTab = tab.new(self, title, desc, #self.tabs+1)


        table.insert(self.tabs, newTab)
        if #self.tabs == 1 then newTab:select() end

        return unpack(newTab.panels)
    end

    function library:AddConfigTab(folder, fileExtension)
        if not isfolder(folder) then makefolder(folder) end

        local updateList
        local function loadConfig(config)
            for _,tabTable in pairs(self.tabs) do
                local tab = tabTable.title
                for panelNum,panelTable in pairs(tabTable.panels) do
                    for seperator, seperatorTable in pairs(panelTable.seperators) do
                        for element,setElement in pairs(seperatorTable) do
                            --got setElement
                            if config[tab] then
                                if config[tab][panelNum] then
                                    if config[tab][panelNum][seperator] then
                                        local setTo = config[tab][panelNum][seperator][element]
                                        if setTo ~= nil then
                                            setElement(setTo)
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        local PanelOne, PanelTwo = self:AddTab("Configs", "Load settings instantly") do
            local Section = PanelOne:AddSeperator("Save configs") do
                local configName = "Name"
                Section:AddTextInput({
                    title = "Config Name",
                    desc = "Enter the name to save your config under",
                    placeholder = configName,
                    callback = function(t)
                        configName = t
                    end
                })

                Section:AddButton({
                    title = "Save",
                    desc = "Button to save the config into: workspace/"..folder,
                    callback = function()
                        self.values.Configs = nil
                        writefile(folder.."/"..configName.."."..fileExtension, game:GetService("HttpService"):JSONEncode(self.values))
                        updateList()
                    end
                })
            end

            local Section = PanelTwo:AddSeperator("Load configs") do
                --//Refresh button
                PanelTwo:AddButton({
                    title = "Refresh",
                    desc = "Button to refresh the config list from: workspace/"..folder,
                    callback = function() updateList() end
                })

                --//Config UI element. Deliberately goes off screen
                local ConfigBox = util.new("Frame", {
                    Parent = PanelTwo.PanelContainer,
                    Size = UDim2.new(1, -14, 5, 0),
                    LayoutOrder = #PanelTwo.PanelContainer:GetChildren(),
                    BackgroundColor3 = theme.InteractableOutline,
                    ClipsDescendants = true,
                }, {
                    util.new("Frame", { --Placed after all elements at bottom, therefore big overlap
                        LayoutOrder = 10000,
                        Size = UDim2.new(1, -2, 1, -2),
                        Position = UDim2.new(0,1,0,1),
                        BackgroundColor3 = theme.InteractableBackground
                    }),
                    util.new("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0,0),
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    })
                })
                local ConfigTemplate = util.new("TextButton", {
                    LayoutOrder = 1,
                    Size = UDim2.new(1,0,0,20),
                    BackgroundColor3 = theme.InteractableOutline
                }, {
                    util.new("Frame", {
                        Size = UDim2.new(1, -2, 1, -2),
                        Position = UDim2.new(0, 1, 0, 1),
                        BackgroundColor3 = theme.InteractableBackground,
                    }),
                    util.new("TextLabel", {
                        Text = "Option Example",
                        TextColor3 = theme.SubTextColor,
                        TextSize = 12,
                        Font = Enum.Font.Gotham,
                        Size = UDim2.new(0,0,1,0),
                        Position = UDim2.new(0, 5, 0, 0),
                        TextYAlignment = Enum.TextYAlignment.Center,
                    })
                })

                local configElements = {}
                updateList = function()
                    for i,v in pairs(configElements) do v:Destroy() end

                    for _,file in pairs(listfiles(folder)) do
                        local file = string.split(file, "\\")[2]
                        local name, extension = unpack(string.split(file, "."))

                        if extension == fileExtension then
                            --//Got config
                            local config = ConfigTemplate:Clone()
                            table.insert(configElements, config)
                            config.Parent = ConfigBox
                            config:FindFirstChildOfClass("TextLabel").Text = name

                            --//Connections
                            config.MouseButton1Click:Connect(function()
                                loadConfig(game:GetService("HttpService"):JSONDecode(readfile(folder.."/"..file)))
                            end)
                            config.MouseEnter:Connect(function()
                                util.tween(config, { BackgroundColor3 = theme.Accent }, 0.1)
                            end)
                            config.MouseLeave:Connect(function()
                                util.tween(config, { BackgroundColor3 = theme.InteractableOutline }, 0.1)
                            end)
                        end
                    end
                end
                updateList()


                --//Connections
                ConfigBox.MouseEnter:Connect(function()
                    PanelOne:SetTip("Loading a config will instantly change every value in the script to that which is saved")
                end)
                ConfigBox.MouseLeave:Connect(function()
                    PanelOne:SetTip("")
                end)
            end
        end
    end

    function library:UpdateTitle(newtitle)
        self.TopBarTitle.Text = newtitle
    end
    function library:UpdateVersion(newversion)
        self.TopBarVersion.Text = newversion
    end

    function library:ToggleGUI(yesno)
        self.visible = (yesno == nil) and (not self.visible) or yesno
        if self.visible then self:_ShowGUI() else self:_HideGUI() end
        return self.visible
    end

    function library:_ShowGUI()
        self.MasterContainer:TweenSize(self.size, "Out", "Linear", 0.15, true)
    end
    function library:_HideGUI()
        self.MasterContainer:TweenSize(UDim2.new(0, self.size.X.Offset, 0, 0), "In", "Linear", 0.15, true)
    end

    function library:SetKeybind(new)
        self.keybind = new
        return self.keybind
    end

    function library:_registerKeybind()
        local debounce = false
        table.insert(self._connections, input.InputBegan:Connect(function(inp, gpe)
            if inp.UserInputType == Enum.UserInputType.Keyboard and not gpe then
                if inp.KeyCode == self.keybind and not debounce then
                    debounce = true
                    self:ToggleGUI()
                    wait(0.15)
                    debounce = false
                end
            end
        end))

        return self
    end

    --// Mobile support: adds a small, draggable floating toggle button on touch devices,
    --// since there's no physical keyboard to press the keybind on mobile.
    function library:_setupMobileToggle(parentScreenGui)
        local isTouchDevice = input.TouchEnabled and not input.KeyboardEnabled

        if not (input.TouchEnabled) then
            -- Only add the floating button on devices that actually have touch input.
            -- (Covers both touch-only devices and hybrid/touch+mouse devices like Surface tablets.)
            return
        end

        local ToggleButton, ToggleIcon = util.new("TextButton", {
            Parent = parentScreenGui,
            Size = UDim2.new(0, 46, 0, 46),
            Position = UDim2.new(0, 10, 0.5, -23),
            BackgroundColor3 = theme.TopBar,
            BackgroundTransparency = 0.05,
            ZIndex = 100,
            Name = "MobileToggleButton",
        }, {
            util.new("UICorner", { CornerRadius = UDim.new(1, 0) }),
            util.new("UIStroke", { Color = theme.Accent, Thickness = 1.5 }),
            util.new("TextLabel", {
                Text = "≡",
                TextColor3 = theme.TextColor,
                TextSize = 22,
                Font = Enum.Font.GothamBold,
                TextXAlignment = Enum.TextXAlignment.Center,
                TextYAlignment = Enum.TextYAlignment.Center,
                Size = UDim2.new(1, 0, 1, 0),
                Position = UDim2.new(0, 0, 0, 0),
                BackgroundTransparency = 1,
                ZIndex = 101,
                Name = "Icon",
            }),
        })

        --// Dragging the toggle button itself (so it can be repositioned out of the way)
        local isDraggingButton = false
        local dragOffset
        local didDrag = false -- distinguishes a drag from a tap

        table.insert(self._connections, ToggleButton.InputBegan:Connect(function(inp, gpe)
            if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
                isDraggingButton = true
                didDrag = false
                local pos = input:GetMouseLocation() - inset
                dragOffset = pos - ToggleButton.AbsolutePosition
            end
        end))
        table.insert(self._connections, input.InputChanged:Connect(function(inp, gpe)
            if isDraggingButton and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement) then
                local pos = input:GetMouseLocation() - inset - dragOffset
                ToggleButton.Position = UDim2.new(0, pos.X, 0, pos.Y)
                didDrag = true
            end
        end))
        table.insert(self._connections, input.InputEnded:Connect(function(inp, gpe)
            if isDraggingButton and (inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1) then
                isDraggingButton = false
                if not didDrag then
                    -- It was a tap, not a drag: toggle the GUI open/closed.
                    self:ToggleGUI()
                end
            end
        end))

        self.MobileToggleButton = ToggleButton
    end
end

--//Tab
do
    function tab.new(library, title, desc, id)
        --//Tab Selector
        local TabSelector, TabSelectorColour = util.new("TextButton", { --> TabSelector
            Parent = library.TabSelectContainer,
            Size = UDim2.new(1, -10, 0, 45), --> note: horizontal padding overriden by UIListLayour HorizontalAlignment property
            Position = UDim2.new(0, 5, 0, 5),
            BackgroundColor3 = theme.InnerContainer,
            LayoutOrder = id,
            Name = "TabSelector"
        }, {
            util.new("Frame", {
                Size = UDim2.new(0, 4, 1, 0),
                BackgroundColor3 = theme.NotSelectedTab,
            }),
            util.new("TextLabel", { --Title
                Text = title,
                TextColor3 = theme.TextColor,
                TextSize = 14,
                Font = Enum.Font.GothamMedium,
                Position = UDim2.new(0, 12, 0, 8),
                Name = "TopBarTitleText"
            }),
            util.new("TextLabel",  {
                Text = desc,
                TextColor3 = theme.SubTextColor,
                TextSize = 11,
                Font = Enum.Font.Gotham,
                Position = UDim2.new(0, 12, 0, 26),
                Name = "TopBarTitleDesc"
            })
            
        })

        
        local panels = {}
        local self = setmetatable({
            library = library,
            title = title,

            selected = false,
            panels = panels,

            TabSelector = TabSelector,
            TabSelectorColour = TabSelectorColour,

        }, tab)

        --//Panels
        panels[1] = panel.new(self, {
            Parent = library.TabContentContainer, --Padding of 5 all way around parent container. Padding of 4 between 2 pannels
            Size = UDim2.new(0.5, -9, 1, -10),
            Position = UDim2.new(0, 5, 0, 5),
            BackgroundColor3 = theme.InnerContainer,
            ScrollBarThickness = 0,
            Visible = false,
            Name = "TabPanel1"
        }, 1)
        panels[2] = panel.new(self, {
            Parent = library.TabContentContainer,
            Size = UDim2.new(0.5, -9, 1, -10),
            Position = UDim2.new(0.5, 4, 0, 5),
            BackgroundColor3 = theme.InnerContainer,
            ScrollBarThickness = 0,
            Visible = false,
            Name = "TabPanel2"
        }, 2)

        return self:_connections()
    end

    function tab:_connections()
        self.TabSelector.MouseButton1Down:Connect(function()
            self.selected = not self.selected
            if self.selected then
                self:select()
            else
                self:deselect()
            end
        end)
        return self
    end
    function tab:_deselectOthers()
        for _,tab in pairs(self.library.tabs) do
            if tab ~= self then
                tab:deselect()
            end
        end
    end
    function tab:select()
        self.selected = true
        self:_deselectOthers()
        util.tween(self.TabSelectorColour, { BackgroundColor3 = theme.Accent }, 0.15)
        for i,v in pairs(self.panels) do v.PanelContainer.Visible = self.selected end
    end
    function tab:deselect()
        self.selected = false
        util.tween(self.TabSelectorColour, { BackgroundColor3 = theme.NotSelectedTab }, 0.15)
        for i,v in pairs(self.panels) do v.PanelContainer.Visible = self.selected end
    end

end

--//Interactable -> boilerplate, nothing substantial -> probably could just be a table
do
    function interactable.new()
        return setmetatable({}, interactable) 
    end
end

return library
