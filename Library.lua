local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local player = assert(Players.LocalPlayer, "Trident requires a client")
local rgb, px, u = Color3.fromRGB, UDim2.fromOffset, UDim2.new
local white, muted, line = rgb(228,238,239), rgb(149,165,171), rgb(32,42,47)
local surface, field = rgb(18,19,24), rgb(24,42,45)
local bold = Enum.Font.GothamBold

local function make(kind, parent, props)
    local object = Instance.new(kind)
    for key, value in pairs(props) do object[key] = value end
    object.Parent = parent
    return object
end
local function box(parent, name, pos, size, color, radius, kind)
    local b = make(kind or "Frame", parent, {
        Name=name, Position=pos, Size=size, BorderSizePixel=0,
        BackgroundColor3=color or surface, BackgroundTransparency=color and 0 or 1,
    })
    if radius then make("UICorner", b, {CornerRadius=UDim.new(0,radius)}) end
    return b
end
local function label(parent, title, pos, size, fontSize, color, font, centered)
    return make("TextLabel", parent, {
        BackgroundTransparency=1, Position=pos, Size=size, Text=title,
        Font=font or Enum.Font.Gotham, TextSize=fontSize or 13,
        TextColor3=color or white, TextTruncate=Enum.TextTruncate.AtEnd,
        TextXAlignment=centered and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
    })
end
local function button(parent, name, pos, size, color)
    local b = box(parent,name,pos,size,color,6,"TextButton")
    b.Text = ""
    b.AutoButtonColor = false
    return b
end
local function gradient(obj,a,b,angle)
    make("UIGradient",obj,{Color=ColorSequence.new(a,b),Rotation=angle or 0})
end
local function animate(obj, props, duration)
    Tween:Create(obj,TweenInfo.new(duration or .18,Enum.EasingStyle.Cubic,Enum.EasingDirection.Out),props):Play()
end
local function feedback(b,base)
    local over = false
    local function rest()
        animate(b,{BackgroundColor3=over and base:Lerp(white,.07) or base},.16)
    end
    b.MouseEnter:Connect(function() over=true rest() end)
    b.MouseLeave:Connect(function() over=false rest() end)
    b.MouseButton1Down:Connect(function() animate(b,{BackgroundColor3=base:Lerp(white,.14)},.08) end)
    b.MouseButton1Up:Connect(rest)
    return function(nextBase) base=nextBase rest() end
end
local function scroll(parent,name)
    local s = box(parent,name,px(0,0),px(0,0),nil,nil,"ScrollingFrame")
    s.CanvasSize = px(0,0)
    s.ScrollBarThickness = 3
    s.ScrollBarImageColor3 = muted
    s.ScrollingDirection = Enum.ScrollingDirection.Y
    return s
end
local function fire(fn,...)
    if fn then task.spawn(fn,...) end
end

local Trident = {}
local catalog = {}
local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local codes = {}
for i=1,64 do codes[alphabet:byte(i)]=i-1 end
local function lookup(name)
    if type(name)~="string" then return nil end
    local key = name:gsub("^https://lucide%.dev/icons/",""):gsub("/$","")
    key = key:gsub("(%l)(%u)","%1-%2"):lower():gsub("[ _]","-"):gsub("^lucide[:%-]","")
    return catalog[key]
end
function Trident.HasIcon(name) return lookup(name)~=nil end
local function decode(mask)
    local pixels = table.create(400)
    local bits,count,n = 0,0,0
    for i=1,#mask do
        bits = bits*64+codes[mask:byte(i)]
        count += 6
        if count>=8 then
            count -= 8
            local byte = bit32.rshift(bits,count)
            bits = bits%2^count
            for j=0,3 do
                n += 1
                pixels[n] = bit32.extract(byte,j*2,2)
            end
        end
    end
    return pixels
end
function Trident.Icon(parent,name,position,color)
    local mask = lookup(name)
    assert(mask,"Unknown Lucide icon: "..tostring(name))
    color = color or white
    local pixels = decode(mask)
    local icon = box(parent,"Lucide",position or px(0,0),px(20,20),nil,nil,"ImageLabel")
    icon.ImageColor3 = color
    local image
    local ok = pcall(function()
        local size = Vector2.new(20,20)
        image = game:GetService("AssetService"):CreateEditableImage({Size=size})
        assert(image)
        local bytes = buffer.create(1600)
        for i,a in ipairs(pixels) do
            buffer.writeu32(bytes,(i-1)*4,16777215+a*85*16777216)
        end
        image:WritePixelsBuffer(Vector2.zero,size,bytes)
        icon.ImageContent = Content.fromObject(image)
    end)
    if ok then
        icon.Destroying:Connect(function() image:Destroy() end)
    else
        if image then image:Destroy() end
        local runs = {}
        for y=0,19 do
            local x=0
            while x<20 do
                local start=x
                local a=pixels[y*20+x+1]
                repeat x+=1 until x==20 or pixels[y*20+x+1]~=a
                if a>0 then
                    local run=box(icon,"Ink",px(start,y),px(x-start,1),color)
                    
                run.BackgroundTransparency=1-a/3
                    table.insert(runs,run)
                end
            end
        end
        icon:GetPropertyChangedSignal("ImageColor3"):Connect(function()
            for _,run in ipairs(runs) do run.BackgroundColor3=icon.ImageColor3 end
        end)
    end
    return icon,function(nextColor) animate(icon,{ImageColor3=nextColor}) end
end
function Trident.new(options)
    options = options or {}
    local accent = options.Accent or rgb(24,224,199)
    local tint = surface:Lerp(accent,.24)
    local palette={Teal=rgb(24,224,199),Purple=rgb(187,126,255),Blue=rgb(78,168,255),Green=rgb(75,222,124)}
    local updates={}
    local function watch(fn) table.insert(updates,fn) end
    local function colorize(obj,key,shade)
        watch(function() animate(obj,{[key]=shade and tint or accent}) end)
        return obj
    end
    local gui = make("ScreenGui",player:WaitForChild("PlayerGui"),{
        Name=options.Name or "Trident", ResetOnSpawn=false, DisplayOrder=options.DisplayOrder or 10,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
    })
    local win = {Gui=gui, Controls={}, Key=options.Key or Enum.KeyCode.LeftAlt}
    local tabs, connections = {}, {}
    local mobile = options.Mobile
    if mobile == nil then
        mobile = Input.TouchEnabled and not Input.KeyboardEnabled and not Input.MouseEnabled
    end
    win.Mobile = mobile
    local targetX, targetY
    function win:SetTheme(name)
        accent=assert(palette[name],"Unknown theme")
        tint=surface:Lerp(accent,.24)
        self.Theme=name
        for _,update in ipairs(updates) do update() end
    end
    win.Theme="Teal"
    local selected, moving, slide, listening, expanded
    local function connect(signal,fn)
        table.insert(connections,signal:Connect(fn))
    end
    gui.Destroying:Connect(function()
        for _,c in ipairs(connections) do c:Disconnect() end
        table.clear(connections)
    end)
    function win:Destroy() gui:Destroy() end

    local root = box(gui,"Window",px(0,0),px(870,648),surface,8)
    root.Active = true
    root.ClipsDescendants = true
    make("UIStroke",root,{Color=rgb(30,72,77),Thickness=1.5})
    local base, paper = rgb(16,18,22),rgb(255,255,255)
    local function backdrop(parent,sidebar)
        local panel = box(parent,"Backdrop",px(0,0),u(1,0,1,0),base)
        local count = 54
        local function glow(x,y)
            return math.exp(-3.6*(x*x+y*y))
        end
        for i=0,count-1 do
            local y = (i+.5)/count
            local function shading()
            local keys = {}
            for j=0,12 do
                local x = j/12
                local light = sidebar and glow(x+.03,y-.12)
                    or glow(x-.13,y-.10)+glow(x-.86,y-.89)
                keys[j+1] = ColorSequenceKeypoint.new(x,base:Lerp(accent,.088*light))
            end
            return ColorSequence.new(keys)
            end
            local strip = box(panel,"Shade",u(0,0,i/count,0),u(1,0,1/count,1),paper)
            local shade=make("UIGradient",strip,{Color=shading()})
            watch(function() shade.Color=shading() end)
        end
    end
    local main = box(root,"Background",px(0,0),u(1,0,1,0))
    main.ClipsDescendants = true
    backdrop(main,false)
    local grid = box(main,"Grid",px(0,0),u(1,0,1,0))
    local fade = NumberSequence.new({
        NumberSequenceKeypoint.new(0,.64),
        NumberSequenceKeypoint.new(.24,0),
        NumberSequenceKeypoint.new(.55,.60),
        NumberSequenceKeypoint.new(.90,1),
        NumberSequenceKeypoint.new(1,1)
    })
    for i=1,19 do
        local offset = math.floor(i*32.25+.5)
        local vertical = box(grid,"Vertical",px(offset,0),u(0,1,1,0),paper)
        vertical.BackgroundTransparency = .955
        make("UIGradient",vertical,{Rotation=90,Transparency=fade})
        local horizontal = box(grid,"Horizontal",px(0,offset),u(1,0,0,1),paper)
        local y = i/20
        local strength = y<.24 and .36+y*2.67 or math.max(0,(.9-y)/.66)^1.45
        horizontal.BackgroundTransparency = 1-.045*math.min(1,strength)
    end
    local side = box(root,"Sidebar",px(0,0),u(0,225,1,0),base)
    backdrop(side,true)
    box(side,"Divider",u(1,-1,0,0),u(0,1,1,0),line)
    box(side,"Rule",px(0,83),u(1,0,0,1),line)
    local logo=box(side,"TridentLogo",u(.5,0,0,41),px(192,56))
    logo.AnchorPoint=Vector2.new(.5,.5)
    local artwork=[=[
................................................................................................................................................................................................
...................................................................................................................1............................................................................
...................................................................................................................G............................................................................
..................................................................................................................24............................................................................
..................................................................................................................G4............................................................................
.................................................................................................................2441...........................................................................
.............................................................................................................12G34444G22........................................................................
.............................................................................................................23G444444G21.......................................................................
.....................................................5...................587..................................222G431...........................................................................
............788888888888888888888888888888888888888886..................68886..............................2G4442242............................................................................
...........788888888888888888888888888888888888888875.................57888885..........................12444444.24.............................................................................
..........68888888888888888888888888888888888888886..................688888887.......................12G4444444G.1G..............................................................1111111111.....
.........6888888888888888888888888888888888888887...................78888888887.....................244444444441.11.............................................................14444444442.....
........9888888888888888888888888888888888888875...................688888888886.....................4444444444G.................................................................G444444444......
........88888888888888888888888888888888888886......................7888888885.....................244444444442................................................................14444444442......
.......7888888888888888888888888888888888887.........................8888887.......................4444444444G.................................................................3444444444.......
......6888888888888888888888888888888888875..........................588886.......................244444444442.................................................................4444444442.......
.....688888888888888888888888888888888886.............................687.........................44444444444.................................................................2444444444........
....98888888888888887667888888888888887................................6.........................244444444442.................................................................4444444442........
....888888888877659..68888888888888875.......666666666666666666..66666666675.......2222222222222244444444444......222222222222222222222.....22222222...........2222222221.122G44444444422222222.
...7888877659.......6888888888888886.......68888888888888888886.68888888888......1G4444444444444444444444442.....G444444444444444444444G....444444441..........4444444441.G4444444444444444444G.
..67669............9888888888888879......688888888888888888888..88888888886.....2444444444444444444444444441...13444444444444444444444442..2444444443.........244444444G.1444444444444444444441.
...................78888888888875......68888888888888888888886.68888888888.....G44444444444444444444444444G...244444444444444444444444443..3444444444.........4444444442.344444444444444444442..
..................5888888888886......688888888888888888888888..78888888887...244444444444444444444444444441..G444444444444444444444444442.244444444442.......2444444443..44444444444444444443...
..................78888888887......58888888888888888888888887.688888888885..G4444444444444444444444444444G.13444444444444444444444444444..G4444444444G.......3444444442.244444444444444444442...
.................68888888879.577...7888888888888888888888888..78888888887.14444444444444444444444444444441.G4444444444444444444444444443.14444444444441.....2444444444..3444444444444444444G....
.................888888886.57886..58888888888888888888888887.688888888886.G44444444444444444444444444444G.1444444444G222222221G444444441.34444444444443.....G44444444G.24444444444444444444.....
................688888865688888...78888888888888888888888885.78888888888.14444444444432222222244444444442.G4444444441.........34444444G..44444444444444....24444444441.2GG444444444G33333G2.....
................888887678888886..58888888888885.............588888888886.3444444444431.......24444444444..444444444G.........2444444442.2444444444444442...G444444443....14444444441............
...............788887788888888...7888888888889..............78888888888..444444444G32........44444444442.24444444441.........G44444444..444444444444444G..14444444442....G44444444G.............
..............9888888888888886...888888888886..............588888888887.244444444GGG1.......24444444444..444444444G.........2444444442.244444444444444441.G444444444....14444444442.............
..............788888888888888...6888888888889..............788888888885.G4444444GGG2........44444444443.2444444444GGGGGGGGGG444444444..G44444444444444442.444444444G....G44444444G..............
.............5888888888888886...888888888887..............588888888887.14444444GGGG1.......244444444441.G444444444444444444444444444G.1444444444444444443G4444444441...14444444442..............
.............7888888888888889..6888888888885..............688888888886.2444444GGGG2........G444444444G.144444444444444444444444444441.G444444444444444444444444444G....2444444444...............
............6888888888888887...788888888887...............88888888888..444444GGGGG1.......144444444442.G444444444444444444444444444G..44444444444444444444444444442....4444444442...............
............7888888888888889..6888888888885..............688888888887.244444GGGGG3........G444444444G.1444444444444444444444444444G..24444444444444444444444444444....24444444441...............
...........6888888888888887...788888888887...............888888888885.G4443GGGGGG1.......144444444442.34444444444444444444444444G2...44444444442344444444444444443....344444444G................
...........8888888888888889..5888888888885..............688888888887.14443GGGGGG3........G4444444444..4444444443....................24444444443.G44444444444444441...24444444441................
..........688888888888888B...788888888887...............788888888886.244GGGGGGGG1........44444444442.24444444442....................G4444444442.2444444444444444G....G44444444G.................
..........88888888888888CA..9888888888886..............68888888888B..44GGGGGGGG3........24444444444..4444444444....................144444444GG1..4444444444444442...14444444442.................
.........6888888888888CCB...788888888888...............7888888888CA.24GGGGGGGGG1........4444444444G.24444444442....................G4444444GG3...G44444444444444....24444444441112223GGG2.......
.........888888888888CCCA...888888888886..............588888888CCC..G3GGGGGGGGG22222222344444444441.G4444444442122222222222222111..4444444GGG2...244444444444442....44444444444444444332........
........688888888888CCCB...688888888888...............78888888CCCB.13GG33444444444444444444444444G.144444444444444444444444443G32.2444444GGGG.....44444444444441...244444444444444GGGG2.........
.......98888888888CCCCCA...88888888888A..............58888888CCCC9.2444444444444444444444444444442.G444444444444444444443GGGGGG3..444444GGGG2.....G44444444444G....3444444444444GGGGG2..........
.......7888888888CCCCCC...6888888888CC...............7888888CCCCB..444444444444444444444444444441.14444444444444444443GGGGGGGGG1.244444GGGGG1.....24444444444G1...244444444444GGGGGG2...........
......988888888CCCCCCCA...78888888CCCA...............88888CCCCCCA.2444444444444444444444444444G...34444444444444443GGGGGGGGGGG2..G4443GGGGG2.......44444444GGG....G444444444GGGGGGG2............
......78888888CCCCCCA....68888888CCCC...............68888CCCCCCC..G444444444444444444444444442....4444444444444GGGGGGGGGGGGGGG1.14443GGGGGG1.......G444444GGG2...144444444GGGGGGGG2.............
.....58888888CCCCCA......788888CCCCCA...............8888CCCCCCCA.1444444444444444444444444441....24444444444GGGGGGGGGGGGGGGGG2..G44GGGGGGGG........24444GGGGG1...G444443GGGGGGGGG1..............
.....788888CCCCBA.......58888CCCCCCC9..............688CCCCCCCCC9.G444444444444444444444444G......44444444GGGGGGGGGGGGGGGGGGGG...44GGGGGGGG2.........443GGGGG2...144443GGGGGGGGGG1...............
....588888CCCBA.........7888CCCBBA9................88CCCCCCCCCB.14444444444444444444444442......2444443GGGGGGGGGGGGGGGGGGGGG2..243GGGGGGGG..........34GGGGG32...G444GGGGGGGGGGG1................
....78888CCBA..........588CBA9.....................6AAAAAAAAAA9.1222222222222222222222221.......1222211111111111111111111111...12111111111...........1111111....221111111111111.................
...6888CCBA............569......................................................................................................................................................................
...788CBA.......................................................................................................................................................................................
..688B9.........................................................................................................................................................................................
..8B9...........................................................................................................................................................................................
.9A.............................................................................................................................................................................................

]=]
    local colors={rgb(0,222,205),rgb(216,249,247),rgb(145,234,228),rgb(0,176,162)}
    local inks={{},{},{},{}}
    watch(function()
        local shades={accent,accent:Lerp(white,.89),accent:Lerp(white,.56),accent:Lerp(rgb(0,0,0),.23)}
        for i,group in ipairs(inks) do
            for _,part in ipairs(group) do part.BackgroundColor3=shades[i] end
        end
    end)
    local y=0
    for row in artwork:gmatch("[.1-9A-G]+") do
        local x=1
        while x<=#row do
            local code=row:sub(x,x)
            local start=x
            repeat x+=1 until row:sub(x,x)~=code
            if code~="." then
                local n=tonumber(code,17)-1
                local run=box(logo,"Ink",u((start-1)/192,0,y/56,0),u((x-start)/192,0,1/56,0),colors[1+math.floor(n/4)])
                table.insert(inks[1+math.floor(n/4)],run)
                run.BackgroundTransparency=1-(n%4+1)/4
            end
        end
        y+=1
    end
    local nav = scroll(side,"Tabs")
    nav.Position,nav.Size = px(0,94),u(1,0,1,-98)
    local header = box(root,"Header",px(0,0),px(0,0))
    local cluster = box(header,"ProfileGroup",px(0,8),px(350,54))
    local stats = box(cluster,"Performance",px(0,0),px(115,54),rgb(12,23,27),7)
    local function metric(title,y)
        label(stats,title,px(10,y),px(36,20),11,muted,bold)
        local value = label(stats,"—",px(44,y),px(61,20),12,accent,bold)
        colorize(value,"TextColor3")
        value.TextXAlignment = Enum.TextXAlignment.Right
        return value
    end
    local fps,pingLabel = metric("FPS",6),metric("Ping",28)
    local account = box(cluster,"Player",px(125,0),px(225,54),rgb(23,41,45),7)
    gradient(account,rgb(255,255,255),rgb(210,222,235),0)
    local avatar = box(account,"Avatar",px(8,7),px(40,40),tint,10,"ImageLabel")
    colorize(make("UIStroke",avatar,{Color=accent,Transparency=.64}),"Color")
    colorize(avatar,"BackgroundColor3",true)
    avatar.Image = "rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=150&h=150"
    label(account,player.DisplayName,px(59,7),u(1,-66,0,21),14,white,bold)
    label(account,"@"..player.Name,px(59,28),u(1,-66,0,18),12,muted)
    header.Active = true
    local reopen
    if mobile then
        reopen = button(gui,"Open",px(12,12),px(100,46),rgb(17,34,38))
        colorize(make("UIStroke",reopen,{Color=accent,Transparency=.5}),"Color")
        colorize(label(reopen,"Trident",px(0,0),u(1,0,1,0),17,accent,bold,true),"TextColor3")
        reopen.Visible = false
        reopen.Activated:Connect(function() win:Show(true) end)
    end
    local frames, elapsed = 0,0
    connect(Run.RenderStepped,function(dt)
        frames += 1
        elapsed += dt
        if elapsed >= .8 then
            local ok,ping = pcall(function() return math.round(player:GetNetworkPing()*1000) end)
            fps.Text = tostring(math.round(frames/elapsed))
            pingLabel.Text = ok and ping.." ms" or "—"
            frames,elapsed = 0,0
        end
    end)

    local function cancel()
        if expanded then expanded(false) end
        if listening then listening(nil) end
        moving,slide,targetX,targetY = nil,nil,nil,nil
    end
    function win:Show(visible)
        cancel()
        root.Visible = visible
        if reopen then reopen.Visible = not visible end
    end
    function win:Toggle() self:Show(not root.Visible) end
    local function pointer(event)
        return event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch
    end
    local function place(x,y)
        local size = gui.AbsoluteSize
        root.Position = px(math.clamp(x,0,math.max(0,size.X-root.Size.X.Offset)),
            math.clamp(y,0,math.max(0,size.Y-root.Size.Y.Offset)))
    end
    local dragX,dragY
    connect(Run.RenderStepped,function(dt)
        if not targetX then return end
        local alpha = 1-math.exp(-32*dt)
        dragX += (targetX-dragX)*alpha
        dragY += (targetY-dragY)*alpha
        if math.abs(targetX-dragX)+math.abs(targetY-dragY)<.5 then
            dragX,dragY = targetX,targetY
            targetX,targetY = nil,nil
        end
        place(math.round(dragX),math.round(dragY))
    end)
    header.InputBegan:Connect(function(e)
        if pointer(e) and not moving and not slide then
            targetX,targetY = nil,nil
            dragX,dragY = root.Position.X.Offset,root.Position.Y.Offset
            moving = {event=e, start=e.Position, pos=root.Position}
        end
    end)
    connect(Input.InputChanged,function(e)
        local function matches(d)
            return d and (e==d.event or (d.event.UserInputType==Enum.UserInputType.MouseButton1
                and e.UserInputType==Enum.UserInputType.MouseMovement))
        end
        if matches(moving) then
            local delta = e.Position-moving.start
            local size = gui.AbsoluteSize
            targetX = math.clamp(moving.pos.X.Offset+delta.X,0,math.max(0,size.X-root.Size.X.Offset))
            targetY = math.clamp(moving.pos.Y.Offset+delta.Y,0,math.max(0,size.Y-root.Size.Y.Offset))
        elseif matches(slide) then slide.update(e.Position.X,e.Position.Y) end
    end)
    connect(Input.InputEnded,function(e)
        if moving and e==moving.event then moving=nil end
        if slide and e==slide.event then slide=nil end
    end)
    connect(Input.WindowFocusReleased,cancel)
    connect(Input.InputBegan,function(e,processed)
        if e.UserInputType~=Enum.UserInputType.Keyboard or Input:GetFocusedTextBox() then return end
        if listening then
            if e.KeyCode==Enum.KeyCode.Escape then listening(nil) else listening(e.KeyCode) end
        elseif e.KeyCode==win.Key and (not processed or win.Key==Enum.KeyCode.LeftAlt) then win:Toggle() end
    end)

    local function layout(tab)
        local width = tab.page.Size.X.Offset
        local columns = width>=616 and 2 or 1
        local cardWidth = math.floor((width-6-(columns-1)*12)/columns)
        local heights = {4,4}
        for _,card in ipairs(tab.cards) do
            if not card.column and columns==2 then
                card.column = heights[2]<heights[1] and 2 or 1
            end
            local col = columns==2 and card.column or 1
            local y = 68
            for _,row in ipairs(card.rows) do
                row.Position = px(0,y)
                y += row.Size.Y.Offset
            end
            card.frame.Position = px(2+(col-1)*(cardWidth+12),heights[col])
            card.frame.Size = px(cardWidth,y+16)
            heights[col] += y+30
        end
        tab.page.CanvasSize = px(0,math.max(unpack(heights)))
    end
    local drawer=box(root,"Preferences",px(870,0),px(302,648),rgb(15,18,23),8)
    drawer.ZIndex=8
    drawer.Active=true
    local divider=box(drawer,"Divider",px(0,0),u(0,1,1,0),line)
    label(drawer,"Preferences",px(18,0),u(1,-75,0,60),17,white,bold)
    local minimize=button(drawer,"Minimize",u(1,-50,0,10),px(40,40),surface)
    feedback(minimize,surface)
    box(minimize,"Dash",px(13,19),px(14,2),white,1)
    local launch=button(root,"OpenPreferences",px(0,0),px(40,40),surface)
    launch.ZIndex=6
    feedback(launch,surface)
    local _,tintLaunch=Trident.Icon(launch,"sliders-horizontal",px(10,10),accent)
    watch(function() tintLaunch(accent) end)
    local body=scroll(drawer,"Settings")
    body.Position=px(0,60)
    body.Size=u(1,0,1,-65)
    body.CanvasSize=px(0,494)
    label(body,"THEME",px(18,0),px(160,22),11,muted,bold)
    local themeControl={}
    function themeControl:Get() return win.Theme end
    function themeControl:Set(name)
        assert(palette[name],"Invalid theme")
        if name~=win.Theme then win:SetTheme(name) end
    end
    win.Controls.theme=themeControl
    for i,name in ipairs({"Teal","Purple","Blue","Green"}) do
        local col=(i-1)%2
        local tone=palette[name]
        local tile=button(body,name,u(col*.5,col==0 and 18 or 5,0,32+math.floor((i-1)/2)*86),u(.5,-23,0,74),surface)
        local edge=make("UIStroke",tile,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Thickness=1.5})
        local preview=box(tile,"Preview",px(5,5),u(1,-10,0,39),rgb(255,255,255),5)
        gradient(preview,surface:Lerp(tone,.58),surface,65)
        box(tile,"Swatch",px(10,55),px(8,8),tone,5)
        local title=label(tile,name,px(25,44),u(1,-30,0,29),12,white,bold)
        local hovering=false
        local function paint()
            local active=win.Theme==name
            animate(edge,{Color=(active or hovering) and tone or line,Transparency=active and 0 or .32})
            animate(title,{TextColor3=active and tone or white})
        end
        watch(paint)
        paint()
        tile.MouseEnter:Connect(function() hovering=true paint() end)
        tile.MouseLeave:Connect(function() hovering=false paint() end)
        tile.Activated:Connect(function() themeControl:Set(name) end)
    end
    box(body,"Rule",px(18,211),u(1,-36,0,1),line)
    label(body,"CONFIGURATIONS",px(18,225),u(1,-36,0,22),11,muted,bold)
    local input=box(body,"ConfigName",px(18,257),u(1,-36,0,39),field,6,"TextBox")
    input.Text="Default"
    input.PlaceholderText="Config name"
    input.ClearTextOnFocus=false
    input.Font=Enum.Font.Gotham
    input.TextColor3=white
    input.TextSize=13
    input.ClipsDescendants=true
    local profiles={description=label(body,"",px(18,450),u(1,-36,0,28),12,muted,nil,true)}
    win.Profiles=profiles
    function profiles:Text() return {Get=function() return input.Text end} end
    local index=0
    function profiles:Button(text,callback)
        local half=index<2
        local x=index==1 and u(.5,5,0,310) or px(18,index<=1 and 310 or 310+(index-1)*48)
        local b=button(body,text,x,half and u(.5,-23,0,39) or u(1,-36,0,39),index==0 and tint or field)
        if index==0 then
            local update=feedback(b,tint)
            watch(function() update(tint) end)
        else feedback(b,field) end
        label(b,text,px(0,0),u(1,0,1,0),12,index==2 and rgb(255,154,159) or white,bold,true)
        index+=1
        b.Activated:Connect(function() fire(callback) end)
    end
    local shown=false
    local function panel(w,h,smooth)
        local dock=gui.AbsoluteSize.X>=1188
        local width=math.min(w,302)
        local extra=shown and dock and width or 0
        local pos=shown and (dock and w or w-width) or w
        drawer.Size=px(width,h)
        launch.Visible=not shown
        launch.Position=px(w-54,27)
        local function set(obj,props)
            if smooth then animate(obj,props,.24)
            else for key,value in pairs(props) do obj[key]=value end end
        end
        set(drawer,{Position=px(pos,0)})
        set(root,{Size=px(w+extra,h)})
        return extra
    end
    function win:ShowPreferences(state)
        cancel()
        shown=state
        local size=gui.AbsoluteSize
        local w=math.min(870,math.max(1,size.X-16))
        local extra=panel(w,root.Size.Y.Offset,true)
        place(math.min(root.Position.X.Offset,size.X-w-extra),root.Position.Y.Offset)
    end
    minimize.Activated:Connect(function() win:ShowPreferences(false) end)
    launch.Activated:Connect(function() win:ShowPreferences(true) end)
    local function resize()
        local size = gui.AbsoluteSize
        local w,h = math.min(870,math.max(1,size.X-16)),math.min(648,math.max(1,size.Y-16))
        local compact = mobile and w<650
        moving,targetX,targetY = nil,nil,nil
        local rail = compact and 54 or math.min(225,math.floor(w*.26))
        local extra=panel(w,h,false)
        place((size.X-w-extra)/2,(size.Y-h)/2)
        main.Position,main.Size = px(rail,0),u(0,w-rail,1,0)
        side.Size = u(0,rail,1,0)
        local logoWidth=math.clamp(rail-18,1,164)
        logo.Size=px(logoWidth,math.round(logoWidth*56/192))
        local span = math.max(1,w-rail-70)
        header.Position,header.Size = px(rail+12,12),px(span,70)
        stats.Visible = span>=365
        local left = stats.Visible and (stats.Size.X.Offset + 10) or 0
        local width = math.clamp(span-left,1,225)
        cluster.Size = px(left+width,54)
        account.Position,account.Size = px(left,0),px(width,54)
        nav.CanvasSize = px(0,#tabs*46+10)
        for i,tab in ipairs(tabs) do
            local pad = compact and 5 or 18
            tab.btn.Position,tab.btn.Size = px(pad,7+(i-1)*46),u(1,-2*pad,0,36)
            tab.caption.Visible = not compact
            tab.page.Position,tab.page.Size = px(rail+10,97),px(math.max(1,w-rail-18),math.max(1,h-105))
            layout(tab)
        end
    end
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    function win:GetValues()
        local values = {}
        for id,ctrl in pairs(self.Controls) do values[id]=ctrl:Get() end
        return values
    end
    function win:Apply(values,silent)
        for id,value in pairs(values) do
            if self.Controls[id] then self.Controls[id]:Set(value,silent) end
        end
    end
    function win:Tab(name,icon)
        local tab = {cards={},page=scroll(root,name),btn=button(nav,name,px(0,0),px(0,0),tint)}
        table.insert(tabs,tab)
        tab.page.Visible = false
        gradient(tab.btn,rgb(175,202,210),rgb(245,255,255),20)
        tab.btn.BackgroundTransparency = 1
        if Trident.HasIcon(icon) then
            tab.icon,tab.tintIcon = Trident.Icon(tab.btn,icon,px(12,8),muted)
        else
            local glyph = icon or name:sub(1,1)
            if #glyph>5 and glyph:match("^[%w:/%-]+$") then glyph=name:sub(1,1) end
            tab.icon = label(tab.btn,glyph,px(0,0),px(44,36),18,muted,bold,true)
            tab.tintIcon = function(color) animate(tab.icon,{TextColor3=color}) end
        end
        tab.caption = label(tab.btn,name,px(49,0),u(1,-51,1,0),13,muted,bold)
        local function paint(t)
            local active = t==selected
            t.page.Visible = active
            animate(t.btn,{BackgroundTransparency=active and .12 or 1})
            t.tintIcon(active and accent or muted)
            animate(t.caption,{TextColor3=active and white or muted})
        end
        colorize(tab.btn,"BackgroundColor3",true)
        watch(function() if selected==tab then tab.tintIcon(accent) end end)
        function tab:Select()
            cancel()
            if selected==self then return end
            local previous = selected
            selected = self
            if previous then
                paint(previous)
                local x = self.page.Position.X.Offset
                self.page.Position = px(x,104)
                animate(self.page,{Position=px(x,97)},.21)
            end
            paint(self)
        end
        tab.btn.Activated:Connect(function() tab:Select() end)
        tab.btn.MouseEnter:Connect(function()
            if selected~=tab then animate(tab.btn,{BackgroundTransparency=.68}) end
        end)
        tab.btn.MouseLeave:Connect(function() paint(tab) end)
        resize()
        if not selected then tab:Select() end

        function tab:Card(title,description)
            local card = {rows={},frame=box(tab.page,title,px(0,0),px(0,0),surface,7)}
            table.insert(tab.cards,card)
            local border = make("UIStroke",card.frame,{Color=accent,Transparency=.68})
            colorize(border,"Color")
            card.frame.MouseEnter:Connect(function() animate(border,{Transparency=.3}) end)
            card.frame.MouseLeave:Connect(function() animate(border,{Transparency=.68}) end)
            colorize(label(card.frame,title,px(20,11),u(1,-36,0,21),15,accent,bold),"TextColor3")
            card.description=label(card.frame,description or "",px(20,32),u(1,-33,0,19),12,muted)
            box(card.frame,"Rule",px(0,61),u(1,0,0,1),line)
            layout(tab)
            local function row(height)
                local r = box(card.frame,"Row",px(0,0),u(1,0,0,height))
                table.insert(card.rows,r)
                layout(tab)
                return r
            end
            local function bind(id,initial,callback,normalize,render)
                assert(type(id)=="string" and not win.Controls[id],"Missing or duplicate ID: "..tostring(id))
                local value = normalize(initial)
                local ctrl = {}
                function ctrl:Get() return value end
                function ctrl:Set(raw,silent)
                    local nextValue = normalize(raw)
                    local changed = nextValue~=value
                    value = nextValue
                    render(value)
                    if changed and not silent then fire(callback,value) end
                    return self
                end
                win.Controls[id] = ctrl
                render(value)
                return ctrl
            end
            function card:Toggle(id,text,default,callback)
                local b = button(row(mobile and 46 or 36),text,px(0,0),u(1,0,1,0))
                label(b,text,px(20,0),u(1,-60,1,0))
                local mark = box(b,"Checkbox",u(1,-35,.5,-10),px(20,20),field,5)
                local edge = make("UIStroke",mark,{Color=muted,Thickness=1.3})
                local ink = rgb(7,32,34)
                local short = box(mark,"Downstroke",px(7,12),px(7,3),ink,2)
                local long = box(mark,"Upstroke",px(12,10),px(12,3),ink,2)
                for _,stroke in ipairs({short,long}) do
                    stroke.AnchorPoint = Vector2.new(.5,.5)
                end
                short.Rotation,long.Rotation = 45,-45
                local first = true
                local function paint(obj,props)
                    if first then
                        for k,v in pairs(props) do obj[k]=v end
                    else animate(obj,props) end
                end
                local ctrl = bind(id,default,callback,function(v) return v==true end,function(v)
                    paint(mark,{BackgroundColor3=v and accent or rgb(17,28,32)})
                    paint(edge,{Color=v and accent or muted,Transparency=v and .05 or .48})
                    paint(short,{BackgroundTransparency=v and 0 or 1,Size=px(v and 7 or 0,3)})
                    paint(long,{BackgroundTransparency=v and 0 or 1,Size=px(v and 12 or 0,3)})
                    first = false
                end)
                watch(function() ctrl:Set(ctrl:Get(),true) end)
                b.Activated:Connect(function() ctrl:Set(not ctrl:Get()) end)
                return ctrl
            end
            function card:Dropdown(id,text,items,default,callback)
                assert(#items>0,"Dropdown needs options")
                local r = row(69)
                label(r,text,px(20,0),u(1,-38,0,27))
                local b = button(r,text,px(17,30),u(1,-28,0,31),field)
                local value = label(b,"",px(13,0),u(1,-44,1,0),12,white)
                feedback(b,field)
                local arrow = box(b,"Chevron",u(1,-17,.5,0),px(14,14))
                arrow.AnchorPoint = Vector2.new(.5,.5)
                box(arrow,"Left",px(1,6),px(8,2),white,1).Rotation = 45
                box(arrow,"Right",px(6,6),px(8,2),white,1).Rotation = -45
                local stride = mobile and 42 or 32
                local list = box(r,"Options",px(17,64),u(1,-28,1,-69),field,5)
                list.ClipsDescendants = true
                list.Visible = false
                local outline = make("UIStroke",b,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
                    Color=accent,Transparency=1})
                colorize(outline,"Color")
                local isOpen = false
                r:GetPropertyChangedSignal("Size"):Connect(function()
                    list.Visible = r.Size.Y.Offset>69
                    layout(tab)
                end)
                local function open(state)
                    if isOpen==state then return end
                    if state and expanded then expanded(false) end
                    isOpen = state
                    expanded = state and open or nil
                    local duration = state and .26 or .19
                    animate(r,{Size=u(1,0,0,69+(state and #items*stride or 0))},duration)
                    animate(arrow,{Rotation=state and 180 or 0},duration)
                    animate(outline,{Transparency=state and .48 or 1},duration)
                    animate(value,{TextColor3=state and accent or white},duration)
                end
                local choices = {}
                local ctrl = bind(id,default or items[1],callback,function(v)
                    assert(table.find(items,v),"Invalid option for "..id)
                    return v
                end,function(v)
                    value.Text = v
                    for item,l in pairs(choices) do animate(l,{TextColor3=item==v and accent or white}) end
                end)
                for i,item in ipairs(items) do
                    local option = button(list,item,px(0,(i-1)*stride),u(1,0,0,stride))
                    colorize(option,"BackgroundColor3")
                    option.BackgroundColor3 = accent
                    option.MouseEnter:Connect(function() animate(option,{BackgroundTransparency=.89},.12) end)
                    option.MouseLeave:Connect(function() animate(option,{BackgroundTransparency=1},.15) end)
                    choices[item] = label(option,item,px(13,0),u(1,-24,1,0),12,item==ctrl:Get() and accent or white)
                    option.Activated:Connect(function() if isOpen then open(false) ctrl:Set(item) end end)
                end
                watch(function()
                    ctrl:Set(ctrl:Get(),true)
                    animate(value,{TextColor3=isOpen and accent or white})
                end)
                b.Activated:Connect(function() open(not isOpen) end)
                return ctrl
            end
            function card:ColorPicker(id,text,default,callback)
                local r=row(44)
                r.ClipsDescendants=true
                r:GetPropertyChangedSignal("Size"):Connect(function() layout(tab) end)
                local b=button(r,text,px(0,0),u(1,0,0,44))
                label(b,text,px(20,0),u(1,-143,1,0))
                local code=label(b,"",u(1,-125,0,0),px(72,44),12,muted,bold,true)
                local swatch=box(b,"Swatch",u(1,-47,0,11),px(32,22),white,6)
                make("UIStroke",swatch,{Color=white,Transparency=.62})
                local panel=box(r,"Picker",px(14,44),u(1,-28,0,214),rgb(12,17,21),8)
                local pure=rgb(255,255,255)
                local sv=box(panel,"Saturation",px(12,12),u(1,-24,0,112),pure,5)
                local light=box(sv,"Light",px(0,0),u(1,0,1,0),pure,5)
                make("UIGradient",light,{Transparency=NumberSequence.new(0,1)})
                local dark=box(sv,"Dark",px(0,0),u(1,0,1,0),rgb(0,0,0),5)
                make("UIGradient",dark,{Transparency=NumberSequence.new(1,0),Rotation=90})
                local ring=box(sv,"Cursor",px(0,0),px(12,12),nil,7)
                ring.AnchorPoint=Vector2.new(.5,.5)
                make("UIStroke",ring,{Color=pure,Thickness=2})
                local hue=box(panel,"Hue",px(12,140),u(1,-24,0,12),pure,6)
                local keys={}
                for i=0,6 do keys[i+1]=ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,1,1)) end
                make("UIGradient",hue,{Color=ColorSequence.new(keys)})
                local pin=box(hue,"Marker",px(0,0),px(6,19),pure,3)
                pin.AnchorPoint=Vector2.new(.5,.5)
                make("UIStroke",pin,{Color=surface,Transparency=.45})
                local input=box(panel,"Hex",px(12,168),u(1,-103,0,34),field,6,"TextBox")
                input.TextColor3=white
                input.Font=bold
                input.TextSize=13
                input.ClearTextOnFocus=false
                local reset=button(panel,"Reset",u(1,-83,0,168),px(71,34),field)
                label(reset,"Reset",px(0,0),u(1,0,1,0),12,white,bold,true)
                feedback(reset,field)
                local function normalize(v)
                    if typeof(v)=="Color3" then v=v:ToHex() end
                    assert(type(v)=="string","Expected Color3 or hex")
                    v=v:match("^%s*#?(%x%x%x%x%x%x)%s*$")
                    assert(v,"Expected six hex digits")
                    return "#"..v:upper()
                end
                local initial=normalize(default or accent)
                local h,s,v=0,0,1
                local dragging=false
                local ctrl=bind(id,initial,function(hex)
                    fire(callback,Color3.fromHex(hex),hex)
                end,normalize,function(hex)
                    local color=Color3.fromHex(hex)
                    if not dragging then
                        local hh,ss,vv=color:ToHSV()
                        if ss>0 then h=hh end
                        s,v=ss,vv
                    end
                    swatch.BackgroundColor3=color
                    sv.BackgroundColor3=Color3.fromHSV(h,1,1)
                    ring.Position=u(s,0,1-v,0)
                    pin.Position=u(h,0,.5,0)
                    input.Text,code.Text=hex,hex
                end)
                function ctrl:GetColor() return Color3.fromHex(self:Get()) end
                input.FocusLost:Connect(function()
                    local ok,hex=pcall(normalize,input.Text)
                    if ok then ctrl:Set(hex) else input.Text=ctrl:Get() end
                end)
                reset.Activated:Connect(function() ctrl:Set(initial) end)
                local opened=false
                local function open(state)
                    if state and expanded then expanded(false) end
                    expanded=state and open or nil
                    opened=state
                    animate(r,{Size=u(1,0,0,state and 268 or 44)},.22)
                end
                b.Activated:Connect(function() open(not opened) end)
                local function track(area,isHue)
                    local pad=isHue and 10 or 0
                    local hit=button(area,"DragColor",px(0,-pad),u(1,0,1,2*pad))
                    hit.InputBegan:Connect(function(e)
                        if not opened or not pointer(e) or slide or moving then return end
                        local function update(x,y)
                            local pos,size=area.AbsolutePosition,area.AbsoluteSize
                            local fraction=math.clamp((x-pos.X)/math.max(1,size.X),0,1)
                            if isHue then h=fraction else
                                s=fraction
                                v=1-math.clamp((y-pos.Y)/math.max(1,size.Y),0,1)
                            end
                            dragging=true
                            ctrl:Set(Color3.fromHSV(h,s,v))
                            dragging=false
                        end
                        slide={event=e,update=update}
                        update(e.Position.X,e.Position.Y)
                    end)
                end
                track(sv,false)
                track(hue,true)
                return ctrl
            end
            function card:Slider(id,text,low,high,step,default,callback)
                assert(high>low and step>0,"Invalid slider range")
                local r = row(56)
                label(r,text,px(20,0),u(1,-105,0,28))
                local readout = label(r,"",u(1,-91,0,0),px(76,28),13,accent,bold)
                readout.TextXAlignment = Enum.TextXAlignment.Right
                local hit = button(r,text,px(20,25),u(1,-40,0,26))
                local bar = box(hit,"Track",px(0,11),u(1,0,0,5),line,4)
                local fill = box(bar,"Fill",px(0,0),px(0,5),accent,4)
                colorize(fill,"BackgroundColor3")
                colorize(readout,"TextColor3")
                local thumb = box(fill,"Thumb",u(1,0,.5,0),px(12,12),white,8)
                thumb.AnchorPoint = Vector2.new(.5,.5)
                hit.MouseEnter:Connect(function() animate(thumb,{Size=px(15,15)},.13) end)
                hit.MouseLeave:Connect(function() animate(thumb,{Size=px(12,12)},.16) end)
                local ctrl = bind(id,default,callback,function(v)
                    if v>=high then return high end
                    return math.clamp(low+math.round((v-low)/step)*step,low,high)
                end,function(v)
                    readout.Text = ("%.6g"):format(v)
                    animate(fill,{Size=u((v-low)/(high-low),0,1,0)},.085)
                end)
                hit.InputBegan:Connect(function(e)
                    if not pointer(e) then return end
                    local function update(x)
                        ctrl:Set(low+(high-low)*(x-bar.AbsolutePosition.X)/math.max(1,bar.AbsoluteSize.X))
                    end
                    slide = {event=e,update=update}
                    update(e.Position.X)
                end)
                return ctrl
            end
            function card:Text(id,text,default,callback)
                local r = row(69)
                label(r,text,px(20,0),u(1,-38,0,27))
                local input = box(r,text,px(17,30),u(1,-28,0,31),field,5,"TextBox")
                input.ClearTextOnFocus,input.TextColor3,input.Font,input.TextSize = false,white,Enum.Font.Gotham,13
                input.ClipsDescendants = true
                input.Focused:Connect(function() animate(input,{BackgroundColor3=tint}) end)
                input.FocusLost:Connect(function() animate(input,{BackgroundColor3=field}) end)
                local ctrl = bind(id,default or "",callback,tostring,function(v) input.Text=v end)
                input.FocusLost:Connect(function() ctrl:Set(input.Text) end)
                return ctrl
            end
            function card:Keybind(id,text,default,callback)
                local r = row(40)
                label(r,text,px(20,0),u(1,-137,1,0))
                local b = button(r,text,u(1,-114,0,4),px(102,32),field)
                feedback(b,field)
                local key = label(b,"",px(0,0),u(1,0,1,0),12,white,bold,true)
                local ctrl = bind(id,default,callback,function(v)
                    assert(typeof(v)=="EnumItem" and v.EnumType==Enum.KeyCode,"Expected KeyCode")
                    return v
                end,function(v) key.Text=v.Name end)
                b.Activated:Connect(function()
                    cancel()
                    key.Text = "Press a key"
                    listening = function(v)
                        listening = nil
                        ctrl:Set(v or ctrl:Get())
                    end
                end)
                return ctrl
            end
            function card:Status()
                return label(row(34),"",px(8,0),u(1,-16,1,0),12,accent,bold,true)
            end
            function card:Button(text,callback)
                local b = button(row(42),text,px(16,5),u(1,-32,0,32),tint)
                label(b,text,px(0,0),u(1,0,1,0),13,white,bold,true)
                local change=feedback(b,tint)
                watch(function() change(tint) end)
                b.Activated:Connect(function() fire(callback) end)
                return b
            end
            return card
        end
        return tab
    end
    return win
end

Trident.IconLicense = [=[
ISC License

Copyright (c) 2026 Lucide Icons and Contributors

Permission to use, copy, modify, and/or distribute this software for any
purpose with or without fee is hereby granted, provided that the above
copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.



The following Lucide icons are derived from the Feather project:

airplay, alert-circle, alert-octagon, alert-triangle, aperture, arrow-down-circle, arrow-down-left, arrow-down-right, arrow-down, arrow-left-circle, arrow-left, arrow-right-circle, arrow-right, arrow-up-circle, arrow-up-left, arrow-up-right, arrow-up, at-sign, calendar, cast, check, chevron-down, chevron-left, chevron-right, chevron-up, chevrons-down, chevrons-left, chevrons-right, chevrons-up, circle, clipboard, clock, code, columns, command, compass, corner-down-left, corner-down-right, corner-left-down, corner-left-up, corner-right-down, corner-right-up, corner-up-left, corner-up-right, crosshair, database, divide-circle, divide-square, dollar-sign, download, external-link, feather, frown, hash, headphones, help-circle, info, italic, key, layout, life-buoy, link-2, link, loader, lock, log-in, log-out, maximize, meh, minimize, minimize-2, minus-circle, minus-square, minus, monitor, moon, more-horizontal, more-vertical, move, music, navigation-2, navigation, octagon, pause-circle, percent, plus-circle, plus-square, plus, power, radio, rss, search, server, share, shopping-bag, sidebar, smartphone, smile, square, table-2, tablet, target, terminal, trash-2, trash, triangle, tv, type, upload, x-circle, x-octagon, x-square, x, zoom-in, zoom-out

The MIT License (MIT) (for the icons listed above)

Copyright (c) 2013-present Cole Bemis

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

]=]
local masks = [=[
activity AAAAAAAA0AEAAADgAgAAAPADAAAAtAcAAAB4CwAAADwPAAAALA4AAAAdHQAAqA8sgCqoAjjwKgAAdHQAAACwOAAAALA8AAAA4C0AAADQHgAAAMAPAAAAgAsAAABABwAAAAAAAA
airplay AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AAAB4LAA8ADi8Av9APuSD18IbAOCCCwAA9FUfAAD8/z8AAFRVFQAAAAAAAA
alarm-clock AAAAAAAAAQBAAMADAMAD8EFqQQ985P8bPRi9QX4kAB8A9ACAByjQAsACKIAD0AEoQAfQAThAB9ABtEAH0AHQQQfAAkCAA4AHANACAC8A+ACA/5b/AtDS/4cHQAAUAAEAAAAAAA
album AAAAAABAVVVVAeD///8LtFVeeR50AA44HXQADjgddABOOB10AO47HXQAvj8ddAAdKB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
align-horizontal-distribute-center AAAAAAAALAA4AAAsADgAQH4AOADA/wI4ANCBQ/4B4IHH6wfggcdCB+CB10IL4IHXQgvggddCC+CB10IL4IHHQgfggcfrB9CBQ/4BwP8COABAfgA4AAAsADgAACwAOAAAAAAAAA
align-horizontal-distribute-end AAAAAAAAQAMABwCAB0ALAKoHQAvA/wdAC9CBR/4L4IHH6wvggcdCC+CB10IL4IHXQgvggddCC+CB10IL4IHHQgvggcfrC9CBR/4LwP8HQAtAqgdACwCAB0ALAEADAAcAAAAAAA
align-horizontal-distribute-start AAAAAADQAMABAOAB0AIA4GrQAgDg/9ICAOCB0/8B4IHX6wfggddCB+CB10IL4IHXQgvggddCC+CB10IL4IHXQgfggdfrB+CB0/8B4P/SAgDgatACAOAB0AIA0ADAAQAAAAAAAA
anchor AAAAAAAAAL4AAABA6wEAAEDXAQAAQP8BAAAAfQAAAAAoAAAAACgAAACAvgIAYND/Bwn0AiiAH7QCKIAesAAoAA7gAShAC8AHKNADQB8o9AEAvX1+AADg/wsAAABpAAAAAAAAAA
aperture AAAAAAAAkP8GAAD9un8AQB889AHQAh6AB/BCW1UP9IP//x9426qrLiz+AA84LHwALTgseAA9OCzwAL84uOqq5y30///CH/BV5YEP0AK0gAdAHzz0AQD9rn8AAJD/BgAAAAAAAA
archive AAAAAABQVVVVBfz///8/bFVVVTktAAAAeG1VVVV5/P///z/gqqqqC+ABAEAL4EGqQQvgQapBC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvQVlWVB4D///8CAFVVVQAAAAAAAA
arrow-down AAAAAAAAAAAAAAAAAAAAAAAUAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAQAIogAFACyjgAQAtKHgAALQoHgAA0L4HAACA/wIAAAB9AAAAABQAAAAAAAAAAAAAAAAAAAAAAA
arrow-down-left AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAYADgAACwALgAALIALAAAs4AIAACy4AAAALC4AAACsCwAAAPwCAAAA/KoaAAD8/z8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
arrow-down-narrow-wide AAAAAAAAAAAAAAAUqQEAACz+BwAALFQAAAAsVAUAACz+vwAALKlqAAAsAAAAACypqgoALKmqCgAsAAAAECwFAAC0bA8AAND+BwAAgP8BAAAAfgAAAAAUAAAAAAAAAAAAAAAAAA
arrow-down-right AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAoACQAALgAOAAA4AI4AACACzgAAAAuOAAAALg4AAAA4DoAAACAPwAApKo/AAD8/z8AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
arrow-down-up AAAAAAAAAAAAAAAUABQAACwAfQAALED/AQAs0L8HACzwOR4ALFA4BAAsADgAACwAOAAALAA4AAAsADgAECwFOAC0bA84AND+BzgAgP8BOAAAfgA4AAAUABQAAAAAAAAAAAAAAA
arrow-down-wide-narrow AAAAAAAAAAAAAAAUqaoGACz+/x8ALFRVAQAsVAUAACz+vwAALKlqAAAsAAAAACypAgAALKkCAAAsAAAAECwFAAC0bA8AAND+BwAAgP8BAAAAfgAAAAAUAAAAAAAAAAAAAAAAAA
arrow-left AAAAAAAAAAAAAAAAAAAAAAAUAAAAAC0AAACACwAAAOACAAAAuAAAAAAuAAAAQL+qqgFAv6qqAQAuAAAAALgAAAAA0AIAAABACwAAAAAtAAAAABQAAAAAAAAAAAAAAAAAAAAAAA
arrow-right AAAAAAAAAAAAAAAAAAAAAAAUAAAAAHgAAAAA4AIAAACACwAAAAAuAAAAAHgAQKqq/gFAqqr+AQAAAHgAAAAALgAAAIAHAAAA4AEAAAB4AAAAABQAAAAAAAAAAAAAAAAAAAAAAA
arrow-up AAAAAAAAAAAAAAAAAAAAAAAUAAAAAL4AAACA/wIAAOC+BwAAtCgeAAAtKHgAQAso4AFAAiiAAQAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAABQAAAAAAAAAAAAAAAAAAAAAAA
arrow-up-left AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD8/z8AAPyqGgAA/AIAAACsCwAAACwuAAAALLgAAAAs4AIAACyACwAALAAuAAAYADgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
arrow-up-narrow-wide AAAAAAAAAAAAAAAUAAAAAH4AAACA/wEAAOD+BwAAtGwPAAAQLAUAAAAsAAAAACypAgAALKkCAAAsAAAAACypagAALP6/AAAsVBUAACxQVQEALP7/HwAUqaoGAAAAAAAAAAAAAA
arrow-up-right AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD4/z8AAKSqPwAAAIA/AAAA4DoAAAC4OAAAAC44AACACzgAAOACOAAAuAA4AAAsACQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
at-sign AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdED/Dh040OsPLCzwAB84LLAAHjgssAAeOCzwAB84ONDrvy50QP/1C/AAAAAA0AIAAABAHwC0AAD9qn8AAJD/BgAAAAAAAA
award AAAAAAAAgP8CAADwqg8AAHwAPQAAHQB0AAAOALAAAA4AoAAADgCwAAAeALQAADwAPAAA9FUfAADw/w8AALBVDgAAdAAdAAB0AB0AADh9LAAAuP8uAAD8gj8AALgALgAAAAAAAA
axe AAAAAAAAABAAAAAA/QAAAEDvAwAAwEcPAADQAj0AAMAH9AUAQB/QPwDAfwA5APDxATgAfPADLQAfvEcPwAdf6wfwwQe/AHjwAQAALHwAAAB8HwAAAPQHAAAAQAAAAAAAAAAAAA
ban AAAAAAAAkP8GAAD9qn8AQB8A9AHQCwCAB/AuAAAPdLgAAB044AIALCyACwA4LAAuADgsALgAOCwA4AI4OACACyx0AAAuHfAAALgP0AIA4AdAHwD0AQD9qn8AAJD/BgAAAAAAAA
banknote AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCriqqqovLAAAADgtABQAeC0A/wB4LUrXoXgtSteheC0A/wB4LQAUAHgsAAAAOLiqqqouoKqqqgoAAAAAAAAAAAAAAAAAAAAAAAAAAA
battery AAAAAAAAAAAAAAAAAAAAAAAAAACgqqoqALiqqr4ALAAAsAAtAACgEC0AAKA0LQAAoHgtAACgeC0AAKA0LQAAoBAsAACwALiqqn4AoKqqGgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
battery-charging AAAAAAAAAAAAAAAAAAAAAAAAAACgGkAqALgaTr4ALEALsAAtgAOgEC3QAqA0LfAroHgtoC+geC0AD6A0LUAHoBAswAKwALjSob4AoAKgGgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
battery-full AAAAAAAAAAAAAAAAAAAAAAAAAACgqqoqALiqqr4ALAAAsAAtBUGgEC1Kw6E0LYrXongtiteieC1Kw6E0LQVBoBAsAACwALiqqn4AoKqqGgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
battery-low AAAAAAAAAAAAAAAAAAAAAAAAAACgqqoqALiqqr4ALAAAsAAtBQCgEC0KAKA0LQoAoHgtCgCgeC0KAKA0LQUAoBAsAACwALiqqn4AoKqqGgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
battery-medium AAAAAAAAAAAAAAAAAAAAAAAAAACgqqoqALiqqr4ALAAAsAAtBQGgEC1KA6A0LYoHoHgtigegeC1KA6A0LQUBoBAsAACwALiqqn4AoKqqGgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
beaker AAAAAABAVVVVAcD///8DQF9V9QEACgCgAAAKAKAAAAoAoAAACgCgAAAKAKAAAAoAoAAAXlW1AAD+/78AAK6qugAACgCgAAAKAKAAAAoAoAAAXlW1AAD9/38AAFBVBQAAAAAAAA
bell AAAAAAAAgP8CAADwqg8AAHwAPQAAHQB0AAAOALAAAA4AoAAACwDgAAALAOAAQAsA4AGABwDQAtACAIAH8AAAAA/0qqqqH+D///8LAAAAAAAAAEEAAABA6wEAAAC+AAAAAAAAAA
bell-off AAAAAAAsgP8CALjgqg8A4EIAPQCACwB0AAAuALAAAL4AoAAA6wLgAACLC+AAQAsu0AGAB7jAAtAC4IID8ACACwH0qqovAOD//78AAAAA4AIAAEGACwBA6wEuAAC+ADgAAAAAAA
bitcoin AAAAAAAAAAUAAABAiwIAAPDvAwAAkP8LAACAQy4AAIADeAAAwAJ0AADAAjgAANCvLgAA0PoLAADgQA8AAOAAHQAAsAAdAAC6AA8AAP7/BwAAeL4BAAAkHQAAAAAEAAAAAAAAAA
bluetooth AAAAAAAAADgAAAAA+AAAAAD4AwAAAGgPAAAoKD0AALgoLgAA4KoLAACA/wIAAAC+AAAAAL4AAACA/wIAAOCqCwAAuCguAAAsKD0AAABoDwAAAPgDAAAA+AAAAAA4AAAAAAAAAA
bold AAAAAAAAAAAAAACkqgEAAP7/HwAAXlV9AAAKALAAAAoAsAAACgCwAAAKAHgAAK6qLwAArqp+AAAKAOABAAoAwAIACgDAAgAKANABAF5V9QAA/v9/AACkqgUAAAAAAAAAAAAAAA
book AEBVVQBA////A9CrqqoH0AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-open AAAAAABQVQBVAfT/1/8fbFX/VTksADwAOC0AKAB4LQAoAHgtACgAeC0AKAB4LQAoAHgtACgAeC0AKAB4LQAoAHgtACgAeCwAKAA4+P++/y+Qqv+qBgAAfQAAAAAAAAAAAAAAAA
bookmark AAAAAAAAVFUVAAD///8AgFdV1QKAAwDAAoADAMACgAMAwAKAAwDAAoADAMACgAMAwAKAAwDAAoADAMACgAMAwAKAAwDAAoADacACgJP/xgKA+4LvAkAvAPgBAAUAUAAAAAAAAA
box AAAAAAAAAL4AAADg6wsAAL1BfgCQHwD0BvACAIAP9AsA4B+0fgC9HnT0lh8ddID/Ah10ADwAHXQAKAAddAAoAB10ACgAHfACKIAPkB8o9AYAvWl+AADg/wsAAAC+AAAAAAAAAA
briefcase AAAUAAAA0P8HAADwqg8AALAADgCg/qq/Crj+qr8uLLQAHjgttAAeeC20AB54LbQAHngttAAeeC20AB54LbQAHngttAAeeCy0AB44bLVVXjn4////L5CqqqoGAAAAAAAAAAAAAA
calendar AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
camera AAAAAAAAAAAAAABAqgEAAOD/CwAAtFUeAOQ/APwbvBoApD4sABQAOC1A/wF4LcDXA3gt0EEHeC3QQQd4LYDrA3gtAL4AeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
camera-off AAAAAAAsAAAAALhAqgEA4IL/CwCAC1UeAOQvAPwbvLoApD4s4AIAOC2ACwB4LcAvAHgt0LkAeC3Q4gJ4LcDrC3gtAL4uNCwAALgQbFVV5QL4////C1CqqqouAAAAADgAAAAAAA
cast AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4HAAAAHgEAAAAeAAAAAB4aAAAAHj4BwAAeEAvAAB4FLgAAHi84AEAeODDAgA4QIcDVTkci8P/LwQFQaoGAAAAAAAAAAAAAA
chart-column-decreasing AAAAAAAQAAAAAHQAAAAAdGAAAAB0sAAAAHS0AAAAdLQQAAB0tLAAAHS0sAAAdLSwAAB0tLAAAHS0sKAAdLSwoAB0tLCgAHRwcKAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-no-axes-column AAAAAAAAAAAAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoQAAAACjAAgAAKMACAAAowAIAACjAAgABKMACgAMowAKAAyjAAoADKMACgAMowAKAAyjAAoADKMACAAEAQAAAAAAAAA
chart-no-axes-column-decreasing AAAAAAAAAQAAAIADAAAAgAMAAACAAwAAAIADAAAAgAMAAACAAygAAIADKAAAgAMoAACAAygAAIADKEAAgAMowAKAAyjAAoADKMACgAMowAKAAyjAAoADKMACAAEAQAAAAAAAAA
chart-no-axes-column-increasing AAAAAAAAAABAAAAAAMACAAAAwAIAAADAAgAAAMACAAAAwAIAACjAAgAAKMACAAAowAIAACjAAgABKMACgAMowAKAAyjAAoADKMACgAMowAKAAyjAAoADKMACAAEAQAAAAAAAAA
chart-pie AAAAAAAAEPQGAAB9uH8AQB8o9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAC4qj4sAKSqGiwAAAAAOAAAAAR0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
check AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABgAAAMAHAAAA8AEAAAB8AAAAAB8AkADABwDQA/ABAEAPfAAAAH0fAAAA9AcAAADQAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevron-down AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHgC0AAB9AH0AAPRBHwAA0NcHAABA/wEAAAB9AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevron-left AAAAAAAAAAAAAAAAAAAAAAAAAAAAAEACAAAA0AMAAAD0AQAAAH0AAABAHwAAAMAHAAAAwAcAAABAHwAAAAB9AAAAAPQBAAAA0AMAAABAAgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevron-right AAAAAAAAAAAAAAAAAAAAAAAAAAAAgAEAAADABwAAAEAfAAAAAH0AAAAA9AEAAADQAwAAANADAAAA9AEAAAB9AAAAQB8AAADABwAAAIABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevron-up AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAH0AAABA/wEAANDXBwAA9EEfAAB9AH0AAB4AtAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevrons-down AAAAAAAAAAAAAAAAAAAAAAAAAAAAGAAkAAC4AC4AAOCCCwAAgOsCAAAAvgAAAAAoAAAAKAA4AAC4AC4AAOCCCwAAgOsCAAAAvgAAAAAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevrons-left AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACqAAAIALeAAA4AIeAAC4gAsAAC7gAgAALuACAAC4gAsAAOACHgAAgAt4AAAADqAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevrons-right AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKoAAAAC3gAgAAtIALAADgAi4AAIALuAAAgAu4AADgAi4AALSACwAALeACAAAKsAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevrons-up AAAAAAAAAAAAAAAAAAAAAAAAAAAAACgAAAAAvgAAAIDrAgAA4IILAAC4AC4AACwAOAAAACgAAAAAvgAAAIDrAgAA4IILAAB4AC0AABgAJAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LAAAADgsAAAAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-alert AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LAAoADgsACgAOCwAAAA4OAAUACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-arrow-down AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LGAoCTgs8GkPOCzA/wM4OAD/ACx0ADwAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-arrow-left AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAsAB04AB8ALCzABwA4LPCrCjgs8KsKOCzABwA4OAAfACx0ACwAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-arrow-right AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAA4AB04APQALCwA0AM4LKDqDzgsoOoPOCwA0AM4OAD0ACx0ADgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-arrow-up AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAA8AB04AP8ALCzA/wM4LPBpDzgsYCgJOCwAKAA4OAAoACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-check-big AAAAAAAAkP8GAAD9qj8QQB8AFDzQAgAAH/AAAMAHdAAA8AE4AAB8FCyAAB84LNDDBzgsQP8BOCwAfQA4OAAUACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-divide AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ABQALCwAAAA4LKCqCjgsoKoKOCwAAAA4OAAUACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-minus AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LKCqCjgsoKoKOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-pause AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdABBAB04QMMBLCyA1wI4LIDXAjgsgNcCOCyA1wI4OEDDASx0AEEAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-play AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdMALAB040L4ALCzQ5Qc4LNBBDzgs0EEPOCzQ5Qc4ONC+ACx0wAsAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-plus AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LKC+CjgsoL4KOCwAKAA4OAAoACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-question-mark AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAvgAPdMDrAx040EEHLCyAgAc4LADgAjgsALgAOCwAFAA4OAAAACx0ABQAHfAAKAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-stop AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdABVAB04wP8DLCzQlgc4LNBBBzgs0EEHOCzQlgc4OMD/Ayx0AFUAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-x AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040IIHLCyA6wI4LAC+ADgsAL4AOCyA6wI4ONCCByx0QAABHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clipboard AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvQAQBAB9CqqqoHgP///wIAUFUFAA
clipboard-list AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAQAvgAQBAC+BhpEoL4HH4TwvgAQBAC+ABAEAL4BGkRgvgcfhPC+ABUEEL4AEAQAvQAQBAB9CqqqoHgP///wIAUFUFAA
clock AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAB4ADgsAPgCOCwAkA84OAAABSx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
cloud AAAAAAAAAAAAAAAAAAAAAKQGAABA/38AANAH9AEA9ADABwB4AEBrACwAAP4HLAAAVB8sAAAAPCwAAAA4eAAAADj0AAAAPNAHAAAeQP///wsApKqqAQAAAAAAAAAAAAAAAAAAAA
cloud-download AAAAAAAAAAAAAACQAQAAAP4vAADQW/kBAPAB0AMAeABAWwAsAAD+BywAAFQfLAAAACwsACgAODgAKAA4tAAoADjgAigALkCCacILAMD/QwEAQP8BAAAAfQAAAAAAAAAAAAAAAA
cloud-drizzle AAAAAAAAUAEAAAD+LwAA0Fv5AADwAdADAHgAQAsAPAAA/wIsAACpDywAAAAtLAAAADg4AAAAOLRwAA044HAUDS1AECgEDwAAKAABAHAADQAAcAANAAAQKAQAAAAoAAAAAAAAAA
cloud-hail AAAAAAAAUAEAAAD+LwAA0Fv5AADwAdADAHgAQAsAPAAA/wIsAACpDywAAAAtLAAAADg4AAAAOLRwAA044LQUHi1AcCgNDwAAKAABAAAoAAAAcAANAAAQFAQAAAAoAAAAAAAAAA
cloud-lightning AAAAAAAAUAEAAAD+LwAAwFv5AQDwAdADAHQAQAsAPAAA/wIsAACpDywAAAAtLABgADg4AHQAOLQAPAA44AIeAC2AS6+RDwBF/+ECAACwAAAAAHgAAAAALQAAAAAOAAAAAAAAAA
cloud-off AAAAAAAsAAAAALgAAAAA4AIFAACAC34AANAv9AEA9LjABwB44EJrACyAC/4HLAAuVB8sALgAPCwA4AI4eACACzjwAAAuONAHALgAQP///wIApKqqCwAAAAAuAAAAADgAAAAAAA
cloud-rain AAAAAAAAUAEAAAD+LwAA0Fv5AADwAdADAHgAQAsAPAAA/wIsAACpDywAAAAtLAAAADg4AAAAOLRwAA044LQUHi1AtCgeDwC0KB4BALQoHgAAcCgNAAAQKAQAAAAoAAAAAAAAAA
cloud-rain-wind AAAAAAAAUAEAAAD+LwAA0Fv5AADwAdADAHgAQAsAPAAA/wIsAACpDywAAAAtLAAAADg40AEoOLTgECw44LA4HS1AeC0PDwAsXgcBAB2LAwAATscCAADFQwAAAMABAAAAAAAAAA
cloud-snow AAAAAAAAUAEAAAD+LwAA0Fv5AADwAdADAHgAQAsAPAAA/wIsAACpDywAAAAtLAAAADg4AAAAOLQQAAQ44HAADS1AEBQEDwAAKAABAHAADQAAYAAJAAAAKAAAAAAAAAAAAAAAAA
cloud-upload AAAAAAAAAAAAAACQAQAAQP4vAADQW/kBAPAB0AMAeABAWwAsAAD+BywAAFQfLAAAACwsACgAODgAvgA4tID/Ajjg0mkHLkACKMALAAAoQAEAACgAAAAAKAAAAAAAAAAAAAAAAA
clover AAAAAAAAQEEBAADg/wsAALh9LgAALAA4AIAvAPgC4LoArgu04IILHnSA6wId8AC+AA/wAL4AD3SA6wIdsOCCCx7gvgCuC4AvAPgCgC8AOADgun0uALjg/wsALEBBAQAAAAAAAA
code AAAAAAAAAAAAAAAAAAAAAAAAAAAAYAAJAAB8AD0AAB8A9ADABwDQA/ABAEAPfAAAAD18AAAAPfABAEAPwAcA0AMAHwD0AAB8AD0AAGAACQAAAAAAAAAAAAAAAAAAAAAAAAAAAA
codepen AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAoBsAAAC9ugAAAA/QAgBAA4ADAIACAAcAgAIABwCAA0AHAEALwAIAAG/1AQDg9m8AAPhBAQAAvgAAAIAvAAAAwAsAAABAAQAAAA
codesandbox AAAAAAAAAFUFAADg/78AAL0F5AdAHwBALtACAAB4sAAAAOA4AFABwCwA0AdAHQBAHwAOAAB9AAqkqvoBC/T//wMKUFX5AQ4AAH0AHQBAHwAsANAHgHgAAADA8AAAAODQAwAAeA
coffee AAAAAAAASsMBAACK1wIAAErDAQAAAAAAAABVVQUA8P///we0qqq+H3QAADg8dAAAODh0AAA4OHQAADg8dAAAuB90AAD4B3QAADgAsAAALADgVlUfAID//wcAAFRVAAAAAAAAAA
coins AAAAAAAAANC/AQAA+OoHAAAuAB8AAAsKLABABx84AIAHHjgAQAceOIBPCw084AYeAB60ALyVCzwZ4P8CLD5AGQAstAAAACzg0QAAOIDgAAD0ALgAANCrLwAAQP4HAAAAAAAAAA
columns-2 AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB20VX1VHuD///8LQFVVVQEAAAAAAA
columns-3 AAAAAABAVVVVAeD///8LtOWWWx500EEHHXTQQQcddNBBBx100EEHHXTQQQcddNBBBx100EEHHXTQQQcddNBBBx100EEHHXTQQQcddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
command AAAAAAAABQBQANB/AP0H8PUAXw900EEHHXTQQQcd8OWWWw/Q////BwDlllsAANBBBwAA0EEHAADlllsA0P///wfw5ZZbD3TQQQcddNBBBx3w9QBfD9B/AP0HAAUAUAAAAAAAAA
compass AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAQPdACQHx04AP4PLCyAGws4LMBCBzgs0IEDOCzg5AI4OPC/ACx09AYAHfAQAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
contact AAAAAABAtVVeAeD///8LtLVVXh50AAAAHXQAvgAddIDrAh100IIHHXTQQQcddMCCAx10QP8BHXQAaQAddAAAAB10kKoGHXT4/y8ddCwAOB20bVV5HuD///8LQFVVVQEAAAAAAA
contrast AAAAAAAAkP8GAAD9qn8AQB8A9AHQAqiBB/AA+AsPdAAoLh04ACh4LCwAKLA4LAAosDgsACiwOCwAKLA4OAAoeCx0ACguHfAA+AsP0AKogQdAHwD0AQD9qn8AAJD/BgAAAAAAAA
copy AFUVAAD0//8HALyqqg8ALQAADQAtAAAAAC0AVFUALdD//x8t8KqqPi20AAB4LbQAAHgttAAAeC20AAB4fLQAAHj0tAAAeAC0AAB4ALQAAHgAtAAAeADwqqo+AND//x8AAFVVAQ
copyleft AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdED/AR04wOsHLCxAAA84LAAADjgsAAAOOCxAAA84OMDrByx0QP8BHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
copyright AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdED/AR040OsHLCzwAAI4LLAAADgssAAAOCzwAAI4ONDrByx0QP8BHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
corner-down-left AAAAAAAAAAAAAAAAAAABAAAAAAcAAABACwAAAEALAAAAQAsAQABACwDgAUALAHgAQAcALgCAB4BbVeUC0P//vwCAW1UFAAAuAAAAAHgAAAAA4AEAAABAAAAAAAAAAAAAAAAAAA
corner-down-right AAAAAAAAAAAAAEAAAAAA0AAAAADgAQAAAOABAAAA4AEAAADgAQABAOABQAsA0AEALQDQAgC4AIBbVeUCAP7//wcAUFXlAgAAALgAAAAALQAAAEALAAAAAAEAAAAAAAAAAAAAAA
corner-left-down AAAAAAAAAAAAAAAAlKoBAAD+/wcAgFtVAADAAgAAANABAAAA0AEAAADQAQAAANABAAAA0AEAAEDQQQAA0NHRAQCA27kAAADuLgAAAPgLAAAA4AIAAABAAAAAAAAAAAAAAAAAAA
corner-left-up AAAAAAAAAAAAAABAAAAAAOACAAAA+AsAAADuLgAAgNu5AADQ0dEBAEDQQQAAANABAAAA0AEAAADQAQAAANABAAAA0AEAAADAAgAAAIBbVQAAAP7/BwAAlKoBAAAAAAAAAAAAAA
corner-right-down AAAAAAAAAAAAAECqFgAA0P+/AAAAVeUCAAAAgAMAAABABwAAAEAHAAAAQAcAAABABwAAAEAHAAAAQQcBAEBHRwcAAG7nAgAAuLsAAADgLwAAAIALAAAAAAEAAAAAAAAAAAAAAA
corner-right-up AAAAAAAAAAAAAAAAAAEAAACACwAAAOAvAAAAuLsAAABu5wIAQEdHBwAAQQcBAABABwAAAEAHAAAAQAcAAABABwAAAEAHAAAAgAMAAFXlAgDQ/78AAECqFgAAAAAAAAAAAAAAAA
corner-up-left AAAAAAAAAAAAAABAAAAAAOABAAAAeAAAAAAuAAAAgFtVBQDQ//+/AIBbVeUCAC4AgAcAeABABwDgAUALAEAAQAsAAABACwAAAEALAAAAQAsAAAAABwAAAAABAAAAAAAAAAAAAA
corner-up-right AAAAAAAAAAAAAAAAAAEAAABACwAAAAAtAAAAALgAAFBV5QIA/v//B4BbVeUC0AIAuADQAQAtAOABQAsA4AEAAQDgAQAAAOABAAAA4AEAAADQAAAAAEAAAAAAAAAAAAAAAAAAAA
cpu AAAAAAAALCg4AAC9vn4AwP///wPQVVVVB/wBVUA/+OH/Sy/gsapOC+C1AF4L+LUAXi/4tQBeL+C1AF4L4LGqTgv44f9LL/wBVUA/0FVVVQfA////AwC9vn4AACwoOAAAAAAAAA
credit-card AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHitqqqqev3///9/bVVVVXktBAAAeC1+AAB4LRkAAHgtAAAAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
crop AAAAAAAACgAAAAAKAAAAAAoAAACor6oqAKivqn4AAAoAsAAACgCgAAAKAKAAAAoAoAAACgCgAAAKAKAAAAoAoAAADgCgAAC9qvoqAKSq+ioAAACgAAAAAKAAAAAAoAAAAAAAAA
crosshair AAAAAAAAkP8GAAD9vn8AQB8o9AHQAiiAB/AAKAAPdAAAAB04AAAALCwAAAA4vAoAoD68CgCgPiwAAAA4OAAAACx0AAAAHfAAKAAP0AIogAdAHyj0AQD9vn8AAJD/BgAAAAAAAA
database AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAddAAAAB20AQBAHvRvVfkfdP7/vx10QFUBHXQAAAAddAAAAB30AQBAH9CvqvoHAPn/bwAAAAAAAA
delete AAAAAAAAAAAAAAAAAAAAAECqqgYA4P//LwB8AAA4QB8AAHjQB3i0ePQB9H14PADQH3g8ANAfePQB9H140Ad4tHhAHwAAeAB8AAA4AOD//y8AQKqqBgAAAAAAAAAAAAAAAAAAAA
disc AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04ABQALCwA/wA4LEDXATgsQNcBOCwA/wA4OAAUACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
divide AAAAAAAAAAAAAAAAAAAAAAAoAAAAAL4AAAAAvgAAAAAoAAAAAAAAAAAAAAAAQKqqqgFAqqqqAQAAAAAAAAAAAAAAACgAAAAAvgAAAAC+AAAAACgAAAAAAAAAAAAAAAAAAAAAAA
dollar-sign AAAAAAAAAAAAAAAAKAAAAJC+GgAA+P8/AAAtKAAAAA4oAAAADigAAAAeKAAAAPy+CgAAoL4/AAAAKLQAAAAosAAAACiwAAAAKHgAAP7/LwAAqb4GAAAAKAAAAAAAAAAAAAAAAA
download AAAAAAAAAAAAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAFCgUAAB8KD0AAPRpHwAA0P8HABBA/wEEdAB9AB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
dribbble AAAAAAAAAAAAAAAApL8BAED+/y8A4P///wD4////AP3///9A/////4D/f9X/wP8f9P/Q/wf9/+D/Af7/4L8AAIDgfwAAgOD/Aarq0P8H/f/Q/x/0/4D/f+D/QP////8A/v///w
droplet AAAAAAAAAAAAAAAAPAAAAAA8AAAAAL4AAABA6wEAAMDDAwAA9EEfAAB8AD0AAB4AtABACwDgAYADAMACgAMAwAKAAwDAAkAHANABAA8A8AAAfQB9AAD0qh8AAJD/BgAAAAAAAA
droplets AAAAAAAAAEAAAAAA0AEAAATQAgAALPAHAAA9tAsAQL8QLQDQ1wK4APBBC+ACdAAOgAd0AA4AD7AACwAd4NYHAB2A/wEAHQAVAAAOAAAAQAsA0ALQAwCAr/oBAAD5LwAAAAAAAA
ellipsis AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEACKIAB0Au+4AfQC77gB0ACKIABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
ellipsis-vertical AAAAAAAAAAAAAAAAFAAAAAB9AAAAAL4AAAAAKAAAAAAAAAAAAAAAAAAAKAAAAAC+AAAAAL4AAAAAKAAAAAAAAAAAAAAAAAAAKAAAAAC+AAAAAH0AAAAAFAAAAAAAAAAAAAAAAA
euro AAAAAAAAAAAAAAAAlAUAAED+fwAA0Fv5AQC0AIABADwAAABArqoGAND//w8AAF9VAQAAXxUAAND/vwAAQK5qAAAAPAAAAAC0AIABANBb+QEAQP5vAAAAlAUAAAAAAAAAAAAAAA
external-link AAAAAAAAAABVBQAAQP8fAAAA1R+QqgrgH/CqCrgddAAALh10AIALHXQA4AIEdAC4AAB0AC6gAHRAC6AAdAABoAB0AACgAHQAAKAAdAAAoAC0VVW1AOD//38AQFVVBQAAAAAAAA
eye AAAAAAAAAAAAAAAAAAAAAECqAQAA+P8vAEBvAPkB0AcU0AfwQf9BD3jA1wMtLNBBBzgs0EEHOHjA1wMt8EH/QQ/QBxTQB0BvAPkBAPj/LwAAQKoBAAAAAAAAAAAAAAAAAAAAAA
eye-off AAAAAAAsAAAAALgAAAAA4AKpAQCAC/4vAEAvAPkB0LsA0Afw4QJAD3jACwAtLNAvADgs0LkAOHjA9wIt8EH/Cw7QBxQuAEBvAL0AAPj/7wIAQKqBCwAAAAAuAAAAADgAAAAAAA
facebook AAAAAAAAAAAAAAAAAAAAAAAAAAAAQKoGAABkACkAAAYAkACAAQAAApAAAAAJIAAAAAggAAAAFCQoKCgUFHx8fSAkKCgoFCAAAAAUIAAAAAiQAAAACYABAAACAAYAkAAAZAApAA
fast-forward AAAAAAAAAAAAAFABUAEA+Af0CwBsH3guAC18KLgALfAp4AItwC+ACy0ALwAuLQAsADgtACwAOC0ALwAuLcAvgAst8CngAi18KLgAbB94LgD4B/QLAFABUAEAAAAAAAAAAAAAAA
feather AAAAAAAAANC/AQAA+OoHAAAuAB8AgAsALADgAgA4ALgADjgALoALOEAL4AI8gAO4AB6AAy6AC4CDX+UCgOP/vwCAu1UuAIAvgAsAgP//AgDgqmoAALgAAAAALAAAAAAAAAAAAA
figma AAAAAAAAAAAAAAAAAAAAAAAUAAAAkP8GAAD0/y8AAP2WvwAAfwD4AUAfAPACgA8A4APAC2jQB8ALaNAHgA8A4ANALwD0AgC/AP0BAP3rfwAA9P8fAABAvgIAAAAAAAAAAKoAAA
file AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-check AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAUBHC+BB0EML4NH2QAvggT9AC+ABDkAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-check-corner AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBAC+ABAAAH4AEAAAHgAQAAAOABAAAG4AEAwAfgAcDyAdCqgn8AgP8HHgAAVAAAAA
file-code AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AFBQAvggcNCC+DhgksL4PEATwvg4YJLC+CBw0IL4AFBQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-digit AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAuQAABACwAAAEALUAEZQAv4Ry9AC2wLLEALLAooQAstCihAC7wLfZAH9EL/4QIAABQAAA
file-input AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL0IABQAsAwAdAC0CVH0AL0P8vQAtAlR9ACwDAB0AL0IABQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-minus AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBAC+BBVUEL4NH/RwvgQVVBC+ABAEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-minus-corner AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBAC+ABAAAH4AEAAAHgAQAAAOABgKoG4AGAqgbgAQAAANCqqmoAgP//vwAAUFUVAA
file-output AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAACpC4AAAEALABgAQAsAHgBAC4BbBUAL0P8vQAuAWwVACwAeAEALABgAQAtAAABAC9CqqqoHgP///wIAVFUFAA
file-plus AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEoQAvgAShAC+BBfUEL4NH/RwvgQX1BC+ABKEAL4AEoQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-plus-corner AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBAC+ABAAAH4AEAFADgAQA4AOABADgA4AHA/wfgAYC+BtCqBjgAgP8fOAAAVAEAAA
file-search AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEqQAvggf9AC+DR0kEL4NHRQQvgwftBC+AB7kML4AFAQgvgAQBAC9CqqqoHgP///wIAUFUFAA
file-text AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4FHB/wfg8QOpC+BRAUAL4AEAQAvg8f9PC+ChqkoL4AEAQAvgoapKC+Dx/08L4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-x AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4EEBQQvgwddDC+BB/0EL4AF9QAvgQf9BC+DB10ML4EFBQQvgAQBAC9CqqqoHgP///wIAUFUFAA
file-x-corner AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBAC+ABAAAG4AEAAADgAQACBuABQI8H4AEA/QHgAQD8ANCqBu4DgP9PRwcAVAEAAA
files AABQAAAAQP8fAADAqn8AANBB9wEA0EHHB9DSQVcP8NJB/x900AGpHnTQAQAddNABAB100AEAHXTQAQAddNABAB10wKuqD3RA//8HdAAAAAB0AAABALCqqgMA0P//AQAAVAUAAA
film AAAAAABAVVVVAeD///8LtG1VeR50LAA4HbQuALge9C8A+B90LAA4HXQsADgd9L6qvh/0vqq+H3QsADgddCwAOB30LwD4H7QuALgedCwAOB20bVV5HuD///8LQFVVVQEAAAAAAA
flag AAAAAABA/gtAANCrv+oH0AHkvwfgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+D+G0AL4Ku/6gfgAeS/AeABAAAA4AEAAADgAQAAAOABAAAA0AAAAAAAAAAAAA
flame AAAAAAAAAAAAAAAAPQAAAAB/AAAAgLcAAADA4gEAAMDDAwAAgEcfAAAACz0AAAoOtABADw7gAYD/C8ACgOcCwAKAAwDAAkAHANABAA8A8AAAfQB9AAD0qh8AAJD/BgAAAAAAAA
flashlight AFBVBQAA/f9/AACuqroAAAoAoAAArqq6AACuqroAAA4AsAAALQB4AAB4AC0AAHQAHQAAtCgeAAC0KB4AALQUHgAAtAAeAAC0AB4AALQAHgAAtAAeAADwqg8AAND/BwAAAFUAAA
flashlight-off AEBVAQAs9P9/ALiQqroA4AIAoACAC6i6AAAvqLoAAL4AsAAA/QJ4AAD4Cy0AAHQuCAAAtLwAAAC0+AIAALSUCwAAtAAuAAC0AL4AALQA7gIAtACOCwDwqg8uAND/BzgAAFUAAA
flask-conical AABVAAAA4P8LAACQ6wYAAIDXAgAAgNcCAACA1wIAAIDDAgAAgMMCAADQQQcAAPAADwAAdAAdAAB8VT0AAP7/vwAAW1XlAIAHANAC0AIAgAfQAQBAB9CqqqoHgP///wIAUFUFAA
flask-round AABVAAAA4P8LAACQ6wYAAIDXAgAAgNcCAACA1wIAAJDDBgAA9IIfAAB9AH0AAA8A8ABABwDQAYBXVdUCgP///wKAV1XVAkAHANABAA8A8AAAfQB9AAD0qh8AAJD/BgAAAAAAAA
folder AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-minus AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtAAAAeC0AAAB4LQAAAHgt0P8HeC2AqgJ4LQAAAHgtAAAAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-plus AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtABQAeC0AKAB4LQAoAHgt0P8HeC2AvgJ4LQAoAHgtACgAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
framer AAAAAAAAAAAAAAAEAAAAAB0AAAAAfwAAAAD9AQAAAPQHABAA0B8AeAAAfwD4AAD8AfgAAPAH/gAAAID/AABQ4f8AAPj/vwAA8P8vAADA/wsAAAD/RwAAgP/HAADQ9ssAALTAxw
frown AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040EEHLCzQQQc4LAAAADgsAAAAOCwAFAA4OID/Aix00JYHHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
funnel AAAAAABQVVVVBfz///8/fFVVVT24AAAALuABAEALgAcA0AIAHwD0AAB8AD0AAPQAHwAA0IMHAACAwwIAAIDXAgAAgNcCAACA1wIAAIDXAgAAQNcCAABA7wEAAAD5AAAAAAAAAA
funnel-plus AAAAAABQVVVAAPz//8ACfFVVwAK4AADpK+ABAOkrgAcAwAIAHwDAAgB8AEQAAPQADwAA0IIHAACAwwIAAIDXAgAAgNcCAACA1wIAAIDXAgAAQNcCAABA7wEAAAD5AAAAAAAAAA
gamepad AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCriqqqovLAAAADgtEAAAeC1wAFB4Lf4CoHgt/kIHeC1wAAJ4LRAAAHgsAAAAOLiqqqouoKqqqgoAAAAAAAAAAAAAAAAAAAAAAAAAAA
gamepad-2 AAAAAAAAAAAAAAAAAAAAAKqqqgDQ////B/ABAEAPdBAAAB04cABQLDj5AqAsLP4DAjgssAACOCxgAAA4LECqATgs4P8LOHy4VS489B8A9B+QBgCQBgAAAAAAAAAAAAAAAAAAAA
gavel AAAAAAAAANABAAAA9AIAAAC9CwAAQA8uAADQA7gAAPAC4AIAkAuAGwBALwA+ANC7AB8A9OHCBwB99PsBQB99fgDQRx8dAPTRBwAAfPQBAAAsfQAAALwfAAAA9AcAAAAAAAAAAA
gift AAAAAAAA/kG/AEDr1+sBgAP/wAKAB33QAuD///8LtKq+qh50ACgAHbSqvqoe4P///wvgAShAC+ABKEAL4AEoQAvgAShAC+ABKEAL4AEoQAvQVn2VB4D///8CAFVVVQAAAAAAAA
git-branch AAAAAAAAAABQAAAKAP0HAAoAXw8ACqQHHQBK/gcdANoLXw8A/gH9BwB+AFAAAC4AAAAADgAAAAAPAAAA0H8AAADw9QAAAHTQAQAAdNABAADw9QAAANB/AAAAAAUAAAAAAAAAAA
git-commit-horizontal AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUAAAAQP8BAADA1wMAoPpBrwqg+kGvCgDA1wMAAED/AQAAABQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
git-merge AAAAAAAABQAAANB/AAAA8PUAAAB00AEAAHTQAQAA8PUAAADQfwAAAAAPAAAAAA4AAAAALgAAAAB+AFAAAP4B/QcA2gtfDwBK/gcdAAqkBx0ACgBfDwAKAP0HAAAAUAAAAAAAAA
git-pull-request AAAAAAAABQAAANB/AAAA8PUAAAB00KEqAHTQob4A8PUAsADQfwCgAAAPAKAAAAoAoAAACgCgAAAKAPAAAAoA/QcACgBfDwAKQAcdAApABx0ACgBfDwAKAP0HAAAAUAAAAAAAAA
github AAAAAAAAAAAAAACg/xsAAL6WvgCAGwDgB/ABAAAfeAAAADwdAAAAsA8AAADgBwAAAMADAAAAgAMAAACAAgAAAIADAAAAgAMAAACABwAAAMALAAAA0A4AAADgLAAAAHS0AAAALQ
gitlab AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEALAAAAgC8AAADgPwAAAPQfAAAA+AsAAAD+A0AAQP8B4AKAvwD4C+A/APw/9B8A4P/9CwCA//8DAAD+/wEAAPS/AAAA0D8AAA
globe AAAAAAAAkP8GAAD9/38AQF/r9QHQwsODB/DQQQcPdOAACx04sAAOLCywAA44vPqqrz68+qqvPiywAA44OLAADix04AALHfDQQQcP0MLDgwdAX+v1AQD9/38AAJD/BgAAAAAAAA
grid-3x3 AAAAAABAVVVVAeD///8LtOWWWx500EEHHXTQQQcdtOWWWx70////H7TlllsedNBBBx100EEHHbTlllse9P///x+05ZZbHnTQQQcddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
grip-horizontal AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAwAd90APQC77gB8AHfdADAAAAAAAAAAAAAMAHfdAD0Au+4AfAB33QAwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
grip-vertical AAAAAAAAAAAAAABAAAEAAPDDDwAA8MMPAACQQQYAAAAAAAAAAAAAAACQQQYAAPDDDwAA8MMPAACQQQYAAAAAAAAAAAAAAACQQQYAAPDDDwAA8MMPAABAAAEAAAAAAAAAAAAAAA
hammer AAAAAAAAQFUAAADQ/wcAAIBbLwAAAB64AAAALOABAAAswAIAAC3AAwBAf0AvAND3Cj0A9NF/HwB99PUHQB994AHQRx8AAPTRBwAAfPQBAAAsfQAAALwfAAAA9AcAAAAAAAAAAA
hard-drive AAAAAAAAAAAAAACkqhoAAP///wBAV1XVAcACAIAD4AEAQAewAAAADnQAAAAdvKqqqj68qqqqPi0AAAB4LQUBAHgtSgMAeC0AAAB4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
hard-hat AAAAAAAAAAAAAAAAaQAAAED/AQAA4NcLAAD9138AQJ/X9gHAg9fCA9BBw0EH0AEAQAfgAQBAC+BVVVUL/P///z9sVVVVOS0AAAB4/P///z+kqqqqGgAAAAAAAAAAAAAAAAAAAA
hash AAAAAAAAAAEEAABAAw0AAIADDgAAgAMOAACAAgoAQNVWWwHQ////B0DVVlsBANBBBwAA0EEHAEDllVcB0P///wdA5ZVXAQCggAIAALDAAgAAsMACAABwwAEAABBAAAAAAAAAAA
haze AAAAAAAAABQAAAAAKAAAAAAoAABAAiiAAUALAOABAB4UtAAAQP8BAADQlgcAAPAADwD8sAAOP6hgAAkqAAAAAACoqqqqKvz///8/AAAAAABUVVVVFfz///8/VFVVVRUAAAAAAA
headphones AAAAAAAAAFUAAADg/wsAAL1VfgBAHwD0AcAHANAD4AEAQAuwAAAADrQAAAAddAAAAB10AQBAHfQvAPgftHoArR50tAAeHXS0AB4ddLQAHh20eQBtHuAvAPgLQAUAUAEAAAAAAA
heart AAAAAAAAAAAAAABVAFkAgP/X/wLwVv+RD3gAKAAtLAAAADgsAAAAOCwAAAA4PAAAADx0AAAAHeABAEALwAcA0AMAHwD0AAB8AD0AAOBBCwAAgOsCAAAAvgAAAAAUAAAAAAAAAA
hexagon AAAAAAAAAL4AAADg6wsAAL1BfgCQHwD0BvACAIAPdAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHfACAIAPkB8A9AYAvUF+AADg6wsAAAC+AAAAAAAAAA
highlighter AAAAAAAAAAAAAAAAQAAAAADgAQAAALgAAAAALgAAAIALAAAA0AIAAADQAQAAAPADACQAvA8APQAfPUAPwAf00APwAdD7AHQAwC8AdFX1AQD0/38AAJCqGgAAAAAAAAAAAAAAAA
house AAAAAAAAAL4AAACA6wIAAPCCDwAAfQB9AEAfAPQB0AMAwAe0AAAAHnQAAAAddICqAh100OsHHXTQQQcddNBBBx100EEHHXTQQQcddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
image AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTgAgAddLgLAB10LA4AHXS4CxQddOBCvx10ANDnH3QA9IEfdAB9AB50QB8AHXTQBwAddPQBAB20vVVVHuD///8LQFVVVQEAAAAAAA
inbox AAAAAAAAAAAAAACkqhoAAP///wBAV1XVAcACAIAD0AEAQAewAAAADnQAAAAdvGoAqT69+gCvfi3Qlgd4LYD/AngtAFUAeC0AAAB4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
indian-rupee AAAAAAAAAAAAAACpqmoAAP7/vwAAVPUVAABQ5QUAAP7/vwAAqepqAAAA8AAAAKp+AAAAvhoAAAC4AAAAAOACAAAAgAsAAAAALgAAAAC4AAAAAOABAAAAQAAAAAAAAAAAAAAAAA
info AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ABQALCwAAAA4LAAoADgsACgAOCwAKAA4OAAoACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
instagram AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABQVQAAAPS/CAAA9L84AAD0v/gAAPS/+AAA9L9UAAD0v1UAAPT//wAA9C/9AAD0C/QAAPQT0QAA9DbaAAD0P/4AAPQ//g
italic AAAAAAAAAAAAAAAAqaoBAED//wIAANQXAAAA0AIAAADgAQAAALAAAAAAdAAAAAA4AAAAACwAAAAAHQAAAAAOAAAAQAsAAACABwAAANUXAACA//8BAECqagAAAAAAAAAAAAAAAA
japanese-yen AAAAAAAAAAAAAAAFAFAAAB4AtAAAPQB8AAC0AB4AAOBBCwAAwNcDAABA/wEAAAB9AAAA8P8PAACgvgoAAAAoAAAAoL4KAADw/w8AAAAoAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
key AAAAAAAAAOB/AAAAvPoCAAAegAsAQAsADgBABwAdAEAHAB0AQAcADgAADwALAAB+0AcAgP//AQDgQhoAALgAAAAA/gAAAIDbAwAA4IIHAAD05wIAAGy/AAAABCkAAAAAAAAAAA
languages AAAAAAAAfAAAAAAUAAAAqKqqAQD8//8BAAAADwAAgIcHAABA7wIAAAC9AAAAAP4BJACA2wd8ANBCD70AQAAF2wEAAEDHAgAAwOsHAADQqgsAALAAHgAAdAAsAAAoADQAAAAAAA
layout-grid AAAAAABAVQBVAfD/w/8PtJXDVh50gNcCHXSA1wIddIDXAh20qsOqHvD/gv8PABUAVAAAFQBQAPD/gv8PtKrDqh50gNcCHXSA1wIddIDXAh20lcNWHvD/w/8PQFUAVQEAAAAAAA
library AAAAAAAAAAAAAEAAAAAA0AAAAADgASgJAOABKB0A4HEoLADgtSg4AOC1KHgA4LUodADgtSiwAOC1KOAA4LUo0AHgtSjAAuC1KIAD4LUogAfQcChAB0AQFAABAAAAAAAAAAAAAA
life-buoy AAAAAAAAkP8GAAD9qn8AQB8A9AHQCwDgB/AuALgPdLj/Lh044OsLLCzwAA84LLAADjgssAAOOCzwAA84OODrCyx0uP8uHfAuALgP0AsA4AdAHwD0AQD9qn8AAJD/BgAAAAAAAA
link AAAAAAAAAAAEAAAA0L8AAAD06gMAAC1ACwAACQAOAAAAAR0AAIAHHgAF4AIPgAu4gAfQAi7gAfCAC1AAtNACAAB0QAAAALAAYAAA4AF4AADAmx8AAAD+BwAAAAAAAAAAAAAAAA
link-2 AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAED+Qb8B4KsA6gu0AAAAHjwAAAA8LKCqCjgsoKoKODwAAAA8tAAAAB7gqwDqC0D+Qb8BAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
link-2-off AAAAAAAsAAAAALgAAAAA4AIAAACACwAAAEAvQL8B4LsA6gu04AIAHjyACwA8LKAvADgsoL4AODwA4AI8tACACx3gqwAuBED+AbgAAAAA4AIAAACACwAAAAAuAAAAADgAAAAAAA
linkedin AAAAAAAAAAAAAAAAAAAAAKmqqqpA/////0B/VVX1QC8AAPBALwAA8EAvAADwQC8AAPBAv6qq+kD/////QP////9A/////0D/////QL8AAPxAvwAA/EC/AAD8QL/4AfxAv/gB/A
list AAAAAAAAAAAAAAAAAAAAIKCqqgp08P//HwAAAAAAAAAAAAAAAAAAAAAAAAAAIKCqqgogoKqqCgAAAAAAAAAAAAAAAAAAAAAAAAAAdPD//x8goKqqCgAAAAAAAAAAAAAAAAAAAA
list-indent-decrease AAAAAAAAAAAAAAAAAAAAAACpqgoAAP3/HwAAAAAAAC0AAABAHwAAANAHAAAA8AGpqgrwAamqCtAHAAAAQB8AAAAALQAAAAAAAAAAAAD+/x8AAKmqCgAAAAAAAAAAAAAAAAAAAA
list-indent-increase AAAAAAAAAAAAAAAAAAAAAACpqgoAAP3/HwAAAAAAdAAAAADgAgAAAIALAAAAAB6pqgoAHqmqCoALAAAA4AIAAAB0AAAAAAAAAAAAAAD+/x8AAKmqCgAAAAAAAAAAAAAAAAAAAA
loader AAAAAAAAACgAAAAAKAAAQAIogAGACyjgAgAuKLgAAHgALQAAEAAEAAAAAAAAqAoAoCqoCgCgKgAAAAAAABAABAAAeAAtAAAuKLgAgAso4AJAAiiAAQAAKAAAAAAoAAAAAAAAAA
loader-circle AAAAAAAAAFUAAADg/wMAAL2WAgBAHwAAAMAHAAAA4AEAAACwAAAAALQAAAAAdAAAAAh0AAAAHbQAAAAesAAAAA7gAQBAC8AHANADQB8A9AEAvZZ+AADg/wsAAABVAAAAAAAAAA
lock AAAAAAAAQP8BAADg6wsAALQAHgAAOAAsAAAsADgAACwAOAAALAA4AIC+qr4C8P///w90AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHbCqqqoO0P///wcAVFUVAA
lock-open AAAAAAAAQP8BAADg6wsAALQAHgAAOAAsAAAsACQAACwAAAAALAAAAIC+qqoC8P///w90AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHbCqqqoO0P///wcAVFUVAA
log-in AAAAAAAAAABVAQAAQP8LAAAAVR4AAAAAHQBABwAdAEAfAB0AAH0AHQAA9AEdoKr6Ax2gqvoDHQAA9AEdAAB9AB0AQB8AHQBABwAdAAAAAB0AAABVHgAAQP8LAAAAVQEAAAAAAA
log-out AAAAAABAVQAAAOD/AQAAtFUAAAB0AAAAAHQAAB0AdAAAfQB0AAD0AXQAANAHdICq6g90gKrqD3QAANAHdAAA9AF0AAB9AHQAAB0AdAAAAAC0VQAAAOD/AQAAQFUAAAAAAAAAAA
mail AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4/QEAQH/tCwDgey1+AL14LfSWH3gtgP8CeC0AaAB4LQAAAHgtAAAAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
map AAAAAAAAAAAAAAD0B0AKQP9/9B/w1/V/HbTQgQsddNBBBx100EEHHXTQQQcddNBBBx100EEHHXTQQQcddNBBBx100EEHHXTgQgcedP1f1w/0H/3/AaAB0B8AAAAAAAAAAAAAAA
map-pin AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADvsAD0IHrQgfQ0YJHB+DRQUcH0MGCQwfAQv+BA4ADacACQAsA4AEAHgC0AAA8ADwAAPQAHwAA0IIHAABA/wEAAAB9AAAAAAAAAA
maximize AAAAAABAFQBUAeB/AP0LtBUAVB50AAAAHXQAAAAddAAAAB0QAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAEAAAAAR0AAAAHXQAAAAddAAAAB20FQBUHuB/AP0LQBUAVAEAAAAAAA
maximize-2 AAAAAAAAAABVBQAAQP8fAAAA1R8AAADgHwAAALgdAAAALh0AAIALHQAAwAIEAAAAAAAAAAAAABCAAwAAdOACAAB0uAAAAHQuAAAA9AsAAAD0VwAAAPT/AQAAUFUAAAAAAAAAAA
meh AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040EEHLCzQQQc4LAAAADgsAAAAOCwAAAA4OJCqBix08P8PHfBAVQEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
menu AAAAAAAAAAAAAAAAAAAAkKqqqgbQ////BwAAAAAAAAAAAAAAAAAAAAAAAAAAkKqqqgaQqqqqBgAAAAAAAAAAAAAAAAAAAAAAAAAA0P///weQqqqqBgAAAAAAAAAAAAAAAAAAAA
message-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LAAAADgsAAAAOCwAAAA4OAAAACx0AAAAHXQAAAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-square AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
mic AAAAAAAAAL4AAACA6wIAANBBBwAA0EEHAADQQQcAANBBBwBA0UFHAYDTQccCgNNBxwKA00HHAkDH19MBAEv/4QAAHhS0AAC4QS4AAOD/CwAAQH0AAAAAKAAAAAAoAAAAAAAAAA
mic-off AAAAAAAsAL4AALiA6wIA4IJBBwCAC0AHAAAuQAcAALhABwBA4UJHAYDTC8ICgNMvwAKA07nAAkDH94IBAEv/CwAAHhQuAAC4Qb4AAOD/6wIAAH2ACwAAKAAuAAAoADgAAAAAAA
minimize AAAAAAAAEAAEAABwAA0AALQAHgAAtAAeAEB1AF0B9D8A/B+QBgCQBgAAAAAAAAAAAAAAAAAAAAAAAAAAkAYAkAb0PwD8H0B1AF0BALQAHgAAtAAeAABwAA0AABAABAAAAAAAAA
minimize-2 AAAAAAAAAAAABAAAQAAeAADAgQsAANDiAgAA0LoAAADQLwAAANCvAQAAwP8HAAAAVQAAVQAAAND/AwAAQPoHAAAA+AcAAACuBwAAgIsHAADgQgMAALQAAQAAEAAAAAAAAAAAAA
minus AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQKqqqgFAqqqqAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
monitor AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AAAB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
moon AAAAAAAAAAUAAADgLwAAAL0uAABAHx4AAMAHDgAA4AEOAACwAB0AALQAPAAAdAD0QQp0AND/H7QAAGkesAAAAA7gAQBAC8ADANADQB8A9AEAvZZ+AADg/wsAAABVAAAAAAAAAA
mouse-pointer AAAAAABAAAAAAPAbAAAAtL4BAACw5G8AAOAB+QYA0AKQvwGAAwDkB0AHAIAHAAsA+QIAHtBvAAAt8AMAADj0CwAAdDguAACwLLgAAOAe4AIA0AuACwBAAQAeAAAAAAQAAAAAAA
mouse-pointer-click AAAAAAAAKAAAAAA4QAAAAHTgAQAAcLgAAGgAKAAA+EMAAABA0RsAAADQ/wIAAIqTbwCASwf5B9ACC5AfQAAe/QsAACxvAAAAeAsAAAC0BwAAAPADAAAA0AIAAABAAAAAAAAAAA
move AAAAAAAAADwAAAAA/wAAAMD/AwAA0GkHAAAAKAAAAAEoQADAAyjAA/ABKEAP/Kq+qj/8qr6qP/ABKEAPwAMowAMAAShAAAAAKAAAANBpBwAAwP8DAAAA/wAAAAA8AAAAAAAAAA
music AAAAAAAAAADkDwAAkL8eAED+Bh0A0BsAHQDQAQAdANABAB0A0AEAHQDQAQAdANABAB0A0AH4HgDQAa4fANVBCx7Q/0EHHfD1AQsOdNAB/Qd00AGkAeC6AAAAgC8AAAAAAAAAAA
navigation AAAAAAAAAAAAAQAAAOAPAABAvh4AAPQbDgCQf0ALAP0GgAPgLwDAArwBANABfAAA8AD0GwC0AED+ATgAANADLAAAQAceAAAACw8AAABOBwAAAJ0DAAAA/AIAAAD0AAAAAAAAAA
navigation-2 AAAAAAAAAH0AAAAAvgAAAEDrAQAAgNcCAADAggMAANBBBwAA8AAPAAC0AB4AADgALAAALAA4AAAdAHQAAA8A8ABABwDQAYADacACwNL/hwPQ/kG/B9AfAPQHAAEAQAAAAAAAAA
network AAAUAAAAwP8DAADQqgcAANBBBwAA0EEHAADQVQcAAND/BwAAQL4BAAAAKAAAAKq+qgCAq6rqAoADAMAC0BsA5Af8fwD9P221AF55LbQAHngttAAeeKx6AK06+H8A/C9ABQBQAQ
octagon AABVAAAA9P8fAAC9qn4AQAsA4AHQAgCAB7QAAAAePAAAADwsAAAAOC0AAAB4LQAAAHgtAAAAeC0AAAB4LAAAADg8AAAAPLQAAAAe0AIAgAdACwDgAQC9qn4AAPT/HwAAAFUAAA
octagon-alert AABVAAAA9P8fAAC9qn4AQAsA4AHQAgCAB7QAAAAePAAoADwsACgAOC0AKAB4LQAoAHgtACgAeC0AAAB4LAAUADg8ACgAPLQAAAAe0AIAgAdACwDgAQC9qn4AAPT/HwAAAFUAAA
octagon-x AABVAAAA9P8fAAC9qn4AQAsA4AHQAgCAB7QAAAAePEAAATws0IIHOC2A6wJ4LQC+AHgtAL4AeC2A6wJ4LNCCBzg8QAABPLQAAAAe0AIAgAdACwDgAQC9qn4AAPT/HwAAAFUAAA
package AAAAAAAAAL4AAADg6wsAAP1BfgCQ7wv0BvBCfoAP9Av05h+0foC/HnT0lh8ddID/Ah10ADwAHXQAKAAddAAoAB10ACgAHfACKIAPkB8o9AYAvWl+AADg/wsAAAC+AAAAAAAAAA
panel-left AAAAAABAVVVVAeD///8LtOVWVR500AEAHXTQAQAddNABAB100AEAHXTQAQAddNABAB100AEAHXTQAQAddNABAB100AEAHXTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
panels-left-bottom AAAAAABAVVVVAeD///8LtOVWVR500AEAHXTQAQAddNABAB100AEAHXTQAQAddNABAB100AEAHXTQVlUedND//x900FZVHnTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
panels-top-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtFVVVR70////H7TlVlUedNABAB100AEAHXTQAQAddNABAB100AEAHXTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
paperclip AAAAAAAAAIC/AAAA8OoCAAB8gAcAAB9JBwDAR08HAPDRgwcAfPTgAgAefbgAgEcfLijg0YcLHrD04YIHdHi44AF0LC64ALT4Cy4A8KCCCwDQAuACAICvvgAAAPkbAAAAAAAAAA
pause AAAAAAAAVQBVAED/w/8BgJfD1gKAg9fCAoCD18ICgIPXwgKAg9fCAoCD18ICgIPXwgKAg9fCAoCD18ICgIPXwgKAg9fCAoCD18ICgIPXwgKAl8PWAkD/w/8BAFUAVQAAAAAAAA
pen AAAAAAAAAADgCwAAALwuAAAAHzgAAMAHOAAA8AEtAAB8QA8AAB/QAwDAB/QAAPABPQAAfEAPAAAf0AMAwAf0AADgAT0AALRADwAAdNADAAA4+QAAAPwvAAAAvAEAAAAAAAAAAA
pen-line AAAAAAAAAADgCwAAALwuAAAAHzgAAMAHOAAA8AEtAAB8QA8AAB/QAwDAB/QAAPABPQAAfEAPAAAf0AMAwAf0AADgAT0AALRADwAAdNADAAA4+VBVBfwv8P8fvAFQVQUAAAAAAA
pen-tool AAAAAADgWwAAAPj+GwAA/JL/AgCsC5QfADguAD0AdLgFeAC04D90APDQtrAA4NGx8AbQwn/wH8ADGrg8gAcALjgAX4ALHgD9/4ILAFC+4AIAADi4AAAA9C4AAADQBwAAAAAAAA
percent AAAAAAAAAAAAAAAVAAAAgL8AgAHQ5gDgAtDRAbgA0PYALgCAf4ALAAAE4AIAAAC4AAAAAC4AAACACxAAAOAC/QIAuACfBwAuQEcHgAsAmwdAAgD+AgAAAFQAAAAAAAAAAAAAAA
phone AAEAAAD0fwAAALzqAAAALNABAAAs0AEAACzQAQAAOOABAAA4uAAAAHR4AAAA8LQAAADQ4QIAAMCDC1QBQAsu/h8ALfhbOQC4kAI4ANAHAHgAQH8AeAAA9K8+AABA+h8AAAAAAA
phone-call AAEAAAD0f/AbALzqkL4ALNAB4AIs0KFCCyzQ4R8eOOABPSw4uAC0OHR4ALA48LQAoDTQ4QIAAMCDC1QBQAsu/h8ALfhbOQC4kAI4ANAHAHgAQH8AeAAA9K8+AABA+h8AAAAAAA
phone-forwarded AAEAAAD0fwDgALzqANADLNABQA8s0IGqPyzQgao/OOABQA84uADQA3R4AOAA8LQAAADQ4QIAAMCDC1QBQAsu/h8ALfhbOQC4kAI4ANAHAHgAQH8AeAAA9K8+AABA+h8AAAAAAA
phone-incoming AAEAAAD0fwANOLzqAB4uLNABngss0AHuAizQAb4FOOAB/T84uACkGnR4AAAA8LQAAADQ4QIAAMCDC1QBQAsu/h8ALfhbOQC4kAI4ANAHAHgAQH8AeAAA9K8+AABA+h8AAAAAAA
phone-missed AAEAAAD0fwAdOLzqAHwuLNAB8Ass0AHgByzQAbgfOOABLTw4uAAEEHR4AAAA8LQAAADQ4QIAAMCDC1QBQAsu/h8ALfhbOQC4kAI4ANAHAHgAQH8AeAAA9K8+AABA+h8AAAAAAA
phone-off AAEAAAD0fwAAOLzqAAAuLNABgAss0AHgAizQAbgAPOABLgA4uIALAHQ44AIA8CS4AADQAS4AAMCCD1QBAOAv/h8AuPhbOQC+kAI4gNsHAHjgQn8AeLgA9K8+LABA+h8AAAAAAA
phone-outgoing AAEAUAX0fwD9P7zqAKR/LNABgH8s0AHgeizQAbh4OOABLTQ4uAAEEHR4AAAA8LQAAADQ4QIAAMCDC1QBQAsu/h8ALfhbOQC4kAI4ANAHAHgAQH8AeAAA9K8+AABA+h8AAAAAAA
piggy-bank AAAAAAAAAAAQAAAAAL0AAECquwAA9P/iAAB9AOACHA8AgANsBwBEC/wDAA0/5AMAAHiAAwAAeEAHAEA/AB8A0AsALanhAQAs/qIAAGzOtgAA+Mu/AACQARkAAAAAAAAAAAAAAA
pipette AAAAAAAAAADQHwAAAPQ+AACkfTgAAP0fPQAATkYfAAAe0AcAAH3gAQBA/9ECANDXxwIA9NH/AQB99GkAQB99AADQRx8AAPDRBwAAdPQBAAC0fQAAAPgfAAAAbAEAAAAAAAAAAA
play AAAAAAAAFAAAAAC/AQAAgOcLAACAQ34AAIAD9AYAgANALwCAAwD4AYADAJALgAMAAB6AAwAAHoADAJALgAMA+AGAA0AvAIAD9AYAgEN+AACA5wsAAAC/AQAAABQAAAAAAAAAAA
plus AAAAAAAAAAAAAAAAAAAAAAAUAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAQKq+qgFAqr6qAQAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAABQAAAAAAAAAAAAAAAAAAAAAAA
pocket AAAAAAAAAAAAAAAAAAAAAAAAAAAAAACQoAAAAFBaAAAAAA4AAAAADqiqqmqOXFVVFU6MqqoBDsz//wEOzP//AQ7M//8BDgwAAAAO/P//f44AAAAADgAAAAAOAAAAUFoAAACQoA
pound-sterling AAAAAAAAAAAAAAAAVQAAAID/AgAA4JYLAACwAA4AALAADgAAtAAEAAC0AAAAAP5qAAAA/moAAAC0AAAAALQAAAAAtAAAAAB0ACQAAHlVPQCA//8fAECqqgUAAAAAAAAAAAAAAA
power AAAAAAAAACgAAAAAKAAAAAAoAAAAAShAAEAHKNABwAMogAfgAShAC7AAKAAOtAAoAB10ACgAHXQAAAAdsAAAAA7wAAAAD9ABAEAHgAcA0AMALwD4AAD4qi8AAJD/BgAAAAAAAA
printer AFBVBQAA/f9/AACuqroAAAoAoAAACgCgAAAKAKAAUF9V9QX0////H2xVVVU5LAAAADgtQFUBeC39/394La6qungsCgCgOLgLAOAuoAsA4AoACgCgAACuqroAAP3/fwAAUFUFAA
radio AAAAAAAAAAAAAAAAAAAAQAIAgAHQAgCAB/AQAAQPdHgALR04LRR4LCwO/7A4LE7XsTgsTtexOCwO/7A4OC0UeCx0eAAtHfAQAAQP0AIAgAdAAgCAAQAAAAAAAAAAAAAAAAAAAA
redo AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAdAJD/Bh0A+KovHQAvAPgewAcA0B/QAUD/H/AAAKoKsAAAAAB0AAAAAHQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
refresh-ccw AAAAAAAQAFUAAHTg/wsAdL1VfgC0HwD0AfQHANAD9H8AQAuQGgAADgAAAAAeIAAAAB10AAAACLQAAAAA8AAApAbgAQD9H8AHANAfQB8A9B4AvVV+HQDg/wsdAABVAAQAAAAAAA
refresh-cw AAAAAAAAAFUABADg/wsdAL2Vfh1AHwD0HsAHANAf4AEA/R/wAACkBrQAAAAAdAAAAAggAAAAHQAAAAAekBoAAA70fwBAC/QHANADtB8A9AF0vVZ+AHTg/wsAEABVAAAAAAAAAA
repeat AAAAAAAAAAB4AAAAAPQBAAAA0AcAqqrqD9CvquoP8AEA0Ad0AAD0AXQAAHgAdAAAAAAAAAAAHQAtAAAdQB8AAB3QBwBAD/CrqvoH8KuqqgDQBwAAAEAfAAAAAC0AAAAAAAAAAA
rewind AAAAAAAAAAAAAABABUAFAOAf0C8AuC30OQAuKD14gAtoD3jgAvgDeLgA+AB4LAA4AHgsADgAeLgA+AB44AL4A3iAC2gPeAAuKD14ALgt9DkA4B/QLwBABUAFAAAAAAAAAAAAAA
rotate-ccw AAAAAAAQAFUAAHTg/wsAdL2VfgC0HwD0AfQHANAD9H8AQAuQGgAADgAAAAAdIAAAAB10AAAAHXQAAAAdsAAAAA7gAQBAC8AHANADQB8A9AEAvZV+AADg/wsAAABVAAAAAAAAAA
rotate-cw AAAAAAAAAFUABADg/wsdAL1Wfh1AHwD0HsAHANAf4AEA/R+wAACkBnQAAAAAdAAAAAh0AAAAHXQAAAAesAAAAA7gAQBAC8AHANADQB8A9AEAvVV+AADg/wsAAABVAAAAAAAAAA
rss AAAAAAAAAAAAAEAFAAAA0P8BAAAA5S8AAAAA+QAAAADQBwAAAEAPAJAGAD0A0L8AtAAA5ALgAABAC9ACAAAtwAMAADiAA4AGdEAH0AuwQAfQC7AAB0ABUAABAAAAAAAAAAAAAA
ruler AAAAAAAAvgAAAMDrAgAA8IELAAB40C8AACzguQAALAD0AgC4ALwLAOACGC4AgAtAvwAALoDnAgC4ANALAOAC8C4AgAtgOAAALgA4AAC4AC0AAOBCDwAAgOsDAAAAvgAAAAAAAA
russian-ruble AAAAAAAAAAAAAACQqgEAAPj/HwAAbFV9AAAsALAAACwAsAAALACwAAAsAHgAkL6qLwCQvqoGAAAsAAAAQL4BAADQ/wMAAABtAAAAACwAAAAALAAAAAAUAAAAAAAAAAAAAAAAAA
save AAAAAABAVVUBAOD//x8AtG1VeQB0LADgAnRsVYAHdPj/Bw50kKoBHXQAAAAddAAAAB109P8fHXS8qj4ddCwAOB10LAA4HXQsADgddCwAOB20bVV5HuD///8LQFVVVQEAAAAAAA
scissors AAAAAAAABQAAANB/AAAB8PUAgAd00AHgAnTQAbgA8PUALgDQ/4ILAACF6wIAAAC+AAAAAC4AAACFCwEA0P9CCwDw9QAuAHTQAbgAdNAB4ALw9QCAB9B/AAABAAUAAAAAAAAAAA
screen-share AAAAAABQVRVQFfT/v/g/bFUVUH8sAACAfy0AAOB6LQAAeDQtAAAUEC0AAAAALQAAACQtAAAAeC0AAAB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
screen-share-off AAAAAABQVRUQEPT/v3g4bFUV8B8sAADACy0AAOAfLQAAuDwtAAAUEC0AAAAALQAAACQtAAAAeC0AAAB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
search AAAAAAAAABUAAADk/wIAAL6VHwCACwA9ANACALQA4AAA4ACwAADQAXQAAMACdAAAwAJ0AADAArAAANAB4AEA8ADABwB4AEBvQL8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
send AAAAAAAAAAAAAQAAAOAPAABA/h8AAPT7DwCQf/gLAP0GrgPgL4DLArwB4NIBfAC48AD0Gy60AED+CzgAANADLAAAQAceAAAACw8AAABOBwAAAJ0DAAAA/AIAAAD0AAAAAAAAAA
server AFVVVQD0////H7yqqqo+LAAAAHgtCgAAeC0KAAB4LQAAAHi8qqqqPvT///8fQFVVVQEAVVVVAPT///8fvKqqqj4sAAAAeC0KAAB4LQoAAHgtAAAAeLyqqqo+9P///x9AVVVVAQ
settings AAAAAAAAAL4AAACA6wIAAIDDAgCA64LrBvC+AL4PdAAUAB20QP8BHuDC14MLgNNBxwKA00HHAuDC14MLtED/AR50ABQAHfC+AL4PkOuC6wIAgMMCAACA6wIAAAC+AAAAAAAAAA
share AAAAAAAAADwAAAAA/wAAAMD/AwAA8GkPAABgKAkAAAAoAAAAACgAAAAAKAAAkAAoAAbgAShAC+ABKEAL4AEoQAvgAQBAC+ABAEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
share-2 AAAAAAAAAAD4AgAAAK4LAABABx4AAEAHHQAAgF8PAAX4/gfQv29QAPD1BwAAdNABAAB00AEAAPD1BwAA0L9vUAAABfj+BwAAgF8PAABABx0AAEAHHQAAAK4PAAAA+AIAAAAAAA
sheet AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtFVVVR70////H7TlllsedNBBBx100EEHHbTlllse9P///x+05ZZbHnTQQQcddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
shield AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC9ABAEAH0AEAQAfAAgCAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
shield-ban AAAAAAAAAH0AAACQ6wYAgP6CvwHQLwDoB+AfAEAL4H0AQAvg9QFAC+CBC0AL4AEuQAvgAbhAC9AB0EcH0AFAXwfAAgD9A4AHAPACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
shield-off AAAAAAAsAH0AALiA6wYA4IKCvwHQCwDoB+AuAEAL4LkAQAvg4QJAC+CBC0AL4AEuQAvgAbhAC9AB4EIH0AGACwbAAgAuAIAHALgAAB8A9AIAvQC+CwDg6wsuAEC+ATgAAAAAAA
shopping-bag AFBVBQAA/v+/AICrquoC0AIAgAfwq6rqD/T///8fdAAAAB10EAAEHXSwAA4ddLAADh104JYLHXSA/wIddABVAB10AAAAHXQAAAAddAAAAB10AAAAHbCqqqoO0P///wcAVFUVAA
shopping-cart AAAAAAD8AAAAAOQBAAAAwKqqqhrA////P4ADAAA4gAMAADhABwAALEAHAAAsAAsAAB0AX1VVHgD+//8LAK2qqgEAHQAAAAC8qqoBAP2r/wcAjgNdBwDuA60HAPgB+AIAAAAAAA
shovel AAAAAAAAAAD0AgAAALwLAAAAHS4AAAAdOAAAAG09AAAA/h8AAIBbAQAA4AIAAAC4AAAALi4AAID/CwAA4OIDAAC4gAsAACwADwAALYALAAAt4AIAAKy6AAAA+C8AAABAAQAAAA
shuffle AAAAAAAAAADgAAAAANADAAAAQA+oBkCqP+gf4Ks/ADy0QA8AJDzQAwAAHuAAAEALAAAAwAMAAADgAeAAALQk0AMAPLRAD+gf4K8/qAZAqj8AAABADwAAANADAAAA4AAAAAAAAA
skip-back AAAAAAAAAAAAABAAAEABdAAA9At0AEBvHnQA4AcddAC9AB100BsAHXT0AQAddDwAAB10PAAAHXT0AQAddNAbAB10AL4AHXQA4AcddABAbx50AAD4CxAAAEABAAAAAAAAAAAAAA
skip-forward AAAAAAAAAAAAAEABAAAE4B8AAB20+QEAHXTQCwAddAB+AB10AOQHHXQAQB8ddAAAPB10AAA8HXQAQB8ddADkBx10AL4AHXTQCwAdtPkBAB3gHwAAHUABAAAEAAAAAAAAAAAAAA
slack AAAAAAAAAAAAAAAAAAAAAKmqqqoA/////0D/////QP////9AV1VVVUACAAAAQKZqqCpA9n/4P0D2f/g/QPZ/+D9A9n/4P0D2f/g/QPZ/+D9A9n/4P0D2f/g/QKZqpCpAV1VVVQ
sliders-vertical AAAAAAAAAQBAAIADKMACgAMowAKAAyjAAoADPMACgEP/wQKAA2nAAoADAMACAAAowAJABSiAAfQvKAAA0BsopAaAAyj4H4ADKMACgAMowAKAAyjAAoADKMACAAEAQAAAAAAAAA
smartphone AEBVAQAA+P8vAACuqroAAA4AoAAACgCgAAAKAKAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAAAKKKAAAAoooAAADgCgAACuqroAAPj/LwAAQFUBAA
smile AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040EEHLCzQQQc4LAAAADgsAAAAOCwQAAQ4OLQAHix04OsLHfBAvgEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
snowflake AAAAAAAABAAQAAAsQTgAAPjDLwAA/oK/AAD+Qb8AAMCWAwBAgP8CAdDBlkMH6PtB7yvo+0HvK9DBlkMHQID/AgEAwJYDAAD+Qb8AAP6CvwAA+MMvAAAsQTgAAAQAEAAAAAAAAA
speaker AFBVBQCA////AtCqqqoH4AEAQAvgAShAC+ABKEAL4AEAQAvgAVVAC+CB/0IL4OGWSwvgsQBOC+CxKE4L4LEUTgvg4UFLC+DB/0ML4AGqQAvgAQBAC9CqqqoHgP///wIAUFUFAA
square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-asterisk AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAoAB10UCgFHXTgvgsddID/Ah10gP8CHXTgvgsddFAoBR10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-chart-gantt AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAVQEddND/Dx10QKoGHXQAAAAddKCqAR10oKoBHXQAAAAddACpBh10AP4PHXQAUAEddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-check-big AAAAAABAVVUVAOD//38QtFVVFTx0AAAAH3QAAMAHdAAA8AF0AAB8AHSAAB8ddNDDBx10QP8BHXQAfQAddAAUAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-code AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddABBAB10gMMCHXTggQsddLgALh10uAAuHXTgQQsddIDDAh10AEEAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-dashed-kanban AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQBwKA0AELQoHgR0tCgeHXS0KB4dALQoHgAAtAAeAHRwAB4ddBAAHh0QAAANBAAAAAAAdAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
square-divide AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAoAB10ABQAHXQAAAAddKCqCh10oKoKHXQAAAAddAAUAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-dot AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAKAAddAC+AB10AL4AHXQAKAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-equal AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10pKoaHXT8/z8ddFBVBR10UFUFHXT8/z8ddKSqGh10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-kanban AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXRwKA0ddLQoHh10tCgeHXS0KB4ddLQoHh10tAAeHXRwAB4ddBAAHh10AAANHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-minus AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddKCqCh10oKoKHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-pen AAAAAABAVQXQH+D/L/Q+tFUFfTh0AEAfPXQA0EcfdAD00Qd0AH30AXRAH30AdMBHHwh00NEHHXTg9AEddPB/AB108AYAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-plus AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAoAB10ACgAHXQAKAAddKC+Ch10oL4KHXQAKAAddAAoAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-slash AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAR10AIAHHXQA4AIddAC4AB10AC4AHXSACwAddNACAB10QAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-x AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEAAAR100IIHHXSA6wIddAC+AB10AL4AHXSA6wIddNCCBx10QAABHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
star AAAAAAAAADwAAAAAvgAAAADrAAAAgNcCAADQggcAlP5Bvxb8awDpP3wAAAA98AEAQA/ABwDQAwAPAPAAAB0AdAAADgCwAAAOFLAAAIv/4gAA/5b/AABvAPkAAAUAUAAAAAAAAA
strikethrough AAAAAAAAAAAAAABQqgYAAPj/DwAAblUBAAAOAAAAAA4AAAAABQAAAAAAAAAAkKqqqgaQqqq/BgAAAHgAAAAAsAAAAACwAAAAALAAAFBVfQAA/v8fAACpqgEAAAAAAAAAAAAAAA
sun AAAAAAAAACgAAAAAKAAAQAIogAGACwDgAgAOALAAAED/AQAA0OsHAADwAA8AqLAADiqosAAOKgDwAA8AANDrBwAAQP8BAAAOALAAgAsA4AJAAiiAAQAAKAAAAAAoAAAAAAAAAA
sunrise AAAAAAAAAAAAAAAAfQAAAED/AQAAwP8DAACAaQIAAAAoAABAAShAAYAHAOACAA4AsAAARL4RAADQ6wcAAOBBCwCosAAOKvxwAA0/AAAAAABUVVVVFfz///8/VFVVVRUAAAAAAA
sunset AAAAAAAAAAAAAAAAKAAAAAAoAAAAgGkCAADA/wMAAED/AQBAAX1AAYAHAOACAA4AsAAARL4RAADQ6wcAAOBBCwCosAAOKvxwAA0/AAAAAABUVVVVFfz///8/VFVVVRUAAAAAAA
swiss-franc AAAAAAAAAAAAAAAAqWoAAED/vwAAgFcVAACABwAAAIAHAAAAgKsaAACA/z8AAIBXBQAAgAcAAACABwAAAKmrAQAA/v8HAACUVwAAAIAHAAAAQAMAAAAAAQAAAAAAAAAAAAAAAA
switch-camera AAAAAAAADgAAAAA9AAAAkP6Qqgb4//H/Lyx8AAA4LR4UAHgtRf8BeC3A1wN4LdBBB3gt0EEHeC3A1wN4LUD/UXgtABS0eCwAAD04+P9P/y+Qqga/BgAAAHwAAAAAsAAAAAAAAA
table AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAdtFV9VR70////H7RVfVUedAAoAB10ACgAHbRVfVUe9P///x+0VX1VHnQAKAAddAAoAB20VX1VHuD///8LQFVVVQEAAAAAAA
tablet AFBVBQCA////AtCqqqoH4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABKEAL4AEoQAvgAQBAC9CqqqoHgP///wIAUFUFAA
tag AFUBAAD0/y8AALyq+gAALQDQAwAtAEAPAC14AD0ALXwA9AAtFADQAy0AAEAPLAAAAC14AAAAOPABAAA4wAcAAC4AHwCACwB8AOACAPABuAAAwAcuAAAArwsAAAD4AgAAAAAAAA
target AAAAAAAAkP8GAAD9qn8AQB8A9AHQQqqBB/Dg/wsPdLgALh04LRR4LCwO/7A4LE7XsTgsTtexOCwO/7A4OC0UeCx0uAAuHfDg/wsP0EKqgQdAHwD0AQD9qn8AAJD/BgAAAAAAAA
terminal AAAAAAAAAAAAAAAAAAAAkAAAAADQAgAAAIALAAAAAC4AAAAAtAAAAADQAgAAANADAAAA9AEAAAB9AAAAQB8AAADQBwAAANABAAAAAAD4/wcAAKSqBgAAAAAAAAAAAAAAAAAAAA
text-align-center AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAAKiqKgAAqKoqAAAAAAAAAAAAAAAAAAAAAAAAAAAAgP///wFAqqqqAQAAAAAAAAAAAAAAAAAAAA
text-align-end AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAAICqqgoAgKqqCgAAAAAAAAAAAAAAAAAAAAAAAAAAAPz//x8ApKqqCgAAAAAAAAAAAAAAAAAAAA
text-align-justify AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqqgqgqqqqCgAAAAAAAAAAAAAAAAAAAAAAAAAA9P///x+gqqqqCgAAAAAAAAAAAAAAAAAAAA
text-align-start AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqAgCgqqoCAAAAAAAAAAAAAAAAAAAAAAAAAAAA9P//PwCgqqoaAAAAAAAAAAAAAAAAAAAAAA
thermometer AAAAAAAAAL4AAABA6wEAAEDXAQAAgNcCAACA1wIAAIDXAgAAgNcCAACA1wIAAIDXAgAAgNcCAACA0wIAANDDBwAA8AAPAACwAA4AALAADgAA8AAPAADQ6wcAAED/AQAAAAAAAA
thermometer-snowflake AAAAAAAABAD4AgAsAa0HAPgDXQcA/gJeCwD+AV4LAMAGXgtAgC9eC9DBBl4L6PsBXgvo+wFeC9DBAk4LQIBLDx8AwMIDPAD+wQI4AP7CAjgA+MMDPAAsQa8fAAQA/QcAAAAAAA
thermometer-sun AAAAAAAAACj4AgAAKK0HQAIoXQeACwBeCwAOAF4LAEAvXgsA0BteCwDwAF4LqLAAXguosABeCwDwAE4LANBHDx8AQMYDPAAOwAI4gAvAAjhAAsADPAAAQK8fAAAA/QcAAAAAAA
thumbs-down AFBVVQBA////H8Crqr4+0AEAOHjgAQA4eOAAADh4sAAAOHh0AAA4eDgAADh4LAAAODhsVQB4OfT/A/0vUOoDrwYAwIIHAADQwQIAANDhAQAA0LEAAADAewAAAAAuAAAAAAAAAA
thumbs-up AAAAAAAAALgAAAAA7QMAAABOBwAAQEsHAACAQwcAANCBAwCQ+sCrBfh/wP8fbC0AVDksLAAAOC0sAAAsLSwAAB0tLAAADi0sAAALLSwAQAstLACAB7y+quoD9P///wFAVVUAAA
toggle-left AAAAAAAAAAAAAAAAAAAAAKSqGgBA////AdAHANAH9EAAAB94+AsALSxtHgA4LA4sADgsDiwAOCxtHgA4ePgLAC30QAAAH9AHANAHQP///wEApKoaAAAAAAAAAAAAAAAAAAAAAA
toggle-right AAAAAAAAAAAAAAAAAAAAAKSqGgBA////AdAHANAH9AAAAR94AOAvLSwAtHk4LAA4sDgsADiwOCwAtHk4eADgLy30AAABH9AHANAHQP///wEApKoaAAAAAAAAAAAAAAAAAAAAAA
trash AAAUAAAA0P8HAADwqg8AALAADgCg/qq/CuCrquoLgAMAwAKAAwDAAoBDgsECgIPDwgKAg9fCAoCD18ICgIPXwgKAg9fCAoBDw8ECgAMAwAKAAwDAAkCrquoBAP7/vwAAUFUFAA
trash-2 AAAUAAAA0P8HAADwqg8AALAADgCg/qq/CuCrquoLgAMAwAKAAwDAAoBDgsECgIPDwgKAg9fCAoCD18ICgIPXwgKAg9fCAoBDw8ECgAMAwAKAAwDAAkCrquoBAP7/vwAAUFUFAA
trello AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAECqqqqq4P////+4VVVVVTwAAAAAPAAAAAA8AAAAADwAAAAAPAAAAAA8AAAAADy0dHg4PLR0eDg8AAAAADwAAAAAuFVVVVXw/////w
trending-down AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABwAAAAAuACQAADgAvQCAIALvQskAG4PLXgA+AO0eADgANB6AAAAQH8AAACpfwAAAP0/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
trending-up AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP0/AAAAqX8AAABAfwDgANB6APgDtHgAbg8teIALvQsk4AL0AgC4AJAAACwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
triangle AAAAAAAAABQAAAAAvgAAAEDrAQAAwMIDAADgQQsAALQAHgAAOAAsAAAtAHgAAA8A8ABABwDQAcACAIAD4AEAQAu0AAAAHjgAAAAsLAAAADhsVVVVOfT///8fUFVVVQUAAAAAAA
triangle-alert AAAAAAAAABQAAAAAvgAAAEDrAQAAwMIDAADgQQsAALQAHgAAOCgsAAAtKHgAAA8o8ACAByjQAcACFMAD4AEAQAu0ABQAHjgAKAAsLAAAADhsVVVVOfT///8fQFVVVQUAAAAAAA
truck AAAAAAAAAAAAAJCqGgAA+P//AABsVdUBACwA0AYALQDQvwAtANDqAi0A0IILLQDQAh4tANACPC0A0AJ4LRTQFnhtv9D/efzn+ts/5Oeq2xtAvwD+AQAUABQAAAAAAAAAAAAAAA
tv AAAAAAAALAA4AAC0AB4AANCCCwAAgOsCAOT///8bvKqqqj4sAAAAOC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeLyqqqo+9P///x9AVVVVAQ
twitch PwAAAAD/AABAAP0DANAB9A8A4AfQPwDgH0D/ANB/AP0D9P8AZAb9/wAAQP//AFDR//8A/f//HwD+//8HAPj//wEA4P9/AACA/x8AAID/LwwA4PsvPAD04S/8AH2AL/0AHwAO9A
twitter AAAAAAAAAAAAAAAAAAAAAAAAAAAAAACQqgAAAPz/AAAA/v+Aqur//8D/////wP/////A///9/8D/P/T/wP8P0P/A/wNA/8D/Uhj+wP92eP7A/3/4/8D/f/j/wP9/+P/A/3/4/w
type AAAAAAAAAAAAAECqqqoB0P///wfgVX1VC+ABKAALkAAoAAYAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAB9AAAA0P8HAABAqgEAAAAAAAAAAAAAAA
umbrella AAAAAAAAACgAAAAAfQAAAOT/GwAAvlW+AIALAOAC4AEAQAu0AAAAHjgAAAAsLAAAADj8////P6SqvqoaAAAoAAAAACgAAAAAKAAAAAAoAAAAACgNAAAAuA8AAADgBwAAAAAAAA
underline AAAAAAAAAAAAAAAFAFAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAAAKALAAAA4AsAAAHQB0AAB8AD0AAPCqDwAAgP8CAAAAAAAAAFVVVQDQ////B0CqqqoBAAAAAAAAAAAAAA
undo AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHQAAAAAdJD/BgB0+KovALQvAPQA9AcA0AP0/wFAB6CqAAAPAAAAAA4AAAAAHQAAAAAdAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
unlink AAAAAAAALAAEAAAs0L8AACz06gMAAC1AC/wACQAOqAAAAB0AAAAAHgAFAAAPgAsAgAfQAgDgAfAAAFAAtAAAAAB0AAAAKrAAYAA/4AF4AADAmx84AAD+BzgAAAAAOAAAAAAAAA
unlink-2 AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAED+Qb8B4KsA6gu0AAAAHjwAAAA8LAAAADgsAAAAODwAAAA8tAAAAB7gqwDqC0D+Qb8BAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
upload AAAAAAAAAAAAAAAAfQAAAED/AQAA0P8HAAD0aR8AAHwoPQAAFCgUAAAAKAAAAAAoAAAAACgAABAAKAAEdAAoAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
user AAAAAAAAABQAAABA/wEAANCWBwAA8AAPAACwAA4AALAADgAA4EELAADQ6wcAAEC+AQAAAAAAAABQVQUAAPj/LwAAb1X5AEAHANABgAMAwAKAAwDAAoADAMACAAEAQAAAAAAAAA
user-check AAAAAAAAUAEAAAD4CwAAAG8+AABAB3QAAIADsAAAgAOwABBAC3gAOAC+LwkeAPQHrQsAAAD4AgBVFVAA0P//AQC0VZUHADwAAA8ALAAADgAtAAAeABwAAA0ABAAABAAAAAAAAA
user-minus AAAAAAAAUAEAAAD4CwAAAG8+AABAB3QAAIADsAAAgAOwAABAC3gAAAC+L6kqAPQH/T8AAAAAAABVFQAA0P//AQC0VZUHADwAAA8ALAAADgAtAAAeABwAAA0ABAAABAAAAAAAAA
user-plus AAAAAAAAUAEAAAD4CwAAAG8+AABAB3QAAIADsAAAgAOwwAJAC3jAAgC+L+krAPQH/T8AAADAAgBVFcAC0P//QQG0VZUHADwAAA8ALAAADgAtAAAeABwAAA0ABAAABAAAAAAAAA
user-x AAAAAAAAUAEAAAD4CwAAAG8+AABAB3QAAIADsAAAgAOweDhAC3j0LgC+L9ALAPQH4B8AAAC4PQBVFSQk0P//AQC0VZUHADwAAA8ALAAADgAtAAAeABwAAA0ABAAABAAAAAAAAA
users AAAAAAAAUAEEAAD4Cy0AAG8++ABAB3TQAYADsMACgAOwwAJAC3jgAQC+L70AAPQHGQAAAAAAAABVFQAA0P//wQe0VZVHHjwAAA88LAAADjgtAAAeeBwAAA00BAAABBAAAAAAAA
video AAAAAAAAAAAAAAAAAAAAAAAAAACgqqoCALiqqgsYLAAATj8tAAD+ei0AAH54LQAAHngtAAAeeC0AAL54LQAA7nssAABOP7iqqgsYoKqqAgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
video-off AAAAAAAsAAAAALgAAAAA4AIAAADgC6oCALgvqgsYLLgATj8t4AL+ey2AC354LQAuBHgtALgAeC0A4AJ4LQCAC3gsAAAuNLiqqr8AoKqq4gIAAACACwAAAAAuAAAAADgAAAAAAA
view AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXSAvgIdIPTrHwgAfQB9AAAPKPAAgAe+0AKAB77QAgAPKPAAAH0AfQAg9OsfCHSAvgIddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
voicemail AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA0H8A/Qf0+kGvHzzAwwM8LIDDAjgsgMMCODzAwwM89Pqqrx/Q////BwAAVQUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
volume AAAAAAAAAAAAAAAAAQAAAMAPAAAA8A8AAEB9DgAA+B8OAACsBQ4AAC0ADgAALQAOAAAtAA4AAC0ADgAArAUOAAD4Hw4AAEB9DgAAAPAPAAAAwA8AAAAAAQAAAAAAAAAAAAAAAA
volume-1 AAAAAAAAAAAAAAAAAQAAAMAPAAAA8A8AAEB9DgAA+B8OBACsBQ4dAC0ADiwALQAOOAAtAA44AC0ADiwArAUOHQD4Hw4EAEB9DgAAAPAPAAAAwA8AAAAAAQAAAAAAAAAAAAAAAA
volume-2 AAAAAAAAAAAAAAAAAQAAAMAPAAAA8A+AA0B9DkAL+B8OBB6sBQ4dLC0ADiw4LQAOODgtAA44OC0ADiw4rAUOHSz4Hw4EHkB9DkALAPAPgAMAwA8AAAAAAQAAAAAAAAAAAAAAAA
volume-x AAAAAAAAAAAAAAAABQAAAMAPAAAA8A8AAEB9DgAA+B8OAACsBQ4YKC0ADrgeLQAO4AstAA7gCy0ADrgerAUOGCj4Hw4AAEB9DgAAAPAPAAAAwA8AAAAABQAAAAAAAAAAAAAAAA
watch AAAEAAAAgP8CAADQqgcAAOAACwAA8KoPAADw/w8AALgALgAALRR4AAAOKLAAAA44sAAADviwAAAOkLAAAC0AeAAAuAAuAADw/x8AAPCqDwAA4AALAADQqgsAAID/AgAAAAAAAA
wifi AAAAAAAAAAAAAAAAAAAAAFCqBQAA/f9/ANBvAPkH+AEAQC8sAFUAOADk/xsAAL5VvgCACwDgAkABFEABAID/AgAA4JYLAABQAAUAAAAAAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
wifi-off AAAAAAAsAAAAALgAAAAA4AKpBQCAC/5/ANAvAPkH+LkAQC8s4AIAOADkCxAAAL4uuACAC7jgAkAB9EIBAID/CwAA4JYvAABQALkAAAAA4AIAACiACwAAFAAuAAAAADgAAAAAAA
wind AAAAAAAAAAAAAAAABQAAAIB/AAAAQLUAAFBVtdAL/P9/9C6kqgYQOAAAAAA4qKqqqi+oqqqqCgAAAAAApKqqAQD8//8LAFBVVQ4AAABQDgAAAPALAAAAUAEAAAAAAAAAAAAAAA
wrench AAAAAAAAANB/AAAA+LoAAAAufQAAAEsfGQBAh0c/AICH2zsAQAf+OQBAC2g8ANAHAB4A9JGVCwB99P8CQB99FQDQRx8AAPTRBwAAfPQBAAAsfQAAALwfAAAA9AcAAAAAAAAAAA
x AAAAAAAAAAAAAAAAAAAAAAAAAAAACgCgAAAuALgAALgALgAA4IILAACA6wIAAAC+AAAAAL4AAACA6wIAAOCCCwAAuAAuAAAuALgAAAoAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
youtube AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA/v8BAAD+/wIAAL5VAQAAfgAAAAB+AAAAAH4AAAAA/qoAAAD+/wAAAP6qAAAAfgAAAAB+AAAAAH4AAAAAfgAAAAB+AAAAAAAAAA
zap AAAAAAAAANALAAAA9A4AAAAtDgAAQAsLAADQQgcAALSAAwAALcBrAUALwP8H0AIAVAfQVQCAB9D/A+ABQOkDeAAAwAIeAADQgQcAAODgAQAAsHgAAACwHwAAAOAHAAAAAAAAAA
zap-off AAAAAAAsANALALgA9A4A4AItDgCACwoLAAAuQAcAALiAAwAA/YJrAUCLC/4H0AIuVAfQVbiAB9D/44IBQOmDCwAAwAIvAADQgbsAAODg4QIAsHiACwCwHwAuAOAHADgAAAAAAA
zoom-in AAAAAAAAABUAAADk/wIAAL6VHwCACwA9ANACALQA4AAO4ACwAA7QAXSgr8ECdPD/wQJ0AA7AArAADtAB4AEF8ADABwB4AEBvQL8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
zoom-out AAAAAAAAABUAAADk/wIAAL6VHwCACwA9ANACALQA4AAA4ACwAADQAXSgqsECdPD/wQJ0AADAArAAANAB4AEA8ADABwB4AEBvQL8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
bluetooth-connected AAAAAAAAADgAAAAA+AAAAAD4AwAAAGgPAAAoKD0AALgoLgAA4KoLAACA/wIAoAq+oAqgCr6gCgCA/wIAAOCqCwAAuCguAAAsKD0AAABoDwAAAPgDAAAA+AAAAAA4AAAAAAAAAA
bluetooth-off AAAAAAAsADgAALgA+AAA4AL4AwCAC2gPAAAuKD0AALgALgAA4IILAACASwIAAAAuAAAAAL4AAACA/wIAAOCqCwAAuCguAAAsKL0AAABo7wIAAPiDCwAA+AAuAAA4ADgAAAAAAA
bluetooth-searching AAAAAAAAADgAAAAA+AAAAAD4AwAAAGgPAAAoKD0AALgoLgAA4KoLHQCA/wI8AAC+oDgAAL6gOACA/wI8AOCqCx0AuCguAAAsKD0AAABoDwAAAPgDAAAA+AAAAAA4AAAAAAAAAA
bot AAAAAAAAAAAAAACQGgAAAPAvAAAAQC0AAABUfRUAgP///wLQqqqqB+ABAEAL4AEAQAvg0UFHC/zRQUc/5NFBRxvgQQBBC+ABAEAL0FVVVQfA////AwCpqmoAAAAAAAAAAAAAAA
calculator AFBVBQCA////AtCqqqoH4AEAQAvgoapKC+ChqkoL4AEAQAvgERREC+BxKE0L4AEAQAvgAQBAC+BxKE0L4BEUXgvgAQBeC+BhKF4L4GEoSQvgAQBAC9CqqqoHgP///wIAUFUFAA
equal AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFVVVQCA////AgBVVVUAAAAAAAAAAAAAAABVVVUAgP///wIAVVVVAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
equal-not AAAAAAAAAAAAAAAAAAAAAAAAgAEAAADgAgAAALgAAFVVfgCA////AgBV9VYAAAC4AAAAAC4AAACVX1UAgP///wIAvVVVAAAuAAAAgAsAAABAAgAAAAAAAAAAAAAAAAAAAAAAAA
gauge AAAAAAAAAAAAAAAAVQAAAOT/GwAAvlW+AIALAOAC4AIAgAuwAAAEDngAAA8tLADABzgsAPABOCwAeAA4LAAUADgsAAAAODgAAAAsdAAAAB1gAAAACQAAAAAAAAAAAAAAAAAAAA
image-off AAAAAAAsQFVVAbjQ//8L9EJVVR70CwAAHXQuAAAddLwAAB10/AIAHXT4CwAddOAvoB10ALjgH3QA9IIfdAC9Cx50QB8uBHTQB7gAdPQB4AK0vVXVC+D///8vQFVVVTkAAAAAAA
layout-dashboard AAAAAABAVQBVAfD/w/8PtJXDVh50gNcCHXSA11YddIDH/x90gAepBnSABwAA9OpDqgqgqsGrHwAA0AIdkGrQAh30/9MCHXSV1wIddIDXAh20lcNWHvD/w/8PQFUAVQEAAAAAAA
lightbulb AAAAAAAAgP8CAADwqg8AAHwAPQAAHQB0AAAOALAAAA4AsAAADgCwAAAdAHQAAHwAPQAA8AAPAADQQQcAAEAAAQAAAAAAAACAqgIAAICqAgAAAAAAAAAAaQAAAED/AQAAABQAAA
mouse-pointer-2 AAAAAABAAAAAAPALAAAAtL4BAACw5B8AAOAB/QYAwAKQfwCAAwD4C0AHAEA+AA8AAD0AHgDkHwAsQL8BADjABwAAtNABAADw4AAAANCxAAAAwHYAAACAPwAAAAAfAAAAAAAAAA
move-diagonal AAAAAAAAAAAAAAAAAAAAAACQqgEAAPD/AgAAAPgCAAAA7gIAAIDLAgAA4MICAAC4wAJAAy4AAICDCwAAgOMCAACAuwAAAIAvAAAAgP8PAABAqgYAAAAAAAAAAAAAAAAAAAAAAA
move-diagonal-2 AAAAAAAAAAAAAAAAAAAAQKoGAACA/w8AAIAvAAAAgLsAAACA4wIAAICDCwAAQAMuAAAAALiAAQAA4MICAACAywIAAADuAgAAAPgCAADw/wIAAJCqAQAAAAAAAAAAAAAAAAAAAA
move-horizontal AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAsA4ADABwDQA/ABAEAP/Kqqqj/8qqqqP/ABAEAPwAcA0AMACwDgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
move-vertical AAAAAAAAADwAAAAA/wAAAMD/AwAA8GkPAABgKAkAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAABgKAkAAPBpDwAAwP8DAAAA/wAAAAA8AAAAAAAAAA
separator-horizontal AAAAAAAAAAAAAAAAFAAAAAB9AAAAQP8BAADQwwcAAPAADwAAEAAEAAAAAAAAoKqqqgqgqqqqCgAAAAAAABAABAAA8AAPAADQwwcAAED/AQAAAH0AAAAAFAAAAAAAAAAAAAAAAA
separator-vertical AAAAAAAAAAAAAAAAKAAAAAAoAAAAACgAAAAAKAAAAHQoHQAAPSh8AEAPKPAB0AMowAfQAyjAB0APKPABAD0ofAAAdCgdAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAAAAAAAAAAAA
shirt AAAAAAAAeQBtAOC/AP4LuOFBSy4swP8DODgAqgAsOAAAACy0BgCQHvALAOAPAAsA4AAACgCgAAAKAKAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAACuqroAAPj/LwAAQFUBAA
square-dashed AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQAAAAAAEAAAAAR0AAAAHXQAAAAdAAAAAAAAAAAAAHQAAAAddAAAAB0QAAAABAAAAAAAdAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
building AFBVBQCA////AtCqqqoH4AEAQAvgYShJC+BhKEkL4AEAQAvgERREC+BxKE0L4AEAQAvgAQBAC+BxKE0L4BEURAvgAQBAC+CBqkIL4NHrRwvg0UFHC9DqqqsHgP///wIAUFUFAA
laptop AAAAAAAAAAAAAAAAAAAAQKqqqgDA////A9ABAEAH4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4Kqqqgvg////C7QAAAAeeFVVVS30////H5CqqqoGAAAAAAAAAAAAAA
lasso AAAAAAAA5P8bAAD+qr4AwBsA5APgAQBAC3QAAAAdPAAAADwsAAAAOCwAAAA4LAAAADg4AAAALPQLAAAetB4AgAt0LAD4AvD//38A0JeqBgBABwAAAAAfAAAAAC0AAAAAAAAAAA
lasso-select AAAAAAAA5P8bAAC+qr4AwBsA5APgAQBAC3QAAAAdPAAAADwsAAAAOCwAQAE4LADABzg4ANAvJPQL0LoAtB7Q4gd0LNBCH/D/06Y/0JfSvipAB9AfAAAfwAsAAC3AAwAAAAAAAA
list-checks AAAAAAAAAAAAAAAAAAAAAICQqgoA8OH/H3R8AAAA8B8AAADABwAAAAABAAAAAACgqgoAAKCqCgBAAAAAAOABAAAguAAAAPQuAAAA0Avg/x9AApCqCgAAAAAAAAAAAAAAAAAAAA
list-ordered AAAAAAAAAAAAAEABAAAA0AOpqgqAA/3/H4ADAAAAgAMAAADQCwAAAEABAAAAAACpqgoAAKmqCkAAAAAA4AcAAABgCwAAAEALAAAA0Af+/x/wH6mqCpAGAAAAAAAAAAAAAAAAAA
bike AAAAAAAAAAAAAAAAAAUAAABALwAAAEA/AAAAABoAAAC0AAAAAP4BAACAyysAAMBDPgAAQA8AANAvLfgHtLoorh4s4CgLOCzQaQc4LOBVCzi4uQBuLuAvAPgLAAUAUAAAAAAAAA
brush AAAAAAAAAADQHwAAAPQ+AAAAfTgAAEAfPQAA0EcfAAD00QcAAH30AQBAL30AANC7HwAA9OEHAIC/9AEA4Op+AACwgB8AAHSABwAAOIADAABs5QIAAPy/AAAAUAUAAAAAAAAAAA
bus AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqAbj+6u8HLLRABw8ttEAHDi20QAcdvf7qry69qqqqPi0AAAA4LRQAFThtv4B/LP3n6vYe6Ofq9gpAv4B/AAAUABUAAAAAAAAAAAAAAA
car AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAND/vwAA8KrqAgB0AIAbADgAAP4GLAAAlC8sAAAAOC0UABR4Lb8A/ni856rbPvjT/8cvQP8A/wEAKQBoAAAAAAAAAAAAAAAAAAAAAA
crown AAAAAAAAABQAAAAAfQAAEAC+AAS8QOsBPvyCw4I/uNuC5y50/QB/HbRkABkdsAAAAA7gAAAAC9ABAEAHwAIAgAOAq6rqAkD///8BAAAAAAAAVVVVAID///8CAFVVVQAAAAAAAA
hand AAAAAAAAAL4AAACU6xYAAP3XfwAAntf2CgCK1+I/AIrX4jgAiteieACKw6F4QAoBoHj0CwAAeKwPAAA4LS0AADh8BAAAOPABAAAtwAcAAA9AHwDQBwD4qvoBAJD/LwAAABAAAA
laptop-minimal AAAAAAAAAAAAAECqqqoB4P///wu0VVVVHnQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAdsKqqqg7Q////BwBUVRUAUFVVVQX8////P6SqqqoaAAAAAAAAAAAAAA
layout-list AAAAAABAVQAAAPD/Q6oGtJXD/x90gAdVAXSABwAAdIBHVQW0qsP/H/D/QlUFABUAAAAAFQAAAPD/QlUFtKrD/x90gEdVBXSABwAAdIAHVQG0lcP/H/D/Q6oGQFUAAAAAAAAAAA
locate AAAAAAAAACgAAAAAKAAAAAB9AQAA4P8LAAC4QS4AAB4AtABACwDgAEAHANAB6AMAwCvoAwDAK0AHANABAAsA4AAAHgC0AAC4QS4AAOD/CwAAQH0AAAAAKAAAAAAoAAAAAAAAAA
locate-fixed AAAAAAAAACgAAAAAKAAAAAB9AQAA4P8LAAC4QS4AAB4UtABAS//hAEDH19MB6NNBxyvo00HHK0DH19MBAEv/4QAAHhS0AAC4QS4AAOD/CwAAQH0AAAAAKAAAAAAoAAAAAAAAAA
monitor-off AAAAAAAsQFVVAbjg//8f/EJVVTmsCwAAOC0uAAB4LbgAAHgt4AIAeC2ACwB4LQAuAHgtALgAeC0A4AJ4LACACzi8qqovOOT//78AAAAo4AIAUH2FCwDw/w8uAFBVBTgAAAAAAA
palette AAAAAAAAkP8KAAD9qn8AQB8A5ALQApCAC/Dg8AEedPCRACw4UAAQOCwAALg4LBkAdDgsLgAAOCwJAAAtOABAqgt0AOD/AvAAsAUA0ALwAABAH9ABAAD96gEAAJC/AAAAAAAAAA
plane AAAAAAAAAABABQAAAOQfAAAAvR2ABkAfHuD/1kcLsKX/0QfgB1T0AUAvAH0AAPgAHQAA8AAdAEB5ACwA4C89OAD0lr84ANDb4nUAAO7BtwAA/EG7AAC0AD4AABAAAAAAAAAAAA
qr-code AAAAAABAFQBQAfB/KP0PtLUAXh50tAAeHXS1KF4d9H8o/R+QGiikBgAALAAAIKgvKQggqAopCAAAAAAAkBoUkAb0fyj8H3S1AF0BdLQAHgC0tSgeBPB/KA0dQBUABAQAAAAAAA
timer AAAUAAAAQP8BAAAAaQAAAAAAAAAAQKoBAAD0/x8AAH0AfQBADwDwAYADAMICwALAhwPQAfBBB+ABeEAL0AEUQAfQAQBAB8ADAMADQAsA4AEALgC4AAD4qi8AAJD/BgAAAAAAAA
arrow-big-down AAAAAAAAAAAAAABAqgEAAND/BwAA0FUHAADQQQcAANBBBwAA0EEHAADQQQcAgPpBrwLQqwDqB8AHANADQB8A9AEAfQB9AAD0QR8AANDXBwAAQP8BAAAAfQAAAAAAAAAAAAAAAA
arrow-big-left AAAAAAAAAAAAAAAABAAAAEAvAAAA0C8AAAD0KQAAAH14VQFAH/j/B9AHUFUL4AEAQAvgAQBAC9AHUFULQB/4/wcAfXhVAQD0KQAAANAvAAAAQC8AAAAABAAAAAAAAAAAAAAAAA
arrow-big-right AAAAAAAAAAAAAAAAUAAAAAD4AQAAAPgHAAAAaB8AQFUtfQDQ/y/0AeBVBdAH4AEAQAvgAQBAC+BVBdAH0P8v9AFAVS19AAAAaB8AAAD4BwAAAPgBAAAAEAAAAAAAAAAAAAAAAA
arrow-big-up AAAAAAAAAAAAAAAAfQAAAED/AQAA0NcHAAD0QR8AAH0AfQBAHwD0AcAHANAD0KsA6geA+kGvAgDQQQcAANBBBwAA0EEHAADQQQcAANBVBwAA0P8HAABAqgEAAAAAAAAAAAAAAA
cross AAAAAAAAQP8BAADAqgMAANBBBwAA0EEHAADQQQcAUOVBWwX0/wD/H2wVAFQ5LQAAAHgtAAAAeGwVAFQ59P8A/x9A5UFbAQDQQQcAANBBBwAA0EEHAADAqgMAAED/AQAAABQAAA
hand-grab AAAAAAAAAAAAAAAAAAAAAAAAAAAAAGkAAAC4/y4AAO7XuwEAjtfyHwBKw+E5oAtAoDj8CwBQeCwLAAA4LAUAADgsAAAAOHgAAAAt8AAAAA/QBwDQB0CvqvoBAPj/LwAAABQAAA
infinity AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA0H8A/Qf0+oKvHzyA6wI8LAC+ADgsAL4AODyA6wI89PqCrx/QfwD9BwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
pointer AAAAAAAA+AEAAADuAwAAAIoDAAAAigcAAACKfwAAAIr/bwEAitf7HwBKw+E5QAoAoDj0CwAAeKwPAAA4LS0AADh8BAAAOPABAAAtwAcAAA9AHwDQBwD4qvoBAJD/LwAAABAAAA
server-crash AFVVVQD0////H7yqqqo+LAAAAHgtCmAAeC0KdAB4LQAtAHi8Bh6QPvRLB+AfQMGrQgEAgepDAPQL0OEfvAa0kD4sAHgAeC0KHQB4LQoJAHgtAAAAeLyqqqo+9P///x9AVVVVAQ
server-off AFBVVQAs/P//H7ykqqo+/AIAAHitCwAAeC0uAAB4LbgAAHi8+gKpPvT/S/8fQFUuVAEAVbkAAPT//8IfvKqqSz4sAAAuOC0KALg0LQoA4AItAACAC7yqqqov9P///z9AVVVVAQ
sprout AAAAAAAAAABQAQAAAP0HAABAWwsAAMBDBwAAwIIHgP/R5gLQ6te/ANAB/gUAwAJ8AABAWz0AAAD9PwAAAJA5AAAAAHQAAAAAsAAAAACwAAAAVbVVAID///8CAFVVVQAAAAAAAA
alarm-clock-check AAAAAAAAAQBAAMADAMAD8EFqQQ985P8bPRi9QX4kAB8A9ACABwDQAsACAIID0AHARwfQ0fFBB9DBf0AH0AEfQAfAAgSAA4AHANACAC8A+ACA/5b/AtDS/4cHQAAUAAEAAAAAAA
alarm-clock-minus AAAAAAAAAQBAAMADAMAD8EFqQQ985P8bPRi9QX4kAB8A9ACABwDQAsACAIAD0AEAQAfQ0f9HB9CBqkIH0AEAQAfAAgCAA4AHANACAC8A+ACA/5b/AtDS/4cHQAAUAAEAAAAAAA
alarm-clock-plus AAAAAAAAAQBAAMADAMAD8EFqQQ985P8bPRi9QX4kAB8A9ACABxTQAsACKIAD0AEoQAfQ0f9HB9CBvkIH0AEoQAfAAiiAA4AHANACAC8A+ACA/5b/AtDS/4cHQAAUAAEAAAAAAA
asterisk AAAAAAAAAAAAAAAAAAAAAAAUAAAAACgAAAAAKAAAAAkooAAAfii9AAD0vh8AAID/AQAAgP8BAAD0vh8AAH4ovQAACSigAAAAKAAAAAAoAAAAABQAAAAAAAAAAAAAAAAAAAAAAA
bell-minus AAAAAAAAgP8CAADwqg8AAHwAHQAAHQAAAAAOAFQBAApA/x8ACwCpBgALAAAAQAsAgAGABwDAAtACAIAH8AAAAA/0qqqqH+D///8LAAAAAAAAAEEAAABA6wEAAAC+AAAAAAAAAA
bell-plus AAAAAAAAgP8CAADwqgMAAHwAUAAAHQCgAAAOAPQBAApA/x8ACwD5BgALAKAAAAsAoACABwAAANACAAAG8AAAAA/0qqqqH+D///8LAAAAAAAAAEEAAABA6wEAAAC+AAAAAAAAAA
binary AAAAAAAAAAAAAABUQAYAAP3CDwAAngMeAACKAx4AAIoHHgAA7kNuAAD4wb8AAAAAFQAABAAAAAB+QC8AALnAuwAAtMCiAAC0wKIAALTAtgAA/oN/AACpARUAAAAAAAAAAAAAAA
earth AAAAAAAAkP8GAAD9qn8AQC8A9AHQLgCAB/B4AEAPdPAL+B84QC6tLrwGOA44/B/0CzgsLKACOCwsAFQ5OLgB/i909EdbHvBATwcP0AJOhwdAH077AQD9r38AAJD/BgAAAAAAAA
git-branch-plus AAAAAAAAAABQAAAKAP0HAAoAXw8ACqQHHQBK/gcdANoLXw8A/gH9BwB+AFAAAC4AAAAADgAAAAAPAAAA0H8AoADw9QCgAHTQAfoKdNAB+grw9QCgANB/AKAAAAUAAAAAAAAAAA
history AAAAAAAQAFUAAHTg/wsAdL2VfgC0HwD0AfQHKNAD9H8oQAuQGigADgAAKAAdIAB4AB10APgCHXQAkA8dsAAABQ7gAQBAC8AHANADQB8A9AEAvZV+AADg/wsAAABVAAAAAAAAAA
image-minus AAAAAABAVQUAAOD/LwAAtFUFqSp0AAD9P3TgAgAAdLgLAAR0LA4AHXS4CxQddOBCvx10ANDnH3QA9IEfdAB9AB50QB8AHXTQBwAddPQBAB20vVVVHuD///8LQFVVVQEAAAAAAA
image-plus AAAAAABAVRXAAuD/f8ACtFUV6St0AAD9P3TgAsACdLgLwAJ0LA5AAXS4CxQEdOBCvx10ANDnH3QA9IEfdAB9AB50QB8AHXTQBwAddPQBAB20vVVVHuD///8LQFVVVQEAAAAAAA
option AAAAAABQVUBVBfT/wf8fUNVCVQUAgAMAAABABwAAAAALAAAAAA4AAAAAHQAAAAAsAAAAADgAAAAAdAAAAACwAAAAAOAAAAAA0AEAAADAAgAAAIBXBQAAQP8fAAAAVQUAAAAAAA
pencil AAAAAAAAAADgCwAAALwuAAAAHzgAAMAPOAAA8D4tAAB89A8AAB/gAwDAB/QAAPABPQAAfEAPAAAf0AMAwAf0AADgAT0AALRADwAAdNADAAA4+QAAAPwvAAAAvAEAAAAAAAAAAA
podcast AAAAAAAAGQBkAEAfAPQB0AcA0Afw0UFHD3S4AC4dOC0UeCwsHr60OCxO67E4HIrXojQAgNcCAACA1wIAAEDXAQAAQP8BAAAAfQAAAAAoAAAAQH0BAADQ/wcAAEBVAQAAAAAAAA
radio-receiver AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABVVVUA9P///x+8qqqqPiwAAAB4LQAAoHgtAACgeC0AAAB4vKqqqj70////H4BXVdUCQAIAgAEAAAAAAAAAAAAAAAAAAAAAAAAAAA
regex AAAAAAAAAAAQAAAAADgAAAAQOAAAALQ5LgAA4P8LAAAA/wEAAJD/BwAA9HofAABgOBQAAAA4AEAVACQA4L8AAAC05QEAAHTQAQAAdNABAAC05QEAAOC/AAAAQBUAAAAAAAAAAA
repeat-1 AAAAAAAAAAB4AAAAAPQBAAAA0AcAqqrqD9CvquoP8AEA0Ad0ABn0AXQALngAdAAoAAAAACgAHQAtKAAdQB8UAB3QBwBAD/CrqvoH8KuqqgDQBwAAAEAfAAAAAC0AAAAAAAAAAA
shield-alert AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEoQAvgAShAC+ABKEAL4AEoQAvgAShAC9ABAEAH0AEUQAfAAiiAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
shield-check AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEAQAvgAQBBC+ABgEcL4IHhQgvgwbtAC9BBL0AH0AEFQAfAAgCAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
shield-x AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEAQAvggYJCC+CB60IL4AG+QAvgAb5AC9CB60IH0IGCQgfAAgCAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
sigma AAAAAAAAAAAAAACkqhoAAP7/vwAAblW1AAB4AKAAAPAAUAAA0AIAAACABwAAAAAPAAAAAA8AAACABwAAANACAAAA8ABQAAB4AKAAAG5VtQAA/v+/AACkqhoAAAAAAAAAAAAAAA
square-mouse-pointer AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddABkAB10APgbAHQAtP4CdACw0C90AOBAP3QA0PEbdADAtwC0VYU/AOD/Dy8AQFUFHgAAAAAAAA
tv-minimal AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AAAB4LAAAADi8qqqqPuT///8bAAAAAAAAVFUVAAD8/z8AAFRVFQAAAAAAAA
wallet AAAAAABAVVVVAOD///8BtFVV1QJ0AADAAvT///8LtKqqqh50AAAAHXQAAAAddAAApC90AAC9PnQAAB14dAAArTp0AAD4L3QAAAAddAAAAB20VVVVHuD///8PQFVVVQEAAAAAAA
webcam AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADvsAD0IHrQgfQ0YJHB+DRQUcL0MGCQwfAQv+BB4ADacACQA8A8AEAfQB9AAD0/x8AAEC+AQAAACgAAACkvhoAAPz/PwAAUFUFAA
code-xml AAAAAAAAAAAAAAAAQAEAAACAAgAAAMACAAAA0AEAAAvg4ADAB7DQA/ABdEAPfAA4AD18ACwAPfABHUAPwAcO0AMACwvgAABABwAAAIADAAAAgAIAAABAAQAAAAAAAAAAAAAAAA
layout-template AAAAAABAVVVVAfD///8PtFVVVR50AAAAHXQAAAAddAAAAB20qqqqHvD///8PAFVVVQAAVABQAPD/H/wPtKourR50ACgeHXQAKB4ddAAoHh20VS1eHvD/L/0PQFUFVAEAAAAAAA
lightbulb-off AAAAAAAsgP8CALjgqg8A4EIAPQCACwB0AAAvALAAAL8AsAAA7gKwAACdC3QAAHwuOAAA8LgAAADQ4QIAAECACwAAAAAuAACAqroAAICq4gIAAACACwAAaQAuAED/ATgAABQAAA
power-off AAAAAAAsACgAALgAKAAA4AIoAACACyhAAEAvKNABwLsAwAPg4QJAC7CACwAOdAAuAB10ALgAHXQA4AIddACACw2wAAAuBOABALgAwAcA4AJAHwD0CwD9qm8uAJD/BjgAAAQAAA
square-terminal AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQoAAAddLgAAB108AEAHXS4AAAddCwAAB10AP4HHXQAqQIddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
star-half AAAAAAAAACwAAAAAHgAAAAALAAAAgAcAAADQAgAAlP4BAAD8awAAAHwAAAAA8AEAAADABwAAAAAPAAAAAB0AAAAADgAAAAAOFAAAAIsvAAAA/wYAAABvAAAAAAUAAAAAAAAAAA
bug AAAAAAAAsBQOAADg/wsAIMDXAwh00EEHHbDg/wsO4LqqrguAHwD0AgAOFLAAAAoooAD8CyjgP6gLKOAqAA4osAAAHii0AMA/KPwD4PV9Xwu00P8HHnQAVQAdEAAAAAQAAAAAAA
glasses AAAAAAAAAAAAAAAAAAAAAGQAGQAAfwD9AIAHANACwAIAgAPQAQBAB+AaAKQL9L8A/h+44L4LLiyA/wI4LIDXAjgsgMMCOLjgggsu4L8A/gtAGgCkAQAAAAAAAAAAAAAAAAAAAA
ghost AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADAMAD0AEAQAfQQQBBB+DRQUcL4NFBRwvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvg9YJfC9C+674HwA998AMAAAAAAA
ticket AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAsAA4LQBQAHi8AAAAPuQCUIAbgAOwwAKAA7DAAuQCUIAbvAAAAD4tAFAAeCwAsAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
monitor-speaker AAAAAAAAAAAAAAAAUKoGAAD0/y+ganhVObhqKAA4LAAoEHgtACg4eC0AKBB4LQAoAHgtACgAeC0AKHx4vBoovXj0fyh8eEAFKAA4AAR4VTkAf/T/LwAZUKoGAAAAAAAAAAAAAA
chevrons-up-down AAAAAAAAAAAAAAAAFAAAAAB9AAAAQP8BAADQwwcAAPQAHwAAPAA8AAAEABAAAAAAAAAAAAAAAAAEABAAADwAPAAA9AAfAADQwwcAAED/AQAAAH0AAAAAFAAAAAAAAAAAAAAAAA
scale AAAAAAAAAAAAAAAAKAAAAAA8AAAAkP8GAPT/vv8f4Bso5AvAByjQA9ALKOAH4A4osAuwHSh0Dng8KDwtPHgoLTy8fii9PuQbKOQbAAAoAAAAVH0VAAD8/z8AAFRVFQAAAAAAAA
circle-slash-2 AAAAAAAAkP8GOAD9qn8uQB8A9AvQAgDgB/AAALgPdAAALh04AIALLCwA4AI4LAC4ADgsAC4AOCyACwA4OOACACx0uAAAHfAuAAAP0AsAgAfgHwD0Abj9qn8ALJD/BgAAAAAAAA
cloud-fog AAAAAAAAUAEAAAD+LwAA0Fv5AADwAdADAHgAQAsAPAAA/wIsAACpDywAAAAtLAAAADg4AAAAOLQAAAA44AAAAC1ApKoKDwD4/w8BAAAAAAAAQFUVAADQ/z8AAEBVFQAAAAAAAA
cloud-moon AAAAAAAAAAAAAAAA4AcAAAC4CwAAAF4HAAAASwcAAEAHCwAAQAO9GgAAAPQ/QKoAACzg/wcAHrRAD9ALPABt0AEsAPwHACwAUA8ALAAADgB4AAAOAOCqqgsAgP//AgAAUBUAAA
cloud-sun AAAAAAAAACgAAAAAKAAAQAIogAGACwDgAgAOALAAAED/AQAAQOsHAAAAAA8AQKoADirg/wcNKrRADwQAPABtAAAsAPwHACwAUA8ALAAADgB4AAAOAOCqqgsAgP//AgAAUBUAAA
cloudy AAAAAAAAABUAAADQ/wEAAPTVCwAALAAeAAD+G/wLgK++pC7gAuACOLQAgAcQOAAArwEsAADpCywAAAAuLAAAADg8AAAAOHgAAAA48AEAACzQW1VVHwD+//8HAFBVVQAAAAAAAA
tornado AAAAAAAAAAAAAJCqqqoG9P///x9AVVVVAQBQVQUAAP7/vwAAqapqAAAAAAAAAICqqgEAgKqqAQAAAAAAAACpBgAAQP8PAAAAVAEAAAABAAAA0A8AAABABgAAAAAAAAAAAAAAAA
clipboard-check AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAQAvgAQBAC+ABAEAL4AFAQgvgAdBDC+DR9UEL4IF/QAvgAR5AC+ABAEAL4AEAQAvQAQBAB9CqqqoHgP///wIAUFUFAA
expand AAAAAABQFQBUBfR/AP0f9BcA1B/0CwDgH3QuALgddLgALh0Q4EELBABAAAEAAAAAAAAAAAAAAABAAAEAEOBBCwR0uAAuHXQuALgd9AsA4B/0FwDUH/R/AP0fUBUAVAUAAAAAAA
octagon-pause AABVAAAA9P8fAAC9qn4AQAsA4AHQAgCAB7QAAAAePABBADwsQMMBOC2A1wJ4LYDXAngtgNcCeC2A1wJ4LEDDATg8AEEAPLQAAAAe0AIAgAdACwDgAQC9qn4AAPT/HwAAAFUAAA
panel-left-close AAAAAABAVVVVAeD///8LtOVWVR500AEAHXTQAQAddNABBB100AEOHXTQgQcddNDhAh100OECHXTQgQcddNABDh100AEEHXTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
panel-left-open AAAAAABAVVVVAeD///8LtOVWVR500AEAHXTQAQAddNBBAB100MECHXTQgQsddNABLh100AEuHXTQQQsddNDBAh100EEAHXTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
person-standing AAAAAAAAABQAAAAAfQAAAAC+AABABn2QAUC/Vf4BAPj/LwAAQH0BAAAAKAAAAAAoAAAAACgAAAAAPAAAAAC+AAAAQOsBAACAwwIAANCCBwAA4AALAACwAA4AABAABAAAAAAAAA
rectangle-ellipsis AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCriqqqovLAAAADgtAAAAeC0AAAB4LRgoJHgtGCgkeC0AAAB4LQAAAHgsAAAAOLiqqqouoKqqqgoAAAAAAAAAAAAAAAAAAAAAAAAAAA
shrink AAAAAAAQAAAABLRAAAEe4NJBhwuA20HnAgD+Qb8AQP1BfwHQ/0H/B0BVAFUBAAAAAAAAAAAAAEBVAFUB0P9B/wdA/UF/AQD+Qb8AgNtB5wLg0kGHC7RAAAEeEAAAAAQAAAAAAA
skull AAAAAAAAABQAAADQ/wcAAPiWLwAALgC4AIAHANACwAIAgAPQAQBAB9CRQUYH0PHDTwfQ8cNPB8CSQYYDgAcU0AIADzzwAAAOPLAAAB4AtAAAfQB9AAC0qh4AAOD/CwAAAFUAAA
clipboard-x AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAQAvgAQBAC+ABAEAL4MHDQwvgQf9BC+ABfUAL4AH/QAvggddCC+BBQUEL4AEAQAvQAQBAB9CqqqoHgP///wIAUFUFAA
vibrate AAAAAAAAAAAAAAAAAAAAAECqAQAA4P8LAACwAA4ALLQAHji4tAAeLvC0AB4PfLQAHj18tAAePfC0AB4PuLQAHi4stAAeOACwAA4AAOD/CwAAQKoBAAAAAAAAAAAAAAAAAAAAAA
bell-ring AAAAAADggP8CC7Dwqg8OeHwAPS08HQB0PCwOALA4HA4AoDQECwDgEAALAOAAQAsA4AGABwDQAtACAIAH8AAAAA/0qqqqH+D///8LAAAAAAAAAEEAAABA6wEAAAC+AAAAAAAAAA
clipboard-copy AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAQAvgAQBAC+ABAAIH4AHABwDgAfBWAOAB+P8H4AH0qgHgAdADAOABQAcG4AEAQAvQAQBAC9CqqqoHgP///wIAUFUFAA
circle-check AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAABB04AAAOLCwAgAc4LGDgATgs8LkAOCzALwA4OAAGACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
tent AAAAAAAAAEEAAABA1wEAAAD/AAAAAH0AAAAAPAAAAAC+AAAAQOsBAACAwwIAANCCBwAA8AAPAAB4AC0AACw8OAAAHr60AEAL6+ABwIPXwgPk1paXG/z///8/VFVVVRUAAAAAAA
chevrons-down-up AAAAAAAAAAAAAAAUABQAAHwAPQAA9EEfAADQ1wcAAED/AQAAAH0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB9AAAAQP8BAADQ1wcAAPRBHwAAfAA9AAAUABQAAAAAAAAAAAAAAA
forward AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAcAAAAAHwAAAAB8AAAAAPABAKmq+gdAv6r6B8ADAPAB0AEAfADgAQAfAOABQAcAkAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
reply AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADQAQAAAPQAAAAAPQAAAEAPAAAA0K+qagDQr6r+AUAPAMADAD0AQAcA9ABACwDQAUALAAAAAAYAAAAAAAAAAAAAAAAAAAAAAAAAAA
reply-all AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAcKAAAAB8eAADAhwsAAPDhAgAAfPiqqgJ8+KrqD/DhAgAtwIcLADgAHx4AOAAcKAB4AAAAACQAAAAAAAAAAAAAAAAAAAAAAAAAAA
hand-metal AAAAAAAAUAAAAAD9AQAAAJ4DQAYAigfQLwCKf+A4AIr/v3gAite7eACK16J4QErDoXj0C0CgeKwPAAA4LS0AADh8BAAAOPABAAAtwAcAAA9AHwDQBwD4qvoBAJD/LwAAABAAAA
square-function AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQA4AcddAC4Ah10ACwAHXRAvgEddND/Ax10AG0AHXQALAAddAAsAB10gB8AHXTQBwAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
smartphone-charging AEBVAQAA+P8vAACuqroAAA4AoAAACgCgAAAKAKAAAAp0oAAACjygAAAKHqAAAEqvoQAASvqhAAAKtKAAAAo8oAAACh2gAAAKAKAAAAoAoAAADgCgAACuqroAAPj/LwAAQFUBAA
import AAAAAAAAAAAAAAAAKAAAkGooqQb4fyj9LywAKAA4LQAoAHgtACgAeC1gKAl4LfBpD3gt0P8HeC1A/wF4LQB9AHgtAAAAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
currency AAAAAAAQAAAABLQAVQAe4OL/iwuAv1X+AgAfAPQAgAcA0ALAAgCAA9ABAEAH0AEAQAfQAQBAB9ABAEAHwAIAgAOABwDQAgAfAPQAgL9V/gLg4v+LC7QAVQAeEAAAAAQAAAAAAA
mountain AAAAAAAA4AIAAAD0BwAAAHgPGQAALF0/AAAd/HsAAA70sQAAC1DgAEAHANABgAMAwALAAgCAA9ABAEAH4AAAAAuwAAAADnQAAAAdPAAAADxsVVVVOfz///8/UFVVVQUAAAAAAA
mountain-snow AAAAAAAA4AIAAAD0BwAAAHgPGQAALF0/AAAd/HsAAA70sQAAC1DgAEAHANABgAMA0ALAAy30A9BP/74H4P3XCwuw9AEBDnQAAAAdPAAAADxsVVVVOfz///8/UFVVVQUAAAAAAA
rocking-chair AAAAAAB0AAAAALAAAAAA4AAAAADQAQAAAMACAAAAgAMAAABABwAAAAALAAAAAA4AAAAA/f+/AAD0qm8AALQAHgAAOAAsAAAtAHgAdA4AsB3gCwDgC0C/qv4BAOT/GwAAAAAAAA
graduation-cap AAAAAAAAAAAAAAAAAAAAAABpAAAAkP8GAAD9gn8A0B8A9Af8AQBAP3wAAAA9+AYAkH+AbwD5egD+1794AEr/oXgADhSwNABtAHkAAPT/HwAAQKoBAAAAAAAAAAAAAAAAAAAAAA
megaphone AAAAAAAAAAAAAQAAAJAPAAAA+R6QqvovHfD+qgEddLQAAB10tAAAHXS0AAAddLQAAB20tQEAHeD//wYdQK+rfx0ATgf0HwAdD4ALACwtAAAAeCwAAADwLgAAANALAAAAAAAAAA
timer-reset AAAUAAAAQP8BAAAAaQAAAAAAAAAAQKoBAAD0/x8AAH0AfQBACxTwAYADKMAC0AIogAPQAShAB5AAKEAHAAAUQAeQqgBAB+D/AcAD4AcA4AHgLwC4AOD5qi8A0JD/BgAAAAAAAA
flag-triangle-left AAAAAAAAAAB9AAAA0L8AAAD9oQAA0B+gAAD9AaAAQB8AoACAGwCgAAC+AaAAAOAboAAAAL6hAAAA4LsAAAAAvgAAAACwAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAA
flag-triangle-right AAAAAAAAfgAAAAD+BwAAAEp/AAAACvQHAAAKQH8AAAoA9AEACgDkAgAKQL4AAArkCwAASr4AAADuCwAAAL4AAAAADgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAAA
quote AAAAAABAFQBVAeD/Qf8LtJXDVh50gMMCHXSA1wIddIDXAh10gNcCHXSA1wIddIDHAh3wh4cfHYCLBz0dAIsDOB2Qi0MuHfTCwgsOdODRgge0vsDmAvAfwH8AQAEABQAAAAAAAA
landmark AAAAAAAAQL4BAADk6xsAQL4AvgHgCwDgC/T///8foKqqqgoAAAAAAABFglEAAIrXogAAiteiAACK16IAAIrXogAAiteiAACK16IAAEqCoQAAAAAAAJCqqqoG9P///x9AVVVVAQ
alarm-clock-off AAAAAAAsAABAALgAAMAD8AJpQQ+8C/4bPRguQH4kAL8A9ACA5wLQAsCCC4AD0AEuQAfgALhAB+AA4EIH0AGACwLAAgAuAIAHALgAAB8A+AKAv5WvC9Dh/wcuQABVADgAAAAAAA
bookmark-minus AAAAAAAAVFUVAAD///8AgFdV1QKAAwDAAoADAMACgAMAwAKAQ6rBAoDT/8cCgANVwAKAAwDAAoADAMACgAMAwAKAAwDAAoADacACgJP/xgKA+4LvAkAvAPgBAAUAUAAAAAAAAA
bookmark-plus AAAAAAAAVFUVAAD///8AgFdV1QKAAwDAAoADKMACgAMowAKAQ77BAoDT/8cCgAN9wAKAAyjAAoADFMACgAMAwAKAAwDAAoADacACgJP/xgKA+4LvAkAvAPgBAAUAUAAAAAAAAA
list-minus AAAAAAAAAAAAAAAAAAAAoKqqCgD0//8PAAAAAAAAAAAAAAAAAAAAAAAAAAAAoKoKqgqgqgqqCgAAAAAAAAAAAAAAAAAAAAAAAAAA9P//DwCgqqoKAAAAAAAAAAAAAAAAAAAAAA
list-plus AAAAAAAAAAAAAAAAAAAAoKqqCgD0//8PAAAAAAAAAAAAAAAAAACgAAAAAKAAoKoK+gqgqgr6CgAAAKAAAAAAoAAAAAAAAAAAAAAA9P//DwCgqqoKAAAAAAAAAAAAAAAAAAAAAA
list-x AAAAAAAAAAAAAAAAAAAAoKqqCgD0//8PAAAAAAAAAAAAAAAAAAAKCgAAAK4LoKoK+AKgqgr4AgAAAK4LAAAACgoAAAAAAAAAAAAA9P//DwCgqqoKAAAAAAAAAAAAAAAAAAAAAA
badge-check AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4AAABAv0AAAOHzwAgAc8LGDgATgs8LkAODzALwA89AAGAB/gAAAAC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
gem AAAAAAAAVFUVAAD///8AgJfX1gLgwoKDC7TQQQcefOVVWz38////P3z1VV89tOAACx7g0UFHC4DHgtMCAI/D8gAAbdd5AAB46y0AAPD/DwAA0P8HAABA/wEAAAC+AAAAAAAAAA
chevron-first AAAAAAAAAAAAAAAAAAAAAAAAAAAAGAAkAAAsAC4AACyACwAALOACAAAsuAAAACwtAAAALC0AAAAstAAAACzQAgAALEALAAAsAC0AABgAJAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevron-last AAAAAAAAAAAAAAAAAAAAAAAAAAAAGAAkAAC4ADgAAOACOAAAgAs4AAAALjgAAAB4OAAAAHg4AAAAHjgAAIAHOAAA4AE4AAB4ADgAABgAJAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
settings-2 AAAAAAAAAAAAAAAVAAAAQP8BAADQ1gMAANCB//8B0IGrqgHA6wIAAEC/AAAAAAAAAAAAAAAAAAAAAP4BAACA6wNAqupCB4D//0IHAADAlwcAAED/AQAAAFQAAAAAAAAAAAAAAA
wand AAAAAAAAAEAHAAAAQAcAAABJhwEAAC7gAgAAOLAAAFABARUA8EMHPwBQAQEVAAAooAAAAC7gAgCAS4cBAOBCBwAAuEAHAAAuAAAAgAsAAADgAgAAALQAAAAAEAAAAAAAAAAAAA
folder-open AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qAS0AqeoHLQAAQActQKqqCy30//8vLXhVVTktLQAAOC0OAAA8LQUAACwtAAAAHSwAAAAObFVVVQv4////B5CqqmoBAAAAAAAAAAAAAA
text-wrap AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqqgGgqqr6BwAAAAAPAAAABB0AAAAPHQAAwEcP9P/x/wegquCrAAAAgAsAAAAADgAAAAAAAA
timer-off AAAUAAAsQP8BALgAaQAA4AIAAACAS6oBAAD+6x8AAPgAfQAA4BbwAUCBL8ACwAI+gAfQAbhAB+AA4EIL0AGASwfQAQBuB8ACAPgDQAsA4AIALgCACwD4qgcuAJD/AjgAAAAAAA
arrow-left-right AAAAAAAAEAAAAAB4AAAAAC4AAABACwAAAND///8H0K+qqgZAHwAAAAB9AAAAAHQAAAAAAAAdAAAAAH0AAAAA9AGQqqr6B9D///8HAAAA4AIAAAC4AAAAAB0AAAAABAAAAAAAAA
clock-1 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAD4AR04APgBLCwAuAA4LAB4ADgsACgAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-10 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04UCgALCzwLgA4LJAvADgsACkAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-11 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdEAvAB04QC8ALCwALgA4LAAtADgsACgAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-12 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAAoADgsACgAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-2 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgFLCwAuA84LAD4AjgsAGgAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-3 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAC4CjgsAKgKOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-4 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAB4ADgsAPgCOCwAkA84OAAABSx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-5 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAAoADgsAHgAOCwAtAA4OADgASx0AMABHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-6 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAAoADgsACgAOCwAKAA4OAAoACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-7 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAAoADgsAC0AOCwAHgA4OEALACx0QAMAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-8 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAAtADgsgC8AOCzwBgA4OFAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-9 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LKAuADgsoCoAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
scan AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXQAAAAdIAAAAAgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgAAAACHQAAAAddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
scan-line AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXQAAAAdIAAAAAgAAAAAAAAAAAAAAKiqKgAAqKoqAAAAAAAAAAAAAAAgAAAACHQAAAAddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
pin AEBVAQAA+P8vAACuqroAAA4AsAAAvgC+AAD4QS8AANBBBwAA0EEHAADQQQcAAOBBCwAAvQB+AEAfAPQBgAMAwAKAq6rqAkD///8BAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
carrot AAAAAAAAAIALAAAA0B8AAADwPAAAALA4AAAA+fwHAND/vy8AtJEPPAAtAL4vAA8A/QeACygsAMAvtB0A0HXgDwDwEMAHALQA9AEAeEB+AAA4+QsAAPx/AAAAvAYAAAAAAAAAAA
drumstick AAAAAAAAAJD/AgAA+KoPAAAuAC0AgAsAOADQAgA4AOAAADkAsADgPwCwALwZALAAHgAAtAALAED9QQcA9N+rCwB8Rf8HACzQBwAAfNABAAD00QEAAND7AAAAQH8AAAAAAAAAAA
subscript AAAAAAAAAAAAAAAAAAAAkAAUAADQAi4AAECLCwAAAP4CAAAA+AAAAAD+AgAAQIsLpAHQAi79B5AAFE0HAAAAgAcAAAD4AgAAAG0AAAAA/QcAAACpBgAAAAAAAAAAAAAAAAAAAA
egg AAAAAAAAQP8BAADg6wsAALgALgAALQB4AAAPAPAAQAcA0AGAAwDAAsACAIAD0AEAQAfQAQBAB+ABAEAL0AEAQAfQAQBAB8ADAMADQAsA4AEALgC4AAD4qi8AAJD/BgAAAAAAAA
superscript AAAAAAAAAAAAAAAAAAAAAAAApAAAAAD9AwAAAF0HAAAAgAcAAAD0ApAAFH0A0AIuvQZAiwupBgD+AgAAAPgAAAAA/gIAAECLCwAA0AIuAACQABQAAAAAAAAAAAAAAAAAAAAAAA
signal AAAAAAAAAAAAAAAAAAAQAAAAADQAAAAAeAAAAAB4AAAAOHgAAAA4eAAAADh4AAAoOHgAACg4eAAAKDh4ABQoOHgALCg4eAAsKDh4ACwoOHgcLCg4NAQUFBQQAAAAAAAAAAAAAA
signal-high AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAOAAAAAA4AAAAADgAAAAoOAAAACg4AAAAKDgAABQoOAAALCg4AAAsKDgAACwoOAAcLCg4AAQUFBQAAAAAAAAAAAAAAA
signal-low AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABQAAAAALAAAAAAsAAAAACwAAAAcLAAAAAQUAAAAAAAAAAAAAAAAAA
signal-medium AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAoAAAAACgAAAAAKAAAABQoAAAALCgAAAAsKAAAACwoAAAcLCgAAAQUFAAAAAAAAAAAAAAAAA
signal-zero AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAcAAAAAAQAAAAAAAAAAAAAAAAAAA
text-cursor AAAAAAAA/II/AACk/xoAAAB9AAAAADwAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAA8AAAAAH0AAACk/xoAAPyCPwAAAAAAAA
text-cursor-input AAAAAAAAAAAAAAAZGQAAAP4vAAAA5AYAAADQAVUA9NPx/x+80ZGqPizQAQB4LdABAHgt0AEAeC3QAQB4vNGRqj700/H/HwDQQVUBAOQGAAAA/i8AAAAZGQAAAAAAAAAAAAAAAA
package-check AAAAAAAAAL4AAADg6wsAAP1BfgCQ7wv0BvBCfoAP9Av05h+0foC/HnT0lh8ddID/Ah10ADwAAHQAKAAQdAAoADh0ACgJHvACKK0LkB8o+AIAvWlQAADg/wIAAAC+AAAAAAAAAA
package-minus AAAAAAAAAL4AAADg6wsAAP1BfgCQ7wv0BvBCfoAP9Av05h+0foC/HnT0lh8ddID/Ah10ADwAHXQAKAAIdAAoAAB0ACipKvACKP0/kB8oAAAAvWkBAADg/wMAAAC+AAAAAAAAAA
package-plus AAAAAAAAAL4AAADg6wsAAP1BfgCQ7wv0BvBCfoAP9Av05h+0foC/HnT0lh8ddID/Agh0ADwAAHQAKMACdAAowAJ0ACjpK/ACKP0/kB8owAIAvWnBAgDg/0MBAAC+AAAAAAAAAA
package-search AAAAAAAAAL4AAADg6wsAAP1BfgCQ7wv0BvBCfoAP9Av05h+0foC/HnT0lh8ddID/Agh0ADwAAHQAKPQHdAAovQ90ACgdHfACKB0ekB8o/B8AvSmQPQDg/wEQAAC+AAAAAAAAAA
package-x AAAAAAAAAL4AAADg6wsAAP1BfgCQ7wv0BvBCfoAP9Av05h+0foC/HnT0lh8ddID/Agh0ADwAAHQAKBgYdAAofC50ACjwC/ACKOAHkB8ouB8AvSksLADgfwAAAAC+AAAAAAAAAA
cookie AAAAAAAAkC8EAAD9Pg0EQB84BB3QArQAAPAA0C8AdNBBPh04QAB4BCwAALQALAAo0CssAChAPiwsAAA4OBQABCx0AAUNHfAADQAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
align-center-horizontal AAQAAACA/wEAANDqAwAA4IEHqQHggYf/A+CBx0IH0EDDAQdAAEEAAQAAAAAAqKqqqiqoqqqqKgAAAAAAQABBAAHQQMMBB+CBx0IH4IGH/wPggQepAdDqAwAAgP8BAAAAFAAAAA
align-center-vertical AAAAAAAAACgAAJAaKKQG+H8o/S9sBShQOSwAKAA4LQAoAHi8GiikPvR/KP0fQAUoUAEAACgAAAB+KL0AQBso5AGAAyjAAoADKMACgAco0AJAfyj9AQAUKBQAAAAoAAAAAAAAAA
align-end-horizontal AAQAAACA/wEAANDqAwAA4IEHAADggQcAAOCBBwAA4IEHVQDggUf/AuCBx5YH4IHHQgvggddCC+CB10IL4IHXQgvQgcNCB9DrgusHQKoAqgEAAAAAAKSqqqoa/P///z9QVVVVBQ
align-end-vertical AAAAAAAAAAAANJCqqhZ4+P//f3hsVVW1eCwAAKB4LQAAoHi8qqq6ePT//y94QFVVAXgAAFABeABA/y94AMCqungA0AGgeADQAaB4ANBWtXgAgP9/eAAAqRZ4AAAAADQAAAAAAA
align-start-horizontal UFVVVQX8////P6SqqqoaAAAAAABAqgCqAdDrgusH0IHDQgfggddCC+CB10IL4IHXQgvggcdCC+CBx5YH4IFH/wLggQdUAOCBBwAA4IEHAADggQcAANDqAwAAgP8BAAAAEAAAAA
align-start-vertical AAAAAAAcAAAAAC2UqqoGLf3//y8tXlVVOS0KAAA4LQoAAHgtrqqqPi34//8fLUBVVQEtQAUAAC34/wEALa6qAwAtCkAHAC0KQAcALV6VBwAt/f8CAC2UagAAHAAAAAAAAAAAAA
align-horizontal-justify-center AAAAAAAAACgAAAAAKAAAkBooAAD4PygAACx0KPQbLbQovT4ttCgdOC20KB54LbQoHngttCgeeC20KB54LbQoHTgttCi9Pix0KPQb+D8oAACQGigAAAAAKAAAAAAoAAAAAAAAAA
align-horizontal-justify-end AAAAAAAAAAAANAAAAAB4kBoAAHj4PwAAeCx04C94LbS4ungttDiweC20KKB4LbQooHgttCigeC20KKB4LbQ4sHgttLi6eCx04C94+D8AAHiQGgAAeAAAAAB4AAAAADQAAAAAAA
align-horizontal-justify-start AAAAAAAcAAAAAC0AAAAALaQGAAAt/R8AAC0OLPQbLQoovT4tCigdOC0KKB54LQooHngtCigeeC0KKB54LQooHTgtCii9Pi0OLPQbLf0fAAAtpAYAAC0AAAAAHAAAAAAAAAAAAA
align-horizontal-space-around AAAAAADQAAAAB+ABAEAL4AEAQAvgAQBAC+BB/0EL4MHrQwvg0UFHC+DRQUcL4NFBRwvg0UFHC+DRQUcL4NFBRwvgwetDC+BB/0EL4AEAQAvgAQBAC+ABAEAL0AAAAAcAAAAAAA
align-horizontal-space-between AAAAAAB0AAAAHXQAAAAdtCoAAB30/wAAHXTQAf0fdNABrx900EEHHXTQQQcddNBBBx100EEHHXTQQQcddNBBBx100AGvH3TQAf0f9P8AAB20KgAAHXQAAAAddAAAAB0AAAAAAA
align-vertical-justify-center AABVAAAA9P8fAAC4qi4AACwAOAAALAA4AAB8VT0AAPT/HwAAUKoFAAAAAAAAqKqqqiqoqqqqKgAAAAAAAKSqGgBA////AYBXVdUCgAMAwAKAAwDAAkCrquoBAP7/vwAAUFUFAA
align-vertical-justify-end AABVAAAA9P8fAAC4qi4AACwAOAAALAA4AAB8VT0AAPT/HwAAUKoFAAAAAAAAAKmqagBAr6r6AYADAMACgAMAwAKAAwDAAkCvqvoBAKmqagAAAAAAAKSqqqoa/P///z9QVVVVBQ
align-vertical-justify-start UFVVVQX8////P6SqqqoaAAAAAAAAoKoKAAD4qi8AACwAOAAALAA4AAAsADgAALiqLgAAoKoKAAAAAAAAAKSqGgBA////AYBXVdUCgAMAwAKAAwDAAkCrquoBAP7/vwAAUFUFAA
align-vertical-space-around AAAAAAAAAAAAAKSqqqoa/P///z9QVVVVBQAAAAAAAEBVAQAA9P8fAAB8VT0AACwAOAAALAA4AAB8VT0AAPT/HwAAQFUBAAAAAAAAUFVVVQX8////P6SqqqoaAAAAAAAAAAAAAA
align-vertical-space-between AAAAAABUVVVVFfz///8/VH1VfRUALAA4AAAsADgAAHxVPQAA9P8fAABAVQEAAAAAAAAAAAAAAABUVRUAAP///wCAV1XVAoADAMACgAMAwAKUV1XVFvz///8/VFVVVRUAAAAAAA
stretch-horizontal AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4LQAAAHi8qqqqPvT///8fQFVVVQEAVVVVAPT///8fvKqqqj4sAAAAeC0AAAB4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
stretch-vertical AAQAEACA/0H/AtDqw6sH4IHXQgvggddCC+CB10IL4IHXQgvggddCC+CB10IL4IHXQgvggddCC+CB10IL4IHXQgvggddCC+CB10IL4IHXQgvggddCC9Dqw6sHgP9B/wIAFAAUAA
align-vertical-distribute-center AAAAAAAAAAAAAABQqgUAAPT/HwAAfFU9APwvAPg/qC4AuCoAuKouAAD0/x8AAABVAAAAUFUFAAD+/78AQKuq6gHoAwDAK/wDAMA/gFdV1QJA////AQCkqhoAAAAAAAAAAAAAAA
align-vertical-distribute-end AAAAAAAAAAAAAABQqgUAAPT/HwAAfFU9AAAsADgAACwAOACkvqq+Gvz///8/UFVVVQUAUFUFAAD+/78AQKuq6gGAAwDAAoADAMACkFdV1Qb8////P6SqqqoaAAAAAAAAAAAAAA
align-vertical-distribute-start AAAAAAAAAAAAAKSqqqoa/P///z9QfVV9BQAsADgAACwAOAAAuKouAAD0/x8AAABVAABQVVVVBfz///8/pKuq6hqAAwDAAoADAMACgFdV1QJA////AQCkqhoAAAAAAAAAAAAAAA
tree-palm AAAAAAAAVAAAAID/BwAA8JYfAAB4AHyqAKxX9P8H/P+/QB9kvvpQPEAL+Po+wAPu/z/QgcsCANDhggMA0LqJAwDAL44DAEALjgMAAACOAwAAAIsDAABA6wIAAED/AQAAABQAAA
locate-off AAAAAAAsACgAALgAKAAA4AJ9AQCAC/4LAAAuQC4AAL4AtAAA6wLgAECHC9AB6AMuwCvoA7jAK0AH4IIBAAuACwAAHgAuAAC4Qb4AAOD/6wIAQH2ACwAAKAAuAAAoADgAAAAAAA
waves AAAAAAAAAAAAAABQAUAFGPgv9C/8b/l/OaAGkAoAAAAAAAAAAAAAAACQBpAGGPkv+D/8L/hvJJAGkAYAAAAAAAAAAAAAAACQBpAKbP1v+T/4H/gvJFABQAUAAAAAAAAAAAAAAA
keyboard AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4LUrDoXgtBUFQeC0AAAB4LWAoCXgtYCgJeC0AAAB4LaSqGngt/P8/eCxQVQU4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
baseline AAAAAAAAAAAAAAAAFAAAAAA8AAAAAH0AAAAA7wAAAEDXAQAAwIIDAADQQQcAAPCqDwAAtKoeAAAsADgAAB0AtAAACgCgAAAAAAAAAFVVVQDQ////B0CqqqoBAAAAAAAAAAAAAA
rocket AAAAAAAAAACgPwAAAP46AADQGzgAAPQBLABkfQAtAP8fAA6ARwtAC8CCA9AD0OsC9AGQ6gd+AABA7x8AAAW9LQDQPygsAOB1KB0AtHS4DwB0PvgCAPgbFAAAZAEAAAAAAAAAAA
dice-1 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAoAB10ACgAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
dice-2 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAR10AEAHHXQAAAEddAAAAB10AAAAHXRAAAAddNABAB10QAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
dice-3 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAADR10AAAEHXQAAAAddAAoAB10ACgAHXQAAAAddBAAAB10cAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
dice-4 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddHAADR10EAAEHXQAAAAddAAAAB10AAAAHXQAAAAddBAABB10cAANHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
dice-5 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddHAADR10EAAEHXQAAAAddAAoAB10ACgAHXQAAAAddBAABB10cAANHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
dice-6 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddHAADR10EAAEHXQAAAAddGAACR10YAAJHXQAAAAddBAABB10cAANHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
git-fork AAAAAAAABQBQANB/AP0H8PUAXw900EEHHXTQQQcd8PUAXw/QfwD9BwAPAPAAAK6qugAAqb5qAAAAPAAAAED/AQAAwNcDAADQQQcAANBBBwAAwNcDAABA/wEAAAAUAAAAAAAAAA
mouse AAAAAAAAkP8GAAD0qh8AAH0AfQAADyjwAEAHKNABgAMowAKAAyjAAoADKMACgAMAwAKAAwDAAoADAMACgAMAwAKAAwDAAkAHANABAA8A8AAAfQB9AAD0qh8AAJD/BgAAAAAAAA
eraser AAAAAAAAAEABAAAA9AcAAAB9LgAAQB+4AADQB+ACAPQBgAsAfQAAHkAfAAA40AsAADj0LgAALXy4AEALLOAC0AJ8gAu0APQBLi0A0Ae4CwBAX/VXBQD9//8fAFBVVQUAAAAAAA
building-2 AAAAAAAAUFUFAAD9/38AAF5VtQAACgCgAAAKFOAbAEr/4T6QC2mgOPgLAKB4bEuqoXgsSqqheC0KAKB4LQoUoHgtCv+geC1K16F4LIrXonhsn9f2OfT///8fQFVVVQEAAAAAAA
frame AAAAAAAACgCgAAAKAKAAAAoAoACor6r6KqivqvoqAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAKivqvoqqK+q+ioACgCgAAAKAKAAAAoAoAAAAAAAAA
flag-off AAAAAAAs9AtAALiQv+oH4ALkvwfgCwBAC+AuAEAL4LkAQAvg4QJAC+CBC0AL4AEuQAvgAbhAC+D++0IL4Kv/CwbgAeQvAOABALgA4AEA4ALgAQCAC+ABAAAu0AAAADgAAAAAAA
chevrons-left-right AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADQQQcAAPQAHwAAPQB8AEAPAPAB0AMAwAfQAwDAB0APAPABAD0AfAAA9AAfAADQQQcAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevrons-right-left AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAANABAEAH0AcA0AdAHwD0AQB9AH0AAPQAHwAA9AAfAAB9AH0AQB8A9AHQBwDQB9ABAEAHAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
heart-off AAAAAAAsAAAAALgAAFkA4ALW/wLwC/+RD3guKAAtLLgAADgs4AIAOCyACwA4PAAuADx0ALgAHuAB4EILwAeACwIAHwAuAAB8AL0AAOBB6wIAgOuCCwAAvgAuAAAUADgAAAAAAA
hourglass AFVVVQCA////AkC+qr4BACwAOAAALAA4AAAsADgAALgALgAA4IILAACA6wIAAAC+AAAAAL4AAACA6wIAAOCCCwAAuAAuAAAsADgAACwAOAAALAA4AEC+qr4BgP///wIAVFUVAA
accessibility AAAAAAAAAAAEAAAAAC8AAFBAPwAA+AseAABuvgAAgAf0AQBAAbQAAACkPgAAAPwvKQAAFPm/AIAA4KEA0AHQoQDQAdChANAB0KEAwANAoABAbwpQAAD9DwAAAEABAAAAAAAAAA
milestone AAAAAAAAAAAAAAAAKAAAAAAoAACgqr6qAfSqquoLdAAAAB50AAAAOHQAAAA8dAAAAB/0////B5CqvqoBAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAAAAAAAAAAAA
sun-dim AAAAAAAAAAAAAAAAFAAAAAAoAAAABAAQAAANAHAAAED/AQAA0OsHAADwAA8AkLAADgaQsAAOBgDwAA8AANDrBwAAQP8BAAANAHAAAAQAEAAAACgAAAAAFAAAAAAAAAAAAAAAAA
sliders-horizontal AAAAAAAAAEAAAAAAwAEAoKrSqwr0/9P/HwAA0AIAAACAAQAAEAAAAABwAAAAoL6oqgqgvqiqCgBwAAAAABAAAAAAAAAJAAAAAA4A9P8v/h+gqhquCgAAAA0AAAAABAAAAAAAAA
clapperboard AAAAAAAAAED+AQAA+esDAPn/QAfgv+GSC7g9wP8HLPT5awAs+W8AAPj/q6oK9P///x90AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
puzzle AAAAAAAAAL7gHwCA67Y+AOCCPzgA4AEZOADQC0AvgAYOgAfgDw5AC7itCwAuLPQCADgsAIAfOLgA4Hou4AGw8AvQArCQAvgB4AcALGRACwAs/IILALye6wIA9Au+AAAAAAAAAA
vibrate-off AAAAAAAsAAAAALgAAAAA4AKpAQCAC/4LAAAuAA4ALLgAHji49AIeLvD0Cw0PfLQuBD18tLgAPfC04AIPuLSACy4stAAuOACwAL4AAOD/6wIAQKqBCwAAAAAuAAAAADgAAAAAAA
focus AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXQAAAAdIAAUAAgAQP8BAADA1wMAANBBBwAA0EEHAADA1wMAAED/AQAgABQACHQAAAAddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
factory AAAAAABAFQAAAOC/AAAAtOUBAAB00AEAAHTQAQAAdNDRQw900PnnH3TQb78ddMAGGx10AAAAHXQAAAAddBAUBB10cCgNHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
redo-2 AAAAAAAAAAAAAAAAAAEAAABACwAAAAAtAAAAALgAAEBV5QIA+P//B0BvVeUCgAcAuADQAgAtANABQAsA0AEAAQDQAQAAAMADAAAAQF8VAAAA/b8AAABQagAAAAAAAAAAAAAAAA
undo-2 AAAAAAAAAAAAAABAAAAAAOABAAAAeAAAAAAuAAAAgFtVAQDQ//8vAIBbVfkAAC4A0AIAuACABwDgAUAHAEAAQAcAAABABwAAAMADAABU9QEAAP5/AAAAqQUAAAAAAAAAAAAAAA
chart-bar AAAAAAAQAAAAAHQAAAAAdAAAAAB0qAIAAHSoAgAAdAAAAAB0AAAAAHSkqqoBdPj//wF0AAAAAHQAAAAAdKSqAQB0/P8HAHRQVQAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-column AAAAAAAQAAAAAHQAAAAAdABQAAB0ALAAAHQAsAAAdACwAAB0ALCgAHQAsKAAdACwoAB0ALCgAHRwsKAAdLSwoAB0tLCgAHRwYKAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-column-increasing AAAAAAAQAAAAAHQAAAAAdAAAUAB0AACgAHQAAKAAdAAQoAB0ALCgAHQAsKAAdACwoAB0ALCgAHRwsKAAdLSwoAB0tLCgAHRwcKAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-line AAAAAAAQAAAAAHQAAAAAdAAAAAB0AAAAAHQAAAAAdAAAQAB0AAHQAnTAC/QAdPAuPQB0fLgPAHQU4AMAdABAAAB0AAAAAHQAAAAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
map-pin-off AAAAAAAskP8GALjgqi8A4AIAuACACwDgAcAvsMAD0LngQgfQ4YJHB+DRC0EL0MEvQAfAQr+AA4AD6YICQAuACwAAHgAuAAA8ALwAAPQA7wIA0IKHCwBA/wEuAAB9ADgAAAAAAA
navigation-2-off AAAAAAAsAH0AALgAvgAA4ELrAQCAC8ICAAAugAMAALhABwAA8AIPAAD0Cx4AADguCAAALLgAAAAd4AIAAA+ACwBABwAuAIADabgAwNL/5wLQ/kH/C9AfAPQvAAEAQDkAAAAAAA
navigation-off AAAAAAAsAAAAAbgAAOAP4AJAvh6AC/QbDgAueEALAL0AgAPg7wLAAryBC9ABfAAu8AD0G7hgAED+4QIAANCDCwAAQAcuAAAAC78AAABO5wIAAJ2DCwAA/AIuAAD0ADgAAAAAAA
tram-front AAAAAAAAVVVVAID///8C0FZ9lQfgAShAC+ABKEAL4AEoQAvgAShAC+CqvqoL4P///wvgAQBAC+ARAEQL4HEATQvgEQBEC9ABAEAHwP///wNAvqq+AQAtAHgAAA4AsAAAAAAAAA
venetian-mask AAAAAAAAAAAAAAAAAAAAAAAAAACgqkGqCrj6668uLEC+ATgtABQAeC0ZAGR4Lb4Avngs4EELODyAAAI8tAAAAB7gawDpC0D+678BAEC+AQAAABQAAAAAAAAAAAAAAAAAAAAAAA
bath AAAAAAAABQAAAIB/AQAA0PYDAADg8QEAAOBhAAAA4AEAAADgAQAAAOABAAAA+Kuqqir4q6rqL+ABAEAL4AEAQAvgAQBAC9ABAEAHwP///wNAvqq+AQAsADgAAAQAEAAAAAAAAA
chef-hat AAAAAAAAQP8BAADl61sAgP8A/wLgBgCQC7AAAAAOdAAAAB10AAAAHfBBgkEP0IfD0gcAi9fiAACK16IAAK7rugAA/v+/AABeVbUAAAoAoAAAXlW1AAD9/38AAFBVBQAAAAAAAA
component AAAAAAAAAH0AAABA/wEAANDDBwAA4EELAADQwwcAQEb/kQHQH330B/R9AH0fPPAADzw88AAPPPR9AH0f0B999AdARv+RAQDQwwcAAOBBCwAA0MMHAABA/wEAAAB9AAAAAAAAAA
croissant AAAAAAAAkFEBAAD9/38AQB9f+QHQAi3gH/AAOKA9dAC0oDg4AODhPvQBwP8f8BuAXwB0vgAPAHTgCw4AdEC/DwCwAP8HAPCqBwAA0OsHAABAhwMAAADvAwAAAP0BAAAAAAAAAA
fuel AAAAAABAVRUAAOD/vwAAtFXlUQB0ANDiAXQA0IIHtFXVAh/0//8CPLRV1QI4dADQAnh0ANAveHQA0Lt4dADQsnh0ANCieHQA0OI4dADQ0i+0VdVCBvz//wcAVFVVAQAAAAAAAA
star-off AAAAAAAsADwAALgAvgAA4ALrAACAC9YCAAAugAcAlL5Avxb86wLpP3yACwA98AEuQA/AB7jQAwAP4IIAAB2ACwAADgAuAAAOFLgAAIv/8gIA/5b/CwBvAPkuAAUAUDgAAAAAAA
sun-medium AAAAAAAAAAAAAAAAKAAAAAAoAAAACwDgAAAOALAAAED/AQAA0OsHAADwAA8AoLAADgqgsAAOCgDwAA8AANDrBwAAQP8BAAAOALAAAAsA4AAAACgAAAAAKAAAAAAAAAAAAAAAAA
sun-moon AAAAAAAAACgAAAAAKAAAAAAogAEAAADgAgAAALAAAAD4AQAAveQHAIC7AA8A0LIADiqwsAAJKnTwAAAAdNCrAgB0QP8DALAAgAMA0ALgAQCAW70AAAD9HwAAAFABAAAAAAAAAA
sword AAAAAAAAAABABQAAAPQfAAAAfR4AAEAfHQAA0EcPAAD00QcAAH30AQBAH30AANBHHwBA99EHAEB/9AEAAD19AAAA+B8AAADuBwAAtEsPAADwAgUAAMADAAAAAAEAAAAAAAAAAA
swords AAAAAABQAQBABfQfAPQftH0AfR509EEfHfDRR0cP0Ecf0AdAH33wAQB99FEAAPTRBwAA0EffAYBHH/0BQB99fAAAffQvAAD+0LsAtJvw4R7wAlCAD8ADAMADAAEAQAAAAAAAAA
magnet AAAAAAAAAPlvAACAr/oBAOACkAcAuAAAHgAuAAAtgAv0BzjgH70POLh9Hw44LPRHDzh89NEHLPB+9AEewB99gAsAQf/hAgDA17sAANBCLwAAwIcLAAAA7wIAAAC8AAAAAAAAAA
pin-off AEBVAQAs9P8vALiQqroA4AIAsACACwC+AAAuQC8AALhABwAA4EIHAADQCwIAAOAuAAAAvbgAAEAf4AIAgAOACwCAq6ovAED//78AAAAo4AIAACiACwAAKAAuAAAoADgAAAAAAA
calendar-check AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AEAHHXRA0AMddND2AB10gD8AHXQADgAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
calendar-check-2 AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHXQAAAAIdAAAAAB0AAAAJHQAAAA9dAAAXR+0VRX9B+D/f/QBQFUVAAAAAAAAAA
calendar-days AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10cCgNHXRgFAkddAAAAB10YBQJHXRwKA0ddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
calendar-minus AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHXQAAAAddAAAAAR0AAAAAHQAAKkqdAAAqSq0VVUAAOD//wAAQFUVAAAAAAAAAA
calendar-off AAAAAAAsQFVeAbjg//8L9EJVXh70CwANHXQuAAAdtL0AVR70/wL/H7SVC1QedAAuAB10ALgAHXQA4AIddACACx10AAAuCHQAALgAdAAA4AK0VVXVC+D///8vQFVVVTkAAAAAAA
calendar-plus AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAABHQAAEAAdAAAwAJ0AADAAnQAAOkrdAAA6Su0VVXAAuD//8ACQFUVQAAAAAAAAA
calendar-range AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10KP4/HXQUqRoddAAAAB10pGoUHXT4fzQddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
calendar-x AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10QNcBHXRA/wEddAB9AB10QP8BHXRA1wEddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
calendar-x-2 AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAACHQAAAAAdAAAFBB0AAC4PHQAAOAfdAAAwAu0VRXwH+D/v3g4QFUVEBAAAAAAAA
armchair AAAAAAAAAAAAAACkqhoAQP///wCAV1XVAoADAMACgAMAwALgDwDwC7QtAHgedCwAOB10/P8/HXSkqhoddAAAAB10AAAAHfCqqqoP0Kuq6geAAwDAAkABAEABAAAAAAAAAAAAAA
bed AAAAAAAAAAAAAAQAAAAAHAAAAAAtAAAAAG1VVVUA/f///x+tr6qqPi0KAAB4LQoAAHgtCgAAeC0KAAB4LQoAAHi9r6qqfv3///9/LQAAAHgcAAAANAQAAAAQAAAAAAAAAAAAAA
bed-double AAAAAAAAAAAAAACpqmoAwP///wPQVX1VB+ABKEAL4AEoQAvgqr6qC/j///8vbFVVVTksAAAAOC0AAAB4LQAAAHgtAAAAeL2qqqp+vaqqqn4cAAAANAQAAAAQAAAAAAAAAAAAAA
bed-single AAAAAAAAAAAAAACkqhoAQP///wGAV1XVAoADAMACgAMAwAKAq6rqAuD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHfSqqqof9Kqqqh90AAAAHRAAAAAEAAAAAAAAAAAAAA
sofa AAAAAAAAAAAAAACpqmoAwP///wPQVX1VB+ABKEAL4AEoQAv0ByjQH2wLKOA5LAoooDgt/v+/eC2pqmp4LQAAAHgsAAAAOLyqqqo+4Kuq6gvQAAAAB0AAAAABAAAAAAAAAAAAAA
dices AAAAAAAAANAfAAAA9H4AAAA99AEAQA/SBwBAAkIfAAAAAD2QqhqgOPj//wA9bFXVQR8sANDSBy1A0+IBLQDRUgAtANACAC0K0AIALQrQAgAtANACALyq6gEA9P+/AABAVQEAAA
cigarette AAAAAAAAAAAEAQAAAA0HAAAAHQsAAAA8HgAAALQ8AAAAoDgAAABQEAAAAAAApKqqKhi8vqoqPC0sAAB4rL6qGjj4//8/LUBVVQEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
cigarette-off AAAAAAAsAAAEAbgAAA0H4AIAHQuACwA8HgAuALQ8ALgAoDgA4AJQEACACwAApKovABi8vr4APC0s4AJ4rL7qCzj4//8vKEBVVbkAAAAA4AIAAACACwAAAAAuAAAAADgAAAAAAA
backpack AAAAAAAAQP8BAADAqgMAANBBBwAA+etvAEC/qv4BwAMAwAPQkapGB+Dx/08L4EFVQQvgARRAC+DR/0cL4PGqTwvgtQBeC+D1ql8L4PWqXwvgtQBeC9C6qq4HgP///wIAUFUFAA
baggage-claim AAAAAAAAAOAfAAAAuC4AGAAoOAC8kL6+CuDwvr4f4LUoOB3gtSg4HeC1KDgd4LUoOB3gtX15HeDx//8f4EGqqgbQAQAAANCrqqoqQP6v/y8ALA5dBwC4C60HAPQH+AIAAAAAAA
luggage AAAUAAAA0P8HAADwqg8AALAADgBA/qq/AdD/qv8H0LUAXgfgtQBeC+C1AF4L4LUAXgvgtQBeC+C1AF4L4LUAXgvgtQBeC+C5AG4L0P6WvwfAj//yAwDu67sAAPhBLwAAAAAAAA
fingerprint-pattern AAAAAAAAkP8GAAD9qn8AQB8A9AHQQqqBB/DQ/wsGdEAALgA4BBR4FCwOL7A4LE4HsDgYi4OhOACL06I4BIvTUjgci9MBOEAH0GEAQAfQsQCAw+F0AADQ4XQAAOCwEAAAAAAAAA
package-open AAAAAAAA+UFvAIDv//sC9EL/gR984OsLPSy+AL44+BsA5C/4CwDgL2y+AL45LOTXGzj4Qf9BL+Cf//YL4P6+vwvgEShEC9ABKEAHwBso5AMAvmm+AADg/wsAAEC+AQAAAAAAAA
archive-restore AAAAAABQVVVVBfz///8/bFVVVTktAAAAeG1VVVV5/P///z/gqqqqC+ABAEAL4AEAQAvgAShAC+ABvkAL4IH/Qgvg0WlHC+ABKEAL4AEoQAvQFiiUB4B/KP0CABUAVAAAAAAAAA
baby AAAAAAAAABUAAADg/wIAAP2WBwBAHwALAMAHaIsD4AH4QwvwAFAADrgAAAAuLIAAAjgsgAACOLgAAAAu8ABBAA/gQf9BC8AHadADQB8A9AEA/ZZ/AADQ/wcAAAAUAAAAAAAAAA
beer AAAAAAAAhS8UAND/+r8A8GmQ5gF0AADAArBlldUB4P///wCARxU5AIADALgBgINg+AeA07E4DoDTsTgdgNOxOB6A07G4C4DTsfgCgINgOACAAwA4AECrqi4AAP7/HwAAUFUAAA
boxes AAAAAAAAAGkAAACQ/wYAAPSCHwAA/EE/AAD86z8AACy+OAAALCg4AAB9KH0AkP++/wb0gv+CH7xA/wE+/Of/2z9tvyj+eSwsKDg4LCx9ODj4rf96L9D/gv8HAGkAaQAAAAAAAA
cup-soda AABAAAAAAPAHAAAAsAEAAAB0AAAAAHQAAABVeVUAgP///wJAr6q6AQAOALAAAB0AdAAAHQB0AACsGjgAAPz/PwAALKQ+AAA4ACwAADgALAAAdAAdAAC0qh4AAOD/CwAAABUAAA
diamond AAAAAAAAAL4AAACA6wIAAOCCCwAAuAAuAAAuALgAgAsA4ALgAgCAC7gAAAAuLAAAADgsAAAAOLgAAAAu4AIAgAuACwDgAgAuALgAALgALgAA4IILAACA6wIAAAC+AAAAAAAAAA
flower AAAAAAAAFAAUAED/gv8B0Jf/1gfwAH0AD3QAPAAddLA8Dh2w4P8LDuDB10MLwP9B/wPA/0H/A+DB10MLsOD/Cw50sDwOHXQAPAAd8AB9AA/Ql//WB0D/gv8BABQAFAAAAAAAAA
flower-2 AAAAAAAA9NcfAACtvnoAAA48sAAADn2wAABu/7kAAPzXPwAAret6AAAOvrAAAA48sAAAbr65AAD4/y8AAFBpBQBAGiikAYD/vv8CQJf/1gEAH330AAC9vn4AAOD/CwAAAAAAAA
glass-water AAAAAAAAVVVVAED///8BgFdV1QJABwDQAUAHANABQAcA0AEACwDgAACrBuAAAP8v8AAADvi/AAAOkLoAAA4AsAAADgCwAAAdAHQAAB0AdAAAHQB0AAC8qj4AAPT/HwAAAFUAAA
heart-crack AAAAAAAAAAAAAABVAFUAgP/X/wLwVv+VD3gAPQAtLAAeADgsAH0AOCwAtAA4PAC4ADx0AC4AHeABHkALwAct0AMAHwD0AAB8AD0AAOBBCwAAgOsCAAAAvgAAAAAUAAAAAAAAAA
heart-handshake AAAAAAAAAAAAAABVAFUAgP/X/wLwVv+VD3gALQAtLEALBTgswIJ/OCzQ4fY5PMC/0D90QBpAH+ABAJgLwAcA/AIAH0B4AAB84C4AAODRCwAAgOsBAAAAvgAAAAAUAAAAAAAAAA
lamp AABUAAAA9P8fAAC8qj4AAC0AeAAADgCwAAALAOAAgAcA0ALAAwDAA9ABAEAH0Kuq6geAqr6qAgAAKAAAAAAoAAAAACgAAACAvgIAAPCqDwAAsAAOAACwqg4AAOD/CwAAAFUAAA
lamp-ceiling AAAAAAAAACgAAAAAKAAAAAAoAAAAACgAAAD9/38AAK+q+gBABwDQAYADAMAC0AIAgAfgAQAAC7AAAAAOtKqqqh7w////DwDVllcAAMDXAwAAQP8BAAAAFAAAAAAAAAAAAAAAAA
lamp-desk AAAAAAAAQB8AAADQuwAAAPDhGgAAsOD/CwDgupQfALgvAA8ALg7AB4ALHvAB0AIdfADQASwfAMAD/AcAQAf4AQAADxAAAJC/AgAA8OoLAAB0AA4AALSqDwAA8P8LAAAAVQAAAA
lamp-floor AABVAAAA4P8LAAC0qh4AADgALAAALAA4AAAdAHQAAF5VtQAA/v+/AABUfRUAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAABAvgEAAND/BwAAAFUAAA
lamp-wall-down AAAAAAAABQAAANAvAAAA4HkAAADg9WoAAOD1+gEA4HnQAQDQL9ACAEAF0AIAAADQAgAAAP5/AACAq/oAAMAC0AEA0AHAAgDgAIADALBVVQcA8P//BwBAqqoBAAAAAAAAAAAAAA
lamp-wall-up AAAAAAAAAAAAAAAAqRoAAED/vwAAgFflAADAAtABAOABwAMAsABABwDwqqoHAOD//wIAANACAAAF0AIA0C/QAgDgedABAOD1+gEA4PVqAADgeQAAANAvAAAAQAUAAAAAAAAAAA
leaf AAAAAAAAAADQAwAAAPQLAABALgsAkP4LDgD4awAOAC4AAB2ABwAAHcACAAAd0AEAAB3gAQoADtDRCwAL0PoBgAfQLwDQAvQLAPgAeH6VLwAs9P8HABxAWQAABAAAAAAAAAAAAA
list-end AAAAAAAAAAAAAAAAAAAAoKqqCgj0//8PHQAAAAAdAAAAAB0AAAAAHQAAAAAdoKqqCh2gqqoKHQAAAAAdAAAABB0AAAAPHQAAwAcd9P/x/w+gquCrAgAAgAsAAAAADgAAAAAAAA
list-music AAAAAAAAAAAAAAAAAAAAoKqqCgj0//8PHQAAAAAdAAAAAB0AAAAAHQAAAAAdoKoKAB2gqgr4HgAAAK4fAABACx4AAEAHHQAAAAsO9P8P/QegqgakAQAAAAAAAAAAAAAAAAAAAA
list-start AAAAAAAAAAAOAAAAgAsAoKrgqwL0//H/DwAAwAcdAAAADx0AAAAEHQAAAAAdoKqqCh2gqqoKHQAAAAAdAAAAAB0AAAAAHQAAAAAd9P//Dx2gqqoKCAAAAAAAAAAAAAAAAAAAAA
list-video AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAABkAoKpCvwCgqkLnBwAAQEcvAABABzwAAEBHLwAAQOcH9P9DvwCgqgIZAAAAAAAAAAAAAAAAAAAAAA
martini AAAAAABAVVVVAdD///8H0FdV1QeACwDgAgAuALgAALgALgAA4IILAACA6wIAAAC+AAAAADwAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAACkvhoAAPz/PwAAUFUFAA
microscope AAABAAAA4B8AAACwLgAAALQoAAAA+H4AAAC8ugAAACzwLwAALPD+AQAssNADALh+QAsA4B8ADgDQDwAdAEAGAB0AAAAAHQCqqgEOAKqqQQsAAADQA5Cqqv4G9P///x9AVVVVAQ
move-3d AAAAAAAAAQAAAMAHAAAA8B8AAAD8fwAAAJhjAAAAgAMAAACAAwAAAIADAAAAgAMAAACAAw4AAICDCwAAgOMCUACAuwDgAYAvAMAHgP///x9AqqrqDwAAANADAAAA4AAAAAAAAA
paint-bucket AAAAAAAADj4AAAC9+wAAAPTSAwAA0EMPAABGDz0AgAcJ9ADgAgDQA7gAAEAHvKqq6ge8qqr+ASwAAHgAuAAAHgDgAoALB4AL4IIPAG650C4A+B/gOABQAeA+AAAAgB8AAAAAAA
paintbrush AAAAAAAAAADQHwAAAPQ+AAAafTgA0L8fPQDw4UcfAOBC0QcA9Av0AUB+LrQA+Au44AF8AODCArgAgNsC4FsA/gDA/xt/AEBf/gcAAC3gAgAAtPQAAADgPgAAAIALAAAAAAAAAA
paintbrush-vertical AFBVBQAA/f9/AACu67oAAErTogAACtCiAAAKgKEAAAoAoAAACgCgAAAKAKAAAK+q+gCAq6rqAoADAMACQGsA6QEA/sO/AACQxwYAAIDXAgAAgNcCAABA6wEAAAC+AAAAAAAAAA
recycle AAAAAAAAABQAAAAAvgAAAEDrAQAAwMNDAACAQdsBAAAA7gBAKpC+APA/0L8AYH8AKQBAuwAAAMCzAEAD4AFAQAuwAOABDnQAuAAd8C/+/w+AGr2qAgAA9AAAAADQAQAAAAAAAA
rotate-3d AAAAAAAAAL4AAADA6wMAAOBBCwAAsAAOAAD4/y8AgP+q/wLwPgCQD3gsAAAtLCwAADgsLAABAHgsAC8A8D4A+QGA/6r/AQD4//oAALAAtAAA4AE0AADAawAAAAC+AAAAAAAAAA
scale-3d AAAAAABAAQAAAOAPAAAAtC0AAAB0LAAAAPAfAAAAgAcAAACAAwAAAIADAAAAgAMAAACAAw4AAICDCwAAgOMCAACAuwCQAoAvAPQPgP//Px0Aqqp6HgAAAPALAAAAQAEAAAAAAA
scaling AAAAAABAVQVUBeD/L/0ftFUF1B90AADgH3QAALgddAAALh10QIALBHTQ4QIAdNC5AAh00C8AHXTQXwAddND/AR10QFUAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
scroll AAAAAABQVVUVAPT///8AbF9V1QItCgDAAm0LAMAC/AsAwAKQCwDAAgAKAMACAAoAwAIACgDAAgAKAMACAAoAwAIACqnqGwBK//8/AIoHADgAnldVOQD9//8fAFBVVQEAAAAAAA
shrub AAAAAAAAABQAAACA/wIAAOCWCwAAdAAdAAA8ADwAAC0AOABAHwC4AMADAOAC0AEAgAPQQQFAB+CAR0IL0AHvQgfAAryAB4AHONACAG59+QAA+P8vAABAvgUAAAAoAAAAAAAAAA
siren AAAAAAAAACgAAAAAKAAAQAIA0ACABwCgAABBvgEAAODrCwAAtAAeAAA4ACwAKCwoOCgoLCg4KAAsKDgAACwoOAAALCg4AAC9vn4AQK+q+gGAAwDAAoCrquoCQP///wEAUFUFAA
slice AAAAAAAAAAAAAQAAANAfAAAA9D0AAAA9OAAAQA8tAADQQw8AAPTQAwAAPfQAAEAPPQAA0EMPAAD00AMAAP32AABAjz8AANADDgAA9FUOAAD8/wsAAKSqAQAAAAAAAAAAAAAAAA
stethoscope AAAAAACAAx4AAPQDvgAArAPuAQAsANACAC0A0AIALQDQgh8sANDiPiwA0OE4OADg4D+0ALSAC+BbLkALQP8LQAsAtABABwDgAIADANAC0AIAgG+5AAAA/S8AAABQAQAAAAAAAA
syringe AAAAAAAAAADgAAAAQNADAADAgw8AAMDvPgAA8L4kAAB89AAAAB/gAwDAB/QHAPADPQAAvE8PAAAf/QMAwAf4AADQAT0AANBBDwAA0NcDAADg/wAAALgZAAAALAAAAAAAAAAAAA
tree-deciduous AAAAAAAAABQAAABA/wEAAMDXAwAA5EEbAAC+AL4AQAsA4AGAAwDAAoADAMACQAsA4AHABwDQA9ABAEAH4AEAQAvQAQBAB8AHANADQP///wEApL4aAAAAKAAAAAAoAAAAAAAAAA
tree-pine AAAAAAAAAAAAAAAAfQAAAAD/AAAAwNcDAADwQQ8AALQAHgAA9EEfAAC4AC4AAC0AeAAADwDwAAAvAPgAAB8A9ADABwDQA+ABAEAL4P///wuAqr6qAgAAKAAAAAAoAAAAAAAAAA
trees AAAAAAAAABAAAAAA9AAAAAD8AgAAAEQLAAC+AC0AwOsCeADQgQM9APRAC3gAeAAe8AEsACzQAiwALOACuKof0ALg/wdACwAtAAAeACz4/x8ALPSqCgAssAAAACywAAAAAAAAAA
utensils AAAAAAB0LA6QH3QsDvQedCwOfB10LA4dHXQsDh0ddCwOHh10LA4eHfC+Cx4d0P8CHh0ALAAeHQAsAG0eACwA+B8ALABQHgAsAAAdACwAAB0ALAAAHQAsAAAdACwAAB0AAAAAAA
utensils-crossed AAAAAAAAAAAOALQAgAsA+ALgggGsC7DgAiwusLgAPLjwLji04NILLuCC668LgAu+/QIALrgAAAC44AIAAPDCCwAA+OsvAAAuvrgAgAsA4ALgAgCAC7gAAAAuLAAAADgAAAAAAA
wine AABVAAAA0P8HAADgqgsAALAADgAAdAAdAAA4ACwAADgALAAAvKo+AAD8/z8AAHxVPQAAdAAdAADglgsAAID/AgAAADwAAAAAKAAAAAAoAAAAACgAAACQvgYAAPD/DwAAQFUBAA
table-2 AAAAAABAVVVVAeD///8LtOVWVR500AEAHXTQAQAdtOVWVR70////H7TlVlUedNABAB100AEAHXTQAQAddNABAB100AEAHXTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
cloud-moon-rain AAAAAAAAAAAAAAAA4AcAAAC4CwAAAF4HAAAASwcAAEAHCwAAQAO9GgAAAPQ/QKoAACzg/wcAHrRAD9ALPABt0AEsAPwHACwAUA8ALBgADgB4LA4OABAsTgsAAAQOAQAAAAAAAA
cloud-sun-rain AAAAAAAAACgAAAAAKAAAQAIogAGACwDgAgAOALAAAED/AQAAQOsHAAAAAA8AQKoADirg/wcNKrRADwQAPABtAAAsAPwHACwAUA8ALBgADgB4LA4OABAsTgsAAAQOAQAAAAAAAA
angry AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04VAAVLCz8gj84LNDDBzgsgAACOCwAAAA4OABVACx0gP8CHfDQlgcP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
annoyed AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04kEEGLCzwww84LEAAATgsAAAAOCwAAAA4OJCqBix08P8PHfBAVQEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
axis-3d AAAAAAAAAAAAAEAAAAAA0AAAAADgAQAAAOABAAAA4AEAAQDgAYAHAOAB0AIA4AFQAADgAQUAAOCBBwAA4NECAADgQQAAAOAKAAAA4FtVVQDQ////B0CqqqoBAAAAAAAAAAAAAA
bomb AAAAAAAAAAD4OgBAVa4vAPj/Cy5Ab5UvONAHALg48AEA4C50AADACzgAAIAHLAAAQAcsAABABywAAEAHLAAAQAc4AACAA7QAANAC4AEA9ADACwB9AAC+6h8AAOS/AQAAAAAAAA
laugh AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040EEHLCzQQQc4LAAAADgsQFUFOCz4/y84OLiqLix09EEfHfDQ/wcP0EKqgQdAHwD0AQD9qn8AAJD/BgAAAAAAAA
smile-plus AAAAAAAAkL/AAgD9asACQB8A6SvQAgD9P/AAAMACdEAAwQI40EFHASzQQQckLAAAADgsAAAAOCwQAAQ4OLQAHix04OsLHfBAvgEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
sticker AAAAAABAVVUBAOD//x8AtFWVvwB0AEDnAnQAQIcHdABAWw90AAD/H3QAAFQedAAAAB10cAANHXRgAAkddABBAB10QOsBHXQAvgAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
sticky-note AAAAAABAVVUBAOD//x8AtFWVvwB0AEDnAnQAQIcHdABAWw90AAD/H3QAAFQedAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
calendar-clock AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFUVAB30/78AHbRVFQAEdAAAqgF0AND/C3QA8AEedAB4JDx0ADg4OHQAOLg4dAA4UDi0VbQALeD/4asLQFVA/wIAAAAAAA
calendar-heart AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUddAAAAAR0AAAAAHQAQP8fdADA+z50AMACOHQAwAM8dABADx+0VRWtB+D/P/QBQFUVUAAAAAAAAA
calendar-search AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAAh0AAAAAHQAAPgCdAAArgt0AEAHHnQAQAcddAAAXw+0VRX9H+D/P1A5QFUVABAAAAAAAA
clipboard-pen AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAAAfgAQAAAeABAAAA4AEAgArgAQDgL+ABALg44AEALjjgAYALHuAB4IIH4AG04ALQAXS4ANAauB8AgH/4BgAAAAAAAA
clipboard-pen-line AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfA+CRqgYA4AEAAAHgAQDQH+ABAPQ94AEAPTjgAUAPLeABwEMP4AHQ0QPgAeD5AOCh8C8A4KGQBgHQAQAAC9CqqqoHgP///wIAUFUFAA
clipboard-type AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAQAvgAQBAC+CBqkIL4NH/RwvggShCC+ABKEAL4AEoQAvgAX1AC+ABfUAL4AEAQAvQAQBAB9CqqqoHgP///wIAUFUFAA
cloud-cog AAAAAAAAUAEAAAD+LwAA0Fv5AQDwAdADAHgAQAsAPAAA/wIsAACpDywAAAAtLAAAADg4AJYAOLQA/wA44OHrCy1A4IILCwDQQQcBAODXCwAAQP8BAAAA6wAAAAAAAAAAAAAAAA
cog AAAAAAAAACgAAAAsfTgAAPj/LwAA/VV+ALDvAfQO4McD0AvAQhuAA9AB/0AH+EHX6y/4QdfrL9AB/0AHwEIbgAPgxwPQC7DvAfQOAP1VfgAA+P8vAAAsfTgAAAAoAAAAAAAAAA
diff AAAAAAAAAAAAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAABAqr6qAYD///8CAFR9FQAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAAAAAAVVVVAID///8CAFVVVQAAAAAAAA
file-archive AFAVAACA//8HANCq6h8A4AHQegDgYdDiAeCx0NYH4GHA/wfgAQCpC+BhAEAL4LEAQAvgYQBAC+ABAEAL4BAAQAuQsABACwC4AEALAP4DQAsAjgNACwDuQ6oHAPjR/wIAAAAVAA
file-axis-3d AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgEQCpC+BxAEAL4LUAQAvgtQBAC+C1LEAL4LUfQAvg9QdAC+Dxq0oL4KGqSgvgAQBAC9CqqqoHgP///wIAUFUFAA
file-badge AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYHkADA/wcAAACpC0AaAEAL0H8AQAuw4ABAC3TQAUALtOABQAvgugBAC9B/AEAL4LAAQAuw5QBAC/T/kaoH8Prw/wIAAEAVAA
file-box AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH0ADA/wdAAACpCwApAEALgP8CQAv0kg9AC7xAL0AL/OcvQAttvyhACywsKEALLCwsQAu4bB9AC+D/B6oHQL5A/wIAAAAUAA
file-chart-column AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEoQAvgAShAC+ABKEQL4AEoTQvgYSheC+CxKF4L4GEoSQvgAQBAC9CqqqoHgP///wIAUFUFAA
file-chart-column-increasing AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEASQvgAQBeC+ABKF4L4BEoXgvgcSheC+C1KF4L4GEoSQvgAQBAC9CqqqoHgP///wIAUFUFAA
file-chart-line AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBNC+ABhksL4IHvQgvg4b5AC+BxEEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-chart-pie AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH0ADA/wcAQAGpCwDwC0AL4LQ+QAu0tLRACzy04EELLLDqQQss4P9ACywAFUALOAAAQAv0ADhAC9CrL6gHQP4H/QIAAAAAAA
file-clock AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/weQAACpCwAAAEALQKoAQAvg/wdAC7RAD0ALPBgtQAssLCxACyx8LEALLGAsQAt4AB5AC+DqS6oHgP+B/wIAAAAUAA
file-cog AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEALkAAAQAsAAABACwCmAEALQP8AQAvw1wtAC+CBB0AL4IEHQAvw5wtAC0D/QKoHAKfQ/wIAAAAVAA
file-diff AFAVAACA//8HANCqqi4A4AEAuADgAQDgAeABKIAH4AEoQAfgQb5BC+DR/0cL4AF9QAvgAShAC+ABFEAL4AEAQAvggapCC+DR/0cL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-down AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEoQAvgAShAC+BBKEEL4NGqRwvggf9CC+ABvkAL4AEoQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-exclamation-point AFAVAACA//8HANCqqi4A4AEAuADgAQDgAeABAIAH4AEAQAfgAShAC+ABKEAL4AEoQAvgAShAC+ABFEAL4AEAQAvgARRAC+ABKEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-headphone AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAA0NYHQADA/wcAZAGpC4D/C0AL4FY+QAu0ALRACzwA4EELLADQQQusAelCC/0H/0ILLUvXQgstitdCC7xL65EH9AK+8AIAAAAAAA
file-heart AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL0AAAQAsAAABAC0BRAEAL4P8HQAuwbQtAC3QADkAL8EALQAvQ0gNAC0D7kaoHAH3w/wIAAEAVAA
file-image AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgQQWpC+DhH0AL4LEtQAvgsS1AC+DhH1QL4EEF/gvgAYDbC+AB4EIL4AG4QAvgAS5AC9Cqr6oHgP///wIAUFUFAA
file-key AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH0ADA/wdAAACpCwAAAEALkAAAQAvgAQBAC+ALAEAL4AYAQAvgAQBAC+ACAEAL+AsAQAssCwBAC7xLqqoH9IL//wIAAFUFAA
file-lock AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC9AAAEALAAAAQAsAfgBAC0D7AEALgNMBQAvQ6wZAC/T/D0ALdAAOQAt0AA5AC7SqD6kH8P9L/wIAVQAUAA
file-pen AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AFpQAvggf9AC9Dg0kELALjgQQsALbhAC0ALLkALwIMLQAvA4gJAC9C/kKoH0Bv0/wIAAEAVAA
file-pen-line AFAVAACA//8HANCq6i8A4AHQegDgAdDiAOABwAIA4AHAAgHgAQDRH+ABAPQ94AEAPTjgAUAPLeABwEMP4AHQ0QPgAeD5AOCh8C8A4KGQBgHgAQAAB9CqqqoHgP///wIAUFUFAA
file-play AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABBkAL4EF/QAvggftCC+CBh0sL4IHnRwvgQb9AC+BBG0AL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-question-mark AFAVAACA//8HANCqqi4A4AEAuADgAQDgAeABvoAH4MHrQwfg0UFHC+CBgEcL4AHgQgvgAbhAC+ABFEAL4AEAQAvgARRAC+ABKEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-scan AFAVAACA//8HANCq6h8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAAAH4AEAAADgAQAAAOABQA8f4AHABz3gAcABNOABAAAA4AEAAADgAcABNNCqwQc9gP9HDx8AVAAAAA
file-search-corner AFBVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAAAfgAQAAAOABgH8A4AHg+gHgAbDAAuABsMAC4AHg5QHgAcD/AtCqBpULgP8PAB0AVAEAAA
file-signal AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEARgvgAQhLC+ARLE4L4HEsTgvgESxOC+ABCEsL4AEARgvgAQBAC9CqqqoHgP///wIAUFUFAA
file-spreadsheet AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvg8cNPC+ChgkoL4AEAQAvgoYJKC+Dxw08L4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-symlink AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL0EACQAsAQA9ACwBVPkALgP+/QAvQVj5AC+BBD0AL4EECQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-terminal AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4GEAQAvg8QFAC+DBA0AL4OECQAvgsQBAC+ABqEoL4AGoSgvgAQBAC9CqqqoHgP///wIAUFUFAA
file-type AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4IGqQgvg0f9HC+CBKEIL4AEoQAvgAShAC+ABfUAL4AFpQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-up AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEoQAvgAb5AC+CB/0IL4NGqRwvgQShBC+ABKEAL4AEoQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-video-camera AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAuQAABACwAAAEALkGpQQAv0//tBC3SV70ILdIDXQgt0gNtCC7Sq/5IH8P/24QIAFQAAAA
file-volume AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL0AAAQAtAAABACwB8AEALkL84QAv0t3RAC3S0sEALdLSwQAv0t3RAC5C/OKQHAHwA/QIAAAAQAA
folder-archive AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtAAABeC0AQAd4LQBAB3gtAAAAeC0AAAF4LQBAB3gtAIALeCwA4C84bBWwODj4//E9LZBq0B8EAAAAAQAAAAAAAA
folder-check AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtAAAAeC0AAAJ4LQDAB3gt0PEBeC3AfwB4LQAfAHgtAAQAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-clock AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao+LQAAADgtAAAAOC0AAAAkLQAAqgEtAND/Cy0A8AEeLQB4JDwtADg4OCwAOLg4bBU4UDj4v7QALZBq4KsLAABA/wIAAAAAAA
folder-closed AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADitqqqqev3///9/bVVVVXktAAAAeC0AAAB4LQAAAHgtAAAAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-cog AAAAAABQVQAAAPT/AQAAbJUDAAAsQK+qCi0AqaouLQAAADgtAAAAeC0AAAB4LQAAADQtAAAAEC0AAFgCLQAA/QctAIBfLywAQAcdbFVABx34/4dfL5CqAf0HAAAAWAIAAAAAAA
folder-down AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtABQAeC0AKAB4LQAoAHgt0GkHeC3A/wN4LQD/AHgtADwAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-heart AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao+LQAAADgtAAAAeC0AAAB4LQAAADQtAAAAEC0AAAQBLQBA/x8tAMCnPSwAwAI4bFXBBz34/0sPH5CqBv0HAAAA9AEAAAAAAA
folder-input AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0AqaouLQAAADgcFAAAeAR8AAB4APQBAHj8/wMAeKj6AgB4ALQAAHgYLAAAeC0AAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-key AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao+LQAAADgtAAAAOC0AAAAkLQAAgAEtAADAAi0AAMAfLQAAwActAADAAiwAANAHbFUV9A/4/784HZCqarQOAAAA4AcAAAAAAA
folder-lock AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao+LQAAADgtAAAAeC0AAAA4LQAAABAtAAD0AS0AAP0HLQAAXQctAECuGywAwP8/bFXQAnj4/9MCeJCqwao6AACA/y8AAABUAQ
folder-output AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0AqaouHAAAADhAAQAAeNADAAB49AEAAHj8/wMAePiqAgB44AEAAHiAAwAAeAAAAAA4aFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-pen AAAAAABQFQAAAPT/AQAAbNUHAAAsQL+qCi0Aqao+LQAAADgtQAEAeC3gHwB4HLgtAHgELiwAeIALHgB44IIHAHi04AIAeDi4AAA4vB9UVTn8B///LxQAqaoGAAAAAAAAAAAAAA
folder-search AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0AqaouLQAAADgtAAAAeC0AAAB4LQAAAHgtAAAAJC0AAP4BLQCA6wMtAMBCBywAwEIHbFXAlwf4/0v/C5CqBlQeAAAAAAQAAAAAAA
folder-search-2 AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtABUAeC2AvwB4LcDmAXgt0NEBeC3A5wF4LUD/AngtAEQHeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-symlink AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0AqaouLQAAADgcEAAAeAjwAAB4ANADAHjk/w8AeLzqCwB4LOACAHgtsAAAeC0AAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-tree AAAAAAAQAFABAHQA+A8AdAB4rQZ0ACj4H/R/KAAdtGooAB10ALiqHnQA9P8PdABAVQB0AEAAAHQA9AsAdAC4rgZ0ACj8H/BqKEAdkGooAB0AAHhVHgAA+P8PAABQVQEAAAAAAA
folder-up AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtABQAeC0AfQB4LUD/AXgt0P8HeC2AKAJ4LQAoAHgtACgAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-x AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtAAAAeC2AggJ4LUDrAXgtAL4AeC0AvgB4LYDrAngtgEECeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folders AAAAAAAAQAUAAAD0fwAAAHz1qgYALND/LwAsAAA4dCwAAHg8LAAAeCwsAAB4LSwAAHgtLAAAeC0sAAB4Lbiqqj4t9P//Hy0AVVUBLAAAAABsVVUtAPT//x8AQFVVAQAAAAAAAA
package-2 AAAAAAAAVFUVAAD+/78AQFt95QHAAyjAA9ABKEAH8FV9VQ/0////H7RVVVUedAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
server-cog AFVVVQD0////H7yqqqo+LAAAAHgtCgAAeC0KAAB4LQCWAHi8QP8BPvTh10sfANBBBwAA0EEHAPTh10sfvED/AT4sAJYAeC0KAAB4LQoAAHgtAAAAeLyqqqo+9P///x9AVVVVAQ
user-cog AAAAAAAAUAEAAAD4CwAAAG8+AABAB3QAAIADsAAAgAOwAABAC3gAAAC+LwQBAPQH/AMAAED+GwBVgQsu0P9DBx20VYELLjwAQP4bLAAA/AMtAAAEARwAAAAABAAAAAAAAAAAAA
party-popper AAAAAAAAQEcHPgAKC8EbAAAO4AEAAArgAAAAALo0ALyALyQA7oIDAACPC0AKQAsu4D+AL7hgJMC64AIA0OGCCwTgggsOHfQL7g8AeG7+AQA8/RsAAOxvAAAA+AIAAAAAAAAAAA
cake AAAAAAAAAAAAAAAUFBQAACwoOAAAAAAAAAAAAAAAACwoOAAALCg4AEC+vr4BwP///wPQAQBAB+AFQEAL4C/0Swvg+n6+C+CRC/QL4AEAQAvkVVVVG/z///8/VFVVVRUAAAAAAA
circle-dot AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAKAA4LAC+ADgsAL4AOCwAKAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-ellipsis AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LBgoJDgsGCgkOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
toy-brick AAAAAAAAAAAAAABpAWkAQP/D/wGAl8PWAoCX19YC8P///w+0qqqqHnQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddFVVVR30////H5CqqqoGAAAAAAAAAAAAAA
newspaper AABVVQAA+P//HwCuqqo+AA4AAHgACqpqeABKr7p4UIsHoHj0S6u6eGwL/394LApUBXgtClQFeC1K/794LQqpangtCgAAeC1KqgJ4LUqqAngtCgAAeLyvqqo+9P///x9AVVVVAQ
mic-vocal AAAAAAAAAJC/AAAA9OoDAAA8QAsAAB0ADgAADgAdAAAPAB0AgB8ADgDQfoALAPTw+wIAfNBrAAAeuAAAQEsvAACA0wcAAID/AQAAgC8AAACAA/0HAEDrrx8AAP4BBAAAAAAAAA
music-2 AAAAAAAAAOACAAAA8AsAAACwfgAAALD0AQAAsIABAACwAAAAALAAAAAAsAAAAACwAAAAALAAAAD4uwAAAK6+AABAC7gAAIADsAAAgAOwAABAC3gAAACuLgAAAPgLAAAAAAAAAA
music-3 AAAAAAAAAAANAAAAAB4AAAAAHgAAAAAeAAAAAB4AAAAAHgAAAAAeAAAAAB4AAAAAHgAAAAAeAABA/x4AANDrHwAA8AAfAACwAA4AALAADgAA8AAPAADQ6wcAAED/AQAAAAAAAA
music-4 AAAAAAAAAADkDwAAkL8eAED+Bh0A0BtAHgDQAfkfANDpbx0A0L8BHQDQBgAdANABAB0A0AH4HgDQAa4fANVBCx7Q/0EHHfD1AQsOdNAB/Qd00AGkAeC6AAAAgC8AAAAAAAAAAA
air-vent AAAAAABQVVVVBfT///8fbFVVVTksAAAAOC1QVQV4Lf7/v3gtqapqeCwAAAA4uEqCoS6giteiCgCA1wIAAInXAgAAjtMCAACO0+IAAP3S0gIAZMDCAgAAwOsBAABAvwAAAAAAAA
apple AAAAAAAAALQAAAAAeAAAAKlpagCA////AuAGfYALdAAAAC08AAAAPCwAAAA4LAAAADgsAAAAOCwAAAA4OAAAACx0AAAAHbAAAAAO4AEAQAvAAxTAA0Cv//oBAP2WfwAAAAAAAA
banana AAAAAAAAAPgCAAAArAsAAAAsHgAAADg8AAAAOHQAAAB0sAAAAHSwAAAAdKAAQP4/sADQq36wAJAB/7oAAIDX/wcA9EFtH5B/AB4t+AaACzgsAOQCNLyqfwAQ5P8LAAAAAAAAAA
cherry AAAAAAAAAPgGAAAA/H8AAAD95QIAAO6HCwAAjh8eAABL/z4AQAffPwDAAx0UANABLACQ+oK+BvT///8fPBR9FDwsADwAOCwAPAA4LAA8ADh4AL4ALeDq66sLgP9B/wIAAAAAAA
egg-fried AAAAAAAA+W8AAICv+gEA0ALABwDwAEAPAHQAAH0AdAAU9AJ0gL+AD7Dg5gItsLCABzi0sEAHOHiwgAM4LNDqAjgsQL8ALCwAAAAfOABA6gf0AfC/AdCrfgAAAP4bAAAAAAAAAA
grape AAAAAAAAAFABOAAA+At+AP1urn8Arw/4NkAHDvwCgANuvgtAW/8LHoD/hwsd0OYCDx7gwEP/C+DA7+sC4Ob/gQP0v+CBA3x50NIDLLTg/wEs9L8ZALi+GgAA4B8AAAAAAAAAAA
ice-cream-cone AAAAAAAAQP8BAADg6wsAALQAHgAAOAAsAAAuALgAQBsA5AGAAwDAAkCrquoBAP7/vwAAeAAtAACwAA4AAOAACwAA0EEHAADAggMAAIDXAgAAAOsAAAAAvgAAAAB9AAAAAAAAAA
pizza AAAAAAAAAJAvAAAA+ToAAIAvdAAA4AK5AAC40P8AAC644QGASx/gAdDCB/gC4OABrQO0dABOBzgsLA4LLB0eLQ9sDgS4D/hvgOAfQP77ASwAUP4bOAAAkP86AAAAkC8AAAAAAA
joystick AAAAAAAAABQAAABA/wEAAMDXAwAA0EEHAADQQQcAAMDXAwAAQP8BAAAAPAAAAAAoAAAACigAAEBffVUB4P///wu0VVVVHnQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
usb AAAAAAAAAAAABAAAAJAfAAAA4A8AgAbgCwDQD7gGAOALLgAAuIELAAAu4IIBQAu44AeABy7wBwCLH7gBAO7+LwAAvZAHAAAuAAAA4AsAAAD0AwAAAPACAAAAQAAAAAAAAAAAAA
wand-sparkles AAAAAAAAgAfQCwDQD/QuAIAHfThAAkAfPYAD0Ecf9C/02wfQG33+AYBDH30AANBHHwAA9NEHAAB99MECQB995AfQRx/4H/TRB8ACfPQBgAEsfQAAALgfAAAA4AcAAAAAAAAAAA
bone AAAAAAAAAEC/AAAAwOsBAADAwgcAAMCCLwAA0AI4AAD0ATgAAH2kPgBAH/0fANBHHwAA9NEHAPR/9AEAvBp9AAAsQB8AACyABwAA+IIDAADQgwMAAEDrAwAAAP4BAAAAAAAAAA
git-compare AAAAAAAABQAAANB/AAAA8PUAAAB00KEqAHTQob4A8PUAsADQfwCgAAAPAKAAAAoAoAAACgCgAAAKAPAAAAoA/QcADgBfDwC+SgcdAKhKBx0AAABfDwAAAP0HAAAAUAAAAAAAAA
git-pull-request-closed AAAAAAAABQAAANB/AAoK8PUArgt00AH4AnTQAfgC8PUArgvQfwAKCgAPAAAAAAoAoAAACgCgAAAKAPAAAAoA/QcACgBfDwAKQAcdAApABx0ACgBfDwAKAP0HAAAAUAAAAAAAAA
git-pull-request-draft AAAAAAAABQAAANB/AAAA8PUAUAB00AGgAHTQAaAA8PUAAADQfwBQAAAPAKAAAAoAoAAACgAAAAAKAFAAAAoA/QcACgBfDwAKQAcdAApABx0ACgBfDwAKAP0HAAAAUAAAAAAAAA
tags AFAFAAAA/f8CAACuqgsAAAoALgAACga4ABxKD+ACLQoGgAstCgAALi0eAAA4LXwAADgt8AEALSzAB0APuAAf0APgAnz0AIAL8D8AAC6ACgAAuAAAAADgOgAAAIAvAAAAAAAAAA
flip-horizontal AAAAAABAFShUAeB/KP0LtBUoVB50AAAAHXQAAAAddAAoAB10ACgAHXQAKAAddAAAAB10AAAAHXQAKAAddAAoAB10ACgAHXQAAAAddAAAAB20FShUHuB/KP0LQBUoVAEAAAAAAA
flip-horizontal-2 AAAVAAAA+P8vAAC8qj4AALgALgAA4IILAACA6wIAAAC+AAAAABQAAAAAAAAAqKCCCiqooIIKKgAAAAAAAAAUAAAAAL4AAACA6wIAAOCCCwAAuAAuAAC8qj4AAPj/LwAAABUAAA
flip-vertical AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB0QAAAABAAAAAAAqKCCCiqooIIKKgAAAAAAEAAAAAR0AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
flip-vertical-2 AAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAALgAAAAu/AIogD+sCyjgOi0uKLh4LXgALXgteAAteCwuKLh4rAso4Dr8AiiAP7gAAAAuAAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
mail-check AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4/QEAQH/tCwDgey1+AL14LfSWH3gtgP8CeC0AKAAkLQAAAAAtAAAAJCwAAAA9bFUBXR/4/y/9B5CqGvQBAAAAAAAAAAAAAA
mail-minus AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4/QEAQH/tCwDgey1+AL14LfSWH3gtgP8CeC0AKAB4LQAAADQtAAAAECwAAAAAbFUB/T/4/y+pKpCqGgAAAAAAAAAAAAAAAA
mail-open AAAAAAAAAL4AAADQ6wcAAPRBHwAAfgC9ANALAOAH9AEAQB98AAAAPXwAAAA9/QYAkH9tLwD4eS34QS94LdDrB3gtAL4AeC0AAAB4LQAAAHgtAAAAeLyqqqo+9P///x9AVVVVAQ
mail-plus AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4/QEAQH/tCwDgey1+AL14LfSWH3gtgP8CeC0AKAAkLQAAQAEtAADAAiwAAMACbFUB/T/4/y/pK5CqGsACAAAAwAIAAAAAAA
mail-question-mark AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAB4/QEAQH/tCwDgey1+AL00LfSWHxAtgP8CAC0AKNAfLQAA4D4tAAAAOCwAAAAubFVVAQv4//8fAJCqqgYBAAAAAAcAAAAAAA
mail-search AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4/QEAQH/tCwDgey1+AL14LfSWH3gtgP8CNC0AKFAQLQAA/QctAABfDywAQAcdbFVBBx34/x9fD5CqBv0vAAAAUDgAAAAAAA
mail-warning AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAB4/QEAQH/tCwDgey1+AL04LfSWHxAtgP8CAC0AKAAHLQAAQAstAABACywAAEALbFVVAQb4//8fAJCqqgoBAAAAAAcAAAAAAA
mail-x AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4/QEAQH/tCwDgey1+AL14LfSWH3gtgP8CNC0AaAAQLQAAAAAtAAAsLCwAALgfbFUF4Af4/3/wC5CqGnwuAAAAGBgAAAAAAA
mails AAAAAAAAQFVVBQD0//8fAHxVVTkAfAAAPQD8AoB/AKwf9Hp0LL1+eCws4At4LCwAAHgtLAAAOC18VVU5LfT//x8tQFVVAS0AAAAALAAANABsVVU9APT//x8AQFVVAQAAAAAAAA
braces AAAAAAAAFAAUAAB/AP0AgBcA1AKAAwDAAoADAMACgAMAwAKAAwDAAoADAMAC4AIAgAvgAgCAC4ADAMACgAMAwAKAAwDAAoADAMACgAMAwAKAFwDUAgB/AP0AABQAFAAAAAAAAA
file-braces AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4IGCQgvg0YJHC+DRQUcL4PFBTwvg0UFHC+DRgkcL4IGCQgvgAQBAC9CqqqoHgP///wIAUFUFAA
file-braces-corner AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC9AAAEALAAAAQAsAAABAC8DTAkAL0IEDQAvggQdAC/BAC0AL8EALQAvggQdAC9CBQ6oHwNPC/wIAAAAVAA
file-type-corner AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC9AAAEALAAAAQAtAVQBAC/D/C0ALtL4PQAt0LA5ACwAsAEALACwAQAsALABACwAtpKoHAH74/wIABFAVAA
heart-pulse AAAAAAAAAAAAAABVAFkAgP/X/wLwVv+RD3gAKAAtLAAAADgsAIABOCwA0AI4PEDiBzz0//f/H+Crv+kLwAd90AMAHzz0AAB8FD0AAOBBCwAAgOsCAAAAvgAAAAAUAAAAAAAAAA
medal AFRVBQCA////AtCvqvoHtB4AtB44LAA4LDj0/x8sdPCqDx3g0IIHC9CC14IHgEf/0QIA2//nAAD+Qb8AADwUPAAALC04AAAsKDgAADgoLAAAtAAeAADg6wsAAED/AQAAAAAAAA
megaphone-off AAAAAAAsAAAAAbgAAJAP4AIA+R7QC/gvHfAvqAEddLgAAB109AIAHXT0CwAddLQuAB20tbkAHeD//wIdQK+rCx0ATgcuCAAdD7gAACwt4AIAeCyACwDwLgAuANALADgAAAAAAA
scan-face AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXQAAAAdIEAAAQgA0EEHAABAAAEAAAAAAAAAAAAAAACwAA4AAODrCwAgQP8BCHQAAAAddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
sun-snow AAAAAAAAAAEQAABAQzgAAEDDLwDgAIC/ANABQL8AAECBAwAA4MMCAQC4gUMHKCxA7ysoLEDvKwC4gUMHAODDAgEAQIEDANABQL8A4ACAvwAAQMMvAABAQzgAAAABEAAAAAAAAA
trophy AFBVBQAA/f9/AJCvqvoG/AsA4D9sCwDgeS0KAKB4LAoAoDi8CwDgLuQPAPAbAB4AtAAAfAA9AAD0lh8AAJD/BgAAgNcCAADgwwsAAPhBLwAALAA4AEC+qr4B0P///wcAVVVVAA
webhook AAAAAAAAQP8BAADQ6wcAAPAACwAAsCgAAACweAAAAPCwAAAA0OEBAADAwgMAANBBCwAA8AD+BhB0AKQfOCwAAC0sHqlqOCxK/784PMAHADy05QFAHtB/AOAHAAUAQAAAAAAAAA
citrus AAAAAACADwAAANA+AAAA8PQAAAB0+AMAADhtDwAALB49AAAsrvoAACz+/wMALF75DwAsHe4+ADi82/YAdPTS0gPg0NfmD9BD/789QA+kGjgAfQBALwDkq/oHAED+bwAAAAAAAA
rectangle-horizontal AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
rectangle-vertical AFBVBQAA/v+/AECrquoBgAMAwAKAAwDAAoADAMACgAMAwAKAAwDAAoADAMACgAMAwAKAAwDAAoADAMACgAMAwAKAAwDAAoADAMACgAMAwAKAAwDAAkCrquoBAP7/vwAAUFUFAA
concierge-bell AAAAAAAAAAAAAAAAaQAAAED/AQAAADwAAAAAKAAAAJD/BgAA+KovAAAuALgAQAsA4AHAAwDAA9ABAEAH4Kqqqgv4////L2xVVVU5bFVVVTn8////P5CqqqoGAAAAAAAAAAAAAA
fan AAAAAAAAAP4DAADQ6wMAAPDBAgAAeNABAAA84L8AACzg+ge8LQBAD/w/AAAtLCkoADgsAChoOHgAAPw/8AEAeD7Qrws4AAD+CzwAAEAHLQAAgEMPAADA6wcAAMC/AAAAAAAAAA
microwave AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSxABQA4Lf3/oHgtruqheC0K0KJ4LQrQongtCtCieC1e1aJ4Lf7/oXgtVFUAeCwAAAA4+P///y+Qr6r6BgAKAKAAAAAAAAAAAAAAAA
refrigerator AABVAAAA+P8vAACuqroAQAsA4AGAAwDAAoADQMcCgANAxwKAq6rrAoD///8CgFdV1wKAA0DHAoADAMICgAMAwAKAAwDAAoADAMACgAMAwAKAAwDAAkCrquoBAP7/vwAAUFUFAA
shower-head AAAAAAAAAAAAAEAAAAAA0FIGAgCA//8HAABv9AEAQAt8AABABx8EAIDDBw0GQPcBAAcAf3AAAAAfYDgAgAcBFAAAQYMBAAAAwAEAAAAAAAAAAA4AAAAABQAAAAAAAAAAAAAAAA
arrow-up-down AAAAAAAAAAAAAAAUABQAAH4AOACA/wE4AOD+BzgAtGwPOAAQLAU4AAAsADgAACwAOAAALAA4AAAsADgAACxQOAQALPA5HgAs0L8HACxA/wEALAC9AAAUABQAAAAAAAAAAAAAAA
sailboat AAAAAAAAwAsAAADgLwAAAPS7AAAAvNcDAACeRx8AQIsHfQDAgwf0AeCBB8AHtIAHAB70////H5Dqq6oGAIAHAACQ6quqBvT///8fdAAAAB2wAAAADtCrquoHQP///wEAAFUAAA
plug AAAAAAAA0EEHAADQQQcAANBBBwAA0EEHAADQVQcAAP3/fwAArqq6AAAKAKAAAAoAoAAACgCgAAAOALAAAC0AeAAAuKouAADg/wsAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
plug-2 AAAAAAAA0EEHAADQQQcAANBBBwAA0EEHAADVVVcAgP///wJAr6r6AQAKAKAAAA4AsAAADgCwAAAtAHgAALgALgAA4OsLAABAvgEAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
book-open-check AAAAAABQVQBVAfT/1/8fbFX/VTksADwAeC0AKAAkLQAoAAAtACgAEC0AKAA8LQAoCR8tACj9By0AKPQBLQAoUCQtACgAeCwAKAA4+P++/y+Qqv+qBgAAfQAAAAAAAAAAAAAAAA
ear AAAAAAAAQP8GAADgqy8AALgAuAAALajgAAAO/9IBAE6HxwIAigvCAgBALtACAAAs4AEAAC60AABACz0AAACACwAAANACAAAF8AAAAAqwAAAAHnQAAAC9PgAAAPQLAAAAAAAAAA
ear-off AAAAAAAsQP8GALjQqy8A4EIAuACAC6TgAAAu9NIBAL6AxwIA6gLCAgCAC9ACAAAu4AEAQL+gAABA5gIAAADACwAAANAvAAAF8LgAAAqw4AIAHnSACwC9PgAuAPQLADgAAAAAAA
heading AAAAAAAAAAAAAAAFAFAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAAAKAKAAAK6qugAArqq6AAAKAKAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAAAFAFAAAAAAAAAAAAAAAA
heading-1 AAAAAAAAAAAAAAAAAAAAAAAAAACQACgAAOABKAAA4AEoAADgASgAAeABKNAH4Ksu9Avgqy5kC+ABKEAL4AEoQAvgAShAC+ABKEALkAAoAAYAAAAAAAAAAAAAAAAAAAAAAAAAAA
heading-2 AAAAAAAAAAAAAAAAAAAAAAAAAACQACgAAOABKAAA4AEoAADgAShAAeABKPQL4KsudB7gqy4AHeABKIAP4AEo4ALgASi0AOABKLgKkAAopAoAAAAAAAAAAAAAAAAAAAAAAAAAAA
heading-3 AAAAAAAAAAAAAAAAAAAAAAAAAACQACgAAOABKAAA4AEoAADgAShAAeABKPAL4KsuYB7gqy4AHuABKMAP4AEoQB7gASgAHeABKLgPkAAo4AYAAAAAAAAAAAAAAAAAAAAAAAAAAA
heading-4 AAAAAAAAAAAAAAAAAAAAAAAAAACQACgAAOABKAAA4AEoAADgASgUBOABKDgd4KsuOB3gqy54HeABKPQf4AEokB7gASgAHeABKAAdkAAoAAgAAAAAAAAAAAAAAAAAAAAAAAAAAA
heading-5 AAAAAAAAAAAAAAAAAAAAAAAAAACQACgAAOABKAAA4AEoAADgASikBuABKPgf4KsueAHgqy74AuABKKQP4AEoAB3gASgAHuABKPgLkAAopAIAAAAAAAAAAAAAAAAAAAAAAAAAAA
heading-6 AAAAAAAAAAAAAAAAAAAAAAAAAACQACgAAOABKAAA4AEoAADgASgAAeABKIAH4Ksu0ALgqy7wAOABKPQH4AEouA7gASg4HeABKPQPkAAokAYAAAAAAAAAAAAAAAAAAAAAAAAAAA
spline AAAAAAAAAABAAQAAAPALAABAeh4AAPg/HQBAb/QPANAHkAIAtAAAAAA8AAAAAB4AAAAACwAAAEAHAAAAgAMAAACABwAAAPAfAAAAdCwAAAC0LQAAAOAPAAAAQAEAAAAAAAAAAA
cat AAAAAABQBQBQAfB/AP0PdPmqbx10gP8CHbAAAAAOsAAAAA7gAAAAC+AAAAALsAAAAA50AAAAHXRwAA0ddGAUCR7wAH0AD9ACKIAHgAsA4AIAvlW+AADk/xsAAABVAAAAAAAAAA
dog AAAAAAAAFAAUAED/Qf8C0NfrlwfgQf8BD7AAAAAddJAACSw4sAAdOLh+ALw98B8A4B/QAQBAB9BxAE0H0GEUSQfQAX1AB8ACKMADQAsA4AEAvlW+AADk/xsAAABVAAAAAAAAAA
check-check AAAAAAAAAAAAAAAAAAAAAAAAAAAAAACgAAAAALgAAAAALgAAAIALEAAA4AI8GAC4AB98AC7AB/CBC/ABwOdSfAAAv/AfAAAs0AcAAAAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAA
bean AAAAAAAAANC/AQAA+OoHAAAuAB8AAB8ALABAPwA4AIC3ADgA5LIAOIC/tAA44B89ACy0/R8ALTygAgAeLAAAQAssAADAAywAAOABOAAAfQD0AJAfANCr/gIAQP5rAAAAAAAAAA
bean-off AAAAAAAsANC/AbgA+OoH4AIuAB+ACx8ALAAuPQA4ALh0ADgA9AIAOIC/CwA44B8uADy0/b8ALTyg4gIeLACACwosAAAuACwAALgAOAAA/QL0AJCfC9Cr/gIuQP5rADgAAAAAAA
candy AAAAAAAAAAC8AQAAAP0PAAAAXh4AAKkeLQCA/189AODX/j8A9Ne2BgCt17IAAI7XsgAAjteyAACO13oAkJ7XLwD8v9cLAHz1/wEAeLRqAAC0tQAAAPB/AAAAQD4AAAAAAAAAAA
candy-off AAAAAAAsAAC8AbgAAP0P4AIAXh6AC6geLQAu+F89ALjQ/j8A+IK1BgCtC7AAAI4vsAAAjrugAACO5wIAkJ6HCwD8v4cvAHz1/7oAeLRq4AK0tQCAC/B/AAAuQD4AADgAAAAAAA
dna AAAAAAAAAEAHAAAA0AMAAADgCwAAALAuAAAAtCQAAAD4AREAAFQAPwAAAKwfAKTq/waQ/6saAPQ6AAAA/AAVAABEQC8AAAAYHgAAALgOAAAA4AsAAADABwAAANABAAAAAAAAAA
dna-off AAAAAAAsAEAHALgA0AMA4ALgCwCAC7AtAAAutCQAALjgAREA4EIAPwCAC6wfAKQv+AaQ/78QAPQ64AIA/ACBCwBEQAsuAAAYHrgAAHgO4AIA4AuACwDABwAuANABADgAAAAAAA
egg-off AAAAAAAsQP8BALjQ6wsA4EIALgCACwB4AAAvAPAAQL8A0AGA4wLAAsCCC4AD0AEuQAfQAbhAB+AB4EIL0AGACwbQAQAuAMADALgAQAsA8AIALgD4CwD4qi8uAJD/BjgAAAAAAA
flask-conical-off AABVAAAs4P8LALiQ6wYA4ELTAgCAC9ECAAAu0AIAALjQAgAA4IIBAADQCwAAAPAuAAAAdLgAAAB89QIAAP7/CwAAW1UuAIAHALgA0AIA4ALQAQCAC9CqqqovgP///zoAUFUFAA
hop AAAAAAB0kP8GALT9qn8A4B8A9AHQApT+AfAA/esCdAAsgAc4AHgADiwE+KseLL1+/h8s7R8sLSxOBywsOA4LuDl0C/7+P/ALrh8t0C8ODjhAuR4dOADQ/746AADl7y8AAAAAAA
hop-off AAAAAAAskP8GALjgqn8A4AIA9AHQC5D+AfAu+OsCdLgQgAc44AIADiyEC6geLL0v+B8s7b8ALSxO5wI8OA6LCzh0C/4vOPALrr8A0C8O7gJAuR6dCwDg/74vAADl7z8AAAAAAA
milk AEBVAQAA8P8PAADgqgsAANBBBwAA0EEHAADgAAsAALQAHQAAPAA8AAAsADgAACwAOAAALAA4AAC8GjgAAPz/PwAALKQ+AAAsADgAACwAOAAALAA4AAC4qi4AAPT/HwAAAFUAAA
milk-off AEBVAQAs8P8PALjgqgsA4IJABwCAC0AHAAAuAAsAALgAHQAA/AI8AACsCzgAACwuOAAALLgAAAC8+gIAAPz/CwAALKQuAAAsALgAACwA+AIALAC4CwC4qi4uAPT/HzgAAFUAAA
nut AAAAAAB0kP8GALT9qn8A4B8A9AHQApT+AfAA/f8AdAAs4AI4ADiACywEOAAeLL0+ACws7R8AOCwOAAA4OA4AADh0DwAAOPAvAAAs0L8AAB1A4QJAHgCAr/4PAAD5bwEAAAAAAA
nut-off AAAAAAAskP8GALjgqn8A4AIA9AHQC5D+AfAu+P8AdLgQ4AI44AKACyyECwAeLL0vACws7b8AOCwO4AI4OA6ACzh0DwAuOPAfALgA0L8A4AJA4QLACwCAr/4vAAD5bzkAAAAAAA
vegan AAAAAAAskP+WP7j9qv860B8AfDjQCwAtLfAeAJ0fdDgA/h84tABfLCzggQc4LMDCAzgsgNcBOCxA6wA4OAC+ACx0AL4AHfAAfQAP0AJ8gAdAHzz0AQD9vn8AAJD/BgAAAAAAAA
wheat AAAAAAQAABDgPwAA9Lh6AAD9LzgAAE8fOADQC18uAPQL/wsAfJ//A0Ae/UIP0B/9AR/0Lv7rBzj4W/8BOPgDPQA4+FsfAPSu/gcA0Au4AADgD3wAALj9HwAALKQGAAAAAAAAAA
wheat-off AAAAAAQsABDgP7gA9Lh64AL9LziAC04fOAAuAF8uALgA/wsA/EL/A0CeC0EP0B8uAB/0Lr7ABzj464IBOPiDCwA4+FsvAPSu/rsA0Au44ALgD3yAC7j9HwAuLKQGADgAAAAAAA
wine-off AABVAAAs0P8HALjgqgsA4EIADgCACwAdAAAuACwAALwALAAA/AI9AAD8Cz4AAHwuKAAAdLgAAADg9gIAAID/CwAAADwuAAAAKLgAAAAo4AIAACiACwCQvgYuAPD/DzgAQFUBAA
dumbbell AAAAEAAAABD9GQAA/e8vAADfSx8AAA8OPQAALgR4AAC40D4AAOCCH9AL4AsP8C64Lh10uC64D/DgC+AH9IILAAC8Ay4AAC0AuAAAfPDgAAD04fcAAPj7fwAAZH8EAAAABAAAAA
monitor-smartphone AAAAAABQVVUFAPT//38AbFVVtQAsAACgAC0AAAAALQAAVAUtAAD+Hy0AQFs5LABABzhsVUEHePj/Twd4kKpHB3gAgEcHeADoSwd4AKhKBzgAAEBbOQAAAP4fAAAAVAEAAAAAAA
pilcrow AAAAAAAAAAAAAABQqqoBAPj//wIAbrU5AEAHsDgAgAOwOACAA7A4AEAHsDgAAB+wOAAA/b84AACQujgAAACwOAAAALA4AAAAsDgAAACwOAAAALA4AAAAUBQAAAAAAAAAAAAAAA
captions AAAAAAAAAAAAAAAAAAAAgKqqqgLw////D3QAAAAddAAAAB10AAAAHXSokBoddPzhPx10AAAAHXRUBRUddPxPPx10VAUVHXQAAAAd8P///w+AqqqqAgAAAAAAAAAAAAAAAAAAAA
beef AAAAAAAAQP8GAADgqy8AALgAuAAALajgAAAO/9ICAEuHxwNAR0fHC4AD79MP4AK54B60AAC4HSwAAC4dLADQCw48QP6BB/j+G+AC8GoAvQDgAZAfAMCr/gIAQP8bAAAAAAAAAA
fish AAAAAAAAUFUAAADw/wcAEOBWDwD4gacvAPxL//8BLN5b1wcs/YEDHiw8wAItOB3Aojg4HcCiOCw8wAItLP2BAx4s3lvXB/xL//8B+AGvLwAQQFsPAADA/wcAAEBVAAAAAAAAAA
ice-cream-bowl AAAAAAAAABQAAABA/wEAANDXBwAA4EELAAD9138AQF++9QGABzzQAtCrvuoH0P///wfQAQBAB8ADAMADQB8A9AEA/ap/AACQ/wYAAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
salad AAAAAAAAAABEAQAAkP8LAAD8Zh4AqV4AHYD/CwAO0MICDh3Q0YELHtDB4kIL4Ov/6gv0qqqqH3QAAAAdsAAAAA7gAQBAC8ADAMADQB8A9AEAvVV+AAD8/z8AAFRVFQAAAAAAAA
sandwich AAAAAAAAAAAAAAAAFAAAAED/AQAA0NcHAAD4QS8AAC4AuADQCwDgB/Srquof/P///z8tAAAAeGxVVVU5/P///z9s+Vb5OS3QC3x4/P9v/j+kqvqrGgAAUAEAAAAAAAAAAAAAAA
soup AAAAAAAABAQEAAAeLS0AACwsOAAAHi0tJAAODh04AB4tLS0ABAQUHgAAAAALoKqq6gv0qqqqH3QAAAAdsAAAAA7gAQBAC8ADAMADQB8A9AEAvVV+AAD8/z8AAFRVFQAAAAAAAA
database-backup AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAIdAAoVAC0AWj/B/Qv+FcfdH74Bjx0APgPOHQAUAE4dAAAADj0AbAALdCv0asLAPlC/wIAAAAAAA
battery-warning AAAAAAAAAAAAAAAAAAAAAAAAAACgCoAqALgKgL4ALEADsAAtgAegEC2AB6A0LYAHoHgtQAKgeC0AAKA0LQABoBAsQAOwALgKgL4AoAqAGgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
vote AAAAAAAAAAAAAAAAAAAAAKmqagBA////AYADAMACgAMAwAKAAwDBAoADgMcCgIPhwgKAw7vAAoBDL8ACgAMFwAKAAwDAAoADAMAC/P///z+oqqqqKgAAAAAAAAAAAAAAAAAAAA
picture-in-picture AAAAAAAAAAAAAAQQAAAAPLCkqgL0tPj/D9C3AAAdQL8AAB2kvgAAHfx/AAAdUAUAAAAAAABVAXQA9P8vdAC4qjp0ACgAePBqKAB4kGooAHgAAHhVOQAA+P8/AABQVQUAAAAAAA
picture-in-picture-2 AAAAAAAAAAAAAJCqqqoB+P///wtsVVVVHiwAAAAdLQAAAB0tAAAAHS0AAAAELQAAAAAtAOD/Gy0AuKo+LQA4ADgsACgAeLhqKAA4oGp4VTkAAPT/LwAAUKoGAAAAAAAAAAAAAA
fish-off AAAAAAAsQFUAALjg/wcA8EJVDwD4C6AvAPwv+P8BLL5A1wcs/YIDHiy8CwAtOB0uoDg4HbigOCw84AItLP2BCx4s3lsvBPxL/78A+AGv7wIQQFuPCwDA/wcuAEBVADgAAAAAAA
grip AAAAAAAAAAAAAEABFEAB0At94AfQC77gB4AGKJACAAAAAAAAAAAAAEACKIAB0Au+4AfQC77gB0ACKIABAAAAAAAAAAAAAIAGKJAC0Au+4AfQC33gB0ABFEABAAAAAAAAAAAAAA
creative-commons AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAABR04+IM/LCxt4RY4LA6wADgsDrAAOCxt4RY4OPiDPyx0UAAFHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
remove-formatting AAAAAAAAAAAAAECqqqoB0P///wvgVXlVC+ABOAALkAAsAAYAAB0AAAAADgAAAAALAAAAQAcAAACAAwEBAMBCSwcA0ALuAgDgAfgAAPUB/QKA/0+LB0CqBgEBAAAAAAAAAAAAAA
construction AAAAAAAABAAQAAAsADgAACwAOACkvqq+Gvz6668+/cEHH3jtBx98eC0ffPB5LXzwwXtt9dVXf/z///8/kL6qvgYALAA4AAAsADgAACwAOAAALAA4AAAsADgAAAQAEAAAAAAAAA
funnel-x AAAAAABQVRUAAPz/fxgofFUVuB64AADgC+ABAOALgAcAuB4AHwAYKAB8AAAAAPQAAgAA0IIDAACAwwIAAIDXAgAAgNcCAACA1wIAAIDXAgAAQNcCAABA7wEAAAD5AAAAAAAAAA
square-split-horizontal AAAAAABAFShUAeB/KP0LtBUoVB50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB20FShUHuB/KP0LQBUoVAEAAAAAAA
square-split-vertical AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB0QAAAABAAAAAAAqKqqqiqoqqqqKgAAAAAAEAAAAAR0AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
hand-helping AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABIAfAND/8T4A9Kp/OAA9QB89QA/pRx/sAqnRB/gAAPQB4EKqPgCA6/8LAAC+FQAAAHgAAAAAYAAAAAAAAAAAAAAAAAAAAAAAAA
footprints AAAAAAAA/gAAAMDrAgAA4IEDAACwgANqAHSAg/8CdIDDggd0wMICD7DQwQIO8ODAAh3gv4ADHeC6QAce4LUACw7QdQCuC9B/AP4LQBoAXgsAAABeCwAAAK0HAAAA+AIAAAAAAA
ship AAAAAAAAACgAAACkvhoAAP///wGAV1XVAoADAMACgAMAwAKAQ77BAoD3/98CgL8o/gL0ByjQH3QAFAAddAAAAB2wAAAADuAAAAAL0OIL4B/sv369Pvgf9B8QQAFAAQAAAAAAAA
stamp AAAAAAAAAL4AAACA6wIAANBBBwAA0EEHAADAggMAAIDDAgAAgNcCAACA1wIAAIDXAgBA/v+/AcCrquoD0AEAQAfgAQBAC9CrquoHgKqqqgIAAAAAAECqqqoBgP///wIAVVUVAA
tower-control AAAUAAAAAL4AAAAAfQAAAAAoAACQqr6qBtD76+8HwMKCgwOAw4LDAoCHg9ICQIfD0gEA////AAD5qm8AALQAHgAAtAAeAAC0AB4AALQAHgAAtAAeAAC0AB4AAHAADQAAAAAAAA
pill AAAAAAAAAED+AgAA0KsLAAC0AC0AAC4AOACACwA4AOACADgA+AIALACuCwAegAsugAfQArjgArQA4LoAOACALwAsAIALACwA4AIALAC4AAB4AB4AAODqBwAAgL8BAAAAAAAAAA
tablets AAAAAACA/wEAAODqCwAAeMAfAAAs8C0AACx8LAAALB8sAAD8By0AAPRBDwAA4P8HqgFAqtD/CwAA8AEeAAB4ADwAALiqPgAA+P8/AAA4ADgAALQALQAA4KsLAABA/wIAAAAAAA
router AAAAAAAAAPi/AABAv/oHAMAHQA8AQJAaBAAA9H8AAAAkYAAAAAABAAAAQAcAAABABwAAVVVXAPT///8fvKqqqj4sAAAAeC1KAgB4LUoCAHgtAAAAeLyqqqo+9P///x9AVVVVAQ
blinds AAAAAABQVVVVBfT///8f4FVVVQXgAQAAAODx//8H4KGqqgbgAQAAAOChqqoG4PH//wfgAQAAAOBRVVUB4PH//wfgUVVVAfgHAAAALEv//wdsS6qqBvQHAAAAQAAAAAAAAAAAAA
forklift AAAAAAAAAAANAAAAAB4AAKQGHgAA/S8eAAAOuB4AAArgHwAACoAfAAAKAB4AkK8qHgDwqioeAHQAAB4AdAAAHgC0BqQeAPQf/R8AdPxP/z+0rZ6rKuAP/AIAQAFQAAAAAAAAAA
utility-pole AAAAAAAQBCgQBHQsKDgduL6+vi78////PwAuKLgAALgoLgAA4KoLAACA/wIAAAC+AAAAADwAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
nfc AAAAAAAAAAAcAAAAEDwAAACwdAAAQOGxAACAw+IAAEqH0wEAHovDAgAdTscCACxOxwIALE7HAgAdTscCAA6LwwIASofTAQCAw+IAAEDhsQAAALB0AAAAEDwAAAAAHAAAAAAAAA
smartphone-nfc AAAAAAAAAAAAAAAAAAABAAAAQAugagAYDrj6ACwdLNBheCwt0OG0OC3Q0bE4LdDRsTgt0NGxOC3Q0bE4LdDhtDgs0GF4LLj6ACwdoGoAGA4AAAAACwAAAAABAAAAAAAAAAAAAA
bird AAAAAAAAAAAFAAAA0L8AAADw5QIAAHiABwAALk0vAEAfST8AwDtACwDgdUALALSwQAcAPLCABwAedMACQAs48AHAQx59AOD7/x8A+Or/AgAsgNcCAARAwwEAAABBAAAAAAAAAA
brain AAAAAAAA9NcfAACtvnoAAA48sADADyjwA+AOKLALtAAoAB50ACgAHfQAPAAfuAC+AC4s0P8HOCyAaQI4LAAoADh4ACgALfALKOAP0As84AfQAn2AB4Cr/+oCAP6CvwAAAAAAAA
brain-circuit AAAAAAAA9AegAAC9HvgBAA4srQDADygeAOAOeF4GtAD4/w90ALiqC/QALAAAuAAuBAAs0P8fACyAuR4ALAAoAAB4ACgAAPALuKoB0Au86gfQAi1AC4CrD4APAP4CAAYAAAAAAA
brain-cog AAAAAAAA9NcfAACtvnoAAA48sADADxTwA+AOALALtACWAB50QP8BHfTg1wsfuNBBBy4s0EEHOCzg1ws4LED/ATh4AJYALfALAOAP0AsU4AfQAn2AB4Cr/+oCAP6CvwAAAAAAAA
circle-parking AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AABQAPdMD/AR040KoDLCzQQQc4LNDrAzgs0KsBOCzQAQA4ONABACx00AEAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-parking-off AAAAAAAskP8GALj9qn8A4B8A9AGACwCABwAuBAAPJPj/AR044KsDLCyASwc4LAD+AzgsAPgBOCyA4AI4ONCBCyx00AEuHfAAALgP0AIA4AdAHwCACwD9qgsuAJD/BjgAAAAAAA
square-parking AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQABQAddMD/AR100KoDHXTQQQcddNDrAx100KsBHXTQAQAddNABAB100AEAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-parking-off AAAAAABsVVVVAfj///8L4FdVVR6ACwAAHQAuBAAdIPj/AR104KsDHXSASwcddAD+Ax10APgBHXSA4AIddNCBCx100AEuHXQAALgddAAA4B+0VVWBH+D//wsuQFVVATgAAAAAAA
plane-landing AAAAAAAAAAkAAAAAfwAA0EK7AADwy+MAAHTe4QAAOP7gAAA8dNABALQA0AIA0AuAGwAAvgC9AQDkG9AHAEC+AQ4AAOQbHQAAQP4fAAAAoAYAAAAAAKSqqqoa/P///z9QVVVVBQ
plane-takeoff AAAAAAAAAAAAAAAAAAAAABQAAABAvwBAAUDrAuQfAEtfvjkAHf0LOAAsUAAukHkA4Av8fwC+ATwF5BsAdEC+AQDw5RsAANC/AQAAAAUAAAAAAAAAAKSqqqoa/P///z9QVVVVBQ
square-chevron-down AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10EAAEHXTwAA8ddNDDBx10QP8BHXQAfQAddAAUAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-chevron-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddADQAR10APQAHXQAPQAddEAPAB10QA8AHXQAPQAddAD0AB10ANABHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-chevron-right AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEAHAB10AB8AHXQAfAAddADwAR10APABHXQAfAAddAAfAB10QAcAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-chevron-up AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10ABQAHXQAfQAddED/AR100MMHHXTwAA8ddBAABB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
receipt AAAAAADA6+vrA9C+vr4H4BUUVAvgAQBAC+ABaEEL4NH/Twvg8b5GC+CxKEAL4OG+Qgvggb5LC+ABKE4L4JG+Twvg8f9HC+BBKUAL4AEAQAvgFRRUC9C+vr4HwOvr6wcAAAAAAA
mailbox AAAAAAAAAAAAAAAAAAAAQKqqqgHg////C7SQBwAuPAALFTgsGU6/OC0uDrU4LQAOoHgtAA4AeC0ADgB4LQAOAHgtAA4AeCwADgA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
door-closed AAAAAAAAVFUVAAD///8AgFdV1QKAAwDAAoADAMACgAMAwAKAAwDAAoADAMACgIMAwAKAgwDAAoADAMACgAMAwAKAAwDAAoADAMACgAMAwAKUV1XVFvz///8/VFVVVRUAAAAAAA
door-open AAAAAAAAVL8WAAD/6/8AgJcH1AKAgwfAAoCDB8ACgIMHwAKAgwfAAoCDB8ACgIOHwQKAg4fBAoCDB8ACgIMHwAKAgwfAAoCDB8ACgIMHwAKUlwfAFvz/q/8/VFX/ahUAAAAAAA
atom AAAAAAAABQBQANC/Qf4H8OX/Ww90AP8AHXSA6wIdsOCCCw7guAAuC9AvKPgHwAu+4APAC77gA9AvKPgH4LgALguw4IILDnSA6wIddAD/AB3w5f9bD9C/Qf4HAAUAUAAAAAAAAA
case-lower AAAAAAAAAAAAAAAAAAAAAAAAAAAAAIABAAAA0AIAAAXRUgCA/9P/AuDm15sLtIDXAh50gNcCHbCA1wIO4OrXqwuAv8P+AgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
case-sensitive AAAAAAAAAAAAAAAAAAAAAAAAAAAAGQAAAAAvAAAAQH8AUBCAtwD4P9DiAG5+4NBBC3jw/0MHeLSqBwt4PAALrn4cAA74OwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
case-upper AAAAAAAAAAAAAAAAAAAAAAAAAAAAGQCqAgAvQO8LQH9ABx6At0AHHdDiQKsP4NBB/y/w/0MHOLSqRwc4PABLqz4cAA7/HwAAABQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
replace AAAAAAAAUAEBAQD9wwcPAF7BAh0ACgAAAHTaAQAA8P9AAATAP8ACHgAPgAcPAAAAAAAAFQAAAPD/AgAAtKoDAAB0gAcAAHSABwAAdIAHAAC0lQMAAPD/AwAAQFUAAAAAAAAAAA
replace-all AAAAAAAAUAEBAQD9wwcPAF7BAh0ACgAAAHTaAQAA8P9AAATAP8ACHgAPgAcPAAAAAAAAFQAAAPD/wsMDtKqDRwd0gEdHC3SAR0cLdIBHRwu0lUNHC/D/w8MHQFVAQAAAAAAAAA
space AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAYAAAAJCwAAAA4/P///z+kqqqqGgAAAAAAAAAAAAAAAAAAAA
text-select AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQBQVQAAEPz/BwR0pKoBHXQAAAAdAKiqKgAAqKoqAHQAAAAddKRqAB0Q/L8ABABQBQAAdAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
whole-word AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAwAEAABTRFgBA/9P/AcDX19cD0IHXQgfQgddCB8DX19cDQP/D/wEYFEEUJCwAAAA4/P///z+kqqqqGgAAAAAAAAAAAAAAAAAAAA
castle AAAAAAAAAEEAAABKw6EAAO7ruwAA/v+/AAAKAKAABAoAoBAcCgCgNL2vqvp+/f///38tAAAAeC0AFAB4LUD/AXgtwNcDeC3QQQd4LNBBB3hs5ZZbOfT///8fQFVVVQEAAAAAAA
church AAAAAAAAAH0AAACA+wIAAOCCCwAAfQB9AAAeKLQAAAp9oACAS//hAvQLfeAffAoooD0sCiigeC0KAKB4LQoUoHgtCv+geC1K16F4LIrXojhsn9f2OfT///8fQFVVVQEAAAAAAA
hotel AFBVBQCA////AtCqqqoH4AEAQAvgAQBAC+BxKE0L4GEUSQvgAQBAC+BhFEkL4HEoTQvgAQBAC+ABFEAL4IH/Qgvg0ddHC+CB10IL4IHXQgvggddCC9Cq66oHgP///wIAUFUFAA
school AAAAAAAAQL4AAADg6wsAAL5BvgDQHwD0B5ALfeAGAEr/oQAAStehAABL/+EA0At94Af4CwDgLywKAKA4LQoUoHgtCv+geC1K16F4LIrXonhsn9f2OfT///8fQFVVVQEAAAAAAA
store AFBVAQAA/v+/AICrquoC0AIAgAfwAAAAD3gAAAAtLAAAADgsFBQUOLi/vv4u4Ofr2wvgAQBAC+ABVUAL4MH/Qwvg0ZZHC+DRQUcL4NFBRwvQ5pabB4D///8CAFVVVQAAAAAAAA
university AAAAAAAAAL4AAADQ6wcAAPhBLwCkLwD4GrwGAJA+LQC+AHgtQOsBeC1A1wF4LUr/oXgtCmmgeC0AAAB4LQUUUHgtCv+geC1A1wF4LIDXAnhslddWOfT///8fQFVVVQEAAAAAAA
warehouse AAAAAAAAQL4BAADk6xsAQL4AvgHgCwDgC7wAAAAuLFRVFTgt/v+/eC1eVbV4LQoAoHgt/v+/eC2uqrp4LQoAoHgtrqq6eC3+/794LAoAoHhsX1X1OfT///8fQFVVVQEAAAAAAA
orbit AAAAAAAAkP9BAQD9qvALQB8AeB7QAgA4HfAAAPQPdAAUkB44QP8BLCzA1wM4LNBBBzgs0EEHOCzA1wM4OED/ASy0BhQAHfAfAAAPdCwAgAe0LQD0AeAPqn8AQEH/BgAAAAAAAA
clipboard-paste AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAQAvgAQAABuABACQA4AEAuADgAUDlAuAB+P8H4AGk6gPgAQD0AOABADQA4AEAAAHQAQAAB9CqqqoHgP///wIAUFUFAA
step-back AAAAAAAAAAAAAAAAQAUEAADgHx0AAL49HQDQGzgdAPgBOB2ALwA4HeAGADgdtAAAOB20AAA4HeAGADgdQC8AOB0A+AE4HQDQGzgdAAC+PR0AAOAfHQAAQAUEAAAAAAAAAAAAAA
step-forward AAAAAAAAAAAAABBQAQAAdPQLAAB0fH4AAHQs5AcAdCxALwB0LAD4AXQsAJALdCwAAB50LAAAHnQsAJALdCwA+AF0LEAvAHQs5AcAdHy+AAB09AsAABBQAQAAAAAAAAAAAAAAAA
rat AAAAAAAAAPRLAQAAvf4PAAAOeC0AAA4kOACQLwA4APwaBC0AHwAND4AHAAQtwAIAADjQAS2+OuAB+esf0AHQAgDAA9ABAOC/+gsAuKqqCgAsAAAAALyqagAA9P+/AABAVRUAAA
book-copy AABAVQEAQP//DwDAqqoeANABAB0A0AEAHdDSAQAd8NIBAB100AEAHXTQAQAddNABAB100P//H3TQq6oedNABAB10wKuqHvRG//8P9AYAAAB0AAABALCqqgcA0P//AwAAVBUAAA
book-dashed AAAQAABAf/jwA9AbZJAH0AEAAAtAAAAAAQAAAAAAkAAAAAbgAQBAC9AAAAAHAAAAAAAAAAAAANAAAAAH4AEAQAvgaqSgC+B/+PAH4AEAAADQAQAAAdAbZJAHQH/49AMAABAAAA
book-down AEBVVQBA////A9CrqqoH0AEAQAvgAQBAC+ABKEAL4AEoQAvgQShBC+DRvkcL4EH/QQvgAb5AC+ABFEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-key AEAVAABA/784ANCrargB0AEA+ALgAQA4AOABADgA4AEAvQDgAQDrAeABQMcC4AEA/wHgAQBpAOABAAAA4AEAAAfgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-lock AFAAAABA/0MvANCrwbsA0AHAogDgAeT7AuABuOoH4AEoQAvgAShAC+ABuKoH4AH0/wLgAQAAAOABAAAB4AEAAAfgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-marked AEBVVQBA////A9Crq64H0IEHXgvggQdeC+CBB14L4IH7Xgvggf9fC+BBS08L4AEAQAvgAQBAC+ABAEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-minus AEBVVQBA////A9CrqqoH0AEAQAvgAQBAC+ABAEAL4AEAQAvgQapBC+DR/0cL4AFVQAvgAQBAC+ABAEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-plus AEBVVQBA////A9CrqqoH0AEAQAvgAQBAC+ABKEAL4AEoQAvgQb5BC+DR/0cL4AF9QAvgAShAC+ABFEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-up AEBVVQBA////A9CrqqoH0AEAQAvgAQBAC+ABKEAL4AG+QAvggf9CC+DRaUcL4AEoQAvgAShAC+ABFEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-x AEBVVQBA////A9CrqqoH0AEAQAvgAQBAC+BBQUEL4IHXQgvgAf9AC+ABfUAL4EH/QQvgwcNDC+ABAEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
disc-2 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdED/AR040OsHLCzwAA84LLAoDjgssCgOOCzwAA84ONDrByx0QP8BHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-arrow-out-down-left AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LAAoADgYAC4AOACACwA4BOACACwcuAAAHS0uAAAPrQsAgAf9AgD0Af0apH8A/H/4BgBQBQAAAA
circle-arrow-out-down-right AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LAAoADgsALgAJCwA4AIAOACACxB0AAAuNPAAALh40AIA4HpAHwCAfwD9GqR/AJAv/T8AAABQBQ
circle-arrow-out-up-left UAUAAAD8f/gGAP0apH8A/QIA9AGtCwCABy0uAAAPHLgAAB0E4AIALACACwA4GAAuADgsACgAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-arrow-out-up-right AAAAUAUAkC/9PwD9GqR/QB8AgH/QAgDgevAAALh4dAAALjQ4AIALECwA4AIALAC4ACQsACgAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
copy-check AFUVAAD0//8HALyqqg8ALQAADQAtAAAAAC0AVFUALdD//x8t8KqqPi20AAB4LbQAAHgttACgeC20AHh4fLR4Lnj0tPQLeAC00AJ4ALQAAHgAtAAAeADwqqo+AND//x8AAFVVAQ
copy-minus AFUVAAD0//8HALyqqg8ALQAADQAtAAAAAC0AVFUALdD//x8t8KqqPi20AAB4LbQAAHgttAAAeC20UBV4fLT4v3j0tFAVeAC0AAB4ALQAAHgAtAAAeADwqqo+AND//x8AAFVVAQ
copy-plus AFUVAAD0//8HALyqqg8ALQAADQAtAAAAAC0AVFUALdD//x8t8KqqPi20AAB4LbQAAngttEAHeC20kBt4fLT4v3j0tJAbeAC0QAd4ALQAAngAtAAAeADwqqo+AND//x8AAFVVAQ
copy-slash AFUVAAD0//8HALyqqg8ALQAADQAtAAAAAC0AVFUALdD//x8t8KqqPi20AAB4LbQAoHgttAC4eC20AC54fLSAC3j0tOACeAC0uAB4ALQoAHgAtAAAeADwqqo+AND//x8AAFVVAQ
copy-x AFUVAAD0//8HALyqqg8ALQAADQAtAAAAAC0AVFUALdD//x8t8KqqPi20AAB4LbQQEHgttLR4eC204C94fLTAD3j0tOAveAC0tHh4ALQQEHgAtAAAeADwqqo+AND//x8AAFVVAQ
circle-equal AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04pKoaLCz8/z84LFBVBTgsUFUFOCz8/z84OKSqGix0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-off AAAAAAAskP8GALjgqn8A4AIA9AHQCwDAB/AuAAAPdLgAAB044AIALCyACwA4LAAuADgsALgAOCwA4AI4OACACyx0AAAuGPAAALgA0AIA4AJAHwD0CwD9qn8uAJD/BjgAAAAAAA
circle-slash AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAR04AIAHLCwA4AI4LAC4ADgsAC4AOCyACwA4ONACACx0QAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circuit-board AAAAAABAVVVVAeD///8LtFVVeR50AAA4HXTgAjgddLhbPR10LP4fHXS4WwEddOACAB10AIALHXRA5S4ddPS/OB10fOUuHXQsgAsddCwAAB20bVVVHuD///8LQFVVVQEAAAAAAA
radio-tower AAAAAADAAwDAA+ABAEALtDQAGB44PAA8LCwdfXQ4LE7/sTgtTtexeCxO/7E4LB19dDg4HH04LLQAvgAe4AHrQAvAQ9eBAgCA6wIAANDrBwAA4EELAADwAA8AAHAADQAAAAAAAA
test-tube AABVAAAA4P8LAADQ6wcAAMCCAwAAwIIDAADAggMAAMCCAwAAwIIDAADAggMAAMCCAwAAwIIDAADAggMAAMDrAwAAwP8DAADAlgMAAMCCAwAAwIIDAACA6wIAAAC+AAAAAAAAAA
test-tube-diagonal AAAAAAAAAAAdAAAAAH0AAAAA/wEAAMDHBwAA8AEfAAB8QD8AAB/QFwDAB/QAAPABPQAAfEAPAAAf0AMAwKv6AADw/z8AAHiVDwAALNADAAAs9AAAALg+AAAA4AsAAAAAAAAAAA
test-tubes QFUAVQH0/8P/H+DqgqsL4NFBRwvg0UFHC+DRQUcL4NFBRwvg0UFHC+DRQUcL4NFBRwvg0UFHC+DRQUcL4OpBqwvg/0H/C+DVQVcL4NFBRwvQ0UFHB9D7AO8HQH8A/QEAAAAAAA
list-tree AAAAAAAAAAAAAAAAAAAAIKCqqgp08P//H3QAAAAAdAAAAAB0AAAAAHQAAAAA9Gqgqgr0aqCqCnQAAAAAdAAAAAB0AAAAAHQAAAAA8H/g/x+AapCqCgAAAAAAAAAAAAAAAAAAAA
folder-git AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtAAAAeC0AaQB4LQD/AHgt/Nc/eC2k6xp4LQC+AHgtABQAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
folder-git-2 AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0AqaouLQAAADgtAFAAeC0A/QJ4LQCeB3gtAJ4HeC0A/QIkLQDwAAAtAPBBBiwA8NcvbBXw/zj4/7H0OZBqsNAfAACwAAEAAAAAAA
message-square-dashed AAAAAABQUEEFAfTwww8fbFBBBTktAAAAeBgAAAAkAAAAAAAEAAAAEBwAAAA0LQAAAHgYAAAAJAAAAAAABAAAABAcAAAANC0AAAA4LfDDDy+toIIKBvwBAAAAfAAAAAAAAAAAAA
message-square-plus AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AAAB4LQAoAHgtACgAeC2AvgJ4LdD/B3gtACgAeC0AKAB4LQAUAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
messages-square AFUVAAD0//8HALyqqg8ALQAAHgAtAAAeAC0AAB4ALQAAHgEtAAAeHy0AAA45LanqCzitr6oCePwCAAB4vBAAAHgQcAAAeACwAAB4AOD/v3gAQKrqegAAAIA/AAAAAD0AAAAAAA
shield-question-mark AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABvkAL4MHrQwvg0UFHC+CBgEcL4AHgQgvgAbhAC9ABFEAH0AEAQAfAAhSAA4AHKNACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
save-all AEBVBQAA+P+/AACuq+oDAIoHQA8YSq8KLS0Kqgo4LQoAAHgtCgAAeC0KqSp4LUr/v3gtigegeC2KB6B4LYoHoHgtjgegOC39r/o+LaSqqgotAAAAALyqqmoA9P//vwBAVVUVAA
moon-star AAAAAAAAAAUAAQDgLwAHAL0ukC9AHx7gP8AHDgAL4AEOAAawAB0AALQAPAAAdAD0QQp0AND/H7QAAGkesAAAAA7gAQBAC8ADANADQB8A9AEAvZZ+AADg/wsAAABVAAAAAAAAAA
repeat-2 AAAAAAAAAAAAAAAAAAAAAAAAAABAAqlqAOALqfoB9C8AwAKsewDAAoQTAMACgAMAwAKAAwDAAoADAMQSgAMA3TqAAwD4H0CvauALAKlqgAEAAAAAAAAAAAAAAAAAAAAAAAAAAA
sparkles AAAAAAAAAH0ABwAAvpAbAADr4D8AAOtACwBA1wEGAEDXAQAA1MMXAOT/Qf8bvBYAlD68FgCUPuT/Qf8bANTDFwAAQNcBAKBC1wEA/AvrAAAsC+sAALwLvgAA9AJ9AAAAAAAAAA
arrow-down-0-1 AAAAAAAAAAAAAAAUABQAACwA/gEALEDbAgAsQMcCACxAxwIALADrAQAsAL0AACwAAAAALAAEAAAsQD8AECwFPQC0bA84AND+BzgAgP8BOAAAfkD/AgAUAKkBAAAAAAAAAAAAAA
arrow-down-1-0 AAAAAAAAAAAAAAAUABkAACxAPwAALAA4AAAsADgAACwAOAAALAC9AQAsQP8CACwAVAAALAAAAAAsAL0AECwF6wG0bE/HAtD+R8cCgP9B2wIAfgD+AQAUABQAAAAAAAAAAAAAAA
arrow-down-a-z AAAAAAAAAAAAAAAUAFQAACwA/gIALACbBwAsQFcHACxA/wsALECrCwAsQAcHACwAAAAALABUAAAsQP8HECwF6QO0bA/wAdD+B3gAgP8BbgAAfkD/BwAUAKkBAAAAAAAAAAAAAA
arrow-down-z-a AAAAAAAAAAAAAAAUAKkBACxA/wcALADkAgAsAPQAACwAPAAALACuAQAsQP8HACwAVAAALAAAAAAsAP0BECwF7we0bE9HB9D+R+8LgP9B7wsAfkAHBwAUAAEBAAAAAAAAAAAAAA
arrow-right-left AAAAAAAAAAAEAAAAAB0AAAAAuAAAAADgAtD///8HkKqq+gcAAAD0AQAAAH0AAAAAHQAAdAAAAAB9AAAAQB8AAADQr6qqBtD///8HgAsAAAAALQAAAAB0AAAAABAAAAAAAAAAAA
arrow-up-0-1 AAAAAAAAAAAAAAAUABQAAH4A/gGA/0HbAuD+R8cCtGxPxwIQLAXrAQAsAL0AACwAAAAALAAEAAAsQD8AACwAPQAALAA4AAAsADgAACwAOAAALED/AgAUAKkBAAAAAAAAAAAAAA
arrow-up-1-0 AAAAAAAAAAAAAAAUABkAAH5APwCA/wE4AOD+BzgAtGwPOAAQLAW9AQAsQP8CACwAVAAALAAAAAAsAL0AACwA6wEALEDHAgAsQMcCACxA2wIALAD+AQAUABQAAAAAAAAAAAAAAA
arrow-up-a-z AAAAAAAAAAAAAAAUAFQAAH4A/gKA/wGbB+D+R1cHtGxP/wsQLEWrCwAsQAcHACwAAAAALABUAAAsQP8HACwA6QMALADwAQAsAHgAACwAbgAALED/BwAUAKkBAAAAAAAAAAAAAA
arrow-up-wide-narrow AAAAAAAAAAAAAAAUAAAAAH4AAACA/wEAAOD+BwAAtGwPAAAQLAUAAAAsAAAAACypqgoALKmqCgAsAAAAACypagAALP6/AAAsVBUAACxQAAAALP4HAAAUqQEAAAAAAAAAAAAAAA
arrow-up-z-a AAAAAAAAAAAAAAAUAKkBAH5A/weA/wHkAuD+B/QAtGwPPAAQLAWuAQAsQP8HACwAVAAALAAAAAAsAP0BACwA7wcALEBHBwAsQO8LACxA7wsALEAHBwAUAAEBAAAAAAAAAAAAAA
arrow-big-down-dash AAAAAAAAAAAAAABAqgEAAND/BwAAAFUAAAAAFAAAAMD/AwAA0KoHAADQQQcAgPpBrwLQqwDqB8AHANADQB8A9AEAfQB9AAD0QR8AANDXBwAAQP8BAAAAaQAAAAAAAAAAAAAAAA
arrow-big-left-dash AAAAAAAAAAAAAAAABAAAAEAvAAAA0C8AAAD0KQAAAH14AQFAH/gPB9AHUE4L4AEAXgvgAQBeC9AHUE4LQB/4DwcAfXgBAQD0KQAAANAvAAAAQC8AAAAABAAAAAAAAAAAAAAAAA
arrow-big-right-dash AAAAAAAAAAAAAAAAUAAAAAD4AQAAAPgHAAAAaB8AQEAtfQDQ8C/0AeCxBdAH4LUAQAvgtQBAC+CxBdAH0PAv9AFAQC19AAAAaB8AAAD4BwAAAPgBAAAAEAAAAAAAAAAAAAAAAA
arrow-big-up-dash AAAAAAAAAAAAAAAAaQAAAED/AQAA0NcHAAD0QR8AAH0AfQBAHwD0AcAHANAD0KsA6geA+kGvAgDQQQcAANCqBwAAwP8DAAAAFAAAAABVAAAA0P8HAABAqgEAAAAAAAAAAAAAAA
monitor-down AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC0AKAB4LQAoAHgtQCgBeC3Qvgd4LUD/AXgtAL4AeC0AFAB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
monitor-up AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC0AKAB4LQC+AHgtgP8CeC3QaQd4LQAoAHgtACgAeC0AFAB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
iteration-ccw AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADAMAD0AEAQAfQAQBAB9ABAAAH0AEAAADQAgAAAIADAB0AQA8AfAAAfQDwAQD0r/oHAECq+gcAAADwAQAAAHwAAAAAHQAAAAAAAA
iteration-cw AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADAMAD0AEAQAfQAQBAB9AAAEALAAAAQAcAAACABwB0AMACAD0A8AFADwB9ANCv+h8A0K+qAQBADwAAAAA9AAAAAHQAAAAAAAAAAA
workflow AAAAAABAVQAAAOD/BwAAtFUPAAB0AA4AAHQADgAAdAAOAAB0AA4AAPCqCwAA0P8CAAAALID/BwAs4KoPACywAB0AuLoAHQDgvwAdAACwAB0AAPBVHgAA0P8LAAAAVQEAAAAAAA
app-window AAAAAAAAAAAAAJCqqqoG+P///y9sVdX2OWxV1fY5/f///3+tqqqqei0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
square-arrow-down AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAoAB10ACgAHXQAKAAddGAoCR108GkPHXTA/wMddAD/AB10ADwAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAsAB10AB8AHXTABwAddPCrCh108KsKHXTABwAddAAfAB10ACwAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-right AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAA4AB10APQAHXQA0AMddKDqDx10oOoPHXQA0AMddAD0AB10ADgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-up AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAA8AB10AP8AHXTA/wMddPBpDx10YCgJHXQAKAAddAAoAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
bell-dot AAAAAAAAgB/4AgDwCq4LAHxABx4AHUAHHQAOAF8PAA4A/QcACwBQAAALAAAAQAsAkACABwDQAtACAIAH8AAAAA/0qqqqH+D///8LAAAAAAAAAEEAAABA6wEAAAC+AAAAAAAAAA
panel-bottom AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHbRVVVUe9P///x+0VVVVHnQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
panel-bottom-close AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddNBBBx10gOsCHXQAvgAddAAoAB10AAAAHbRVVVUe9P///x+0VVVVHnQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
panel-bottom-dashed AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHbRBQUEe9NPDxx+0QUFBHnQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
panel-bottom-open AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAKAAddAC+AB10gOsCHXTQQQcddAAAAB10AAAAHbRVVVUe9P///x+0VVVVHnQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
panel-left-dashed AAAAAABAVVVVAeD///8LtOVWVR500AEAHXQAAAAddEAAAB100AEAHXTQAQAddAAAAB10AAAAHXTQAQAddNABAB10QAAAHXQAAAAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
panel-right AAAAAABAVVVVAeD///8LtFWVWx50AEAHHXQAQAcddABABx10AEAHHXQAQAcddABABx10AEAHHXQAQAcddABABx10AEAHHXQAQAcddABABx20VZVbHuD///8LQFVVVQEAAAAAAA
panel-right-close AAAAAABAVVVVAeD///8LtFWVWx50AEAHHXQAQAcddBBABx10sEAHHXTgQgcddIBLBx10gEsHHXTQQgcddLBABx10EEAHHXQAQAcddABABx20VZVbHuD///8LQFVVVQEAAAAAAA
panel-right-dashed AAAAAABAVVVVAeD///8LtFWVWx50AEAHHXQAAAAddAAAAR10AEAHHXQAQAcddAAAAB10AAAAHXQAQAcddABABx10AAABHXQAAAAddABABx20VZVbHuD///8LQFVVVQEAAAAAAA
panel-right-open AAAAAABAVVVVAeD///8LtFWVWx50AEAHHXQAQAcddABBBx10gEMHHXTgQQcddLhABx10uEAHHXTgQQcddIBDBx10AEEHHXQAQAcddABABx20VZVbHuD///8LQFVVVQEAAAAAAA
panel-top AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
panel-top-close AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10ACgAHXQAvgAddIDrAh100EEHHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
panel-top-dashed AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtEFBQR7008PHH7RBQUEedAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
panel-top-open AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHXTQQQcddIDrAh10AL4AHXQAKAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
rows-2 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAd9Kqqqh/0qqqqH3QAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
ligature AAAAAAAAAAAAAAAAVQAAAID/AgAA4JYLAACwAAYAALAAAAAAtAAAAAC0AAAAAP6CCgAA/oIfAAC0AB4AALQAHgAAtAAeAAC0AB4AALQAHgAA/sO/AACpQWoAAAAAAAAAAAAAAA
fold-horizontal AAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAAAAAAAAAAEoQACAByjQAgAfKPQAqH8A/SqofwD9KgAfKPQAgAco0AIAAShAAAAAAAAAAAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
fold-vertical AAAAAAAAACgAAAAAKAAAAIAoAgAA0P8HAABA/wEAAAB9AAAAABQAAAAAAAAAqKCCCiqooIIKKgAAAAAAAAAUAAAAAH0AAABA/wEAAND/BwAAgCgCAAAAKAAAAAAoAAAAAAAAAA
unfold-horizontal AAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAAAAAAAAAAEoQADAAyjAA/ABKEAP/GoAqT/8agCpP/ABKEAPwAMowAMAAShAAAAAAAAAAAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
unfold-vertical AAAAAAAAADwAAAAA/wAAAMD/AwAA0GkHAAAAKAAAAAAoAAAAABQAAAAAAAAAqKCCCiqooIIKKgAAAAAAAAAUAAAAACgAAAAAKAAAANBpBwAAwP8DAAAA/wAAAAA8AAAAAAAAAA
merge AAAAAAAAADwAAAAA/wAAAMD/AwAA8GkPAABgKAkAAAAoAAAAACgAAAAAKAAAAAAoAAAAACwAAAAALQAAAAAfAAAAwAcCAADwQQ8AAHwAPQAAHwD0AMAHANAD0AEAQAcAAAAAAA
split AAAAAABQFQBUBfR/AP0f9BcA1B/0CwDgH3QuALgddLgALh0Q4EILBACACwEAAAAeAAAAACwAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
biohazard AAAAAAAAAAAAAAAcADQAAB1VdAAADv+wAAAdVXQAACwAOACAvhS+AvT7/68ffIDXAj0EQetBEEAH/9ABAA888AAALTx4AAAUfRQAAED/AAAA5NcbAAC4QC4AAAAAAAAAAAAAAA
radiation AAAAAAAAAAAAAAAZAGQAQH8A/QHQtgCeB/DgQQsPdMDDAx040MMHLCzwAA84vLoorj6kaiipGgAAAAAAAEDrAQAAwP8DAADgQQsAALAADgAAeAAtAAD4qi8AAJD/BgAAAAAAAA
brackets AAAAAAAAFQBUAdB/AP0H4BUAVAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgFQBUC9B/AP0HQBUAVAEAAAAAAA
parentheses AAAAAAAAEAAEAAB4AC0AAC0AeAAADwDwAIAHANACwAIAgAPQAQBAB9ABAEAH0AEAQAfQAQBAB9ABAEAH0AEAQAfAAgCAA4AHANACAA8A8AAALQB4AAB4AC0AABAABAAAAAAAAA
memory-stick AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCriqqqovLAAAADgtEBQEeH1wKA19vbQoHn4tYCgJeC0AAAB4vKqqqj70////H+C1fV4LkGAoCQYAAAAAAAAAAAAAAAAAAAAAAAAAAA
pc-case AFBVBQAA/v+/AECrquoBgAMAwAKAg6rCAoCDqsICgAMAwAKAQ6rBAoDT/8cCgANVwAKAAwDAAoADQMcCgAMAwQKAAwDAAoADAMACgAMAwAKAAwDAAkCrquoBAP7/vwAAUFUFAA
satellite AAAAAAAAQAEAAADgCwAAALgugAEALrjmAgAO8L8AAC18fQAAuB+0AADgB7QAANAC/QIAwEePB1BA7wMe9Af9Ah5QLpCLCwB4AP4CAPAApAAA0AEAAADQAQAAAEAAAAAAAAAAAA
satellite-dish AAAAAAAAAPgGAAAApH8AAAAA9AEAAKiBBwAA+AsPAAAALh1QAAB4LPQCYLA4uAu4sDgsLi6gJCz4CwAALOADAAAsgAsAAHgALgAA8AC4AADQB+ABAECv+gEAAPhvAAAAAAAAAA
touchpad AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4LQAAAHgtAAAAeC0AAAB4LQAAAHhtVVVVef3///9/raq+qnotACgAeCwAKAA4bFV9VTn4////L5CqqqoGAAAAAAAAAAAAAA
touchpad-off AAAAAAAsAAAAALhAqqoG+IL//y+sC1VVOSwuAAA4LbgAAHgt4AIAeC2ACwB4LQAuAHhtVbkAeP3//0J/raq+C3ktACguNCwAKLgQbFV95QL4////C1CqqqouAAAAADgAAAAAAA
wallpaper AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC24AQB4Le4DAHgtjgMAeC3uA354LbjB63otAPCBfy0AfAB+LAAfADi86q+qPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
combine AAAAAABAVUBAAfD/w8MHtJVDRwt0gEdHC3SAR0cLdIBHRwu0qoNHB/D/wsMDABUAAAAAAABQAHQEgP8PdDzAqh509NACHfD60wIdkPrTAh0A9MBWHgA8wP8PAAQAVQEAAAAAAA
arrow-down-to-dot AAAAAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAEoQACAByjQAgAfKPQAAHwoPQAA8GkPAADA/wMAAAD/AAAAADwAAAAAAAAAAAAAAAAAAH0AAAAAvgAAAAB9AAAAAAAAAA
arrow-up-from-dot AAAAAAAAADwAAAAA/wAAAMD/AwAA8GkPAAB8KD0AAB8o9ACAByjQAgABKEAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAAAAAAAAAAAAAAH0AAAAAvgAAAAB9AAAAAAAAAA
dot AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAKAAAAAC+AAAAAL4AAAAAKAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
redo-dot AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAdAJD/Bh0A+KovHQAvAPgewAcA0B/QAUD/H/AAAKoKsAAUAAB0AH0AAHQAvgAAAAAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
undo-dot AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHQAAAAAdJD/BgB0+KovALQvAPgA9AcA0AP0/wFAB6CqAAAPAAAUAA4AAH0AHQAAvgAdAAAoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
list-restart AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAUAAAAAjr8BoBru6wegGr5ADwAA/gceAACpAR0AAAAAHQAAKAAP9B+41QegGuD/AQAAABUAAAAAAAAAAAAAAA
square-menu AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXRQVQUddPz/Px10pKoaHXQAAAAddKiqKh10qKoqHXQAAAAddKSqGh10/P8/HXRQVQUddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-down-from-line AAAAAAAAVVVVAID///8CAFVVVQAAAAAAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAB4otAAAfSh9AAD0aR8AAND/BwAAQP8BAAAAfQAAAAAAAAAAAAAAAA
arrow-down-to-line AAAAAAAAAAAAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAFKFAAAC4ouAAAuCguAADgqgsAAID/AgAAAL4AAAAAKAAAAAAAAAAAVVVVAID///8CAFVVVQAAAAAAAA
arrow-left-from-line AAAAAAAAAAAAAAAAAAAAAAAAAAgAkAAAHQD0AAAdAH0AAB1AHwAAHdAHAAAd8KuqKh3wq6oqHdAHAAAdQB8AAB0AfQAAHQD0AAAdAJAAAB0AAAAACAAAAAAAAAAAAAAAAAAAAA
arrow-left-to-line AAAAAAAAAAAAAAAAAAAAIAAAAAB0AGAAAHQAeAAAdAAeAAB0gAsAAHTgAgAAdPiqqgp0+KqqCnTgAgAAdIALAAB0AB4AAHQAeAAAdABgAAAgAAAAAAAAAAAAAAAAAAAAAAAAAA
arrow-right-from-line AAAAAAAAAAAAAAAAAAAAIAAAAAB0AAAGAHQAAB8AdAAAfQB0AAD0AXQAANAHdKiq6g90qKrqD3QAANAHdAAA9AF0AAB9AHQAAB8AdAAABgAgAAAAAAAAAAAAAAAAAAAAAAAAAA
arrow-right-to-line AAAAAAAAAAAAAAAAAAAAAAAAAAgAAAkAHQAALQAdAAC0AB0AAOACHQAAgAsdoKqqLx2gqqovHQAAgAsdAADgAh0AALQAHQAALQAdAAAJAB0AAAAACAAAAAAAAAAAAAAAAAAAAA
arrow-up-from-line AAAAAAAAAAAAAAAAfQAAAED/AQAA0P8HAAD0aR8AAH0ofQAAHii0AAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAAAAAAVVVVAID///8CAFVVVQAAAAAAAA
arrow-up-to-line AAAAAAAAVVVVAID///8CAFVVVQAAAAAAAAAAKAAAAAC+AAAAgP8CAADgqgsAALgoLgAAHii0AAAFKFAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAAAAAAAAAAAA
plug-zap AAAAAAAAAAAAAAAAALQAAAAAfQAAAEAfAAAAwP8HAACA+gcAAAD0AQBAAn0AANoDHQCA/wEAAOC6tAAAtOB+AAB0gB8AAPAALgAA0AMuAADgnwsAALj9AgAALFAAAAAAAAAAAA
unplug AAAAAAAAAAAFOAAAgH8uAADg9gsAALjABwAAuAAPAADgAh0AAIALHgBAAq4LANoD+AKA/wGgAOC6tAAAtOB+AAB0gB8AAPAALgAA0AMuAADgnwsAALj9AgAALFAAAAAAAAAAAA
file-code-corner AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvQAABACwAAAEALQEEAQAvQ0wJAC/SBC0ALfAAuQAu4AB5AC+CCC6oHgNOB/wIAAAAUAA
scroll-text AAAAAABQVVUVAPT///8AbF9V1QItCgDAAm0LVMAC/Ev/xwKQC6nBAgAKAMACAEqqwgIASqrCAgAKAMACAAoAwAIACqnqGwBK//8/AIoHADgAnldVOQD9//8fAFBVVQEAAAAAAA
list-filter AAAAAAAAAAAAAAAAAAAAqKqqqir8////PwAAAAAAAAAAAAAAAAAAAAAAAAAAAKqqqgAAqqqqAAAAAAAAAAAAAAAAAAAAAAAAAAAAAND/BwAAgKoCAAAAAAAAAAAAAAAAAAAAAA
circle-user AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAvgAPdIDrAh040IIHLCzQQQc4LMCCAzgsQP8BOCwAaQA4OAAAACx0kKoGHfD4/y8P0C4AuAdALwD4AQD9qn8AAJD/BgAAAAAAAA
circle-user-round AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/BAvgEPdNDrBx044EELLCywAA44LLAADjgs8AAPOCzQlgc4OND/Byx09JYfHfB8AD0P0B8A9AdAHwD0AQD9qn8AAJD/BgAAAAAAAA
contact-round AAAAAABAtVVeAeD///8LtLVVXh50AAAAHXRAvgEddNDrBx104EELHXSwAA4ddLAADh108AAPHXTQlgcddND/Ax109JYfHXQ8AD0ddB4AdB20X1W1HuD///8LQFVVVQEAAAAAAA
group AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXT0vwAdILzqAQgALNACAAAs0AIAALz6GwAA5K8+AACABzgAAIAHOAAgQKs+CHQA/h8ddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
square-user AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAvgAddIDrAh100IIHHXTQQQcddMCCAx10QP8BHXQAaQAddAAAAB10kKoGHXT4/y8ddCwAOB20bVV5HuD///8LQFVVVQEAAAAAAA
square-user-round AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXRAvgEddNDrBx104EELHXSwAA4ddLAADh108AAPHXTQlgcddND/Bx109JYfHXR8AD0ddB0AdB20XlW1HuD///8LQFVVVQEAAAAAAA
ungroup AAAAAABAVQUAAOD/PwAAtFW1AAB0ALAAAHQAsAAAdACwAACwqnoAAND/LwAAAFQBAAAAAEAVAAAA+P8HAACtqg4AAA4AHQAADgAdAAAOAB0AAF5VHgAA/P8LAABQVQEAAAAAAA
user-round AAAAAAAAABQAAACA/wIAAOCWCwAAdAAdAAA8ADwAACwAOAAALAA4AAB4AC0AAPBBDwAA0P8HAAD06x8AAG4AuQBACwDgAcADAMAD0AIAgAfQAQBAB9AAAAAHQAAAAAEAAAAAAA
user-round-check AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/+gIA0AeACwDwAQABJHgAAAA9PAAAXR8sAAD9BxwAAPQBBAAAAAAAAAAAAA
user-round-cog AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/OlgC0AcA/QfwAYBfL3gAQAcdPABABx0sAIBfLxwAAP0HBAAAWAIAAAAAAA
user-round-minus AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/+gIA0AeACwDwAQABAHgAAAAAPAAA/T8sAACpKhwAAAAABAAAAAAAAAAAAA
user-round-plus AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/+gIA0AeASwHwAQDBAngAAMACPAAA/T8sAADpKxwAAMACBAAAwAIAAAAAAA
user-round-x AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/+gAA0AdAAADwAQAsLHgAALgfPAAA4AcsAADwCxwAAHwuBAAAGBgAAAAAAA
users-round AAAAAAAAQAUAAAD0b2AAAH358QFAC9DCA4AHgEcHgANARwuAA0BHB0ALwIMDAC7k4QIA/L/gAkC/+oIH0AeACw7wAQAtLXgAAHg8PAAAtDgsAACwNBwAAKAQBAAAAAAAAAAAAA
leafy-green AAAAAAAAAPj7BwBQrq8eAP0LBDhAXwEAOIADADg40AMALi30AYALPDwA4AI4LAC4ADgsAC4ALjyAC0ALtOACQAfguABAB9AvAMAD0A8A/QHwvwBvAPjl6wcALED/AQAAAAAAAA
layout-panel-left AAAAAABAVQBVAfD/w/8PtJXDVh50gNcCHXSA1wIddIDXAh10gMeqHnSAh/8PdIAHVAB0gAdQAHSAh/8PdIDHqh50gNcCHXSA1wIddIDXAh20lcNWHvD/w/8PQFUAVQEAAAAAAA
layout-panel-top AAAAAABAVVVVAfD///8PtFVVVR50AAAAHXQAAAAddAAAAB20qqqqHvD///8PAFVVVQAAFQBQAPD/gv8PtKrDqh50gNcCHXSA1wIddIDXAh20lcNWHvD/w/8PQFUAVQEAAAAAAA
pi AAAAAAAAAAAAAAClqqoBQP///wfQ1lVXANDRQQcAkNBBBwAA0EEHAADQQQcAANBBBwAA0EEHAADQQQcAANBBBwAA0EEHAADQQQcAANABHwAA0AG9AABAAFAAAAAAAAAAAAAAAA
variable AAAAAAAAEAAEAAB4AC0AAC0AeAAADwDwAIAHANACwEIAgQPQ0YJHB9CB60IH0AG+QAfQAb5AB9CB60IH0NGCRwfAQgCBA4AHANACAA8A8AAALQB4AAB4AC0AABAABAAAAAAAAA
badge AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4AAAAAv0AAAAHzwAAAA8LAAAADgsAAAAODwAAAA89AAAAB/gAAAAC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-alert AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4AAoAAv0ACgAHzwAKAA8LAAoADgsACgAODwAAAA89AAUAB/gACgAC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-dollar-sign AAAAAAAAQP8BAADp62sAQP8A/wHQBiiQB+ABfEEL4ND/Dwv08L4GHzywKAA8LOC+AjgsgL4LODwAKA489JC+Dx/g8P8HC+BBPUAL0AYokAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-info AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4AAoAAv0ABQAHzwAAAA8LAAoADgsACgAODwAKAA89AAoAB/gACgAC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-minus AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4AAAAAv0AAAAHzwAAAA8LKCqCjgsoKoKODwAAAA89AAAAB/gAAAAC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-percent AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4EAAAQv00IEHHzxA4AI8LAC4ADgsAC4AODyACwE89NBCBx/gQAABC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-plus AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4AAoAAv0ACgAHzwAKAA8LKC+CjgsoL4KODwAKAA89AAoAB/gACgAC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-question-mark AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABvkAL4MDrAwv00EEHHzyAgAc8LADgAjgsALgAODwAFAA89AAAAB/gABQAC+ABKEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-x AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4EAAAQv00IIHHzyA6wI8LAC+ADgsAL4AODyA6wI89NCCBx/gQAABC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
circle-dollar-sign AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAfAEPdND/Dx048L4GLCywKAA4LOC+AjgsgL4LOCwAKA44OJC+Dyx08P8HHfBAPQAP0AIogAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
sparkle AAAAAAAAAH0AAAAAvgAAAADrAAAAAOsAAABA1wEAAEDXAQAA1MMXAOT/Qf8bvBYAlD68FgCUPuT/Qf8bANTDFwAAQNcBAABA1wEAAADrAAAAAOsAAAAAvgAAAAB9AAAAAAAAAA
ferris-wheel AAAAAAAAAGkAAADg/wsAAL19fgBAHyj0AfAHKNAP4AsA4AvwHhS0D7QE/xAedEDXAR10QNcBHbQE/xAe8B59tA/gC77gC/AH69APQEvX4QEAhcNSAADQ6wcAAPD/DwAAQFUBAA
roller-coaster AAAAAAAAAAAAAAAAAAAAQBoApAHg/wH+C7jeR6suLIofoDgsij+gOC2K9wB4LYrXB34titf/fy2K1/Z5LYrXongtiteieC2K16J4LYrDojgYRYJRJAAAAAAAAAAAAAAAAAAAAA
square-play AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddMALAB100L4AHXTQ5QcddNBBDx100EEPHXTQ5QcddNC+AB10wAsAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
monitor-check AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC0AAAB4LQBAB3gtQOACeC3QugB4LUAvAHgtAAkAeC0AAAB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
monitor-dot AAAAAABQVRVAAfT/f/QLbFUVfC0sAAAdOC0AAB04LQAAfC0tAAD0Cy0AAEABLQAAABAtAAAANC0AAAB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
monitor-pause AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC1AwwF4LYDXAngtgNcCeC2A1wJ4LYDXAngtgMMCeC1AggF4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
monitor-play AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC1AGwB4LUC/AHgtgOcHeC2Ahwt4LYD7AngtQH8AeC0ABgB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
monitor-stop AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC2A/wJ4LdCqB3gt0EEHeC3QQQd4LdBBB3gt0P8HeC1AqgF4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
monitor-x AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC1AQQF4LYDXAngtAP8AeC0AfQB4LUD/AXgtwMMDeC0AAAB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
square-pi AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXT8/z8ddOTrGx10gNcCHXSA1wIddIDXAh10gNcCHXSA1wIddIDHAh10gMcLHXRAQw4ddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-sigma AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAFAAddMD/Ax100KsHHXSABwEddAAPAB10AA8AHXSABwEddNCrBx10wP8DHXQAVQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
chart-scatter AAAAAAAQAAAAAHQAAAAAdAAAkAB0AADgAnR4AJABdHwAAAB0FAAAAHQAGAAAdAAuAAB0ABkAAHQAALQAdBQAuAB0fAAQAHR4AAAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
square-pilcrow AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTg/z8ddLi+Lx10LCgeHXQsKB4ddPQuHh10kC4eHXQAKB4ddAAoHh10ACgeHXQAKA0ddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
move-down AAAAAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAABgKAkAAPBpDwAAwP8DAAAA/wAAAAA8AAAAAAAAAA
move-down-left AAAAAAAAAAAAAAAAAAAAAAAAgAEAAADgAgAAALgAAAAALgAAAIALAAAA4AIAAAC4AABAAy4AAICDCwAAgOMCAACAuwAAAIAvAAAAgP8PAABAqgYAAAAAAAAAAAAAAAAAAAAAAA
move-down-right AAAAAAAAAAAAAAAAAAAAQAIAAACACwAAAAAuAAAAALgAAAAA4AIAAACACwAAAAAuAAAAALiAAQAA4MICAACAywIAAADuAgAAAPgCAADw/wIAAJCqAQAAAAAAAAAAAAAAAAAAAA
move-left AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAsAAADABwAAAPABAAAA/Kqqqir8qqqqKvABAAAAwAcAAAAACwAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
move-right AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA4AAAAADQAwAAAEAPqKqqqj+oqqqqPwAAAEAPAAAA0AMAAADgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
move-up AAAAAAAAADwAAAAA/wAAAMD/AwAA8GkPAABgKAkAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
move-up-left AAAAAAAAAAAAAAAAAAAAQKoGAACA/w8AAIAvAAAAgLsAAACA4wIAAICDCwAAQAMuAAAAALgAAAAA4AIAAACACwAAAAAuAAAAALgAAAAA4AIAAACAAQAAAAAAAAAAAAAAAAAAAA
move-up-right AAAAAAAAAAAAAAAAAAAAAACQqgEAAOD/AgAAAPgCAAAA7gIAAIDLAgAA4MICAAC4wAIAAC4AAACACwAAAOACAAAAuAAAAAAuAAAAgAsAAABAAgAAAAAAAAAAAAAAAAAAAAAAAA
disc-3 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AQAAAPdHgAAB04LRQALCwO/wA4LE7XoTgsStexOCwA/7A4OAAUeCx0AAAtHfAAAAQP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
spray-can AAAAAADQAAAAAEAQABkAAHDAvwCQAPi2AJAA+LYAAHDg/wFAELTqA9AAOIAHAAAo+AsAALi/CwAA+EYLAAA4QAsAACjkCwAAuL8LAAD4RgsAADhACwAAuKoHAADg/wIAAAAFAA
club AAAAAAAAgP8CAADgqgsAAHgALQAALAA4AAAdAHQAAB0AdACAHwD0AuAGAJALtAAAAB48AAAAPCwAAAA4LAAAADgsAAAAOHgALAAt8Fb/lQ+A////AgBVKFUAAAAoAAAAAAAAAA
radar AAAAAAAAkP8GAAD8qn8AABQA9AGQQKrhApDg/78AALgALxgYLZQLLCwO/wI4LE7XoTgsTtexOCwO/7A4OC0UeCx0eAAtHfBgKAkP0AIogAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
refresh-cw-off AAAAAAAsAFUABLjA/wsd4IJWfh2ACwD0HsAvANAf4LkA/R+w4AKkBrSACwAAdAAuAAggALgAHQAA4AIekBqACw70fwAuAPQHALgAtB8A9AJ0vVa+C3Tg/wsuEABVADgAAAAAAA
spade AAAAAAAAABQAAAAAvgAAAIDrAgAA4EELAAB8AD0AAB8A9ADABwDQA+ABAEALtAAAAB08AAAAPCwAAAA4LAAAADgsAAAAOHgAKAAt8Fb/lQ+A////AgBVKFUAAAAoAAAAAAAAAA
spell-check AAAAAAAAAAAAAAAAAQAAAIAHAAAA0AsAAADgHgAAALQsAAAAeHQAAAAtsAAAAL76AQBAr+oDAIAHQAcBwAIAggfQAADgAgAAKLgAAAC4LgAAAOALAAAAgAIAAAAAAAAAAAAAAA
spell-check-2 AAAAAAAAAAAAAAAAFAAAAAA8AAAAAH0AAAAA7wAAAEDXAQAAwIIDAADQQQcAAPCqDwAAtKoeAAAsADgAAB0AtAAACgCgAAAAAAAAAAAAAABAr6+vB9D7+voCQFBQUAAAAAAAAA
ampersand AAAAAAAAAAAAAABABQAAAPAvAAAAeHkAAAAssAAAACywAAAAOH0AAAD0HwAAAP0BqQEA7wL9AUCHC3QAgAMuOACAA7guAEAH0A8AAG7lfwAA+L/0AgBQBUABAAAAAAAAAAAAAA
ampersands AAAAAAAAAAAAAAAAAAAAAAAAAACQBgBpAPAfAP8BdCxAxwK0HkDrAfALAL8A9EJCLyT8h8N/OCzfw/I9LP3B0h+4/oLrL+CbA745AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
text-quote AAAAAAAAAAAAAAAAAAAAoKqqGgD0//8/AAAAAAAAAAAAAAAAAAAAAAAAAAAAIKCqqgp0oKqqCnQAAAAAdAAAAAB0AAAAAHQAAAAAdPD//x8goKqqCgAAAAAAAAAAAAAAAAAAAA
squirrel AAAAAACAvwAAAPDqA1AAeEALoAAsBA64ACwsDr8AfC6O5wD0D9viB4CL/0EewNIbADzg8QGgOLB0AFB4dDgAADh0LJCRPnQs4PsbsABALwDgAQAeAMCrqm4AAP7/vwAAQFUVAA
pocket-knife AAAAAAB0AAD9B7QAQK8f4ALQAzzQA/SgOPQBPaA48EEPADzQ0wMAP/D1AMB79D4A8HnQDwC8eNADAL949ADApzg8APChOCwKfKA4LAofoDg8wAegPPT6AeAf0H8A4AcAAAAAAA
file-stack AAAABQAAAOC/AAAA8OoCAACwQAsAALAAHgDgsQAdALCwAB0AtLAAHQC0sAAdoLTwqh+0tJCqCnS0AAAAdLQABAB08KoOAHTg/wsAdAAAAAB0AAQAALSqDgAA8P8LAAAAVQAAAA
square-stack AAUAAAD0/wEAALzqAwAALUADAAAtAAAAAC0AFAAALdD/BwB88KoPAPS0AA0AALQAAAAAtABQAAC0QP8fAPDBqz4A0MMCeAAA0AJ4AADQAngAANACeAAAwKs+AABA/x8AAABUAQ
key-round AAAAAAAAAOC/AAAAveoHAEAfQA8AgAcALQDAAi04ANABPTgA0AEUOADQAgA4APABAC0AfABADwAfkOUHwAf5vwHwQW8FAHiABwAALPQDAAAtvAEAAKwuAAAA+B8AAABAAQAAAA
key-square AAAAAAAAAOALAAAAvS4AAEAfuAAAwAfgAgDgwYELALCACx4AsAAuOADgAjg4APALAC0AfC5ADwAfuNAHwAf5+gHwQa8vAHiABwAALPQDAAAtvAEAAKwuAAAA+B8AAABAAQAAAA
goal AAAAAAAAAHgAAAAA+AcAAGRofgAAfSjkB0AfKPQHwANofgDgEfgLBLB0eAAOdDgoJB10LCg4HXQsFDgdsDgALA7w9EEfD9DR/0cHwEeq0QMAHwD0AAD4qi8AAJD/BgAAAAAAAA
book-up-2 AAAAQABAHzzgA9AH/5AH0MHXQwvg0UFHC+ABKEAL4AG+QAvggf9CC+DRaUcL4AEoQAvgAShAC+ABFEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
chart-bar-big AAAAAAAQAAAAAHQAAAAAdKSqqgB0/P//AnQsAMACdGxV1QJ0+P//AXRQVVUAdAAAAAB09P8LAHS8qg8AdCwAHgB0vKoPAHT0/wsAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-candlestick AAAAAAAQAAAQAHQAADgAdIAAvQB00EH/AnTQQccCdNBBxwJ0+EvHAnRsTscCdCxOxwJ0LE7/AnRsDr0AdPgLOAB00AE4AHTQAQAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-column-big AAAAAAAQAAAAAHQAAAAAdAAAqQB0AED/AnRAQMcCdPhLxwJ0vE/HAnQsTscCdCxOxwJ0LE7HAnQsTscCdCxOxwJ0vE/rAnT0B/4BdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
search-check AAAAAAAAABUAAADk/wIAAL6VHwCACwA9ANACALQA4ABA4ACwAODRAXRguMACdPAuwAJ00AvAArBAAtAB4AEA8ADABwB4AEBvQL8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
search-code AAAAAAAAABUAAADk/wIAAL6VHwCACwA9ANACALQA4IBg4ACw8ODRAXR4wMMCdHyAxwJ09ODBArDQsdAB4AEA8ADABwB4AEBvQL8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
search-slash AAAAAAAAABUAAADk/wIAAL6VHwCACwA9ANACALQA4ACQ4ACwAPTQAXQAPcACdEAPwAJ00APAArDgANAB4AEA8ADABwB4AEBvQL8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
search-x AAAAAAAAABUAAADk/wIAAL6VHwCACwA9ANACALQA4JCQ4ACw4PbQAXSAP8ACdEAvwAJ00LvAArDg4NAB4AEA8ADABwB4AEBvQL8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
presentation AAAAAABUVVVVFfz///8/tFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAdsKqqqg7Q////BwCU/xYAANDDBwAA9AAfAAA8ADwAAAQAEAAAAAAAAA
projector AAAAAAAAQAAAAADQAQAAINABAgD00MEHANCD8AEAQAFQAAAAUAEAAAD4CwAAoG++qgq4D7yqPiwOLAA4La0eZHgt9Ae9eC0AABB4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
circle-dashed AAAAAAAAQP8BAAAJqmAAQA8A8AHQAgCAB+AAAAALAAAAAAAEAAAAECwAAAA4LAAAADgsAAAAOCwAAAA4BAAAABAAAAAAAOAAAAAL0AIAgAdADwDwAQAJqmAAAED/AQAAAAAAAA
circle-dot-dashed AAAAAAAAQP8BAAAJqmAAQA8A8AHQAgCAB+AAAAALAAAAAAAEAAAAECwAKAA4LAC+ADgsAL4AOCwAKAA4BAAAABAAAAAAAOAAAAAL0AIAgAdADwDwAQAJqmAAAED/AQAAAAAAAA
refresh-ccw-dot AAAAAAAQAFUAAHTg/wsAdL1VfgC0HwD0AfQHANAD9H8AQAuQGgAADgAAKAAeIAC+AB10AL4ACLQAKAAA8AAApAbgAQD9H8AHANAfQB8A9B4AvVV+HQDg/wsdAABVAAQAAAAAAA
shapes AAAAAAAAABQAAAAAfQAAAADrAAAAgNcCAADQggcAAPAADwAAtKoeAAD0/x8AAEBVAQAAFQAAAPD/Av0CtKpDqwt0gMcCDnSAxwIddIDHAh60lYObC/D/A/4CQFUAUAAAAAAAAA
square-activity AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQACgAddAAPAB10QB8AHXSALwAddOguKh10qLgrHXQA+AIddAD0AR10APAAHXQAsAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-down-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEAAAR100IEHHXTQ4QIddNC5AB100C8AHXTQXwEddND/Bx10QFUBHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-down-right AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEAAAR100EIHHXSASwcddABuBx10APgHHXRA9QcddND/Bx10QFUBHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-up-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEBVAR100P8HHXTQXwEddNAvAB100LkAHXTQ4QIddNCBBx10QAABHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-up-right AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEBVAR100P8HHXRA9QcddAD4Bx10AG4HHXSASwcddNBCBx10QAABHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
cake-slice AAAAAAAAAAAAAAAA4AcAAJC9LwAA+B+4AAAsDuACAH0PgAeA/wcAC+BCAAAetAAAAB30//8PHbSqqgoddAAAAB20qqoKHfT//w8ddAAAAB20VVVVHvD///8PQFVVVQEAAAAAAA
candy-cane AAAAAAAAANC/AQAA+O8HAAAuHR8AQA8+LACAr784AND6sTgA8LSwOAC4eHQ8AP0t8B8A3g+QBkCHBwAAwMMCAADg6wEAALS+AAAAPD0AAAAsHgAAALwLAAAA9AIAAAAAAAAAAA
dessert AAAAAAAAAL4AAADg6wsAAP3XfwCAW//lAtACaYAH8AAAAA54VAAVLTz9gn88LJ7DtjgsisOiOGyL1+I59IfX0h/wQNcBD9BB/0EHwAdp0AMALwD4AAD4qi8AAJD/BgAAAAAAAA
donut AAAAAAAAkP8GAAD9qgsAQB9ABwDQAgALAPAAAL0AdAAU9AA8QP/RKizA14M/LNBBBzgs0EEHOCzA1wM4OED/ASx0ABQAHfAAAAAP0AIAwAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
lollipop AAAAAAAAABUAAADk/wIAAL6VHwCACwA9ANCCb7QA4PD64QCweMDTAXQsSccCdCxOxwJ0OP3TArB0pOAB4PEB+ADA169/AEBv/r8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
popcorn AAAAAAAA+L4vAADu67sAwEvD4QPQAQBAB9BVVVUH8P///w+w6qqrDrDQQQcO4MCCAwvgwIIDC9DBgkMHwMKCgwPAgoKDA4CDw8ICQIfD0gFAh8PSAQCr6+oAAP7/fwAAUFUFAA
popsicle AAAAAACAvwEAAODqBwAAeAAeAAAsALgAABwA4AIALACACwA8AAAuALQAALgA4AIA4AGACwDAAgAuANACALgA9AEA4AJ9AACAS78AAAD+5wIAAKSBCwAAAAAuAAAAADgAAAAAAA
square-dashed-bottom AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
square-dashed-bottom-code AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10QIIBHXTQwwcddPAADx108EEPHXTQwwcddECCAR10AAAAHXQAAAAddAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
rainbow AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACQ/wYAAPmqbwBALwD4AdAHadAH8NH/Rw90uEEuHTgtFHgsLB6+tDgsTuuxOBxKw6E0AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
list-todo AAAAAAAAAAAAAJBqAAAA9P+Qqgp01eH/H3TQAQAAdNABAAC06gEAAPD/AAAAAAWgqgoAAKCqCgBAAAAAAOABAAAguAAAAPQuAAAA0Avg/x9AApCqCgAAAAAAAAAAAAAAAAAAAA
chart-no-axes-gantt AAAAAAAAAAAAAAAAAAAAAKmqagAA/v+/AAAAAAAAAAAAAAAAAAAAAAAAAAAAkKqqAQCQqqoBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD4/wcAAKSqBgAAAAAAAAAAAAAAAAAAAA
folder-dot AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtAAAAeC0AAAB4LQAoAHgtAL4AeC0AfQB4LQAUAHgtAAAAeCwAAAA4bFVVVTn4////L1CqqqoFAAAAAAAAAAAAAA
folder-kanban AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtEBQEeC1wKA14LbQoHngttCgeeC1wAB54LRAAHngtAAANeCwAAAA4bFVVVTn4////L1CqqqoFAAAAAAAAAAAAAA
folder-open-dot AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qAS0AqeoHLQAAQActUKqqCy30//8vLXhVVTktHQAAOC0O4AM8LQXwBywtAOADHSwAAAAObFVVVQv4////B5CqqmoBAAAAAAAAAAAAAA
folder-root AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtAAAAeC0AaQB4LQD/AHgtQNcBeC1A6wF4LQC+AHgtACgAeCwAKAA4bFV9VTn4////L1CqqqoFAAAAAAAAAAAAAA
folder-sync AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0AqaouLQAAADgtABQAJC0AKGkALQD4/wctAPhGHy0A+A8sLQCkBhQtAAAAACwAJKAqbBW0oH/4/+GWf5BqgP96AAAAFDQAAAAAAA
cassette-tape AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4LfhBL3gt7sO7eC2Ow7J4Lf7rv3gtpKoaeC0AAAB4LZCqBngt/P8/eCxdVXU4bF5VtTn4////L5CqqqoGAAAAAAAAAAAAAA
videotape AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOWxVVVU5/f///3+tqqqqei0AAAB4LaSqKngt/ut/eC2Ow7J4Le7Du3gt+EEveCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
wallet-cards AAAAAABAVVVVAeD///8LtFVVVR50AAAAHfT///8ftKqqqh50AAAAHbQaAKQe9L8A/h904JYLHXSA/wIddABVAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
wallet-minimal AAAAAABAVVVVAOD///8CtFVVVQB0AAAAAHT8//8HdKSqqg90AAAAHXQAAAAddAAAAB10AAAAHXQAADgddAAAFB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
gallery-horizontal AAAAAAAEUFUFEBz9/380LV5VtXgtCgCgeC0KAKB4LQoAoHgtCgCgeC0KAKB4LQoAoHgtCgCgeC0KAKB4LQoAoHgtCgCgeC0KAKB4LQoAoHgtXlW1eBz9/380BFBVBRAAAAAAAA
gallery-horizontal-end AAAAAAAAAFRVBQAA/v8fAEVbVTkAigcAOByKBwB4LYoHAHgtigcAeC2KBwB4LYoHAHgtigcAeC2KBwB4LYoHAHgtigcAeByKBwB4AIoHADgARVtVOQAA/v8fAABUVQEAAAAAAA
gallery-thumbnails AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB3wqqqqD9D///8HAAAAAABAQUFBAdDTw8cHQEFBQQEAAAAAAA
gallery-vertical QFVVVQH0////H5CqqqoGAAAAAACQqqqqBvCqqqoPdAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHfCqqqoPkKqqqgYAAAAAAJCqqqoG9P///x9AVVVVAQ
gallery-vertical-end AFBVBQAA/P8/AACkqhoAAAAAAABAqqqqAUCqqqoBAAAAAABAqqqqAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHbCqqqoO0P///wcAVFUVAA
chart-area AAAAAAAQAAAAAHQAAAAAdAAAAAB0AAAAAHQAAEAAdEAB8AJ04Av8AnS4Lt8CdCz4xwJ0LODBAnQsAMACdCwAwAJ0vKrqAnT0//8BdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
arrows-up-from-line AAAAAAAABAAQAAA9AHwAQP8A/wHQ/8P/B5BsgjkGACwAOAAALAA4AAAsADgAACwAOAAALAA4AAAsADgAACwAOAAALAA4AAAYACQAAAAAAABAVVVVAdD///8HQFVVVQEAAAAAAA
container AAAAAAAAAOQHAAAAvi8AANAb+AIA+QGQH4AfAAA+9AIAQD+8AAD0e/0CAP54rR/gu3gtvf2ieC3g76I4LYDXoj0sgNfiH3yA1/YC9IbXbwCAr+cHAAD4vwAAANAbAAAAAAAAAA
tally-1 AAAAAAAAAAAAAEAAAAAA0AAAAADgAQAAAOABAAAA4AEAAADgAQAAAOABAAAA4AEAAADgAQAAAOABAAAA4AEAAADgAQAAAOABAAAA4AEAAADQAAAAAEAAAAAAAAAAAAAAAAAAAA
tally-2 AAAAAAAAAAAAAEBAAAAA0NABAADg0QEAAODRAQAA4NEBAADg0QEAAODRAQAA4NEBAADg0QEAAODRAQAA4NEBAADg0QEAAODRAQAA4NEBAADQ0AEAAEBAAAAAAAAAAAAAAAAAAA
tally-3 AAAAAAAAAAAAAEBAQAAA0NDBAQDg0dECAODR0QIA4NHRAgDg0dECAODR0QIA4NHRAgDg0dECAODR0QIA4NHRAgDg0dECAODR0QIA4NHRAgDQ0MEBAEBAQAAAAAAAAAAAAAAAAA
tally-4 AAAAAAAAAAAAAEBAQEAB0NDBwQLg0dHCAuDR0cIC4NHRwgLg0dHCAuDR0cIC4NHRwgLg0dHCAuDR0cIC4NHRwgLg0dHCAuDR0cIC4NHRwgLQ0MHBAkBAQEABAAAAAAAAAAAAAA
tally-5 AAAAAAAAAAAAAEBAQEAB0NDBwQLg0dHCJuDR0cIv4NHR4gfg0dH+AuDR0dsC4NH5wgLg0e/CAuDl1sIC4P7RwgLg29HCAvjR0cIC6NHRwgLQ0MHBAkBAQEABAAAAAAAAAAAAAA
table-properties AAAAAABAVVVVAeD///8LtFWVWx50AEAHHXQAQAcdtFWVWx70////H7RVlVsedABABx10AEAHHbRVlVse9P///x+0VZVbHnQAQAcddABABx20VZVbHuD///8LQFVVVQEAAAAAAA
kanban AAAAAAAAAQBAAIADKMACgAMowAKAAyjAAoADKMACgAMowAKAAyjAAoADKMACgAMowAKAAwDAAoADAMACgAMAwAKAAwDAAkACAMACAAAAwAIAAADAAgAAAMACAAAAQAAAAAAAAA
circle-chevron-down AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04EAAELCzwAA84LNDDBzgsQP8BOCwAfQA4OAAUACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-chevron-left AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdADQAR04APQALCwAPQA4LEAPADgsQA8AOCwAPQA4OAD0ACx0ANABHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-chevron-right AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAHAB04AB8ALCwAfAA4LADwATgsAPABOCwAfAA4OAAfACx0QAcAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-chevron-up AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04ABQALCwAfQA4LED/ATgs0MMHOCzwAA84OBAABCx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-gauge AAAAAAAAkP8GAAD9qgsAQB8AgAHQAgDgAvAAALgAdAAALhg4AJQLLCwA/wI4LEDXATgsQNcBOCwA/wA4OAAUACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
antenna AAAAAAAALCg4NAAdLS0sAAsOHh5AR0sLC8D///8H0Prq6wKw4ODRAXS0tLAALDh4dAAYGCgkAAAAAAAAAAAUAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
cable AAAAAAAQBAAFAHQs0H8AtC709QD8fzjQAi20OMACLbQowAK8eijAAvQvKMACgAMowAKAAyjAAoADKPgfgAMorT6AAygeeIADLB54gAcs/T8AXx+4HgD9BzgdAFAAEAQAAAAAAA
computer AFBVFQCA////AtCqqqoH4AEAQAvgoQBAC+ChAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvQVVVVB/T///8fvKqqqj4sAAAAeC0KqKp4LQqoqngtAAAAeLyqqqo+9P///x9AVVVVAQ
hard-drive-download AAAAAAAAACgAAAAAKAAAAAAoAAAAACgAAADQaQcAAMD/AwAAAP8AAAAAPAAAAAAAAAAAVVVVAPT///8fvKqqqj4sAAAAeC1KAgB4LUoCAHgtAAAAeLyqqqo+9P///x9AVVVVAQ
hard-drive-upload AAAAAAAAADwAAAAA/wAAAMD/AwAA0GkHAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAAAAAAVVVVAPT///8fvKqqqj4sAAAAeC1KAgB4LUoCAHgtAAAAeLyqqqo+9P///x9AVVVVAQ
hdmi-port AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEBVVVUA+P///y+sqqqqOi0AAAB4LaCqCngtoKoKePwCAIA/kKuq6gYA/v+/AABQVQUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
ratio AEBVAQAA+P8vAACuqroAAAoAoACgr6r6CrivqvouLAoAoDgtCgCgeC0KAKB4LQoAoHgtCgCgeC0KAKB4LQoAoHgsCgCgOLivqvouoK+q+goACgCgAACuqroAAPj/LwAAQFUBAA
scissors-line-dashed AAAAAAAAAAAAAAAAAAAAAAAAAACgAoABAPgH8AEALAt8AAC8Cx8AAPTfBwAAAPyBCioAfIAKKvQfBQAAvAseAAAsC3wAAPgL8AEAoAKAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAA
shopping-basket AAAAAAAAAAAAAABAAAEAAOBBCwAAsAAOAAB4AC0AAC0AeAAADgCwAKivqvoq/P///z/g0EEHC9DBgkMH0P///wfA6+vrA4CDw8ICgJfX1gIA////AACkqhoAAAAAAAAAAAAAAA
square-bottom-dashed-scissors AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXT0ATgddPwDLh10vIMLHXT06wIddAC+AB10AC4AHXT0CwEddLxDCx10/AMuHXT0ATgddAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
square-scissors AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXT0ATgddPwDLh10vIMLHXT06wIddAC+AB10AC4AHXT0CwEddLxDCx10/AMuHXT0ATgddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
triangle-right AAAAAAAAAAAAAAAAAAAYAAAAQD8AAADQewAAALh4AAAALngAANAHeAAA9AF4AAA+AHgAgAsAeAD0AgB4AH0AAHiAHwAAeOACAAA4vFVVVTn8////L6SqqqoGAAAAAAAAAAAAAA
boom-box AAAAAAAAVVVVAID///8C0FZVlQfgAQBAC+ABAEAL4LVpXgv0////H2xVVVU5LAAAADgtuEEueC3uw7t4LY7Dsngt7sO7eC24QS54LAAAADhsVVVVOfT///8fQFVVVQEAAAAAAA
bring-to-front AAUAAAD0/wEAALzqAwAALEADAAAtAAAAAC0AFAAALdD/BwB88KoPAPSwAB4AALQAHgAAtAAeAAC0AB4fAPCqDz0A0P8HeAAAVQB4AAAAAHgAAMABeAAAwKs+AABA/x8AAABUAQ
pencil-line AAAAAAAAAADgCwAAALwuAAAAHzgAAMAPOAAA8D4tAAB89A8AAB/gAwDAB/QAAPABPQAAfEAPAAAf0AMAwAf0AADgAT0AALRADwAAdNADAAA4+VBVBfwv8P8fvAFQVQUAAAAAAA
pencil-ruler AAAAAAAAvgDgC8DrArwu8MELHzh48O4POCxg+D4tLAB89A+4AB/gA+DCB/QAgPsBvQAAfkDvAgAf0IMLwAf00C/gAT3gOLRALwA4dNC7AC04+eBCD/wvgOsDvAUAvgAAAAAAAA
send-horizontal AAAAAAAAAAAAAFAAAAAA8BsAAAC0/gEAAPDQbwAA0AH5BwDAA4C/AUAHAOQbAK+q6j8Ar6rqP0AHAOQbwAOAvwHQAfkHAPDQbwAAtP4BAADwGwAAAFAAAAAAAAAAAAAAAAAAAA
send-to-back AAUAAAD0/wEAALzqAwAALIAHAAAtgAcAAC2AxwsALYCHLgC86gM4APT/ATgAQBUAAAAAAABQAAAsQP8fACzAqz4AuMICeADg0wJ4AADQAngAANACeAAAwKs+AABA/x8AAABUAQ
fish-symbol AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAQAAALED+LwB44Kv6AvC9AJAL0B8AAD3QHwAAPfC9AJALeOCr+gIsQP4vAAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
paw-print AAAAAAAAQC8AAADAegAAANCxAAAAwH+kAQBAGv0HAAAAXQdAqgGtB+D/H/gCuFV5AAAsAOAAACwA0IEfPADQ4j70AtDiONAP0OIvAC3QgQoAONABAAD0ugAAANAvAAAAAAAAAA
rabbit AAAAAAAAAAX4AgCAP60HAND2XgsA0NFfCwDAR78LAAAf+QsAAH1AD5CGvwAt9P8WoDg8fACgOCwtAAA4LA5QUD64D/D7H+APQG8AAB4AHgAAfFUeAAD0/78AAEBVFQAAAAAAAA
shell AAAAAAAABVABAIB//m8A4PZb+QKw9AGAC3h45AseOB29LiwsDgt0OCxOh7E4LE7XsTgsDv+wODwtKXg8eLgALi2w4OsLD9BCvoEHgBsA5AIAvVV+AADg/wsAAABVAAAAAAAAAA
snail AAAAAAAAAAAAEAAAAOA4AJAa0C4A/v/RL8Ab0Os44EEBvni09C+8eDh8ubR4LB7gsXgsTtOheCye07E4PP3hsTh4ELR0LPQCfT0e4P9fnwuU/+b/Avz//28AVFVVAQAAAAAAAA
turtle AAAAAAAAAAAAAAAAAAAAAAAAAAAApBoAAAD+/wIAwA/QCwDwr/qvBnT4f/gvOHi1tDlsbfW1Ofz///8vra/q+gYtCtCiALwLwLsApAZAagAAAAAAAAAAAAAAAAAAAAAAAAAAAA
blocks AAAAVAEAAID/LwAAwKo6AADQAnigqtECeLjq0wJ4LIDXAngtgMeqOi2Ah/8vLYAHVAFtlVcFAP3//38AraqrugAtgAegAC2AB6AALYAHoAAtgAegALyqq7oA9P//LwBAVVUBAA
bus-front AAAAAAAAVVVVAID///8C0FZVlQfgQapBC/xBqkE/6AEAQCvgAQBAC+CqqqoL4P///wvgAQBAC+ARAEQL4HEATQvgEQBEC9ABAEAHwP///wNAr6r6AQAKAKAAAAAAAAAAAAAAAA
cable-car AAAAAAAAAMEBAABAQwAUAAABpD8AAKT/BgCk/wYApP8uAAD8BigAAAQAKAAAAKq+qgCA/+v/AtDSQYcH4NFBRwfg6qqrC+D///8L4AEAQAvQAQBAB8CrquoDQP///wEAUFUFAA
car-front AAAAAAAAAAAAAAAAAAAAAKSqGgAA/P8/AAAeALQAtAsA4B3gq6rqC+D///8LtFVVVR50AAAAHXQsADgddBQAFB10AAAAHfCqqqoP0Kuq6geAAwDAAkABAEABAAAAAAAAAAAAAA
car-taxi-front AAAUAAAAQP8BAAAAaQAAAKSqGgAA/P8/AAAeALQAtAsA4B3gq6rqC+D///8LtFVVVR50AAAAHXQsADgddBQAFB10AAAAHfCqqqoP0Kuq6geAAwDAAkABAEABAAAAAAAAAAAAAA
grid-2x2 AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAd9Kq+qh/0qr6qH3QAKAAddAAoAB10ACgAHXQAKAAddAAoAB20VX1VHuD///8LQFVVVQEAAAAAAA
parking-meter AAAAAAAAkP8GAAD0qh8AAH0AfQAAD2nwAECH/9IBgMOCwwKA00HHAoBDAMECQAco0AEACyjgAAAOPLAAAB2+dAAALBQ4AAA4ACwAAPT/HwAAkL4GAAAAKAAAAAAoAAAAAAAAAA
ship-wheel AAAAAAAAACgAAAAAfQAAQOL/iwGAv33+AgAvKPgAgLso7gLA4r6LA9CB/0IH+OvD6y/468PrL9CB/0IHwOK+iwOAuyjuAgAvKPgAgL99/gJA4v+LAQAAfQAAAAAoAAAAAAAAAA
square-m AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddPBBDx109MMfHXS06x4ddLS+Hh10tCgeHXS0AB4ddLQAHh10cAANHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
tractor AAAAAAAAAAAAAJCqBgAA9P8vYADgtTm4AOC1ODgA4LV0OADguXQ4AOD/ujkA9JX//x94AG6lPiwELAA4LCwsUCwsBCz8L3gAvl8f9JWvXwvQ/wL8AwBVAFAAAAAAAAAAAAAAAA
traffic-cone AAAAAAAAAL4AAABA6wEAAIDDAgAAwIIDAADQ/wcAANCqBwAA4AALAACwAA4AAPT/HwAAeKotAAAuALgA5D8A/Au89apfPnyQ/wY99AcA0B9AvwD+AQDk6xsAAEC+AQAAAAAAAA
train-front AAAAAAAAkP8GAAD4qi8AAL4AvgBAuwDuAcC3AN4D0LEATgfQ4UFLB+DR60cL4EG+QQvgAQBAC+CxAE4L0OFBSwfAQgCBA4ALAOACAP7/vwAAvKouAAAtAHgAAA4AsAAAAAAAAA
train-front-tunnel AAAAAAAAkP8GAAD9qn8AQB8A9AHQQqqBB/Dg/wsPdPhBLx047YJ7LCyO67I4LA6+sDgsCgCgeC0KQaB4LUrDoXgtDkGweC0tAHh4LfT/H3gt8KoPeC14AC14HCwAODQAAAAAAA
train-track AAAAAAAAAMA6AAAAgC8AAACJLwAAAP66AAAAvOA6ALDugi8A4IuLL0DiC+46gL8u+AAAL7j+Aqy74IsB+OLiCwD4grsOAJwLPgAAAK6/AAAA+GIAAAD0AgAAAKwDAAAAAAAAAA
square-dashed-mouse-pointer AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQAAAAAAEAAAAAR0AAAAHXQAAAAdAABkAB0AAPgbAHQAtP4CdACw0C8QAOBAPwAA0PEbdADAtwC0QYU/AODTDy8AQEEFHgAAAAAAAA
tablet-smartphone AFBVFQAA/v//B0CrqqoOgAMAAB0AAAAAHQAUAAAd0P8HAB2wqgsAHXQADgAddAAOAB10AA4AHXQADgAddAAOAB10AA4AHXQYDgAddBgOAB10AA4AHbCqS6oO0P+H/wcAFAAUAA
database-zap AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFBHQAAAAAdAAAAAm0AQAADvRvVUELdP7/wwN0QFXgK3QAAOA/dAAAAB30AQAAD9CvqoIHAPn/xwIAAAQAAA
archive-x AAAAAABQVVVVBfz///8/bFVVVTktAAAAeG1VVVV5/P///z/gqqqqC+ABAEAL4IGCQgvggetCC+ABvkAL4AG+QAvggetCC+CBgkIL4AEAQAvQVlWVB4D///8CAFVVVQAAAAAAAA
bug-off AAAAAAAssBQOALjg/wsA8ILXAwj0C0AHHbAu8AsO4L6grguA/wL0AgCOC7AAAAouoAD8C7zgP6gL+IIqAA6oCwAAHiguAMA/KLwA4PV97wK00P+HC3QAVQAuEAAAADgAAAAAAA
bug-play AAAAAAAAsBQOAADg/wsAIMDXAwh00EEHHbDg/wsO4LqqrguAHwD0AgAOFLAAAAoooAD8CygAAKgLKAQAAA4ovQAAHijuB8A/KF4f4PUtXh+00C/uB3QAFb0AEAAABAAAAAAAAA
badge-cent AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABKEAL4ED/AQv00P8HHzzwKAs8LLAoADgssCgAODzwKAs89ND/Bx/gQP8BC+ABKEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-euro AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4ED/AQv00OsHHzzwAAI8LPgqADgs+CoAODzwAAI89NDrBx/gQP8BC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-indian-rupee AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+BBVUEL4PD/Dwv0kL4GHzwAeAA8LKD6CjgsoPoKODwAeAA89JAuAB/g8G8AC+BBekAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-japanese-yen AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4NBBBwv0gOsCHzwAvgA8LID/AjgsgL4CODwAKAA89EC+AR/g0P8HC+ABfUAL0AYokAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-pound-sterling AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABuUAL4ADvAwv0QEcHHzyABwI8LOAvADgs4C8AODyABwA89JCrAR/g8P8HC+BBVUAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-russian-ruble AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABFEAL4AD+Bwv0AK4PHzwADg48LICvCzgsgK8CODwADgA89EBvAB/g0P8BC+ABGkAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-swiss-franc AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABVEAL4AD+Bwv0AK4BHzwADgA8LACuATgsAK4BODwADgA89EBvAB/g0L8AC+ABCkAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
shield-ellipsis AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEAQAvgAQBAC+ABAEAL4GEoSQvgYShJC9ABAEAH0AEAQAfAAgCAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
shield-half AAAAAAAAAH0AAACQ/wYAQP66vwHQKyjoB+ABKEAL4AEoQAvgAShAC+ABKEAL4AEoQAvgAShAC9ABKEAH0AEoQAfAAiiAA4AHKNACAB8o9AAAvSh+AADg/wsAAEC+AQAAAAAAAA
shield-minus AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEAQAvgAQBAC+ABAEAL4IGqQgvggapCC9ABAEAH0AEAQAfAAgCAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
shield-plus AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEAQAvgAShAC+ABKEAL4IG+Qgvggb5CC9ABKEAH0AEoQAfAAgCAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
circle-percent AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040IEHLCxA4AI4LAC4ADgsAC4AOCyACwE4ONBCByx0QAABHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
diamond-percent AAAAAAAAAL4AAACA6wIAAOCCCwAAuAAuAAAuALgAgAsA4ALgwoGCC7hA4AIuLAC4ADgsAC4AOLiACwEu4IJCgwuACwDgAgAuALgAALgALgAA4IILAACA6wIAAAC+AAAAAAAAAA
square-percent AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEAAAR100IEHHXRA4AIddAC4AB10AC4AHXSACwEddNBCBx10QAABHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
slash AAAAAAAAAAAAOAAAAAAuAAAAgAsAAADgAgAAALgAAAAALgAAAIALAAAA4AIAAAC4AAAAAC4AAACACwAAAOACAAAAuAAAAAAuAAAAgAsAAADgAgAAALgAAAAALAAAAAAAAAAAAA
speech AAAAAAAAVAAAAID/BwAA8FYfAAB4ADwAACwAdAAGLACwAA8sALAULSwAsHg8OACwsDh0ALDgOHQAsLA4dIB5eCx04C8QHTjgAUALLOABAAIs0AAAAARAAAAAAAAAAAAAAAAAAA
bookmark-check AAAAAAAAVFUVAAD///8AgFdV1QKAAwDAAoADAMACgANAxwKAQ+DCAoDTusACgEMvwAKAAwnAAoADAMACgAMAwAKAAwDAAoADacACgJP/xgKA+4LvAkAvAPgBAAUAUAAAAAAAAA
bookmark-x AAAAAAAAVFUVAAD///8AgFdV1QKAAwDAAoBDQcECgIPXwgKAA//AAoADfcACgEP/wQKAw8PDAoADAMACgAMAwAKAAwDAAoADacACgJP/xgKA+4LvAkAvAPgBAAUAUAAAAAAAAA
drama AAAAAAAAAPj/CwAAr6o+AEAHADgAgIehOADQh6E4AP0HADjAW0chOPRBi38seEAPGR0sDR0ADiwIPUALeIC/0APw0Ob7AdCCQG8AQAsACwAAfoAHAAD06gIAAIC/AAAAAAAAAA
theater AAAAAACAQ8PBAoCDw8ICwILDggPA0oKHA9DxAE8H8H0AfQ/4HwD0L/wCAIA/dAAAAB3wAAAADuBQVQUL0PD/DwdAUFUFAQAAAAAA5L9B/hu86sOrPiyAwwI4HEDDATQAAAAAAA
cone AAAAAAAAAH0AAAAAvgAAAEDXAQAAgMMCAADQQQcAAOAADwAAdAAdAAA8ADwAAB0AdAAADwDwAEAHANABwFNpxQPQ////B+BbVeULtAAAAB7wAQBAD9CvqvoHAPn/bwAAAAAAAA
cuboid AAAAAAAAAOQHAAAAvi8AANAL+AEAvQHQC4AfAAAu9AIAgD+8AAD0evwHQH54bS/gC3gt+L0AeC3QHwA4LYAHAD0sgAeAH7iAB/QC4IZHfgBAr+cHAAD4vwAAANAfAAAAAAAAAA
cylinder AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB30AQBAH9CvqvoHAPn/bwAAAAAAAA
diameter AAAAAABAkf8GAOD/qn8AtC0A9AF0LACAB/AvAAAPtLoAAB044AIALCyACwA4LAAuADgsALgAOCwA4AI4OACACyx0AACuHvAAAPgP0AIAOB1AHwB4HgD9qv8LAJD/RgEAAAAAAA
drafting-compass AAAAAAAAABQAAAAAvgAAAEDrAQAAQNcBAAAA/wAAAEDrAQAAgMMCAADQggcAQPIAgQGAfwDkAgC+VX4AAO7/CwBAC1VAAIADAMAC0AIAgAfwAAAAD3QAAAAdEAAAAAQAAAAAAA
land-plot AAAAAAAAAHgAAAAA+AcAAABofgAAACi+AAAA+BsAAAC4AQAAACgAAAAAKAAAAGQoGQAAfii9AeD7Qe8LvNH/Rz48QP8BPPji64svkL8A/gYAvUF+AADg6wsAAAC+AAAAAAAAAA
layers AAAAAAAAQL4BAADk6xsAQL8A/gH0BwDQH3wAAAA9vAEAQD7gGwDkGwD+Qb8AGND/ByS8AGkAPuQbAOAbQL5BvgEY5OsbJHwAvgA99AcA0B9AvwD+AQDk6xsAAEC+AQAAAAAAAA
layers-2 AAAAAAAAAL4AAADg6wsAAL1BfgCQHwD0BvgCAEAvPAAAADy8AQBAPuALAOALAH4AvQAA9NcfAOBA/wELvAAUAD48AAAAPPgCAEAvkB8A9AYAvUF+AADg6wsAAAC+AAAAAAAAAA
pentagon AAAAAAAAAL4AAADQ6wcAAPhBLwAALgC4ANALAOAH+AEAQC8sAAAAOCwAAAA4PAAAADx4AAAALbQAAAAe8AAAAA/gAQBAC9ACAIAHwAMAwAOAW1XlAgD///8AAFRVFQAAAAAAAA
pyramid AAAAAAAAAH0AAAAA/wAAAID/AgAA0KoHAADwKA8AAHgoLQAALSh4AEALKOABgAco0ALgAShAC7QAKAAePAAoADwsACgAOPgBKIAvkB8o9AYAvWl+AADg/wsAAAC+AAAAAAAAAA
radius AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04ABQALCwA/wA4LEDXATgsQNcBOCwA/wI4OACUCyx0AACuHvAAAPgP0AIAOB1AHwB4HgD9qv8LAJD/RgEAAAAAAA
tangent AAAAAAAAAAC9AAAAAOsBAABAxwIAAED/AQAA0GsAAAD0AQAAAP0WAABA//8GANAHlC8A9AMAKUD9AwAA9J8DAABsSwcAACxLCwAA+AcLAACQAQ4AAAAALQAAAAAoAAAAAAAAAA
torus AAAAAAAAAAAAAABAZQEAAPT/HwBAv1X+AdAHANAH8AEUQA94QP8BLTzQlgc8LNCCBzgsgP8COCwAaQA4OAAAACx0AAAAHeABAEALwAsA4AMAvlW+AADk/xsAAABVAAAAAAAAAA
weight AAAAAAAAAL4AAACA6wIAANCBBwAA0EEHAADQ1wcAQP///wHAq6rqA9ACAIAH0AEAQAfgAAAAC7AAAAAOdAAAAB04AAAALDwAAAA8LAAAADhsVVVVOfT///8fQFVVVQUAAAAAAA
lock-keyhole AAAAAAAAQP8BAADg6wsAALQAHgAAOAAsAAAsADgAACwAOABAvqq+AeD///8LtFVVVR50AAAAHXQAFAAddAB9AB10AL4AHXQAfQAddAAAAB10AAAAHbCqqqoO0P///wcAVFUVAA
lock-keyhole-open AAAAAAAAQP8BAADg6wsAALQAHgAAOAAEAAAsAAAAACwAAABAvqqqAeD///8LtFVVVR50AAAAHXQAFAAddAB9AB10AL4AHXQAfQAddAAAAB10AAAAHbCqqqoO0P///wcAVFUVAA
barcode AAAAAAAAAAAAAAAAAAAAIGAUFAh0sCg4HXS0KDgddLQoOB10tCg4HXS0KDgddLQoOB10tCg4HXS0KDgddLQoOB10tCg4HXS0KDgddLAoOB0gYBQUCAAAAAAAAAAAAAAAAAAAAA
fullscreen AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXRAVQEdIPj/LwgAvKo+AAAsADgAACwAOAAALAA4AAAsADgAALyqPgAg+P8vCHRAVQEddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
scan-barcode AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXRwKCQdILQoOAgAtCg4AAC0KDgAALQoOAAAtCg4AAC0KDgAALQoOAAgtCg4CHRwKCQddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
scan-eye AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXSAvgIdIPTrHwgAfQB9AAAPKPAAgAe+0AKAB77QAgAPKPAAAH0AfQAg9OsfCHSAvgIddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
scan-search AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXQAAAAdIAAUAAgAQP8BAADA1wMAANBBBwAA0EEHAADA1wMAAED/CwAgABQOCHQAAAAddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
scan-text AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXRQVQAdIPz/BwgApKoBAAAAAAAAAKiqKgAAqKoqAAAAAAAAAKRqAAAg/L8ACHRQBQAddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
caravan AAAAAAAAAAAAAAAAAAAAQKqqBgDg//8fALgAAHgAfAEUsAD8S/+xAGyL16IALYrXogD9i9eiAL2C16IALYDXogAtpNeiJCz916J4+I///z+Qn6uqGgD9AQAAABAAAAAAAAAAAA
flame-kindling AAAAAAAAAC0AAABAfwAAAID3AAAAwNIHAACARw8AAAAPLQAALA44AAD8CzgAALwBPAAAdAAdAADglgsAAID/AgAAABQAAEAWAJQBQP+W/wEA5P8bAED+678BgGsA6QIAAAAAAA
tent-tree AAAAAAD0AgB4ALwLAP4BLAuA/wf4C8B5B6ACADgAAAAA/gAAAID/AwAAwHoHAAAAOAAAUFU5AAD8/z8AAP6rugBAuwvgAcC3HsAD4LU8QAu0tHQAHri6+qou/P///z9AVVVVBQ
image-down AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTgAgAddLgLAB10LA4AHXS4CxQddOBCvx10ANDnH3QA9IEfdAB9AB50QB84BHTQBzgAdPTBeQe0vYH/B+D/B/4BQFUBeAAAAAAAAA
map-pinned AAAAAAAAgP8CAADwqg8AAHwAPQAAHWl0AABO/7EAAE7XsQAATuuxAAAevrQAACwAOAAAeAAtAEDwQQ8B4MHXRwu0QP8BHnQAfQAdOAAAACwsAAAAOLyqqqo+9P///x9AVVVVAQ
route AAAAAACALwAAAOC6AAAAdNCqqgB00P//B/D1AEAP0H8AAB0ABQAAHQAAAAAPQKqq6gfQr6qqAfAAAAAAdAAAUAB0AAD9B/ABAF8P0P//Bx0AqqoHHQAAAK4PAAAA+AIAAAAAAA
route-off AAAAAAAsAAD4ArgAAK4L4AKpBx7QC/4HHfAuAF8PdLgA/Qd04AJQAPCACwAA0KsvoAFAqr7gBwAA4AIPAAWACx3QfwAuCPD1ALgAdND//wJ00KqqC+C6AAAugC8AADgAAAAAAA
signpost AAAAAAAAAAAAAAAAKAAAAAAoAABAqr6qAeCrquoLtAAAAB4sAAAAODwAAAA89AAAAB/Q////B0CqvqoBAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAAAAAAAAAAAA
signpost-big AAAAAAAAAL4AAABA6wEAkOrXqwb0/9f/H3yA1wI9uJXXVi7g/9f/C0CV11YBAIDXAgAAgNcCAACA1wIAAIDXAgAAgNcCAACA1wIAAIDXAgAAgNcCAACQ6wYAAPD/DwAAQFUBAA
waypoints AAAAAAAAAL4AAABA6wEAAEDXAQAAQP8BAADQawAAAPQAAABQPQBABfgPANAvbK+q+jlsr6r6OfgHAPAvUAEAfAUAAAAfAAAA6QcAAED/AQAAQNcBAABA6wEAAAC+AAAAAAAAAA
umbrella-off AAAAAAAsACgAALgAfQAA4IL/GwCAC1W+AIAvAOAC4LkAQAu04AIAHjiACwAsLAAuADj8/7/AP6Sq/oIaAACoCwAAACguAAAAKLgAAAAo4AIAACiNCwAAuA8uAADgBzgAAAAAAA
book-a AEBVVQBA////A9CrqqoH0AEAQAvgAShAC+ABfUAL4AG+QAvgQetBC+DB60ML4OH/SwvgsQBOC+BhAEkL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-audio AEBVVQBA////A9CrqqoH0AEAQAvgAShAC+ABKEAL4HEoTQvgtSheC+C1KF4L4HEoTQvgAShAC+ABFEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-check AEBVVQBA////A9CrqqoH0AEAQAvgAQBAC+ABAEIL4AGARwvggfFBC+DBf0AL4EEfQAvgAQRAC+ABAEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-headphones AEBVVQBA////A9CrqqoH0AEAQAvgAapAC+DB/0ML4OFBSwvgsQBOC+CxQU4L4PXDXwvg8cNPC+CRQUYL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-heart AEBVVQBA////A9CrqqoH0AEAQAvggapCC+Dh/0sL4LEUTgvgsQBOC+DhgksL4IHrQgvgAb5AC+ABKEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-image AEBVVQBA////A9CrqqoH0AEAQAvggQpAC+DxL0AL4LEsQAvg8S5AC+DRC2kL4AFA/wvgAdDTC+AB9EAL4AE9QAvgqq+qC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-open-text AAAAAABQVQBVAfT/1/8fbFX/VTksADwAOC0AKAB4LRQoFHgtfii9eC0UKBR4LQAoAHgtfii9eC1pKGl4LQAoAHgtACgAeCwAKAA4+P++/y+Qqv+qBgAAfQAAAAAAAAAAAAAAAA
book-text AEBVVQBA////A9CrqqoH0AEAQAvgAQBAC+Dx/0EL4KGqQQvgAQBAC+ChqkoL4PH/TwvgAQBAC+ABAEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-type AEBVVQBA////A9CrqqoH0AEAQAvgoapKC+Dxvl8L4HEoTQvgEShEC+ABKEAL4AEoQAvgQf9BC+BBqkEL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
book-user AEBVVQBA////A9CrqqoH0AEAQAvgAWlAC+BB/0EL4EHXQQvgQetBC+BB/0EL4MHXQwvg0UFHC+CBAEIL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
library-big AAAAAABAVUEAAPD//wMAtG2uBwB0LB4LAHQsLh4AdCw+LQB0LH48AHQsvnQAdCzusAB0LN7hAHQsztIBdCyOwwJ0LE6HA3QsDk8HdCwOHgu0bQ6tC/D/C/gCQFUBEAAAAAAAAA
square-library AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQYSQcddCxOBx10LA4LHXQsDg4ddCwODh10LA4dHXQsDh0ddCwOLB10LA44HXQcCSgddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
circle-power AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAKAAPdBAoBB04dCgdLCw4KCw4LCwoODgsLAA4OCw4ACw4OLQAHix04OsLHfBAvgEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
square-power AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAKAAddBAoBB10dCgdHXQ4KCwddCwoOB10LAA4HXQ4ACwddLQAHh104OsLHXRAvgEddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
git-commit-vertical AAAAAAAAAAAAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAA8AAAAQP8BAADA1wMAANBBBwAA0EEHAADA1wMAAED/AQAAADwAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAAAAAAAAAAAA
git-compare-arrows AAAAAABAAQABAOAfgAcAeD3gAgAsdPhqACx0+PoBeD3gwgLgH4DHAoADAMECgAMAwAKAAwDAAoBDAMACgNMC9AuAgwt8LUCvLx04AKkvHTgAgAt8LQDQAvQLAEAAQAEAAAAAAA
git-graph AAAAAABAAQBAAeAfKPQLeD0ofC0sdCgdOCx0KB04eD0ofC3gHyj0C4ADKMACgAMo0AGAAyjgAIADKLQA4B8oPQB4PSgZACx0KAAALHQoAAB4PSgAAOAfKAAAQAEAAAAAAAAAAA
git-pull-request-arrow AAAAAABAAQABAOAfgAcAeD3gAgAsdPhqACx0+PoBeD3gwgLgH4DHAoADAMECgAMAwAKAAwDAAoADAMACgAMA9AuAAwB8LYADAB04gAMAHTiAAwB8LYADAPQLAAEAQAEAAAAAAA
git-pull-request-create AAAAAAAABQAAANB/AAAA8PUAAAB00KEaAHTQoX4A8PUAsADQfwCgAAAPAKAAAAoAoAAACgAAAAAKAAAAAAoAoAAACgCgAAAKAPoKAAoA+goACgCgAAAKAKAAAAAAAAAAAAAAAA
git-pull-request-create-arrow AAAAAABAAQABAOAfgAcAeD3gAgAsdPhqACx0+PoBeD3gwgLgH4DHAoADAMECgAMAwAGAAwAAAIADAEAAgAMAwAKAAwDAAoADAOkrgAMA6SuAAwDAAoADAMACAAEAQAAAAAAAAA
ribbon AAAAAAAAkP8CAAD0qh8AAHwAPQAAXqq1AADu/7sAAL7XvgAAXuu1AAAdvnQAADw9PAAAtB8eAADgRwsAAODSCwAAtPAeAAA8eDwAAB59tAAAS//gAAD+178AAPRBHwAAAAAAAA
square-check AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAABB10AAAOHXQAgAcddGDgAR108LkAHXTALwAddAAGAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
audio-lines AAAAAAAAAAEAAABAAwAAAIAHUAAAigegAACKB6AAAIrHoQAEiteiEByK16I0LYrXongsiteieBiK16IkAIrHoQAAikegAACKB6AAAIAHoAAAgAcAAABAAwAAAAABAAAAAAAAAA
audio-waveform AAAAAAAAAOAHAAAAuA8AQBo4HgDAPygeANB1KB4A4LUoHgDgtSgeAOC1KB4k4LQoHj68tCgeCxi0KF4LALQoXgsAtCheCwC0KF0HALQo/AMAtCykAQDwLgAAANALAAAAAAAAAA
disc-album AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXRAvgEddODrCx10tAAeHXQ4ACwddCwoOB10LCg4HXQ4ACwddLQAHh104OsLHXRAvgEddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
drum AAAAAAAsAAAAOLhAaQEu4P7/vwvQb1X5B/QuALgfPLgALjws4IILOD2AwwJ8/QEAQH/tb1X5ey3+/794LWx9OXgtLCg4eCwsKDg4eCwoOC30Lii4H4C/vv4CAOn/awAAAAAAAA
file-music AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgsQFAC+D1C0ALkLQKQAsAtABAC0C6AEAL0L8AQAvQtQBAC9B6pKoHgC/8/wIAAFAVAA
guitar AAAAAAAAAADQBwAAAPAeAAAAeDgAAAA4PQAAAPgfAIC/rgIA4OoLAAC04AsAgH64DgDwGygOAHgAAA4ALAWQCwAsHvQCACx8OAAAOGAsAAD0AC0AANCrDwAAQP4CAAAAAAAAAA
keyboard-music AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSxQAAA4Lf7DoXgtqUFQeC0AAAB4vaqqqn697//7fi2K16J4LYrXongtSsOheCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
piano AAAAAAAA/R8AAICvvgAA4ALgAgC0AIAHADwAAB8ALAAA/QssAACQHi0AAAA4LQAAADj9////f73v6/t+LYrXongtiteieC1Kw6F4LAAAADhsVVVVOfT///8fQFVVVQEAAAAAAA
message-circle-code AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdABBAB04gMMCLCzggQs4LLgALjgsuAAuOCzgQQs4OIDDAix0AEEAHXQAAAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-circle-dashed AAAAAAAAQP8BAAAJqmAAQA8A8AHQAgCAB+AAAAALAAAAAAAEAAAAECwAAAA4LAAAADgsAAAAOCwAAAA4BAAAABAAAAAAAHQAAAALOAAAgAcsAADwAawPqmAA+Eb/AQAAAAAAAA
message-circle-heart AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdOD/Cx04uL4uLCwsADg4LCwAODgseAAtOCzwQQ84ONDXByx0QP8BHXQAfQAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-circle-more AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LGAoCTgsYCgJOCwAAAA4OAAAACx0AAAAHXQAAAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-circle-off AAAAAAAskP8GALjgqn8A4AIA9AHQCwDAB/AuAAAPdLgAAB044AIALCyACwA4LAAuADgsALgAOCwA4AI4OACACyx0AAAuGHQAALgAOAAA4AIsFAD0C6z/qn8u+Jb/BjgAAAAAAA
message-circle-plus AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LKC+CjgsoL4KOCwAKAA4OAAoACx0ACgAHXQAAAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-circle-question-mark AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAvgAPdMDrAx040EEHLCyAgAc4LADgAjgsALgAOCwAFAA4OAAAACx0ABQAHXQAKAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-circle-reply AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAEAB04AA8ALCzABwA4LPCrAjgs8KsPOCzABw44OAAPDSx0AAQEHXQAAAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-circle-warning AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LAAoADgsACgAOCwAAAA4OAAUACx0ACgAHXQAAAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-circle-x AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040IIHLCyA6wI4LAC+ADgsAL4AOCyA6wI4ONCCByx0QAABHXQAAAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-square-code AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AAAB4LYDDAngt4IILeC24AC54LXwAPXgt8EEPeC3AwwN4LQBBAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-diff AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AKAB4LQB9AHgtQP8BeC0AfQB4LQAoAHgtAAAAeC0AVQB4LUD/AXgtAFUAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-dot AAAAAABQVRVAAfT/f/QLbFUVfC0tAAAdOC0AAB04LQAAfC0tAAD0Cy0AAEABLQAAABAtAAAAOC0AAAB4LQAAAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-heart AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC3Q6wd4LfS+H3gteBQteC14AB14LfAAD3gt0MMHeC1A6wF4LQB9AHgtABQAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-more AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AAAB4LQAAAHgtAAAAeC1gFAl4LXAoDXgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-off AAAAAAAsQFVVBbjg//8f/EJVVTmsCwAAOC0uAAB4LbgAAHgt4AIAeC2ACwB4LQAuAHgtALgAeC0A4AJ4LQCAC3gtAAAuNC0AALgQLf7//wKtq6qqC/wBAAAufAAAADgAAAAAAA
message-square-quote AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC1AAAF4LfDDD3gtkEceeC2ABx54LYADDngtgAMOeC3wwgt4LVBAAXgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-reply AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AAAB4LQAOAHgtgAcAeC3gqwF4LfD/C3gt0AcOeC1ADw14LQAFBHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-share AAAAAABQVQVUFfT/L/0/bFUFVH8tAACAfy0AAOB6LQAAeHgtAAAdNC0AAAQQLQAAAAAtAAAANC0AAAB4LQAAAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-text AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC34/wd4LaSqAngtAAAAeC2kqhp4Lfj/P3gtAAAAeC1UFQB4Lfy/AHgtVBUAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-warning AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AKAB4LQAoAHgtACgAeC0AKAB4LQAoAHgtAAAAeC0AAAB4LQAoAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-x AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AAAB4LYBBAngtgNcCeC0AvgB4LQC+AHgtQOsBeC2AggJ4LQAAAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
user-round-search AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/OlAA0AcA/QfwAQBfD3gAQAcdPABABx0sAABfDxwAAP0vBAAAUDgAAAAAAA
user-search AAAAAAAAQAEAAAD0LwAAAHy5AAAAHuABAAAO0AEAAA7QAQAALeAAAAD4fgAAAOAbAAAAAAAAAABUAf4BgP+H6wPgVsFCB7AAwEIHdADAlwd0AED/C3QAAFQeEAAAAAQAAAAAAA
squircle AAAAAAAAQFUBAAD5/28AgG9V+QLQAgCAB+AAAAALsAAAAA50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB2wAAAADuAAAAAL0AIAgAeAb1X5AgD5/28AAEBVAQAAAAAAAA
alarm-smoke AAAAAABQVVVVBfz///8/bFVVVTksAAAAOGxVVVU5+P///y+Qq6rqBkALAOABAK+q+gAAqapqAAAAAAAAABBQUAAAdLCgAAB4dLQAAC08PAAADh4dAAAKDg0AAAAEBAAAAAAAAA
bell-electric AAAAAAAA+R8AAICvvkAA4ALgwgK0AICHAzwAAE8HLEAATgcs0AEOByxAAA4BPAAADwC0AIAHAOAC4IIfgK++4D7A///gONBV1fUv4AHQvwrgAdAGANCq6gEAgP+/AAAAVAUAAA
cctv AAAAAAAAAAAAAAAVAAAAwL8BAADg5RsAALQAvgEAOATgGwAsLAB+ACwEAHQAeAAA+ArwBwC9LkB/AA4dAPRHDw4Y8L9vBy109PoD/T8AoAG9CgAAABwAAAAABAAAAAAAAAAAAA
fire-extinguisher AAAQAAAAAP0XAADgr78AALxOGwAAHu4HAEBL/wsAgMMHLQCA0wE4AIDTATgAgNMBOACA/wE4AIDrATgAgNMBOACA0wE4AIDTqz4AgNOrPgCA0wE4AEDBqi4AAED/HwAAAFAAAA
pointer-off AAAAAAAs9AEAALjgAwAA4IIDAACACwEAAAAvYAAAAL7gfwUA6sL7HwCKC+A5QAouoDj0C7gAeKwP4AI4HS2ACzh8BAAuOPABALgQwAcA4AIAHwDQCwD8qvouAND/LzgAABAAAA
anvil AAAAAAAAAAAAAACQqqoGpP7//z/8b1VVOSwsAAA4PCwAACz0LgAAHtAvAJALALyq/gEA9OsrAADQQQcAANBBBwAA5KobAAD+/78AQAsA4AGAV1XVAkD///8BAFVVVQAAAAAAAA
brick-wall AAAAAABAVVVVAeD///8LtLVVXh50tAAeHXS0AB4dtLVVXh70////H7RVfVUedAAoAB10ACgAHbRVfVUe9P///x+0tVVeHnS0AB4ddLQAHh20tVVeHuD///8LQFVVVQEAAAAAAA
fence AAAAAABAAAAAAeABfUAL+Ef/0S8ti9fieC2e17Z4Lf7Xv3gtrte6eC2K16J4LYrXongtiteieC2K16J4LYrXongtiteieC3u17t4Le7Xu3hti9fiefxL/+E/UAFVQAUAAAAAAA
inspection-panel AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQoADgddBQAJB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10FAAUHXQsADQddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
cooking-pot AAAAAAAAQL4AAADg60IBAODA+wcA4PlvAUD5bwEA0G8BAABAAQAAAAAAAAAAqKqqqir4q6rqL+ABAEAL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
a-arrow-down AAAAAAAAAAAAAAAAAAAAAAAAAAAAGQAAAAAvAKAAQH8AoACAtwCgANDiAKAA4NCBoSTw/8OnPbSqB/8PPAAL/AMcAA7wAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
a-arrow-up AAAAAAAAAAAAAAAAAAAAAAAAAAAAGQAAAAAvAKAAQH8A+AKAtwD+C9DigKct4NDBoTTw/wOgALSqB6AAPAALoAAcAA6gAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
a-large-small AAAAAAAAAAAAAAAAAAAAAAAAAAAAGQAAAAAvAAAAQH8A4AKAtwD0B9DiAHgL4NABLA/w/wNdHrSqB/4vPAALqz4cAE4HNAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
panels-right-bottom AAAAAABAVVVVAeD///8LtFWVWx50AEAHHXQAQAcddABABx10AEAHHXQAQAcddABABx10AEAHHbRVlQcd9P//Bx20VZUHHXQAQAcddABABx20VZVbHuD///8LQFVVVQEAAAAAAA
columns-4 AAAAAABAVVVVAeD///8LtHl9bR50OCgsHXQ4KCwddDgoLB10OCgsHXQ4KCwddDgoLB10OCgsHXQ4KCwddDgoLB10OCgsHXQ4KCwddDgoLB20eX1tHuD///8LQFVVVQEAAAAAAA
rows-3 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHbRVVVUe9P///x+0VVVVHnQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
rows-4 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHbSqqqoe9P///x90AAAAHXQAAAAd9Kqqqh/0qqqqH3QAAAAddAAAAB30////H7SqqqoedAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
bolt AAAAAAAAAL4AAADg6wsAAL1BfgCQHwD0BvACAIAPdED/AR100OsHHXTwAA8ddLAADh10sAAOHXTwAA8ddNDrBx10QP8BHfACAIAPkB8A9AYAvUF+AADg6wsAAAC+AAAAAAAAAA
drill AFQVAAD0//8AALyq6hoALADQvwAtAND2Ki0A0PYqLQDQvwC8quoaAPT//wAAwOZ1AADQ8TkAANDxLwAA4LQGAACwOAAAAPS+BgAAvKoPAAAsAA4AALiqDwAA4P8LAAAAVQAAAA
heater AAAAAAAAAA4LAAAASwcAAABLBwCgGh4OCrgaHR4uLAAeDjgtBQUFeC0KAAB4LUCCoXgtgNeieC2K16J4LYXXongtQMOheCwAAAA4bFVVVTn4////L9CrquoHgAMAwAIAAAAAAA
vault AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXR4AC0ddLwAPh105JYbHXSA/wIddEDXAR10QNcBHXSA/wIddOSWGx10vAA+HXR4AC0ddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
washing-machine AFRVFQDQ////B7CqqqoOdAAAAB30CgAkHfQKACQddED/AR104OsLHXT0Ah4ddLgDLB10bL84HXQs6ToddDjALx109MEfHXTQ/wcddACqAR10AAAAHbCqqqoO0P///wcAVFUVAA
between-horizontal-end AAAAAABAVVUBAPD//w8AtFVVDgB0AAAeAHQAAB4AdAAAHhC0qqoOOPD//wseAFVVgAsAVVWAC/D//wsetKqqDjh0AAAeEHQAAB4AdAAAHgC0VVUOAPD//w8AQFVVAQAAAAAAAA
between-horizontal-start AAAAAAAAQFVVAQDw//8PALBVVR4AtAAAHQC0AAAdBLQAAB0ssKqqHrjg//8P4AJVVQDgAlVVALTg//8PLLCqqh4EtAAAHQC0AAAdALQAAB0AsFVVHgDw//8PAEBVVQEAAAAAAA
between-vertical-end AAAAAABAVQBVAfD/w/8PtJXDVh50gNcCHXSA1wIddIDXAh10gNcCHXSA1wIddIDXAh10gNcCHXSA1wIdtKrDqh7w/4L/DwAVAFQAAAAoAAAAAL4AAACA6wIAANBBBwAAAAAAAA
between-vertical-start AAAAAAAA0EEHAACA6wIAAAC+AAAAACgAAAAVAFAA8P+C/w+0qsOqHnSA1wIddIDXAh10gNcCHXSA1wIddIDXAh10gNcCHXSA1wIddIDXAh20lcNWHvD/w/8PQFUAVQEAAAAAAA
notebook AFBVBQCA////AtCqqq4H4AEAXgv4CwBeC/gLAF4L4AEAXgvkBgBeC/wLAF4L4AEAXgvgAQBeC/wLAF4L5AYAXgvgAQBeC/gLAF4L+AsAXgvgAQBeC9Cqqq4HgP///wIAUFUFAA
notebook-pen AFQVAACA///QH9CqavQ+4AEAfTj4C0AfPfgL0Ecf4AHw0QfkBnT0AfwLeH0A4AH4HwHgAaQBB/wLAEAL5AYAQAvgAQBAC/gLAEAL+AsAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
notebook-tabs AFBVBQCA////AtCqqqsH4AFARwv4C0BHC/gLQP8L4AFAqwvkBkBHC/wLQEcL4AFA7wvgAUDvC/wLQEcL5AZARwvgAUCrC/gLQP8L+AtARwvgAUBHC9CqqqsHgP///wIAUFUFAA
notebook-text AFBVBQCA////AtCqqqoH4AEAQAv4CwBAC/gLVUAL4IH/QgvkRqpBC/wLAEAL4IGqSgvggapKC/wLAEAL5EZqQAvggf9BC/gLFUAL+AsAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
notepad-text AAAAAAAAcCgNAAC5vm4AwP///wPQtX1eB+BhKEkL4AEAQAvgkWpAC+Dx/0EL4EEVQAvgQVVBC+Dx/08L4JGqRgvgAQBAC+ChakAL4KFqQAvQAQBAB9CqqqoHgP///wIAUFUFAA
notepad-text-dashed AAAAAAAAcCgNAAC5KG4AwL8o/gPQtSheB+BhKEkL0AAAAAdAkGoAAQDw/wEAkEAVAAbgQVUBC9Dw/w8HQJCqBgEAAAAAAJCgagAG4KFqAAvgAQBAC9AaaaQHgC+++AIABAQQAA
list-collapse AAAAAAAAAAAAABAAAAAAtECqqgrgQv//H4ALAAAAgAcAAADgAgAAAHQAAAAAAECqqgoAQKqqCrQAAAAA4AIAAACABwAAAIALAAAA4EL//x+0QKqqChAAAAAAAAAAAAAAAAAAAA
blend AAAAAAAAAPR/AAAAvvoCAIALgAsA0AIAHgDwAAA8AP0fADiAv74AOOCy4AI4tPCABzw80AIPHiyAC44LLAC+/gIsAPR/ADwAAA8AtACABwDgAuACAICvvgAAAP0fAAAAAAAAAA
eclipse AAAAAAAAkP8GAAD9r38AQB8L9AHQQgeAB/CAAwAPdIADAB04QAcALCwADwA4LAAtADgsAPhBPiwA0P8/OAAAaSx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
paint-roller AFVVAQD0//8vALyqqroALAAA4AYsAADgL2xVVbU4+P//f3iQqqoWeAAAAAA4AACpqi8AQK+qCgBABwAAAIALAAAA8C8AAAC0LQAAALQoAAAAtCgAAACwLgAAAOAfAAAAAAEAAA
swatch-book AAAAAABAVQAAAOD/BwAAtFVPBgB0AO4vAHQAvrgAdAAu4AJ0AA6AA3QADsACdAAO8AF0AA78B3QADq8PdADOBx10FO4BHXQsfgAdsAAfAB3g1ltVHoD///8LAFRVVQEAAAAAAA
file-sliders AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+BBAkAL4OGrSgvg4atKC+BBAkAL4AFAQAvgoepKC+Dx/08L4AGAQQvgAQBAC9CqqqoHgP///wIAUFUFAA
square-arrow-out-down-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAoAB0AAC4AHRCACwAddOACAB10uAAAHXQuAAAd9AsAAB30V1BVHvT/8f8LUFVQVQEAAAAAAA
square-arrow-out-down-right AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAoAB10ALgAAHQA4AIEdACACx10AAAuHXQAALgddAAA4B+0VQXVH+D/T/8fQFUFVQUAAAAAAA
square-arrow-out-up-left AAAAAABQVVBVAfT/8f8L9FdQVR70CwAAHXQuAAAddLgAAB104AIAHRCACwAdAAAuAB10ACgAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-out-up-right AAAAAABAVQVVBeD/T/8ftFUF1R90AADgH3QAALgddAAALh10AIALHXQA4AIEdAC4AAB0ACgAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
receipt-cent AAAAAADA6+vrA9C+vr4H4BUUVAvgAQBAC+ABKEAL4EH/QQvg0f9DC+DxKEEL4LEoQAvgsShAC+DxKEEL4NH/QwvgQf9BC+ABKEAL4AEAQAvgFRRUC9C+vr4HwOvr6wcAAAAAAA
receipt-euro AAAAAADA6+vrA9C+vr4H4BUUVAvgAQBAC+ABAEAL4AH9RgvgQa9PC+DBAkUL4OFrQAvg4WtAC+DBAkUL4EGvTwvgAf1GC+ABAEAL4AEAQAvgFRRUC9C+vr4HwOvr6wcAAAAAAA
receipt-indian-rupee AAAAAADA6+vrA9C+vr4H4BUUVAvgAQBAC+Dx/08L4KG/SgvgAXhAC+Ch+koL4PH/TwvgAXRAC+BRPkAL4PELQAvg0QtAC+ABDkAL4AEAQAvgFRRUC9C+vr4HwOvr6wcAAAAAAA
receipt-japanese-yen AAAAAADA6+vrA9C+vr4H4BUUVAvgAQBAC+DRQUcL4MHXQwvgAf9AC+CBvkIL4NH/RwvgAShAC+BBfUEL4NH/RwvgQX1BC+ABKEAL4AEAQAvgFRRUC9C+vr4HwOvr6wcAAAAAAA
receipt-pound-sterling AAAAAADA6+vrA9C+vr4H4BUUVAvgAQBAC+ABuUAL4AHvQwvgQUdHC+CBB0IL4IEHQAvg8X9AC+Dha0AL4IEHQAvg4atCC+Dx/0cL4AEAQAvgFRRUC9C+vr4HwOvr6wcAAAAAAA
receipt-russian-ruble AAAAAADA6+vrA9C+vr4H4BUUVAvgAQBAC+BB/0EL4IHrQwvggUdHC+Dh60ML4PH/QQvggQdAC+CRF0AL4PG/QAvgkRdAC+BBA0AL4AEAQAvgFRRUC9C+vr4HwOvr6wcAAAAAAA
receipt-swiss-franc AAAAAADA6+vrA9C+vr4H4BUUVAvgAQBAC+BB/0cL4IGrQgvggQdAC+CBq0EL4IH/QQvggQdAC+CRF0AL4PG/QAvgkRdAC+BBA0AL4AEAQAvgFRRUC9C+vr4HwOvr6wcAAAAAAA
receipt-text AAAAAADA6+vrA9C+vr4H4BUUVAvgAQBAC+BBFUAL4PH/QQvgkWpAC+ABAEAL4KGqSgvgoapKC+ABAEAL4JFqQAvg8b9AC+BBBUAL4AEAQAvgFRRUC9C+vr4HwOvr6wcAAAAAAA
text-search AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKoCqQCgqkL/AgAAwIIHAADAQgcAAMCDBwAAQP8H9P8DqR+gqgIACAAAAAAAAAAAAAAAAAAAAA
ticket-check AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHi8AAABPuQCgIcbgIPhwgKAw7vAAuRCL4AbvAAFAD4tAAAAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
ticket-minus AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHi8AAAAPuQCAIAbgIOqwgKAg6rCAuQCAIAbvAAAAD4tAAAAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
ticket-percent AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LUAAAXi80IEHPuRC4IIbgAO4wAKAAy7AAuSCC4EbvNBCBz4tQAABeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
ticket-plus AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHi8ACgAPuQCKIAbgIO+wgKAg77CAuQCKIAbvAAoAD4tAAAAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
ticket-slash AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHi8AIACPuQC4IIbgAO4wAKAAy7AAuSCC4AbvIACAD4tAAAAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
ticket-x AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHi8gIICPuSC64IbgAO+wAKAA77AAuSC64IbvICCAj4tAAAAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
calendar-fold AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHXQAAFQedAAA/x90AEBbD3QAQIcHdABA5wG0VZV/AOD//x8AQFVVAQAAAAAAAA
calendar-minus-2 AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHXQAVQAddED/AR10AFUAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
calendar-plus-2 AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10ACgAHXQAfQAddED/AR10AH0AHXQAKAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
webhook-off AAAAAAAsQP8BALjQ6wcA4IIACwCACygAAAAueAAAALggAAAA4AIAAADACwAAANAvAAAA8LjQBhB44IIfOCyACy0sHqkvOCxK/78QPMAH4AL09QHAC9B/AOAvAAUAQDgAAAAAAA
hand-coins AAAAAACALwAAAOC6AAAAdOABAAB00EEqAPD10L8A0H/g0QEABbDABgCA+tEvAOD//zkAuEAvOAAelAsu1Af+ggv8AVTgAvQAALgA0JP/HwBA/6oGAAB9AAAAAHQAAAAAAAAAAA
hand-heart AAAAAAAAAEBQAAAA+P8HAABtbg8AAA4AHQAAHgAeAAAtQA8AQL7QLwDg//c5ALiVPzgALpQPLoQL/oIL/AJp4AL0AAC4ANCCqi8AQPuqBgAAfQAAAAB0AAAAABAAAAAAAAAAAA
hand-platter AAAAAAAAACgAAADQ/wYAAPiWLwAALQB4AAAPAPAAQAcA0AGAq6rqAtD///8HAFVVVQBQVRUAAPz//4cf5Kuq/z6AAwB+OIADqB89gB+oQg+UfwDQA/z2qroAVJD/LwAAAFAAAA
ambulance AAAAAAAAAAAAAJCqGgAA+P//AABsVdUBACwA0AIALXDQPwAtudG6AC3+0+IALbTQ0gYtYNCCLy0A0AI4LRTQFnhtv9D/efzn+ts/5Oeq2xtAvwD+AQAUABQAAAAAAAAAAAAAAA
circle-fading-plus AAAAAAAAAPgGAAAApH8AQAcA9AHAAgCABwAAAAAPFAAoAB04ACgALCwAKAA4LKC+CjgYoL4KOAAAKAA4EAAoACx0ACgAHfAAAAAP0AIAgAdAAwBEAQDQqh8AAJD/BgAAAAAAAA
headset AAAAAAAAkP8GAAD4qi8AAC8A+ADABwDQA9ABAEAH8AAAAA+wAAAADrQaAKAe9D8A/B90dAAdHXS0AB4ddLQAHh10dAAdHfB+AL0fkBoApB8AAAAADgAApOoHAAD4/wEAAFABAA
clipboard-minus AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAQAvgAQBAC+ABAEAL4AEAQAvgAVVAC+DR/0cL4EGqQQvgAQBAC+ABAEAL4AEAQAvQAQBAB9CqqqoHgP///wIAUFUFAA
clipboard-plus AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAQAvgAQBAC+ABFEAL4AEoQAvgAX1AC+DR/0cL4EG+QQvgAShAC+ABKEAL4AEAQAvQAQBAB9CqqqoHgP///wIAUFUFAA
handshake AAAAAAAQAEABBLSq+m8d9P9v+R941QdALTj0AQAsOHyQASw4LP0LLCy8Hy44LPQHuDgsAADgOiwAwII/uACACxvgAgmuB4ALLvwCAC68LgAAuP0LAADgHwAAAEABAAAAAAAAAA
captions-off AAAAAAAsAAAAALgAAAAA4AKqqgLwC///D3QuAAAddLgAAB104AIAHXTkCxgddPwvPB10ALgAHXRU4AIddPyCCx10VAAuCHQAALgA8P///wKAqqqqCwAAAAAuAAAAADgAAAAAAA
radical AAAAAAAAAAAAAAAAQKoGAADA/x8AANBVAQAA4AAAAACwAAAAALAAAAAAdAAAoBp0AACgPjgAAAA4LAAAAHQsAAAAsB0AAADgDgAAANAPAAAAwAsAAACABwAAAAABAAAAAAAAAA
square-radical AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQA4D8ddADwGh10AHQAHXQAOAAddKg4AB106C4AHXSALwAddEAfAB10AA8AHXQADgAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
images AABUVQAA0P//HwDwqqo+ALQAAHgAtKQAeAC0+AF49LT4QXl8tFD0fy20AH1+LbRAH3gttNAHeC209AF4LfC+qj4t0P//Hy0AVVUBLQAAAAAtAAANALyqqg8A9P//BwBAVVUAAA
telescope AAAAAAAAAAAAAAAAAOQHAAAAvAsAAJAvDgBA/i4dAPkbOC3kbwB0LLweabk9LGz//y94/tdCBfSv6wEAUAD/AAAAQOsBAACAwwIAANCCBwAA4AALAACwAA4AABAABAAAAAAAAA
pickaxe AAAAAAAA/m8QAICr+v8BgBtA7wcAvsFHDwDg+wEeAAB+QA8AAB7QDwBAL/QdANC7PSwA9OEvOAB99Ho4QB99sDjQRx/gOfTRB8A6fPQBgC8sfQAACrwfAAAA9AcAAAAAAAAAAA
table-cells-merge AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAdtFV9VR70////H7RVVVUedAAAAB10AAAAHbRVVVUe9P///x+0VX1VHnQAKAAddAAoAB20VX1VHuD///8LQFVVVQEAAAAAAA
table-cells-split AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtFVVVR70////H7RVfVUedAAoAB10ACgAHbRVfVUe9P///x+0VVVVHnQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
table-columns-split AAAAAABUVcABFfz/0dI/lJfD4RWAgwOgAICDB6AAlJfH4RX8/9fiP5SXx+EVgIMHoACAgwegAJSXx+EV/P/X4j+Ul8fhFYCDB6AAgIMDoACUl8PhFfz/0dI/VBXAARUAAAAAAA
table-rows-split AAAAAAB00EEHHXTQQQcddNBBBx3w+uuvD5CqqqoGAAAAAABkkEEGGfzwww8/EEAAAQQAVFUVAND///8HsOqqqw500EEHHXTQQQcd9P///x+06qqrHnTQQQcddNBBBx0AAAAAAA
image-up AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTgAgAddLgLAB10LA4AHXS4CxQddOBCvx10ANDnH3QA9IEfdAB9AB50QB94BHTQB/4BdPSB/wO0vcF6B+D/BzgAQFUBOAAAAAAAAA
earth-lock AAAAAAAAkC/4AgD9Gq0HQC8AXgvQLkD/H/B4wKs+dPDTAng4QNECeLwGwKs+/B+A/y8sLAAAACwsAFQFOLgB/i909EdbHvBATwcP0AJOhwdAH077AQD9r38AAJD/BgAAAAAAAA
globe-lock AAAAAAAAkC/4AgD9H60HQF8LXgvQwkP/H/DQwas+dODQAng4sNACeCywwKs+vPqG/y+8+gYAACywAAAAOLAADix04AALHfDQQQcP0MLDgwdAX+v1AQD9/38AAJD/BgAAAAAAAA
bot-message-square AEAFAAAA8C8AAACQLgAAAAAoAABAqr6qAdCrquoH0AEAQAfgAQBAC+CBAEIL+NFBRy/40UFHL+CBAEIL4AEAQAvgAQBAB+ChquoH4L2qqgHgHwAAANAHAAAAQAAAAAAAAAAAAA
proportions AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4bVVVAXj9//8feG1VfT14LQAoOHgtACg4eC0AKDh4LQAoOHgtACg4eCwAKDg4bFV9eTn4////L5CqqqoGAAAAAAAAAAAAAA
rotate-ccw-square AAAAAAAAAEAHAAAA4AIAAGr0qgHAf/j/A9AB4EIH4AGARwvgAQABB+ABAAAB4AEAAADgAQAAB+ABAEAL4AEAQAvgAQBAC+ABAEAL0FVVVQfA////AwCpqmoAAAAAAAAAAAAAAA
rotate-cw-square AAAAAAAA0AEAAACACwAAAKofqQDA/y/9A9CBC0AH4NECQAvgQQBAC9AAAEALAAAAQAsAAABAC9AAAEAL4AEAQAvgAQBAC+ABAEAL0FVVVQfA////AwCpqmoAAAAAAAAAAAAAAA
app-window-mac AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4LUrDAXgtBUEAeC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
dock AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOWxVVVU5/f///3+tqqqqei0AAAB4LQAAAHgtAAAAeC0AAAB4Lamqangt/v+/eCxUVRU4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
cannabis AAAAAAAAADwAAAAAfQAAAAD/AACgBuuRCvSv1/of8PnXbw7QgsNCB4AHQdACQB8A9AHgHwD0C7gBAEAuvBYAlD7kfwD9GwAtKHgAAB6+tAAA7v+7AAC+ab4AAAQoEAAAAAAAAA
briefcase-business AAAUAAAA0P8HAADwqg8AALAADgCg/qq/CriqqqovLAAAADgtAAAAeC0AAAB4LQAoAHgtACgAeP0GAJB/rb+q/not6f8beCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
briefcase-medical AAAUAAAA0P8HAADwqg8AALAADgCg/qq/CrivqvouLAoAoDgtCgCgeC0KFKB4LQoooHgtSv+heC1KvqF4LQoooHgtCgCgeCwKAKA4bF9V9Tn4////L5CqqqoGAAAAAAAAAAAAAA
ham AAAAUAAAAAD9AgAAAJ8LAAAACy4AAEALdACQ/wd0AP7qlz7QH0D/H/S/AH0AfOUHOAAsQB84ACwAPTgALCS0LAB4tOAdAPBQ0A8A0ALQCwBAH9ADAAC9+gEAAOB/AAAAAAAAAA
hospital AAAAAAAAUFUFAAD9/38AAF5VtQAACgCgAAALKKAA9At9oAC8S/+hAC0KfeAGLQoo4C8tCgCgOC0KAKB4LQoUoHgtCv+geC1K16F4LIrXonhsn9f2OfT///8fQFVVVQEAAAAAAA
beer-off AAAAAAAsgC8UALjQ+r8A8EKQ5gH0CwDAArAvkNUB4L/g/wCA5wI5AICDC7gBgAMu+AeAA7gQDoCD8AIdgNPxCx2A07EuBIDTsbgAgINg+AKAAwC4C0Crqi4uAP7/HzgAUFUAAA
worm AAAAAAAAVAAAAJD/BwAA9JYvAAA8AHgAACwA8AAAfL7QAQD069EBAEDR0QEAAODQgQEAsODQAQCwsPAAALDw/gIAsNCbBwDgAUAHAMAHgAsAQG/1PwAA+H8UAABABQAAAAAAAA
mouse-off AAAAAAAsgP8GALjgqh8A4AIAfQCACyjwAEAvKNABgLsAwAKA4wLAAoCDC8ACgAMuwAKAA7jAAoAD4IIBgAOACwCAAwAuAEAHALgAAA8A8AIAfQC9CwD0qh8uAJD/BjgAAAAAAA
pilcrow-left AAAAAAAAAFVVAQCA//8HAODV9gEAsNCiAACw0KIAAODVogAAgP+iAAAA1aIAAADQogAAANCiAAALwKEAwAdAUADwAQAAAPyqqqoq/KqqqirwAQAAAMAHAAAAAAsAAAAAAAAAAA
pilcrow-right AAAAAAAAVFUBAED//wcAwJfXAgDQgdcCANCB1wIAwJfXAgBA/9cCAACU1wIAAIDXAgAAgNcCAABAw+EAAABB0AMAAABAD6iqqqo/qKqqqj8AAABADwAAANADAAAA4AAAAAAAAA
keyboard-off AAAAAAAsAAAAALhAqqoG+IL//y+sC1VVOSwuAAA4Lb7AoXgt5UJQeC2ACwB4LWAuAHgtYLgAeC0A4AJ4LaTqC3gt/P8vOCxQVbkQbFVV5QL4////C1CqqqouAAAAADgAAAAAAA
image-play AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTgAgAddLgLAB10LA4AHXS4CwAddOACAB10AAAAHXQAAC8AdABF+wJ0QE+XH3TQRwc9dPRBBz20vUWXH+D/T/sCQFUFLwAAAAAAAA
bot-off AAAAAAAsAAAAALhAGgAA4IIvAACACy0AAAAuKBUAgL/Q/wLQ6kKqB+CBC0AL4AEuQAvg0blAC/zR4QI/5NGBCxrgQQAuAOABALgA0FVV5QLA////CwCpqmouAAAAADgAAAAAAA
diamond-minus AAAAAAAAAL4AAACA6wIAAOCCCwAAuAAuAAAuALgAgAsA4ALgAgCAC7gAAAAuLKCqCjgsoKoKOLgAAAAu4AIAgAuACwDgAgAuALgAALgALgAA4IILAACA6wIAAAC+AAAAAAAAAA
diamond-plus AAAAAAAAAL4AAACA6wIAAOCCCwAAuAAuAAAuALgAgAso4ALgAiiAC7gAKAAuLKC+CjgsoL4KOLgAKAAu4AIogAuACyjgAgAuALgAALgALgAA4IILAACA6wIAAAC+AAAAAAAAAA
origami AAAAAAAAAFBVAQAA+P8HAAG4lQvQC/jQB+Au+PYB4LmoLwDg4SoPAOCBLx4A4AE+PADQAbh0AMAH4PIAQB+A2wKQfwCuA/T/AfgLtNAH4A/gl1/VD0D///8DAFRVVQAAAAAAAA
grid-2x2-check AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAd9Kq+qh/0qr6qCnQAKAAAdAAoAAB0ACgAJHQAKAA9dAAoXR+0VS39B+D/L/QBQFUFAAAAAAAAAA
grid-2x2-x AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAd9Kq+qh/0qr6qCnQAKAAAdAAoAAB0ACgsLHQAKLgfdAAo4Ae0VS3wC+D/L3wuQFUFGBgAAAAAAA
loader-pinwheel AAAAAAAAkP8GAAD9/38AQB/09AHQAtDSB/C/wYMP9OuHgx+4AN+CLzxQ/tE6LPj/+Tgsb/8vOKxHvwU8+IL3AC70wtLrH/DCQ/4P0IcHgAdAHx/0AQD9/n8AAJD/BgAAAAAAAA
mouse-pointer-ban AAAAAAC8AQAAAPwvAAAAeP0GAAB0kC8AAPCQLwAA4PUGAADAOkAVAIAv4P8CQB+8lQsACr4AHgBA6wI8AECHCzgAgAcuOABAB7g4AAAL4C4AAC6AHwAA+OoHAADQvwEAAAAAAA
section AAAAAAAAQP8BAADg6wsAALAADgAAsAANAADgAQAAAIBvAAAAgP8CAADglgsAALAADgAAsAAOAADglgsAAID/AgAAAPkCAAAAQAsAAHAADgAAsAAOAADg6wsAAED/AQAAAAAAAA
lectern AAAABQAAAMB/AAAAQLoAAAAAoACkqqr6Gryqqqo+LAAAADg4QKoBLDjQ/wcsdNBVBx3w/0H/D4DqQasCANBBBwAA0EEHAADQQQcAANBBBwAA0EEHAADpqmsAAP7/vwAAVFUVAA
pill-bottle AFRVVQDA////A9CqqqoH4AEAQAvgAQBAC9D///8HQK+q+gEACgCgAAAKkLoAAArwvwAACrCgAAAKsKAAAAqwoAAACrCgAAAK8LoAAAqQugAACgCgAACuqroAAPj/LwAAQFUBAA
biceps-flexed AAAAAAAA9B8AAAC+fgAAgAu0AADQgrEAAODAfwAAsNAaAAB00AFVADjQgf8HOODgVh8s4P4BLSzg6wc4LLQAATgsOAAAOCwAAAAsLAAAAB74AQDQB9C/qv4BAOn/GwAAAAAAAA
tv-minimal-play AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC1AGwB4LUC/AHgtgOcHeC2Ahwt4LYD7AngtQH8AeC0ABgB4LAAAADi8qqqqPuT///8bAAAAAAAAVFUVAAD8/z8AAFRVFQAAAAAAAA
calendar-cog AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAAh0AAAAAHQAAFgCdAAA/Qd0AIBfL3QAQAcddABABx20VYFfL+D/C/0HQFUBWAIAAAAAAA
pen-off AAAAAAAsAADgC7gAALwu4AIAHziAC8AHOAAu8AEtALhgQA8A4ALQAwDAC/QAAPAuOAAAfLgAAAAf4AIAwAf0CwDgAT0uALRAD7gAdNAD4AI4+QCAC/wvAAAuvAUAADgAAAAAAA
pencil-off AAAAAAAsAADgC7gAALwu4AIAHziAC8APOAAu8D4tALhg9A8A4ALgAwDAC/QAAPAuOAAAfLgAAAAf4AIAwAf0CwDgAT0uALRAD7gAdNAD4AI4+QCAC/wvAAAuvAUAADgAAAAAAA
house-plug AAAAAAAAAL4AAACA6wIAAPCCDwAAfQB9AEAfAPQB0ANBwAe0QMMBHnSA1wIddND/Bx108KoPHXS0AB4ddLAADh108KoPHXSQ/wYddAAoAB20VXhVHuD/9P8LQBVAVQEAAAAAAA
house-plus AAAAAAAAAL4AAACA6wIAAPCCDwAAfQB9AEAfAPQB0AMAwAewAAAADnQAAAAddICqAh100OsDHXTQAQAAdNABoAB00AGgAHTQAfoKdNAB+gq05RagAOD/P6AAQFUVAAAAAAAAAA
signature AAAAAAAAAPgHAAAArQ8AAAAODgAAAAsOAAAAiwsAAEBHAQAAgAcAAACAAwAAgOoDAADg/y8AALTguUAAdLTg4QLwPsD7D4AbgH8dAAAAAABQVVVVBfT///8fUFVVVQUAAAAAAA
save-off AAAAAAAsQFUBALjQ/x8A9EJVeQD0CwDgAnQuAIAHdLjABw504EIBHXSACwAddAAuAB109L8AHXS86gIddCyACx10LAAuBHQsALgAdCwA+AK0bVX5C+D///8vQFVVVTkAAAAAAA
logs AAAAAAAAAAAAAAAAAAAAoKCQqgr08OH/HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKCgqgqgoKCqCgAAAAAAAAAAAAAAAAAAAAAAAAAA9PDh/x+goJCqCgAAAAAAAAAAAAAAAAAAAA
printer-check AFBVBQAA/f9/AACuqroAAAoAoAAACgCgAAAKAKAAUF9V9QX0////H2xVVVU5LAAAAHgtQFUBeC39/38kLa6qugAsCgBQJLgLAAA9oAsAXR8ACgD9BwCuavQBAP3/AAAAUBUAAA
scan-qr-code AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXT0HygdILwuOAgALCgUAAAsKAAAALwuJAAApBo4AAAAADgAAAAAOAAgFKQ+CHQs+B8ddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
wifi-high AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFUAAADk/xsAAL5VvgCACwDgAkABFEABAID/AgAA4JYLAABQAAUAAAAAAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
wifi-low AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFAAAAID/AgAA4JYLAABQAAUAAAAAAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
wifi-zero AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
list-check AAAAAAAAAAAAAAAAAAAAoKqqCgD0//8PAAAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqCgCgqqoKAAAAAAAAAAAAAAQAAAAAHgAAAIYL9P8P7wKgqga9AAAAABQAAAAAAAAAAAAAAA
folder-code AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao/LQAAADgtAAAAeC2AwwF4LdCCB3gt8AAPeC3gQQt4LcDDA3gtQIIBeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
user-pen AAAAAAAAQAEAAAD0LwAAAHy5AAAAHuABAAAO0AEAAA7QAQAALeAAAAD4fgAAAOAbAAAAAACAGwBUBfA+gP8ffDjgVgUfPLAAwAcfdADQwQd0AOD0AXQA8H8AEADgGwAAAAAAAA
user-round-pen AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L+AG0C/evA+0AcAfDjwAQAfPHgAwAcfPADQwQcsAOD0ARwA8H8ABADgGwAAAAAAAA
calendar-arrow-down AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHXQAAAAAdAAAoAB0AACgAHQAAKYJdAAA/w+0VRX9B+D/P/QBQFUVAAAAAAAAAA
calendar-arrow-up AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHXQAAAAAdAAA9AF0AAD9B3QAAP8PdAAApgm0VQWgAOD/L6AAQFUFAAAAAAAAAA
clock-arrow-down AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAB4ADgsAPgCOCwAkAI4OAAAoBB0AACgAPAAAKYJ0AIA/w9AHwD9BwD9avQBAJC/AAAAAAAAAA
clock-arrow-up AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAB4ADgsAPgBOCwAkAEkOAAA9AF0AAD9B/AAAP8P0AIApglAHwCgAAD9qqAAAJD/AQAAAAAAAA
type-outline AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC39gn94Le7Du3i8i9fiPvSC14IfAIDXAgAAgNcCAACA1wIAAIDXAgAAkMMGAAD4gi8AACwAOAAAfFU9AAD0/x8AAEBVAQAAAAAAAA
monitor-cog AAAAAABQVQVYAvT/D/0HbFWFXy8sAEAHHS0AQAcdLQCAXy8tAAD9By0AAFgCLQAAAAAtAAAANC0AAAB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
philippine-peso AAAAAAAAAAAAAACkWgAAAP7/BwAAXlUfAABfVX0A0P///wdAr6r6AQAKALAAkK+q+gaQr6r+BgAKAD0AAK6qDwAA/v8CAABeAQAAAAoAAAAACgAAAAAFAAAAAAAAAAAAAAAAAA
text-initial AAAAAAAAAAAAAAAUAAAAAD0AqgoAv0D/H0DnAAAAgNMBAADQ6wMAAOD/BwAAtFULqgogAAmqCgAAAAAAAAAAAAAAAAAAAAAAAAAA9P///x+gqqqqCgAAAAAAAAAAAAAAAAAAAA
dam AAAAAAAAVAAAAAD+AwAAAJ4HAACoSwcAAKhLBwAAAAoLAACkCwsAAPwLC5AGUAsu+D9QC/4vJPwLnQYApAsdAAAACh2QBqgLLPg/qAv8LyQAXr0GAAD+LwAAAFQFAAAAAAAAAA
chart-bar-decreasing AAAAAAAQAAAAAHQAAAAAdAAAAAB0qKqqAXSoqqoBdAAAAAB0AAAAAHSkqgIAdPj/BwB0AAAAAHQAAAAAdKQBAAB0/AMAAHRQAAAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-bar-increasing AAAAAAAQAAAAAHQAAAAAdAAAAAB0qAIAAHSoAgAAdAAAAAB0AAAAAHSkqgIAdPj/BwB0AAAAAHQAAAAAdKSqqgF0/P//AnRQVRUAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-bar-stacked AAAAAAAQAAAAAHQAAAAAdKSqqgB0/P//AnQsQMcCdGyV2wJ0+P//AXRQVVUAdAAAAAB09P8LAHS8rw8AdCwOHgB0vK8PAHT0/wsAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-column-stacked AAAAAAAQAAAAAHQAAAAAdAAAqQB0AED/AnRAQMcCdPhL2wJ0vE//AnQsTtsCdCxOxwJ0/E/HAnS8T8cCdCxOxwJ0vE/rAnT0B/4BdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-network AAAAAAAQAAAAAHQAFEABdAD/+Qd0QNdvAXRA1wEAdAD/AAB0AOQWAHQAgH8AdADAtgB04Oa2AHS4/38AdCwOFQB0uAsAAHTgAgAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
chart-no-axes-combined AAAAAAAAAAAAEAAAAAA4AAAAAB4AAACABwAAAOABANABeAAA+AseAAAurgcHQAv4AQvQAmBAC7QgAEgLLLAUXgsEtCheC0C0KF4L0LQoXgvgtSheC9BwKA0HQBAABAEAAAAAAA
chart-spline AAAAAAAQAAAAAHQAAAAAdAAAAAZ0AABAB3QAAIADdAAFwAJ0gC/gAXTQurQAdPDgPwB0dIAKAHQ4AAAAdDgAAAB0LAAAAHQAAAAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
square-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAVQAddOD/Cx10sKoOHXS0AB4ddLQAHh10tAAeHXS0AB4ddLCqDh104P8LHXQAVQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
map-pin-check AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADvsAD0IHrQgfQ0YJHB+DRQUcL0MGCQwfAQv+BA4ADaUABQAsAABAAHgAAPAA8AAkfAPQA/QcA0AL0AQBA/1AAAAB9AAAAAAAAAA
map-pin-check-inside AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADAMAD0AFARwfQQeBCB+DRukAH0EEvQAfAAgmAA4ADAMACQAsA4AEAHgC0AAA8ADwAAPQAHwAA0IIHAABA/wEAAAB9AAAAAAAAAA
map-pin-minus AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADvsAD0IHrQgfQ0YJHB+DRQUcL0MGCQwfAQv+BA4ADacACQAsAQAEAHgAAAAA8AKkqAPQAqSoA0AIAAABA/wAAAAB9AAAAAAAAAA
map-pin-minus-inside AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADAMAD0AEAQAfQQapBB+DR/0cH0AFVQAfAAgCAA4ADAMACQAsA4AEAHgC0AAA8ADwAAPQAHwAA0IIHAABA/wEAAAB9AAAAAAAAAA
map-pin-plus AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADvsAD0IHrQgfQ0YJHB+DRQUcL0MGCAwfAQv8BAIADaUAAQAsAwAIAHgDAAgA8AOkrAPQA6SsA0ALAAgBA/8ACAAB9QAAAAAAAAA
map-pin-plus-inside AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADKMAD0AEoQAfQQb5BB+DR/0cH0AF9QAfAAiiAA4ADFMACQAsA4AEAHgC0AAA8ADwAAPQAHwAA0IIHAABA/wEAAAB9AAAAAAAAAA
map-pin-x AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADvsAD0IHrQgfQ0YJHB+DRQUcL0MGCQwfAQv8BAoADaQAAQAsAGCgAHgC4HgA8AOALAPQA4AsA0AK4HgBALxgoAAB9AAAAAAAAAA
map-pin-x-inside AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcBDQcED0IHXQgfQAf9AB+ABfUAH0EH/QQfAwsODA4ADAMACQAsA4AEAHgC0AAA8ADwAAPQAHwAA0IIHAABA/wEAAAB9AAAAAAAAAA
id-card AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LUAAAHgt+AtkeC1tHr14LQ4sEHgtDiwQeC1tHr14LfwPZHgtbz4AeGwHdAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
circle-fading-arrow-up AAAAAAAAAPgGAAAApH8AQAcA9AHAAgCABwAAAAAPFAA8AB04AP8ALCzA/wM4LPBpDzgYYCgJOAAAKAA4EAAoACx0ACgAHfAAAAAP0AIAgAdAAwBEAQDQqh8AAJD/BgAAAAAAAA
omega AAAAAAAAAAAAAAAAVQAAAOD/CwAAvVV+AAAfAPQAgAcA0ALAAgCAA9ABAEAH0AEAQAfQAQBAB9ABAEAHwAIAgAOABwDQAgAfAPQAQH0AfQH0fwD9H5AaAKQGAAAAAAAAAAAAAA
microchip AEBVAQAA+P8vAACuqroAAA4AoACQCwDgBpBL/+EGAEqqoQAACgCgAAAKAKAAkEuq4QaQS6rhBgAKAKAAAAoAoAAASqqhAJBL/+EGkAsA4AYADgCgAACuqroAAPj/LwAAQFUBAA
amphora AABVAAAA0P8HAACA6wIAAOTXGwAA/dd/AACO17IAAJ7DtgAA/YJ/AAB8AD0AAB0AdAAADgCwAAAKALAAAA4AsAAADgCwAAAtAHgAAHgALQAA9AEfAADp62sAAP7/vwAAVFUVAA
map-pin-house AAAAAAAA+G8AAECv+gMA0AdADwDwAAAtAHjQG3gALPQ+sAAsPLSwACwssKAALHh4AAA49C8AAHSABvQB8AAArgvQAsAHPYAH0AI4AB/QongAfNCieAD0wfo6AMCD/y8AAABUAQ
bandage AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCrivqvouLAoAoDgtCkGgeC1Kw6F4LQoAoHgtCgCgeC1Kw6F4LQpBoHgsCgCgOLivqvouoKqqqgoAAAAAAAAAAAAAAAAAAAAAAAAAAA
table-of-contents AAAAAAAAAAAAAAAAAAAAoKqqCgj0//8PHQAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqCgigqqoKCAAAAAAAAAAAAAAAAAAAAAAAAAAA9P//Dx2gqqoKCAAAAAAAAAAAAAAAAAAAAA
chevrons-left-right-ellipsis AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAcADgAAB8A9ADABwDQA/ABAEAPfGAoCT18YCgJPfABAEAPwAcA0AMAHwD0AAAcADQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
ethernet-port AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4LUrDoXgtSsOheC0AQQB4LQAAAHgtAAAAeC0AAAB4LAAAADi8BgCQPuQfAPQbAGxVOQAA9P8fAABQqgUAAAAAAAAAAAAAAA
binoculars AAAAAAAAFQBUAED/AP8BgOdB2wKA00HHAsD/gv8D0OrDqwfggetCC+CA/wIL4IDXAgu0gNcCHjyA1wI8rKrrqjr9////f22V11Z5LIDHAjhslcNWOfT/Qf8fQBUAVAEAAAAAAA
tickets AAAAAAAAAAABAAAA5B8AAEC+PQAA9At0AEC/VfUA9P///x+8r6qqPi0KAAB4LQAAAHgtAAAAeC0KAAB4LQoAAHgtAAAAeC0AAAB4LAoAAHhsX1VVOfT///8fQFVVVQEAAAAAAA
tickets-plane AAAAAAAAAAABAAAA5B8AAEC+PQAA9At0AEC/VfUA9P///x+8r6qqPi0KAAB4LQAAoHgtAGS5eC0K+C94LQrQB3gtAPoBeC0AfwB4LAoAAHhsX1VVOfT///8fQFVVVQEAAAAAAA
chart-gantt AAAAAAAQAAAAAHQAAAAAdAAAAAB0QKqqAHRAqqoAdAAAAAB0AAAAAHSgqgIAdPD/BwB0AAAAAHQAAAAAdACkagB0APi/AHQAUBUAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
trending-up-down AAAAAAAAAABUBQAAAP0fAAAA1B8AAADgHwAAALgdALQALh0A/YILBECP6wIA0AO+AAD0ACgAADwAAAEABABACwQAAAAuHQAAALgdAAAA4B8AAADUHwAAAP0fAAAAVAUAAAAAAA
volume-off AAAAAAAsAAAAALgABQAA4IIPAACACw6AA0AuAEAL+L8ABB6s5QIdLC2ACyw4LQAuODgtAL4AOC0A7gI4rAWOCyz4Hw4uGEB9DrgAAPAP4AIAwA+ACwAAAQAuAAAAADgAAAAAAA
octagon-minus AABVAAAA9P8fAAC9qn4AQAsA4AHQAgCAB7QAAAAePAAAADwsAAAAOC0AAAB4LaCqCngtoKoKeC0AAAB4LAAAADg8AAAAPLQAAAAe0AIAgAdACwDgAQC9qn4AAPT/HwAAAFUAAA
grid-2x2-plus AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAd9Kq+qh/0qr6qCnQAKAAAdAAoQAF0ACjAAnQAKMACdAAo/T+0VS3pK+D/L8ACQFUFwAIAAAAAAA
headphone-off AAAAAAAsAFUAALjA/wsA4IKWfgCACwD0AcAvANAD4LkAQAvw4AIADrSACwAedAAuAB10AbgAHfQv4EIftHqACx50tAAuCHS0AL4AdLQA7gK0eQDtC+AvAPgvQAUAUDkAAAAAAA
clock-alert AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgAGCwAKAAALAB4AAYsAPhCCywAkE8LOAAARQt0AABAC/AAAAAH0AIAAABAHwAAAQD9qg8HAJD/BgEAAAAAAA
briefcase-conveyor-belt AAAUAAAA0P8HAADwqg8AALAADgBA/qq/AdD/qv8H0LUAXgfgtQBeC+C1AF4L4LUAXgvgtQBeC+C1AF4L0LqqrgeA////AgBQVQUAQFVVVQH0////H5Cv6/oGAErDoQAAAAAAAA
message-square-lock AAAAAABQVVVVBfT///8fbFVVVTktAAAAOC0AAAB4LQAAAHgtAAAAJC0AAKABLQAA/AMtAABdBy0AAF4LLQDA/z8tAMBWOS0A0AJ4Lf7TVnmtq8L/P/wCAKkGfAAAAAAAAAAAAA
file-user AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AFpQAvggf9CC+DBgkML4NFBRwvgwYJDC+CB/0IL4MH/Qwvg4UFLC9D6qq8HgP///wIAUFUFAA
eye-closed AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHAAAADQ8AAAAPLQAAAAe4AIAgAuACwDgAsC/Vf4D0OX/WwdAwJYDAQDQQQcAAIAAAgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
volleyball AAAAAAAAkP8GAAD9rn8AQB8d9AHQDw6AB/APvgYPdA7ufx04Dg70LywOHUA/LB28ATgsLP4bOCy4S744OPgC7i70f4CLH/AG4AIP0AK9gAdA7x/0AQD9q38AAJD/BgAAAAAAAA
calendar-1 AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AC4AHXQALQAddAAoAB10ACgAHXQAKAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
wind-arrow-down AAAAAAAAAAQAAAAADgAAAAAOAAAAYI4BAADw/wEAAMB/4B8AAB+0PgAABBA4AAAAADj8////L6iqqqoGAAAAAACoqqoBAPz//wsAAAAADgAAAGAOAAAA8AcAAABAAAAAAAAAAA
laptop-minimal-check AAAAAAAAAAAAAECqqqoB4P///wu0VVVVHnQAAAAddABABx10QOACHXTQugAddEAvAB10AAkAHXQAAAAdsKqqqg7Q////BwBUVRUAUFVVVQX8////P6SqqqoaAAAAAAAAAAAAAA
cloud-alert AAAAAAAAUAEAAAD+LwAA0Fv5AQDwAdADAHgAQAsAPAAA/wIsAACpDywAAAAtLAAoADg4ACgAOLQAKAA44AIoAC2AbyipDwB5AP0CAAAAAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
equal-approximately AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP4bQACAq77qAgAB5L8AAAAAAAAAAAAAAAD+G0AAgKu+6gIAAeS/AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
toilet AFQFAADQ//8BALCqqgMAdABABwB0AEAHAHQAQAcAdABABwB0AEAHAHQAQAcAdKjqrwp0qKqqH3QAAAAdsAAAAA7gAgCAC4BvAPoCAH5AbwAADwAPAICrqi4AgP//HwAAVFUBAA
calendar-sync AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtAUAAB30LwUAHbQFThoAdADu/wJ0AL6RB3QA/gcPdACpAQR0AAAAAHQACKQKdAAs5B+0VfTlH+D/0L8eQFUAFR0AAAAAAA
image-upscale AAAAAABAQQVUBeDTL/0ftEEF1B90AADgH3QAALgdIAAALR0AAAAEBJCqKgAA9P+/AAh0ALAAHXQAsAAddACwAB10gLsABHTwvgAAdHy4AB20b7VQHvD/f/gLQFUVUAEAAAAAAA
droplet-off AAAAAAAsAAAAALgAPAAA4AI8AACAC70AAAAu5AEAALjAAwAA9EIfAAC8Cz0AAB4utABAC7jgAYAD4IIBgAOACwCAAwAuAEAHALgAAA8A8AIAfQC9CwD0qh8uAJD/BjgAAAAAAA
list-filter-plus AAAAAAAAAADAAgAAAMACqKoa6Sv8/y/9PwAAAMACAAAAwAIAAABAAQAAAAAAAKqqqgAAqqqqAAAAAAAAAAAAAAAAAAAAAAAAAAAAAND/BwAAgKoCAAAAAAAAAAAAAAAAAAAAAA
scan-heart AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXQAAAAdIOD/CwgAuL4uAAAsADgAACwAOAAAeAAtAADwQQ8AANDXBwAgQP8BCHQAfQAddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
waves-ladder AAAAAAAAAAAAAAAAAAAAAJAAkAEA+AH0AQAsADgAAGxVOQAA/P8/AABsVTkAACwAOAAA/P8/AAC8qj4AACwAOAAAvAa4Bhj8L/g//C/4LySQBpAGAAAAAAAAAAAAAAAAAAAAAA
house-wifi AAAAAAAAAL4AAACA6wIAAPCCDwAAfQB9AEAfAPQB0AMUwAe00P8HHnT4li8ddBgAJB10QL4BHXSA6wMddEBAAR10ABQAHXQAKAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
triangle-dashed AAAAAAAAABQAAAAAvgAAAEDrAQAAAEEAAAAQAAQAALQAHgAAOAAsAAAUABQAAAAAAABAAwDAAcACAIAD0AEAQAcAAAAAABgAAAAkLAAAADhsUEEFOfTwww8fQFBBBQEAAAAAAA
battery-plus AAAAAAAAAAAAAAAAAAAAAAAAAACgKqQqALgqpL4ALAABsAAtQAOgEC2AB6A0LehvoHgt6G+geC2AB6A0LUADoBAsAAGwALgqpH4AoCqkGgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
map-plus AAAAAAAAAAAAAAD0B0AKQP9/9B/w1/V/HbTQgQsddNBBBx100EEHHXTQQQcddNBBBx100AECCHTQAQAAdNABoAB00AGgAHTgAvoKdP0L+gr0HwmgAKABAKAAAAAAAAAAAAAAAA
circle-small AAAAAAAAAAAAAAAAAAAAAAAAAAAAQKoBAADg/wsAALgALgAALQB4AAAOALAAAA4AsAAADgCwAAAOALAAAC0AeAAAuAAuAADg/wsAAECqAQAAAAAAAAAAAAAAAAAAAAAAAAAAAA
mars AAAAAAAAAABUBQAAAP0fAAAA1B8AAADgHwAAALgdAPRvLh0AvvoLBIALwAcAwAIACwDQAQAOAOABAA4A0AEADgDQAgAPAIAHgAcAAG/lAgAA+L8AAABQBgAAAAAAAAAAAAAAAA
mars-stroke AAAAAAAAAABQBQAAAPgfAAAA0B8AAIDhHwAAwLsdAFABLwgA/Z9/AIBf+bIA0ALgAQCwAMADAHQAQAcAdABABwB0AEAHALAAwAMA0ALgAQCAW7kAAAD9HwAAAFABAAAAAAAAAA
non-binary AAAAAAAAACgAAABQKAUAAOC+CwAAgP8CAACA/wIAAOC+CwAAUCgFAAAAKAAAAEC+AAAA0P8HAAD0QR8AADgALAAALAA4AAAsADgAADgALAAAtAAeAADg6wsAAED/AQAAAAAAAA
transgender UAAAQAX8BwDgP/0BAJB//WIAgH+cfwDgegQvALgkgLv/LgBA4esLAADwAA8AALAADgAAsAAOAADwAA8AANDrBwAAQP8BAAAAKAAAAAA8AAAAQP8BAAAAfQAAAAAoAAAAAAAAAA
venus AAAAAAAAABQAAACQ/wYAAPSWHwAAfAA9AAAdAHQAAA4AsAAADgCwAAAOALAAAB0AdAAAfAA9AAD0lh8AAJD/BgAAADwAAAAAKAAAAND/BwAAgL4CAAAAKAAAAAAoAAAAAAAAAA
venus-and-mars AAAAUAEAAAD4HwAAAOQfAAAA4B8AAKq4HQDQ/y8IAPRBHwAAOAAsAAAsADgAACwAOAAAOAAsAAC0AB4AAODrCwAAQP8BAAAAKAAAAAA8AAAAQP8BAAAAfQAAAAAoAAAAAAAAAA
shield-user AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+BBvkEL4NHrRwvg4UFLC+CxAE4L4LEATgvg8QBPC9DRlkcH0NH/RwfA9pafA4B/AP0CAC8A+AAAvQB+AADg6wsAAEC+AQAAAAAAAA
square-round-corner AAAAAABAVVAAAOD/8R8AtFVQvgB0AADgAnQAAIAHdAAAAA90AAAADnQAAAAddAAAAB10AAAAAHQAAAAEdAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
shrimp AAAAAAAAQAcAAAAAr/4LAAD5qy4AAAAAOAAAVVU9AP7//x/Q66vqBvDRAsAC+NFh0AH80mHwAKzXAn0ALO+rHwAs/f8GAHheBQAA8A8AAADQbw4AAED+CwAAAFAOAAAAAAAAAA
clock-fading AAAAAAAAAPgGAAAApH8AQAcA9AHAAiiABwAAKAAPFAAoAB04ACgALCwAKAA4LAB4ADgYAPgCOAAAkA84EAAABSx0AAAAHfAAAAAP0AIAgAdAAwBEAQDQqh8AAJD/BgAAAAAAAA
saudi-riyal AAAAAAAAAAEAAABAQwAAAIDHAQAAgNcCAACA1wIAAIDX5gIAgNe/AQCA+wcAANDvAgBA/tfiAdCbx/8BQICHGwAAgAMAAADgA5ABQL4B/gHQG8AbAEAAQAEAAAAAAAAAAAAAAA
banknote-arrow-down AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCviqqqovLAAAADgtABQAeC0A/wB4LUrXoXgtStehOC0A/wAkLQAUQAEsAADAAviqKsACoKoq3TYAAAD9LwAAAPQLAAAA0AIAAAAAAA
banknote-arrow-up AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCviqqqovLAAAADgtABQAeC0A/wB4LUrXoXgtStehOC0A/wAkLQAUQAEsAADgB/iqKvgfoKoq7T8AAADJJgAAAMACAAAAwAIAAAAAAA
banknote-x AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCviqqqovLAAAADgtABQAeC0A/wB4LUrXoXgtStehOC0A/wAkLQAUAAAsAAAkJPiqarg9oKpq4B8AAADQCwAAAPQuAAAAeDgAAAAAAA
spline-pointer AAAAAAAAAABAAQAAAPALAABAeh4AAPg/HQBAb/QPANAHkAIAtAAAAAA8AAAAAB5kAAAAC/gbAEAHtP4CgAOw0C+AB+BAP/Af0PEbdCzAtwC0LYA/AOAPAC8AQAEAHgAAAAAAAA
rotate-ccw-key AAAAAAAQAFUAAHTg/wsAdL1WfgC0HwD0AfQHKNAD9H94QAuQGvgBDgAAeAAdIAAoAB10AH0AHXRA/wEdsEDXAQ7gQf9BC8AHfdADQB8A9AEAvZV+AADg/wsAAABVAAAAAAAAAA
heart-minus AAAAAAAAAAAAAABVAFkAgP/X/wLwVv+RD3gAKAAtLAAAADgsAAAAOCwAAAA4PAAAADh0AAAAAOABAFUFwAdA/x8AHwBVBQB8AAAAAOBBAwAAgOsCAAAAvgAAAAAUAAAAAAAAAA
heart-plus AAAAAAAAAAAAAABVAFkAgP/X/wLwVv+RD3gAKAAtLAAAADgsAAAAOCwAAAA4PAAAoCh0AACgAOABAPUFwAdA/x8AHwD1BQB8AKAAAOBBoQAAgOsCAAAAvgAAAAAUAAAAAAAAAA
brick-wall-fire AAAAAABAVVVVAeD///8LtLVVXh50tAANHXS0AAAdtLUFEB30/w89CLRVRb8AdACA4wF0AIDDB7QVQAse9L8QDiy0tXgOOHS0+As4dLS4ATi0tbQALeD/4asLQFVA/wIAAAAAAA
bubbles AAAAAAAA/gEAAEDrAwAAgIMDoAGAhwP9DwD/Ah8tAGhABzgAAEAHOABpAA890P8L/R/wQS6kBngQeAAALLy0AAAs5LEAACyAsAAAPAB0AAC0AD0AAOCrHwAAQP8CAAAAAAAAAA
map-pin-pen AAAAAAAA+G8AAECv+gMA0AdADwDwAAAtAHjQG3gALPQ+sAAsPLSwACwssFAALHh4AAA49C+AG3SABvA+8AAAfDjQAgAfPIAHwAcfAB/QwQcAfOD0AQD08X8AAIDgGwAAAAAAAA
rectangle-goggles AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCriqqqovLAAAADgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AFAB4LQC+AHgsQOsBOLjqw6suoKoAqgoAAAAAAAAAAAAAAAAAAAAAAAAAAA
squares-exclude AFUVAAD0//8HALyqqg8ALQAAHgAtAAAeAC0AVB4ALdD/Dx8t8KoBPS2wAAB4LbQACXgtYAAeeC0AAB54fECqD3j08P8HeAC0VQB4ALQAAHgAtAAAeADwqqo+AND//x8AAFVVAQ
squares-intersect AEAAAAD08MMHAHyQQQ8AHAAADQAAAAAAAAAAVAAAHND/Cx8t8KoOPRy0AB40ALQAHgAAtAAeABy0AB40fLCqD3j04P8HNAAAVQAAAAAAAAAAcAAANADwQQY9ANDDDx8AAAABAA
squares-subtract AFUVAAD0//8HALyqqg8ALQAAHgAtAAAeAC0AVB4ALdD/Dx8t8KoBPS20AAA0LbQAAAAttAAAAC20AAA0vHoAAHj0PwAANEAFAAAAAAAAAAAAcAAANADwQQY9ANDDDx8AAAABAA
squares-unite AFUVAAD0//8HALyqqg8ALQAAHgAtAAAeAC0AAF4ALQAA/R8tAACkPi0AAAB4LQAAAHgtAAAAeC0AAAB4vBoAAHj0fwAAeEC1AAB4ALQAAHgAtAAAeADwqqo+AND//x8AAFVVAQ
shredder AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAv8////P6iqqqoqAAAAAAAARYJRAACKw6IAAIrXogAAioehAACFB1AAAEADAAAAAAAAAA
decimals-arrow-left AAAAAAAAUAAAAAD4AwAAAG4LAAAADg4AAAAKDgAAAAoOAAAADg4AACCtCwAAdPQCAAAAAAAAAAAAEAAAAAC0AAAAAD0AAABAv6oGAEC/qgYAAD0AAAAAtAAAAAAQAAAAAAAAAA
decimals-arrow-right AAAAAAAAUAAQAAD4A/0CAG4LnwcADk5HBwAKTkcLAApORwsADk5HByCtC+8DdPQCuAEAAAAAAAAAABAAAAAAeAAAAADwAQBAqvoHAECq+gcAAADwAQAAAHgAAAAAEAAAAAAAAA
bow-arrow AAAAAAAAAABQBUBVAPgf8P8v0B+0Vb7gH/ABELgd0AcALghAH4ALAAAt4IIAAAC40AIAEC7AAwD+C4AHgKsDQAfggodBB/SGw0cLoOtCXwcAvgC9BwAuAPQDAAQAQAAAAAAAAA
truck-electric AAAAAABAAAAAAOAAAAAAuIAqAAC80v8AAPgD0AEA4ALQFgC0AND/ABAA0NYCAADQQgscANACHi0A0AI4LQDQAngtKdBqeG3/0P95/NP/xz+k56rbGgC/AP4AABQAFAAAAAAAAA
user-lock AAAAAAAAQAEAAAD0LwAAAHy5AAAAHuABAAAO0AEAAA7QAQAALeAAAAD4fgAAAOAbaQAAAAD/AQBUQMcCgP+C6wfgVvD/H7AAsFUddACwAB10ALBVHnQA4P8PEABAVQEAAAAAAA
columns-3-cog AAAAAABAVVVVAeD///8LtOWWWx500EEHHXTQQQcddNBBBx100EEHHXTQQQcddNABAgh00AEAAHTQAVgCdNAB/Qd00IFfL3TQQQcddNBBBx205YJfL+D/C/0HQFUBWAIAAAAAAA
ruler-dimension-line AAAAAAAAAAAAAAQAAAAQHAAAADS9qqqqfr2qqqp+HAAAADQEAAAAEAAAAAAAoKqqqgq87//7PiyK16I4LUrDoXgtAEEAeC0AAAB4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
wifi-pen AAAAAAAAAAAAAAAAAAAAAFCqBQAA/f9/ANBvAPkH+AEAQC8sAFUAOADk/wsAAL5VBgCACwCAG0ABBPA+AIAffDgA4AYfPABQwAcfAADQwQcAAOD0AQAA8H8AAADgGwAAAAAAAA
door-closed-locked AAAAAAAAVFUVAAD///8AgFdV1QKAAwDAAoADAMACgAMAwAKAAwBAAYADAAAAgIMApAGAgwD9B4ADAF0HgAMArguAA8D/P4AD0FZ5gAPQAniUV8FWOfz/w/8/VFUBVQUAAAAAAA
hamburger AAAAAAAAAFUAAADk/xsAAL5VvgCACwDgAuACAIALsAAAAA50AAAAHXQAAAAd9Kqqqh+4/qr6PizgArg4vOofvT70/7//H7RV5VYedAAAAB3wVVVVD9D///8HAFVVVQAAAAAAAA
brush-cleaning AAAAAAAAAL4AAABA6wEAAIDXAgAAgNcCAACA1wIAAIDXAgAAqcNqAMD/gv8D0BUAVAfgVVVVC9D///8HwKuq6gPQAQBAB+CBAEIL4NBBBwuw4AALDrT6qq8e8P///w8AVVVVAA
clock-plus AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAB4ADgsAPgCOCwAkAskOAAAQQF0AADAAvAAAMAC0AIA/T9AHwDpKwD9asACAJC/wAIAAAAAAA
panda AAAAAACAvwD+AvDq16sPeED/AS0sCVVgOCwOALA4LAAAADh4AAAALXQAAAAdOJAABiws9AAfOCx8AD04LBQAFDgsABQAODgAfQAstAAoAB7QBwDQB0C/qv4BAOT/GwAAAAAAAA
soap-dispenser-droplet AFAVAAAA/v8BAECrawAAgAMLAAAAkC8AAADwugAAALSwAAAAuboAAMD/vxQA0FUFOADgAQC9AOABQO8B4AHAhwfgAeABD+ABsAAd4AGwAB3QVuABDoD/0usHAFVA/gEAAAAAAA
gpu AAAAAAAEAAAAABwAAAAAvaqqqgb9////Ly0AAAA4LRAABHgt/UF/eC2ew7Z4LY7Dsngt/YJ/eC1kABl4LQAAADi9qqqqPv3///8bLSzQAgAtbNUCABz4/wEABFAVAAAAAAAAAA
check-line AAAAAAAAAAAAAAAAAAABAAAAgAcAAADgAgAAALgAAAAALgBAAIALANAC4AIAgAu4AAAALi4AAAD4CwAAAOACAAAAQAAAAAAAAAAA9P///x+gqqqqCgAAAAAAAAAAAAAAAAAAAA
square-dashed-top-solid AAAAAABAVVVVAeD///8LtFVVVR50AAAAHQAAAAAAEAAAAAR0AAAAHXQAAAAdAAAAAAAAAAAAAHQAAAAddAAAAB0QAAAABAAAAAAAdAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
circle-pound-sterling AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAuQAPdADvAx04QEcHLCyABwI4LOAvADgs4C8AOCyABwA4OJCrASx08P8HHfBAVQAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
cloud-check AAAAAAAAUAEAAAD+LwAAwFv5AQDwAdADAHgAQAsAPAAA/wIsAACpDywAAAAtLAAAADg4AAAAOLQAABA44AIAPC2ABwAfCACAwQcAAMD3AQAAQH8AAAAAGQAAAAAAAAAAAAAAAA
grid-3x2 AAAAAABAVVVVAeD///8LtOWWWx500EEHHXTQQQcddNBBBx100EEHHXTQQQcd9Prrrx/0+uuvH3TQQQcddNBBBx100EEHHXTQQQcddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
id-card-lanyard AAAAAAAA0EEHAADkghsAQP/H/wGAVwvVAoADHsACgAP/wAKAA2nAAoADAMACgANpwAKAg//CAoDDgsMCgNNBxwKAw4LDAoCD/8ICgMP/wwKA40HLAkD7qu8BAP7/vwAAUFUFAA
card-sim AFAVAACA//8HANCqqh4A4AEAeADgAQDgAeABAIAH4AEAQAfgQapBC+Dh/0sL4LFVTgvgsVVOC+D1/18L4LW+XgvgsShOC+DhvksL4IGqQgvgAQBAB9CqqqoHgP///wIAUFUFAA
book-alert AEBVVQBA////A9CrqqoH0AEAQAvgAShAC+ABKEAL4AEoQAvgAShAC+ABAEAL4AEAQAvgAShAC+ABFEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
rectangle-circle AAAAAAAAAAAAAJCqqgUA/P//fwBt5dv2Ai300IILLTzQAh4tHdACLC0O0AI4LQ7QAjgtDtACOC0O0AI4LR3QAiwtPNACHi300IILbeXb9gL8//9/AJCqqgUAAAAAAAAAAAAAAA
wifi-cog AAAAAAAAAAAAAAAAAAAAAFCqBQAA/f9/ANBvAPkH+AEAQC8sAFUAOADk/wcAAL5VAgCACwAAAEABAFgCAIAH/QcA4IJfLwBQQAcdAABABx0AAIBfLwAAAP0HAAAAWAIAAAAAAA
barrel AEBVAQAA+P8/AACu67oAQIvD4gGAh8PSAsD///8DwOvr6wPQ0UFHB9DRQUcH4NFBRwvg0UFHC9DRQUcH0NFBRwfA6+vrA8D///8DgIfD0gJAi8PiAQCu67oAAPz/PwAAQFUBAA
drone AAAAAAAAFAAUAID/Qf8C4NbDlwuwAAAADnQoFDgddLj/Lh3w4OsLD9CB10IHAIDXAgAAgNcCANCB10IH8ODrCw90uP8uHXQsFDgdsAAAAA7g1sOXC4D/Qf8CABQAFAAAAAAAAA
spool AAAAAABAVVVVAeD///8LtFVVVR50AAAAHfAHAOQPgB+Q/wIArP8+AAD8GzgAAGwAOAAALAA5AAAs5D8AALy/OgCA/wb0AvAbANAPdAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
georgian-lari AAAAAAAAAEEAAABAwwEAAIDXAgAAgP8CAADg/wsAALzXPgAAnte2AEBLw+EBgAcA0AKAAwDAAoADAEABQAcAAAAACwAAAAAuAAAAAL1VVQCA////AkCqqqoBAAAAAAAAAAAAAA
squircle-dashed AAAAAAAAAFUAAABJ/2EAgA9V8ALQAgCAB+AAAAALAAAAAAAQAAAABHQAAAAddAAAAB10AAAAHXQAAAAdEAAAAAQAAAAAAOAAAAAL0AIAgAeAD1XwAgBJ/2EAAABVAAAAAAAAAA
line-squiggle AAAAAAAAQAEAAAD4HwAAAGgtAAAAADgAAABALgAAAPgLqQBAb0D/B9AH4EYP8AC4AB10AC4AHXSACwUd8OWCvx3Qv+DmDwAFsIAPAACwgB8AAODmCgAAgL8AAAAAFQAAAAAAAA
bottle-wine AAAQAAAAAP8AAABA6wEAAIDXAgAAgMMCAACAwwIAANCCBwAA8AAPAAB0AB0AADgALAAALPQ/AAAsuD4AACwoOAAALCg4AAAsuD4AACykPgAALAA4AAC8qj4AAPj/LwAAQFUBAA
vector-square AAAAAABAAQBAAeBfafULtP3/fx50bFU5HfAfAPQP0AYAkAfQAQBAB9ABAEAH4AEAQAvgAQBAC9ABAEAH0AEAQAfQBgCQB/AfAPQPdGxVOR20/f9/HuBfafULQAEAQAEAAAAAAA
tool-case AAAAAAAA9AJvAACsm/sLAB3+Sz5AHlgOOOAPAA4stABACx20AMADDuCr6qsL0P///wfgAQBAC+ABVUAL4EH/QQvgAVVAC+ABAEAL4AEAQAvQVlWVB4D///8CAFVVVQAAAAAAAA
badge-turkish-lira AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABDkAL4ACeBwv0AP4CHzyALwA8LNAPCTgsAA4OODwADg889ACOBx/gAP4CC+ABbUAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
receipt-turkish-lira AAAAAADA6+vrA9C+vr4H4BUUVAvgAQBAC+BBA0AL4IHnQQvggb9AC+DhG0AL4PEHQgvggUdHC+CBh0ML4IHXQgvggb9AC+BBH0AL4AEAQAvgFRRUC9C+vr4HwOvr6wcAAAAAAA
turkish-lira AAAAAAAAAAAAAAAAAQAAAECTAQAAgPsBAACQbwAAAPgHAAAArkcAAACA+wEAAIBvoAAA9AewAACuB7AAAIUHdAAAgAc8AACABx8AAIDnBwAAQL8BAAAABQAAAAAAAAAAAAAAAA
wifi-sync AAAAAAAAAAAAAAAAAAAAAFCqBQAA/f9/ANBvAPkH+AEAQC8sABQAOABkLGkAAH68/weAC/xGH0AB/A8tAACkBhQAoAAAAABQIJAqAAC04D8AAOCWPwAAgP86AAAAVDQAAAAAAA
spotlight AAAAAAAAcAAAAAC0AAAAALQAAABAugAAAND/AgAA8PQvAAB0cPkBADwQ0AcALACARyosAMDCL7gB4AEA4BuwFAAAvnj4AQDgL9ALAEAaAQoAAAALAAAAAA4AAAAADQAAAAAAAA
hat-glasses AAAAAAAAAAABAACQ6h8AAPy/PQAAbQF4AAAOALQAAAsA8ABACwDgAairquoq/P///z8AAAAAAAAUABQAQL9V/gHA1//XA9CB10IH0IHDQgfA14LXA0C/AP4BABQAFAAAAAAAAA
square-pause AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddABBAB10QMMBHXSA1wIddIDXAh10gNcCHXSA1wIddEDDAR10AEEAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-stop AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddABVAB10wP8DHXTQlgcddNBBBx100EEHHXTQlgcddMD/Ax10AFUAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
map-minus AAAAAAAAAAAAAAD0B0AKQP9/9B/w1/V/HbTQgQsddNBBBx100EEHHXTQQQcddNBBBx100EEHHXTQQQcddNABAQR00AEAAHTgAqoKdP0Lqgr0HwkAAKABAAAAAAAAAAAAAAAAAA
user-star AAAAAAAAQAEAAAD0LwAAAHy5AAAAHuABAAAO0AEAAA7QAQAALeAAAAD4fgAAAOAbaAAAAAD+AAAUkNsGgH/4hz/gFngAOLAA9AAudADQAQt0ANAlC3QA4P8PEACAlgYAAAAAAA
clipboard-clock AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAQAvgAQAABuABAAAA4AEAqgHgAdD/C+AB8AEe4AF4JDzgATg4OOABOLg44AE4UDjQAbQALdCq4asLgP9C/wIAVAAAAA
handbag AAAAAAAAQP8BAADQ6wcAAPAADwAAsAAOAAC0VR4AgP///wLQuqquB+C0AB4L4HAADQuwAAAADnQAAAAddAAAAB04AAAALCwAAAA4LAAAADhsVVVVOfT///8fUFVVVQUAAAAAAA
closed-caption AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LUAABXgt+IM/eC1t4RZ4LQ6wAHgtDrAAeC1t4RZ4LfiDP3gtQAAFeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
hand-fist AAAAAAAAVC8BAAD/+h8AgOfxvQKA07H4D4DnvzgdgL/6OR2AH9A+HdAH+r8f4NF/4B+08AEAHXTwBwAddJAeAB2wACwADuAAKAAL0AIAgAeACwDgAgC+qr4AAOT/GwAAAAAAAA
turntable AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4LeAvoHgtvLqgeC0e4KF4LU7SoXgtTtKxeC0e4LF4Lby6dHgt4C84eCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
circle-star AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAfQAPdAC+AB04pOsaLCz8gj84LDwAPDgs9AAfOCzgAAs4OOBpCyx04P8LHfCAggIP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
square-star AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAfQAddAC+AB10oOsKHXT8gj8ddDwAPB109AAfHXTgAAsddOBpCx104P8LHXSAggIddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
kayak AAAAAABAAQAABeAPAJAftC0A/h90LNAbC/AvuEEHgLofgAMA4AfQAgDwC+AAAHgudAAAHbgtAAAL4A8AgAfQCwDAAvSuAtBBLvgP4OQHOB3wvwB4HvQGAPALEAAAQAEAAAAAAA
brick-wall-shield AAAAAABAVVVVAeD///8LtLVVXh50tAAeHXS0AB4dtLVVHh30//8PHbRVfQEEdAAUoAB0AED+G7RVwVs+9P/TAni0tdECeHS0wAI4dLTAAji0tYEHLeD/C68PQFUB+AIAAAAAAA
rose AAAAAAAAAIC/AAAA9OoCAAB+gAcAQD/pBwDAOv8PANC5xy8A0PHrOQDQgb84AMACADgA9AtALgB9buULAB/0vwGAr0AFAND/BwAA8EcPAAB4Dy0AADy9PgAAHOQvAAAAAAAAAA
panel-left-right-dashed AAAAAABAVVVVAeD///8LtOWWWx500EEHHXQAAAAddEAAAR100EEHHXTQQQcddAAAAB10AAAAHXTQQQcddNBBBx10QAABHXQAAAAddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
panel-top-bottom-dashed AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtEFBQR7008PHH7RBQUEedAAAAB10AAAAHbRBQUEe9NPDxx+0QUFBHnQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
list-chevrons-down-up AAAAAAAAAAAAAAAAAAAAoKoGAgj0/08PHwAAAP0HAAAA9AEAAABQAAAAAAAAoKoKAACgqgoAAAAAAAAAAAAAUAAAAAD0AQAAAP0H9P9PDx+gqgYCCAAAAAAAAAAAAAAAAAAAAA
house-heart AAAAAAAAAL4AAACA6wIAAPCCDwAAfQB9AEAfAPQB0AMAwAe0QFUBHnTg/wcddLBpDh10sAAOHXTgQQsddMDXAx10AP8BHXQAfQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
list-chevrons-up-down AAAAAAAAAAAAAAAAAAAAoKoGUAD0/w/4AgAAAK0HAABACx4AAAABBAAAAAAAoKoKAACgqgoAAAAAAAAAAAAAAQQAAEALHgAAAK0H9P8P+AKgqgZQAAAAAAAAAAAAAAAAAAAAAA
ev-charger AAAAAABAVRUAAOD/vwAAtFXlUQB0ANDiAfT//4IHtKrqAh90ANACPHSA0AI4dODRAnh0tNAveHT807t4dOTSsnh08NCieHRw0OI4dADQ0i+0VdVCBvz//wcAVFVVAQAAAAAAAA
motorbike AAAAAAAAAAAAAAAAAAAAAAAAJAAAAAC4AAAAAOABEABVwAL0hv/WApD/lv8BAOTRewAAAPC0AOAfePQLuD44vC4stC4dOCz0Hx04fHkAbT30HwD0H0AFAFABAAAAAAAAAAAAAA
monitor-cloud AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC2ALwB4LeD6AXgtsNAHeC2wQA54LfABDngt0P8LeC1AqgF4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
birdhouse AAAAAAAAAL4AAADQ6wcAAPRBHwAALgC4ANALAOAH9Ae+0B9QR+vRBQBL1+EAAEv/4QAADmmwAAAOALAAAB0AdAAAHQB0AJC/qv4GkKq+qgYAACgAAAAAKAAAAAAoAAAAAAAAAA
gamepad-directional AAAUAAAAwP8DAADQqgcAANBBBwAA0EEHAADA1wMAUEH/QQX8H2n0P2x9AH05LbQAHngttAAeeGx9AH05/B9p9D9QQf9BBQDA1wMAANBBBwAA0EEHAADQqgcAAMD/AwAAABQAAA
git-branch-minus AAAAAAAAAABQAAAKAP0HAAoAXw8ACqQHHQBK/gcdANoLXw8A/gH9BwB+AFAAAC4AAAAADgAAAAAPAAAA0H8AAADw9QAAAHTQAaoKdNABqgrw9QAAANB/AAAAAAUAAAAAAAAAAA
helicopter AAAAAAAAVFVVFQD+//8/AFTVVhUAANACAAAA+WsAAED//wIE0NaSCxzw0AIuLbDAAjj9v4D/P726AKk+HLAAAC0E8KqqHwCQ//8GAAAOOAAAVF55BQD8//8fAFRVVQUAAAAAAA
clock-check AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAB4ADgsAPgCOCwAkA8kOAAABQB0AAAAJPAAAAA90AIAXR9AHwD9BwD9avQBAJC/AAAAAAAAAA
solar-panel AAAUAAAALL4AAAAsaQAAAB4AAADgBwAAAKBBAAAAAOACAAAQgAMAAHQAAQAAdAAAAAAgAFRVAAD4//8PAK76qh5AC7AAD8Cv/uoH0Ku/+gfwAA7gC7Sqr7oO8P//Lx0AVVUBAA
chess-bishop AABVAAAA0P8HAACA/wIAAIDXAgAA0IIHAACwAA8AAHiALwAALNA6AAAdkHQAAA4AsAAADgCwAAAOALAAAB4AtAAALQB4AAD9qn8AQK+q+gGAAwDAAoCrquoCQP///wEAUFUFAA
chess-king AAAAAAAAACgAAAAAfQAAAED/AQAAADwAAAD9vn8AgK//+gLgAX1AC7AAAAAOdAAAAB10AAAAHbAAAAAO4AEAQAvABwDQA0CvqvoB0Kuq6gfQAQBAB9CqqqoHwP///wMAVVVVAA
chess-knight AFABAAAA/v8GAACvqh8AAB4AfwAALUD3AAAeAOABAAsA+AJABwDUAoADAMACwEIBwALAxwLQAUD/AeAAAPQAsAAAdAB0AAD9qn4AQK+q+gGAAwDAAoCrquoCQP///wEAUFUFAA
chess-pawn AAAAAAAAQP8BAADQ6wcAAPAADwAAsAAOAACwAA4AAPAADwAA5OsbAAD8/z8AANCWBwAA0EEHAADgAAsAAOAACwAAsAAOAAD5qm8AQK+q+gGAAwDAAoCrquoCQP///wEAUFUFAA
chess-queen AAAAAAAAAL4AAABA6wEAkEHXQQb4R//RLywL/+A4bE/X8Tn0v8P+H+D1w18L0NGCRwfAAwDAA4ADAMACQAcA0AEACwDgAECvqvoB0Kuq6gfQAQBAB9CqqqoHwP///wMAVVVVAA
chess-rook AAAAAAAASsOhAACu67oAAP7/vwAAXlW1AAAKAKAAAF5VtQAA/f9/AAC0VR4AAHQAHQAAdAAsAAA4ACwAADgALAAAKAA4AAC9qn4AQK+q+gGAAwDAAoCrquoCQP///wEAUFUFAA
mouse-pointer-2-off AAAAAABAAAAAOPALAAAutL4BgAuw5B/gAuABLbgAwAIAfgCAA4D7C0AH4EI+AA+4AD0ACS7kHwCAS78BAODCBwAAuNABAAD+4AAAgNuxAADgwnYAALiAPwAALAAfAAAAAAAAAA
calendars AAAAAAAAQGmlBQDQ//8fALBppTkAsAAAOAC0VVV59PT//398tKqqei20AAB4LbQAAHj9tAAAeL20AAB4LbAAADgt8KqqPi2Q//8bLQAAAAAtAAAEALyqqg8A9P//BwBAVQEAAA
form AFUVAADQ//8BAECqagAAAAAAAACAqqqqAtCrquoH4AEAQAvQqqqqB8D///8DAFVVVQAAVAAAAND/AwAAQKoBAAAAAAAAAICqqqoC0Kuq6gfgAQBAC9CqqqoHwP///wMAVVVVAA
waves-arrow-down AAAAAAAAAAAAAAAAKAAAAAAoAAAAgGkCAADA/wMAAED/AQAAAH0AAAAAAAAAAAAAAAAA4AvgG2y9fr0++B/0HxBAAUABAAAAAAAAAOAL4BtsvX69Pvgf9B8QQAFAAQAAAAAAAA
waves-arrow-up AAAAAAAAAAAAAAAAfQAAAED/AQAAwP8DAACAaQIAAAAoAAAAACgAAAAAAAAAAAAAAAAA4AvgG2y9fr0++B/0HxBAAUABAAAAAAAAAOAL4BtsvX69Pvgf9B8QQAFAAQAAAAAAAA
book-search AEBVBQDQ////AfCqquoCdAAAwAJ0AADAAnQAAMACdAAAwAJ0AADAAnQAAMACdAAAgAJ0AAAAAHQAABQAdAAA/gG0qoLXA/T/w0IHtADAQgd0AIDXB/CqBv4L0P8PFB0AVAEAAA
scooter AAAAAAAAAAAAAAAAAJAGAAAA9B8AAACwAQAAALAAAAAA4AAAAADQAQAAAOABAAAA/QIAAEDfAkAB0IID9Avg4R98rrq0PSz8fzg4fB0AdD30DwDwH1ABAEAFAAAAAAAAAAAAAA
van AAAAAAAAAAAAAAAAAAAAAAAAAACgqqoqALiq+r4ALACw4AEtALDQAS0AsMACLQDw6gstAJCqLy0AAAA4LRQAFXhtv4B/ePzn6vY+5Ofq9hpAv4B/AAAUABUAAAAAAAAAAAAAAA
weight-tilde AAAAAAAAAL4AAACA6wIAANCBBwAA0EEHAADQ1wcAQP///wHAq6rqA9ACAIAH0AEAQAfgAAAAC7DQHwQOdLC+Dh04EPQHLDwAAAA8LAAAADhsVVVVOfT///8fQFVVVQUAAAAAAA
alarm-check AAAAAAAAAQBAAMADAMAD8EFqQQ985P8bPRi9QX4kAB8A9ACABwDQAsACAIID0AHARwfQ0fFBB9DBf0AH0AEfQAfAAgSAA4AHANACAC8A+ACA/5b/AtDS/4cHQAAUAAEAAAAAAA
alarm-minus AAAAAAAAAQBAAMADAMAD8EFqQQ985P8bPRi9QX4kAB8A9ACABwDQAsACAIAD0AEAQAfQ0f9HB9CBqkIH0AEAQAfAAgCAA4AHANACAC8A+ACA/5b/AtDS/4cHQAAUAAEAAAAAAA
alarm-plus AAAAAAAAAQBAAMADAMAD8EFqQQ985P8bPRi9QX4kAB8A9ACABxTQAsACKIAD0AEoQAfQ0f9HB9CBvkIH0AEoQAfAAiiAA4AHANACAC8A+ACA/5b/AtDS/4cHQAAUAAEAAAAAAA
arrow-down-01 AAAAAAAAAAAAAAAUABQAACwA/gEALEDbAgAsQMcCACxAxwIALADrAQAsAL0AACwAAAAALAAEAAAsQD8AECwFPQC0bA84AND+BzgAgP8BOAAAfkD/AgAUAKkBAAAAAAAAAAAAAA
arrow-down-10 AAAAAAAAAAAAAAAUABkAACxAPwAALAA4AAAsADgAACwAOAAALAC9AQAsQP8CACwAVAAALAAAAAAsAL0AECwF6wG0bE/HAtD+R8cCgP9B2wIAfgD+AQAUABQAAAAAAAAAAAAAAA
arrow-down-az AAAAAAAAAAAAAAAUAFQAACwA/gIALACbBwAsQFcHACxA/wsALECrCwAsQAcHACwAAAAALABUAAAsQP8HECwF6QO0bA/wAdD+B3gAgP8BbgAAfkD/BwAUAKkBAAAAAAAAAAAAAA
sort-desc AAAAAAAAAAAAAAAUqaoGACz+/x8ALFRVAQAsVAUAACz+vwAALKlqAAAsAAAAACypAgAALKkCAAAsAAAAECwFAAC0bA8AAND+BwAAgP8BAAAAfgAAAAAUAAAAAAAAAAAAAAAAAA
arrow-down-za AAAAAAAAAAAAAAAUAKkBACxA/wcALADkAgAsAPQAACwAPAAALACuAQAsQP8HACwAVAAALAAAAAAsAP0BECwF7we0bE9HB9D+R+8LgP9B7wsAfkAHBwAUAAEBAAAAAAAAAAAAAA
arrow-up-01 AAAAAAAAAAAAAAAUABQAAH4A/gGA/0HbAuD+R8cCtGxPxwIQLAXrAQAsAL0AACwAAAAALAAEAAAsQD8AACwAPQAALAA4AAAsADgAACwAOAAALED/AgAUAKkBAAAAAAAAAAAAAA
arrow-up-10 AAAAAAAAAAAAAAAUABkAAH5APwCA/wE4AOD+BzgAtGwPOAAQLAW9AQAsQP8CACwAVAAALAAAAAAsAL0AACwA6wEALEDHAgAsQMcCACxA2wIALAD+AQAUABQAAAAAAAAAAAAAAA
arrow-up-az AAAAAAAAAAAAAAAUAFQAAH4A/gKA/wGbB+D+R1cHtGxP/wsQLEWrCwAsQAcHACwAAAAALABUAAAsQP8HACwA6QMALADwAQAsAHgAACwAbgAALED/BwAUAKkBAAAAAAAAAAAAAA
sort-asc AAAAAAAAAAAAAAAUAAAAAH4AAACA/wEAAOD+BwAAtGwPAAAQLAUAAAAsAAAAACypAgAALKkCAAAsAAAAACypagAALP6/AAAsVBUAACxQVQEALP7/HwAUqaoGAAAAAAAAAAAAAA
arrow-up-za AAAAAAAAAAAAAAAUAKkBAH5A/weA/wHkAuD+B/QAtGwPPAAQLAWuAQAsQP8HACwAVAAALAAAAAAsAP0BACwA7wcALEBHBwAsQO8LACxA7wsALEAHBwAUAAEBAAAAAAAAAAAAAA
axis-3-d AAAAAAAAAAAAAEAAAAAA0AAAAADgAQAAAOABAAAA4AEAAQDgAYAHAOAB0AIA4AFQAADgAQUAAOCBBwAA4NECAADgQQAAAOAKAAAA4FtVVQDQ////B0CqqqoBAAAAAAAAAAAAAA
verified AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4AAABAv0AAAOHzwAgAc8LGDgATgs8LkAODzALwA89AAGAB/gAAAAC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
badge-help AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABvkAL4MDrAwv00EEHHzyAgAc8LADgAjgsALgAODwAFAA89AAAAB/gABQAC+ABKEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
between-horizonal-end AAAAAABAVVUBAPD//w8AtFVVDgB0AAAeAHQAAB4AdAAAHhC0qqoOOPD//wseAFVVgAsAVVWAC/D//wsetKqqDjh0AAAeEHQAAB4AdAAAHgC0VVUOAPD//w8AQFVVAQAAAAAAAA
between-horizonal-start AAAAAAAAQFVVAQDw//8PALBVVR4AtAAAHQC0AAAdBLQAAB0ssKqqHrjg//8P4AJVVQDgAlVVALTg//8PLLCqqh4EtAAAHQC0AAAdALQAAB0AsFVVHgDw//8PAEBVVQEAAAAAAA
book-template AAAQAABAf/jwA9AbZJAH0AEAAAtAAAAAAQAAAAAAkAAAAAbgAQBAC9AAAAAHAAAAAAAAAAAAANAAAAAH4AEAQAvgaqSgC+B/+PAH4AEAAADQAQAAAdAbZJAHQH/49AMAABAAAA
curly-braces AAAAAAAAFAAUAAB/AP0AgBcA1AKAAwDAAoADAMACgAMAwAKAAwDAAoADAMAC4AIAgAvgAgCAC4ADAMACgAMAwAKAAwDAAoADAMACgAMAwAKAFwDUAgB/AP0AABQAFAAAAAAAAA
subtitles AAAAAAAAAAAAAAAAAAAAgKqqqgLw////D3QAAAAddAAAAB10AAAAHXSokBoddPzhPx10AAAAHXRUBRUddPxPPx10VAUVHXQAAAAd8P///w+AqqqqAgAAAAAAAAAAAAAAAAAAAA
area-chart AAAAAAAQAAAAAHQAAAAAdAAAAAB0AAAAAHQAAEAAdEAB8AJ04Av8AnS4Lt8CdCz4xwJ0LODBAnQsAMACdCwAwAJ0vKrqAnT0//8BdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
bar-chart-horizontal-big AAAAAAAQAAAAAHQAAAAAdKSqqgB0/P//AnQsAMACdGxV1QJ0+P//AXRQVVUAdAAAAAB09P8LAHS8qg8AdCwAHgB0vKoPAHT0/wsAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
bar-chart-horizontal AAAAAAAQAAAAAHQAAAAAdAAAAAB0qAIAAHSoAgAAdAAAAAB0AAAAAHSkqqoBdPj//wF0AAAAAHQAAAAAdKSqAQB0/P8HAHRQVQAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
candlestick-chart AAAAAAAQAAAQAHQAADgAdIAAvQB00EH/AnTQQccCdNBBxwJ0+EvHAnRsTscCdCxOxwJ0LE7/AnRsDr0AdPgLOAB00AE4AHTQAQAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
bar-chart-big AAAAAAAQAAAAAHQAAAAAdAAAqQB0AED/AnRAQMcCdPhLxwJ0vE/HAnQsTscCdCxOxwJ0LE7HAnQsTscCdCxOxwJ0vE/rAnT0B/4BdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
bar-chart-4 AAAAAAAQAAAAAHQAAAAAdAAAUAB0AACgAHQAAKAAdAAQoAB0ALCgAHQAsKAAdACwoAB0ALCgAHRwsKAAdLSwoAB0tLCgAHRwcKAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
bar-chart-3 AAAAAAAQAAAAAHQAAAAAdABQAAB0ALAAAHQAsAAAdACwAAB0ALCgAHQAsKAAdACwoAB0ALCgAHRwsKAAdLSwoAB0tLCgAHRwYKAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
line-chart AAAAAAAQAAAAAHQAAAAAdAAAAAB0AAAAAHQAAAAAdAAAQAB0AAHQAnTAC/QAdPAuPQB0fLgPAHQU4AMAdABAAAB0AAAAAHQAAAAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
bar-chart AAAAAAAAAABAAAAAAMACAAAAwAIAAADAAgAAAMACAAAAwAIAACjAAgAAKMACAAAowAIAACjAAgABKMACgAMowAKAAyjAAoADKMACgAMowAKAAyjAAoADKMACAAEAQAAAAAAAAA
bar-chart-2 AAAAAAAAAAAAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoQAAAACjAAgAAKMACAAAowAIAACjAAgABKMACgAMowAKAAyjAAoADKMACgAMowAKAAyjAAoADKMACAAEAQAAAAAAAAA
gantt-chart AAAAAAAAAAAAAAAAAAAAAKmqagAA/v+/AAAAAAAAAAAAAAAAAAAAAAAAAAAAkKqqAQCQqqoBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAD4/wcAAKSqBgAAAAAAAAAAAAAAAAAAAA
pie-chart AAAAAAAAEPQGAAB9uH8AQB8o9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAC4qj4sAKSqGiwAAAAAOAAAAAR0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
scatter-chart AAAAAAAQAAAAAHQAAAAAdAAAkAB0AADgAnR4AJABdHwAAAB0FAAAAHQAGAAAdAAuAAB0ABkAAHQAALQAdBQAuAB0fAAQAHR4AAAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
alert-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LAAoADgsACgAOCwAAAA4OAAUACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
arrow-down-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LGAoCTgs8GkPOCzA/wM4OAD/ACx0ADwAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
arrow-left-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAsAB04AB8ALCzABwA4LPCrCjgs8KsKOCzABwA4OAAfACx0ACwAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
arrow-down-left-from-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LAAoADgYAC4AOACACwA4BOACACwcuAAAHS0uAAAPrQsAgAf9AgD0Af0apH8A/H/4BgBQBQAAAA
arrow-down-right-from-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LAAoADgsALgAJCwA4AIAOACACxB0AAAuNPAAALh40AIA4HpAHwCAfwD9GqR/AJAv/T8AAABQBQ
arrow-up-left-from-circle UAUAAAD8f/gGAP0apH8A/QIA9AGtCwCABy0uAAAPHLgAAB0E4AIALACACwA4GAAuADgsACgAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
arrow-up-right-from-circle AAAAUAUAkC/9PwD9GqR/QB8AgH/QAgDgevAAALh4dAAALjQ4AIALECwA4AIALAC4ACQsACgAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
arrow-right-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAA4AB04APQALCwA0AM4LKDqDzgsoOoPOCwA0AM4OAD0ACx0ADgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
arrow-up-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAA8AB04AP8ALCzA/wM4LPBpDzgsYCgJOCwAKAA4OAAoACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
check-circle AAAAAAAAkP8GAAD9qj8QQB8AFDzQAgAAH/AAAMAHdAAA8AE4AAB8FCyAAB84LNDDBzgsQP8BOCwAfQA4OAAUACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
check-circle-2 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAABB04AAAOLCwAgAc4LGDgATgs8LkAOCzALwA4OAAGACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
chevron-down-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04EAAELCzwAA84LNDDBzgsQP8BOCwAfQA4OAAUACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
chevron-left-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdADQAR04APQALCwAPQA4LEAPADgsQA8AOCwAPQA4OAD0ACx0ANABHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
chevron-right-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAHAB04AB8ALCwAfAA4LADwATgsAPABOCwAfAA4OAAfACx0QAcAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
chevron-up-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04ABQALCwAfQA4LED/ATgs0MMHOCzwAA84OBAABCx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
divide-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ABQALCwAAAA4LKCqCjgsoKoKOCwAAAA4OAAUACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
gauge-circle AAAAAAAAkP8GAAD9qgsAQB8AgAHQAgDgAvAAALgAdAAALhg4AJQLLCwA/wI4LEDXATgsQNcBOCwA/wA4OAAUACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
minus-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LKCqCjgsoKoKOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
parking-circle-off AAAAAAAskP8GALj9qn8A4B8A9AGACwCABwAuBAAPJPj/AR044KsDLCyASwc4LAD+AzgsAPgBOCyA4AI4ONCBCyx00AEuHfAAALgP0AIA4AdAHwCACwD9qgsuAJD/BjgAAAAAAA
parking-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AABQAPdMD/AR040KoDLCzQQQc4LNDrAzgs0KsBOCzQAQA4ONABACx00AEAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
pause-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdABBAB04QMMBLCyA1wI4LIDXAjgsgNcCOCyA1wI4OEDDASx0AEEAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
percent-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040IEHLCxA4AI4LAC4ADgsAC4AOCyACwE4ONBCByx0QAABHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
play-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdMALAB040L4ALCzQ5Qc4LNBBDzgs0EEPOCzQ5Qc4ONC+ACx0wAsAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
plus-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LKC+CjgsoL4KOCwAKAA4OAAoACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
power-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAKAAPdBAoBB04dCgdLCw4KCw4LCwoODgsLAA4OCw4ACw4OLQAHix04OsLHfBAvgEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
help-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAvgAPdMDrAx040EEHLCyAgAc4LADgAjgsALgAOCwAFAA4OAAAACx0ABQAHfAAKAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-help AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAvgAPdMDrAx040EEHLCyAgAc4LADgAjgsALgAOCwAFAA4OAAAACx0ABQAHfAAKAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-slashed AAAAAAAAkP8GOAD9qn8uQB8A9AvQAgDgB/AAALgPdAAALh04AIALLCwA4AI4LAC4ADgsAC4AOCyACwA4OOACACx0uAAAHfAuAAAP0AsAgAfgHwD0Abj9qn8ALJD/BgAAAAAAAA
stop-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdABVAB04wP8DLCzQlgc4LNBBBzgs0EEHOCzQlgc4OMD/Ayx0AFUAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
user-circle-2 AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/BAvgEPdNDrBx044EELLCywAA44LLAADjgs8AAPOCzQlgc4OND/Byx09JYfHfB8AD0P0B8A9AdAHwD0AQD9qn8AAJD/BgAAAAAAAA
user-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAvgAPdIDrAh040IIHLCzQQQc4LMCCAzgsQP8BOCwAaQA4OAAAACx0kKoGHfD4/y8P0C4AuAdALwD4AQD9qn8AAJD/BgAAAAAAAA
x-circle AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040IIHLCyA6wI4LAC+ADgsAL4AOCyA6wI4ONCCByx0QAABHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clipboard-signature AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfA+CRqgYA4AEAAAHgAQDQH+ABAPQ94AEAPTjgAUAPLeABwEMP4AHQ0QPgAeD5AOCh8C8A4KGQBgHQAQAAC9CqqqoHgP///wIAUFUFAA
clipboard-edit AABVAAAA4P8LAAC5qm4AwL8A/gPQ9apfB+CRqkYL4AEAAAfgAQAAAeABAAAA4AEAgArgAQDgL+ABALg44AEALjjgAYALHuAB4IIH4AG04ALQAXS4ANAauB8AgH/4BgAAAAAAAA
download-cloud AAAAAAAAAAAAAACQAQAAAP4vAADQW/kBAPAB0AMAeABAWwAsAAD+BywAAFQfLAAAACwsACgAODgAKAA4tAAoADjgAigALkCCacILAMD/QwEAQP8BAAAAfQAAAAAAAAAAAAAAAA
upload-cloud AAAAAAAAAAAAAACQAQAAQP4vAADQW/kBAPAB0AMAeABAWwAsAAD+BywAAFQfLAAAACwsACgAODgAvgA4tID/Ajjg0mkHLkACKMALAAAoQAEAACgAAAAAKAAAAAAAAAAAAAAAAA
code-2 AAAAAAAAAAAAAAAAQAEAAACAAgAAAMACAAAA0AEAAAvg4ADAB7DQA/ABdEAPfAA4AD18ACwAPfABHUAPwAcO0AMACwvgAABABwAAAIADAAAAgAIAAABAAQAAAAAAAAAAAAAAAA
columns AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB20VX1VHuD///8LQFVVVQEAAAAAAA
columns-settings AAAAAABAVVVVAeD///8LtOWWWx500EEHHXTQQQcddNBBBx100EEHHXTQQQcddNABAgh00AEAAHTQAVgCdNAB/Qd00IFfL3TQQQcddNBBBx205YJfL+D/C/0HQFUBWAIAAAAAAA
table-config AAAAAABAVVVVAeD///8LtOWWWx500EEHHXTQQQcddNBBBx100EEHHXTQQQcddNABAgh00AEAAHTQAVgCdNAB/Qd00IFfL3TQQQcddNBBBx205YJfL+D/C/0HQFUBWAIAAAAAAA
panels-left-right AAAAAABAVVVVAeD///8LtOWWWx500EEHHXTQQQcddNBBBx100EEHHXTQQQcddNBBBx100EEHHXTQQQcddNBBBx100EEHHXTQQQcddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
contact-2 AAAAAABAtVVeAeD///8LtLVVXh50AAAAHXRAvgEddNDrBx104EELHXSwAA4ddLAADh108AAPHXTQlgcddND/Ax109JYfHXQ8AD0ddB4AdB20X1W1HuD///8LQFVVVQEAAAAAAA
percent-diamond AAAAAAAAAL4AAACA6wIAAOCCCwAAuAAuAAAuALgAgAsA4ALgwoGCC7hA4AIuLAC4ADgsAC4AOLiACwEu4IJCgwuACwDgAgAuALgAALgALgAA4IILAACA6wIAAAC+AAAAAAAAAA
globe-2 AAAAAAAAkP8GAAD9qn8AQC8A9AHQLgCAB/B4AEAPdPAL+B84QC6tLrwGOA44/B/0CzgsLKACOCwsAFQ5OLgB/i909EdbHvBATwcP0AJOhwdAH077AQD9r38AAJD/BgAAAAAAAA
more-vertical AAAAAAAAAAAAAAAAFAAAAAB9AAAAAL4AAAAAKAAAAAAAAAAAAAAAAAAAKAAAAAC+AAAAAL4AAAAAKAAAAAAAAAAAAAAAAAAAKAAAAAC+AAAAAH0AAAAAFAAAAAAAAAAAAAAAAA
more-horizontal AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEACKIAB0Au+4AfQC77gB0ACKIABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
file-axis-3-d AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgEQCpC+BxAEAL4LUAQAvgtQBAC+C1LEAL4LUfQAvg9QdAC+Dxq0oL4KGqSgvgAQBAC9CqqqoHgP///wIAUFUFAA
file-badge-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYHkADA/wcAAACpC0AaAEAL0H8AQAuw4ABAC3TQAUALtOABQAvgugBAC9B/AEAL4LAAQAuw5QBAC/T/kaoH8Prw/wIAAEAVAA
file-json-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC9AAAEALAAAAQAsAAABAC8DTAkAL0IEDQAvggQdAC/BAC0AL8EALQAvggQdAC9CBQ6oHwNPC/wIAAAAVAA
file-json AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4IGCQgvg0YJHC+DRQUcL4PFBTwvg0UFHC+DRgkcL4IGCQgvgAQBAC9CqqqoHgP///wIAUFUFAA
file-bar-chart AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEASQvgAQBeC+ABKF4L4BEoXgvgcSheC+C1KF4L4GEoSQvgAQBAC9CqqqoHgP///wIAUFUFAA
file-bar-chart-2 AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEoQAvgAShAC+ABKEQL4AEoTQvgYSheC+CxKF4L4GEoSQvgAQBAC9CqqqoHgP///wIAUFUFAA
file-line-chart AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBNC+ABhksL4IHvQgvg4b5AC+BxEEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-pie-chart AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH0ADA/wcAQAGpCwDwC0AL4LQ+QAu0tLRACzy04EELLLDqQQss4P9ACywAFUALOAAAQAv0ADhAC9CrL6gHQP4H/QIAAAAAAA
file-check-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBAC+ABAAAH4AEAAAHgAQAAAOABAAAG4AEAwAfgAcDyAdCqgn8AgP8HHgAAVAAAAA
file-code-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvQAABACwAAAEALQEEAQAvQ0wJAC/SBC0ALfAAuQAu4AB5AC+CCC6oHgNOB/wIAAAAUAA
file-cog-2 AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEALkAAAQAsAAABACwCmAEALQP8AQAvw1wtAC+CBB0AL4IEHQAvw5wtAC0D/QKoHAKfQ/wIAAAAVAA
file-warning AFAVAACA//8HANCqqi4A4AEAuADgAQDgAeABAIAH4AEAQAfgAShAC+ABKEAL4AEoQAvgAShAC+ABFEAL4AEAQAvgARRAC+ABKEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-audio AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAA0NYHQADA/wcAZAGpC4D/C0AL4FY+QAu0ALRACzwA4EELLADQQQusAelCC/0H/0ILLUvXQgstitdCC7xL65EH9AK+8AIAAAAAAA
file-audio-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAA0NYHQADA/wcAZAGpC4D/C0AL4FY+QAu0ALRACzwA4EELLADQQQusAelCC/0H/0ILLUvXQgstitdCC7xL65EH9AK+8AIAAAAAAA
file-key-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH0ADA/wdAAACpCwAAAEALkAAAQAvgAQBAC+ALAEAL4AYAQAvgAQBAC+ACAEAL+AsAQAssCwBAC7xLqqoH9IL//wIAAFUFAA
file-lock-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC9AAAEALAAAAQAsAfgBAC0D7AEALgNMBQAvQ6wZAC/T/D0ALdAAOQAt0AA5AC7SqD6kH8P9L/wIAVQAUAA
file-minus-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBAC+ABAAAH4AEAAAHgAQAAAOABgKoG4AGAqgbgAQAAANCqqmoAgP//vwAAUFUVAA
file-signature AFAVAACA//8HANCq6i8A4AHQegDgAdDiAOABwAIA4AHAAgHgAQDRH+ABAPQ94AEAPTjgAUAPLeABwEMP4AHQ0QPgAeD5AOCh8C8A4KGQBgHgAQAAB9CqqqoHgP///wIAUFUFAA
file-edit AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AFpQAvggf9AC9Dg0kELALjgQQsALbhAC0ALLkALwIMLQAvA4gJAC9C/kKoH0Bv0/wIAAEAVAA
file-video AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABBkAL4EF/QAvggftCC+CBh0sL4IHnRwvgQb9AC+BBG0AL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-plus-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBAC+ABAAAH4AEAFADgAQA4AOABADgA4AHA/wfgAYC+BtCqBjgAgP8fOAAAVAEAAA
file-question AFAVAACA//8HANCqqi4A4AEAuADgAQDgAeABvoAH4MHrQwfg0UFHC+CBgEcL4AHgQgvgAbhAC+ABFEAL4AEAQAvgARRAC+ABKEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
file-search-2 AFBVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAAAfgAQAAAOABgH8A4AHg+gHgAbDAAuABsMAC4AHg5QHgAcD/AtCqBpULgP8PAB0AVAEAAA
file-volume-2 AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEARgvgAQhLC+ARLE4L4HEsTgvgESxOC+ABCEsL4AEARgvgAQBAC9CqqqoHgP///wIAUFUFAA
file-type-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC9AAAEALAAAAQAtAVQBAC/D/C0ALtL4PQAt0LA5ACwAsAEALACwAQAsALABACwAtpKoHAH74/wIABFAVAA
file-video-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAuQAABACwAAAEALkGpQQAv0//tBC3SV70ILdIDXQgt0gNtCC7Sq/5IH8P/24QIAFQAAAA
file-x-2 AFAVAACA//8HANCq6h8A4AHQegDgAdDiAeAB0NYH4AHA/wfgAQCpC+ABAEAL4AEAQAvgAQBAC+ABAAAG4AEAAADgAQACBuABQI8H4AEA/QHgAQD8ANCqBu4DgP9PRwcAVAEAAA
fingerprint AAAAAAAAkP8GAAD9qn8AQB8A9AHQQqqBB/DQ/wsGdEAALgA4BBR4FCwOL7A4LE4HsDgYi4OhOACL06I4BIvTUjgci9MBOEAH0GEAQAfQsQCAw+F0AADQ4XQAAOCwEAAAAAAAAA
folder-cog-2 AAAAAABQVQAAAPT/AQAAbJUDAAAsQK+qCi0AqaouLQAAADgtAAAAeC0AAAB4LQAAADQtAAAAEC0AAFgCLQAA/QctAIBfLywAQAcdbFVABx34/4dfL5CqAf0HAAAAWAIAAAAAAA
folder-edit AAAAAABQFQAAAPT/AQAAbNUHAAAsQL+qCi0Aqao+LQAAADgtQAEAeC3gHwB4HLgtAHgELiwAeIALHgB44IIHAHi04AIAeDi4AAA4vB9UVTn8B///LxQAqaoGAAAAAAAAAAAAAA
filter-x AAAAAABQVRUAAPz/fxgofFUVuB64AADgC+ABAOALgAcAuB4AHwAYKAB8AAAAAPQAAgAA0IIDAACAwwIAAIDXAgAAgNcCAACA1wIAAIDXAgAAQNcCAABA7wEAAAD5AAAAAAAAAA
filter AAAAAABQVVVVBfz///8/fFVVVT24AAAALuABAEALgAcA0AIAHwD0AAB8AD0AAPQAHwAA0IMHAACAwwIAAIDXAgAAgNcCAACA1wIAAIDXAgAAQNcCAABA7wEAAAD5AAAAAAAAAA
git-commit AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUAAAAQP8BAADA1wMAoPpBrwqg+kGvCgDA1wMAAED/AQAAABQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
grid-2-x-2-check AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAd9Kq+qh/0qr6qCnQAKAAAdAAoAAB0ACgAJHQAKAA9dAAoXR+0VS39B+D/L/QBQFUFAAAAAAAAAA
grid-2-x-2-plus AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAd9Kq+qh/0qr6qCnQAKAAAdAAoQAF0ACjAAnQAKMACdAAo/T+0VS3pK+D/L8ACQFUFwAIAAAAAAA
grid-2-x-2-x AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAd9Kq+qh/0qr6qCnQAKAAAdAAoAAB0ACgsLHQAKLgfdAAo4Ae0VS3wC+D/L3wuQFUFGBgAAAAAAA
grid-2-x-2 AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAd9Kq+qh/0qr6qH3QAKAAddAAoAB10ACgAHXQAKAAddAAoAB20VX1VHuD///8LQFVVVQEAAAAAAA
grid AAAAAABAVVVVAeD///8LtOWWWx500EEHHXTQQQcdtOWWWx70////H7TlllsedNBBBx100EEHHbTlllse9P///x+05ZZbHnTQQQcddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
grid-3-x-3 AAAAAABAVVVVAeD///8LtOWWWx500EEHHXTQQQcdtOWWWx70////H7TlllsedNBBBx100EEHHbTlllse9P///x+05ZZbHnTQQQcddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
grab AAAAAAAAAAAAAAAAAAAAAAAAAAAAAGkAAAC4/y4AAO7XuwEAjtfyHwBKw+E5oAtAoDj8CwBQeCwLAAA4LAUAADgsAAAAOHgAAAAt8AAAAA/QBwDQB0CvqvoBAPj/LwAAABQAAA
helping-hand AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABIAfAND/8T4A9Kp/OAA9QB89QA/pRx/sAqnRB/gAAPQB4EKqPgCA6/8LAAC+FQAAAHgAAAAAYAAAAAAAAAAAAAAAAAAAAAAAAA
home AAAAAAAAAL4AAACA6wIAAPCCDwAAfQB9AEAfAPQB0AMAwAe0AAAAHnQAAAAddICqAh100OsHHXTQQQcddNBBBx100EEHHXTQQQcddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
ice-cream-2 AAAAAAAAABQAAABA/wEAANDXBwAA4EELAAD9138AQF++9QGABzzQAtCrvuoH0P///wfQAQBAB8ADAMADQB8A9AEA/ap/AACQ/wYAAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
ice-cream AAAAAAAAQP8BAADg6wsAALQAHgAAOAAsAAAuALgAQBsA5AGAAwDAAkCrquoBAP7/vwAAeAAtAACwAA4AAOAACwAA0EEHAADAggMAAIDXAgAAAOsAAAAAvgAAAAB9AAAAAAAAAA
laptop-2 AAAAAAAAAAAAAECqqqoB4P///wu0VVVVHnQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAdsKqqqg7Q////BwBUVRUAUFVVVQX8////P6SqqqoaAAAAAAAAAAAAAA
layers-3 AAAAAAAAQL4BAADk6xsAQL8A/gH0BwDQH3wAAAA9vAEAQD7gGwDkGwD+Qb8AGND/ByS8AGkAPuQbAOAbQL5BvgEY5OsbJHwAvgA99AcA0B9AvwD+AQDk6xsAAEC+AQAAAAAAAA
outdent AAAAAAAAAAAAAAAAAAAAAACpqgoAAP3/HwAAAAAAAC0AAABAHwAAANAHAAAA8AGpqgrwAamqCtAHAAAAQB8AAAAALQAAAAAAAAAAAAD+/x8AAKmqCgAAAAAAAAAAAAAAAAAAAA
indent-decrease AAAAAAAAAAAAAAAAAAAAAACpqgoAAP3/HwAAAAAAAC0AAABAHwAAANAHAAAA8AGpqgrwAamqCtAHAAAAQB8AAAAALQAAAAAAAAAAAAD+/x8AAKmqCgAAAAAAAAAAAAAAAAAAAA
indent AAAAAAAAAAAAAAAAAAAAAACpqgoAAP3/HwAAAAAAdAAAAADgAgAAAIALAAAAAB6pqgoAHqmqCoALAAAA4AIAAAB0AAAAAAAAAAAAAAD+/x8AAKmqCgAAAAAAAAAAAAAAAAAAAA
indent-increase AAAAAAAAAAAAAAAAAAAAAACpqgoAAP3/HwAAAAAAdAAAAADgAgAAAIALAAAAAB6pqgoAHqmqCoALAAAA4AIAAAB0AAAAAAAAAAAAAAD+/x8AAKmqCgAAAAAAAAAAAAAAAAAAAA
loader-2 AAAAAAAAAFUAAADg/wMAAL2WAgBAHwAAAMAHAAAA4AEAAACwAAAAALQAAAAAdAAAAAh0AAAAHbQAAAAesAAAAA7gAQBAC8AHANADQB8A9AEAvZZ+AADg/wsAAABVAAAAAAAAAA
unlock-keyhole AAAAAAAAQP8BAADg6wsAALQAHgAAOAAEAAAsAAAAACwAAABAvqqqAeD///8LtFVVVR50AAAAHXQAFAAddAB9AB10AL4AHXQAfQAddAAAAB10AAAAHbCqqqoO0P///wcAVFUVAA
unlock AAAAAAAAQP8BAADg6wsAALQAHgAAOAAsAAAsACQAACwAAAAALAAAAIC+qqoC8P///w90AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHbCqqqoO0P///wcAVFUVAA
mail-question AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAB4/QEAQH/tCwDgey1+AL00LfSWHxAtgP8CAC0AKNAfLQAA4D4tAAAAOCwAAAAubFVVAQv4//8fAJCqqgYBAAAAAAcAAAAAAA
location-edit AAAAAAAA+G8AAECv+gMA0AdADwDwAAAtAHjQG3gALPQ+sAAsPLSwACwssFAALHh4AAA49C+AG3SABvA+8AAAfDjQAgAfPIAHwAcfAB/QwQcAfOD0AQD08X8AAIDgGwAAAAAAAA
message-circle-question AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAvgAPdMDrAx040EEHLCyAgAc4LADgAjgsALgAOCwAFAA4OAAAACx0ABQAHXQAKAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
mic-2 AAAAAAAAAJC/AAAA9OoDAAA8QAsAAB0ADgAADgAdAAAPAB0AgB8ADgDQfoALAPTw+wIAfNBrAAAeuAAAQEsvAACA0wcAAID/AQAAgC8AAACAA/0HAEDrrx8AAP4BBAAAAAAAAA
move-3-d AAAAAAAAAQAAAMAHAAAA8B8AAAD8fwAAAJhjAAAAgAMAAACAAwAAAIADAAAAgAMAAACAAw4AAICDCwAAgOMCUACAuwDgAYAvAMAHgP///x9AqqrqDwAAANADAAAA4AAAAAAAAA
alert-octagon AABVAAAA9P8fAAC9qn4AQAsA4AHQAgCAB7QAAAAePAAoADwsACgAOC0AKAB4LQAoAHgtACgAeC0AAAB4LAAUADg8ACgAPLQAAAAe0AIAgAdACwDgAQC9qn4AAPT/HwAAAFUAAA
pause-octagon AABVAAAA9P8fAAC9qn4AQAsA4AHQAgCAB7QAAAAePABBADwsQMMBOC2A1wJ4LYDXAngtgNcCeC2A1wJ4LEDDATg8AEEAPLQAAAAe0AIAgAdACwDgAQC9qn4AAPT/HwAAAFUAAA
x-octagon AABVAAAA9P8fAAC9qn4AQAsA4AHQAgCAB7QAAAAePEAAATws0IIHOC2A6wJ4LQC+AHgtAL4AeC2A6wJ4LNCCBzg8QAABPLQAAAAe0AIAgAdACwDgAQC9qn4AAPT/HwAAAFUAAA
paintbrush-2 AFBVBQAA/f9/AACu67oAAErTogAACtCiAAAKgKEAAAoAoAAACgCgAAAKAKAAAK+q+gCAq6rqAoADAMACQGsA6QEA/sO/AACQxwYAAIDXAgAAgNcCAABA6wEAAAC+AAAAAAAAAA
panel-bottom-inactive AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHbRBQUEe9NPDxx+0QUFBHnQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
sidebar-close AAAAAABAVVVVAeD///8LtOVWVR500AEAHXTQAQAddNABBB100AEOHXTQgQcddNDhAh100OECHXTQgQcddNABDh100AEEHXTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
panel-left-inactive AAAAAABAVVVVAeD///8LtOVWVR500AEAHXQAAAAddEAAAB100AEAHXTQAQAddAAAAB10AAAAHXTQAQAddNABAB10QAAAHXQAAAAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
sidebar-open AAAAAABAVVVVAeD///8LtOVWVR500AEAHXTQAQAddNBBAB100MECHXTQgQsddNABLh100AEuHXTQQQsddNDBAh100EEAHXTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
sidebar AAAAAABAVVVVAeD///8LtOVWVR500AEAHXTQAQAddNABAB100AEAHXTQAQAddNABAB100AEAHXTQAQAddNABAB100AEAHXTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
panel-right-inactive AAAAAABAVVVVAeD///8LtFWVWx50AEAHHXQAAAAddAAAAR10AEAHHXQAQAcddAAAAB10AAAAHXQAQAcddABABx10AAABHXQAAAAddABABx20VZVbHuD///8LQFVVVQEAAAAAAA
panel-top-inactive AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtEFBQR7008PHH7RBQUEedAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
layout AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtFVVVR70////H7TlVlUedNABAB100AEAHXTQAQAddNABAB100AEAHXTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
edit-3 AAAAAAAAAADgCwAAALwuAAAAHzgAAMAHOAAA8AEtAAB8QA8AAB/QAwDAB/QAAPABPQAAfEAPAAAf0AMAwAf0AADgAT0AALRADwAAdNADAAA4+VBVBfwv8P8fvAFQVQUAAAAAAA
edit-2 AAAAAAAAAADgCwAAALwuAAAAHzgAAMAHOAAA8AEtAAB8QA8AAB/QAwDAB/QAAPABPQAAfEAPAAAf0AMAwAf0AADgAT0AALRADwAAdNADAAA4+QAAAPwvAAAAvAEAAAAAAAAAAA
plug-zap-2 AAAAAAAAAAAAAAAAALQAAAAAfQAAAEAfAAAAwP8HAACA+gcAAAD0AQBAAn0AANoDHQCA/wEAAOC6tAAAtOB+AAB0gB8AAPAALgAA0AMuAADgnwsAALj9AgAALFAAAAAAAAAAAA
form-input AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCriqqqovLAAAADgtAAAAeC0AAAB4LRgoJHgtGCgkeC0AAAB4LQAAAHgsAAAAOLiqqqouoKqqqgoAAAAAAAAAAAAAAAAAAAAAAAAAAA
rotate-3-d AAAAAAAAAL4AAADA6wMAAOBBCwAAsAAOAAD4/y8AgP+q/wLwPgCQD3gsAAAtLCwAADgsLAABAHgsAC8A8D4A+QGA/6r/AQD4//oAALAAtAAA4AE0AADAawAAAAC+AAAAAAAAAA
rows AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAd9Kqqqh/0qqqqH3QAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
panels-top-bottom AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHbRVVVUe9P///x+0VVVVHnQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
scale-3-d AAAAAABAAQAAAOAPAAAAtC0AAAB0LAAAAPAfAAAAgAcAAACAAwAAAIADAAAAgAMAAACAAw4AAICDCwAAgOMCAACAuwCQAoAvAPQPgP//Px0Aqqp6HgAAAPALAAAAQAEAAAAAAA
send-horizonal AAAAAAAAAAAAAFAAAAAA8BsAAAC0/gEAAPDQbwAA0AH5BwDAA4C/AUAHAOQbAK+q6j8Ar6rqP0AHAOQbwAOAvwHQAfkHAPDQbwAAtP4BAADwGwAAAFAAAAAAAAAAAAAAAAAAAA
shield-question AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABvkAL4MHrQwvg0UFHC+CBgEcL4AHgQgvgAbhAC9ABFEAH0AEAQAfAAhSAA4AHKNACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
shield-close AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEAQAvggYJCC+CB60IL4AG+QAvgAb5AC9CB60IH0IGCQgfAAgCAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
sliders AAAAAAAAAQBAAIADKMACgAMowAKAAyjAAoADPMACgEP/wQKAA2nAAoADAMACAAAowAJABSiAAfQvKAAA0BsopAaAAyj4H4ADKMACgAMowAKAAyjAAoADKMACAAEAQAAAAAAAAA
stars AAAAAAAAAH0ABwAAvpAbAADr4D8AAOtACwBA1wEGAEDXAQAA1MMXAOT/Qf8bvBYAlD68FgCUPuT/Qf8bANTDFwAAQNcBAKBC1wEA/AvrAAAsC+sAALwLvgAA9AJ9AAAAAAAAAA
activity-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQACgAddAAPAB10QB8AHXSALwAddOguKh10qLgrHXQA+AIddAD0AR10APAAHXQAsAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-down-left-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEAAAR100IEHHXTQ4QIddNC5AB100C8AHXTQXwEddND/Bx10QFUBHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-down-right-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEAAAR100EIHHXSASwcddABuBx10APgHHXRA9QcddND/Bx10QFUBHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-down-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAoAB10ACgAHXQAKAAddGAoCR108GkPHXTA/wMddAD/AB10ADwAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-left-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAsAB10AB8AHXTABwAddPCrCh108KsKHXTABwAddAAfAB10ACwAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-down-left-from-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAoAB0AAC4AHRCACwAddOACAB10uAAAHXQuAAAd9AsAAB30V1BVHvT/8f8LUFVQVQEAAAAAAA
arrow-down-right-from-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAoAB10ALgAAHQA4AIEdACACx10AAAuHXQAALgddAAA4B+0VQXVH+D/T/8fQFUFVQUAAAAAAA
arrow-up-left-from-square AAAAAABQVVBVAfT/8f8L9FdQVR70CwAAHXQuAAAddLgAAB104AIAHRCACwAdAAAuAB10ACgAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-up-right-from-square AAAAAABAVQVVBeD/T/8ftFUF1R90AADgH3QAALgddAAALh10AIALHXQA4AIEdAC4AAB0ACgAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-right-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAA4AB10APQAHXQA0AMddKDqDx10oOoPHXQA0AMddAD0AB10ADgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-up-left-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEBVAR100P8HHXTQXwEddNAvAB100LkAHXTQ4QIddNCBBx10QAABHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-up-right-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEBVAR100P8HHXRA9QcddAD4Bx10AG4HHXSASwcddNBCBx10QAABHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
arrow-up-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAA8AB10AP8AHXTA/wMddPBpDx10YCgJHXQAKAAddAAoAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
asterisk-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAoAB10UCgFHXTgvgsddID/Ah10gP8CHXTgvgsddFAoBR10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
scissors-square-dashed-bottom AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXT0ATgddPwDLh10vIMLHXT06wIddAC+AB10AC4AHXT0CwEddLxDCx10/AMuHXT0ATgddAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
gantt-chart-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAVQEddND/Dx10QKoGHXQAAAAddKCqAR10oKoBHXQAAAAddACpBh10AP4PHXQAUAEddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-gantt-chart AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAVQEddND/Dx10QKoGHXQAAAAddKCqAR10oKoBHXQAAAAddACpBh10AP4PHXQAUAEddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
check-square AAAAAABAVVUVAOD//38QtFVVFTx0AAAAH3QAAMAHdAAA8AF0AAB8AHSAAB8ddNDDBx10QP8BHXQAfQAddAAUAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
check-square-2 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAABB10AAAOHXQAgAcddGDgAR108LkAHXTALwAddAAGAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
chevron-down-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10EAAEHXTwAA8ddNDDBx10QP8BHXQAfQAddAAUAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
chevron-left-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddADQAR10APQAHXQAPQAddEAPAB10QA8AHXQAPQAddAD0AB10ANABHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
chevron-right-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEAHAB10AB8AHXQAfAAddADwAR10APABHXQAfAAddAAfAB10QAcAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
chevron-up-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10ABQAHXQAfQAddED/AR100MMHHXTwAA8ddBAABB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
code-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddABBAB10gMMCHXTggQsddLgALh10uAAuHXTgQQsddIDDAh10AEEAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
kanban-square-dashed AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQBwKA0AELQoHgR0tCgeHXS0KB4dALQoHgAAtAAeAHRwAB4ddBAAHh0QAAANBAAAAAAAdAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
mouse-pointer-square-dashed AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQAAAAAAEAAAAAR0AAAAHXQAAAAdAABkAB0AAPgbAHQAtP4CdACw0C8QAOBAPwAA0PEbdADAtwC0QYU/AODTDy8AQEEFHgAAAAAAAA
box-select AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQAAAAAAEAAAAAR0AAAAHXQAAAAdAAAAAAAAAAAAAHQAAAAddAAAAB0QAAAABAAAAAAAdAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
divide-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAoAB10ABQAHXQAAAAddKCqCh10oKoKHXQAAAAddAAUAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
dot-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAKAAddAC+AB10AL4AHXQAKAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
equal-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10pKoaHXT8/z8ddFBVBR10UFUFHXT8/z8ddKSqGh10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
function-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQA4AcddAC4Ah10ACwAHXRAvgEddND/Ax10AG0AHXQALAAddAAsAB10gB8AHXTQBwAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
kanban-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXRwKA0ddLQoHh10tCgeHXS0KB4ddLQoHh10tAAeHXRwAB4ddBAAHh10AAANHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
library-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQYSQcddCxOBx10LA4LHXQsDg4ddCwODh10LA4dHXQsDh0ddCwOLB10LA44HXQcCSgddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
m-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddPBBDx109MMfHXS06x4ddLS+Hh10tCgeHXS0AB4ddLQAHh10cAANHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
menu-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXRQVQUddPz/Px10pKoaHXQAAAAddKiqKh10qKoqHXQAAAAddKSqGh10/P8/HXRQVQUddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
minus-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddKCqCh10oKoKHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
inspect AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddABkAB10APgbAHQAtP4CdACw0C90AOBAP3QA0PEbdADAtwC0VYU/AOD/Dy8AQFUFHgAAAAAAAA
parking-square-off AAAAAABsVVVVAfj///8L4FdVVR6ACwAAHQAuBAAdIPj/AR104KsDHXSASwcddAD+Ax10APgBHXSA4AIddNCBCx100AEuHXQAALgddAAA4B+0VVWBH+D//wsuQFVVATgAAAAAAA
parking-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQABQAddMD/AR100KoDHXTQQQcddNDrAx100KsBHXTQAQAddNABAB100AEAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
pen-box AAAAAABAVQXQH+D/L/Q+tFUFfTh0AEAfPXQA0EcfdAD00Qd0AH30AXRAH30AdMBHHwh00NEHHXTg9AEddPB/AB108AYAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
edit AAAAAABAVQXQH+D/L/Q+tFUFfTh0AEAfPXQA0EcfdAD00Qd0AH30AXRAH30AdMBHHwh00NEHHXTg9AEddPB/AB108AYAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
pen-square AAAAAABAVQXQH+D/L/Q+tFUFfTh0AEAfPXQA0EcfdAD00Qd0AH30AXRAH30AdMBHHwh00NEHHXTg9AEddPB/AB108AYAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
percent-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEAAAR100IEHHXRA4AIddAC4AB10AC4AHXSACwEddNBCBx10QAABHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
pi-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXT8/z8ddOTrGx10gNcCHXSA1wIddIDXAh10gNcCHXSA1wIddIDHAh10gMcLHXRAQw4ddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
pilcrow-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTg/z8ddLi+Lx10LCgeHXQsKB4ddPQuHh10kC4eHXQAKB4ddAAoHh10ACgeHXQAKA0ddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
play-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddMALAB100L4AHXTQ5QcddNBBDx100EEPHXTQ5QcddNC+AB10wAsAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
plus-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAoAB10ACgAHXQAKAAddKC+Ch10oL4KHXQAKAAddAAoAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
power-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAKAAddBAoBB10dCgdHXQ4KCwddCwoOB10LAA4HXQ4ACwddLQAHh104OsLHXRAvgEddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
scissors-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXT0ATgddPwDLh10vIMLHXT06wIddAC+AB10AC4AHXT0CwEddLxDCx10/AMuHXT0ATgddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
sigma-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAFAAddMD/Ax100KsHHXSABwEddAAPAB10AA8AHXSABwEddNCrBx10wP8DHXQAVQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
slash-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAR10AIAHHXQA4AIddAC4AB10AC4AHXSACwAddNACAB10QAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
split-square-horizontal AAAAAABAFShUAeB/KP0LtBUoVB50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB20FShUHuB/KP0LQBUoVAEAAAAAAA
split-square-vertical AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB0QAAAABAAAAAAAqKqqqiqoqqqqKgAAAAAAEAAAAAR0AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
terminal-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQoAAAddLgAAB108AEAHXS4AAAddCwAAB10AP4HHXQAqQIddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
user-square-2 AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXRAvgEddNDrBx104EELHXSwAA4ddLAADh108AAPHXTQlgcddND/Bx109JYfHXR8AD0ddB0AdB20XlW1HuD///8LQFVVVQEAAAAAAA
user-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAvgAddIDrAh100IIHHXTQQQcddMCCAx10QP8BHXQAaQAddAAAAB10kKoGHXT4/y8ddCwAOB20bVV5HuD///8LQFVVVQEAAAAAAA
x-square AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddEAAAR100IIHHXSA6wIddAC+AB10AL4AHXSA6wIddNCCBx10QAABHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
test-tube-2 AAAAAAAAAAAdAAAAAH0AAAAA/wEAAMDHBwAA8AEfAAB8QD8AAB/QFwDAB/QAAPABPQAAfEAPAAAf0AMAwKv6AADw/z8AAHiVDwAALNADAAAs9AAAALg+AAAA4AsAAAAAAAAAAA
align-center AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAAKiqKgAAqKoqAAAAAAAAAAAAAAAAAAAAAAAAAAAAgP///wFAqqqqAQAAAAAAAAAAAAAAAAAAAA
align-right AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAAICqqgoAgKqqCgAAAAAAAAAAAAAAAAAAAAAAAAAAAPz//x8ApKqqCgAAAAAAAAAAAAAAAAAAAA
align-justify AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqqgqgqqqqCgAAAAAAAAAAAAAAAAAAAAAAAAAA9P///x+gqqqqCgAAAAAAAAAAAAAAAAAAAA
text AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqAgCgqqoCAAAAAAAAAAAAAAAAAAAAAAAAAAAA9P//PwCgqqoaAAAAAAAAAAAAAAAAAAAAAA
align-left AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqAgCgqqoCAAAAAAAAAAAAAAAAAAAAAAAAAAAA9P//PwCgqqoaAAAAAAAAAAAAAAAAAAAAAA
letter-text AAAAAAAAAAAAAAAUAAAAAD0AqgoAv0D/H0DnAAAAgNMBAADQ6wMAAOD/BwAAtFULqgogAAmqCgAAAAAAAAAAAAAAAAAAAAAAAAAA9P///x+gqqqqCgAAAAAAAAAAAAAAAAAAAA
text-selection AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQBQVQAAEPz/BwR0pKoBHXQAAAAdAKiqKgAAqKoqAHQAAAAddKRqAB0Q/L8ABABQBQAAdAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
wrap-text AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqqgGgqqr6BwAAAAAPAAAABB0AAAAPHQAAwEcP9P/x/wegquCrAAAAgAsAAAAADgAAAAAAAA
train AAAAAAAAVVVVAID///8C0FZ9lQfgAShAC+ABKEAL4AEoQAvgAShAC+CqvqoL4P///wvgAQBAC+ARAEQL4HEATQvgEQBEC9ABAEAHwP///wNAvqq+AQAtAHgAAA4AsAAAAAAAAA
palmtree AAAAAAAAVAAAAID/BwAA8JYfAAB4AHyqAKxX9P8H/P+/QB9kvvpQPEAL+Po+wAPu/z/QgcsCANDhggMA0LqJAwDAL44DAEALjgMAAACOAwAAAIsDAABA6wIAAED/AQAAABQAAA
alert-triangle AAAAAAAAABQAAAAAvgAAAEDrAQAAwMIDAADgQQsAALQAHgAAOCgsAAAtKHgAAA8o8ACAByjQAcACFMAD4AEAQAu0ABQAHjgAKAAsLAAAADhsVVVVOfT///8fQFVVVQUAAAAAAA
tv-2 AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC0AAAB4LQAAAHgtAAAAeC0AAAB4LQAAAHgtAAAAeC0AAAB4LAAAADi8qqqqPuT///8bAAAAAAAAVFUVAAD8/z8AAFRVFQAAAAAAAA
school-2 AAAAAAAAAL4AAADQ6wcAAPhBLwCkLwD4GrwGAJA+LQC+AHgtQOsBeC1A1wF4LUr/oXgtCmmgeC0AAAB4LQUUUHgtCv+geC1A1wF4LIDXAnhslddWOfT///8fQFVVVQEAAAAAAA
user-check-2 AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/+gIA0AeACwDwAQABJHgAAAA9PAAAXR8sAAD9BxwAAPQBBAAAAAAAAAAAAA
user-cog-2 AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/OlgC0AcA/QfwAYBfL3gAQAcdPABABx0sAIBfLxwAAP0HBAAAWAIAAAAAAA
user-minus-2 AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/+gIA0AeACwDwAQABAHgAAAAAPAAA/T8sAACpKhwAAAAABAAAAAAAAAAAAA
user-plus-2 AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/+gIA0AeASwHwAQDBAngAAMACPAAA/T8sAADpKxwAAMACBAAAwAIAAAAAAA
user-x-2 AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/+gAA0AdAAADwAQAsLHgAALgfPAAA4AcsAADwCxwAAHwuBAAAGBgAAAAAAA
user-2 AAAAAAAAABQAAACA/wIAAOCWCwAAdAAdAAA8ADwAACwAOAAALAA4AAB4AC0AAPBBDwAA0P8HAAD06x8AAG4AuQBACwDgAcADAMAD0AIAgAfQAQBAB9AAAAAHQAAAAAEAAAAAAA
users-2 AAAAAAAAQAUAAAD0b2AAAH358QFAC9DCA4AHgEcHgANARwuAA0BHB0ALwIMDAC7k4QIA/L/gAkC/+oIH0AeACw7wAQAtLXgAAHg8PAAAtDgsAACwNBwAAKAQBAAAAAAAAAAAAA
fork-knife-crossed AAAAAAAAAAAOALQAgAsA+ALgggGsC7DgAiwusLgAPLjwLji04NILLuCC668LgAu+/QIALrgAAAC44AIAAPDCCwAA+OsvAAAuvrgAgAsA4ALgAgCAC7gAAAAuLAAAADgAAAAAAA
fork-knife AAAAAAB0LA6QH3QsDvQedCwOfB10LA4dHXQsDh0ddCwOHh10LA4eHfC+Cx4d0P8CHh0ALAAeHQAsAG0eACwA+B8ALABQHgAsAAAdACwAAB0ALAAAHQAsAAAdACwAAB0AAAAAAA
wallet-2 AAAAAABAVVVVAOD///8CtFVVVQB0AAAAAHT8//8HdKSqqg90AAAAHXQAAAAddAAAAB10AAAAHXQAADgddAAAFB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
wand-2 AAAAAAAAgAfQCwDQD/QuAIAHfThAAkAfPYAD0Ecf9C/02wfQG33+AYBDH30AANBHHwAA9NEHAAB99MECQB995AfQRx/4H/TRB8ACfPQBgAEsfQAAALgfAAAA4AcAAAAAAAAAAA
balloon AAAAAAAAgP8CAADwqg8AAHwAPQAAHWh0AAAO+LEAAA7QsQAADkCwAAAOALAAAC0AeAAAeAAtAADwQQ8AANDrBwAAQL4BAAAAOAAAAAD0CwAAAJAuAAAAADgAAAAAOAAAAAAAAA
cannabis-off AAAAAAAsADwAALgAfQAA4AL/AADgC+aQCvQv0PofsLnQbw7Q4cJCB4CHC9ACQB8u9AHgH7jgC7gB4EIuvBaACz3kfwAuGAAtKLgAAB6+9AIA7v/7CwC+ab4uAAQoEDgAAAAAAA
circle-pile AAAAAAAAABQAAAAAvgAAAEDrAQAAQNcBAAAA/wAAAABpAAAAVAAVAAD9gn8AAJ7DtgAAnsO2AAD9gn8AAFQAFQCQASlABvgH/9AvLEvX4ThsS+vhOfQHvtAfQAAUAAEAAAAAAA
cloud-backup AAAAAAAAUAEAAAD+LwAAwFv5AQDwAdADAHgAQAsAPAAA/wIsAACpDywUEAAtLGz/Ajg4/JsPOHT8BS04APwPOC0AVAU4BAAAADwAAHAAHQAA4JYLAACA/wIAAAAUAAAAAAAAAA
cloud-sync AAAAAAAAUAEAAAD+LwAA0Fv5AQDwAdADAHgAQAsAPAAA/wIsFACpDywsaQAtLPz/Bzg4/EIPOHT8Dy04AKQGBC0AAAAABAAkoCoAAHSgPwAA4JY/AACA/zoAAAAUOAAAAAAAAA
fishing-hook AAAAAAAAAAAAAAAAAAAAAAAAAAAAKAAAAAB+AAA0gLsA4C/gtQC0HrRwADgdPAAA+A8sAACuBiwAgAsALADgAgB4ALgAAPABLgAAgP8LAAAAqQEAAAAAAAAAAAAAAAAAAAAAAA
hd AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQABBXgtSsMveC2K17p4Le7Xsngt7teyeC2K17p4LUrDL3gtAAEFeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
layers-plus AAAAAAAAQL4BAADk6xsAQL8A/gH0BwDQH3wAAAA9vAEAQD7gGwDkGwD+Qb8AGND/BwC8AGkAAOQbAMACQL4BwAIY5BvpK3wALv0/9AcAwAJAvwDBAgDk60cBAEC+AQAAAAAAAA
search-alert AAAAAAAAABUAAADk/wIAAL6VHwCACwA9ANACCrQA4AAO4ACwAA7QAXQADsACdAANwAJ0AADAArAABNAB4AEO8ADABwR4AEBvQL8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
stone AAAAAAAA4G8AAAD8+hsAAN5DvgAASwfQA4AHDkAHwAItAAvgAXgADrAAsAAdeADgAiwsANBvOCwA0Pk7LADgQD94ALAALfACsIAPgB909AIAvXR+AADg/wsAAED/AQAAAAAAAA
toolbox AAAUAAAA0P8HAADwqg8AALAADgAA+apvAICvqvoC4AIAgAu0AAAAHiwAAAA4LGAACThttVVeef3///9/rbqqrnotcAANeC0AAAB4LAAAADhsVVVVOfT///8fQFVVVQEAAAAAAA
database-search AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAddAAAAB20AQAACPRvBVAAdP4v/Qd0QAVfD3QAQAcddABABx30AQBfD9CvGv0vAPk/UDgAAAAAAA
ellipse AAAAAAAAAAAAAAAAAAAAAAAAAAAAkKoGAAD+/78A0BsA5Af0AQBAHzwAAAA8LAAAADgsAAAAODwAAAA89AEAQB/QGwDkBwD+678AAJCqBgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
fishing-rod AAAAAADAvwYAANDqLwAA4AH5AQDgAdAHAOABAB4A4AEAPADgAQC0AOACAOAA4AIA0ALgAQDAA+ARAIAD0HEAkAfQfwD8B0AfAF0HAAAAXQsAAAD8CwAAAJALAAAAAAcAAAAAAA
git-merge-conflict AAAAAAAAAAAAAKCgAAAA4LoAAACAL6gqAIAvqL4A4LoAsACgoACgAAAAAKAAAAoAoAAACgCgAAAKAPAAAAoA/QcACgBfDwAKQAcdAApABx0ACgBfDwAKAP0HAAAAUAAAAAAAAA
globe-off AAAAAAAskP8GALjg/38A4ELr9QHQC8GDB/AuQAcPdLgACx048AIOLCzwCw44vPovpD68+r6gPiyw4AI4OLCACyx04AAvGPDQQb8A0MLD4wJAX+v1CwD9/38uAJD/BjgAAAAAAA
globe-x AAAAAAAAkC8EBAD9Hy0eQF8LuAvQwgPwAvDQAfgLdOAALR44sAAEBCywAAAAvPqqqiq8+qqvPiywAA44OLAADix04AALHfDQQQcP0MLDgwdAX+v1AQD9/38AAJD/BgAAAAAAAA
lens-concave AFBVAQAA/f9/AACuqroAAC0AdAAAOAAsAAB0AB0AALAADgAA4AALAADQQQcAANBBBwAA0EEHAADQQQcAAOAACwAAsAAOAAB0AB0AADgALAAAHQB4AACuqroAAP3/fwAAUFUFAA
lens-convex AAAEAAAAQP8BAADA6wMAAOBBCwAAsAAOAAB0AB0AADgALAAAOAAsAAAsADgAACwAOAAALAA4AAAsADgAADgALAAAOAAsAAB0AB0AALAADgAA4EELAADAqwMAAED/AQAAABQAAA
line-dot-right-horizontal AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUAAAAAD9BwAAAF8PoKrqBx2gquoHHQAAAF8PAAAA/QcAAABQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
message-circle-check AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAABB04AAAOLCwAgAc4LGDgATgs8LkAOCzALwA4OAAGACx0AAAAHXQAAAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-square-check AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AAAB4LQAAAXgtAIAHeC2A4AJ4LdC7AHgtQC8AeC0ACQB4LQAAAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
metronome AAAAAAAAABQAAABA/wEAAMDXAwAA0EEHAADgAIIbALAA4D4AdCjgOAA4KOA+ACwo+BsAHQAuAAAOgAsAAAvQQgBAB7TQAYADKMACwAMAwAPAVlWVA8D///8DAFVVVQAAAAAAAA
mirror-rectangular AFBVBQCA////AtCqqqoH4AEAQAvgAQlAC+BBC00L4NGCSwvgseBCC+ARuEAL4AEuQAvggQtAC+DRAkAL4LEAQAvgEQBAC+ABAEAL4AEAQAvgAQBAC9CqqqoHgP///wIAUFUFAA
mirror-round AAAAAAAAkP8GAAD4qi8AAC4AuABACwHgAcCDA8ID0OGCRwfQUeBBB+ABfEAL0AEeQAfAggeAB4BDAcACQA8A8AEAfQB9AAD0/x8AAEC+AQAAACgAAACkvhoAAPz/PwAAUFUFAA
mouse-left AAAAAAAAfvAGAEDrkB8AgNMBfABA/wDwAABpFNABAAAowAJAASjAAoADKMACgAMAwAKAAwDAAoADAMACgAMAwAKAAwDAAkAHANABAA8A8AAAfQB9AAD0qh8AAJD/BgAAAAAAAA
mouse-right AAAAAAAAkA+9AAD0BusBAD1AxwIADwD/AUAHFGkAgAMoAACAAyhAAYADKMACgAMAwAKAAwDAAoADAMACgAMAwAKAAwDAAkAHANABAA8A8AAAfQB9AAD0qh8AAJD/BgAAAAAAAA
printer-x AFBVBQAA/f9/AACuqroAAAoAoAAACgCgAAAKAKAAUF9V9QX0////H2xVVVU5LAAAAHgtUBUANC39/wAQLa5qAAAsCgAsLLgLALgfoAsA4AcACgDwCwCuGnwuAP1/GBgAUAUAAA
shelving-unit AAAAAADQAAAAB+CqqqoL4P///wvgVVVVC+ABAUAL4OEfQAvgsS5AC+C1KEAL4P++6gvgq6rqC+ABAEAL4AGQQQvgAfhPC+ABeF4L4FV9Xgvg////C+CqqqoL0AAAAAcAAAAAAA
square-arrow-right-enter AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddNABAB0QgAsAHQAALgAdoKp/AB2gqn8AHQAAHgAdEIAHAB100AEAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-right-exit AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAeAB0AAD0AXQAANAHdACp6g90AKnqD3QAANAHdAAA9AF0AAB4AHQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-centerline-dashed-horizontal AAAAAABAFShUAeB/KP0LtBUoVB50AAAAHXQAAAAddAAoAB10ACgAHXQAKAAddAAAAB10AAAAHXQAKAAddAAoAB10ACgAHXQAAAAddAAAAB20FShUHuB/KP0LQBUoVAEAAAAAAA
square-centerline-dashed-vertical AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB0QAAAABAAAAAAAqKCCCiqooIIKKgAAAAAAEAAAAAR0AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
towel-rack AAAAAAAAVFUVAID///8C0PZVlQfQ0QFAB/z/AUA/+OoBQC/g0QFAC+DRAUAL4NEBQAvg0QFAC+DRAUAL4NEBQAvg0QFAC9D7AUALgPoBQAsA0FZVCwDA//8HAABVVQEAAAAAAA
user-key AAAAAAAAQAEAAAD0LwAAAHy5AAAAHuABAAAO0AEAAA7QAQAALeAAAAD4fgAGAOAbAAsAAABAPwBUVUAvgP//RwvgVlVGC7AAANAvdAAA4Dh0AADgOXQAANAfEAAAAAEAAAAAAA
user-round-key AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwEMBAC7kwQIA/L/AH0C/+sIL0AeAwwLwAQDQAngAAPQPPAAAOB0sAAB4HhwAAPALBAAAQAEAAAAAAA
x-line-top AAAAAAAAAAAAAACpqmoAAP7/vwAAVFUVAAAAAAAAAA4AsAAAPQB8AAD0AB8AANDDBwAAQP8BAAAAfQAAAAD/AAAAwNcDAADwQQ8AAHwAPQAAHgC0AAAFAFAAAAAAAAAAAAAAAA
zodiac-aquarius AAAAAAAAAAAAAAAAAAAAAAAAAACAAiiAAtALvuAH8G7ruQ94+MMvLSzwQQ84AAAAAAAAAAAAAMAHfdAD4A+/8Au0rdd6Hjz4gi88GKAACiQAAAAAAAAAAAAAAAAAAAAAAAAAAA
zodiac-aries AAAAAAAAFAAUAED/gv8B0Jfr1gfwAH0AD3QAPAAddAA8AB2wACgADuABKEALwB8o9AMAGShkAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAAAAAAAAAAAA
zodiac-cancer AAAAAAAAAFUAAADk/xsAAL5VvgDAbwDgAOD/AQAA8NADAAB0gAMAAHSAA6QA8NFC/wfQ/4BHDwAawAIdAADAAh0AAMAHDwAAQP8LAAsA+QMAvlW+AADk/xsAAABVAAAAAAAAAA
zodiac-capricorn AAAAAABAAAUAANDnfwAAQL71AAAAPNABAAAs0AIAACzQAgAALNACAAAs0AIAACzQAgAALNACAAAs0P8BACzQ6wMALNBCBwAs0EIHACzQlwcAGPT/AQAAflQAAAAEAAAAAAAAAA
zodiac-gemini AAAAAABAAAAAAdAHANAHgP+q/wEA9P8fAAC0AB4AALQAHgAAtAAeAAC0AB4AALQAHgAAtAAeAAC0AB4AALQAHgAAtAAeAAC0AB4AAPT/HwBA/6r/AdAHANAHQAAAAAEAAAAAAA
zodiac-leo AAAAAAAAABQAAACA/wIAAOCWCwAAdAAdAAA8ADwAACwAOAAALAA4AAB4ACwAALAAHQAA/gEPAMDrQwcA0IGDAwDQgcMCANDCwwIGgP/BQgcAaYDXAwAAAP4BAAAAFAAAAAAAAA
zodiac-libra AAAAAAAAAAAAAAAAVQAAAND/BwAA9FUfAAA8ADwAAB4AtAAADgCwAAAOAKAAAA4AsAAAHQB0AAB8AD0AkPqCrwb0/8P/H0BVAFUBQFVVVQH0////H5CqqqoGAAAAAAAAAAAAAA
zodiac-ophiuchus AAAAAAAAAAAAAAAKAKAAAAoAoAAACgCgAAAOAKAAQP8GoADgrx+gBLQKfOAeAArg+wcACkD6AAAKAKAAAAoAsAAADgCwAAAdAHQAAHwAPQAA9JYfAACQ/wYAAAAUAAAAAAAAAA
zodiac-pisces AAAAAAAAAQBAAIAHANACQAsA4AEAHgC0AAAsADgAADgALAAAdAAdAAB0AB0AkP6qvwaQ/qq/BgB0AB0AAHQAHQAAOAAsAAAsADgAAB4AtABACwDgAYAHANACAAEAQAAAAAAAAA
zodiac-sagittarius AAAAAAAAAABVBQAAQP8fAAAA1R8AAADgHwAAALgdAEAALh0A0IILHQCA6wIEAAC+AAAAAL4AAACA6wIAAOCCBwAAuAABAAAuAAAAgAsAAADgAgAAALQAAAAAEAAAAAAAAAAAAA
zodiac-scorpio AAAAAAAQFBAAAPj+/gEA0NvbAwCAg0cHAICDRwcAgINHBwCAg0cHAICDRwcAgINHBwCAg0cHAICDRwcAgINHRwGAg0fHB4CDR0cfgIMD/z9AQQKoLwAAAEALAAAAwAIAAAAAAA
zodiac-taurus AAAAAAAAAAAAAAAKAKAAAA4AsAAAHQB0AAB8AD0AAPSWHwAA0P8HAAD0lh8AAHwAPQAAHQB0AAAOALAAAA4AsAAADgCwAAAdAHQAAHwAPQAA9JYfAACQ/wYAAAAUAAAAAAAAAA
zodiac-virgo AAAAAAAQUFAAAPT6+wcAkG9vDwAADw4OAAAKDh4AAAoOXgAACg7+BwAKDm4PAAoOHh0ACg4eHQAKDh4dAAoOHh0ACg4eHQAKDh0eAAoOfAsABQX4CwAAAP0fAAAAFAUAAAAAAA
cctv-off AAAAAAAsAAAAALgAAAAA4AIAAADgCxAAALQuuAEAOLjgGwAs/AJ+ACyEC3QAeAAu+ArwB7igLkB/4AIdAPSHCw4Y8L8vAC109LoA/T8A4AK9CgCACxwAAAAuBAAAADgAAAAAAA
road AAAAAAAAUFUFAAD9/38AAF59tQAACyjgAEAHANABgAMAwALAAyjAA9ACKIAD0AEoQAfgACgAC7AAAAAOdAAAAB04ABQALDwAKAA8LAAoADhsVX1VOfT///8fQFVVVQUAAAAAAA
line-style AAAAAAAAAAAAAAAAAAAAoAFpgAr0A37AHwAAAAAAAAAAAAAAAAAAAAAAAAAAoKoAqgqgqgCqCgAAAAAAAAAAAAAAAAAAAAAAAAAA9P///x+gqqqqCgAAAAAAAAAAAAAAAAAAAA
shield-cog-corner AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEAQAvgAQBAC+ABAAAH4AEAAADgAQAAANABAO0C0AFA/gfAAsBLL4AHgAMOQA/ABx4AfYCvHwD0B/0DAIAPSAEAAAAAAA
shield-cog AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AHrQAvgUf9GC+Dhh08L4NFBRwvg4UJLC9Dh60sH0AH/QQfAApaAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
sport-shoe AAAAAAAAAIALAAAAwH8AAADQ9gIAANDBCwBA+uAuAOBvuDgAsAEtPAB0QAsfAHQAgQcAdADgAQA4ALgAACwALgAAHoALAOAL4IIquAK4gCosAC0AALyqr2oA9P//vwBAVVUVAA
beef-off AAAAAAAsQP8GALjQqy8A4EIAeACAC6jgAAAu+NICAL+AxwNA50LHC4CDC9EP4AIu4B60ALigHSwA4AIdLADQCw4sQL4uAPj+G7gA8GoA/QLgAZCfC8Cr/gIuQP8bADgAAAAAAA
radio-off AAAAAAAsAAAAALgAAAAA4AIAgAHQCwCAB/AuAAQPdLwALR04/QJ4LCyOC7A4LE4vsDgsTr+gOCwO/wI4OC2UCyx0eAAuGPAQALgA0AIA4AJAAgCACwAAAAAuAAAAADgAAAAAAA
map-pin-search AAAAAAAAkP8GAAD4qi8AAC4AuABACwDgAcADvsAD0IHrQgfQ0YJHB+DRQUcL0MGCQwfAQv8BAIADaVAAQAsA/QcAHgBfDwA8QAcdAPRABx0A0AJfDwBAH/0vAAA9UDgAAAAAAA
bookmark-off AAAAAAAsQFUVALjg//8A4EJV1QKACwDAAoAvAMACgLsAwAKA4wLAAoCDC8ACgAMuwAKAA7jAAoAD4IIBgAOACwCAAwAuAIADabgAgJP/5gKA+4LvC0AvAPgvAAUAUDgAAAAAAA
square-dashed-text AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQBQVQAAEPz/BwR0pKoBHXQAAAAdAKiqKgAAqKoqAHQAAAAddKRqAB0Q/L8ABABQBQAAdAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
timeline AABQFQAAgP//B0DgqqoH0PAAQAsA0KvqBwBAqqoC0AAAAABAAKmqAQDA//8HkPBVVQuQ8FVVCwDA//8HQACpqgHQAAAAAABAqqoCANCr6gfQ8ABAC0DgqqoHAID//wMAAFBVAA
heart-x AAAAAAAAAAAAAABVAFUAgP/X/wLwVv+VD3gAKAAtLAAAADgsAAAANCwAAAAAPAAABQR0AABfD+ABAP0HwAcA9AEAHwD9BwB8AF8PAOABBQUAgFsAAAAAvgAAAAAUAAAAAAAAAA
layers-minus AAAAAAAAQL4BAADk6xsAQL8A/gH0BwDQH3wAAAA9vAEAQD7gGwDkGwD+Qb8AGND/ByS8AGkAPOQbAAAYQL4BAAAY5BupKnwALv0/9AcAAABAvwABAADk6wcAAEC+AQAAAAAAAA
bell-check AAAAAAAAgP8CAADwqg8AAHwALQAAHQAUCQAOAEAPAApA1wcACwD+AQALAHgAQAsAAACABwBAAdACAIAH8AAAAA/0qqqqH+D///8LAAAAAAAAAEEAAABA6wEAAAC+AAAAAAAAAA
astroid AAAAAAAAAH0AAAAAvgAAAADrAAAAQNcBAADAwwMAAPBBDwAAfQB9AOQfAPQbvAEAQD68AQBAPuQfAPQbAH0AfQAA8EEPAADAwwMAAEDXAQAAAOsAAAAAvgAAAAB9AAAAAAAAAA
folder-bookmark AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Avfo+LQAooDgtACigeC0AKKB4LQBopngtAPi/eC0AuLl4LQAUUHgtAAAAeCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
waves-horizontal AAAAAAAAAAAAAABQAUAFGPgv9C/8b/l/OaAGkAoAAAAAAAAAAAAAAACQBpAGGPkv+D/8L/hvJJAGkAYAAAAAAAAAAAAAAACQBpAKbP1v+T/4H/gvJFABQAUAAAAAAAAAAAAAAA
waves-vertical AAAAAACAAzjAAkALdIAHAAuwQAcAC7RAB4AHeMAD0AIt4AHQAQ7gANABDuAAwAIt0AJAB3iAAwALsEAHAAuwQAdAC3iAB8ADLdAC0AEe4ADQAQ7gANACHeABgAMswAIAAAAAAA
repeat-off AAAAAAAsAAB4ALgAAPQB4AIA0AeAC6jqD9AvqOoP8LkA0Ad04AL0AXSAC3gAdAAuAAAAALgAHQAt4AIdQB+ACx3QBwAuBPCrqr4A8Kuq+gLQBwCAC0AfAAAuAC0AADgAAAAAAA
blender AFBVVQDQ////ArC+qr4BdCgAOAB0OAAsAHQ44C8AdHi9LgB0+B8sALB0AR0AUHQAHQAAdFUeAAD8/y8AAK6qugAACwDgAAALKOAAQAco0AFABwDQAYCrquoCQP///wEAUFUFAA
broccoli AAAAAAAAUP0GAAD+r18AgFsC/QPQAgBUB9ARAEAH0HUAQB/APgAALUAvgAE4AH3AAjgA/cMDPECfghse0APgLx30ALwAHTwA/wAOLMDXlgt48EH/AvR+AFQAkB8AAAAAAAAAAA
sticky-note-check AAAAAABAVVUBAOD//x8AtFWVvwB0AEDnAnQAQIcHdABAWw90AAD/H3QAAFQedAAAAB10AAAAHXQAAAAIdAAAAAB0AAAACHQAAAAfdABAxwe0VQX/AeD/H3wAQFUFEAAAAAAAAA
sticky-note-minus AAAAAABAVVUBAOD//x8AtFWVvwB0AEDnAnQAQIcHdABAWw90AAD/H3QAAFQedAAAAB10AAAAHXQAAAAddAAAAAR0AAAAAHQAAKoKdAAAqgq0VRUAAOD/PwAAQFUVAAAAAAAAAA
sticky-note-off AAAAAAAsQFUBALjg/x8A9EKVvwD0C0DnAnQuQIcHdLhAWw904AL/H3SAC1QedAAuAB10ALgAHXQA4AIddACACx10AAAuCHQAALgAdAAA4AK0VVXVC+D///8vQFVVVTkAAAAAAA
sticky-note-plus AAAAAABAVVUBAOD//x8AtFWVvwB0AEDnAnQAQIcHdABAWw90AAD/H3QAAFQedAAAAB10AAAAHXQAAAAAdAAAoAB0AACgAHQAAPoKdAAA+gq0VRWgAOD/P6AAQFUVAAAAAAAAAA
sticky-note-x AAAAAABAVVUBAOD//x8AtFWVvwB0AEDnAnQAQIcHdABAWw90AAD/H3QAAFQedAAAAB10AAAACHQAAAAAdAAABAR0AAAtHnQAAPgHdAAA8AK0VQW4C+D/Lx0eQFUFBAQAAAAAAA
sticky-notes AABQAQAA0P9/AADwqv4BAHAA3gcAAABeHwBVAF499P8f/T+8qn+kei2A9wF4LYDXB3gtgFcPeC1A/w94LQCpHj0tAAAeHy0AAB4ALQAAHgAtAAAeALyqqg8A9P//BwBAVVUAAA
globe-check AAAAAAAAkC8AAAD9HwAEQF8LAB7QwgOGC/DQAe8CdOAAvQA4sAAUACywAAAAvPqqqiq8+qqvPiywAA44OLAADix04AALHfDQQQcP0MLDgwdAX+v1AQD9/38AAJD/BgAAAAAAAA
parasol AAAAAAAAgP8bAAD0q/4BAG4A0AdACwBAD9ACAIAP4AEA9AKwAEB/AHQA4AcAdAC+AAB00PsAAHT50QIA8B+ABwDQAgALAAAAAB4AAAAAPABQVVW5BfT///8fUFVVVQUAAAAAAA
play-off AAAAAAAsAAAAALgAAAAA4EILAACAC34AAIAv9AYAgLuALwCA4wL4AYCDC5ALgAMuAB6AA7gAHoAD4EILgAOACwGAA4AvAIAD9LoAgEN+4AKA5wuACwC/AQAuABQAADgAAAAAAA
webcam-off AAAAAAAskP8GALjgqi8A4AIAuACACwDgAcAvsMAD0LngQgfQ4YJHB+DRC0EL0MEvQAfAQr+AA4AD6YICQA+ACwAAfQAvAAD0/78AAEC+4QIAACiACwCkvhouAPz/PzgAUFUFAA
ad AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LRAABXgt/cEveC2e07p4LYrTsngt/teyeC3u17p4LUrDL3gtAAEFeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
eye-dashed AAAAAAAAAAAAAAAAAAAAAABpAAAAGL4kAEAfAPQBQAcU0AEAQP8BACjA1wMoLNBBBzgs0EEHOCjA1wMoAED/AQBABxTQAUAfAPQBABi+JAAAAGkAAAAAAAAAAAAAAAAAAAAAAA
list-sort-ascending AAAAAAAAAAAAAAAAAAAAoKoAAAD0/wEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqAgCgqqoCAAAAAAAAAAAAAAAAAAAAAAAAAAAA9P///x+gqqqqCgAAAAAAAAAAAAAAAAAAAA
list-sort-descending AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqAgCgqqoCAAAAAAAAAAAAAAAAAAAAAAAAAAAA9P8BAACgqgAAAAAAAAAAAAAAAAAAAAAAAA
podium AAAEAAAAAC4AAAAALQAAAAAoAAAAACgAAAAAKAAAAAAAAAAAQKoBAADQ/wcAANBVBwAA1UEHAPD/QQcAtOpBqwZ00EH/H3TQQVcddNBBBx205ZZbHvD///8PQFVVVQEAAAAAAA
save-pen AAAAAABAVVUBAOD//x8AtG1VeQB0LADgAnRsVYAHdPj/Bw50kKoBHXQAAAAEdAAAAAB09L+AG3S8avA+dCwAfDh0LAAfPHQswAcfdCzQwQe0beD0AeD/8X8AQFXgGwAAAAAAAA
save-plus AAAAAABAVVUBAOD//x8AtG1VeQB0LADgAnRsVYAHdPj/Bw50kKoBHXQAAAAddAAAAB109P8PCHS8qgoAdCwAQAF0LADAAnQsAMACdCwA/T+0bRXpK+D/f8ACQFUVwAIAAAAAAA
star-check AAAAAAAAADwAAAAAvgAAAADrAAAAgNcCAADQggcAlP5Bvxb8awDpP3wAAAA98AEAQA/ABwDAAwAPAAAAAB0AAAQADgAAHgAOBIYLAIsP7wIA/wa9AABvABQAAAUAAAAAAAAAAA
star-minus AAAAAAAAADwAAAAAvgAAAADrAAAAgNcCAADQggcAlP5Bvxb8awDpP3wAAAA98AEAQA/ABwDQAwAPAPAAAB0AEAAADgAAAAAOBKoKAIsPqgoA/wYAAABvAAAAAAUAAAAAAAAAAA
star-plus AAAAAAAAADwAAAAAvgAAAADrAAAAgNcCAADQggcAlP5Bvxb8awDpP3wAAAA98AEAAA/ABwAAAQAPAAAAAB0AoAAADgCgAAAOBPoKAIsP+goA/wagAABvAKAAAAUAAAAAAAAAAA
star-x AAAAAAAAADwAAAAAvgAAAADrAAAAgNcCAADQggcAlP5Bvxb8awDpP3wAAAA98AEAAA/ABwAAAQAPAAAAAB0ACgoADgCuCwAOFPgCAIsv+AIA/wauCwBvAAoKAAUAAAAAAAAAAA
wrench-off AAAAAAAsANB/ALgA+LoA4AIufQCAC0ofGQAugEc/ALiA2zsA4AL+OQCAC2g8ANAvAB4A9LmACwB99IICQB+9CwDQRx8uAPTRB7gAfPQB4AIsfQCAC7wfAAAu9AcAADgAAAAAAA
banknote-check AAAAAAAAAAAAAAAAAAAAAAAAAACgqqqqCviqqqovLAAAADgtABQAeC0A/wB4LUrXoXgtStehOC0A/wAQLQAUAAAsAAAAJLiqGgA9oKoaXR8AAAD9BwAAAPQBAAAAAAAAAAAAAA
clock-arrow-left AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAB4ADgsAPgBOCwAkAE4OAAAtBB0AAB9APAAAL8K0AIAvwpAHwB9AAD9arQAAJC/AAAAAAAAAA
clock-arrow-right AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAB4ADgsAPgCOCwAkAIkOAAA4AF0AADQB/AAAOoP0AIA6g9AHwDQBwD9quABAJD/AQAAAAAAAA
pencil-sparkles AAAAAAAA0AHgCwDwA7wukNABHzjgAMAPOPwL8D4t+AZ89A/QAB/gA0DAB/QAAPABPQAAfEAPAAAf0AMBwAf0AAfgAT2QL7RAD+A/dNADAAs4+QAABvwvAAAAvAUAAAAAAAAAAA
save-check AAAAAABAVVUBAOD//x8AtG1VeQB0LADgAnRsVYAHdPj/Bw50kKoBHXQAAAAddAAAAB109P8fHXS8qj4IdCwAOAB0LAAQJHQsAAA9dCwAXR+0bRX9B+D/f/QBQFUVAAAAAAAAAA
summary AAAAAAAAAAAAABCkqgEAdPz/BwB0UFUAAHQAAAAAdFRVVQB0/P//AnRUVVUAdAAAAAB0UBUAAHT8/wEAdKRqUAB0AADgAXQAAMAH8P///x+AqqrqDwAAANADAAAA4AAAAAAAAA
tag-plus AFUBAAD0/y8AALyq+gAALQDQAwAtAEAPAC14AC0ALXwAAAAtFABAAS0AAMACLAAAwAJ4AAD9P/ABAOkrwAcAwAIAHwDAAgB8AAAAAPABFAAAwAceAAAArwsAAAD4AgAAAAAAAA
tag-x AFUBAAD0/y8AALyq+gAALQDQAwAtAEAPAC14AC0ALXwAAAAtFAAAAC0AACwsLAAAuB94AADgB/ABAPALwAcAfC4AHwAYGAB8AAAAAPABFAAAwAceAAAArwsAAAD4AgAAAAAAAA
user-round-arrow-left AAAAAAAAQAUAAAD0bwAAAH35AQBAC9ACAIAHgAcAgANABwCAA0AHAEALwAMAAC7kAQAA/L8AAEC/+gIA0AeAQgHwAQDgAngAALgAPAAA/T8sAAD9KhwAAPQBBAAA0AIAAAAAAA
bone-fracture AAAAAAAAAEC/AAAQwOsBALDAwgcA4MGCLwCA0AI40AL0ATiAC/ilPgAB5P8fAJCBHwAA9EIGAPT/GwAAvFov4AIsQB+AByyABwIA+IJDCwDQgwMOAEDrAwQAAP4BAAAAAAAAAA
database-arrow-down AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAddAAAAB20AQAAHfRvVQEEdP7/RwF0QFXBAnQAAMACdAAA3Tb0AQD9L9CvavQLAPm/0AIAAAAAAA
database-arrow-up AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAddAAAAB20AQAAHfRvVQEEdP7/QgF0QFXgB3QAAPgfdAAA7T/0AQDJJtCvasACAPm/wAIAAAAAAA
database-check AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAddAAAAB20AQBAHvRvVfkLdPr/vwF0QFUBJHQAAAA9dAAAXR/0AQD9B9CvavQBAPm/AAAAAAAAAA
database-minus AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAddAAAAB20AQBAHvRvVfkfdPr/vx10QFUBBHQAAAAAdAAA/T/0AQCpKtCvagAAAPm/AAAAAAAAAA
database-plus AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAddAAAAB20AQAAHfRvVQEEdP7/RwF0QFXBAnQAAMACdAAA/T/0AQDpK9CvasACAPm/wAIAAAAAAA
database-x AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAddAAAAB20AQAAHvRvVYALdP7/AAB0QFUkJHQAALg9dAAA4B/wAQDQC9CvavQuAPm/eDgAAAAAAA
phi AAAAAAAAACgAAAAAKAAAAAB9AQAA4P8LAAC4aS4AAB4otABACyjgAUAHKNABgAMowAKAAyjAAkAHKNABAAso4AAAHii0AAC4aS4AAOD/CwAAQH0AAAAAKAAAAAAoAAAAAAAAAA
paper-bag AAAAAAAAVFVVAAD///8HgOdWVQvAwwIAHtCL//8f4A6p6gewLQDAA3Q4AEAHdHQAAA90tAAAHnS0AAAddLQAAB10tAAAHXS0AAAddLQAAB20tVVVHuD///8LQFVVVQEAAAAAAA
circle-euro AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdED/AR040OsHLCzwAAI4LPgqADgs+CoAOCzwAAI4ONDrByx0QP8BHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
scan-box AAAAAABABQBQAeAvAPgLtAUAUB50ABQAHXRA/wEdIODXCwgA+AAvAAD8lj8AAGz/OQAALDw4AAAsKDgAALgoLgAg4P8LCHRA/wEddAAUAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
server-plus AFVVVQD0////H7yqqqo+LAAAAHgtCgAAeC0KAAAkLQAAQAC8qhrAAvT/f8ACQFUF6SsAVQXpK/T/P8ACvKoawAIsAABAAC0KAAAkLQoAAHgtAAAAeLyqqqo+9P///x9AVVVVAQ
shield-keyhole AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEUQAvgAb5AC+BB60EL4EHXQQvgAf9AC9ABfUAH0AEoQAfAAiiAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
layout-freeform AAAAAABAVQAAAPD/A6kGtJXD/w90gNdWHXSA1wIddIDXAh20qtMCHfD/wqseABWA/wsAVAAAAMD/CwAA0KoPAADgAQ4AAOABDgAA4AEOAADgVQ4AAND/CwAAAFUBAAAAAAAAAA
mic-audio-lines AAAAAAAAAAEAAABAAwAAAICHUQAASsOhAAAKQaAAAAoUoAAECr6gEBxK66E0LYrXongsiteieBiK16IkAErXoQAASv+hAAAKfaAAAAAooAAAQH0BAADQ/wcAAEBVAQAAAAAAAA
mic-signal AAAAAAAAGQBkAEAfAPQB0AcA0Afw0UFHD3S4AC4dOC0UeCwsHr60OCxO67E4HIrXojQAgNcCAACA1wIAAEDXAQAAQP8BAAAAfQAAAAAoAAAAQH0BAADQ/wcAAEBVAQAAAAAAAA
mosque AAAAAACABzgAAOAPOAUAsB24DwB0LOAHAHQs0AIAtC35HwD0r6/+ALT9AtADdLwAQAt0/P//H3S8qqoedCwAAB10LJABHXQs9AsddCw4Dh10LCgeHbC+vq4O0P///wcAVFUVAA
rotate-ccw-clock AAAAAAAQAFUAAHTg/wsAdL2VfgC0HwD0AfQHKNAD9H8oQAuQGigADgAAKAAdIAB4AB10APgCHXQAkA8dsAAABQ7gAQBAC8AHANADQB8A9AEAvZV+AADg/wsAAABVAAAAAAAAAA
rotate-cw-fading-clock AAAAAAAAAFUABADg/wsdAL1Wfh1AHwD0HsADKNAf4AEo/R+wACikBrQAKAAAdAB4AAh0APgCHXQAkA8dsAAABQTgAQAAAMADANACQB8A8AEAPVBgAAAQ+AEAAABQAAAAAAAAAA
scan-square AAAAAABABQBQAeAvAPgLtAUAUB50AAAAHXQAVQAdIOD/CwgAsKoOAAC0AB4AALQAHgAAtAAeAAC0AB4AALCqDgAg4P8LCHQAVQAddAAAAB20BQBQHuAvAPgLQAUAUAEAAAAAAA
square-off AAAAAAAsQFVVAbjg//8L9EJVVR70CwAAHXQuAAAddLgAAB104AIAHXSACwAddAAuAB10ALgAHXQA4AIddACACx10AAAuCHQAALgAdAAA4AK0VVXVC+D///8vQFVVVTkAAAAAAA
user-shield AAAAAAAAUAEAAAD4CwAAAG8+AABAB3QAAIADsAAAgAOwAABAC3gAAAC+LwAAAPQHoAAAAED+GwBVwVs+0P/TAni0VdECeDwAwAI4LADAAjgtAIAHLRwAAK8PBAAA+AIAAAAAAA
layer-arrow-down AAAAAAAAAAAAAAAAAAAAAABpAAAAkP8GAAD9gn8A0B8A9Af8ARRAP3wAKAA9+AYokC+ALyj4AgAoKCgAAAAoAAAAgCgCAADQ/wcAAED/AQAAAH0AAAAAFAAAAAAAAAAAAAAAAA
layer-arrow-up AAAAAAAAAAAAAAAAFAAAAAB9AAAAQP8BAADQ/wcAAIAoAgAAACgAAAAoKCgAgC8o+AL4BiiQL3wAKAA9/AEUQD/QHwD0BwD9gn8AAJD/BgAAAGkAAAAAAAAAAAAAAAAAAAAAAA
layers-arrow-down AAAAAAAAQL4BAADk6xsAQL8A/gH0BwDQH3wAKAA9vAEoQD7gGyjkGwB+KL0AGBAoBCS8ACgAPuQLKOAbQD4ovAEAFCgUAAAAKAAAANBpBwAAwP8DAAAA/wAAAAA8AAAAAAAAAA
layers-arrow-up AAAAAAAAADwAAAAA/wAAAMD/AwAA0GkHAAAAKAAAABQoFABAPii8AeQLKOAbvAAoAD68ACgAPuQbAOQbQL5BvgEY5OsbJHwAvgA99AcA0B9AvwD+AQDk6xsAAEC+AQAAAAAAAA
audio-lines-x AAAAAAAAAAEAAABAAwAAAIAHUAAAigegAACKB6AAAIrHoQAEiteiEByK16I0LYrXongsiteieBiKx1IkAIqHAQAAigckJACKB7g9AIAH4B8AgAfQCwBAA/QuAAABeDgAAAAAAA
broom-sparkles AAAAAAAAAA4AOEBALwAu0AAOgAv4CwDgAvgLALgA0AAFLgBAgL8LAAD49gIAQP/RAwDk10cHALxAnwcBLBT9Age0LvSQL+ALtOA/gAs8AAsALh4ABgC4CwAAANAHAAAAAAAAAA
broom AAAAAAAAAAAAOAAAAAAuAAAAgAsAAADgAgAAALgAAAAFLgAAgL8LAAD49gIAQP/RAwDk10cHALxAnwcALBT9AgC0LvQAAOALtAAAgAs8AAAALh4AAAC4CwAAANAHAAAAAAAAAA
face-angry AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04VAAVLCz8gj84LNDDBzgsgAACOCwAAAA4OABVACx0gP8CHfDQlgcP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
face-expressionless AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04kEEGLCzwww84LEAAATgsAAAAOCwAAAA4OJCqBix08P8PHfBAVQEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
face-grinning AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040EEHLCzQQQc4LAAAADgsQFUFOCz4/y84OLiqLix09EEfHfDQ/wcP0EKqgQdAHwD0AQD9qn8AAJD/BgAAAAAAAA
face-neutral AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040EEHLCzQQQc4LAAAADgsAAAAOCwAAAA4OJCqBix08P8PHfBAVQEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
face-slightly-frowning AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040EEHLCzQQQc4LAAAADgsAAAAOCwAFAA4OID/Aix00JYHHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
face-slightly-smiling-plus AAAAAAAAkL/AAgD9asACQB8A6SvQAgD9P/AAAMACdEAAwQI40EFHASzQQQckLAAAADgsAAAAOCwQAAQ4OLQAHix04OsLHfBAvgEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
face-slightly-smiling AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdEAAAR040EEHLCzQQQc4LAAAADgsAAAAOCwQAAQ4OLQAHix04OsLHfBAvgEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
shield-lock AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEAQAvgAQBAC+ABAAAH4AEAAADgAQC9ANABAO8B0AFAxwLAApDrB4AH8P8fAB+wAB0AvbAAHQDg8aoeAADg/w8AAABVAA
angle AAAAAAAQAAAAAHQAAAAAdAAAAAB0AAAAAHQAAAAAdAAAAAB0AAAAALQBAAAA9G8AAAB0+QEAAHTQBwAAdAAfAAB0AC0AAHQAOAAAdAB0AAC0VbVVBeD///8fQFVVVQUAAAAAAA
eject AAAAAAAAABQAAAAAvgAAAIDrAgAA4IILAAC4AC4AAC4AuACACwDgAtACAIALtAAAAB70////H5CqqqoGAAAAAACQqqqqBvT///8fdAAAAB20VVVVHvD///8PQFVVVQEAAAAAAA
mail-badge AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4/QEAADTtCwAAEC1+AJAGLfQG+B8tgC8tPC0AGB04LQAAHTgtAAC8LiwAAPgfbFUFLCz4/z9sLJCqGv0/AAAAfT4AAAAAAA
car-battery AAAAAAAAAAAAAAAAAAAAAAUAUAAACgCgAOT///8bvKqqqj4sAAAAOC0AAAl4LQAADngt/sO/eC2pgm94LQAADXgtAAAEeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
square-text AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXRQVQAddPz/Bx10pKoBHXQAAAAddKiqKh10qKoqHXQAAAAddKRqAB10/L8AHXRQBQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
audio-lines-off AAAAAAAsAAEAALhAAwAA4EIDUACACwGgAAAvAKAAAL7AoQAE6oKhEByKC6A0LYovoHgsirugeBiK5wIkAIrHCwAAikcuAACKB7gAAIAH4AIAgAeACwBAAwAuAAABADgAAAAAAA
list-clock AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAABVAAAAgP8HoGrgVh+garQULQAAODg4AAA4eDgAADikOAAAtAAt9L/gVh+gaoD/BwAAAFUAAAAAAAAAAAAAAA
midi-port AAAAAAAAkP8GAAD9qn8AQO9B+wHQ0uuHB/CAqgIPdAAAAB04AAAALCwAAAA4LAoAoDgsCgCgOCwAAAA4OBAABCx0cAANHfAAKAAP0AIogAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
mop-sparkles AAAAAAAA0AEAOADwAwAukNABgAvgAADgAvwLALgA+AYALgDQAIULAEDA7wIAAPC5AACAv+ABB+D70kEbeID74D8sAH5AGywA+AIHLBjQBwB4LMADAPC++gEAgP9vAAAAUAAAAA
mop AAAAAAAAAAAAOAAAAAAuAAAAgAsAAADgAgAAALgAAAAALgAAAIULAADA7wIAAPC5AACAv+ABAPD60gEAeID7AAAsAH4AACwA+AIALBjQBwB4LMADAPC++gEAgP9vAAAAVAAAAA
square-dimensions AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXT8LwAddLwaAB10LAAAHXQsAAAddCwAJB10GAA4HXQAADgddAAAOB10AKQ+HXQA+D8ddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
usb-c-port AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABUVQUA0P///wf0qqqqHzwAAAA8LKqqqjgsqqqqODwAAAA89Kqqqh/Q////BwAAVQUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
mail-clock AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4/QEAAH/tCwBAei1+AAAkLfQCqgEtQNH/Cy0A8AEeLQB4JDwtADg4OCwAOLg4bBU4UDj4v7QALZBq4KsLAABA/wIAAAAAAA
galaxy AAAAAAAABAAAAAAsgL4BAAT46wcAAP5CD9CArx8d8OACLSy0tAA4OHg4KHQ4OCy+dDgsHb44LCwdKCwtLCwAHh44eIALD3Tw+gIH8IG/AADQ6y8QAEC+AjgAAAAAEAAAAAAAAA
robot-arm AAAAAAAAAAAEAAAAAH4AQBpA+wbAP4BHB9D1/wIA0LrqAwHAf0CXB4C3AP8CgOMALQCA0wEAAIDDAgAAgIMDAACAQwcAAIADCwAAgAMeAACQV20AAPD//wAAUFVVAAAAAAAAAA
ship-cargo AAAAAAAAACgAAACpvmoAwP///wPAVlWVA8ACAIADwC8A+AMAOQBsAAA4ACwAoL6qvgr0qr6qH3QAKAAdsAAoAA6wAAAADuAAAAAL0OIL4B/sv369Pvgf9B8QQAFAAQAAAAAAAA
trailer AAAAAAAAAAAAAAAAAAAAAAAAAACgqqoqALiqqn4ALAAAsAAtBUGgAC1Kw6EALUrTogAtAMGiAC0QgKEQLP0BoDS8n6v6PuSP//8vAP0CAAAAZAAAAAAAAAAAAAAAAAAAAAAAAA
credit-card-check AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHitqqqqev3///9/bVVVVTUtBAAAAC1+AAAQLRkAADgtAAAJHiwAAK0L+P8/+AKQqipQAAAAAAAAAAAAAAAAAAAAAA
credit-card-minus AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHitqqqqev3///9/bVVVVXktBAAAeC1+AAAkLRkAAAAtAACpKiwAAP0/+P8/AACQqioAAAAAAAAAAAAAAAAAAAAAAA
credit-card-x AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHitqqqqev3///8/bVVVVRUtBAAAAC1+ABgYLRkAfC4tAADwCywAAOAH+P8/uB+QqiosLAAAAAAAAAAAAAAAAAAAAA
message-circle-dashed-check AAAAAAAAQP8BAAAJqmAAQA8A8AHQAgCAB+AAAAALAAAABAAEAAAOECwAgAc4LGDgATgs8LkAOCzALwA4BAAGABAAAAAAAHQAAAALOAAAgAcsAADwAawPqmAA+Eb/AQAAAAAAAA
playing-card AFBVBQAA/v+/AECrquoBgAMAwAKAAwDAAoADAMACgAN9wAKAA//AAoCD18ICgNOCxwKA04LHAoCD18ICgAP/wAKAA33AAoADAMACgAMAwAKAAwDAAkCrquoBAP7/vwAAUFUFAA
playing-cards-fan AABUAQAA0P8vAADwqroAkL4AoAD4u0ChACy04L8ALLS0+QYstDyALzi0LQA4OLQOADh0tAsALHTwBwAdsPACAA/g4AFAB+DgAIAD0P8C0AJAmm/gAAAA+boAAACAPwAAAAAAAA
playing-cards AABVFQAA9P//BwC4qqoOACwAAB1ALgAAHeQvAAAdvCzgAx0sLPQLHTwsPB4ddCwePB2wLB48HeAtPB4dwC60Cx2AL+ADHUAvAAAdAC4AAB0ALQAAHQC8qqoOAPT//wcAAFUVAA
robot-vacuum AAAAAACAk//GAoD/qv8C6B8A9Cv8AgCAP/BAvgEPdODrCx04tAAeLCw4ACw4LCwoODgsGCgkOCwAAAA4OAAAACx0AGkAHfAAfgAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
credit-card-plus AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHitqqqqev3///9/bVVVVTktBAAAEC1+AMACLRkAwAItAADpKywAAP0/+P8/wAKQqirAAgAAAEABAAAAAAAAAAAAAA
vector-polygon AAAAAAAAQC8AAADAegAAANCxAAAAwP9bCgDgWv4/ALQA8DgAPADgPpAfAMAf+AsA0AEsCwDgAGwPALQA9L8AOABA5AYsAABArx8AAAD4LwAAALA4AAAA4C4AAADQHwAAAAAAAA
whistle AAAAAAAAAAAAAAAAAAAAAAAAAAAAqKqqGkD/r6o+4IYHAHi0gAepOjhAA/8vLAAAXgEsAAAOACwAAA4ALAAADgB4AEALAPAB0AMA0Fv5AQBA/m8AAACUBQAAAAAAAAAAAAAAAA
mail-pen AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAB4/QEAQH/tCwDgey1+AL00LfSWHxAtgP8CAC0AaNAfLQAA9D4tAAB9OCwAAB89bFWARx/4/4fTB5Cqwf8BAADAGwAAAAAAAA
bridge AAAAAAAAAAAAAAAFAFAAAAoAoAAACgCgAAAPAPAAgC8A+ALg/6r/C3ia/6YtHIrXojQAiteiAACK16IApK/r+hr8////P1BfVfUFAAoAoAAACgCgAAAFAFAAAAAAAAAAAAAAAA
can AAAAAABAagAAAMD/GwAAwEP+AQBAH5AfAAC9AL0AQP4H4APgr39AC7QB9Gse9BZA/h+0////HnSUqhYddAAAAB10gKoCHXTA/wMdtAAAAB7ga1XpC0D+/78BAEBVAQAAAAAAAA
lighthouse AAAAAAAAACgAAFBA/wEF8MHXQw+A0EEHAgDw/w8AFOCqCxR80EEHPRTgqgsUAPD/DwCA4IALAvDh+EsPUPBvDgUA8AcOAAC0kB8AAHT4HgAAuC8sAAD9q34AQP///wEAVFUVAA
shopping-cart-minus AAAAAAD8AAAAAOQBAAAAwKoaqSrA/y/9P4ADAAAAgAMAAABABwAAKEAHAAAsAAsAAB0AX1VVHgD+//8LAK2qqgEAHQAAAAC8qqoBAP2r/wcAjgNdBwDuA60HAPgB+AIAAAAAAA
shopping-cart-plus AAAAAAD8AADAAuQBAMACwKoa6SvA/y/9P4ADAMACgAMAwAJABwBAAUAHAAAEAAsAAB0AX1VVHgD+//8LAK2qqgEAHQAAAAC8qqoBAP2r/wcAjgNdBwDuA60HAPgB+AIAAAAAAA
shrimp-off AAAAAAAsQAcAALgAr/4L4AL5qy6ACwAAOAAuAFU9AL7Q/x/Q64LqBvDRC8AC+NEv0AH80rngAKzX4gIALO/rCwAs/f8vAHheBbgA8A8A4ALQbw6AC0D+CwAuAFAOADgAAAAAAA
can-soda AFBVFQAA/v+/AACuqroAQAsA4AGAAwDAAoD///8CgKuq6gKAAwDAAoADAMACgAMAwAKAAwDAAoADAMACgAMAwAKAq6rqAoD///8CgAMAwAJACwDgAQCuqroAAP7/vwAAVFUVAA
credit-card-reader AAAAAABQVVVVBfT///8fbFVVVTktAAAAeC30/x84LLyvPjgkHQt0GAAOC7AAAE4H8AAASwfgAEBHB9ABgIMDwQLAgkOHA9DCQocH0MECQAfQ1laVB4D///8CAFVVVQAAAAAAAA
door-stairwell AAAAAAAAVFUVAAD///8AgFdV1QKAAwDAAoADAMACgAMA1AKAAwD/AoADQNsCgANAxwKAA/T/AoADuOoCgAMowAKAQ77qAoDT//8CgNMBwAKU51bVFvz///8/VFVVVRUAAAAAAA
engine AAAAAAAAAFUFAABA/w8AAAC1BQAAALAAAAAA/gsAAJSrbgUE/gL4PxxeAFA5LQoAAHj9CwAAeL0LAEA5LQoA0D8cDgCwBQC9AnQAAOhbLQAAAP4fAAAApAUAAAAAAAAAAAAAAA
germ-off AAAAAAAsAE7FArgA/f8B4AJu9SaACwqAPwAugAsPALjgLh0Q9EI4HbS9Cy0d4AsuCA7AArgAC9AB4EIL4EHwCy7Q0REuOOACAL4A/Fvl6wIY/b+LCwDgBg4uANABBDgAAAAAAA
germ AAAAAAAAAE7FAgAA/f8BAABu5SYAQAuAPwDAgwsOANDhLh0QtLA4HbQ94C4d4AuACw7AAgAAC9ABEIAL4EGw0C/Q0RH0OOACAD4A/FvlCwAY/b8LAADgBg4AANABBAAAAAAAAA
square-exclamation-point AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAAAAddAAUAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
virus-off AAAUAAAsAL4AALgAfQQA4AJ9LQCAC/4fAIAuQG4C0L8A9AdA6wLgAViHC9Al/IMuwD/8g7jAP1gH4IIlQAuoCwDQHwAuAIC5Qb4AAPT//wIAeH2tCwAQfQQuAAC+ADgAABQAAA
virus AAAUAAAAAL4AAAAQfQQAAHh9LQAA9P8fAIC5QW4C0B8A9AdAC0DgAVgHwNEl/IMAwD/8gwDAP1gHANAlQAso4AHQHwD0B4C5QW4CAPT/HwAAeH0tAAAQfQQAAAC+AAAAABQAAA
circle-dashed-check AAAAAAAAQP8BAAAJqmAAQA8A8AHQAgCAB+AAAAALAAAABAAEAAAOECwAgAc4LGDgATgs8LkAOCzALwA4BAAGABAAAAAAAOAAAAAL0AIAgAdADwDwAQAJqmAAAED/AQAAAAAAAA
dome AAAAAAAAACgAAAAAfQAAAOD/CwAAvVV+AAAfAPQAgAcA0ALAAgCAA9ABAEAH9Kuq6h+8r6r6Pi0KAKB4LQoUoHgtCv+geC1K16F4LIrXonhsn9f2OfT///8fQFVVVQEAAAAAAA
equal-approximately-not AAAAAAAAAAAAAAAAAAAAAAAAgAEAAADgAgAAALgAAP4bbgCAq/7vAgAB9L8AAAC4AAAAAC4AAAD+H0AAgPu/6gIAueS/AAAuAAAAgAsAAABAAgAAAAAAAAAAAAAAAAAAAAAAAA
gap-horizontal AAAAAABQBShQBfQvKPgfUHkobQUAtAAeAAC0AB4AALQoHgAAtCgeAAC0KB4AALQAHgAAtAAeAAC0KB4AALQoHgAAtCgeAAC0AB4AALQAHgBQeShtBfQvKPgfUAUoUAUAAAAAAA
gap-vertical AAAAAAAQAAAABHQAAAAddAAAAB10AAAAHbRVVVUe4P///wtAqqqqAQAAAAAAqKCCCiqooIIKKgAAAAAAQKqqqgHg////C7RVVVUedAAAAB10AAAAHXQAAAAdEAAAAAQAAAAAAA
trash-off AAAUAAAs0P8HALjgqg8A4AIADgDgC6i/CuAvqOoLgLsAwAKA4wLAAoCDC8ACgIMvwAKAg7vAAoCD54IBgIPXCwCAg9cvAIBDw7kAgAMA4AKAAwDAC0CrquovAP7/vzgAUFUFAA
user-group AAAAAACALwD4AtB6AK0H0HUAXQfQfwD9B0AaAKQBAAC+AACQgetCBvjTgccvbNBBBzktwNcDeBhA/wEkAAAUAAAAAAAAAACgqgoAAPiqLwAALAA4AAAsADgAAAQAEAAAAAAAAA
user-round-group AAAAAADQHwD0B/B+AL0PdHQAHR20dAAdHuA/APwL9D4AvB88ABQAPCxA/wE4BMDXAxAA0EEHAADQQQcAAMDrAwAAgP8CAADwlg8AAHgALQAAPAA8AAAsADgAAAQAEAAAAAAAAA
carton-off AABVAAAs4P8LALigqg4A4AIAHgCAC6gfAAAu6D8AAL7AuwBA/4LRAYD/C8ACgFcuwAKAA7jAAoAD8IIBgAPwCwCAA7AuAIADsLgAgAOw4AKAA7DAC0Cr+uovAP7/vzgAUFUFAA
carton AABVAAAA4P8LAACwqg4AALQAHgAA9KofAAC86j8AAB7QuwBAr/rRAYD/v8ACgFe1wAKAA7DAAoADsMACgAOwwAKAA7DAAoADsMACgAOwwAKAA7DAAkCr+uoBAP7/vwAAUFUFAA
tic-tac-toe AAAAAAAQEChAALR0KPgH4C4obQ+ADygdHdAvKG0OtHgo+AsQEChQAQAAKAAAqKq+qiqoqr6qKgAAKAAAQAUoBATgLygtHrB5KPgHdHQo8ALweSi4C9AvKB0eAAEoBAQAAAAAAA
toothbrush-sparkles AAAAAAAA0AH4AgDwA60bkNCBDz7gAOACH/wL+MEH+AY48AHQAHh8AEAA8B8AAADQBwAAAPkBAACAHwABAOACAAcAuACQLwAuAOA/gAsAAAvgAgAABrgAAAAALAAAAAAAAAAAAA
toothbrush AAAAAAAAAAD4AgAAAK0bAACADz4AAOACHwAA+MEHAAA48AEAAHh8AAAA8B8AAADQBwAAAPkBAACAHwAAAOACAAAAuAAAAAAuAAAAgAsAAADgAgAAALgAAAAALAAAAAAAAAAAAA
triangles-centerline-dashed-horizontal AAAVAAAA+P8vAAC8qj4AALgALgAA4IILAACA6wIAAAC+AAAAABQAAAAAAAAAqKCCCiqooIIKKgAAAAAAAAAUAAAAAL4AAACA6wIAAOCCCwAAuAAuAAC8qj4AAPj/LwAAABUAAA
triangles-centerline-dashed-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAALgAAAAu/AIogD+sCyjgOi0uKLh4LXgALXgteAAteCwuKLh4rAso4Dr8AiiAP7gAAAAuAAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
book-bookmark AEBVVQBA////A9Crq64H0IEHXgvggQdeC+CBB14L4IH7Xgvggf9fC+BBS08L4AEAQAvgAQBAC+ABAEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
building-complex-plus AAAAAAAAUFUFAAD9/38AAF5VtQAACgCgAAAKFOAbAEr/4T6QC2mgOPgLAKB4bEuqoXgsSqqheC0KAAA0LQoUQAEtCr/AAi1KF8ACLIoH/T9snxfpK/T/f8ACQFUVwAIAAAAAAA
building-complex AAAAAAAAUFUFAAD9/38AAF5VtQAACgCgAAAKFOAbAEr/4T6QC2mgOPgLAKB4bEuqoXgsSqqheC0KAKB4LQoUoHgtCv+geC1K16F4LIrXonhsn9f2OfT///8fQFVVVQEAAAAAAA
calendar-chevrons-right AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAABHQAEEAAdADwwAN0ANBDD3QAQA89dABADz20VdBDD+D/8cADQFUQQAAAAAAAAA
globe-code AAAAAAAAkC8AAAD9HwAAQF8LRQLQwoNLC/DQ4QIudODwAT04sNAHHyywQEsHvPoGAAC8+gYAFCywAA44OLAADix04AALHfDQQQcP0MLDgwdAX+v1AQD9/38AAJD/BgAAAAAAAA
hourglass-cog AFVVVQCA////AkC+qr4BACwAOAAALAA4AAAsADgAALgALgAA4IILAACA6wIAAAC+AAAAAH4AAACAG1gCAOAC/QcAuIBfLwAsQAcdACxABx0ALIBfL0C+Bv0HgP8PWAIAVQEAAA
houses AAAAAAAAAAAAAAAA0AsAAAC0LgAAABC4AACQAtAHAPQfQA8ALn0AHYAL8AId4AKACx20AAAOHXQAAB4ddOALHh10uB8eHnQ4HR4LdDgdHgC0eW4OAPD//wsAQFVVAQAAAAAAAA
iv-bag AAAAAAAAUL4FAAD9638AAF5BtQAACgCgAAAKAKAAAAoAoAAACkC2AAAO+L8AAP5vtQAArgagAAAKAKAAAAoAoAAADgCwAAC+qr4AAKi+GgAAACgAAAAAuKoBAADg/wcAAABVAA
layout-arrow-down AAAAAABAVQAAAPD/A6AAtJUDoAB0gAegAHSAB6AAdIAHoAC0qgOgAPD/AqAAABUAoAAAFQCgAPD/AqAAtKoDoAB0gAegAHSAB6YJdIAH/w+0lQP9B/D/A/QBQFUAAAAAAAAAAA
layout-arrow-right AAAAAABAVQBVAfD/w/8PtJXDVh50gNcCHXSA1wIddIDXAh20qsOqHvD/gv8PABUAVAAAAAAAAAAAAAAAAAAA4AEAAADQB6CqquoPoKqq6g8AAADQBwAAAOABAAAAAAAAAAAAAA
messages-circle AAAAAAAA+R8AAICvvgAA4ALgAgC0AIAHADwAAAsALAAADgAsAAAOASwAAA4LPAAACx44AIAHLCwA4AI4rK++ADj4/hsAOAAAAAAsAAAAACwAQAsAOAAAvvo6AAD0ry8AAAAAAA
mouth-off AAAAAAAsAAAAALgAAAAA4AIAAACACwAAAAAu0AsAAL2gfgCA7wL0AvSCC4AfvAUuQD78/7/gP7Sl6kIe4AKACwqAbwAuAAD5/78AAJCq5gIAAACACwAAAAAuAAAAADgAAAAAAA
mouth AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAADg6wsAAL2+fgCAHxT0AvQCAIAfvAUAUD78////P7Slqloe4AIAgAuAbwD5AgD5628AAJCqBgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
notebook-dot AFABAACA/x/4AtCqCq4L4AFABx74C0AHHfgLAF8P4AEA/QfkBgBQAPwLAAAA4AEADQfgAQBeC/wLAF4L5AYAXgvgAQBeC/gLAF4L+AsAXgvgAQBeC9Cqqq4HgP///wIAUFUFAA
park AAAAAAAAAAAAAABQAEABAP4C9AuAmw94HsACHXge4AEs9Au0AHxAATwAsAAALB0AAAAs/EFVASz08P8fuLTQqwvgu8BCB0C/+OsvALT4qi8AcLAAHQAQUAAEAAAAAAAAAAAAAA
plant-pot AAAAAAAAAAD9BwAAQK8LAADAQwcAAMBCB0C+wdYD0OvX/wDQAf8WAMACfQAAgAs8AAAA/j8AAACkOgAAAAB0AABAqvqqAUD///8BAB0AdAAALAA4AAC4qi4AAPT/HwAAAFUAAA
square-bookmark AAAAAABAVVVVAeD///8LtFVeeR50AA44HXQADjgddABOOB10AO47HXQAvj8ddAAdKB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
clef-alto AAAAAAAAAAAAAAAFARUAAErDvwAAioflAQCKB8ACAIpHwAIAitf6AQCK938AAIp/AAAAin8AAACK938AAIrX+gEAikfQAgCKB8ACAIqH5QEASsO/AAAFARUAAAAAAAAAAAAAAA
clef-bass AAAAAAAAAAAAAACQBQAAAP0vAAAAf/mAAYD/0IIBgNOBAwBA60AHAAB+QEcBAABAxwIAAIADAAAA0AIAAADwAAAAAHwAAABAHwAAAOAHAAAAvgAAAIAbAAAAAAEAAAAAAAAAAA
clef-treble AAAAAAAAAPgBAAAArQcAAABOBwAAAO0DAAAA/QEAAIAvAAAA4C4AAAB0uAIAADj9HwAALH4tAAAsuTgAADiwPAAA9OEeAADQ/wsAAAD6AQAAANABAAAA6gEAAAC+AAAAAAAAAA
monitor-pc AAAAAAAAAABVBQAAwP8/kKrCVjn4/9MCeCwA0P9/LQDQq34tANACeC0A0Kt+LQDQ/38sANACeGxV0QJ49P/TAnhA5dFSeADQ0aJ4QP/TAnhAqsJWOQAAwP8/AAAAVQUAAAAAAA
cupcake AAAAAAAAAL4AAACQ6wYAAPjXLwAAbv+5AEAPafAB0AcA0AfwAAAAD3QAAAAddAAAAB34////L7y+vr4+PDgoLDx4OCgsLbB0KB0O4HQoHQvQsiiOB4D7vu8CQP///wEAUFUFAA
door-closed-package AAAAAAAAVFUVAAD///8AgFdV1QKAAwDAAoADAMACgAMAwAKAAwDAAoADAEAAgIMAAACAg4D/L4ADwPs+gAPQoniAA9CieIAD0AJ4gAPQAniUV8FWOfz/w/8/VFUBVQUAAAAAAA
faucet AAAAAAAAAAAAAEAFFFAB4L///gu06ddrHrTp12se4L///gtABTxQAQAAfQAkAID/kj5A/oL/fuBrALl4tAAAoHg8aAC5eCz+gv9+bYv/kj78C2kAJJABAAAAAAAAAAAAAAAAAA
lambda AAAAAAAAAAAAAAAUAAAAQP8AAACA1wIAAECCBwAAAAALAAAAAA4AAAAAHgAAAEAvAAAAwDsAAADgdQAAALSwAAAAeOAAAAAt0IIBAA+A1wKABwD/AUABABQAAAAAAAAAAAAAAA
nepali-rupee AAAAAAAAAAAAAACpqmoAAP7/vwAAVPUVAAAA0AEAAADQCwAAANA+AAAA8LQAAKp+sAAAvhqwAAC4ALQAAOACOAAAgAsAAAAALgAAAAC4AAAAAOABAAAAQAAAAAAAAAAAAAAAAA
rotate-cw-clock AAAAAAAAAFUABADg/wsdAL1Vfh1AHwD0HsAHKNAf4AEo/R+wACikBnQAKAAAdAB4AAh0APgCHXQAkA8esAAABQ7gAQBAC8AHANADQB8A9AEAvVV+AADg/wsAAABVAAAAAAAAAA
square-dashed-plus AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQAAAAAAEAAoAAR0ACgAHXQAKAAdAKC+CgAAoL4KAHQAKAAddAAoAB0QACgABAAAAAAAdAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
square-dashed-x-corner AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQAAAAAAEAAAAAR0AAAAHXQAAAAdAAAAAAAAAAAAAHQAAAAAdAAABAQQAAAtHgAAAPgHdAAA8AK0QQG4C+DTAx0eQEEBBAQAAAAAAA
square-dashed-x AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQAAAAAAEEAAAQR00IIHHXSA6wIdAAC+AAAAAL4AAHSA6wIddNCCBx0QQAABBAAAAAAAdAAAAB20QUFBHuDTw8cLQEFBQQEAAAAAAA
tube-lotion AFBVAQAA/v+/AICrquoBgAMAwAJACwDgAQAOALAAAB0AdAAA/Bs4AAC8/j8AACyQPgAALAA4AAAsADgAACwAOAAALAA4AAC4qi4AAODrCwAA0EEHAADQqgcAAMD/AwAAABQAAA
briefcase-plus AAAUAAAA0P8HAADwqg8AALAADgCg/qq/Crj+qr8+LLQAHjgttAAeeC20AB54LbQADTQttAAEEC20AMACLbQAwAIttADpKyy0AP0/bLUVwAL4///AApCqakABAAAAAAAAAAAAAA
house-cog AAAAAAAAAL4AAACA6wIAAPCCDwAAfQB9AEAfAPQB0AMAwAe0AAAADnQAAAAddICqAQh00KsBAHTQAVgCdNAB/Qd00IFfL3TQQQcddNBBBx205YJfL+D/C/0HQFUBWAIAAAAAAA
line-dot-bottom-vertical AAAAAAAAAAAAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAPAAAAED/AQAAwNcDAADQQQcAANBBBwAAwNcDAABA/wEAAAAUAAAAAAAAAA
line-dot-left-horizontal AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUAAADQfwAAAPD1AAAAdNCrqgp00KuqCvD1AAAA0H8AAAAABQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
line-dot-top-vertical AAAAAAAAABQAAABA/wEAAMDXAwAA0EEHAADQQQcAAMDXAwAAQP8BAAAAPAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAAAAAAAAAAAA
square-sparkles AAAAAABAVQUeAOD/Dy8AtFVFPwB0AIB7AHQA+vcbdEC/kD90QP/yL3QAkLsBdABAPwB00AEvHXTkBi8ddPwPBR105AYAHXTQAQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
bangladeshi-taka AAAAAAAAUAAAAAD9AQAAAJ4DAAAAigMAAACABwAAAJRXFQAA/v+/AACUVxUAAIAHAAAAgAcAAACABwQAAIBHfwAAgMe2AABAx7EAAEALtAAAAG49AAAA+B8AAABAAQAAAAAAAA
letters AAAAAAAAADwAAAAAvgAAAADrAAAAgNcCAADA1wMAAND/BwAA8KoPAABwAA0AAAAAAABAAQAAAPAvAP0HtHpArx90dMADCPR+wAIA9PrAAgB00MEDCLTqQK8f8H8A/QdAAQAAAA
printer-3d AFBVFQCA////AtCqqqoH4AEAQAvgkRpAC+D1blUL4L/4/wvguryqC+DhH0AL4IELQAvgQQJAC+ABAEAL4EGqQQvg8f9DC+CxVUcL4LVVVwvg////C+CqqqoL0AAAAAcAAAAAAA
layout-grid-circles AAAAAAAABQBQAIC/AP4C4OaCmwu0gMMCHnSAwwIdsIDDAg7g6kGrC4B/AP0CAAAAAAAAAAAAAIB/AP0C4OpBqwuwgMMCDnSAwwIdtIDDAh7g5oKbC4C/AP4CAAUAUAAAAAAAAA
armenian-dram AAAAAAAAAAAAAABAFQAAAOT/AQAAvdULAAAfAB4AQAcALACAA6m+AYAD/v8CAABQOQAAAFQ5AAAA/v8CAACpvgEAAAA4AAAAADgAAAAAOAAAAAA4AAAAABQAAAAAAAAAAAAAAA
door-closed-cog AAAAAAAAVFUVAAD///8AgFdV1QKAAwDAAoADAMACgAMAwAKAAwDAAoADAMACgIMAQACAgwAAAIADAFgCgAMA/QeAA4BfL4ADQAcdgANABx2UV4FfL/z/C/0HVFUBWAIAAAAAAA
kazakh-tenge AAAAAAAAAAAAAACpqmoAAP7/vwAAVFUVAABQVQUAAP7/vwAAqb5qAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
rugby-ball AAAAAAAAAKT/CwBA/qouAOALADgAuAAAOAAeoDh4gAfgLzjQAsEPOOBA6y88tAC+OCw4KL4AHjj46wELLPBDgAcs+AvQAiwsDrQALAAALgAsAOALALiqvwEA4P8bAAAABAAAAA
text-align-justify-center AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqqgqgqqqqCgAAAAAAAAAAAAAAAAAAAAAAAAAAAPz/PwAApKoaAAAAAAAAAAAAAAAAAAAAAA
text-align-justify-end AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqqgqgqqqqCgAAAAAAAAAAAAAAAAAAAAAAAAAAAAD+/x8AAKmqCgAAAAAAAAAAAAAAAAAAAA
text-align-justify-start AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqqgqgqqqqCgAAAAAAAAAAAAAAAAAAAAAAAAAA9P9/AACgqmoAAAAAAAAAAAAAAAAAAAAAAA
wind-arrow-up AAAAAAAAAAQAAAAAHwAAAMB/AAAA8P8BAABgjgEAAAAO4B8AAA60PgAABBA4AAAAADj8////L6iqqqoGAAAAAACoqqoBAPz//wsAAAAADgAAAGAOAAAA8AcAAABAAAAAAAAAAA
groceries AAAAAAAAAFD/B5AW+LsO9L9tAB105Q8ADnTAAg0ddNBBCx7w0OJCC9Dr+6oH0P///wfgAQBAC+ABVUAL4EH/QQvgAVVAC+ABAEAL4AEAQAvQVlWVB4D///8CAFVVVQAAAAAAAA
hiking-stick AAAAAAAAAADwAgAAALgLAAAALS4AAEAeOAAA8Ac9AAB4QB8AAHjQHwAA9PUdAAD4Px0AAG4PDgCAS0cLAOAC7wMAuAC9AGAuAAAA8AsAAADgBwAAALgLAAAALAAAAAAAAAAAAA
scratch-blocks AAAAAABA/gcAANCrLwAA8AC4qgJ0AOD/D3QAAAAddAAAAB10AAAAHXQAAAAd9Aqgqh/0b7mqH3T4LwAddJAGAB10AAAAHXQAAAAdtAAAVR7gD/T/C0C+vqoBAPQfAAAAAAAAAA
lens AAAAAAAAkP8GAAD9qn8AQB8A9AHQQiqAB/DgLwkPdLgACh04LQAALCwOAAA4LA4AADgsCgAAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
handle-bottom-right AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAB0AAABACwAAANACAAAAtAAAAAAtAAAAQAsEAADQAh4AALSACwAALeACAEALuAAA0AIuAACwQAsAABAAAQAAAAAAAA
mail-dot AAAAAAAAAAAAAJCqGlAB+P9/9B9sVQVtPSwAAB04/QEAHTjtCwC8Li1+APQLLfSWAQAtgP8BJC0AKAA4LQAAAHgtAAAAeCwAAAB4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
phone-log AAEAAAD0fwAAALzqAFUFLNCB/y8s0AFVBSzQAQAAOOAB9C84uACgGnR4AAAA8LQAAADQ4QIAAMCDC1QBQAsu/h8ALfhbOQC4kAI4ANAHAHgAQH8AeAAA9K8+AABA+h8AAAAAAA
screw AAAAAAAAANB/AAAA+LoAAAAseAAAACy0GQAAuOA/AAD1QjoAQL8LOACAHy48ANBHvx4A+tfnCwC+9wIAQJ//AQDQi18AAPTbBwAAfP4DAAAsfgIAAK0fAAAA/AcAAAAQAAAAAA
shield-house AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEAQAvgAQBAC+ABAAAL4AEAAAHgAQAAANABAPQB0AEArgvAAsAHPYAH0AI4AA/QongAfdCieAD0wvo6AECC/y8AAABUAQ
user-round-star AAAAAAAAQAEAAAD0bwAAAH35AQAAC9ACAIAHgAcAgANABwCAAwACAEALAAAAAC4AaAAA/AH+AEC/kNsG0Af4hz/wAXgAOHgA9AAuPADQAQssANAlCxwA4P8PBACAlgYAAAAAAA
wifi-lock AAAAAAAAAAAAAAAAAAAAAFCqBQAA/f9/ANBvAPkH+AEAQC8sAFUAOADk/wAAAL4VpAGACwD9B0ABAF0HAIAHrgsA4ML/PwBQ0FZ5AADQAngAAMBWOQAAwP8/AAAAVQUAAAAAAA
message-circle-text AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/BAVQAPdPD/Bx04kKoBLCwAAAA4LKCqKjgsoKoqOCwAAAA4OJBqACx08L8AHXRABQAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
server-nas AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4LUDDoXgtgNeieC2A16J4LYrXongtiteieC2A16J4LYXXongtSsOheCwAAAA4bFVVVTn4////L5CqqqoGAAAAAAAAAAAAAA
belarusian-ruble AAAAAAAAAAAAAACkagAAAP7/AQAAXhUAAAAKAAAAAAoAAAAACgAAAAAKAAAAAK6qGgAArqp+AAAKAOABkK9qwAL0/7/AAkBfBdABAF5V9QAA/v9/AACkqgUAAAAAAAAAAAAAAA
calendar-chevrons-left AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB0QAAAAHQABBAAdwAMPAB3wwQcAHXzwAQAdfPABAB3wwQdVHsADT/8LAAEEVQEAAAAAAA
circle-fading-play AAAAAAAAAPgGAAAApH8AQAcA9AHAAgCABwAAAAAPFMALAB040L4ALCzQ5Qc4LNBBDzgY0EEPOADQ5Qc4ENC+ACx0wAsAHfAAAAAP0AIAgAdAAwBEAQDQqh8AAJD/BgAAAAAAAA
cpu-ai AAAAAAAALCg4AAC9vn4AwP///wPQVVVVB/wBAEA/+EEBRC/g0R9NC+CxLV4L+LEoXi/49S9eL+D1Ll4L4HEoTQv4EQBEL/wBAEA/0FVVVQfA////AwC9vn4AACwoOAAAAAAAAA
folder-user AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao+LQAAADgtAAAAOC0AAAAQLQAApAEtAAD+Cy0AAAsOLQBABx0tAAALDiwAAP4LbFUA/w/4/4cHLZCqwQI4AADAATQAAAAAAA
folder-users AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0Aqao+LQAAADgtAAAAOC0AAAAQLQCoAQEtAP5HCy1ACw4OLYAHDh0tQAsODiwA/kcLbED/Sw/4wwctLZDRATg4ANABODQAAAAAAA
graph-star AAAAAAD0AtAfALwL4C4ALAuwOAD4C+AvAKAf0AoAAHy1AAAA9L8AAADg9UAGALDQ5i8AsND/OADw9eU5APS/0B+QLuUBAfgLwBsALAvAvwBsC8CyAPQHwLsAQABALwAAAAAAAA
guitar-electric AAAAAAAAAABALwAAAPA/AAAAeDwAAAA4HQAAAPgPAIAHrgIA4I8LAACw7gIAgH68AADwG/QHAHgAgA8ALAWQCwAsHvQCACx8OAAAOGAsAAD0AC0AANCrDwAAQP4CAAAAAAAAAA
perfume-bottle AAAUAAAcwP8DAATQqgcAgNNBawBA0UH/BxzQ/0cfGIDrAiwA0IIHOAD0AA84AC4ABDiACwAAPNACAP0f4AFArx/QAcADPNACwAI4wAPAAjhAC8ADPECvRq8fgP8P/QcAVQEAAA
users-collaboration AAAAAAAAfhAAAEDr8AsAgNORfgBA/wD0AQBpANADAAAAQAtAagEADuD/BwAFtFUPaQAgAAn/AQAAQMcCUAAA6wHQAQC9AMAHAAAAQB8AFAAAvdH/BwDg4aoOAACwAB0AAAAAAA
users-round-collaboration AAAAAABAvwAAAMDr0gsA0IGDfgDQgQP0AdDWA9ADgP8BQAvQ6wcACrBACwAAdAAOqQAgAET/AgAAwIIHUADAQgvQAcCDB8AHQP8CQB+A/wcAveFBDwDgsQAdAACwAB0AAAAAAA
certificate AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA0LQAAABAtqRpQAS3+L/QfLVQFbT0tUAAdOC3+Ax04LakBvC4tAAD4HywAADwtbFUBLCz4/y/9P5CqGr0+AAAABAQAAAAAAA
eighth-note AAAAAAAAAOACAAAA8AsAAACwfgAAALD0AQAAsIABAACwAAAAALAAAAAAsAAAAACwAAAAALAAAAD4uwAAAK6+AABAC7gAAIADsAAAgAOwAABAC3gAAACuLgAAAPgLAAAAAAAAAA
eighth-notes AAAAAAAAAADkDwAAkL8eAED+Bh0A0BsAHQDQAQAdANABAB0A0AEAHQDQAQAdANABAB0A0AH4HgDQAa4fANVBCx7Q/0EHHfD1AQsOdNAB/Qd00AGkAeC6AAAAgC8AAAAAAAAAAA
half-note AAAAAAAAAAANAAAAAB4AAAAAHgAAAAAeAAAAAB4AAAAAHgAAAAAeAAAAAB4AAAAAHgAAAAAeAABA/x4AANDrHwAA8AAfAACwAA4AALAADgAA8AAPAADQ6wcAAED/AQAAAAAAAA
sixteenth-notes AAAAAAAAAADkDwAAkL8eAED+Bh0A0BtAHgDQAfkfANDpbx0A0L8BHQDQBgAdANABAB0A0AH4HgDQAa4fANVBCx7Q/0EHHfD1AQsOdNAB/Qd00AGkAeC6AAAAgC8AAAAAAAAAAA
avocado AAAAAAAAAED/AgAA4KsLAAC4AC0ApC8AOAD+BgA4wAsAADjwAQAAPHSABgAeOPQvgAsseHjQAiwssOAALDy0sAAs9D6wAHjQG3gA8AAALQDQB0APAECv+gMAAPhvAAAAAAAAAA
bacon AAAAAAAAAAAfAAAAgH8AAAD48QEAQH/wBwDAB7kfAOCRHzwAsPQCOAB4eAA9gB8tkB/0Bg74AnyQBy0ALP0BDgB8H0ALAPQH0AMA0AP9AQBAjy8AAAD9AgAAAPQAAAAAAAAAAA
brain-off AAAAAAAs8NcfALigvnoA4AI8sADACyjwA+AuKLALtLgAAB504AIAHfSACwAfuAAvAC4s0L8AOCyA+QI4LACoCzh4ACguKPALKLgA0As84ALQAn3AC4Cr/+ovAP6CvzgAAAAAAA
graph-hub AAAAAAAAABQAAABA/wEAANCWBwAA8AAPAAC5AG4AQL8A/gHA4kGLA9DR60cH4EG+QQvgAShAC+ABKEAL4AEoQAvgAX1AC/gH/9AvLEvX4ThsS+vhOfQHvtAfQAAUAAEAAAAAAA
letter-spacing AAAAAAAQAAAABHQAAAAddAAAAB10AAAAHXQAAAAddAA8AB10AL4AHXQA6wAddIDXAh10wNcDHXTQ/wcddPCqDx10cAANHXQAAAAddAAAAB10AAAAHXQAAAAdEAAAAAQAAAAAAA
line-height AAAAAABQVVVVBfT///8fUFVVVQUAAAAAAAAAAAAAAAA8AAAAAL4AAAAA6wAAAIDXAgAAwNcDAADQ/wcAAPCqDwAAcAANAAAAAAAAAAAAAABQVVVVBfT///8fUFVVVQUAAAAAAA
smartphone-user-round AFAVAACA//8HANCqqg8A4AEAHgDgAQAeAOABAB4A4AEADQDgAQAEAOABAAAA4AEAqQDgAUD/AuABwIIH4AHAQgvgAcCDB+BBQv8C4EGC/wfgAeBBD9BqsAAdgP+xAB0AFAAAAA
tombstone AAAAAAAAABQAAACQ/wcAAPiWLwAALQB4AAAPAPAAQAcA0AGAA2nAAoADvsACgAMEwAKAA1XAAoDT/8cCgEOqwQKAAwDAAoADAMACgAMAwAKUV1XVFvz///8/VFVVVRUAAAAAAA
circle-chevrons-down AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdNBBBx04gOsCLCwAvgA4LAAoADgsAAAAOCzQQQc4OIDrAix0AL4AHfAAKAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-chevrons-left AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAABBB04gAMOLCzggQc4LLjgAjgsuOACOCzggQc4OIADDix0AAEEHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-chevrons-right AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdBBAAB04sMACLCzgggs4LIALLjgsgAsuOCzQQgs4OLDAAix0EEAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-chevrons-up AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAKAAPdAC+AB04gOsCLCzQQQc4LAAAADgsACgAOCwAvgA4OIDrAix00EEHHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
azerbaijani-manat AAAAAAAAAAAAAAAAFAAAAAAoAAAAQL4BAADg/wsAALgoLgAALSh4AAAOKLAAAA4osAAACiigAAAKKKAAAAoooAAACiigAAAKKKAAAAoooAAACiigAAAFFFAAAAAAAAAAAAAAAA
ball-wave AAAAAAAAABQAAACQ/wYAAPTmHwAAfPQ+AAAdfn0AAE4LvwAA3oK3AAD+4LEAAH29dAAAvB89AAD0lx8AAJD/BgAAABQAAAAAAAAAAOAL4BtsvX69Pvgf9B8QQAFAAQAAAAAAAA
emirati-dirham AAAAAAAAAAAAAACoFgAAAP7/AgAAXpUfAAAKAH0AAAoAtABAr6r6BtD///8fAF9V1QIAX1XVAtD///8fQK+q+gYACgC0AAAKAH0AAF6VHwAA/v8CAAClGgAAAAAAAAAAAAAAAA
hockey-stick AAAAAADg/wLAH7zqC+A+LAAPtDj9+w/4Pq2qDq0fLAAODg+8qktLB+D/gv8DAADQ9gEAAODwAAAAtHQAAAA4PACQqi4dAPj/Cw8ALCyABwAsLNACALy++gAA9P8vAAAAVAAAAA
hot-air-balloon AAAAAAAAkP8GAAD46y8AAK/D+gCAx4LTAsDSQYcD0NFBRwfg0UFHC9DRQUcH0MGCQwfAwoKDA4CHw9IBAF/XtQAAfOs9AAD0/x8AANDrBwAA0EEHAADQqgcAAMD/AwAAABQAAA
archive-arrow-down AAAAAABQVVVVBfz///8/bFVVVTktAAAAeG1VVVV5/P///z/gqqqqC+ABAEAL4AEAQAvgAShAC+ABKEAL4AEoQAvgAShAC+CBaUIL4MH/QwvQRv+RB4APffACAAUAUAAAAAAAAA
archive-arrow-up AAAAAABQVVVVBfz///8/bFVVVTktAAAAeG1VVVV5/P///z/gqqqqC+ABAEAL4AEAQAvgAShAC+ABvkAL4IH/Qgvg0WlHC+ABKEAL4AEoQAvQFiiUB4B/KP0CABUAVAAAAAAAAA
boxes-linked AAAAAACALwAAAPT6AQAAvOADAAD8/4cqAG2fh74ALIoDsAB82gOgAPT/AaAAQB8AoAAACgD0AQAKQP8fAArACz4ADsCvPwC+0vp6AKjCojgAAMCnPQAAQP8fAAAA+AIAAAAAAA
calendar-arrow-left AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHQAAAAAdQAsAAB3QBwAAHfCrAAAd8KsAAB3QB1RVHkAL/P8LAABUVQEAAAAAAA
calendar-arrow-right AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AAAAHXQAAAAAdAAA4AF0AADQB3QAAOoPdAAA6g+0VRXQB+D/P+ABQFUVAAAAAAAAAA
chart-quadrant AAAAAAAQABAAAHQAsAAAdACwYAB0ALC4AHR4sGQAdHywAAB0FLAAAHQAsAAA9Kr6qgr0qvqqCnQAsAAAdBSwQAF0fLDAB3R4sIAHdACwAAC0VbVVBeD///8fQFVVVQUAAAAAAA
chart-radar AAAAAAAAACgAAAAAKAAAAAB+AAAA0P8CAAD4uQsARC8ofhD8Byj0PvS/af4b0On/6wHQAr7wAMAD/7QAgIPXegBA14IvAAD7kB8AAP7+LwAA/Vt4AAAeALAAAAAAAAAAAAAAAA
database-cog AAAAAAAA+f9vANCvqvoH9AEAQB+0AAAAHvRbVeUftP7/vx50UGkFHXQAAAAddAAAAAi0AQAAAPRvAVgCdP4L/Qd0QIFfL3QAQAcddABABx30AYBfL9CvBv0HAPkPWAIAAAAAAA
earbuds-off AAAAAAAsAABQALgAAP0L+AJAWy6sC8ADOC0uwAJ4LbjQAngs4IIBOPSGC5AvkIsv4AYAirugAACK5wIAAIrXCwAAitcvAACK17oAAIrD8gIAnsP2CwD9QX8uABAABDgAAAAAAA
earbuds AAAAAAAABQBQAOB/AP0LuOVBWy4swMMDOC2AwwJ4LYDDAngsgNcCOPSG15IvkIvX4gYAiteiAACK16IAAIrXogAAiteiAACK16IAAIrHogAAnsO2AAD9QX8AABAABAAAAAAAAA
laser AAAAAAAAAAAAAAAAAAAAAIAAAAAA0AEAANDR0QEA0IPwAQBAAVAAAAAAAAAAqICgqiqogKCqKgAAAAAAQAFQAADQg/ABANDR0QEAANABAAAAgAAAAAAAAAAAAAAAAAAAAAAAAA
siren-off AAAAAAAsACgAALgAKAAA4AIA0ACACwCgAAAusAEAALjgCwAA9AIeAAC4CywAKCwuOCgoLLwAKAAs+AIAACyoCwAALCguAAC9vr4AQK+q+gKAAwDAC4CrquovQP///zkAUFUFAA
square-chevrons-down AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddNBBBx10gOsCHXQAvgAddAAoAB10AAAAHXTQQQcddIDrAh10AL4AHXQAKAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-chevrons-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAABBB10gAMOHXTggQcddLjgAh10uOACHXTggQcddIADDh10AAEEHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-chevrons-right AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddBBAAB10sMACHXTgggsddIALLh10gAsuHXTQQgsddLDAAh10EEAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-chevrons-up AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAKAAddAC+AB10gOsCHXTQQQcddAAAAB10ACgAHXQAvgAddIDrAh100EEHHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
user-round-shield AAAAAAAAQAUAAAD0bwAAAH35AQAAC9ACAIAHgAMAgANABwCAA0AHAEALAAEAAC4AoAAA/EP+G0C/wls+0AfQAnjwAdACeHgAwAI4PADAAjgsAIAHLRwAAK8PBAAA+AIAAAAAAA
circle-letter-a AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAA8AB04AL4ALCwA6wA4LIDXAjgswNcDOCzQ/wc4OPCqDyx0cAANHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-b AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AABQAPdMD/AR040KoHLCzQQQc4LNDrBzgs0OsLOCzQAQ44ONCqDyx0wP8HHfAAFQAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-c AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdED/AR040OsHLCzwAAI4LLAAADgssAAAOCzwAAI4ONDrByx0QP8BHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-d AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAQAPdND/AR040OoHLCzQAQ84LNABDjgs0AEOOCzQAQ84ONDqByx00P8BHfAAAQAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-e AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAVQAPdMD/Bx040KoBLCzQAQA4LNBrADgs0GsAOCzQAQA4ONCqASx0wP8HHfAAVQAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-f AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAVQAPdMD/Bx040KoBLCzQAQA4LNBrADgs0GsAOCzQAQA4ONABACx00AEAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-g AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAUAAPdED/Ah040KsBLCzwAAA4LLCkAjgssOQHOCzwQAc4ONDrByx0QP8BHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-h AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdNBBBx040EEHLCzQQQc4LNDrBzgs0OsHOCzQQQc4ONBBByx00EEHHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-i AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LAAoADgsACgAOCwAKAA4OAAoACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-j AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdADAAR04AMACLCwA0AI4LADQAjgs0NECOCzQ0QE4OMD7ASx0QH8AHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-k AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdNBBBx040OECLCzQuQA4LNAuADgs0C8AOCzQugA4ONDhAix00EEHHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-l AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdNABAB040AEALCzQAQA4LNABADgs0AEAOCzQAQA4ONCqASx0wP8HHfAAVQAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-m AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdPBBDx049MMfLCy06x44LLS+HjgstCgeOCy0AB44OLQAHix0cAANHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-n AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdMBDBx040EsHLCzQTwc4LNBuBzgs0HkHOCzQ8Qc4ONDhByx00MEDHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-o AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdED/AR040OsHLCzwAA84LLAADjgssAAOOCzwAA84ONDrByx0QP8BHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-p-off AAAAAAAskP8GALj9qn8A4B8A9AGACwCABwAuBAAPJPj/AR044KsDLCyASwc4LAD+AzgsAPgBOCyA4AI4ONCBCyx00AEuHfAAALgP0AIA4AdAHwCACwD9qgsuAJD/BjgAAAAAAA
circle-letter-p AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AABQAPdMD/AR040KoDLCzQQQc4LNDrAzgs0KsBOCzQAQA4ONABACx00AEAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-q AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdED/AR040OsHLCzwAA84LLAADjgssFAOOCzw0A84ONDrCyx0QP8OHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-r AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AABQAPdMD/AR040KoDLCzQQQc4LNDrAzgs0L8BOCzQtQA4ONDRAix00EEHHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-s AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAUAAPdED/Ah04wKoBLCzQAQA4LMCrATgsQOoDOCwAQAc4OECqAyx00P8BHfAABQAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-t AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAVQAPdND/Bx04QL4BLCwAKAA4LAAoADgsACgAOCwAKAA4OAAoACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-u AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdNBBBx040EEHLCzQQQc4LNBBBzgs0EEHOCzQQQc4OIDrAix0AL4AHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-v AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdNBBBx04wIIDLCyAwwI4LEDXATgsAOsAOCwAvgA4OAB9ACx0ADwAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-w AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdHAADR04sAAOLCzgAAs4LOAoCzgs0L4HOCzA/wM4OMDrAyx0gNcCHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-x AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdNBBBx04wNcDLCxA/wE4LAB9ADgsAH0AOCxA/wE4OMDXAyx00EEHHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-y AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdNBBBx04wNcDLCxA/wE4LAB9ADgsADwAOCwAKAA4OAAoACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-letter-z AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAVQAPdND/Ax04QOoHLCwA4AE4LAC4ADgsAC4AOCxACwA4ONCrASx0wP8HHfAAVQAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
letter-a AAAAAAAAAAAAAAAAFAAAAAB9AAAAAL4AAABA6wEAAIDDAgAA0IIHAADgQQsAALAADgAAeFUtAAD8/z8AAK6qugAACwDgAIAHANACwAIAgAPQAQBAB0AAAAABAAAAAAAAAAAAAA
letter-b AAAAAAAAAAAAAACkqgEAAP7/HwAAXlV9AAAKALAAAAoAsAAACgCwAAAKAHgAAK6qLwAArqp+AAAKAOABAAoAwAIACgDAAgAKANABAF5V9QAA/v9/AACkqgUAAAAAAAAAAAAAAA
letter-c AAAAAAAAAAAAAAAAVAEAAID/LwAA9Fa5AAB9ANACAB4AQABACwAAAIAHAAAAgAMAAACAAwAAAIAHAAAAQAsAAAAAHgBAAAB9ANACAPRWuQAAgP8vAAAAVAEAAAAAAAAAAAAAAA
letter-d AAAAAAAAAAAAAACkFgAAAP7/AgAAXpUfAAAKAH0AAAoAtAAACgDgAQAKANABAAoAwAIACgDAAgAKANACAAoA4AEACgC0AAAKAH0AAF6VHwAA/v8CAAClGgAAAAAAAAAAAAAAAA
letter-e AAAAAAAAAAAAAACkqmoAAP7/vwAAXlUVAAAKAAAAAAoAAAAACgAAAAAKAAAAAK6qAQAArqoBAAAKAAAAAAoAAAAACgAAAAAKAAAAAF5VBQAA/v+/AACkqmoAAAAAAAAAAAAAAA
letter-f AAAAAAAAAAAAAACkqmoAAP7/vwAAXlUVAAAKAAAAAAoAAAAACgAAAAAKAAAAAK6qAQAArqoBAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAFAAAAAAAAAAAAAAAAAA
letter-g AAAAAAAAAAAAAAAAVAEAAID/LwAA9Fa5AAB9ANACAB4AQABACwAAAEAHAAAAgAOAqgCAA4DqAkAHAMACQAsAwAIAHgDAAgB9ANACAPRWuQAAgP8vAAAAVAEAAAAAAAAAAAAAAA
letter-h AAAAAAAAAAAAAAAFAFAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAAAKAKAAAK6qugAArqq6AAAKAKAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAAAFAFAAAAAAAAAAAAAAAA
letter-i AAAAAAAAAAAAAAAAFAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
letter-j AAAAAAAAAAAAAAAAABQAAAAAOAAAAAA4AAAAADgAAAAAOAAAAAA4AAAAADgAAAAAOAAAAAA4AAAEADgAACwAOAAALAA8AAB4AC0AAPCWDwAAgP8CAAAAVQAAAAAAAAAAAAAAAA
letter-k AAAAAAAAAAAAAAAFABQAAAoAPQAACkAfAAAK0AcAAAr0AQAACn0AAABKHwAAANoHAAAA/gcAAAB+HwAAAB59AAAACvQBAAAK0AcAAApAHwAACgA9AAAFABQAAAAAAAAAAAAAAA
letter-l AAAAAAAAAAAAAAAFAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAF5VBQAA/v+/AACkqmoAAAAAAAAAAAAAAA
letter-m AAAAAAAAAAAAAEAAAAAB0AIAgAfgBwDQC+AfAPQL4D0AfAvgtQBeC+DhQUsL4MHDQwvgQetBC+ABvkAL4AEUQAvgAQBAC+ABAEAL4AAAAAvQAAAAB0AAAAABAAAAAAAAAAAAAA
letter-n AAAAAAAAAAAAAAAFAFAAAB4AoAAAfgCgAAC+AKAAANoCoAAAigegAAAKD6AAAAotoAAACnigAAAK8KAAAArQogAACoCnAAAKAL4AAAoAvQAACgC0AAAFAFAAAAAAAAAAAAAAAA
letter-o AAAAAAAAAAAAAAAAVQAAAOD/CwAAvVV+AAAfAPQAgAcA0ALAAgCAA9ABAEAH0AEAQAfQAQBAB9ABAEAHwAIAgAOABwDQAgAfAPQAAL1VfgAA4P8LAAAAVQAAAAAAAAAAAAAAAA
letter-p AAAAAAAAAAAAAACkqgEAAP7/HwAAXlV9AAAKALAAAAoAsAAACgCwAAAKAHgAAK6qLwAArqoGAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAFAAAAAAAAAAAAAAAAAA
letter-q AAAAAAAAAAAAAAAAVQAAAOD/CwAAvVV+AAAfAPQAgAcA0ALAAgCAA9ABAEAH0AEAQAfQAQBAB9ABAEEHwAJAiwOABwDuAgAfAPgAAL1V/gIA4P+LBwAAVQABAAAAAAAAAAAAAA
letter-r AAAAAAAAAAAAAACkqgEAAP7/HwAAXlV9AAAKALAAAAoAsAAACgCwAAAKAHgAAK6qLwAArr8GAAAKPQAAAAr0AAAACtADAAAKQA8AAAoAPQAACgC0AAAFAFAAAAAAAAAAAAAAAA
letter-s AAAAAAAAAAAAAABAqhoAAPT/PwAAfVUFAAAOAAAAAA4AAAAADgAAAAAtAAAAAPiqBgAAkKovAAAAAHgAAAAAsAAAAACwAAAAALAAAFBVfQAA/v8fAACpqgEAAAAAAAAAAAAAAA
letter-t AAAAAAAAAAAAAECqqqoBgP///wIAVX1VAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
letter-u AAAAAAAAAAAAAAAFAFAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAAAKAKAAAAoAoAAACgCgAAAKAKAAAA4AsAAAHgC0AAA8ADwAAPRVHwAA0P8HAAAAVQAAAAAAAAAAAAAAAA
letter-v AAAAAAAAAAAAAAAFAFAAAA4AsAAAHQB0AAAsADgAADgALAAAdAAdAACwAA4AAOAACwAA0EEHAADAwwMAAIDXAgAAQOsBAAAAvgAAAAB9AAAAADwAAAAAFAAAAAAAAAAAAAAAAA
letter-w AAAAAAAAAAAAABAAAAAEdAAAAB2wAAAADuAAAAAL0AEAQAfAAgCAA4ADFMACQAd90AFAC77gAQAP6/AAAE7XsQAAncN2AAD8gj8AAPhBLwAAtAAeAAAQAAQAAAAAAAAAAAAAAA
letter-x AAAAAAAAAAAAAAAFAFAAAB4AtAAAPQB8AAC0AB4AAOBBCwAAwNcDAABA/wEAAAB9AAAAAH0AAABA/wEAAMDXAwAA4EELAAC0AB4AAD0AfAAAHgC0AAAFAFAAAAAAAAAAAAAAAA
letter-y AAAAAAAAAAAAAAAFAFAAAB4AtAAAPQB8AAC0AB4AAOBBCwAAwNcDAABA/wEAAAB9AAAAADwAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
letter-z AAAAAAAAAAAAAACpqhoAAP7/vwAAVFW5AAAAAC0AAABADwAAAMADAAAA4AEAAAB4AAAAAC0AAABACwAAAMADAAAA8AEAAAB4AAAAAG5VBQAA/v+/AACkqmoAAAAAAAAAAAAAAA
numbers AAAAAAAAALgAAAAAvgAAAEC3AAAAALAAAAAAsAAAAACwAAAAALAAAAAAsAAAAAAAAAAAAAAAAIAvAP0C0HoArQdAdABABwB8AOAHQB8A4AfABwBAB9AaAK0H0H8A/QIABQAAAA
square-kanban-plus AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXRwKA0ddLQoHh10tCgeHXS0KB4ddLQoDR10tAAEHXRwAAAAdBAAoAB0AACgAHQAAPoKdAAA+gq0VRWgAOD/P6AAQFUVAAAAAAAAAA
square-letter-a AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAA8AB10AL4AHXQA6wAddIDXAh10wNcDHXTQ/wcddPCqDx10cAANHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-b AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQABQAddMD/AR100KoHHXTQQQcddNDrBx100OsLHXTQAQ4ddNCqDx10wP8HHXQAFQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-c AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddED/AR100OsHHXTwAAIddLAAAB10sAAAHXTwAAIddNDrBx10QP8BHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-d AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAQAddND/AR100OoHHXTQAQ8ddNABDh100AEOHXTQAQ8ddNDqBx100P8BHXQAAQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-e AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAVQAddMD/Bx100KoBHXTQAQAddNBrAB100GsAHXTQAQAddNCqAR10wP8HHXQAVQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-f AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAVQAddMD/Bx100KoBHXTQAQAddNBrAB100GsAHXTQAQAddNABAB100AEAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-g AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAUAAddED/Ah100KsBHXTwAAAddLCkAh10sOQHHXTwQAcddNDrBx10QP8BHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-h AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddNBBBx100EEHHXTQQQcddNDrBx100OsHHXTQQQcddNBBBx100EEHHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-i AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-j AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddADAAR10AMACHXQA0AIddADQAh100NECHXTQ0QEddMD7AR10QH8AHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-k AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddNBBBx100OECHXTQuQAddNAuAB100C8AHXTQugAddNDhAh100EEHHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-l AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddNABAB100AEAHXTQAQAddNABAB100AEAHXTQAQAddNCqAR10wP8HHXQAVQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-m AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddPBBDx109MMfHXS06x4ddLS+Hh10tCgeHXS0AB4ddLQAHh10cAANHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-n AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddMBDBx100EsHHXTQTwcddNBuBx100HkHHXTQ8QcddNDhBx100MEDHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-o AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddED/AR100OsHHXTwAA8ddLAADh10sAAOHXTwAA8ddNDrBx10QP8BHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-p-off AAAAAABsVVVVAfj///8L4FdVVR6ACwAAHQAuBAAdIPj/AR104KsDHXSASwcddAD+Ax10APgBHXSA4AIddNCBCx100AEuHXQAALgddAAA4B+0VVWBH+D//wsuQFVVATgAAAAAAA
square-letter-p AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQABQAddMD/AR100KoDHXTQQQcddNDrAx100KsBHXTQAQAddNABAB100AEAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-q AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddED/AR100OsHHXTwAA8ddLAADh10sFAOHXTw0A8ddNDrCx10QP8OHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-r AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQABQAddMD/AR100KoDHXTQQQcddNDrAx100L8BHXTQtQAddNDRAh100EEHHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-s AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAUAAddED/Ah10wKoBHXTQAQAddMCrAR10QOoDHXQAQAcddECqAx100P8BHXQABQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-t AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAVQAddND/Bx10QL4BHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-u AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddNBBBx100EEHHXTQQQcddNBBBx100EEHHXTQQQcddIDrAh10AL4AHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-v AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddNBBBx10wIIDHXSAwwIddEDXAR10AOsAHXQAvgAddAB9AB10ADwAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-w AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddHAADR10sAAOHXTgAAsddOAoCx100L4HHXTA/wMddMDrAx10gNcCHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-x AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddNBBBx10wNcDHXRA/wEddAB9AB10AH0AHXRA/wEddMDXAx100EEHHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-y AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddNBBBx10wNcDHXRA/wEddAB9AB10ADwAHXQAKAAddAAoAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-letter-z AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAVQAddND/Ax10QOoHHXQA4AEddAC4AB10AC4AHXRACwAddNCrAR10wP8HHXQAVQAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
chart-bell-curve AAAAAAAQAAAAAHQAAAAAdAAAAAB0AKQAAHQA/QMAdABOBwB0AAsLAHRABw4AdIADHQB0wAMtAHTQAjwAdPQAtAF0fADgAnQAAAAAdAAAAAC0VVVVBeD///8fQFVVVQUAAAAAAA
file-database AFAVAACA//8HANCq6h8A4AHQegDgAdDiAdAA0NYHAADA/wdAWQCpC/T/C0ALfFUuQAt8VS5AC/3/L0ALbVkoQAstAC1AC/37L0ALraotQAssACxAC7yqL6kH4P8G/gIAAAAUAA
margin-bottom AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABVAAAAwP8DAADQlgcAANBBBwAA0EEHAADQlgcAAMD/AwAAAFUAAAAAAAAAAAAAAABQVVVVBfT///8fUFVVVQUAAAAAAA
margin-horizontal AAAAAAAQAAAABHQAAAAddAAAAB10AAAAHXQAAAAddABVAB10wP8DHXTQlgcddNBBBx100EEHHXTQlgcddMD/Ax10AFUAHXQAAAAddAAAAB10AAAAHXQAAAAdEAAAAAQAAAAAAA
margin-left AAAAAAAQAAAAAHQAAAAAdAAAAAB0AAAAAHQAAAAAdABVAAB0wP8DAHTQlgcAdNBBBwB00EEHAHTQlgcAdMD/AwB0AFUAAHQAAAAAdAAAAAB0AAAAAHQAAAAAEAAAAAAAAAAAAA
margin-right AAAAAAAAAAAABAAAAAAdAAAAAB0AAAAAHQAAAAAdAABVAB0AwP8DHQDQlgcdANBBBx0A0EEHHQDQlgcdAMD/Ax0AAFUAHQAAAAAdAAAAAB0AAAAAHQAAAAAdAAAAAAQAAAAAAA
margin-top AAAAAABQVVVVBfT///8fUFVVVQUAAAAAAAAAAAAAAABVAAAAwP8DAADQlgcAANBBBwAA0EEHAADQlgcAAMD/AwAAAFUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
margin-vertical AAAAAABQVVVVBfT///8fUFVVVQUAAAAAAAAAAAAAAABVAAAAwP8DAADQlgcAANBBBwAA0EEHAADQlgcAAMD/AwAAAFUAAAAAAAAAAAAAAABQVVVVBfT///8fUFVVVQUAAAAAAA
margin AAAAAAAAVFUVAAD+/78AAFRVFQAgAAAACHQAAAAddABVAB10wP8DHXTQlgcddNBBBx100EEHHXTQlgcddMD/Ax10AFUAHXQAAAAdIAAAAAgAVFUVAAD+/78AAFRVFQAAAAAAAA
monitor-activity AAAAAABQVVVVAfT///8fbFVVVTksAAAAOC1ACwB4LYAfAHgt6S9peC3+eb94LQT0F3gtAPACeC0AkAB4LAAAADi8qqqqPuT///8bAAAoAAAAUH0FAADw/w8AAFBVBQAAAAAAAA
square-padding-bottom AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10oKoKHXTw/w8ddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-padding-horizontal AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddCwAOB10LAA4HXQsADgddCwAOB10LAA4HXQsADgddCwAOB10LAA4HXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-padding-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddCwAAB10LAAAHXQsAAAddCwAAB10LAAAHXQsAAAddCwAAB10LAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-padding-right AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAOB10AAA4HXQAADgddAAAOB10AAA4HXQAADgddAAAOB10AAA4HXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-padding-top AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTw/w8ddKCqCh10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-padding-vertical AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTw/w8ddKCqCh10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10oKoKHXTw/w8ddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-padding AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXRA/wEddECqAR10FAAUHXQsADgddCwAOB10LAA4HXQsADgddBQAFB10QKoBHXRA/wEddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
diagram-flow-horizontal AAAAUAEAAAD8LwAAAK06AABAHngAAOAfeAAAtF55UBU4/T/8fyykFmy1LQAALfQPAAAt9A8AAGy1LQAA/H8spAZQFTj9PwAAtF55AADgH3gAAEAeeAAAAK06AAAA/C8AAABQAQ
diagram-flow-vertical AAAUAAAAwP8DAADQqgcAANBBBwAA0EEHAADQVQcAAND/BwAAQL4BAAAAfQAAAOT/GwAAvoK+AEALAOABkBsA5Ab8fwD9P221AF55LbQAHngttAAeeKx6AK06+H8A/C9ABQBQAQ
globe-ban AAAAAAAAkA/9BwD9S68fQJ/DLzzQwsK6OPDQweI6dODAgz84sECvHyywAP0HvPoqAAC8+ioANCywAA44OLAADix04AALHfDQQQcP0MLDgwdAX+v1AQD9/38AAJD/BgAAAAAAAA
globe-plus AAAAAAAAkL/AAgD9f8ACQF8L6SvQwgP9P/DQAcACdOAAwAI4sABAASywAA0kvPqqrz68+qqvPiywAA44OLAADix04AALHfDQQQcP0MLDgwdAX+v1AQD9/38AAJD/BgAAAAAAAA
badge-exclamation-point AAAAAAAAQP8BAADp62sAQP8A/wHQBgCQB+ABAEAL4AAoAAv0ACgAHzwAKAA8LAAoADgsACgAODwAAAA89AAUAB/gACgAC+ABAEAL0AYAkAdA/wD/AQDp62sAAED/AQAAAAAAAA
battery-exclamation-point AAAAAAAAAAAAAAAAAAAAAAAAAACgCoAqALgKgL4ALEADsAAtgAegEC2AB6A0LYAHoHgtQAKgeC0AAKA0LQABoBAsQAOwALgKgL4AoAqAGgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
book-exclamation-point AEBVVQBA////A9CrqqoH0AEAQAvgAShAC+ABKEAL4AEoQAvgAShAC+ABAEAL4AEAQAvgAShAC+ABFEAL4AEAQAvgqqqqC+D///8L4AEAQAvQAQBAC9CrqqoHQP///wMAUFVVAA
circle-exclamation-point AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LAAoADgsACgAOCwAAAA4OAAUACx0ACgAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
clock-exclamation-point AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgAGCwAKAAALAB4AAYsAPhCCywAkE8LOAAARQt0AABAC/AAAAAH0AIAAABAHwAAAQD9qg8HAJD/BgEAAAAAAA
cloud-exclamation-point AAAAAAAAUAEAAAD+LwAA0Fv5AQDwAdADAHgAQAsAPAAA/wIsAACpDywAAAAtLAAoADg4ACgAOLQAKAA44AIoAC2AbyipDwB5AP0CAAAAAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
mail-exclamation-point AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAB4/QEAQH/tCwDgey1+AL04LfSWHxAtgP8CAC0AKAAHLQAAQAstAABACywAAEALbFVVAQb4//8fAJCqqgoBAAAAAAcAAAAAAA
mail-alert AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAB4/QEAQH/tCwDgey1+AL04LfSWHxAtgP8CAC0AKAAHLQAAQAstAABACywAAEALbFVVAQb4//8fAJCqqgoBAAAAAAcAAAAAAA
mango AAAAAAAAQP4bAQDgq74HALgA8AMAHgD0BwALACQLQAcAAA6AAwAAHYADAAAdgAMAAB2AAwAADoADAAAP0AIAQAewAADAA3QAAOABdAAAuACwAEAvANCr+gcAQP9vAAAAEAAAAA
message-circle-exclamation-point AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LAAoADgsACgAOCwAAAA4OAAUACx0ACgAHXQAAAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-circle-alert AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAoAB04ACgALCwAKAA4LAAoADgsACgAOCwAAAA4OAAUACx0ACgAHXQAAAAPOAAAgAcsFAD0Aaz/qn8A+Jb/BgAAAAAAAA
message-square-exclamation-point AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AKAB4LQAoAHgtACgAeC0AKAB4LQAoAHgtAAAAeC0AAAB4LQAoAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
message-square-alert AAAAAABQVVVVAfT///8fbFVVVTktAAAAOC0AKAB4LQAoAHgtACgAeC0AKAB4LQAoAHgtAAAAeC0AAAB4LQAoAHgtAAAAeC0AAAA4Lf7//y+tq6qqBvwCAAAAfAAAAAAAAAAAAA
octagon-exclamation-point AABVAAAA9P8fAAC9qn4AQAsA4AHQAgCAB7QAAAAePAAoADwsACgAOC0AKAB4LQAoAHgtACgAeC0AAAB4LAAUADg8ACgAPLQAAAAe0AIAgAdACwDgAQC9qn4AAPT/HwAAAFUAAA
search-exclamation-point AAAAAAAAABUAAADk/wIAAL6VHwCACwA9ANACCrQA4AAO4ACwAA7QAXQADsACdAANwAJ0AADAArAABNAB4AEO8ADABwR4AEBvQL8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
shield-exclamation-point AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL4AEoQAvgAShAC+ABKEAL4AEoQAvgAShAC9ABAEAH0AEUQAfAAiiAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
triangle-exclamation-point AAAAAAAAABQAAAAAvgAAAEDrAQAAwMIDAADgQQsAALQAHgAAOCgsAAAtKHgAAA8o8ACAByjQAcACFMAD4AEAQAu0ABQAHjgAKAAsLAAAADhsVVVVOfT///8fQFVVVQUAAAAAAA
circle-fading-check AAAAAAAAAPgGAAAApH8AQAcA9AHAAgCABwAAAAAPFAAABB04AAAOLCwAgAc4LGDgATgY8LkAOADALwA4EAAGACx0AAAAHfAAAAAP0AIAgAdAAwBEAQDQqh8AAJD/BgAAAAAAAA
opacity AAAAAAAAAAAAAAAKKKAAAAAAAAAggAACCCCAAAIdAAAAAB0ACigAHQAAAAAdIIAAAB0ggAAAHQAAAAAdAAoAAB0AAAAAHSAAAAAdIAAAAB0AVFVVHgD+//8LAFRVVQEAAAAAAA
package-pen AAAAAAAAAL4AAADg6wsAAP1BfgCQ7wv0BvBCfoAP9Av05h+0foC/HnT0lh8EdID/AgB0ADyAG3QAKPA+dAAUfDh0AAAfPPACwAcfkB/QwQcAveD0AQDg8X8AAADgGwAAAAAAAA
package-question-mark AAAAAAAAAL4AAADg6wsAAP1BfgCQ7wv0BvBCfoAP9Av05h+0foC/HnT0lh8ddID/AgR0ADwAAHQAKOAHdAAouA50ACgQHfACKEAPkB8owAIAvWkGAADg/0cBAAC+wAIAAAAAAA
grid-3x3-off AAAAAAAsQFVVAbjg//8L9IKVWx70C0AHHXQuQAcdtL1AWx70/4L/H7TlC1YedNAvAB100LkAHbTl9gId9P//Cx605ZYvCHTQQb8AdNBB5wK05ZbbC+D///8vQFVVVTkAAAAAAA
moped AAAAAAAAAAAAAAAAAAAAAACQAgAAAPAHAAAAAA8AAAAAHgCkWgBtAfz/Av4CUJWHfwAAAOu1AOAfvvQLuD49vC4stD4dOCz0Hx04fHkAbT30HwD0H0AFAFABAAAAAAAAAAAAAA
square-dashed-search AAAAAABAQUFBAeDTw8cLtEFBQR50AAAAHQAAAAAAEAAAAAR0AAAAHXQAAAAdAAAAAAAAAAAAAHQAAP4BdACA6wMQAMBCBwAAwEIHdADAlwe0QUH/C+DTA1QeQEEBAAQAAAAAAA
user-exclamation-point AAAAAAAAABQAAABA/wEAANCWBwAA8AAPAACwAA4AALAADgAA4EELAADQ6wcAAEC+AQAAAADAAQBQVcECAPj/xwIAb1XBAkAHAMABgAMAAACAAwBAAIADAMACAAEAQAAAAAAAAA
user-round-exclamation-point AAAAAAAAABQAAACA/wIAAOCWCwAAdAAdAAA8ADwAACwAOAAALAA4AAB4AC0AAPBBDwAA0P8HBwD0608LAG4ARQtACwBAC8ADAAAH0AIAAADQAQAAAdAAAAAHQAAAAAEAAAAAAA
cheese AAAAAAAAAIAbAAAA8L4AAAC04AIA4H+ABwC9GgAOgB8AAC30QhUAPPzq/6o+/L/l/z8t8OUBeHzQfwB49AAVAHjgAAAAePgAAAB4LABALjhsVdW7OfT//+EfQFVVQAEAAAAAAA
circle-arrow-down-left-exit AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LAAoADgYAC4AOACACwA4BOACACwcuAAAHS0uAAAPrQsAgAf9AgD0Af0apH8A/H/4BgBQBQAAAA
circle-arrow-down-right-exit AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAALCwAAAA4LAAoADgsALgAJCwA4AIAOACACxB0AAAuNPAAALh40AIA4HpAHwCAfwD9GqR/AJAv/T8AAABQBQ
circle-arrow-up-left-exit UAUAAAD8f/gGAP0apH8A/QIA9AGtCwCABy0uAAAPHLgAAB0E4AIALACACwA4GAAuADgsACgAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
circle-arrow-up-right-exit AAAAUAUAkC/9PwD9GqR/QB8AgH/QAgDgevAAALh4dAAALjQ4AIALECwA4AIALAC4ACQsACgAOCwAAAA4OAAAACx0AAAAHfAAAAAP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
grid-3-x-2 AAAAAABAVVVVAeD///8LtOWWWx500EEHHXTQQQcddNBBBx100EEHHXTQQQcd9Prrrx/0+uuvH3TQQQcddNBBBx100EEHHXTQQQcddNBBBx205ZZbHuD///8LQFVVVQEAAAAAAA
grid-3-x-3-off AAAAAAAsQFVVAbjg//8L9IKVWx70C0AHHXQuQAcdtL1AWx70/4L/H7TlC1YedNAvAB100LkAHbTl9gId9P//Cx605ZYvCHTQQb8AdNBB5wK05ZbbC+D///8vQFVVVTkAAAAAAA
printer-3-d AFBVFQCA////AtCqqqoH4AEAQAvgkRpAC+D1blUL4L/4/wvguryqC+DhH0AL4IELQAvgQQJAC+ABAEAL4EGqQQvg8f9DC+CxVUcL4LVVVwvg////C+CqqqoL0AAAAAcAAAAAAA
square-arrow-down-enter AAAAAABAFQBUAeB/KP0LtBUoVB50ACgAHXQAKAAddBAoBB10sCgOHXTQvgcddED/Ah10AL4AHXQAFAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-down-exit AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAFAAddAAoAB10ACgAHXQAKAAddAAoAB10YCgJHXTwaQ8ddND/Bx20Rf9RHuAPffALQAUAUAEAAAAAAA
square-arrow-down-left-enter AAAAAABAVVUBAOD//wsBtFVVgQd0AADgAnQADbgAdAAOLgh0AI4LHXQA7gIddAC+AB10AP4/HXQAqRoddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-down-left-exit AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAoAB0AAC4AHRCACwAddOACAB10uAAAHXQuAAAd9AsAAB30V1BVHvT/8f8LUFVQVQEAAAAAAA
square-arrow-down-right-enter AAAAAAAAQFVVAUDg//8L0EJVVR6ACwAAHQAuYAAdILiwAB104LIAHXSAuwAddAC+AB10/L8AHXSkagAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-down-right-exit AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAoAB10ALgAAHQA4AIEdACACx10AAAuHXQAALgddAAA4B+0VQXVH+D/T/8fQFUFVQUAAAAAAA
square-arrow-left-enter AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddABABx10AOACBHQAuAAAdAD9qgp0AP2qCnQAuAAAdADgAgR0AEAHHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-left-exit AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAdAC0AAB1AHwAAHdAHAAAd8KtqAB3wq2oAHdAHAAAdQB8AAB0ALQAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-up-enter AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAFAAddAC+AB10gP8CHXTQvgcddLAoDh10ECgEHXQAKAAddAAoAB20FShUHuB/KP0LQBUAVAEAAAAAAA
square-arrow-up-exit AAAAAABABQBQAeAPffALtEX/UR500P8HHXTwaQ8ddGAoCR10ACgAHXQAKAAddAAoAB10ACgAHXQAFAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-up-left-enter AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAqRoddAD+Px10AL4AHXQA7gIddACOCx10AA4uCHQADbgAdAAA4AK0VVWBB+D//wsBQFVVAQAAAAAAAA
square-arrow-up-left-exit AAAAAABQVVBVAfT/8f8L9FdQVR70CwAAHXQuAAAddLgAAB104AIAHRCACwAdAAAuAB10ACgAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-arrow-up-right-enter AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXSkagAddPi/AB10AL4AHXSAuwAddOCyAB0guLAAHQAucAAdgAsAAB3QQlVVHkDg//8LAEBVVQEAAAAAAA
square-arrow-up-right-exit AAAAAABAVQVVBeD/T/8ftFUF1R90AADgH3QAALgddAAALh10AIALHXQA4AIEdAC4AAB0ACgAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
stroke-line-cap-butt AAAAAAAAAAAAAKSqqqoG/P///y9QVVVVOQAAAAA4AAAAAHgAAAAAeAAAAAB4qKCCCn6ooIIKfgAAAAB4AAAAAHgAAAAAeAAAAAA4UFVVVTn8////L6SqqqoGAAAAAAAAAAAAAA
stroke-line-cap-round AAAAAAAAAAAAAKSqqgUA/P//fwBQVVX1AgAAAIALAAAAAB4AAAAALAAAAAA4qKCCATiooIIBOAAAAAA4AAAAACwAAAAAHgAAAIALUFVV9QL8//9/AKSqqgUAAAAAAAAAAAAAAA
stroke-line-cap-square AAAAAAAAAAAAAKSqqqoG/P///y9QVVVVOQAAAAA4AAAAAHgAAAAAeAAAAAB4qKCCAXiooIIBeAAAAAB4AAAAAHgAAAAAeAAAAAA4UFVVVTn8////L6SqqqoGAAAAAAAAAAAAAA
stroke-line-join-bevel AAAAAABQVQUAAPT/fwAAUFX1AQAAANAHAAAAQB8AAAAAfQAAAAD0AQAAANAHAAAAQA/00wcAHaCBDwAdAAAOAB0AAAQAHQAAAAAdAAAKAB0AAA4AHQAADgAdAAAEAAQAAAAAAA
stroke-line-join-miter AAAAAABQVVVVAfT///8LUFVVVR4AAAAAHQAAAAAdAAAAAB0AAAAAHQAAAAAdAAAAAB300wcAHaCBDwAdAAAOAB0AAAQAHQAAAAAdAAAKAB0AAA4AHQAADgAdAAAEAAQAAAAAAA
stroke-line-join-round AAAAAABQVRUAAPT//wYAUFWVLwAAAAC4AAAAAOACAAAAgAcAAAAACwAAAAAOAAAAAB300wcAHaCBDwAdAAAOAB0AAAQAHQAAAAAdAAAKAB0AAA4AHQAADgAdAAAEAAQAAAAAAA
asterism AAAAAAAAACgAAABQKAUAAOC+CwAAgP8CAACA/wIAAOC+CwAAUCgFAAAAKAAAAAAAAAAACgCgABBKAKEEuO+C+y7gvwD+C9B/AP0H+P+C/y8kikGiGAAKAKAAAAAAAAAAAAAAAA
exclamation-mark AAAAAAAAAAAAAAAAFAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAAAAAAAAAAAAAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
mound-shovel AAAAAAAAAADgAQAAANAfAAAAgDsAAADQAgAAAOAAAAAAtAAAAAA4AAAA0C8AAKTmfgAA/X+0AAAPtHgAgAfQ/wPAAkCvC+ABAAAOuAAAAC18VVVVPfz///8/UFVVVQUAAAAAAA
question-mark AAAAAAAAAAAAAAAAVQAAAND/BwAA8FUPAAB4AC0AACwAOAAAGAA4AAAAAC0AAABADwAAAOACAAAAuAAAAAAoAAAAAAAAAAAAAAAAAAAAAAAAACgAAAAAFAAAAAAAAAAAAAAAAA
route-arrow-right AAAAAACALwAAAOC6AAAAdNCqqgB00P//B/D1AEAP0H8AAB0ABQAAHQAAAAAPQKqq6gfQr6qqAfAAAAAAdAAAUAB0AADgAfABAMAH0P///x8AqqrqDwAAANADAAAA4AAAAAAAAA
text-pen AAAAAAAAAAAAAAAAAAAAoKqqqgr0////HwAAAAAAAAAAAAAAAAAAAAAAAEAGoKoq4C+gqiq4OAAAAC44AACACy4AAOCCCwAAsOAC9H90uACgargvAAAA+AYAAAAQAAAAAAAAAA
cap AAAAAAAAAAAAAABAFQAAAPn/AgBA75cPANDSAj0AsOABtAB48ADgACywANABLLAAwAIssOTvAizwv/oDvPoGgA/kbwCkLkAHQP8/AG/1BykA+H8AAABQBQAAAAAAAAAAAAAAAA
graph-ring AAAAAAAAAL4AAACA6wIAANBBBwAA5EEbAAD9138AAF//9QCABxTQAsACAIAD0AEAQAfQAQBAB+AfAPQLuD4AvC4sdAAdOCx0AB04fHkAbT30/5b/H0DV/1cBAAAUAAAAAAAAAA
layout-grid-plus AAAAAABAVQBVAfD/w/8PtJXDVh50gNcCHXSA1wIddIDXAh20qsOqHvD/gv8PABUAVAAAFQAAAPD/AgAAtKoDoAB0gAegAHSAB/oKdIAH+gq0lQOgAPD/A6AAQFUAAAAAAAAAAA
arrows-from-axis-dashed-horizontal AAAAAAAAADwAAAAA/wAAAMD/AwAA0GkHAAAAKAAAAAAoAAAAABQAAAAAAAAAqKCCCiqooIIKKgAAAAAAAAAUAAAAACgAAAAAKAAAANBpBwAAwP8DAAAA/wAAAAA8AAAAAAAAAA
arrows-from-axis-dashed-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAAAAAAAAAAEoQADAAyjAA/ABKEAP/GoAqT/8agCpP/ABKEAPwAMowAMAAShAAAAAAAAAAAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
arrows-from-axis-horizontal AAAAAAAAADwAAAAA/wAAAMD/AwAA0GkHAAAAKAAAAAAoAAAAABQAAAAAAAAAqKqqqiqoqqqqKgAAAAAAAAAUAAAAACgAAAAAKAAAANBpBwAAwP8DAAAA/wAAAAA8AAAAAAAAAA
arrows-from-axis-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAEoQADAAyjAA/ABKEAP/GooqT/8aiipP/ABKEAPwAMowAMAAShAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
arrows-to-axis-dashed-horizontal AAAAAAAAACgAAAAAKAAAAIAoAgAA0P8HAABA/wEAAAB9AAAAABQAAAAAAAAAqKCCCiqooIIKKgAAAAAAAAAUAAAAAH0AAABA/wEAAND/BwAAgCgCAAAAKAAAAAAoAAAAAAAAAA
arrows-to-axis-dashed-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAAAAAAAAAAEoQACAByjQAgAfKPQAqH8A/SqofwD9KgAfKPQAgAco0AIAAShAAAAAAAAAAAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
arrows-to-axis-horizontal AAAAAAAAACgAAAAAKAAAAIAoAgAA0P8HAABA/wEAAAB9AAAAABQAAAAAAAAAqKqqqiqoqqqqKgAAAAAAAAAUAAAAAH0AAABA/wEAAND/BwAAgCgCAAAAKAAAAAAoAAAAAAAAAA
arrows-to-axis-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAEoQACAByjQAgAfKPQAqH8o/Sqofyj9KgAfKPQAgAco0AIAAShAAAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
bot-check AAAAAAAAAAAAAACQGgAAAPAvAAAAQC0AAABUfRUAgP///wLQqqqqB+ABAEAL4AEAQAvg0UFHC/zRQQcH5NFBBwDgQQABJOABAAA90FUBXR/A/y/9BwCpGvQBAAAAAAAAAAAAAA
bot-minus AAAAAAAAAAAAAACQGgAAAPAvAAAAQC0AAABUfRUAgP///wLQqqqqB+ABAEAL4AEAQAvg0UFHC/zRQUcL5NFBBwfgQQABAeABAAAA0FUB/T/A/y+pKgCpGgAAAAAAAAAAAAAAAA
bot-plus AAAAAAAAAAAAAACQGgAAAPAvAAAAQC0AAABUfRUAgP///wLQqqqqB+ABAEAL4AEAQAvg0UEHBvzRQQcA5NFBRwHgQQDBAuABAMAC0FUB/T/A/y/pKwCpGsACAAAAwAIAAAAAAA
bot-x AAAAAAAAAAAAAACQGgAAAPAvAAAAQC0AAABUfRUAgP///wLQqqqqB+ABAEAL4AEAQAvg0UFHC/zRQQcH5NFBBgDgQQBQJOABAOA+0FUVgB/A///RHwCpauA5AAAAABAAAAAAAA
carets-from-axis-dashed-horizontal AAAAAAAAAH0AAABA/wEAANDDBwAA9AAfAAB8VT0AAPj/LwAAkKoGAAAAAAAAqKCCCiqooIIKKgAAAAAAAJCqBgAA+P8vAAB8VT0AAPQAHwAA0MMHAABA/wEAAAB9AAAAAAAAAA
carets-from-axis-dashed-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAAAtAHgAQH8o/QHQtyjeB/S0KB4fPLQAHjw8tAAePPS0KB4f0Lco3gdAfyj9AQAtAHgAAAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
carets-from-axis-horizontal AAAAAAAAAH0AAABA/wEAANDDBwAA9AAfAAB8VT0AAPj/LwAAkKoGAAAAAAAAqKqqqiqoqqqqKgAAAAAAAJCqBgAA+P8vAAB8VT0AAPQAHwAA0MMHAABA/wEAAAB9AAAAAAAAAA
carets-from-axis-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAACgAAAAtKHgAQH8o/QHQtyjeB/S0KB4fPLQoHjw8tCgePPS0KB4f0Lco3gdAfyj9AQAtKHgAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
carets-to-axis-dashed-horizontal AAAVAAAA+P8vAAC8qj4AALgALgAA4IILAACA6wIAAAC+AAAAABQAAAAAAAAAqKCCCiqooIIKKgAAAAAAAAAUAAAAAL4AAACA6wIAAOCCCwAAuAAuAAC8qj4AAPj/LwAAABUAAA
carets-to-axis-dashed-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAALgAAAAu/AIogD+sCyjgOi0uKLh4LXgALXgteAAteCwuKLh4rAso4Dr8AiiAP7gAAAAuAAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
carets-to-axis-horizontal AAAVAAAA+P8vAAC8qj4AALgALgAA4IILAACA6wIAAAC+AAAAABQAAAAAAAAAqKqqqiqoqqqqKgAAAAAAAAAUAAAAAL4AAACA6wIAAOCCCwAAuAAuAAC8qj4AAPj/LwAAABUAAA
carets-to-axis-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAACgAALgAKAAu/AIogD+sCyjgOi0uKLh4LXgoLXgteCgteCwuKLh4rAso4Dr8AiiAP7gAKAAuAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
chevrons-from-axis-dashed-horizontal AAAAAAAAAAAAAAAAfQAAAED/AQAA0NcHAADwQQ8AAGAACQAAAAAAAAAAAAAAqKCCCiqooIIKKgAAAAAAAAAAAAAAYAAJAADwQQ8AANDXBwAAQP8BAAAAfQAAAAAAAAAAAAAAAA
chevrons-from-axis-dashed-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAAAAAAAAAC0oeABAHyj0AdAHKNAH8AEAQA/wAQBAD9AHKNAHQB8o9AEALSh4AAAAAAAAAAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
chevrons-from-axis-horizontal AAAAAAAAAAAAAAAAfQAAAED/AQAA0NcHAADwQQ8AAGAACQAAAAAAAAAAAAAAqKqqqiqoqqqqKgAAAAAAAAAAAAAAYAAJAADwQQ8AANDXBwAAQP8BAAAAfQAAAAAAAAAAAAAAAA
chevrons-from-axis-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAAC0oeABAHyj0AdAHKNAH8AEoQA/wAShAD9AHKNAHQB8o9AEALSh4AAAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
chevrons-to-axis-dashed-horizontal AAAAAAAAEAAEAACwAA4AANCCBwAAgOsCAAAAvgAAAAAUAAAAAAAAAAAAAAAAqKCCCiqooIIKKgAAAAAAAAAAAAAAABQAAAAAvgAAAIDrAgAA0IIHAACwAA4AABAABAAAAAAAAA
chevrons-to-axis-dashed-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAAAAAAAAdAAoAB3gAiiAC4ALKOACAB4AtAAAHgC0AIALKOAC4AIogAt0ACgAHQAAAAAAAAAAAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
chevrons-to-axis-horizontal AAAAAAAAEAAEAACwAA4AANCCBwAAgOsCAAAAvgAAAAAUAAAAAAAAAAAAAAAAqKqqqiqoqqqqKgAAAAAAAAAAAAAAABQAAAAAvgAAAIDrAgAA0IIHAACwAA4AABAABAAAAAAAAA
chevrons-to-axis-vertical AAAAAAAAACgAAAAAKAAAAAAoAAAAACgAAAAAKAAAdAAoAB3gAiiAC4ALKOACAB4otAAAHii0AIALKOAC4AIogAt0ACgAHQAAKAAAAAAoAAAAACgAAAAAKAAAAAAoAAAAAAAAAA
cinema AFVVVQD0////H7yqqqo+LQAAAHgtAAoAeC1AvwB4LYDnB3gtgIcLeC2A5wd4LUC/AHgtAAoAeC0AAAB4vKqqqj70////H0BVVVUBAAUAUAD0/0H/H7zqw6s+HEDDATQAAAAAAA
circle-bounce AAAAAAAAAABAAQAAAPQLAAAAfC0AAAAdOAAAAB04AAAAfC0AAGD0CwAAeEABAAAuAABsQAsAAPjBAwAAwOcBAABAuwAAAAB+AAAAAD0AAAAALAAAAAAsAAAAAAQAAAAAAAAAAA
circle-person-arms-spread AAAAAAAAkP8GAAD9qn8AQB8A9AHQAhSAB/AAPAAPdAA8AB04UAAFLCzw6w84LIC+AjgsACgAOCwAPAA4OAD/ACx0wNcDHfDQQQcP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
doghouse AAAAAAAAABQAAAAAvgAAANDrBwAA+EEvAEAvAPgB4AcU0Av4kf9GL+zhlks70AEAQAfAAr6AA8CC64IDwNKChwPA0kGHA4DTQccCgNNBxwKA55bbAgD///8AAFRVFQAAAAAAAA
hand-truck AAAAAAAQAL0AAPyB7wEA1MPCAgBAh4PnAgBPS78HAB3uCw8ALL0AHQB4PAAsALB0ADgA4PFAPwDA0vUHAIDDfwAAQEsGAACAD5AHAPAv+QIAsPwvAADwvgEAANAPAAAAAAAAAA
house-arrow-left AAAAAAAAAL4AAACA6wIAAPCCDwAAfQB9AEAfAPQB0AMAwAe0AAAAHnQAAAAddICqAh100OsDHXTQAQEAdNABtAB00AF9AHTQAb8KdNABvwq05RZ9AOD/P7QAQFUVAAAAAAAAAA
house-arrow-right AAAAAAAAAL4AAACA6wIAAPCCDwAAfQB9AEAfAPQB0AMAwAe0AAAAHnQAAAAddICqAh100OsDHXTQAQEAdNAB4AF00AHQB3TQAeoPdNAB6g+05RbQB+D/P+ABQFUVAAAAAAAAAA
nigerian-naira AAAAAAAAAAAAAAAFAFAAAB4AoAAAfgCgAAC+AKAAANoCoABA76v6AdD///8HAF9t9QAAX3n1AND///8HQK/q+wEACoCnAAAKAL4AAAoAvQAACgC0AAAFAFAAAAAAAAAAAAAAAA
square-axis-dashed-horizontal AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB0QAAAABAAAAAAAqKCCCiqooIIKKgAAAAAAEAAAAAR0AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-axis-dashed-vertical AAAAAABAFShUAeB/KP0LtBUoVB50AAAAHXQAAAAddAAoAB10ACgAHXQAKAAddAAAAB10AAAAHXQAKAAddAAoAB10ACgAHXQAAAAddAAAAB20FShUHuB/KP0LQBUoVAEAAAAAAA
square-axis-horizontal AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB0QAAAABAAAAAAAqKqqqiqoqqqqKgAAAAAAEAAAAAR0AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-axis-vertical AAAAAABAFShUAeB/KP0LtBUoVB50ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB10ACgAHXQAKAAddAAoAB20FShUHuB/KP0LQBUoVAEAAAAAAA
stroke-width AAAAAABQVVVVBfD///8PUFVVVQUAAAAAAOD///8LtKqqqh50AAAAHbSqqqoe4P///wsAAAAAAEBVVVUB8P///w+0VVVVHnQAAAAddAAAAB20VVVVHvD///8PQFVVVQEAAAAAAA
warehouse-waves AAAAAAAAQL4BAADk6xsAQL4AvgHgCwDgC7wAAAAuLFRVFTgt/v+/eC1eVbV4HAoAoDQAAAAAAABAAUABBPQf5C+8b72+OeQL4AsAAAAAAAAE9BvgH7y+vr4+9AvkHxAAAAAAAA
jacket AAAVAAAA/f9/AID/qv8C4LIAjgu0sAAOHjzwAA88LNDDBzgsRetROC0KvqB4LQo8oHgtCiigeC0KKKB4LQoooHgtbii5eC1+KL14bQso4Hn8CyjgP5CuvroGAPz/PwAAQFUBAA
paint-gun AFQBAABA/38AAICrugAAgAOwAACAA7AAAIADsAAAQA98ADSQri5QEPz/f6AAbFX1ASRtVfUBJPz/f6AA8LouUBCwOB0ANHS8DwAAdLwGAAA4HQAAALwOAAAA+AsAAABAAAAAAA
box-dashed AAAAAAAAAL4AAADA6wMAAEFBQQCQCwDgBvACAIAP9AcA0B+0CgCgHnSAlgIdAED/AQAAADwAAHQAKAAddAAoAB10AAAAHfABAEAPkAso4AYAQWlBAADA/wMAAAC+AAAAAAAAAA
chocolate-bar AABVAAAA9P8HAAC4vhsAACwoPgAALCg4AAD8/z8AALy+PgAALCg4AAAsKDgAAL2+fgBAr6r6AYADAMACgJNBxgKA++vvAkBvvvkBACwAOAAALAA4AAC4qi4AAPT/HwAAAFUAAA
diagram-sankey AAAAAABQVVVVBfz///8/bPpXVTktgAsAeC0AbVV5/Av4/z+QPuCrBgC0gBsAANAC/hsAgJv/PwAA/wZ4kPpvAHj8vwGQOi0AQP8vLQD5GwBs6W8AAPy/BgAAUAEAAAAAAAAAAA
folder-network ABAAAAAA/gcAAECrrxoAgAP8/wGAA0DVAoADAMACgAMAwAKAAwDAAoADAMACgAMAwAKAV1XVAkD///8BAKS+GgAAACgAAAAAfQAAQFX/VQH0/9f/H5Cq66oGAAC+AAAAAAAAAA
folder-plus-corner AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0AqaovLQAAADgtAAAAeC0AAAB4LQAAADQtAAAAEC0AAMACLQAAwAItAADpKywAAP0/bFUVwAL4///AApCqakABAAAAAAAAAAAAAA
rectangle-landscape-play AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQABAHgtQC8AeC2A+wF4LYDXB3gtgNcHeC2A+wF4LUAvAHgtAAEAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
user-round-clock AAAAAAAAQAUAAAD0bwAAAH35AQAAC9ACAIAHgAcAgANABwCAAwACAEALAAAAAC4AqgEA/NH/C0C/8AEe0Ad4JDzwATg4OHgAOLg4PAA4UDgsALQALRwA4KsLBABA/wIAAAAAAA
circle-speed-lines AAAAAAAAAAAAAAAAAAAAAAAAAAAAAIBqAOAv9P8DkBp9QA8AAA8ALQBABwA4qEoHADioSgcAOABABwA4AAAPAC2QGn1AD9Av9PsDAACAagAAAAAAAAAAAAAAAAAAAAAAAAAAAA
graph-path AAAAAAAAAAAAAAAAAAAAAAAAQAYAAADQLwAAAOA4APQH4DkAuAvQHwAsDuAFAPgvsAAAvLp+AFAe4LsA9AvAsgBsC8C7ACwLQC4A+AcAAACQAQAAAAAAAAAAAAAAAAAAAAAAAA
hole AAAAAAAAAAAAAAAAAAAAAAAAAAAAkKoGAAD+/78A0BsA5Af0QWlBHzz5/288rG9V+Tr8AgCAP3wAAAA99AEAQB/QGwDkBwD+678AAJCqBgAAAAAAAAAAAAAAAAAAAAAAAAAAAA
package-arrow-bend-up-left AAAAAAAAAL4AAADg6wsAAP1BfgCQ7wv0BvBCfoAP9Av05h+0foC/HnT0lh8ddID/Ah10ADwAHXQAKAAddAAoFB10ABQ9BPACQB8AkB/A/xsAvYGvPgDgCx44AAAKODQAAAAAAA
app-window-mac-minus AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4LUoDAHgtBQEAeC0AAAB4LQAAAHgtAAAAeC0AAAAkLQAAAAAtAACpKiwAAP0/bFUVAAD4//8AAJCqagAAAAAAAAAAAAAAAA
app-window-mac-plus AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4LUoDAHgtBQEAeC0AAAB4LQAAADQtAAAAAC0AAMACLQAAwAItAADpKywAAP0/bFUVwAL4/7/AApCqakABAAAAAAAAAAAAAA
app-window-minus AAAAAAAAAAAAAJCqqqoG+P///y9sVdX2OWxV1fY5/f///3+tqqqqei0AAAB4LQAAAHgtAAAAeC0AAAAkLQAAAAAtAACpKiwAAP0/bFUVAAD4//8AAJCqagAAAAAAAAAAAAAAAA
app-window-plus AAAAAAAAAAAAAJCqqqoG+P///y9sVdX2OWxV1fY5/f///3+tqqqqei0AAAB4LQAAADQtAAAAAC0AAMACLQAAwAItAADpKywAAP0/bFUVwAL4/7/AApCqakABAAAAAAAAAAAAAA
columns-2-plus-left AAAAAABAVVVVAeD///8LtFV9VR50ACgAHRAAKAAdAAEoAB2AAygAHYADKAAd6GsoAB3oaygAHYADKAAdgAMoAB0AASgAHRAAKAAddAAoAB20VX1VHuD///8LQFVVVQEAAAAAAA
columns-2-plus-right AAAAAABAVVVVAeD///8LtFV9VR50ACgAHXQAKAAEdAAoQAB0ACjAAnQAKMACdAAo6St0ACjpK3QAKMACdAAowAJ0AChAAHQAKAAEdAAoAB20VX1VHuD///8LQFVVVQEAAAAAAA
file-text-sparkles AFAVAACA//8HANCq6i8A4AHQugDgAdDiAeAB0NYH4FHB/wfg8QOpB+BRAQAB4AEAAADg8f8PHeChqgo/4AEAAC7goaoABODx/6AA4AEA8ADgAQD9B9CqGvQBgP9/oAAAVAUAAA
image-sparkles AAAAAABAVdACAOD/8QcBtFXQAgd0AADgL3TgAuAvdLgLAAd0LA4AAXS4CxQAdOBCvx10ANDnH3QA9IEfdAB9AB50QB8AHXTQBwAddPQBAB20vVVVHuD///8LQFVVVQEAAAAAAA
list-x-corner AAAAAAAAAAAAAAAAAAAAoKqqCgD0//8PAAAAAAAAAAAAAAAAAAAAAAAAAAAAoKqqCgCgqqoKAAAAAAAAAAAAAQEAAECLBwAAAP0C9P8f+ACgqgruAgAAQEsHAAAAAQEAAAAAAA
plane-off AAAAAAAsAABABbgAAOQf4AIAfR3AC0AfHuAv0EcLsLng0Qfg5wL0AUCvC3wAAPgvGAAA8LkAAEB59AIA4C+9CwD0lr8uANDb4rkAAO7B9wIA/EH7CwC0AH4uABAAADgAAAAAAA
rectangle-horizontal-plus AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQAAAHgtACgAeC0AKAB4LYC+AngtgL4CeC0AKAB4LQAoAHgtAAAAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
rows-2-plus-bottom AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAd9Kqqqh/0qqqqH3QAAAAddAAUAB10ACgAHXQAKAAddND/Bx20gb5CHuAHKNALQAEoQAEAAAAAAA
rows-2-plus-top AAAAAABAAShAAeAHKNALtIG+Qh500P8HHXQAKAAddAAoAB10ABQAHXQAAAAd9Kqqqh/0qqqqH3QAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
screwdriver AAAAAAAAAACAHwAAAPQ+AAAAeDgAAAA4LQAAAPgPAAAArgYAAIALAABA5gIAAMC/AAAA4HkAAAC9tAAAQB9+AADQRwsAAPTRAwAAfPQBAAAsfQAAAHwfAAAA9AcAAABAAAAAAA
square-plus-corner AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAAdAAAoAB0AACgAHQAAPoKdAAA+gq0VRWgAOD/P6AAQFUVAAAAAAAAAA
train-high-speed AAAAAABUAQAAAPy/BgAAVOl/AAAA0PoHAADAQy8AVEELuAD8D37QA1Qt9O8PACxA+h/8HwAAPKgGAAA4AAAAADioqqqqL/z///8GAAAAAABUVVVVFfz///8/VFVVVRUAAAAAAA
trash-leaf AAAUAAAA0P8HAADwqg8AALAADgCg/qq/CuCrquoLgAMAwAKAAwCAAYBDggEAgIPDARmAgweQL4CDQ/46gAPSGziAA+ABOIADsCg4gAPwLzyAA/QHHkAb+KsLAH5o/gIAAAAAAA
bowl-chopsticks AAAAAAAAAAAAAAAAALAAAAAAdCQAqQA4OID/Ay0t0EILDg/QAQ6LB9ABjscC4Kvv+wv0qqqqH3QAAAAdsAAAAA7gAQBAC8ADAMADQB8A9AEAvVV+AAD8/z8AAFRVFQAAAAAAAA
elevator AAAAAAAAAAAAAAAAAAAAAKoqAADA//8AANDR0QEA4NHRQgvg0dHSL+DR0eI44NHRAgDg0dECAODR0eI44NHR0i/g0dFCC+DR0QIA/P//DwCoqqoKAAAAAAAAAAAAAAAAAAAAAA
globe-clock AAAAAAAAkEL/AgD90asLQB+0AC3QAjg4OPAAODg4dAA4tDg4sHgQPCyw8AEevPrR/wu8+gGqASywAAAkOLAABSx04AALHfDQQQcP0MLDgwdAX+v1AQD9/38AAJD/BgAAAAAAAA
rectangle-horizontal-play AAAAAAAAAAAAAAAAAAAAkKqqqgb4////LywAAAA4LQABAHgtQC8AeC2A+wF4LYDXB3gtgNcHeC2A+wF4LUAvAHgtAAEAeCwAAAA4+P///y+QqqqqBgAAAAAAAAAAAAAAAAAAAA
steering-wheel AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB24ARRALvyv//o/LPnXbzgsQNcBOCwA/wA4OAA8ACx0ACgAHfAAKAAP0AIogAdAHyj0AQD9vn8AAJD/BgAAAAAAAA
braces-sigma AAAAAAAABQBQAIAvAPgC0AYAkAfgAQBAC+ABFEAL4MH/Qwvg0atHC+CABwELuAAPAC74AA8AL+CABwEL4NGrRwvgwf9DC+ABVUAL4AEAQAvQBgCQB4AvAPgCAAUAUAAAAAAAAA
balcony AAAAAAAAgP8CAADwqg8AAHwAPQAAHQB0AABeVbUAAP7/vwAArr66AAAKKKAAAAoooAAACiigAFBfffUF9P///x/gtX1eC+C1KF4L4LUoXgvgtSheC9C6vq4HgP///wIAUFUFAA
boxing-glove AABQAQAAQP+/AADgq+oDALQAQAsAOAAADtAvAAAd8C4AAB10LAAAHXQsAAAddBwAAB10AAAAHbAAAAAd0AIAAA6AL6RCCwB5+McDALQAwAIAsADAAgDwquoBAND/vwAAAFUFAA
chevrons-down-up-offset AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAHQAcAAA8AF8AADABx8AAADfBwAAAPwBCQAAYEA/AAAA0PcAAAD00AMAAD1ADwAADQAdAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
chevrons-right-left-offset AAAAAAAAAAAQAAAAADwAAAAAHwAAAMAHAAAA8AEAAAB4AAAAAPQAAAAU0AMAAHxADwAA8AE9AADABxQAAAAfAAAAAC0AAABADwAAANADAAAA9AAAAAA8AAAAAAQAAAAAAAAAAA
mail-send AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAA4/QEAQH/tCwDgey1+AL00LfSWHwAtgP8CAC0AKEA+LQAA9D8tAIB/LSwAwAsdbFVBPw/4/w+0C5CqBvADAAAA0AIAAAAAAA
square-text-align-bottom-center AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB108P8PHXSgqgoddAAAAB10QKoBHXRA/wEddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-text-align-bottom-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB10+P8HHXSkqgIddAAAAB10pAIAHXT4AwAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-text-align-bottom-right AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB100P8/HXSAqhoddAAAAB10AJAaHXQA4D8ddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-text-align-middle-center AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10kKoGHXTw/w8ddEBVAR10ABQAHXRA/wEddABpAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-text-align-middle-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10pKoBHXT8/wcddFBVAB10UAAAHXT8AwAddKQBAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-text-align-middle-right AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAAAAddAAAAB10QKoaHXTQ/z8ddABVBR10AEAFHXQA8D8ddACQGh10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-text-align-top-center AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTw/w8ddKCqCh10AAAAHXRAqgEddED/AR10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-text-align-top-left AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXT4/wcddKSqAh10AAAAHXSkAgAddPgDAB10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
square-text-align-top-right AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTQ/z8ddICqGh10AAAAHXQAkBoddADgPx10AAAAHXQAAAAddAAAAB10AAAAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
stairs-arrow-down-left AAAAAAAAQAAAAADgAQAAILgAAAB0LgCgKvQLALgq9AcAOAD0LwA4AFAFoD4AAAD4HwAAACgAAAAAKAAAAJAuAAAA+B8AAABsAQAAACwAAABULQAAAPwfAAAAVAUAAAAAAAAAAA
stairs-arrow-up-right AAAAAAAAVQAAAID/AQAAAP0BAAAA/gGgKoDbAbgq4IIAOAC0AAA4ABAAoD4AAAD4HwAAACgAAAAAKAAAAJAuAAAA+B8AAABsAQAAACwAAABULQAAAPwfAAAAVAUAAAAAAAAAAA
baseball AAAAAAAAkP8GAAD9vn8AQB8s9AHQQh6AB/DADwAPdIAPAB047R4ALCy+AAA4/P8ART68QQD/PywAAL44OACkeyx0APQCHfAA8AMP0AK0gQdAHzj0AQD9vn8AAJD/BgAAAAAAAA
basketball AAAAAAAAkP8GAAD9vn8AQB8s9AHQCx3gB/AuD7gPdPgHLh048IMLLCz96wI4/B++QD68Ab70PyyA6384OODCDyx0uNAvHfAu8LgP0At04AdAHzj0AQD9vn8AAJD/BgAAAAAAAA
beach-ball AAAAAAAAkP8GAAD9qn8AQB9A/gHQAuDrB/AAvYAPdEAfgB840AfALiz0AOA5LHwAtDgsHgA9OGwLAB84uAPQByz0AvQBHfACfgAP0OsLgAdAvwH0AQD9qn8AAJD/BgAAAAAAAA
bowling AAAAAAAAAAD4AgAAAK4LAABABx0ApEoHHQD+CgsOwAsAXgvgQQD+C3TQAV4LOAAACw4sCoAHLSxFwwM8LADBAjgsAMACOHgAwAI48ADAAjjQB4ADLECvSqseAPgf/gsAAABQAA
football-helmet AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AFCqLiwA+P8fLABtVQAsAF5VACws/v8fOBSuqz50AE4HePAA769+0Jevr35A/wIeeABUALw+AAAA4B8AAAAAAA
football AAAAAAAAkP8GAAD9/38AQB999AHQAiiAB/AAPAAP9ED/AR/45tebL/y/AP4/PHgALTwstAAeOCzwAA84OOCqCyx04P8LHfC6Va4P0D8A/AdAfwD9AQD9qn8AAJD/BgAAAAAAAA
golf-ball AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAAAAPdAAAAB04AAAELCwAAA04LAAAADgsALAAOCwAUDg4OAABFCx0QIMBHfAAwAEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
ice-hockey AAAAAADg/wLAH7zqC+A+LAAPtDj9+w/4Pq2qDq0fLAAODg+8qktLB+D/gv8DAADQ9gEAAODwAAAAtHQAAAA4PACQqi4dAPj/Cw8ALCyABwAsLNACALy++gAA9P8vAAAAVAAAAA
ice-skate AAAAAAAAACgAAACQLwAAAP4uAABAGygAAIBDLgAAgNMvAACAQykAAIADPQAAgMP/BgCAg5ZvAIADAPgAgAMA0AKAAwDAAkCvqvoBAPmqbyQAtAAePZC6qq4f9P///wJAVVUFAA
shuttlecock AAABAAAA0H8AAADg+gAAALDQqgAAtOD/AgB4tMACADg8wAIALB7AAgBdC+AfAM4DvTmA/4EfeOD69AI4+OB/kD78g0/+G2wP/msALD1uAAA89AsAAPT6AgAA0L8AAAAAAAAAAA
table-tennis AAAAAAAAQP4bAAD0q74AAH0A4ANAHwBAC9AHAAAe4AEAACzwBwAAOLQfAAA4dHwAADiw8AEAOODBB/0vwANfry/QA/wDPPQB8AI4fPTRAjgs/dsDPLwf/q8f9AdQ/QcAAAAAAA
tennis-ball AAAAAAAAkP8GAAD9vn8AQB8s9AHQAh2AB/AADwAPdIAHAB044AIALCy9AAA4/B8AQD68AQD0PywAAH44OACACyx0ANACHfAA8AAP0AJ0gAdAHzj0AQD9vn8AAJD/BgAAAAAAAA
app-window-mac-x AAAAAAAAAAAAAJCqqqoG+P///y9sVVVVOSwAAAB4LUoDAHgtBQEAeC0AAAA4LQAAABAtAAAAAC0AABgYLQAAfC4tAADwCywAAOAHbFUFuB/4/z8sLJCqGgAAAAAAAAAAAAAAAA
app-window-x AAAAAAAAAAAAAJCqqqoG+P///y9sVdX2OWxV1fZ5/f///3+tqqqqei0AAAA4LQAAABAtAAAAAC0AABgYLQAAfC4tAADwCywAAOAHbFUFuB/4/z8sLJCqGgAAAAAAAAAAAAAAAA
circle-list AAAAAAAAkP8GAAD9qn8AQB8A9AHQAgCAB/AAQAEPdHD4Dx04EKQGLCwAAAA4LGCoCjgsYKgKOCwAAAA4OBCkBix0cPgPHfAAUAEP0AIAgAdAHwD0AQD9qn8AAJD/BgAAAAAAAA
display-port AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAEBVVVUA+P///y+sqqqqOi0AAAB4LaiqKngsqKoqeLgAAAB44KqqqjqA////LwBUVVUBAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
link-broken AAAAAAAALAAEAAAs0L8AACz06gMAAC1AC/wACQAOqAAAAB0AAAAAHgAFAAAPgAsAgAfQAgDgAfAAAFAAtAAAAAB0AAAAKrAAYAA/4AF4AADAmx84AAD+BzgAAAAAOAAAAAAAAA
link-horizontal-broken AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAED+Qb8B4KsA6gu0AAAAHjwAAAA8LAAAADgsAAAAODwAAAA8tAAAAB7gqwDqC0D+Qb8BAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
link-horizontal-off AAAAAAAsAAAAALgAAAAA4AIAAACACwAAAEAvQL8B4LsA6gu04AIAHjyACwA8LKAvADgsoL4AODwA4AI8tACACx3gqwAuBED+AbgAAAAA4AIAAACACwAAAAAuAAAAADgAAAAAAA
link-horizontal AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAED+Qb8B4KsA6gu0AAAAHjwAAAA8LKCqCjgsoKoKODwAAAA8tAAAAB7gqwDqC0D+Qb8BAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
link-interlocked AAAAAAAAAAAFAAAA0L8AAAD45QMAACxACwAAAAAOAEAFAB0A9G8AHQB++QEPgAvQgQfQQgfgAvBAb70AdAD5HwB0AFABALAAAAAA4AE4AADAWy8AAAD+BwAAAFAAAAAAAAAAAA
link-off AAAAAAAsAAAEALgA0L8A4AL06gOACy1ACwAuBAAOALgAAR0A4EIHHgCFCwEPgAsugAfQAr7QAfCA60IAtNCCCwB0QAAuALAAYLgA4AF44ALAmx+ACwD+BwAuAAAAADgAAAAAAA
person-arms-spread AAAAAAAAABQAAAAAfQAAAAC+AABABn2QAUC/Vf4BAPj/LwAAQH0BAAAAKAAAAAAoAAAAACgAAAAAPAAAAAC+AAAAQOsBAACAwwIAANCCBwAA4AALAACwAA4AABAABAAAAAAAAA
person-cycling AAAAAAAAAAAAAAAAAAUAAABALwAAAEA/AAAAABoAAAC0AAAAAP4BAACAyysAAMBDPgAAQA8AANAvLfgHtLoorh4s4CgLOCzQaQc4LOBVCzi4uQBuLuAvAPgLAAUAUAAAAAAAAA
person-ellipse AAAAAAAAAH0AAAAAvgAAAAB9AAAAAAAAAAAAfQAAAID/AgAA0L4HAADwKA8AAHAoDQAAAH0AAAAJvmAA0A/r8Af4QddBLyxA1wE4LECCATj4AQBALtCvqvoHAPn/bwAAAAAAAA
person-height AAAAAAAAEAAAAAD4AKQGAPwB+B8AtABQAQAAAAABAP0BwB9A/wtABsC3HgAA4LU8pAq0tLSkCiC0UAAAAPgAQAYA7QLAHwCOAwABAEsHQAFABwv4H4ADDqQGAAEEAAAAAAAAAA
person-running AAAAAAAAAFAAAAAA+AEAAAD4AQAAALQAAAAAFAAAAOD/AgAAuK4HAAAtHq4BAAoP/QEAAAsAAAAAHwAAAAB9AAAAkOABAADw0AIA0H/QAgCQGtACAAAAwAEAAABAAAAAAAAAAA
person-sitting AAAAAAAAAAEAAADACwAAANAPAAAAgAcAAAAAAAAAAEADAAAASgcAAABOBwAAAA0LAAAAHV8BAAAc/i8AACykPgAAOAA4AAD0ajgAAJBqOAAAAAA4AAAAADgAAAAAEAAAAAAAAA
person-swimming AAAAAAAAAAAAAAAFAAAAAA4AAQAADsALAAAt0A8AAHiACwAA8AYAAACAvwAAAIDnBwAA4EIPAAT0G/0fvL6+vj70C+QfEAAAAAAAAOAL4BtsvX65Pvgf9B8QQAFAAQAAAAAAAA
person-walking-cane AAAAAAAAQAAAAADwAwAAAPADAAAA4AIAAAAQAAAAQP4DAADQuwsAAOB1HgAAtHS4AgAgOKALAAC0AB0AANADeAAASge0AAALC9ABQAsOgAfgAy1AC7QALAAdEAAAAAQAAAAAAA
person-walking-stick AAAAAAAAABQAAAAAfQAAAAC+AAAAAH0AAAAAAQAAAOR/AAAAvesBAABP1wIAQIeDmwFAwgL+AgCAB9ACAEAvwAIAILjAAgA44MACAC3QwgKAH4DDAtACQMcCQAAAQQAAAAAAAA
person-walking AAAAAAAAAEAAAAAA4AMAAADwBwAAANACAAAAEAAAAID/AgAA4LoLAAC0OB4AADgsvQAAGB2kAAAALQAAAAD0AQAAQNEHAADAAgsAAOABHgAAuAAsAAAeADgAAAAAEAAAAAAAAA
person-wheelchair-mobility AAAAAAAAAAAEAAAAAC8AAFBAPwAA+AseAABuvgAAgAf0AQBAAbQAAACkPgAAAPwvKQAAFPm/AIAA4KEA0AHQoQDQAdChANAB0KEAwANAoABAbwpQAAD9DwAAAEABAAAAAAAAAA
person-wheelchair AAAAAAAAQAAAAADwAwAAAPADAAAA4AIAAAAAAAAAANABAAAA0AEAAADQagAAANB/AACA0wEAAMDSVgEA0MH/DwDQAVUdANABACwAwANweABAX330AgD9H5ABAFABAAAAAAAAAA
person AAAAAAAAABQAAAAAfQAAAAC+AAAAAH0AAAAAAAAAAAC+AAAAwP8DAADgaQsAALQoHgAAPCg8AAAUPBQAAAB9AAAAAP8AAABA1wEAAIDDAgAAwIIDAADQQQcAAEAAAQAAAAAAAA
persons-holding-hands AAAAAAAAFAAQAAB+AL0AAH4AvQAALQB4AAAAAAAAAL4AvgDA/4L/A/Ct63oPeCy+OC0sLDw4OBgsFDgkAH4AvQAAuwDuAEDnANsBwNOCxwPQwsODB9CBw0IHQABBAAEAAAAAAA
square-list AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXQAQAEddHD4Dx10EKQGHXQAAAAddGCoCh10YKgKHXQAAAAddBCkBh10cPgPHXQAUAEddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
search-sparkles AAAAAAAAAEEHAADkww8AAL5BBwCACwCAAdACAMAC4AAA+B+wAADkB3QAAMACdAAAAAB0AAAAALAAANAA4AEA8ADABwB4AEBvQL8AAPj/5wIAQGqACwAAAAAeAAAAAAQAAAAAAA
bug-stop AAAAAAAAsBQOAADg/wsAIMDXAwh00EEHHbDg/wsO4LqqrguAHwD0AgAOFLAAAAoooAD8CygAAKgLKFAFAA4o/T8AHiheOcA/KB544PUtHni00C9eOXQAFf0/EAAAVAUAAAAAAA
bug-x AAAAAAAAsBQOAADg/wsAIMDXAwh00EEHHbDg/wsO4LqqrguAHwD0AgAOFLAAAAoooAD8CyigAKgLKAAAAA4oBAQAHigtHsA/KPgH4PUt8AK00C+4C3QAFR0eEAAABAQAAAAAAA
grid-lines-horizontal AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAUFVVVQX0////H1BVVVUFAAAAAAAAAAAAAFBVVVUF9P///x9QVVVVBQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
grid-lines-vertical AAAAAAAAQAABAADQQQcAANBBBwAA0EEHAADQQQcAANBBBwAA0EEHAADQQQcAANBBBwAA0EEHAADQQQcAANBBBwAA0EEHAADQQQcAANBBBwAA0EEHAADQQQcAAEAAAQAAAAAAAA
grid-lines AAAAAAAAQAABAADQQQcAANBBBwAA0EEHAADQQQcAUOWWWwX0////H1DlllsFANBBBwAA0EEHAFDlllsF9P///x9Q5ZZbBQDQQQcAANBBBwAA0EEHAADQQQcAAEAAAQAAAAAAAA
hands-folded AAAAAAAA0OsHAADwvg8AALQoHgAAtCgeAAC0KB4AAHQoHQAAOCgsAAA8KDwAACwoOAAALSh4AAAfKPQAwAc80AP4AX1AL3xA/wE99NHDRx/Q9wDfB0A/APwBAC0AeAAAAAAAAA
house-plus-center AAAAAAAAAL4AAACA6wIAAPCCDwAAfQB9AEAfAPQB0AMAwAe0ABQAHnQAKAAddAAoAB100P8HHXSAvgIddAAoAB10ACgAHXQAAAAddAAAAB20VVVVHuD///8LQFVVVQEAAAAAAA
navigation-vertical-off AAAAAAAsAH0AALgAvgAA4ELrAQCAC8ICAAAugAMAALhABwAA8AIPAAD0Cx4AADguCAAALLgAAAAd4AIAAA+ACwBABwAuAIADabgAwNL/5wLQ/kH/C9AfAPQvAAEAQDkAAAAAAA
navigation-vertical AAAAAAAAAH0AAAAAvgAAAEDrAQAAgNcCAADAggMAANBBBwAA8AAPAAC0AB4AADgALAAALAA4AAAdAHQAAA8A8ABABwDQAYADacACwNL/hwPQ/kG/B9AfAPQHAAEAQAAAAAAAAA
rectangle-vertical-arrow-down AFBVBQAA/v+/AECrquoBgAMAwAKAAwDAAoADAMACgAMAwAKAAyjAAoADKMACgINpwgKAw//DAoBD/8ECgAN9wAKAAwDAAoADAMACgAMAwAKAAwDAAkCrquoBAP7/vwAAUFUFAA
user-round-stethoscope AAAAAAAAABQAAACA/wIAAOCWCwAAdAAdAAA8ADwAACwAOAAALAA4AAB4AC0AAPBBDwAA0P8HAAD06x8AAL7QugBAv9DiAcC30MID0LLwhwfQYXhOB9AAKA0HQAAABAEAAAAAAA
calendar-rss AAAAAABAtVVeAeD///8LtLVVXh50cAANHXQAAAAdtFVVVR70////H7RVVVUedAAAAB10AOAGCHQAoH8AdAAA9AF0AJDBB3QA4EsLdAAAHg60VRA8HeD/sTgdQFUQEAQAAAAAAA
camcorder-off AAAAAAAsAAAAALgAAAAA4EILAADgCz4AALQutFUAPLzg/x8s7kKqPiyOCwB4LP4vAHg4qLgAePQA+AI44Kv/Czzg/v8vGOAAeLkA0FUt4ALA/x+ACwCpBQAuAAAAADgAAAAAAA
camcorder AAAAAAAAAAAAAABkAQAAgP8LAADgVj4AALQAtFUAPPjh/x8s7tOqPiyO0wJ4LP7SAXg4qOAAePQAuAB44Ku/qj7g/v//H+AAeFUB0FUtAADA/x8AAACpBQAAAAAAAAAAAAAAAA
image-exclamation-point AAAAAABAVVVVAeD///8LtFVVVR50AAAAHXTgAgAddLgLAB10LA4AHXS4CxQEdOBCfwB0ANAXHXQA9AEddAB9AB10QB8AHXTQBwAddPQBAAC0vVUVBOD//z8dQFVVFQQAAAAAAA
big-wave AAAAAAAAQAUAAAD5bwAAQG/5AADgAvQBALgAvwAALIAHAAAAwAIAAADQAQAAANABAAAAwAPkG2xFX74++Av9GxBAAVAAAAAAAAAAAOAL4BtsvX69Pvgf9B8QQAFAAQAAAAAAAA
house-crack-ground AAAAAAAAAOQHAABAvh4AAOQLPAAAvQC0AAAOAOABAAsAwANABxVAB4AD/wELwEPXQgfAgtOBA+TW0sEC/P/70BZUVf/mPwDAm/8GANADFAAAQAsAAACACwAAANACAAAAAAAAAA
volcano AAAAAAAAAShAAIAfKPQCAD0ofAAAdCgdAAAAAAAAAEAAAQAA4OsLAACwvg4AAHQAHQAAOAAsAAB8ADgAAP0HeQAAX0//AIAHTtcC0AKehwfwAP0CD3gAUAAtLAAAADgAAAAAAA
circle-dollar-sign-off AAAAAAAskP8GALjgqn8A4AIA9AHQCyiAB/AuKAEPdLjQDx048EIGLCzwCwA4LOAvADgsgL4AOCwA4AI4OJDqCyx08P8vGPBAPbgA0AIo4AJAHwD0CwD9qn8uAJD/BjgAAAAAAA
circle-small-off AAAAAAAsAAAAALgAAAAA4AIAAACAC6gBAAAu+AsAALwALgAA/QJ4AACOC7AAAA4usAAADrigAAAO4AIAAC2ACwAAuAAvAADg/78AAECq4QIAAACACwAAAAAuAAAAADgAAAAAAA
circles-small AAAAAAAAAEAFAAAA9H8AAAB+5QIAQAuABwDAAgAOANABAB0A0AEAHYDTAQAd0MICAA+wQAuAB3QAbuUCdAD0fwB0AEAFALAAAAAA0ALgAACAW7kAAAD9HwAAAFABAAAAAAAAAA
clock-x AAAAAAAAkP8GAAD9qn8AQB8A9AHQAiiAB/AAKAAPdAAoAB04ACgALCwAKAA4LAB4ADgsAPgCOCwAkAckOAAAAAB0AAAkJPAAALg90AIA4B9AHwDQCwD9avQuAJC/eDgAAAAAAA
duck AAAAAAAAAFAAAAAA/QsAAEBfPgAAwAP0CgDQQfAuANDBsTgAwALwPgCAB/gfpOoPvgG8qgbkAiwAAIADPAAAQAe0AABAC+CvAEAHwK8AwANAHwD0AQD9qn8AAND/BwAAAAAAAA
folder-box AAAAAABQFQAAAPT/AQAAbNUHAAAsQK+qCi0AqaouLQAAADgtAAAANC0AAGgQLQBA/wItAPCGHy0A+AE+LQD42z8tAGj+eSwAKDh4bAU4ODj4v/Q5LpBq0P8LAAAAvgEAAAAAAA
hammer-ball-peen AAAAAAAAQC8AAADA+wYAANDRfwAAwAP1AABAC9ABAAAOwAIAAA7AAwBAD0AvANBLCj0A9O5/HwB9+PUHQB994AHQRx8AAPTRBwAAfPQBAAAsfQAAALwfAAAA9AcAAAAAAAAAAA
shield-arrow-right-enter AAAAAAAAAH0AAACQ6wYAQP6CvwHQKwDoB+ABAEAL0EAAQAtA0AJACwCAC0ALkKovQAuQqi9ACwCAC0AHQNACQAfAQgCAA4AHANACAB8A9AAAvQB+AADg6wsAAEC+AQAAAAAAAA
table-dictionary AAAAAABAVVVVAeD///8LtOVWVR500AEAHXTQAQAdtOVWVR70////H7TlVlUedNABAB100AEAHbTlVlUe9P///x+05VZVHnTQAQAddNABAB205VZVHuD///8LQFVVVQEAAAAAAA
trowel AAAAAAAAAAAAAAAAAAAFAAAA5D8AAOS/OQAA/gY8AAALACwAAB4EHQAAfA8OAAD1BwsA/v9HB4D7fp8D4NIB/AK44ACgACx4AAAAbB4AAAD4BwAAAFABAAAAAAAAAAAAAAAAAA
user-question-mark AAAAAAAAAAUAAADQvwAAAPTlAgAAOIADAAAsQAcAACxABwAAeMADAADw+gEAAIBvAAAAAADgBwBQFbgPAP6/FB2AWxVAD9ACAMAH0AEAQADgAQBAANAAAMACQAAAQAAAAAAAAA
user-round-question-mark AAAAAAAAAAUAAADgvwAAALjlAwAALUALAAAOAA4AAAoADgAADgAOAAAdAAsAAHzQBwAA9P+BGwD96uE+QB8AUDjQAwAAPeABAAALsAAAAAF0AAAAAXQAAAAHEAAAAAEAAAAAAA
wardrobe AFBVFQCA////AtCqvqoH4AEoQAvgAShAC+ABKEAL4BEoRAvgcShNC+ARKEQL4AEoQAvgAShAC+ABKEAL4Kq+qgvg////C+BVVVUL4FVVVQvg////C+CqqqoL0AAAAAcAAAAAAA
leather AAAEAAAAQP8BAACA6wIAgOqCqwLQvwD+B+AAAAAL4AEAQAvAAwDAA0ALAOABAAsA4AAACwDgAEALAOABwAMA0APgAQBAC+AAAAAL0PqCrweA7+v6AgAAfgAAAAA8AAAAAAAAAA
egg-crack AAAAAAAAQP8BAADg7wsAALgdLgAALS14AAAPuPAAQAe00AGAA33AAsACHoAD0AEuQAfQAShAB+ABAEAL0AEAQAfQAQBAB8ADAMADQAsA4AEALgC4AAD4qi8AAJD/BgAAAAAAAA
]=]
for name,mask in masks:gmatch("([%w%-]+) ([%w%+/]+)") do catalog[name]=mask end

return Trident.new({Name="Trident", Accent=Color3.fromRGB(24,224,199), Key=Enum.KeyCode.LeftAlt})

