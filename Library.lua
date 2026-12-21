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

        local isDraggingButton = false
        local dragOffset
        local didDrag = false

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
            Size = UDim2.new(1, -10, 0, 45),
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
            Parent = library.TabContentContainer,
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

--//Panel
--// NOTE: This entire class was missing from the source file (that's what caused
--// "attempt to call a nil value" at panel.new / AddTab). Implemented here to match
--// the API used by typical showcase scripts: AddSeperator, AddToggle, AddSlider,
--// AddSelection, AddDropdown, AddButton, AddTextInput, SetTip.
do
    function panel.new(tabRef, options, id)
        local PanelContainer = util.new("ScrollingFrame", options, {
            util.new("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 7),
            }),
            util.new("UIPadding", {
                PaddingTop = UDim.new(0, 7),
                PaddingLeft = UDim.new(0, 7),
                PaddingRight = UDim.new(0, 7),
                PaddingBottom = UDim.new(0, 7),
            }),
        })

        local self = setmetatable({
            tab = tabRef,
            id = id,
            PanelContainer = PanelContainer,
            seperators = {}, --> seperatorTitle -> { elementTitle -> setterFunction }  (used by AddConfigTab)
            _seperatorOrder = 0,
        }, panel)

        return self
    end

    function panel:SetTip(text)
        local lib = self.tab.library
        lib.TipBar.Text = text and ("  "..text) or ""
        lib.TipBar.Size = UDim2.new(0, lib.TipBar.TextBounds and lib.TipBar.TextBounds.X or 0, 0, 12)
    end

    --// Internal: register a value-setter for config save/load, keyed under a seperator
    function panel:_registerConfigValue(seperatorTitle, elementTitle, setterFn)
        self.seperators[seperatorTitle] = self.seperators[seperatorTitle] or {}
        self.seperators[seperatorTitle][elementTitle] = setterFn
    end

    --// Internal: track a value for self.library.values so AddConfigTab can serialize it
    function panel:_registerValue(path, getterFn)
        local lib = self.tab.library
        lib.values[path] = getterFn
    end

    function panel:AddSeperator(title)
        self._seperatorOrder = self._seperatorOrder + 1
        local order = self._seperatorOrder

        local Seperator, Line, Label = util.new("Frame", {
            Parent = self.PanelContainer,
            Size = UDim2.new(1, 0, 0, 20),
            LayoutOrder = order,
            BackgroundTransparency = 1,
        }, {
            util.new("Frame", {
                Size = UDim2.new(1, 0, 0, 1),
                Position = UDim2.new(0, 0, 1, -1),
                BackgroundColor3 = theme.InteractableOutline,
            }),
            util.new("TextLabel", {
                Text = title,
                TextColor3 = theme.SubTextColor,
                TextSize = 12,
                Font = Enum.Font.GothamBold,
                Size = UDim2.new(1, 0, 0, 16),
                BackgroundTransparency = 1,
            }),
        })

        local sectionOrder = order

        local section = {
            panel = self,
            title = title,
            PanelContainer = self.PanelContainer,
        }

        self.seperators[title] = self.seperators[title] or {}

        local function nextOrder()
            sectionOrder = sectionOrder + 0.001
            return sectionOrder
        end

        function section:AddButton(opts)
            opts = opts or {}
            local Button, Label = util.new("TextButton", {
                Parent = self.PanelContainer,
                Size = UDim2.new(1, 0, 0, 28),
                LayoutOrder = nextOrder(),
                BackgroundColor3 = theme.InteractableOutline,
            }, {
                util.new("Frame", {
                    Size = UDim2.new(1, -2, 1, -2),
                    Position = UDim2.new(0, 1, 0, 1),
                    BackgroundColor3 = theme.InteractableBackground,
                }),
                util.new("TextLabel", {
                    Text = opts.title or "Button",
                    TextColor3 = theme.TextColor,
                    TextSize = 13,
                    Font = Enum.Font.GothamMedium,
                    Size = UDim2.new(1, -10, 1, 0),
                    Position = UDim2.new(0, 5, 0, 0),
                    TextXAlignment = Enum.TextXAlignment.Center,
                    TextYAlignment = Enum.TextYAlignment.Center,
                    BackgroundTransparency = 1,
                }),
            })

            Button.MouseButton1Click:Connect(function()
                if opts.callback then opts.callback() end
            end)
            Button.MouseEnter:Connect(function()
                if opts.desc then self.panel:SetTip(opts.desc) end
                util.tween(Button, { BackgroundColor3 = theme.Accent }, 0.1)
            end)
            Button.MouseLeave:Connect(function()
                if opts.desc then self.panel:SetTip("") end
                util.tween(Button, { BackgroundColor3 = theme.InteractableOutline }, 0.1)
            end)

            return Button
        end

        function section:AddToggle(opts)
            opts = opts or {}
            local state = opts.checked or false

            local Toggle, Indicator, Label = util.new("TextButton", {
                Parent = self.PanelContainer,
                Size = UDim2.new(1, 0, 0, 26),
                LayoutOrder = nextOrder(),
                BackgroundTransparency = 1,
            }, {
                util.new("Frame", {
                    Size = UDim2.new(0, 16, 0, 16),
                    Position = UDim2.new(0, 2, 0.5, -8),
                    BackgroundColor3 = state and theme.Accent or theme.InteractableOutline,
                }, {
                    util.new("Frame", {
                        Size = UDim2.new(1, -2, 1, -2),
                        Position = UDim2.new(0, 1, 0, 1),
                        BackgroundColor3 = state and theme.Accent or theme.InteractableBackground,
                        Name = "Fill"
                    })
                }),
                util.new("TextLabel", {
                    Text = opts.title or "Toggle",
                    TextColor3 = theme.TextColor,
                    TextSize = 13,
                    Font = Enum.Font.Gotham,
                    Size = UDim2.new(1, -30, 1, 0),
                    Position = UDim2.new(0, 24, 0, 0),
                    BackgroundTransparency = 1,
                }),
            })

            local colorAPI
            if opts.colorpicker then
                local colorValue = opts.colorpicker.default or Color3.new(1,1,1)
                local Swatch = util.new("TextButton", {
                    Parent = Toggle,
                    Size = UDim2.new(0, 16, 0, 16),
                    Position = UDim2.new(1, -20, 0.5, -8),
                    BackgroundColor3 = colorValue,
                })
                colorAPI = {
                    setColor = function(c)
                        colorValue = c
                        Swatch.BackgroundColor3 = c
                        if opts.colorpicker.callback then opts.colorpicker.callback(c) end
                    end,
                    getColor = function() return colorValue end,
                }
                Swatch.MouseButton1Click:Connect(function()
                    -- Minimal inline cycle-through as a placeholder color picker UI.
                    local r,g,b = math.random(), math.random(), math.random()
                    colorAPI.setColor(Color3.new(r,g,b))
                end)
            end

            local toggleAPI = {
                getValue = function() return state end,
                setValue = function(v)
                    state = v
                    Indicator.BackgroundColor3 = state and theme.Accent or theme.InteractableOutline
                    Indicator.Fill.BackgroundColor3 = state and theme.Accent or theme.InteractableBackground
                end,
            }

            Toggle.MouseButton1Click:Connect(function()
                toggleAPI.setValue(not state)
                if opts.callback then opts.callback(state) end
            end)
            Toggle.MouseEnter:Connect(function()
                if opts.desc then self.panel:SetTip(opts.desc) end
            end)
            Toggle.MouseLeave:Connect(function()
                if opts.desc then self.panel:SetTip("") end
            end)

            self.panel:_registerConfigValue(self.title, opts.title or "Toggle", toggleAPI.setValue)

            if colorAPI then
                return toggleAPI, colorAPI
            end
            return toggleAPI
        end

        function section:AddSlider(opts)
            opts = opts or {}
            local values = opts.values or {}
            local min, max = values.min or 0, values.max or 100
            local current = values.default or min

            local Slider, Fill, Label, ValueLabel = util.new("Frame", {
                Parent = self.PanelContainer,
                Size = UDim2.new(1, 0, 0, 34),
                LayoutOrder = nextOrder(),
                BackgroundTransparency = 1,
            }, {
                util.new("Frame", {
                    Size = UDim2.new(1, 0, 0, 6),
                    Position = UDim2.new(0, 0, 1, -6),
                    BackgroundColor3 = theme.InteractableOutline,
                }, {
                    util.new("Frame", {
                        Size = UDim2.new((current-min)/(max-min), 0, 1, 0),
                        BackgroundColor3 = theme.Accent,
                        Name = "Fill"
                    })
                }),
                util.new("TextLabel", {
                    Text = opts.title or "Slider",
                    TextColor3 = theme.TextColor,
                    TextSize = 13,
                    Font = Enum.Font.Gotham,
                    Size = UDim2.new(1, 0, 0, 16),
                    BackgroundTransparency = 1,
                }),
                util.new("TextLabel", {
                    Text = tostring(current),
                    TextColor3 = theme.SubTextColor,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    TextSize = 12,
                    Font = Enum.Font.Gotham,
                    Size = UDim2.new(1, 0, 0, 16),
                    BackgroundTransparency = 1,
                    Name = "ValueLabel"
                }),
            })
            local track = Slider:FindFirstChild("Frame", false) -- outline track

            local sliderAPI
            local function setFromPercent(pct)
                pct = math.clamp(pct, 0, 1)
                current = min + (max - min) * pct
                if opts.values and opts.values.default and math.floor(current) == current then
                    current = math.floor(current + 0.5)
                end
                for _,child in pairs(Slider:GetChildren()) do
                    if child.Name == "Fill" or (child:IsA("Frame") and child:FindFirstChild("Fill")) then
                        local fillBar = child:FindFirstChild("Fill")
                        if fillBar then fillBar.Size = UDim2.new(pct, 0, 1, 0) end
                    end
                end
                Slider.ValueLabel.Text = tostring(math.floor(current + 0.5))
            end

            sliderAPI = {
                getValue = function() return current end,
                setValue = function(v)
                    v = math.clamp(v, min, max)
                    setFromPercent((v - min) / (max - min))
                end,
                setPercent = function(pct) setFromPercent(pct) end,
            }

            local dragging = false
            Slider.InputBegan:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                end
            end)
            input.InputEnded:Connect(function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    if dragging then
                        dragging = false
                        if opts.callback then opts.callback(sliderAPI.getValue()) end
                    end
                end
            end)
            input.InputChanged:Connect(function(inp)
                if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                    local mousePos = input:GetMouseLocation() - inset
                    local relative = (mousePos.X - Slider.AbsolutePosition.X) / Slider.AbsoluteSize.X
                    sliderAPI.setPercent(relative)
                end
            end)

            self.panel:_registerConfigValue(self.title, opts.title or "Slider", sliderAPI.setValue)

            return sliderAPI
        end

        function section:AddSelection(opts)
            opts = opts or {}
            local options = opts.options or {}
            local selected = {} -- set of indices

            local DropdownBtn, Label, Arrow = util.new("TextButton", {
                Parent = self.PanelContainer,
                Size = UDim2.new(1, 0, 0, 26),
                LayoutOrder = nextOrder(),
                BackgroundColor3 = theme.InteractableOutline,
            }, {
                util.new("Frame", {
                    Size = UDim2.new(1, -2, 1, -2),
                    Position = UDim2.new(0, 1, 0, 1),
                    BackgroundColor3 = theme.InteractableBackground,
                }),
                util.new("TextLabel", {
                    Text = opts.title or "Selection",
                    TextColor3 = theme.TextColor,
                    TextSize = 13,
                    Font = Enum.Font.Gotham,
                    Size = UDim2.new(1, -20, 1, 0),
                    Position = UDim2.new(0, 5, 0, 0),
                    BackgroundTransparency = 1,
                }),
                util.new("TextLabel", {
                    Text = "▾",
                    TextColor3 = theme.SubTextColor,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    Size = UDim2.new(1, -5, 1, 0),
                    BackgroundTransparency = 1,
                    Name = "Arrow"
                }),
            })

            local ListFrame = util.new("Frame", {
                Parent = DropdownBtn,
                Size = UDim2.new(1, 0, 0, 0),
                Position = UDim2.new(0, 0, 1, 2),
                BackgroundColor3 = theme.InteractableOutline,
                ClipsDescendants = true,
                Visible = false,
                ZIndex = 20,
            }, {
                util.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
            })

            local optionButtons = {}

            local selectionAPI
            local expanded = false

            local function rebuild()
                for _,b in pairs(optionButtons) do b:Destroy() end
                optionButtons = {}
                for i,opt in ipairs(options) do
                    local OptBtn = util.new("TextButton", {
                        Parent = ListFrame,
                        Size = UDim2.new(1, 0, 0, 20),
                        LayoutOrder = i,
                        BackgroundColor3 = selected[i] and theme.Accent or theme.InteractableBackground,
                    }, {
                        util.new("TextLabel", {
                            Text = tostring(opt),
                            TextColor3 = theme.TextColor,
                            TextSize = 12,
                            Font = Enum.Font.Gotham,
                            Size = UDim2.new(1, -10, 1, 0),
                            Position = UDim2.new(0, 5, 0, 0),
                            BackgroundTransparency = 1,
                        }),
                    })
                    OptBtn.MouseButton1Click:Connect(function()
                        selected[i] = not selected[i] or nil
                        OptBtn.BackgroundColor3 = selected[i] and theme.Accent or theme.InteractableBackground
                        if opts.callback then
                            local out = {}
                            for idx in pairs(selected) do table.insert(out, idx) end
                            table.sort(out)
                            opts.callback(out)
                        end
                    end)
                    table.insert(optionButtons, OptBtn)
                end
                ListFrame.Size = UDim2.new(1, 0, 0, 20 * #options)
            end
            rebuild()

            local function setExpanded(v)
                expanded = v
                ListFrame.Visible = expanded
            end

            selectionAPI = {
                getSelected = function()
                    local out = {}
                    for idx in pairs(selected) do table.insert(out, idx) end
                    table.sort(out)
                    return out
                end,
                setSelected = function(indices)
                    selected = {}
                    for _,idx in pairs(indices) do selected[idx] = true end
                    rebuild()
                end,
                setOptions = function(newOptions)
                    options = newOptions
                    selected = {}
                    rebuild()
                end,
                setDropdownExpanded = function(v) setExpanded(v) end,
            }

            DropdownBtn.MouseButton1Click:Connect(function()
                setExpanded(not expanded)
            end)

            self.panel.tab.library.registerExternalClickFunction(function(inp)
                -- Collapse when clicking elsewhere
                local mousePos = input:GetMouseLocation() - inset
                local topLeft = DropdownBtn.AbsolutePosition
                local size = DropdownBtn.AbsoluteSize
                local withinButton = mousePos.X >= topLeft.X and mousePos.X <= topLeft.X + size.X
                    and mousePos.Y >= topLeft.Y and mousePos.Y <= topLeft.Y + size.Y + ListFrame.AbsoluteSize.Y
                if expanded and not withinButton then
                    setExpanded(false)
                end
            end)

            self.panel:_registerConfigValue(self.title, opts.title or "Selection", selectionAPI.setSelected)

            return selectionAPI
        end

        function section:AddDropdown(opts)
            opts = opts or {}
            local options = opts.options or {}
            local selectedIndex = nil

            local DropdownBtn, Label, Arrow = util.new("TextButton", {
                Parent = self.PanelContainer,
                Size = UDim2.new(1, 0, 0, 26),
                LayoutOrder = nextOrder(),
                BackgroundColor3 = theme.InteractableOutline,
            }, {
                util.new("Frame", {
                    Size = UDim2.new(1, -2, 1, -2),
                    Position = UDim2.new(0, 1, 0, 1),
                    BackgroundColor3 = theme.InteractableBackground,
                }),
                util.new("TextLabel", {
                    Text = opts.title or "Dropdown",
                    TextColor3 = theme.TextColor,
                    TextSize = 13,
                    Font = Enum.Font.Gotham,
                    Size = UDim2.new(1, -20, 1, 0),
                    Position = UDim2.new(0, 5, 0, 0),
                    BackgroundTransparency = 1,
                    Name = "Label"
                }),
                util.new("TextLabel", {
                    Text = "▾",
                    TextColor3 = theme.SubTextColor,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    Size = UDim2.new(1, -5, 1, 0),
                    BackgroundTransparency = 1,
                    Name = "Arrow"
                }),
            })

            local ListFrame = util.new("Frame", {
                Parent = DropdownBtn,
                Size = UDim2.new(1, 0, 0, 0),
                Position = UDim2.new(0, 0, 1, 2),
                BackgroundColor3 = theme.InteractableOutline,
                ClipsDescendants = true,
                Visible = false,
                ZIndex = 20,
            }, {
                util.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
            })

            local optionButtons = {}
            local expanded = false
            local dropdownAPI

            local function setSelectedIndex(i, fromUser)
                selectedIndex = i
                DropdownBtn.Label.Text = (opts.title or "Dropdown") .. ": " .. tostring(options[i])
                for idx,b in pairs(optionButtons) do
                    b.BackgroundColor3 = (idx == i) and theme.Accent or theme.InteractableBackground
                end
                if fromUser and opts.callback then
                    opts.callback(i, options[i])
                end
            end

            local function rebuild()
                for _,b in pairs(optionButtons) do b:Destroy() end
                optionButtons = {}
                for i,opt in ipairs(options) do
                    local OptBtn = util.new("TextButton", {
                        Parent = ListFrame,
                        Size = UDim2.new(1, 0, 0, 20),
                        LayoutOrder = i,
                        BackgroundColor3 = (selectedIndex == i) and theme.Accent or theme.InteractableBackground,
                    }, {
                        util.new("TextLabel", {
                            Text = tostring(opt),
                            TextColor3 = theme.TextColor,
                            TextSize = 12,
                            Font = Enum.Font.Gotham,
                            Size = UDim2.new(1, -10, 1, 0),
                            Position = UDim2.new(0, 5, 0, 0),
                            BackgroundTransparency = 1,
                        }),
                    })
                    OptBtn.MouseButton1Click:Connect(function()
                        setSelectedIndex(i, true)
                        expanded = false
                        ListFrame.Visible = false
                    end)
                    optionButtons[i] = OptBtn
                end
                ListFrame.Size = UDim2.new(1, 0, 0, 20 * #options)
            end
            rebuild()

            dropdownAPI = {
                getSelected = function() return selectedIndex end,
                setSelected = function(i) setSelectedIndex(i, false) end,
                setOptions = function(newOptions)
                    options = newOptions
                    selectedIndex = nil
                    rebuild()
                end,
                setDropdownExpanded = function(v)
                    expanded = v
                    ListFrame.Visible = expanded
                end,
            }

            DropdownBtn.MouseButton1Click:Connect(function()
                expanded = not expanded
                ListFrame.Visible = expanded
            end)

            self.panel.tab.library.registerExternalClickFunction(function(inp)
                local mousePos = input:GetMouseLocation() - inset
                local topLeft = DropdownBtn.AbsolutePosition
                local size = DropdownBtn.AbsoluteSize
                local withinButton = mousePos.X >= topLeft.X and mousePos.X <= topLeft.X + size.X
                    and mousePos.Y >= topLeft.Y and mousePos.Y <= topLeft.Y + size.Y + ListFrame.AbsoluteSize.Y
                if expanded and not withinButton then
                    expanded = false
                    ListFrame.Visible = false
                end
            end)

            self.panel:_registerConfigValue(self.title, opts.title or "Dropdown", dropdownAPI.setSelected)

            return dropdownAPI
        end

        function section:AddTextInput(opts)
            opts = opts or {}
            local Box, TextBox = util.new("Frame", {
                Parent = self.PanelContainer,
                Size = UDim2.new(1, 0, 0, 26),
                LayoutOrder = nextOrder(),
                BackgroundColor3 = theme.InteractableOutline,
            }, {
                util.new("TextBox", {
                    Size = UDim2.new(1, -2, 1, -2),
                    Position = UDim2.new(0, 1, 0, 1),
                    BackgroundColor3 = theme.InteractableBackground,
                    Text = "",
                    PlaceholderText = opts.placeholder or "",
                    TextColor3 = theme.TextColor,
                    PlaceholderColor3 = theme.SubTextColor,
                    TextSize = 13,
                    Font = Enum.Font.Gotham,
                    ClearTextOnFocus = false,
                    Name = "Input"
                }),
            })

            Box.Input.FocusLost:Connect(function(enterPressed)
                if opts.callback then opts.callback(Box.Input.Text) end
            end)
            Box.Input.MouseEnter:Connect(function()
                if opts.desc then self.panel:SetTip(opts.desc) end
            end)
            Box.Input.MouseLeave:Connect(function()
                if opts.desc then self.panel:SetTip("") end
            end)

            self.panel:_registerConfigValue(self.title, opts.title or "TextInput", function(v)
                Box.Input.Text = v
                if opts.callback then opts.callback(v) end
            end)

            return Box.Input
        end

        return section
    end
end

--//Interactable -> boilerplate, nothing substantial -> probably could just be a table
do
    function interactable.new()
        return setmetatable({}, interactable)
    end
end

return library
