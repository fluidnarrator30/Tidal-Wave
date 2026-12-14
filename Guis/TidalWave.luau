local cloneref = cloneref or function(object)
	return object
end

local function getService(service)
	return cloneref(game:GetService(service))
end

local RunService: RunService = getService('RunService')
local HttpService = getService('HttpService')
local Players: Players = getService('Players')
local CoreGui: CoreGui = getService('CoreGui')
local TweenService: TweenService = getService('TweenService')
local InputService: UserInputService = getService('UserInputService')
local TextService: TextService = getService('TextService')
local MarketplaceService: MarketplaceService = getService('MarketplaceService')
local GuiService: GuiService = getService('GuiService')

local TextGUI, Components, ModulesTopBar, ThemesDropdown
local PrevMenu, HudMenu, GuiMenu, ConfigMenu, FriendsMenu, MenuOptions, ProfilesMenu
local Gui, Tooltip, TopBar, GuiScale, Modal
local NotificationHolder, HudFolder, CategoryHolder, MenuHolder, ColorPickerHolder, MobileButtonHolder, CurrentColorPicker, ColorPickerHidMenuOptions

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
const IS_STUDIO = RunService:IsStudio()
const RICH_TEXT_STRING_MATCH = '<[^<>]->'

local textBoundParams = Instance.new('GetTextBoundsParams')
textBoundParams.Width = math.huge

local UDim2 = table.clone(UDim2)
UDim2.zero = UDim2.new()

local UDim = table.clone(UDim)
UDim.zero = UDim.new()

local TidalWavePath = shared.TidalWavePath
local TidalWave = shared.TidalWave
local Libraries = TidalWave.Libraries
local BuiltInThemes = Libraries.Themes
local Signal = Libraries.Signal
local Color3 = Libraries.Color3
local table = Libraries.table
local Maid = Libraries.Maid
local Util = Libraries.Util
local loopClean = Libraries.LoopClean
local httpGet = Libraries.HttpGet

local restorefunction = Util.restorefunction

local Lucide = IS_STUDIO and require(TidalWavePath.Libraries.Lucide) or loadstring(httpGet('https://raw.githubusercontent.com/notpoiu/lucide-roblox-direct/refs/heads/main/source.lua'), 'Lucide')()
local loadstring = IS_STUDIO and require(TidalWavePath.Libraries.Loadstring) or loadstring
local getcustomasset = getcustomasset or function(Path)
	return `rbxasset://{Path}`
end
local gethui = gethui or function()
	return CoreGui or localPlayer:FindFirstChildOfClass('PlayerGui')
end
local queueonteleport = queueonteleport or queue_on_teleport
local readfile, isfile, writefile, delfile, listfiles = readfile, isfile, writefile, delfile, listfiles

if IS_STUDIO then
	local fs = require(TidalWavePath.Libraries.FileSystem)
	readfile = fs.readfile
	isfile = fs.isfile
	writefile = fs.writefile
	delfile = fs.delfile
	listfiles = fs.listfiles
end

TidalWave.CategoryAnimations = true
TidalWave.Profile = 'Default'
TidalWave.Version = '2.5.0'
TidalWave.Theme = 'TidalWave'
TidalWave.RGB = {
	Speed = 1,
	Spread = 1,
	RefreshRate = 60,
	Table = {
		Linear = {},
		Gradient = {
			All = {}
		},
	},
}
TidalWave.Notifications = {
	Enabled = true,
	HorizontalAlignment = 'Right',
	VerticalAlignment = 'Bottom',
	FillDirection = 'Up',
	CornerRadius = 6,
	Durations = {
		ModuleToggled = 2,
		Info = 5,
		Warning = 7.5,
		Error = 10,
	},
}
TidalWave.Tooltip = {
	Enabled = true,
	TextSize = 16,
}
TidalWave.Profiles = {}
TidalWave.Friends = {}
TidalWave.PressedKeys = {}
TidalWave.ActiveKeybinds = {}
TidalWave.Menus = {}
TidalWave.Modules = {}
TidalWave.Buttons = {}
TidalWave.Categories = {}
TidalWave.CategoryList = {}

TidalWave.Fonts = {
	Regular = Font.fromEnum(Enum.Font.Gotham),
	Medium = Font.fromEnum(Enum.Font.GothamMedium),
	Bold = Font.fromEnum(Enum.Font.GothamBold)
}

TidalWave.Themes = table.clone(BuiltInThemes)

local function run(fn)
	return fn()
end

local searchMatches = {}
local listeningObjects = {
	Colors = {},
	Fonts = {
		Regular = {},
		Medium = {},
		Bold = {},
	},
	FontSizes = {}
}

for category, colors in BuiltInThemes.TidalWave do
	listeningObjects.Colors[category] = {}

	for name, color in colors do
		listeningObjects.Colors[category][name] = {}
	end
end

local guiObjectBackgroundProperties = {
	Frame = {'BackgroundColor3', 'BackgroundTransparency'},
	ScrollingFrame = {'BackgroundColor3', 'BackgroundTransparency'},
	TextButton = {'BackgroundColor3', 'BackgroundTransparency'},
	TextLabel = {'BackgroundColor3', 'BackgroundTransparency'},
	TextBox = {'BackgroundColor3', 'BackgroundTransparency'},
	ImageLabel = {'ImageColor3', 'ImageTransparency'},
	ImageButton = {'ImageColor3', 'ImageTransparency'},
	UIStroke = {'Color', 'Transparency'},
}

local guiObjectTextProperties = {
	TextLabel = {'TextColor3', 'TextTransparency'},
	TextButton = {'TextColor3', 'TextTransparency'},
	TextBox = {'TextColor3', 'TextTransparency', 'PlaceholderColor3'},
}

local function listenColor(object: GuiObject, colors: {string}, fn: () -> ()?)
	for _, colorPath in colors do
		local colorCategory, colorType = table.unpack(colorPath:split('/'), 1, 2)
		listeningObjects.Colors[colorCategory][colorType][object] = fn or 'None'
	end
end

local function listenFont(object: GuiObject, font: 'Regular' | 'Medium' | 'Bold', fn: () -> ()?)
	listeningObjects.Fonts[font][object] = fn or 'None'
end

local function stopListeningFont(object: GuiObject)
	for _, fontCategory in listeningObjects.Fonts do
		for listenedObject in fontCategory do
			if listenedObject == object then
				fontCategory[object] = nil
				return
			end
		end
	end
end

local function stopListeningObject(object: GuiObject)
	for _, colorCategory in listeningObjects.Colors do
		for _, listenedObjects in colorCategory do
			for listenedObject in listenedObjects do
				if listenedObject == object then
					listenedObjects[listenedObject] = nil
					return
				end
			end
		end
	end
end

local function getCurrentTheme()
	return TidalWave.Themes[TidalWave.Theme]
end

local function getColor(colorPath)
	local CurrentTheme = getCurrentTheme()
	if CurrentTheme then
		local CurrentColor
		for _, str in colorPath:split('/') do
			CurrentColor = (CurrentColor or CurrentTheme)[str]
			if not CurrentColor then
				return Color3.White
			end
		end

		return CurrentColor.Color, CurrentColor.T
	else
		return Color3.White
	end
end

local function setColor(colorPath, color, transparency)
	local currentTheme = getCurrentTheme()
	if currentTheme and not BuiltInThemes[TidalWave.Theme] then
		local colorCategory, colorType = table.unpack(colorPath:split('/'), 1, 2)
		if color.R > 1 or color.G > 1 or color.B > 1 then
			color = {R = color.R / 255, G = color.G / 255, B = color.B / 255}
		end
		currentTheme[colorCategory][colorType] = Color3.fromRGBT(color.R * 255, color.G * 255, color.B * 255, transparency or currentTheme[colorCategory][colorType].Transparency or 0)

		local propertyTbl = colorCategory == 'Text' and guiObjectTextProperties or guiObjectBackgroundProperties
		for object, fn in listeningObjects.Colors[colorCategory][colorType] do
			local properties = propertyTbl[object.ClassName]
			local colorProperty, transparencyProperty = properties[1], properties[2]
			if typeof(fn) == 'function' then
				fn()
			else
				object[colorProperty] = color
				if transparencyProperty then
					object[transparencyProperty] = transparency
				end
			end
		end
	end
end

local function getFont(FontName)
	return TidalWave.Fonts[FontName]
end

local function setFont(FontType, NewFont)
	TidalWave.Fonts[FontType] = NewFont

	for Object, fn in listeningObjects.Fonts[FontType] do
		if typeof(fn) == 'function' then
			fn()
		else
			Object.FontFace = NewFont
		end
	end
end

local function addCorner(object: GuiObject, cornerRadius: UDim)
	local corner = Instance.new('UICorner')
	corner.CornerRadius = cornerRadius
	corner.Parent = object
end

local function getTextBounds(Text: string, TextSize: number, Font: Font?, Width: number?): Vector2
	textBoundParams.Text = Text
	textBoundParams.Size = TextSize
	textBoundParams.Font = Font or getFont('Regular')
	textBoundParams.RichText = Text:match('<[^<>]->') ~= nil

	return TextService:GetTextBoundsAsync(textBoundParams)
end

local function createTopBarButton(properties)
	local self = {}

	local TextWidth = math.max(getTextBounds(properties.Name, 24).X + 10, 80)

	local Button = Instance.new('TextButton')
	Button.Text = properties.Name
	Button.Name = properties.Name
	Button.LayoutOrder = #TopBar:GetChildren()
	Button.Size = UDim2.fromOffset(TextWidth, 36)
	Button.BackgroundColor3 = getColor('Background/Button')
	Button.BackgroundTransparency = 0.25
	Button.BorderSizePixel = 0
	Button.TextColor3 = getColor('Text/Primary')
	Button.AutoButtonColor = false
	Button.FontFace = getFont('Regular')
	Button.TextSize = 24
	Button.Parent = TopBar
	addCorner(Button, UDim.new(0, 9))
	listenColor(Button, {'Background/Button', 'Text/Primary'}, function()
		Button.BackgroundColor3 = TidalWave.SelectedTopBar == Button and getColor('Background/ButtonHover') or getColor('Background/Button')
		Button.TextColor3 = getColor('Text/Primary')
	end)
	listenFont(Button, 'Regular')

	TopBar.Size += UDim2.fromOffset(TextWidth + 8, 0)

	local Info = TweenInfo.new(0.1)

	function self:Select(...)
		if CurrentColorPicker then
			CurrentColorPicker.Visible = false
			CurrentColorPicker = nil
		end

		for _, Obj in TopBar:GetChildren() do
			if Obj:IsA('TextButton') then
				if Obj == Button then
					local HoverColor = getColor('Background/ButtonHover')
					if Obj.BackgroundColor3 ~= HoverColor then
						TweenService:Create(Button, Info, {BackgroundColor3 = HoverColor}):Play()
					end

					if properties.Function then
						properties.Function(...)
					end
				else
					local ButtonColor = getColor('Background/Button')
					if Obj.BackgroundColor3 ~= ButtonColor then
						TweenService:Create(Obj, Info, {BackgroundColor3 = ButtonColor}):Play()
					end
				end
			end
		end
		TidalWave.SelectedTopBar = Button
	end

	Button.MouseButton1Click:Connect(self.Select)

	self.Object = Button

	return self
end

const GUICHECK_BLACKLIST = {
	Tooltip = true,
	Cursor = true
}

local function guiCheck(GuiObject)
	local Parent = Gui.Parent:IsA('BasePlayerGui') and Gui.Parent or CoreGui
	local MouseLocation = InputService:GetMouseLocation() - GuiService:GetGuiInset()
	local Objects = Parent:GetGuiObjectsAtPosition(MouseLocation.X, MouseLocation.Y)

	for _, Obj in Objects do
		if Obj == GuiObject then
			return true
		elseif Obj.Visible and Obj.BackgroundTransparency ~= 1 and Obj.Active and Obj.Interactable and not GUICHECK_BLACKLIST[Obj] and Obj:IsDescendantOf(Gui) then
			return false
		end
	end

	return false
end

local function removeTags(Str)
	return Str:gsub(RICH_TEXT_STRING_MATCH, '')
end

local function hasRichText(str: string): boolean
	return str:match(RICH_TEXT_STRING_MATCH) ~= nil
end

local function addTooltip(button: GuiObject, text, skipGuiCheck)
	if typeof(text) == 'table' then
		text = table.concat(text, '\n')
	end

	if typeof(text) == 'string' and text:match('%w') then
		const HAS_RICH_TEXT = hasRichText(text)

		local function mouseMoved(x, y)
			if not TidalWave.Tooltip.Enabled then return end
			y -= Tooltip.AbsoluteSize.Y
			if x + Tooltip.AbsoluteSize.X > camera.ViewportSize.X then
				x -= Tooltip.AbsoluteSize.X
			end
			Tooltip.Position = UDim2.fromOffset(x / GuiScale.Scale, y / GuiScale.Scale)
			Tooltip.Visible = skipGuiCheck or guiCheck(button)
		end

		button.MouseEnter:Connect(function(x, y)
			if not TidalWave.Tooltip.Enabled then return end
			local textBounds = getTextBounds(text, Tooltip.TextSize * GuiScale.Scale, Tooltip.FontFace) / GuiScale.Scale
			Tooltip.Text = text
			Tooltip.Size = UDim2.fromOffset(textBounds.X + 10, textBounds.Y + 8)
			Tooltip.RichText = HAS_RICH_TEXT
	
			mouseMoved(x, y)
		end)
	
		button.MouseMoved:Connect(mouseMoved)
		button.MouseLeave:Connect(function()
			Tooltip.Visible = false
			Tooltip.RichText = false
		end)
	end
end

local function AddHighlight(object: GuiObject, customColor: string?, skipGuiCheck: boolean?)
	local function mouseEnter()
		if not skipGuiCheck and not guiCheck(object) then return end
		
		local color, transparency = getColor('Background/ButtonHover')
		object.BackgroundColor3, object.BackgroundTransparency = color, transparency
	end

	local function mouseLeave()
		if searchMatches[object] then return end

		local color, transparency = getColor(customColor or 'Background/Button')
		object.BackgroundColor3, object.BackgroundTransparency = color, transparency
	end

	object.MouseEnter:Connect(mouseEnter)
	object.MouseLeave:Connect(mouseLeave)

	if not skipGuiCheck then
		object.MouseMoved:Connect(function()
			if guiCheck(object) then
				if object.BackgroundColor3 ~= getColor('Background/ButtonHover') then
					mouseEnter()
				end
			else
				mouseLeave()
			end
		end)
	end
end

local function setIcon(Obj, IconName)
	local Icon = Lucide.GetAsset(IconName)
	Obj.Image = Icon.Url
	Obj.ImageRectOffset = Icon.ImageRectOffset
	Obj.ImageRectSize = Icon.ImageRectSize
end

local function Notify(properties)
	TidalWave:Notify(properties)
end

local function NotifyPoopSploit(functionName: string)
	Notify({
		Title = 'Poop Sploit',
		Text = `Your executor doesn't support '{functionName}'`,
		Type = 'Error',
		Duration = 5,
	})
end

local function getAssetFromText(text: string): (string?, string?)
	local rbxAsset = text:match('^rbxassetid://%d+$')
	if rbxAsset then
		return rbxAsset
	end

	local id = text:match('^%d+$')
	if id then
		return `rbxassetid://{id}`
	end

	if not getcustomasset or text == '' then
		return nil
	end

	local checked = false
	local exists = false
	if isfile then
		checked = true
		exists = isfile(text)
	end
	
	if checked then
		if exists then
			return getcustomasset(text)
		else
			return nil, 'File not found'
		end
	else
		local success, result = pcall(function()
			return getcustomasset(text)
		end)

		if success and result and result ~= '' then
			return result
		else
			return nil, result
		end
	end
end

local function checkPlayer(player: Player, name: string): boolean
	name = name:lower()
	local playerName, displayName = player.Name:lower(), player.DisplayName:lower()
	local subCheck = playerName:sub(1, #name) == name or name:sub(1, #playerName) == playerName or displayName:sub(1, #name) == name or name:sub(1, #displayName) == displayName
	local matchCheck = (playerName:match(name) or name:match(playerName) or displayName:match(name) or name:match(displayName)) ~= nil
	return subCheck or matchCheck
end

local function findPlayer(name: string): Player?
	if typeof(name) ~= 'string' then return end
	name = name:lower()
	
	for _, player in Players:GetPlayers() do
		if player == localPlayer then continue end
		if player.Name:lower():sub(1, #name) == name then
			return player
		elseif player.DisplayName:lower():sub(1, #name) == name then
			return player
		end
	end
	
	return nil
end

local function getFullPlayerName(player: Player): string
	return player.DisplayName == player.Name and player.Name or `{player.DisplayName} (@{player.Name})`
end

local function tableToUDim2(tbl)
	return UDim2.new(tbl.X.Scale, tbl.X.Offset, tbl.Y.Scale, tbl.Y.Offset)
end

local function fontToTable(Font)
	return {
		Family = Font.Family,
		Weight = Font.Weight.Name
	}
end

local function tableToFont(tbl)
	return Font.new(tbl.Family, Enum.FontWeight[tbl.Weight])
end

local function UDim2ToTable(Pos)
	return {
		X = {
			Scale = Pos.X.Scale,
			Offset = Pos.X.Offset
		},
		Y = {
			Scale = Pos.Y.Scale,
			Offset = Pos.Y.Offset
		}
	}
end

local function loadThemes(JSON)
	if not JSON.Themes then
		return table.clone(BuiltInThemes)
	end

	local NewThemes = {}

	for ThemeName, Theme in JSON.Themes do
		NewThemes[ThemeName] = {}
		for CategoryName, Category in Theme do
			NewThemes[ThemeName][CategoryName] = {}
			for ColorName, Color in Category do
				NewThemes[ThemeName][CategoryName][ColorName] = Color3.fromRGBT(Color.R, Color.G, Color.B, Color.T)
			end
		end
	end

	return NewThemes
end

local function saveThemes()
	local tbl = {}
	for name, theme in TidalWave.Themes do
		if BuiltInThemes[name] then continue end
		tbl[name] = {}
		for categoryName, category in theme do
			tbl[name][categoryName] = {}
			for colorName, color in category do
				tbl[name][categoryName][colorName] = {
					R = color.R,
					G = color.G,
					B = color.B,
					T = color.T
				}
			end
		end
	end

	return tbl
end

local function updateCategoryPositions()
	local x = 0
	local y = 0
	for i, v in TidalWave.CategoryList do
		local CurrentCategory = TidalWave.Categories[v]
		if CurrentCategory then
			if i > 9 then
				if i % 10 == 0 then
					x = 0
				end
				local AboveCategory = TidalWave.Categories[TidalWave.CategoryList[i - 9]]
				y = AboveCategory.Object.Size.Y.Offset + AboveCategory.Children.Size.Y.Offset + 10
				x += i > 10 and (TidalWave.Categories[TidalWave.CategoryList[i - 1]].Object.Size.X.Offset + 10) or 0
			elseif i > 1 then
				x += TidalWave.Categories[TidalWave.CategoryList[i - 1]].Object.Size.X.Offset + 10
			end

			local Pos = UDim2.fromOffset(x, y)
			CurrentCategory:SetOpenedPosition(Pos)
			if TopBar.Visible and not CurrentCategory:IsMoving() then
				CurrentCategory.Object.Position = Pos
			end
		end
	end
end

local function isRGBGradientLengthZero()
	for _, v in TidalWave.RGB.Table.Gradient do
		if #v ~= 0 then
			return false
		end
	end

	return true
end

local function readJson(path)
	local fileContent = isfile(path) and readfile(path) or nil
	local success, data = pcall(HttpService.JSONDecode, HttpService, fileContent)
	return success and typeof(data) == 'table' and data or nil
end

local function loadGuiConfig(profile)
	local config = readJson(`TidalWave/Profiles/Gui{game.GameId}.json`)
	if not config then return end

	if TidalWave.Scale ~= config.Scale then
		TidalWave.Scale = config.Scale
		GuiScale.Scale = TidalWave.Scale and math.max(Gui.AbsoluteSize.X / 1920, 0.6) or 1
	end

	TidalWave.Profile = profile or config.Profile or 'Default'
	TidalWave.Profiles = config.Profiles or {'Default'}
	TidalWave.Friends = config.Friends or {}
	TidalWave.Theme = config.Theme or 'TidalWave'
	TidalWave.Themes = loadThemes(config)
	if config.Fonts then
		TidalWave.Fonts = {
			Regular = tableToFont(config.Fonts.Regular),
			Medium = tableToFont(config.Fonts.Medium),
			Bold = tableToFont(config.Fonts.Bold)
		}
	end

	local index = 0
	for name, tbl in TidalWave.Themes do
		if BuiltInThemes[name] then continue end
		index += 1
		if ThemesDropdown.Expanded then
			ThemesDropdown:CreateButton({
				Name = name,
				LayoutOrder = index,
				CanDelete = true
			})
		else
			ThemesDropdown:Add(name)
		end
	end

	ThemesDropdown:SetValue(TidalWave.Theme)

	for name, data in config.Menus do
		if typeof(data) ~= 'table' then continue end
		local menu = TidalWave.Menus[name]
		if not menu then continue end

		for optionName, optionData in data.Options do
			local option = menu.Options[optionName]
			if not option then continue end

			if typeof(optionData) == 'table' and optionData.Options and option.Options then
				TidalWave:LoadOptions(option.Options, optionData.Options)
				if option.Enabled ~= optionData.Enabled then
					option:Toggle()
				end
			else
				option:Load(optionData)
			end
		end

		for i2, v2 in data.Keybinds do
			local keybind = menu.Keybinds[i2]
			if not keybind then continue end
			keybind:Load(v2)
		end
	end

	for hudItem, savedPosition in config.HudLocations do
		local hudObject = HudFolder:FindFirstChild(hudItem)
		if hudObject then
			hudObject.Position = tableToUDim2(savedPosition)
		end
	end

	for name, data in config.Categories do
		local category = TidalWave.Categories[name]
		if category then
			category:Load(data)
		end
	end
end

local function loadGameConfig()
	local config = readJson(`TidalWave/Profiles/{TidalWave.Profile}{game.PlaceId}.json`)
	if not config then return end

	for name, data in config.Modules do
		local module = TidalWave.Modules[name]
		if data and module then
			module:Load(data)
		end
	end

	for name, data in config.Buttons do
		local button = TidalWave.Buttons[name]
		if data and button then
			button:Load(data)
		end
	end
end

run(function()
	local notifications = {}
	
	local tweens = {
		Horizontal = {},
		Vertical = {},
	}

	local tweenInfo = TweenInfo.new(0.4, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

	local typeIcons = {
		['Info'] = 'info',
		['Warning'] = 'circle-alert',
		['Error'] = 'circle-alert'
	}
	
	local function tween(obj, goal, vertical)
		local tweenCategory = tweens[vertical and 'Vertical' or 'Horizontal']

		local currentTween = tweenCategory[obj]
		if currentTween then
			currentTween:Cancel()
			tweenCategory[obj] = nil
		end

		local newTween = TweenService:Create(obj, tweenInfo, goal)
		newTween.Completed:Once(function()
			tweenCategory[obj] = nil
		end)
		newTween:Play()
		tweenCategory[obj] = newTween
	end

	local function getOffset(index)
		return 29 + (78 * index)
	end

	local function createMainCorner(parent: Frame)
		local cornerRadius = UDim.new(0, TidalWave.Notifications.CornerRadius)
		local cornerProperty = TidalWave.Notifications.HorizontalAlignment == 'Right' and 'Left' or 'Right'

		local corner = Instance.new('UICorner')
		corner.CornerRadius = UDim.zero
		corner[`Top{cornerProperty}Radius`] = cornerRadius
		corner[`Bottom{cornerProperty}Radius`] = cornerRadius
		corner.Parent = parent
	end

	local function getPosition(offset: number): UDim2
		local isRight = TidalWave.Notifications.HorizontalAlignment == 'Right'
		local isBottom = TidalWave.Notifications.VerticalAlignment == 'Bottom'
		local isUp = TidalWave.Notifications.FillDirection == 'Up'

		return UDim2.new(
			isRight and 1 or 0,
			isRight and 1 or -1,
			isBottom and 1 or 0,
			isUp and -offset or offset
		)
	end

	local function createTypeImage(parent: Frame, type: string)
		local typeImage = Instance.new('ImageLabel')
		typeImage.Name = 'Type'
		typeImage.Size = UDim2.fromOffset(18, 18)
		typeImage.Position = UDim2.fromOffset(6, 6)
		typeImage.BackgroundTransparency = 1
		typeImage.ImageColor3, typeImage.ImageTransparency = getColor(`Notification/{type}`)
		setIcon(typeImage, typeIcons[type])
		typeImage.Parent = parent
	end

	local function getClosedAnchorPoint(): Vector2
		return TidalWave.Notifications.HorizontalAlignment == 'Right' and Vector2.zero or Vector2.xAxis
	end

	local function getOpenedAnchorPoint(): Vector2
		return TidalWave.Notifications.HorizontalAlignment == 'Right' and Vector2.xAxis or Vector2.zero
	end

	local function getDuration(type): number
		return TidalWave.Notifications.Durations[type] or 2
	end

	local function getTextWidth(text: string): number
		return math.max(getTextBounds(text, 15 * GuiScale.Scale).X + 60, 260)
	end

	TidalWave.NotificationThreads = {}

	function TidalWave:Notify(properties)
		if not self.Notifications.Enabled then return end
		task.spawn(function()
			local text = properties.Text or ''
			local textWidth = getTextWidth(text)
			local yOffset = getOffset(#notifications + 1)
			local type = properties.Type or 'Info'
			local duration = properties.Duration or getDuration(type)
			
			local frame = Instance.new('Frame')
			frame.Name = 'Notification'
			frame.Position = getPosition(yOffset)
			frame.Size = UDim2.fromOffset(textWidth, 75)
			frame.BackgroundColor3, frame.BackgroundTransparency = getColor('Background/Notification')
			frame.AnchorPoint = getClosedAnchorPoint()

			local outline = Instance.new('UIStroke')
			outline.Color, outline.Transparency = getColor('Outline/Notification')
			outline.BorderStrokePosition = Enum.BorderStrokePosition.Inner
			outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			outline.Parent = frame

			createMainCorner(frame)
			createTypeImage(frame, type)

			local titleShadow = Instance.new('TextLabel')
			titleShadow.Name = 'TitleShadow'
			titleShadow.Position = UDim2.fromOffset(41, 7)
			titleShadow.Size = UDim2.new(1, -80, 0, 20)
			titleShadow.BackgroundTransparency = 1
			titleShadow.TextColor3, titleShadow.TextTransparency = getColor('Text/Shadow')
			titleShadow.TextSize = 18
			titleShadow.FontFace = getFont('Bold')
			titleShadow.Text = properties.Title and removeTags(properties.Title) or 'Tidal Wave'
			titleShadow.Parent = frame

			local titleLabel = Instance.fromExisting(titleShadow)
			titleLabel.Size = UDim2.new(1, -80, 0, 20)
			titleLabel.Name = 'Title'
			titleLabel.TextColor3, titleLabel.TextTransparency = getColor('Text/Primary')
			titleLabel.RichText = true
			titleLabel.Text = properties.Title or '<font color = "rgb(255, 215, 0)">Tidal</font> <font color = "rgb(20, 135, 255)">Wave</font>'
			titleLabel.Position = UDim2.fromOffset(40, 6)
			titleLabel.Parent = frame

			local textShadow = Instance.new('TextLabel')
			textShadow.BackgroundTransparency = 1
			textShadow.Size = UDim2.new(1, 0, 0, 40)
			textShadow.Position = UDim2.fromOffset(1, 31)
			textShadow.TextColor3, textShadow.TextTransparency = getColor('Text/Shadow')
			textShadow.TextSize = 15
			textShadow.Text = removeTags(properties.Text)
			textShadow.FontFace = getFont('Regular')
			textShadow.Parent = frame

			local textLabel = Instance.fromExisting(textShadow)
			textLabel.Name = 'TextShadow'
			textLabel.Text = properties.Text
			textLabel.TextColor3, textLabel.TextTransparency = getColor('Text/Primary')
			textLabel.Position = UDim2.fromOffset(0, 30)
			textLabel.RichText = true
			textLabel.Parent = frame

			local progress = Instance.new('Frame')
			progress.Name = 'Progress'
			progress.BackgroundColor3, progress.BackgroundTransparency = getColor('Notification/ProgressBar')
			progress.BorderSizePixel = 0
			progress.Size = UDim2.new(1, -2, 0, 1)
			progress.Position = UDim2.new(0, 3, 1, -3)
			progress.Parent = frame

			frame.Parent = NotificationHolder

			table.insert(notifications, frame)
			tween(frame, {AnchorPoint = getOpenedAnchorPoint()})
			TweenService:Create(progress, TweenInfo.new(duration), {Size = UDim2.fromOffset(0, 1)}):Play()

			local thread
			thread = task.delay(duration, function()
				if not TidalWave then return end
				tween(frame, {AnchorPoint = getClosedAnchorPoint()})
				task.wait(0.25)
				if not TidalWave then return end

				table.removeValue(notifications, frame)
				frame:Destroy()				
				
				for i, notification in notifications do
					local yOffset = getOffset(i)
					tween(notification, {Position = getPosition(yOffset)}, 'Vertical')
				end

				table.removeValue(self.NotificationThreads, thread)
			end)
			table.insert(self.NotificationThreads, thread)
		end)
	end
end)

function TidalWave:CreateCategory(properties)
	return Components.Main.Category(properties)
end

function TidalWave:CreateMenu(properties)
	return Components.Main.Menu(properties)
end

function TidalWave:Shutdown()
	self:Save()

	for _, Module in self.Modules do
		if Module.Enabled then
			Module:Toggle(true)
		end
		for _, Option in Module.Options do
			if Option.Enabled and Option.Toggle then
				Option:Toggle()
			end
		end
	end

	for _, Menu in self.Menus do
		for _, Option in Menu.Options do
			if Option.Enabled and Option.Toggle then
				Option:Toggle()
			end
			if Option.Options then
				for _, NestedOption in Option.Options do
					if NestedOption.Enabled and NestedOption.Toggle then
						NestedOption:Toggle()
					end
				end
			end
		end
	end

	if shared.TidalWaveLoader then
		shared.TidalWaveLoader:Destroy()
		shared.TidalWaveLoader = nil
	end

	Gui:Destroy()
	self.Gui = nil

	self:DisconnectAll()
	table.clear(Libraries)
	Libraries = nil
	self.Libraries = nil
	loopClean(self, true)
	shared.TidalWave = nil
	shared.TidalWaveDev = nil
	shared.TidalWaveIndependent = nil
end

function TidalWave:Restart()
	if IS_STUDIO then
		local Clone = shared.Loader:Clone()
		local Parent = shared.Loader.Parent
		shared.Loader:Destroy()
		shared.Loader = nil
		Clone.Parent = Parent
	else
		if shared.TidalWaveDev then
			loadstring(readfile('TidalWave/Loader.luau'), 'Loader')()
		else
			loadstring(httpGet('https://raw.githubusercontent.com/fluidnarrator30/Tidal-Wave/refs/heads/main/Loader.luau'))()
		end
	end
end

function TidalWave:RemoveModule(Name)
	Name = Name:gsub(' ', '')
	local Module = self.Modules and self.Modules[Name]
	if Module then
		if Module.Enabled then
			Module:Toggle(true)
		end

		for _, Option in Module.Options do
			if Option.Enabled and Option.Toggle then
				Option:Toggle()
			end
			if Option.Object then
				Option.Object:Destroy()
				Option.Object = nil
			end
		end

		for _, Keybind in Module.Keybinds do
			table.removeValue(self.ActiveKeybinds, Keybind)
			if Keybind.Object then
				Keybind.Object:Destroy()
				Keybind.Object = nil
			end
		end

		for i, v in Module.Category.Options do
			if v.Object == Module.Object then
				Module.Category.Options[i] = nil
				break
			end
		end

		for _, v in Module.Category.Options do
			if v.Object.LayoutOrder > Module.Object.LayoutOrder then
				v.Object.LayoutOrder -= 1
			end
		end

		Module.Object:Destroy()
		Module.Category = nil
		loopClean(Module, true)
		self.Modules[Name] = nil
	end
end

function TidalWave:RemoveModules(modules: {string})
	for _, module in modules do
		self:RemoveModule(module)
	end
end

function TidalWave:RemoveButton(Name)
	Name = Name:gsub(' ', '')
	local Button = self.Buttons and self.Buttons[Name]
	if Button then
		for _, Option in Button.Options do
			if Option.Enabled and Option.Toggle then
				Option:Toggle()
			end
			if Option.Object then
				Option.Object:Destroy()
				Option.Object = nil
			end
		end

		for _, Keybind in Button.Keybinds do
			table.removeValue(self.ActiveKeybinds, Keybind)
			if Keybind.Object then
				Keybind.Object:Destroy()
				Keybind.Object = nil
			end
		end

		for i, v in Button.Category.Options do
			if v.Object == Button.Object then
				Button.Category.Options[i] = nil
				break
			end
		end

		for i, v in Button.Category.Options do
			if v.Object.LayoutOrder > Button.Object.LayoutOrder then
				v.Object.LayoutOrder -= 1
			end
		end

		Button.Object:Destroy()
		Button.Category = nil
		loopClean(Button, true)
		self.Buttons[Name] = nil
	end
end

function TidalWave:RemoveCategory(Name)
	Name = Name:gsub(' ', '')
	local Category = self.Categories and self.Categories[Name]
	if Category then
		for Name, Module in self.Modules do
			if Module.Category == Category then
				self:RemoveModule(Name)
			end
		end

		for Name, Button in self.Buttons do
			if Button.Category == Category then
				self:RemoveButton(Name)
			end
		end

		Category.Object:Destroy()
		loopClean(Category, true)
		self.Categories[Name] = nil
		table.removeValue(self.CategoryList, Name)

		updateCategoryPositions()
	end
end

function TidalWave:LoadOptions(Options, JsonOptions)
	for i, v in JsonOptions do
		local Option = Options[i]
		if Option and Option.Load then
			Option:Load(v)
		end
	end
end

local OPTION_SAVE_BLACKLIST = {
	Gui = true,
	Themes = true
}

function TidalWave:SaveOptions(options)
	local data = {}
	for name, option in options or {} do
		if option.Save and not OPTION_SAVE_BLACKLIST[name] then
			option:Save(data)
		end
	end
	return data
end

function TidalWave:Load(profile)
	if not (isfile and readfile) then return end

	loadGuiConfig(profile)
	loadGameConfig()
end

function TidalWave:ImportProfilesFromPlace(PlaceId: number)
	local GuiPath = `TidalWave/Profiles/Gui{game.GameId}.json`
	local Config = isfile(GuiPath) and HttpService:JSONDecode(readfile(GuiPath)) or nil
	if not Config then return end

	for _, Name in Config.Profiles or {} do
		if not table.find(self.Profiles, Name) then
			local Path = `TidalWave/Profiles/{Name}{PlaceId}.json`
			if isfile(Path) then
				writefile(`TidalWave/Profiles/{Name}{game.PlaceId}.json`, readfile(Path))
				table.insert(self.Profiles, Name)
			end
		end
	end
end

local MENU_SAVE_BLACKLIST = {
	Options = true,
	Profiles = true,
	MenuOptions = true
}

function TidalWave:Save(profile, CustomGameConfig)
	if not writefile then return end

	local GuiConfig = {
		Scale = self.Scale,
		Profile = profile or self.Profile or 'Default',
		Profiles = self.Profiles or {'Default'},
		Friends = self.Friends or {},
		Fonts = {
			Regular = fontToTable(self.Fonts.Regular),
			Medium = fontToTable(self.Fonts.Medium),
			Bold = fontToTable(self.Fonts.Bold),
		},
		Themes = saveThemes(),
		Theme = self.Theme or 'TidalWave',
		Menus = {},
		HudLocations = {},
		Categories = {}
	}

	for Name, Menu in self.Menus do
		if MENU_SAVE_BLACKLIST[Name] then continue end

		local Saved = {
			Options = {},
			Keybinds = {}
		}

		for OptionName, Option in Menu.Options do
			if Option.Options then
				Saved.Options[OptionName] = {
					Enabled = Option.Enabled,
					Options = self:SaveOptions(Option.Options),
					Keybinds = self:SaveOptions(Option.Keybinds)
				}
			elseif Option.Save then
				Option:Save(Saved.Options)
			end
		end

		for _, Keybind in Menu.Keybinds do
			Keybind:Save(Saved.Keybinds)
		end

		GuiConfig.Menus[Name] = Saved
	end

	for _, Obj in HudFolder:GetChildren() do
		GuiConfig.HudLocations[Obj.Name] = UDim2ToTable(Obj.Position)
	end

	for Name, Category in self.Categories do
		Category:Save(GuiConfig.Categories)
	end

	local Data
	if CustomGameConfig then
		Data = CustomGameConfig
	else
		local GameConfig = {
			Modules = {},
			Buttons = {}
		}
	
		for _, Module in self.Modules do
			Module:Save(GameConfig.Modules)
		end
	
		for _, Button in self.Buttons do
			Button:Save(GameConfig.Buttons)
		end

		Data = HttpService:JSONEncode(GameConfig)
	end

	writefile(`TidalWave/Profiles/Gui{game.GameId}.json`, HttpService:JSONEncode(GuiConfig))
	writefile(`TidalWave/Profiles/{GuiConfig.Profile}{game.PlaceId}.json`, Data)
end

function TidalWave:StartRGB()
	if not self.RGBThread then
		self.RGBThread = task.spawn(function()
			while true do
				local Tick = (os.clock() * (self.RGB.Speed / 5)) % 1
				local LinearColor = Color3.fromHSV(Tick, 1, 1)
				local GradientLen = #self.RGB.Table.Gradient
				local Spread = self.RGBSpread

				for _, v in self.RGB.Table.Linear do
					v:SetColor(LinearColor)
				end

				for _, Group in self.RGB.Table.Gradient do
					for i, v in Group do
						local Alpha = (i / GradientLen) / Spread
						local Hue = (Tick - Alpha) % 1
						local Color = Color3.fromHSV(Hue, 1, 1)
						v:SetColor(Color)
					end
				end

				task.wait(1 / self.RGB.RefreshRate)
			end
		end)
	end
end

function TidalWave:AddRGB(tbl)
	table.insert(self.RGB.Table.Linear, tbl)
	self:StartRGB()	
end

function TidalWave:AddRGBGradient(tbl, Group: string?, Index: number?)
	if Group and not self.RGB.Table.Gradient[Group] then
		self.RGB.Table.Gradient[Group] = {}
	end

	local Holder = self.RGB.Table.Gradient[Group or 'All']

	table.insert(Holder, Index or #Holder, tbl)
	self:StartRGB()
end

function TidalWave:RemoveRGBGradient(tbl, Group: string?)
	local Holder = self.RGB.Table.Gradient[Group or 'All']
	for i, v in Holder do
		if v == tbl then
			table.remove(Holder, i)
			break
		end
	end
end

function TidalWave:RemoveRGB(tbl)
	for i, v in self.RGB.Table.Linear do
		if v == tbl then
			table.remove(self.RGB.Table.Linear, i)
			break
		end
	end

	if #self.RGB.Table.Linear == 0 and isRGBGradientLengthZero() then
		self:StopRGB()
	end
end

function TidalWave:StopRGB()
	if self.RGB.Thread then
		task.cancel(self.RGB.Thread)
		self.RGB.Thread = nil
	end
end

function TidalWave:WaitForInit(Function)
	if Function() then return true end

	local MainThread = coroutine.running()
	local Thread
	local ShutdownFunction = function()
		if Thread then
			Thread:Disconnect()
		end
		coroutine.resume(MainThread, false)
	end

	Thread = self:Clean(task.spawn(function()
		repeat
			task.wait()
		until Function()
		table.removeValue(self.Connections, ShutdownFunction)
		coroutine.resume(MainThread, true)
	end))
	self:Clean(ShutdownFunction)

	return coroutine.yield()
end

function TidalWave:Init()
	local function createFrameHolder(name: string, parent: GuiObject, visible: boolean?)
		local holder = Instance.new('Frame')
		holder.Name = name
		holder.BackgroundTransparency = 1
		holder.Size = UDim2.fromScale(1, 1)
		holder.Visible = if visible ~= nil then visible else true
		holder.Parent = parent
		return holder
	end
	
	Maid:Add(self)
	Maid:AddInstance(self)
	Gui = Instance.new('ScreenGui')
	Gui.Name = `TidalWave v{self.Version}`
	Gui.IgnoreGuiInset = true
	Gui.ResetOnSpawn = false
	Gui.DisplayOrder = 69420
	Gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
	pcall(function() Gui.OnTopOfCoreBlur = true end)
	Gui.Parent = gethui()
	self.Gui = Gui
	
	local scaledGui = createFrameHolder('ScaledGui', Gui)
	
	GuiScale = Instance.new('UIScale')
	GuiScale.Scale = math.max(Gui.AbsoluteSize.X / 1920, 0.6)
	GuiScale.Parent = scaledGui
	scaledGui.Size = UDim2.fromScale(1 / GuiScale.Scale, 1 / GuiScale.Scale)
	
	HudFolder = createFrameHolder('Hud', scaledGui)
	local guiFolder = createFrameHolder('Gui', scaledGui)
	CategoryHolder = createFrameHolder('Categories', guiFolder, false)
	MenuHolder = createFrameHolder('Menus', guiFolder)
	ColorPickerHolder = createFrameHolder('ColorPickers', guiFolder)
	MobileButtonHolder = createFrameHolder('MobileButtons', Gui)
	
	local topbarInsetPadding = Instance.new('UIPadding')
	topbarInsetPadding.PaddingTop = UDim.new(0, (GuiService:GetGuiInset().Y + 2) / GuiScale.Scale)
	topbarInsetPadding.PaddingLeft = UDim.new(0, 8)
	topbarInsetPadding.Parent = CategoryHolder
	
	NotificationHolder = Instance.new('TextButton')
	NotificationHolder.Name = 'Notifications'
	NotificationHolder.Size = UDim2.new(0, 270, 1)
	NotificationHolder.Position = UDim2.new(1, -270, 0, 0)
	NotificationHolder.BackgroundTransparency = 1
	NotificationHolder.Text = ''
	NotificationHolder.Active = false
	NotificationHolder.Interactable = false
	NotificationHolder.Parent = HudFolder
	
	Tooltip = Instance.new('TextLabel')
	Tooltip.Name = 'Tooltip'
	Tooltip.TextColor3 = getColor('Text/Primary')
	Tooltip.BackgroundColor3 = getColor('Background/Tooltip')
	Tooltip.BorderSizePixel = 0
	Tooltip.BackgroundTransparency = 0.3
	Tooltip.FontFace = getFont('Regular')
	Tooltip.Size = UDim2.fromOffset(100, 24)
	Tooltip.TextSize = 16
	Tooltip.ZIndex = 3
	Tooltip.Visible = false
	Tooltip.Interactable = false
	Tooltip.Parent = guiFolder
	addCorner(Tooltip, UDim.new(0, 5))
	listenColor(Tooltip, {'Background/Tooltip', 'Text/Primary'})
	listenFont(Tooltip, 'Regular'); do
		local TooltipOutline = Instance.new('UIStroke')
		TooltipOutline.Thickness = 1
		TooltipOutline.Color = getColor('Outline/Tooltip')
		TooltipOutline.BorderStrokePosition = Enum.BorderStrokePosition.Inner
		TooltipOutline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		TooltipOutline.Parent = Tooltip
		listenColor(TooltipOutline, {'Outline/Tooltip'})
	end
	
	Modal = Instance.new('TextButton')
	Modal.Name = 'Modal'
	Modal.BackgroundTransparency = 1
	Modal.Interactable = false
	Modal.Active = false
	Modal.Modal = true
	Modal.Visible = false
	Modal.Text = ''
	Modal.Parent = Gui
	
	TopBar = Instance.new('Frame')
	TopBar.Name = 'TopBar'
	TopBar.BorderSizePixel = 0
	TopBar.BackgroundColor3 = getColor('Background/Primary')
	TopBar.Position = UDim2.new(0.5, 0, 0, 12)
	TopBar.Size = UDim2.fromOffset(0, 44)
	TopBar.AnchorPoint = Vector2.new(0.5, 0)
	TopBar.Visible = false
	TopBar.Parent = guiFolder
	self.TopBar = TopBar
	addCorner(TopBar, UDim.new(0, 11))
	listenColor(TopBar, {'Background/Primary'}); do
		local TopBarLayout = Instance.new('UIListLayout')
		TopBarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		TopBarLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		TopBarLayout.SortOrder = Enum.SortOrder.LayoutOrder
		TopBarLayout.FillDirection = Enum.FillDirection.Horizontal
		TopBarLayout.Padding = UDim.new(0, 8)
		TopBarLayout.Parent = TopBar
	
		local SizeConstraint = Instance.new('UISizeConstraint')
		SizeConstraint.MaxSize = Vector2.new(math.huge, 44)
		SizeConstraint.Parent = TopBar
	end
	
	local cursor = Instance.new('ImageLabel')
	cursor.Name = 'Cursor'
	cursor.Image = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
	cursor.Visible = false
	cursor.Size = UDim2.fromOffset(64, 64)
	cursor.AnchorPoint = Vector2.new(0.5, 0.5)
	cursor.BackgroundTransparency = 1
	cursor.ZIndex = 69420
	cursor.Parent = Gui
	
	self:Clean(Gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
		if self.Scale then
			GuiScale.Scale = math.max(Gui.AbsoluteSize.X / 1920, 0.6)
		end
	end))
	
	self:Clean(GuiScale:GetPropertyChangedSignal('Scale'):Connect(function()
		topbarInsetPadding.PaddingTop = UDim.new(0, (GuiService:GetGuiInset().Y + 2) / GuiScale.Scale)
		topbarInsetPadding.PaddingLeft = UDim.new(0, 8 / GuiScale.Scale)
		scaledGui.Size = UDim2.fromScale(1 / GuiScale.Scale, 1 / GuiScale.Scale)
		Tooltip.TextSize = TidalWave.Tooltip.TextSize / GuiScale.Scale
		for _, obj in scaledGui:QueryDescendants('GuiObject[Visible = true]') do
			obj.Visible = false
			obj.Visible = true
		end
	end))
	
	self:Clean(workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
		camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
	end))
	
	self:Clean(GuiService:GetPropertyChangedSignal('TopbarInset'):Connect(function()
		topbarInsetPadding.PaddingTop = UDim.new(0, (GuiService:GetGuiInset().Y + 2) / GuiScale.Scale)
	end))
	
	self:Clean(task.spawn(function()
		while task.wait(10) do
			self:Save()
		end
	end))
	
	self:Clean(function()
		for _, thread in self.NotificationThreads do
			task.cancel(thread)
		end
		table.clear(self.NotificationThreads)
		self:StopRGB()
	end)
	
	local StopEditingHudPositions, StartEditingHudPositions, AllowMouseBinding, MenuKeybind, DoneButton
	local StartEditingMobilePositions, StopEditingMobilePositions, MobileDoneButton
	
	run(function() -- Menus
		local function HideMenus(exclusion: string, visible: boolean?)
			for name, menu in TidalWave.Menus do
				if name == exclusion then
					exclusion = nil
					menu:Show()
					PrevMenu = name
				else
					menu:Hide()
				end
			end
	
			CategoryHolder.Visible = if visible ~= nil then visible else false
		end
		
		run(function() -- Options
			TidalWave:CreateMenu({
				Name = 'Options',
			})
			
			MenuOptions = TidalWave:CreateMenu({
				Name = 'Menu Options'
			})
			
			MenuOptions.Object.Title.Text = 'Options'
			MenuOptions:BindToClose(function()
				for name, menu in TidalWave.Menus do
					if name == PrevMenu then
						menu:Show()
						break
					end
				end
			end)
		end)
		
		run(function() -- Config
			ConfigMenu = TidalWave:CreateMenu({
				Name = 'Config',
			})
			
			MenuKeybind = ConfigMenu:CreateKeybind({
				Name = 'Menu',
				Keybind = 'RightShift',
				MobileButton = false
			})
	
			local KeepOnTeleport; KeepOnTeleport = ConfigMenu:CreateToggle({
				Name = 'Keep On Teleport',
				Tooltip = 'Keeps TidalWave opened when teleporting through games.',
				Enabled = function()
					if not queueonteleport then
						KeepOnTeleport:Toggle()
						NotifyPoopSploit('queue_on_teleport')
						return
					end
	
					local teleported = false
					KeepOnTeleport:Clean(localPlayer.OnTeleport:Connect(function(state)
						if state ~= Enum.TeleportState.Failed and not teleported then
							teleported = true
							
							local code
							if shared.TidalWaveDev then
								code = [[
									shared.TidalWaveDev = true
									loadstring(readfile('TidalWave/Loader.luau'), 'Loader')()
								]]
							else
								code = 'loadstring(game:HttpGet(`https://raw.githubusercontent.com/fluidnarrator30/Tidal-Wave/{readfile("TidalWave/Profiles/Commit.txt")}/Loader.luau`, true))()'
							end
							
							queueonteleport(code)
						end
					end))
				end
			})
			if queueonteleport then
				KeepOnTeleport:Toggle()
			end
			
			AllowMouseBinding = ConfigMenu:CreateToggle({
				Name = 'Allow Mouse Binding',
				Tooltip = 'Allows you to bind modules to mouse buttons',
				Function = function()
					table.clear(TidalWave.PressedKeys)
				end
			})
	
			ConfigMenu:CreateToggle({
				Name = 'TidalWave Load Notification',
				Tooltip = 'Toggles the visibility of the notification upon executing.',
				Default = true
			})
	
			ConfigMenu:CreateSlider({
				Name = 'RGB Speed',
				Default = 1,
				Min = 0.01,
				Max = 3,
				Decimal = 100,
				Clamp = {0.01, 100},
				Function = function(Val)
					TidalWave.RGBSpeed = Val
				end
			})
	
			ConfigMenu:CreateSlider({
				Name = 'RGB Spread',
				Default = 1,
				Min = 0.01,
				Max = 3,
				Decimal = 100,
				Clamp = {0.01, 100},
				Function = function(Val)
					TidalWave.RGBSpread = Val
				end
			})
	
			ConfigMenu:CreateSlider({
				Name = 'RGB Refresh Rate',
				Default = 60,
				Min = 1,
				Max = 240,
				Clamp = {1, 1000},
				Function = function(Val)
					TidalWave.RGBRefreshRate = Val
				end
			})
			
			ConfigMenu:CreateButton({
				Name = 'Reload',
				Function = function()
					task.defer(TidalWave.Restart, TidalWave)
				end,
			})
			
			ConfigMenu:CreateButton({
				Name = 'Close',
				Function = function()
					task.defer(TidalWave.Shutdown, TidalWave)
				end
			})
		end)
	
		run(function() -- GUI
			local GuiScaleSlider = {SetVisible = function() end}
			local AutoScale
	
			GuiMenu = TidalWave:CreateMenu({
				Name = 'GUI',
			})
	
			GuiMenu:CreateButton({
				Name = 'Sort Categories',
				Function = updateCategoryPositions
			})
	
			GuiMenu:CreateOption({
				Name = 'Category Animations',
				Default = true,
				Function = function(enabled)
					TidalWave.CategoryAnimations = enabled
				end
			})
	
			AutoScale = GuiMenu:CreateToggle({
				Name = 'Auto-Scale Gui',
				Default = true,
				Function = function(enabled)
					GuiScaleSlider:SetVisible(not enabled)
					GuiScale.Scale = enabled and math.max(Gui.AbsoluteSize.X / 1920, 0.6) or GuiScaleSlider.Value
					for _, menu in TidalWave.Menus do
						if menu.Object.Visible then
							menu:Show()
						end
					end
				end
			})
	
			GuiScaleSlider = GuiMenu:CreateSlider({
				Name = 'Gui Scale',
				Default = 1,
				Min = 0.5,
				Max = 2,
				Decimal = 10,
				Visible = false,
				Function = function(val, last)
					if not AutoScale.Enabled and last then
						GuiScale.Scale = val
					end
				end
			})
	
			GuiMenu:CreateFont({
				Name = 'Regular Font',
				Default = 'Montserrat',
				Weight = 'Regular',
				Function = function(font)
					setFont('Regular', font)
				end
			})
	
			GuiMenu:CreateFont({
				Name = 'Medium Font',
				Default = 'Montserrat',
				Weight = 'Medium',
				Function = function(font)
					setFont('Medium', font)
				end
			})
	
			GuiMenu:CreateFont({
				Name = 'Bold Font',
				Default = 'Montserrat',
				Weight = 'Bold',
				Function = function(font)
					setFont('Bold', font)
				end
			})
	
			run(function() -- Themes
				function GuiMenu:CreateThemesDropdown(properties)
					properties.LayoutOrder = table.len(GuiMenu.Options) + table.len(GuiMenu.Keybinds)
					properties.Parent = GuiMenu.Children
					return Components.Options.ThemesDropdown(properties)
				end
	
				local colorPickers = {}
	
				ThemesDropdown = GuiMenu:CreateThemesDropdown({
					Name = 'Theme',
					List = {'TidalWave'},
					Function = function(Val)
						TidalWave.Themes[Val] = table.clone(BuiltInThemes.TidalWave)
						TidalWave.Theme = Val
						for i, colorPicker in colorPickers do
							local color, transparency = getColor(i)
							if colorPicker.Color ~= color or colorPicker.Transparency ~= transparency then
								colorPicker:SetColor(color, transparency)
							end
							colorPicker:SetVisible(not BuiltInThemes[Val])
						end
					end
				})
	
				local ItemFormats = {
					Main = function(item)
						return item
					end,
					Outline = function(item)
						return item .. ' Outline'
					end,
					Text = function(item)
						return item .. ' Text'
					end,
					Background = function(item)
						return item .. ' Background'
					end
				}
	
				for i, v in BuiltInThemes.TidalWave do
					for i2, v2 in v do
						colorPickers[`{i}/{i2}`] = GuiMenu:CreateColorPicker({
							Name = ItemFormats[i] and ItemFormats[i](i2) or `{i} {i2}`,
							Default = v2.Color,
							Transparency = v2.Transparency,
							UseTransparency = true,
							Visible = false,
							Function = function(Color, Transparency)
								setColor(`{i}/{i2}`, Color, Transparency)
							end
						})
					end
				end
				
				local guiList = {}
				if IS_STUDIO then
					for _, v in TidalWavePath.Guis:GetChildren() do
						table.insert(guiList, v.Name)
					end
				else
					for _, v in listfiles('TidalWave/Guis') do
						table.insert(guiList, v:gsub('\\', '/'):split('/')[3]:split('.')[1])
					end
				end
				
				local currentGui = readfile and readfile('TidalWave/Profiles/Gui.txt') or 'TidalWave'
				local currentSelected = false
				table.sort(guiList, function(a)
					if a == currentGui then
						if currentSelected then
							return false
						end
						currentSelected = true
					end
	
					return a == currentGui
				end)
				
				GuiMenu:CreateDropdown({
					Name = 'Gui',
					List = guiList,
					Function = function(Val)
						if writefile then
							writefile('TidalWave/Profiles/Gui.txt', Val)
							task.defer(TidalWave.Restart, TidalWave)
						end
					end
				})
			end)
	
			if InputService.TouchEnabled then
				MobileDoneButton = Instance.new('TextButton')
				MobileDoneButton.Name = 'Done'
				MobileDoneButton.Size = UDim2.fromOffset(200, 50)
				MobileDoneButton.Position = UDim2.fromScale(0.5, 1)
				MobileDoneButton.AnchorPoint = Vector2.new(0.5, 1)
				MobileDoneButton.BackgroundColor3 = getColor('Background/Button')
				MobileDoneButton.BorderSizePixel = 0
				MobileDoneButton.Text = 'Done'
				MobileDoneButton.TextColor3 = getColor('Text/Primary')
				MobileDoneButton.TextSize = 36
				MobileDoneButton.FontFace = getFont('Regular')
				MobileDoneButton.Visible = false
				MobileDoneButton.Parent = guiFolder
				listenColor(MobileDoneButton, {'Background/Button', 'Text/Primary'})
				listenFont(MobileDoneButton, 'Regular')
	
				local Corner = Instance.new('UICorner')
				Corner.CornerRadius = UDim.zero
				Corner.TopLeftRadius = UDim.new(0, 7)
				Corner.TopRightRadius = UDim.new(0, 7)
				Corner.Parent = MobileDoneButton
	
				local EditingPositions = false
				local Objects = {}
	
				StopEditingMobilePositions = function()
					if not EditingPositions then return end
					EditingPositions = false
	
					for _, Obj in Objects do
						Obj:Destroy()
					end
					table.clear(Objects)
	
					MobileDoneButton.Visible = false
					GuiMenu:Show()
				end
	
				StartEditingMobilePositions = function()
					if not GuiMenu.Object.Visible then return end
					EditingPositions = true
					GuiMenu.Object.Visible = false
					for _, Button in MobileButtonHolder:GetChildren() do
						local DragDetector = Instance.new('UIDragDetector')
						DragDetector.CursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
						DragDetector.ActivatedCursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
						DragDetector.BoundingUI = MobileButtonHolder
						DragDetector.BoundingBehavior = Enum.UIDragDetectorBoundingBehavior.EntireObject
						DragDetector.Parent = Button
						
						local Outline = Instance.new('UIStroke')
						Outline.Color = Color3.White
						Outline.Thickness = 2
						Outline.BorderStrokePosition = Enum.BorderStrokePosition.Inner
						Outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
						Outline.LineJoinMode = Enum.LineJoinMode.Round
						Outline.ZIndex = 69420
						Outline.Parent = Button
	
						table.insert(Objects, DragDetector)
						table.insert(Objects, Outline)
					end
	
					MobileDoneButton.Visible = true
				end
	
				MobileDoneButton.MouseButton1Click:Connect(StopEditingMobilePositions)
	
				GuiMenu:CreateButton({
					Name = 'Edit Mobile Positions',
					Function = StartEditingMobilePositions
				})
			end
		end)
	
		run(function() -- HUD
			HudMenu = TidalWave:CreateMenu({
				Name = 'HUD',
			})
	
			function HudMenu:CreateLabel(properties)
				return Components.Other.HudLabel(properties)
			end
	
			HudMenu:CreateToggle({
				Name = 'Allow Dragging Off Screen'
			})
	
			run(function() -- Tooltip
				local TooltipOptions
	
				TooltipOptions = HudMenu:CreateOption({
					Name = 'Tooltip',
					Default = true,
					Function = function(enabled)
						TidalWave.Tooltip.Enabled = enabled
						if Tooltip.Visible and not enabled then
							Tooltip.Visible = false
						end
					end
				})
	
				TooltipOptions:CreateSlider({
					Name = 'Text Size',
					Default = 16,
					Min = 8,
					Max = 24,
					Function = function(val)
						TidalWave.Tooltip.TextSize = val
						Tooltip.TextSize = val / GuiScale.Scale
					end
				})
			end)
	
			run(function() -- Edit Hud Positions
				DoneButton = Instance.new('TextButton')
				DoneButton.Name = 'Done'
				DoneButton.Size = UDim2.fromOffset(200, 50)
				DoneButton.Position = UDim2.fromScale(0.5, 1)
				DoneButton.AnchorPoint = Vector2.new(0.5, 1)
				DoneButton.BackgroundColor3 = getColor('Background/Button')
				DoneButton.BorderSizePixel = 0
				DoneButton.Text = 'Done'
				DoneButton.TextColor3 = getColor('Text/Primary')
				DoneButton.TextSize = 36
				DoneButton.FontFace = getFont('Regular')
				DoneButton.Visible = false
				DoneButton.Parent = guiFolder
				listenColor(DoneButton, {'Background/Button', 'Text/Primary'})
				listenFont(DoneButton, 'Regular')
	
				local Corner = Instance.new('UICorner')
				Corner.CornerRadius = UDim.zero
				Corner.TopLeftRadius = UDim.new(0, 7)
				Corner.TopRightRadius = UDim.new(0, 7)
				Corner.Parent = DoneButton
	
				local Objects = {}
				local OldProperties = {}
				local connections = {}
				local EditingPositions = false
	
				StopEditingHudPositions = function()
					if not EditingPositions then return end
					EditingPositions = false
	
					for Obj, properties in OldProperties do
						for Property, Value in properties do
							Obj[Property] = Value
						end
					end
					for _, v in Objects do
						v:Destroy()
					end
					table.clear(Objects)
					table.clear(OldProperties)
					DoneButton.Visible = false
					HudMenu:Show()
				end
	
				StartEditingHudPositions = function()
					if not HudMenu.Object.Visible then return end
					EditingPositions = true
					HudMenu.Object.Visible = false
					for _, obj in HudFolder:GetChildren() do
						if obj:IsA('GuiObject') then
							table.insert(connections, obj.InputBegan:Connect(function(input)
								if input.UserInputType == Enum.UserInputType.MouseButton1 then
									local dragStart = obj.Position
									local mouseStart = InputService:GetMouseLocation() / GuiScale.Scale
									
									local moveConnection = InputService.InputChanged:Connect(function(input)
										if input.UserInputType == Enum.UserInputType.MouseMovement then
											local delta = (InputService:GetMouseLocation() / GuiScale.Scale) - mouseStart
											local xUDim = UDim.new(dragStart.X.Scale, dragStart.X.Offset + delta.X)
											local yUDim = UDim.new(dragStart.Y.Scale, dragStart.Y.Offset + delta.Y)
	
											obj.Position = UDim2.new(xUDim, yUDim)
										end
									end)
	
									local releaseConnection; releaseConnection = input.Changed:Connect(function()
										if input.UserInputState == Enum.UserInputState.End then
											moveConnection:Disconnect()
											releaseConnection:Disconnect()
										end
									end)
								end
							end))
	
							local ExistingCorner = obj:FindFirstChildOfClass('UICorner')
							if ExistingCorner then
								OldProperties[ExistingCorner] = {
									TopLeftRadius = ExistingCorner.TopLeftRadius,
									TopRightRadius = ExistingCorner.TopRightRadius,
									BottomLeftRadius = ExistingCorner.BottomLeftRadius,
									BottomRightRadius = ExistingCorner.BottomRightRadius
								}
	
								ExistingCorner.CornerRadius = UDim.zero
							end
	
							local outline = Instance.new('UIStroke')
							outline.Color = Color3.White
							outline.Thickness = 2
							outline.BorderStrokePosition = Enum.BorderStrokePosition.Inner
							outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
							outline.LineJoinMode = Enum.LineJoinMode.Miter
							outline.ZIndex = 69420
							outline.Parent = obj
	
							table.insert(Objects, outline)
						end
					end
	
					DoneButton.Visible = true
				end
	
				DoneButton.MouseButton1Click:Connect(StopEditingHudPositions)
	
				HudMenu:CreateButton({
					Name = 'Edit Positions',
					Function = StartEditingHudPositions
				})
			end)
	
			run(function() -- Notifications
				local Notifications = HudMenu:CreateOption({
					Name = 'Notifications',
					Default = true,
					Function = function(Enabled)
						TidalWave.Notifications.Enabled = Enabled
					end
				})
	
				Notifications:CreateDropdown({
					Name = 'Horizontal Alignment',
					List = {'Right', 'Left'},
					Function = function(Val)
						TidalWave.Notifications.HorizontalAlignment = Val
					end
				})
	
				Notifications:CreateDropdown({
					Name = 'Vertical Alignment',
					List = {'Bottom', 'Top'},
					Function = function(Val)
						TidalWave.Notifications.VerticalAlignment = Val
					end
				})
	
				Notifications:CreateDropdown({
					Name = 'Fill Direction',
					List = {'Up', 'Down'},
					Function = function(Val)
						TidalWave.Notifications.FillDirection = Val
					end
				})
	
				Notifications:CreateSlider({
					Name = 'Corner Radius',
					Default = 6,
					Min = 0,
					Max = 24,
					Function = function(Val)
						TidalWave.Notifications.CornerRadius = Val
					end
				})
	
				Notifications:CreateSlider({
					Name = 'Module Toggled Duration',
					Default = 2,
					Min = 0.5,
					Max = 4,
					Decimal = 100,
					Function = function(Val)
						TidalWave.Notifications.Durations.ModuleToggled = Val
					end
				})
			end)
	
			run(function() -- TextGUI
				TextGUI = Components.Main.TextGUI()
				
				local TextGUIEnabled
	
				TextGUIEnabled = HudMenu:CreateOption({
					Name = 'TextGUI',
					Default = true,
					Function = function(Enabled)
						TextGUI.Object.Visible = Enabled
					end
				})
	
				local WatermarkEnabled = TextGUIEnabled:CreateToggle({
					Name = 'Watermark',
					Default = true,
					Function = function(Enabled)
						TextGUI:SetWatermarkEnabled(Enabled)
					end
				})
	
				local defaultWatermarkText = `<font color = 'rgb(255, 215, 0)'>Tidal</font> <font color = 'rgb(20, 135, 255)'>Wave</font> v`
	
				local watermarkTextBox = WatermarkEnabled:CreateTextBox({
					Name = 'Watermark Text',
					Text = defaultWatermarkText .. TidalWave.Version,
					Placeholder = '[cool watermark text]',
					Function = function(Text)
						TextGUI:SetWatermarkText(Text)
					end
				})
				
				local oldLoad = watermarkTextBox.Load
				function watermarkTextBox:Load(data)
					if self.Value ~= data.Value then
						if data.Value:match(defaultWatermarkText) then
							self:Reset()
						else
							oldLoad(self, data)
						end
					end
				end
	
				WatermarkEnabled:CreateColorPicker({
					Name = 'Watermark Text Color',
					Default = getColor('Text/Primary'),
					Function = function(Color)
						TextGUI:SetWatermarkTextColor(Color)
					end
				})
	
				local ImageEnabled = TextGUIEnabled:CreateToggle({
					Name = 'Image',
					Function = function(Enabled)
						TextGUI:SetImageEnabled(Enabled)
					end
				})
	
				local function addSlider(module: any, name: string, default: number, min: number, max: number, decimal: number?, fn: (self: any, val: number) -> ())
					return module:CreateSlider({
						Name = name,
						Default = default,
						Min = min,
						Max = max,
						Decimal = decimal,
						Function = function(val)
							fn(TextGUI, val)
						end
					})
				end
	
				ImageEnabled:CreateAssetTextBox({
					Name = 'Image ID',
					Placeholder = '[rbxassetid://12345] or [cool_image.png]',
					Function = function(Asset)
						TextGUI:SetImage(Asset)
					end
				})
	
				addSlider(ImageEnabled, 'Image Width', 200, 20, 400, nil, TextGUI.SetImageWidth)
				addSlider(ImageEnabled, 'Image Height', 50, 10, 100, nil, TextGUI.SetImageHeight)
				addSlider(ImageEnabled, 'Image Order', 1, 0, 3, nil, TextGUI.SetImageOrder)
	
				ImageEnabled:CreateDropdown({
					Name = 'Image Alignment',
					List = {'Right', 'Center', 'Left'},
					Function = function(Val)
						TextGUI:SetImageAlignment(Val)
					end
				})
	
				local ImageRectEnabled = ImageEnabled:CreateToggle({
					Name = 'Image Rect Enabled',
					Function = function(Enabled)
						TextGUI:SetImageRectEnabled(Enabled)
					end
				})
	
				addSlider(ImageRectEnabled, 'Rect Offset X', 0, 0, 100, nil, TextGUI.SetImageRectOffsetX)
				addSlider(ImageRectEnabled, 'Rect Offset Y', 0, 0, 100, nil, TextGUI.SetImageRectOffsetY)
				addSlider(ImageRectEnabled, 'Rect Size X', 200, 50, 200, nil, TextGUI.SetImageRectSizeX)
				addSlider(ImageRectEnabled, 'Rect Size X', 50, 25, 200, nil, TextGUI.SetImageRectSizeY)
				addSlider(TextGUIEnabled, 'Image Spacing', 0, 0, 10, nil, TextGUI.SetLayoutPadding)
				addSlider(TextGUIEnabled, 'Scale', 1, 0.6, 2, 20, TextGUI.SetScale)
				addSlider(TextGUIEnabled, 'Left Padding', 4, 0, 12, nil, TextGUI.SetLeftPadding)
				addSlider(TextGUIEnabled, 'Right Padding', 8, 0, 12, nil, TextGUI.SetRightPadding)
				addSlider(TextGUIEnabled, 'Spacing', 0, 0, 6, nil, TextGUI.SetSpacing)
	
				TextGUIEnabled:CreateDropdown({
					Name = 'Sorting',
					Tooltip = 'Biggest - Sorts the modules from biggest to smallest\nSmallest - Sorts the modules from smallest to biggest\na-z - Sorts the modules from a-z\nz-a - Sorts the modules from z-a',
					List = {'Biggest', 'Smallest', 'a-z', 'z-a'},
					Function = function(Val)
						TextGUI:SetSortingMethod(Val)
					end
				})
	
				TextGUIEnabled:CreateDropdown({
					Name = 'Alignment',
					Tooltip = 'Right - Aligns the modules to the right\nLeft - Alings the modules to the left',
					List = {'Right', 'Left'},
					Function = function(Val)
						TextGUI:SetAlignment(Val)
					end
				})
	
				TextGUIEnabled:CreateFont({
					Name = 'Watermark Font',
					Default = 'Montserrat',
					Function = function(Font)
						TextGUI:SetWatermarkFont(Font)
					end
				})
	
				TextGUIEnabled:CreateFont({
					Name = 'Font',
					Default = 'Montserrat',
					Function = function(Font)
						TextGUI:SetFont(Font)
					end
				})
	
				local AnimationEnabled = TextGUIEnabled:CreateToggle({
					Name = 'Animation',
					Default = true,
					Function = function(Enabled)
						TextGUI:SetAnimationEnabled(Enabled)
					end
				})
	
				AnimationEnabled:CreateSlider({
					Name = 'Animation Duration',
					Default = 0.3,
					Min = 0,
					Max = 1,
					Decimal = 100,
					Function = function(Val)
						TextGUI:SetAnimationDuration(Val)
					end
				})
	
				local BackgroundEnabled = TextGUIEnabled:CreateToggle({
					Name = 'Background Enabled',
					Default = true,
					Function = function(Enabled)
						TextGUI:SetBackgroundEnabled(Enabled)
					end
				})
	
				BackgroundEnabled:CreateColorPicker({
					Name = 'Background Color',
					Default = Color3.fromRGB(0, 0, 0),
					DefaultTransparency = 0.5,
					Function = function(Color, Transparency)
						TextGUI:SetBackgroundColor(Color)
						TextGUI:SetBackgroundTransparency(Transparency)
					end,
				})
	
				TextGUIEnabled:CreateSlider({
					Name = 'Corner Radius',
					Default = 4,
					Min = 0,
					Max = 12,
					Function = function(Val)
						TextGUI:SetCornerRadius(Val)
					end
				})
	
				local BarEnabled = TextGUIEnabled:CreateToggle({
					Name = 'Bar Enabled',
					Tooltip = 'Toggles the visibility of the bar on modules',
					Default = true,
					Function = function(Enabled)
						TextGUI:SetBarEnabled(Enabled)
					end
				})
	
				BarEnabled:CreateColorPicker({
					Name = 'Bar Color',
					Default = TextGUI.Bar.Color,
					Function = function(Color)
						TextGUI:SetBarColor(Color)
					end
				})
	
				BarEnabled:CreateSlider({
					Name = 'Bar Thickness',
					Default = 4,
					Min = 1,
					Max = 6,
					Function = function(Val)
						TextGUI:SetBarThickness(Val)
					end
				})
	
				TextGUIEnabled:CreateColorPicker({
					Name = 'Text Color',
					Default = Color3.fromRGB(20, 135, 255),
					Function = function(Color)
						TextGUI:SetTextColor(Color)
					end
				})
				
				local RGB = TextGUIEnabled:CreateToggle({
					Name = 'RGB',
					Tooltip = 'Makes the TextGUI RGB (:',
					Function = function(Enabled)
						TextGUI:SetRGBEnabled(Enabled)
					end
				})
	
				local function createHueSatSliders(module, name)
					local saturationFunction = TextGUI[`SetRGB{name}Saturation`]
					local valueFunction = TextGUI[`SetRGB{name}Value`]
	
					module:CreateSlider({
						Name = name .. ' Sat',
						Default = 1,
						Min = 0,
						Max = 1,
						Decimal = 100,
						Function = function(val)
							saturationFunction(TextGUI, val)
						end
					})
	
					module:CreateSlider({
						Name = name .. ' Val',
						Default = 1,
						Min = 0,
						Max = 1,
						Decimal = 100,
						Function = function(val)
							valueFunction(TextGUI, val)
						end
					})
				end
	
				local function addRGBToggle(name: string, default: boolean, fn: (self: any, enabled: boolean) -> ())
					return RGB:CreateToggle({
						Name = name,
						Default = default,
						Function = function(enabled)
							fn(TextGUI, enabled)
						end
					})
				end
	
				local rgbText = addRGBToggle('Text', true, TextGUI.SetRGBTextEnabled)
				local rgbBackground = addRGBToggle('Background', false, TextGUI.SetRGBBackgroundEnabled)
				local rgbBar = addRGBToggle('Bar', true, TextGUI.SetRGBBarEnabled)
				local rgbWatermark = addRGBToggle('Watermark', false, TextGUI.SetRGBWatermarkEnabled)
				local rgbImage = addRGBToggle('Image', false, TextGUI.SetRGBImageEnabled)
	
				createHueSatSliders(rgbText, 'Text')
				createHueSatSliders(rgbBackground, 'Background')
				createHueSatSliders(rgbBar, 'Bar')
				createHueSatSliders(rgbWatermark, 'Watermark')
				createHueSatSliders(rgbImage, 'Image')
	
				RGB:CreateToggle({
					Name = 'RGB Gradient',
					Function = function(Enabled)
						TextGUI:SetRGBGradientEnabled(Enabled)
					end
				})
	
				RGB:CreateSlider({
					Name = 'RGB Speed',
					Default = 1,
					Min = 0.01,
					Max = 3,
					Decimal = 100,
					Function = function(Val)
						TextGUI:SetRGBSpeed(Val)
					end
				})
	
				RGB:CreateSlider({
					Name = 'RGB Spread',
					Default = 1,
					Min = 0.01,
					Max = 3,
					Decimal = 100,
					Function = function(Val)
						TextGUI:SetRGBSpread(Val)
					end
				})
	
				RGB:CreateSlider({
					Name = 'RGB Refresh Rate',
					Default = 60,
					Min = 1,
					Max = 240,
					Function = function(Val)
						TextGUI:SetRGBRefreshRate(Val)
					end
				})
	
				RGB:CreateDropdown({
					Name = 'RGB Direction',
					Tooltip = 'Down - The RGB effect goes down\nUp - The RGB effect goes up',
					List = {'Down', 'Up'},
					Function = function(Val)
						TextGUI:SetRGBDirection(Val)
					end
				})
			end)
		end)
	
		run(function() -- TopBar Buttons
			ModulesTopBar = createTopBarButton({
				Name = 'Modules',
				Function = function(Visible)
					HideMenus('Modules', if Visible ~= nil then Visible else true)
				end,
			})
			ModulesTopBar:Select(false)
			TidalWave.SelectedTopBar = ModulesTopBar.Object
	
			createTopBarButton({
				Name = 'Config',
				Function = function()
					ConfigMenu:ShowOptions()
					HideMenus('Config')
					StopEditingHudPositions()
				end,
			})
	
			createTopBarButton({
				Name = 'GUI',
				Function = function()
					GuiMenu:ShowOptions()
					HideMenus('GUI')
					StopEditingHudPositions()
				end,
			})
	
			createTopBarButton({
				Name = 'HUD',
				Function = function()
					HudMenu:ShowOptions()
					HideMenus('HUD')
					StopEditingHudPositions()
				end,
			})
		end)
	
		run(function() -- Profiles
			ProfilesMenu = TidalWave:CreateMenu({
				Name = 'Profiles',
			})
	
			function ProfilesMenu:CreateProfileButton(properties)
				return Components.Other.ProfileButton(properties)
			end
	
			local function ClearProfileMenu()
				for _, v in ProfilesMenu.Children:GetChildren() do
					if v:IsA('GuiObject') then
						v:Destroy()
					end
				end
			end
	
			local function CreateMainButtons()
				local PlusButton = Instance.new('TextButton')
				PlusButton.Name = 'Plus'
				PlusButton.BackgroundColor3 = getColor('Background/Button')
				PlusButton.Text = ''
				PlusButton.BorderSizePixel = 0
				PlusButton.Size = UDim2.fromOffset(40, 40)
				PlusButton.AutoButtonColor = false
				PlusButton.LayoutOrder = 69420
				PlusButton.Parent = ProfilesMenu.Children
				addCorner(PlusButton, UDim.new(0, 7))
				AddHighlight(PlusButton)
				listenColor(PlusButton, {'Background/Button'})
	
				local PlusImage = Instance.new('ImageLabel')
				PlusImage.Name = 'Image'
				PlusImage.BackgroundTransparency = 1
				PlusImage.Size = UDim2.fromOffset(24, 24)
				PlusImage.Position = UDim2.fromOffset(8, 8)
				setIcon(PlusImage, 'plus')
				PlusImage.Parent = PlusButton
				listenColor(PlusImage, {'Main/Icons'})
				
				local Import = Instance.new('Frame')
				Import.Name = 'Import'
				Import.BackgroundColor3 = getColor('Background/Button')
				Import.BorderSizePixel = 0
				Import.Size = UDim2.new(1, -100, 0, 40)
				Import.LayoutOrder = -1
				Import.Parent = ProfilesMenu.Children
				addCorner(Import, UDim.new(0, 7))
				listenColor(Import, {'Background/Button'})
	
				local ImportButton = Instance.new('TextButton')
				ImportButton.Name = 'ImportButton'
				ImportButton.BackgroundColor3 = getColor('Background/Secondary')
				ImportButton.Size = UDim2.fromOffset(125, 30)
				ImportButton.Position = UDim2.new(1, -130, 0, 5)
				ImportButton.TextSize = 24
				ImportButton.FontFace = getFont('Regular')
				ImportButton.Text = 'Import'
				ImportButton.AutoButtonColor = false
				ImportButton.TextColor3 = getColor('Text/Primary')
				ImportButton.Parent = Import
				addCorner(ImportButton, UDim.new(0, 7))
				AddHighlight(ImportButton, 'Background/Secondary')
				listenColor(ImportButton, {'Background/Secondary', 'Text/Primary'})
				listenFont(ImportButton, 'Regular'); do
					local ImportPadding = Instance.new('UIPadding')
					ImportPadding.PaddingLeft = UDim.new(0, 5)
					ImportPadding.Parent = ImportButton
				end
				
				local ImportBox = Instance.new('TextBox')
				ImportBox.BackgroundColor3 = getColor('Background/Secondary')
				ImportBox.BorderSizePixel = 0
				ImportBox.Size = UDim2.fromOffset(300, 30)
				ImportBox.Position = UDim2.fromOffset(5, 5)
				ImportBox.ClearTextOnFocus = false
				ImportBox.PlaceholderText = '[Copied Config here]'
				ImportBox.TextColor3 = getColor('Text/Primary')
				ImportBox.PlaceholderColor3 = getColor('Text/Placeholder')
				ImportBox.FontFace = getFont('Regular')
				ImportBox.TextSize = 24
				ImportBox.Text = ''
				ImportBox.ClipsDescendants = true
				ImportBox.Parent = Import
				addCorner(ImportBox, UDim.new(0, 7))
				listenColor(ImportBox, {'Background/Secondary', 'Text/Primary'})
				listenColor(ImportBox, {'Text/Placeholder'})
				listenFont(ImportBox, 'Regular'); do
					local TextPadding = Instance.new('UIPadding')
					TextPadding.PaddingLeft = UDim.new(0, 5)
					TextPadding.PaddingRight = UDim.new(0, 5)
					TextPadding.Parent = ImportBox
				end
	
				ImportButton.MouseButton1Click:Connect(function()
					if ImportBox.Text ~= '' then
						local Name = 'imported profile'
						if table.find(TidalWave.Profiles, Name) then
							Name ..= ' 2'
						end
	
						ProfilesMenu:CreateProfileButton({
							Name = Name,
							Imported = ImportBox.Text
						})
						ImportBox.Text = ''
					end
				end)
	
				PlusButton.MouseButton1Click:Connect(function()
					local Name = 'new profile'
					if table.find(TidalWave.Profiles, Name) then
						Name ..= ' 2'
					end
	
					ProfilesMenu:CreateProfileButton({
						Name = Name,
						New = true,
					})
				end)
			end
	
			local function CreateProfiles()
				for i, v in TidalWave.Profiles do
					ProfilesMenu:CreateProfileButton({
						Name = v,
						LayoutOrder = i
					})
				end
			end
	
			createTopBarButton({
				Name = 'Profiles',
				Function = function()
					HideMenus('Profiles')
					StopEditingHudPositions()
					ClearProfileMenu()
					CreateMainButtons()
					CreateProfiles()
				end,
			})
		end)
	
		run(function() -- Friends
			FriendsMenu = TidalWave:CreateMenu({
				Name = 'Friends'
			})
	
			function FriendsMenu:CreateFriendButton(properties)
				return Components.Other.FriendButton(properties)
			end
	
			local UseFriends, RecolorFriends, FriendColor, FriendTransparency, AllowDisplayName, List
	
			local function refresh()
				if Libraries.EntityLib then
					Libraries.EntityLib:Refresh()
				end
			end
	
			UseFriends = FriendsMenu:CreateToggle({
				Name = 'Use Friends',
				Default = true,
				Function = refresh
			})
	
			RecolorFriends = FriendsMenu:CreateToggle({
				Name = 'Recolor Friends',
				Default = true,
				Function = refresh
			})
	
			FriendColor = FriendsMenu:CreateColorPicker({
				Name = 'Friend Color',
				Default = Color3.Green,
				Function = refresh
			})
	
			FriendTransparency = FriendsMenu:CreateTransparencySlider({
				Name = 'Friend Transparency',
				Default = 0.5,
				Function = refresh
			})
	
			AllowDisplayName = FriendsMenu:CreateToggle({
				Name = 'Allow Display Name',
				Tooltip = 'Checks for Displaynames and Usernames',
				Default = true,
				Function = refresh
			})
	
			List = FriendsMenu:CreateTextList({
				Name = 'Friends',
				Function = refresh
			})
	
			local function checkName(name: string): boolean
				name = name:lower()
				for _, str in List.Enabled do
					if str:lower() == name then
						return true
					end
				end
	
				return false
			end
	
			function TidalWave:IsFriend(player: Player)
				if typeof(player) == 'Instance' and player:IsA('Player') then
					if checkName(player.Name) then
						return true
					elseif AllowDisplayName.Enabled and player.DisplayName ~= player.Name then
						return checkName(player.DisplayName)
					end
				end
	
				return false
			end
			
			function TidalWave:GetFriendColor(player: Player)
				if typeof(player) == 'Instance' and player:IsA('Player') and UseFriends.Enabled and RecolorFriends.Enabled and TidalWave:IsFriend(player) then
					return FriendColor.Color, FriendTransparency.Value
				end
	
				return nil, nil
			end
	
			createTopBarButton({
				Name = 'Friends',
				Function = function()
					FriendsMenu:ShowOptions()
					HideMenus('Friends')
					StopEditingHudPositions()
				end
			})
		end)
	end)
	
	run(function() -- Input Handling
		local startCursor, stopCursor = run(function() -- Cursor
			local mouseToggledConnection, preRenderConnection
		
			local function stopPreRender()
				if preRenderConnection then
					preRenderConnection:Disconnect()
					preRenderConnection = nil
				end
			end
		
			local function stopMouse()
				if mouseToggledConnection then
					mouseToggledConnection:Disconnect()
					mouseToggledConnection = nil
				end
			end
		
			local function mouseToggled()
				if InputService.MouseIconEnabled then
					stopPreRender()
					cursor.Visible = false
				else
					cursor.Visible = true
					preRenderConnection = RunService.PreRender:Connect(function()
						local MouseLocation = InputService:GetMouseLocation()
						cursor.Position = UDim2.fromOffset(MouseLocation.X, MouseLocation.Y)
					end)
				end
			end
		
			local function stopCursor()
				stopMouse()
				stopPreRender()
				cursor.Visible = false
			end
		
			local function startCursor()
				stopCursor()
				mouseToggled()
				mouseToggledConnection = InputService:GetPropertyChangedSignal('MouseEnabled'):Connect(mouseToggled)
			end
		
			TidalWave:Clean(stopCursor)
	
			return startCursor, stopCursor
		end)
	
		local allowedInputTypes = {
			['MouseButton1'] = true,
			['MouseButton2'] = true,
			['MouseButton3'] = true,
		}
	
		local function getCurrentMenu()
			for _, v in TidalWave.Menus do
				if v.Object.Visible then
					return v
				end
			end
			return nil
		end
	
		local function showPreviousMenu()
			for name, menu in TidalWave.Menus do
				if name == PrevMenu then
					menu:Show()
					break
				end
			end
		end
	
		local function stopCurrentAction()
			if MenuOptions.Object.Visible then
				MenuOptions:Hide()
				showPreviousMenu()
			elseif CurrentColorPicker then
				CurrentColorPicker.Visible = false
				CurrentColorPicker = nil
				if ColorPickerHidMenuOptions then
					MenuOptions:Show()
				else
					showPreviousMenu()
				end
			elseif getCurrentMenu() then
				ModulesTopBar:Select()
			elseif DoneButton.Visible then
				StopEditingHudPositions()
			elseif MobileDoneButton and MobileDoneButton.Visible then
				StopEditingMobilePositions()
			else
				return false
			end
	
			return true
		end
	
		local function menuKeybindPressed()
			if stopCurrentAction() then return end
	
			TopBar.Visible = not CategoryHolder.Visible
			if not TidalWave.CategoryAnimations then
				CategoryHolder.Visible = not CategoryHolder.Visible
			end
	
			if CategoryHolder.Visible then
				Tooltip.Visible = false
				stopCursor()
			else
				startCursor()
			end
	
			for _, category in TidalWave.Categories do
				category:Toggle()
			end
	
			if not CategoryHolder.Visible and TidalWave.CategoryAnimations then
				CategoryHolder.Visible = true
				Modal.Visible = true
			end
		end
	
		local function isValidEndInput(input: InputObject): boolean
			if input.KeyCode == Enum.KeyCode.Escape then
				return true
			end
	
			return input.KeyCode == Enum.KeyCode.None and not AllowMouseBinding.Enabled
		end
	
		local function isValidInput(input)
			if input.KeyCode == Enum.KeyCode.Escape then
				return false
			elseif input.KeyCode == Enum.KeyCode.None then
				if AllowMouseBinding.Enabled then
					return allowedInputTypes[input.UserInputType.Name] ~= nil
				else
					return false
				end
			end
	
			return true
		end
	
		TidalWave:Clean(InputService.InputBegan:Connect(function(input)
			if InputService:GetFocusedTextBox() then return end
	
			if TidalWave.Binding and isValidEndInput(input) then
				TidalWave.Binding:SetKeybind(TidalWave.Binding.Keybind)
				TidalWave.Binding = nil
			elseif isValidInput(input) then
				local keyCode = input.KeyCode == Enum.KeyCode.None and input.UserInputType.Name or input.KeyCode.Name
				table.insert(TidalWave.PressedKeys, keyCode)
				if TidalWave.Binding then
					TidalWave.Binding:SetKeybind(table.concat(TidalWave.PressedKeys, '+'))
				else
					if TopBar.Visible and allowedInputTypes[keyCode] then return end
	
					for _, keybind in TidalWave.ActiveKeybinds do
						if keybind:Check(input) then
							keybind.Triggered:Fire(true, keybind.Hold)
						end
					end
				end
			end
		end))
	
		TidalWave:Clean(InputService.InputEnded:Connect(function(input)
			if isValidInput(input) then
				local keyCode = input.KeyCode == Enum.KeyCode.None and input.UserInputType.Name or input.KeyCode.Name
				table.removeValue(TidalWave.PressedKeys, keyCode)
				if TidalWave.Binding then
					TidalWave.Binding = nil
					table.clear(TidalWave.PressedKeys)
				else
					for _, keybind in TidalWave.ActiveKeybinds do
						if keybind:Check(input) then
							keybind.Triggered:Fire(false, keybind.Hold)
						end
					end
				end
			end
		end))
	
		self:Clean(MenuKeybind.Triggered:Connect(function(pressed)
			if pressed then
				menuKeybindPressed()
			end
		end))
	
		if InputService.TouchEnabled then
			Components.Other.MobileButton({
				Name = '🌊',
				Size = UDim2.fromOffset(32, 32),
				Position = UDim2.new(1, -90, 0, 24),
				Released = menuKeybindPressed
			})
		end
	end)
	
	run(function() -- Categories
		for _, name in {'Combat', 'Player', 'Movement', 'Visuals', 'World', 'Other', 'Animations'} do
			TidalWave:CreateCategory({
				Name = name
			})
		end
	end)
	
	Components.Other.Search()
	
	self.Init = nil
end

Components = {
	Category = {
		Button = function(properties)
			local Button = {
				Keybind = 'None',
				Options = {},
				Keybinds = {},
				Buttons = {},
				Category = properties.Category
			}
			
			local name = properties.Name
			local subbedName = name:gsub(' ', '')
			
			local button = Instance.new('TextButton')
			button.BorderSizePixel = 0
			button.Name = `{subbedName}Button`
			button.BackgroundColor3 = getColor('Background/Button')
			button.TextXAlignment = Enum.TextXAlignment.Left
			button.Size = UDim2.new(1, 0, 0, 26)
			button.TextColor3 = getColor('Text/Primary')
			button.TextSize = 15
			button.FontFace = getFont('Regular')
			button.Text = name
			button.AutoButtonColor = false
			button.LayoutOrder = table.len(Button.Category.Options)
			button.Parent = properties.Parent
			addTooltip(button, properties.Tooltip or properties.Info, true)
			AddHighlight(button, nil, true)
			listenColor(button, {'Background/Button', 'Text/Primary'})
			listenFont(button, 'Regular')
			
			local Padding = Instance.new('UIPadding')
			Padding.PaddingLeft = UDim.new(0, 5)
			Padding.Parent = button
			
			function Button:Toggle()
				if properties.Function then
					properties.Function()
				end
			end
			
			function Button:Save(data)
				data[subbedName] = {
					Options = TidalWave:SaveOptions(self.Options),
					Keybinds = TidalWave:SaveOptions(self.Keybinds)
				}
			end
			
			function Button:Load(data)
				if data.Options then
					TidalWave:LoadOptions(self.Options, data.Options)
				end
				if data.Keybinds then
					TidalWave:LoadOptions(self.Keybinds, data.Keybinds)
				end
			end
			
			Components.Options.Keybind({
				Name = 'Toggle',
				Text = 'Keybind',
				Module = Button,
				Parent = TidalWave.Menus.Options.Children
			})
			
			if properties.Function then
				button.MouseButton1Click:Connect(properties.Function)
			end
			
			local function showComponent(component)
				component.Object.Visible = if component.Visible ~= nil then component.Visible else true
			end
			
			local function openOptions()
				Tooltip.Visible = false
				CategoryHolder.Visible = false
				TidalWave.Menus.Options:HideChildren()
			
				for _, option in Button.Options do
					showComponent(option)
				end
				for _, keybind in Button.Keybinds do
					showComponent(keybind)
				end
				for _, button in Button.Buttons do
					showComponent(button)
				end
			
				TidalWave.Menus.Options.Object.Title.Text = name
				TidalWave.Menus.Options:Show()
			end
			
			button.MouseButton2Click:Connect(openOptions)
			if InputService.TouchEnabled then
				button.TouchLongPress:Connect(openOptions)
			end
			
			Button.Object = button
			
			for component, fn in Components.Options do
				Button[`Create{component}`] = function(_, properties)
					properties.Parent = TidalWave.Menus.Options.Children
					properties.LayoutOrder = table.len(Button.Options) + table.len(Button.Keybinds)
					properties.Module = Button
			
					return fn(properties)
				end
			end
			
			TidalWave.Buttons[subbedName] = Button
			Button.Category.Options[subbedName] = Button
			
			return Button
		end,
		Module = function(properties)
			local name = properties.Name
			local subbedName = name:gsub(' ', '')
			local categoryObject = properties.Category.Object
			
			local Module = {
				Enabled = false,
				Disabled = true,
				Keybind = 'None',
				ExtraText = properties.ExtraText,
				Category = properties.Category,
				Name = name,
				Options = {},
				Keybinds = {},
				Buttons = {}
			}
			
			local button = Instance.new('TextButton')
			button.Name = `{subbedName}Module`
			button.BorderSizePixel = 0
			button.BackgroundColor3 = getColor('Background/Button')
			button.Text = name
			button.TextXAlignment = Enum.TextXAlignment.Left
			button.Size = UDim2.new(1, 0, 0, 26)
			button.TextColor3 = getColor('Text/Primary')
			button.TextSize = 15
			button.AutoButtonColor = false
			button.FontFace = getFont('Regular')
			button.LayoutOrder = table.len(Module.Category.Options)
			button.Parent = properties.Parent
			addTooltip(button, properties.Tooltip or properties.Info, true)
			AddHighlight(button, nil, true)
			Maid:Add(Module)
			Maid:AddInstance(Module)
			listenColor(button, {'Background/Button', 'Background/ButtonHover', 'Text/ModuleEnabled', 'Text/Primary'}, function()
				button.BackgroundColor3 = (searchMatches[button] or button.GuiState == Enum.GuiState.Hover) and getColor('Background/ButtonHover') or getColor('Background/Button')
				button.TextColor3 = Module.Enabled and getColor('Text/ModuleEnabled') or getColor('Text/Primary')
			end)
			listenFont(button, 'Regular')
			
			local padding = Instance.new('UIPadding')
			padding.PaddingLeft = UDim.new(0, 5)
			padding.Parent = button
			
			local enabledBar = Instance.new('Frame')
			enabledBar.Name = 'Enabled'
			enabledBar.BackgroundColor3 = getColor('Main/DisabledBar')
			enabledBar.Size = UDim2.fromOffset(2, 20)
			enabledBar.Position = UDim2.new(1, -6, 0, 3)
			enabledBar.BorderSizePixel = 0
			enabledBar.Parent = button
			listenColor(enabledBar, {'Main/EnabledBar', 'Main/DisabledBar'}, function()
				enabledBar.BackgroundColor3 = Module.Enabled and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
			end)
			
			local textBounds = getTextBounds(name, 15, button.FontFace).X + 15
			if textBounds > categoryObject.Size.X.Offset then
				categoryObject.Size = UDim2.fromOffset(textBounds, categoryObject.Size.Y.Offset)
				updateCategoryPositions()
			end
			
			local keybind = Components.Options.Keybind({
				Name = 'Toggle',
				Text = 'Keybind',
				UseHold = true,
				Module = Module,
				IsModuleKeybind = true,
				Parent = TidalWave.Menus.Options.Children,
			})
			
			keybind.Triggered:Connect(function(pressed, held)
				if pressed or (held and Module.Enabled ~= pressed) then
					Module:Toggle()
				end
			end)
			
			function Module:Toggle(noNotify)
				self.Disabled = self.Enabled
				self.Enabled = not self.Enabled
				if not noNotify then
					local toggleString = self.Enabled and 'Enabled' or 'Disabled'
					local Color = getColor(`Notification/Module{toggleString}`):ToHex()
					Notify({
						Title = 'Module Toggled',
						Text = `{name} has been <font color = '#{Color}'>{toggleString}</font>`,
						Duration = TidalWave.Notifications.Durations.ModuleToggled,
					})
				end
			
				if keybind.MobileButton then
					keybind.MobileButton.BackgroundColor3 = self.Enabled and getColor('Text/ModuleEnabled') or getColor('Background/MobileButton')
				end
			
				button.TextColor3 = self.Enabled and getColor('Text/ModuleEnabled') or getColor('Text/Primary')
				enabledBar.BackgroundColor3 = self.Enabled and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
			
				if self.Enabled then
					TextGUI:AddModule(name, self.ExtraText)
					if properties.Enabled then
						task.spawn(properties.Enabled)
					end
				else
					TextGUI:RemoveModule(name)
					self:DisconnectAll()
					self:ClearInstances()
					if properties.Disabled then
						task.spawn(properties.Disabled)
					end
				end
			
				if properties.Function then
					task.spawn(properties.Function, self.Enabled)
				end
			end
			
			function Module:Enable(noNotify)
				if not self.Enabled then
					self:Toggle(noNotify)
				end
			end
			
			function Module:Disable(noNotify)
				if self.Enabled then
					self:Toggle(noNotify)
				end
			end
			
			function Module:Restart()
				if self.Enabled then
					self:Toggle(true)
					self:Toggle(true)
				end
			end
			
			function Module:Hook(fn, hook)
				if self.Disabled then return end
				local old = hookfunction(fn, hook)
				self:Clean(restorefunction, fn, old)
				return old
			end
			
			function Module:Save(data)
				data[subbedName] = {
					Enabled = self.Enabled,
					Options = TidalWave:SaveOptions(self.Options),
					Keybinds = TidalWave:SaveOptions(self.Keybinds)
				}
			end
			
			function Module:Load(data)
				if data.Options then
					TidalWave:LoadOptions(self.Options, data.Options)
				end
				if data.Keybinds then
					TidalWave:LoadOptions(self.Keybinds, data.Keybinds)
				end
				if data.Enabled ~= self.Enabled then
					self:Toggle(true)
				end
			end
			
			function Module:UpdateTextGUI()
				TextGUI:UpdateExtraText(name)
			end
			
			local function showComponent(component)
				component.Object.Visible = if component.Visible ~= nil then component.Visible else true
			end
			
			local function openOptions()
				Tooltip.Visible = false
				CategoryHolder.Visible = false
				TidalWave.Menus.Options:HideChildren()
				
				for _, option in Module.Options do
					showComponent(option)
				end
				for _, keybind in Module.Keybinds do
					showComponent(keybind)
				end
				for _, button in Module.Buttons do
					showComponent(button)
				end
			
				TidalWave.Menus.Options.Object.Title.Text = name
				TidalWave.Menus.Options:Show()
			end
			
			button.MouseButton1Click:Connect(function()
				Module:Toggle()
			end)
			
			button.MouseButton2Click:Connect(openOptions)
			if InputService.TouchEnabled then
				button.TouchLongPress:Connect(openOptions)
			end
			
			Module.Object = button
			
			for component, fn in Components.Options do
				Module[`Create{component}`] = function(_, properties)
					properties.Parent = TidalWave.Menus.Options.Children
					properties.LayoutOrder = table.len(Module.Options) + table.len(Module.Keybinds)
					properties.Module = Module
					return fn(properties)
				end
			end
			
			TidalWave.Modules[subbedName] = Module
			Module.Category.Options[subbedName] = Module
			
			return Module
		end,
		PlayerModule = function(properties)
			local Module, TargetTextBox
			
			local Target = {
				Player = nil,
				Entity = nil
			}
			
			local EntityLib = Libraries.EntityLib
			
			local function PlayerAdded(NewPlayer)
				if TargetTextBox:CheckPlayer(NewPlayer) then
					Target.Player = NewPlayer
				end
			end
			
			local function PlayerRemoved(PlayerRemoving)
				if PlayerRemoving == Target.Player then
					Notify({
						Title = properties.Name,
						Text = properties.Name ..  ' has been disabled because the player left',
						Type = 'Warning',
						Duration = 10
					})
			
					Module:Toggle(true)
					Target.Player = nil
				end
			end
			
			local function EntityAdded(Entity)
				if Entity.Player and Target.Player and Entity.Player == Target.Player then
					Target.Entity = Entity
				end
			end
			
			local function EntityRemoved(Entity)
				if Entity.Player and Target.Player and Entity.Player == Target.Player then
					Target.Entity = nil
				end
			end
			
			Module = properties.Category:CreateModule({
				Name = properties.Name,
				Tooltip = properties.Tooltip,
				Enabled = properties.Enabled,
				Function = function(enabled)
					if enabled then
						TargetTextBox:Refresh()
			
						Module:Clean(Players.PlayerAdded:Connect(PlayerAdded))
						Module:Clean(Players.PlayerRemoving:Connect(PlayerRemoved))
						Module:Clean(EntityLib.Events.EntityAdded:Connect(EntityAdded))
						Module:Clean(EntityLib.Events.EntityRemoved:Connect(EntityRemoved))
					end
			
					properties.Function(enabled)
				end,
			})
			
			TargetTextBox = Module:CreatePlayerTextBox({
				Name = 'Target',
				Placeholder = '[Player Name]',
				Function = function(SelectedPlayer)
					Target.Player = SelectedPlayer
					Target.Entity = Target.Player and EntityLib:FindEntity(Target.Player) or nil
				end
			})
			
			return Module, Target
		end,
	},
	Main = {
		Category = function(properties)
			local rng = Random.new(table.len(TidalWave.Categories))
			local name = properties.Name
			local subbedName = name:gsub(' ', '')
			local Category = {
				Expanded = true,
				ClosedPosition = UDim2.fromScale(rng:NextNumber(-1, 1), rng:NextInteger(0, 1) == 0 and -1 or 1),
				OpenedPosition = UDim2.zero,
				Options = {}
			}
			
			local openTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			local closeTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			local OpenTween, CloseTween, ExpandTween, ArrowTween
			
			local topbar = Instance.new('TextButton')
			topbar.Name = `{name}Category`
			topbar.BackgroundColor3 = getColor('Main/Accent')
			topbar.Position = Category.ClosedPosition
			topbar.Size = UDim2.fromOffset(180, 26)
			topbar.Text = ''
			topbar.Parent = CategoryHolder
			listenColor(topbar, {'Main/Accent'})
			
			local corner = Instance.new('UICorner')
			corner.CornerRadius = UDim.zero
			corner.TopLeftRadius = UDim.new(0, 5)
			corner.TopRightRadius = UDim.new(0, 5)
			corner.Parent = topbar
			
			local nameLabel = Instance.new('TextLabel')
			nameLabel.Name = 'NameLabel'
			nameLabel.BackgroundTransparency = 1
			nameLabel.Text = name
			nameLabel.TextColor3 = getColor('Text/Primary')
			nameLabel.FontFace = getFont('Medium')
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.TextSize = 20
			nameLabel.Size = UDim2.fromScale(1, 1)
			nameLabel.Position = UDim2.fromOffset(10, 0)
			nameLabel.Parent = topbar
			listenColor(nameLabel, {'Text/Primary'})
			listenFont(nameLabel, 'Medium')
			
			local dragDetector = Instance.new('UIDragDetector')
			dragDetector.CursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			dragDetector.ActivatedCursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			dragDetector.Parent = topbar
			
			local contentFrame = Instance.new('Frame')
			contentFrame.Name = 'ChildrenFrame'
			contentFrame.Size = UDim2.new(1, 0, 0, 380)
			contentFrame.Position = UDim2.fromScale(0, 1)
			contentFrame.BackgroundColor3 = getColor('Background/Button')
			contentFrame.BorderSizePixel = 0
			contentFrame.Active = true
			contentFrame.Parent = topbar
			listenColor(contentFrame, {'Background/Button'})
			
			local contentCorner = Instance.new('UICorner')
			contentCorner.CornerRadius = UDim.zero
			contentCorner.BottomLeftRadius = UDim.new(0, 5)
			contentCorner.BottomRightRadius = UDim.new(0, 5)
			contentCorner.Parent = contentFrame
			
			local children = Instance.new('ScrollingFrame')
			children.Name = 'Children'
			children.Size = UDim2.new(1, 0, 1, -4)
			children.BackgroundTransparency = 1
			children.CanvasSize = UDim2.zero
			children.ScrollBarThickness = 0
			children.ScrollBarImageTransparency = 1
			children.HorizontalScrollBarInset = Enum.ScrollBarInset.None
			children.Active = true
			children.Parent = contentFrame
			
			local padding = Instance.new('UIPadding')
			padding.PaddingBottom = UDim.new(0, 4)
			padding.Parent = children
			
			local layout = Instance.new('UIListLayout')
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = children
			
			local arrow = Instance.new('TextButton')
			arrow.Name = 'Arrow'
			arrow.Size = UDim2.fromOffset(26, 26)
			arrow.Position = UDim2.new(1, -26, 0, 0)
			arrow.BackgroundTransparency = 1
			arrow.Text = ''
			arrow.Parent = topbar
			
			local arrowImage = Instance.new('ImageLabel')
			arrowImage.Name = 'Image'
			arrowImage.Size = UDim2.fromOffset(24, 24)
			arrowImage.Position = UDim2.fromOffset(1, 1)
			arrowImage.BackgroundTransparency = 1
			setIcon(arrowImage, 'chevron-down')
			arrowImage.Parent = arrow
			listenColor(arrowImage, {'Main/Icons'})
			
			local function getChildrenSize()
				local size = Category.Expanded and layout.AbsoluteContentSize.Y / GuiScale.Scale or 0
				size = math.min(size, (26 * 16))
				if size > 0 then
					size += 4
				end
			
				return size
			end
			
			local function getCanvasSize()
				return Category.Expanded and layout.AbsoluteContentSize.Y / GuiScale.Scale or 0
			end
			
			layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
				contentFrame.Size = UDim2.new(1, 0, 0, getChildrenSize())
				children.CanvasSize = UDim2.new(1, 0, 0, getCanvasSize())
			end)
			
			function Category:Expand(instant: boolean?)
				self.Expanded = not self.Expanded
				if not TidalWave.CategoryAnimations or instant == true then
					contentFrame.Size = UDim2.new(1, 0, 0, getChildrenSize())
					children.Visible = self.Expanded
					arrow.Rotation = self.Expanded and 0 or -90
					corner.BottomLeftRadius = UDim.new(0, self.Expanded and 0 or 5)
					corner.BottomRightRadius = UDim.new(0, self.Expanded and 0 or 5)
					return
				end
			
				if ExpandTween then
					ExpandTween:Cancel()
				end
				if ArrowTween then
					ArrowTween:Cancel()
				end
			
				ExpandTween = TweenService:Create(contentFrame, openTweenInfo, {Size = UDim2.new(1, 0, 0, getChildrenSize())})
				ArrowTween = TweenService:Create(arrow, openTweenInfo, {Rotation = self.Expanded and 0 or -90})
			
				if self.Expanded then
					contentFrame.Visible = true
					corner.BottomLeftRadius = UDim.zero
					corner.BottomRightRadius = UDim.zero
				else
					ExpandTween.Completed:Once(function(State)
						if State == Enum.PlaybackState.Completed then
							contentFrame.Visible = false
							corner.BottomLeftRadius = UDim.new(0, 5)
							corner.BottomRightRadius = UDim.new(0, 5)
							ExpandTween, ArrowTween = nil, nil
						end
					end)
				end
			
				ExpandTween:Play()
				ArrowTween:Play()
			end
			
			dragDetector.DragContinue:Connect(function()
				Category.OpenedPosition = topbar.Position
			end)
			
			function Category:Toggle()
				local visible = CategoryHolder.Visible
				if TidalWave.CategoryAnimations then
					if visible and not CloseTween then
						CloseTween = TweenService:Create(topbar, closeTweenInfo, {Position = self.ClosedPosition})
						CloseTween:Play()
						CloseTween.Completed:Once(function(State)
							if State == Enum.PlaybackState.Completed and visible then
								CategoryHolder.Visible = false
								Modal.Visible = false
							end
							CloseTween = nil
						end)
					else
						if CloseTween then
							CloseTween:Cancel()
							TidalWave.TopBar.Visible = true
						end
						OpenTween = TweenService:Create(topbar, openTweenInfo, {Position = self.OpenedPosition})
						OpenTween:Play()
						OpenTween.Completed:Once(function()
							OpenTween = nil
						end)
					end
				else
					Modal.Visible = visible
					TidalWave.TopBar.Visible = visible
					topbar.Position = visible and self.OpenedPosition or self.ClosedPosition
				end
			end
			
			function Category:SetOpenedPosition(Pos)
				self.OpenedPosition = Pos
				if CategoryHolder.Visible and not self:IsMoving() then
					topbar.Position = self.OpenedPosition
				end
			end
			
			function Category:IsMoving()
				return OpenTween ~= nil or CloseTween ~= nil
			end
			
			function Category:Save(data)
				data[subbedName] = {
					Location = UDim2ToTable(self.OpenedPosition),
					Expanded = self.Expanded
				}
			end
			
			function Category:Load(data)
				if data.Location then
					local location = tableToUDim2(data.Location)
					self:SetOpenedPosition(location)
				end
			
				if self.Expanded ~= data.Expanded then
					self:Expand(true)
				end
			end
			
			arrow.MouseButton1Click:Connect(function()
				Category:Expand()
			end)
			
			arrow.MouseButton2Down:Connect(function()
				Category:Expand()
			end)
			
			topbar.InputBegan:Connect(function(Input)
				if Input.UserInputType == Enum.UserInputType.MouseButton2 then
					Category:Expand()
				end
			end)
			
			function Category:CreateModule(properties)
				TidalWave:RemoveModule(properties.Name)
			
				properties.Category = self
				properties.Parent = children
			
				return Components.Category.Module(properties)
			end
			
			function Category:CreateButton(properties)
				TidalWave:RemoveButton(properties.Name)
			
				properties.Category = self
				properties.Parent = children
				
				return Components.Category.Button(properties)
			end
			
			function Category:CreatePlayerModule(properties)
				TidalWave:RemoveModule(properties.Name)
			
				properties.Category = self
				properties.Parent = children
				
				return Components.Category.PlayerModule(properties)
			end
			
			Category.Object = topbar
			Category.Children = children
			
			TidalWave.Categories[subbedName] = Category
			table.insert(TidalWave.CategoryList, subbedName)
			
			updateCategoryPositions()
			
			return Category
		end,
		Menu = function(properties)
			local Menu = {
				Options = {},
				Buttons = {},
				Keybinds = {}
			}
			
			const name = properties.Name
			const subbedName = name:gsub(' ', '')
			const TOPBAR_HALF_SIZE = Vector2.new(350, 270)
			
			local function getMiddlePosition(): UDim2
				const viewportSize = (camera.ViewportSize / 2) / GuiScale.Scale
				const position = (viewportSize - TOPBAR_HALF_SIZE)
				
				return UDim2.fromOffset(position.X, position.Y)
			end
			
			local topbar = Instance.new('TextButton')
			topbar.Position = getMiddlePosition()
			topbar.Size = UDim2.fromOffset(700, 40)
			topbar.BackgroundColor3 = getColor('Main/Accent')
			topbar.Text = ''
			topbar.AutoButtonColor = false
			topbar.Name = `{subbedName}Menu`
			topbar.Visible = false
			topbar.Parent = MenuHolder
			listenColor(topbar, {'Main/Accent'})
			
			local dragDetector = Instance.new('UIDragDetector')
			dragDetector.CursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			dragDetector.ActivatedCursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			dragDetector.Parent = topbar
			
			local corner = Instance.new('UICorner')
			corner.CornerRadius = UDim.zero
			corner.TopLeftRadius = UDim.new(0, 10)
			corner.TopRightRadius = UDim.new(0, 10)
			corner.Parent = topbar
			
			local nameLabel = Instance.new('TextLabel')
			nameLabel.Name = 'Title'
			nameLabel.Size = UDim2.fromScale(1, 1)
			nameLabel.Position = UDim2.fromOffset(10, 0)
			nameLabel.BackgroundTransparency = 1
			nameLabel.Text = name
			nameLabel.TextSize = 32
			nameLabel.FontFace = getFont('Medium')
			nameLabel.TextColor3 = getColor('Text/Primary')
			nameLabel.Parent = topbar
			listenColor(nameLabel, {'Text/Primary'})
			listenFont(nameLabel, 'Medium')
			
			local children = Instance.new('ScrollingFrame')
			children.Name = 'Children'
			children.Size = UDim2.new(1, 0, 0, 500)
			children.Position = UDim2.fromScale(0, 1)
			children.BackgroundColor3 = getColor('Background/Primary')
			children.CanvasSize = UDim2.zero
			children.ScrollBarThickness = 6
			children.ScrollingDirection = Enum.ScrollingDirection.Y
			children.BorderSizePixel = 0
			children.HorizontalScrollBarInset = Enum.ScrollBarInset.None
			children.Active = true
			children.Parent = topbar
			listenColor(children, {'Background/Primary'})
			
			local childrenCorner = Instance.new('UICorner')
			childrenCorner.CornerRadius = UDim.zero
			childrenCorner.BottomLeftRadius = UDim.new(0, 10)
			childrenCorner.BottomRightRadius = UDim.new(0, 10)
			childrenCorner.Parent = children
			
			local padding = Instance.new('UIPadding')
			padding.PaddingTop = UDim.new(0, 10)
			padding.PaddingBottom = UDim.new(0, 10)
			padding.Parent = children
			
			local layout = Instance.new('UIListLayout')
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			layout.Padding = UDim.new(0, 5)
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = children
			
			local close = Instance.new('TextButton')
			close.Name = 'Close'
			close.Size = UDim2.fromOffset(40, 40)
			close.Position = UDim2.new(1, -40, 0, 0)
			close.BackgroundTransparency = 1
			close.Text = ''
			close.Parent = topbar
			
			local closeImage = Instance.new('ImageLabel')
			closeImage.Name = 'Image'
			closeImage.Size = UDim2.fromOffset(36, 36)
			closeImage.Position = UDim2.fromOffset(2, 2)
			closeImage.BackgroundTransparency = 1
			setIcon(closeImage, 'x')
			closeImage.Parent = close
			listenColor(closeImage, {'Main/Icons'})
			
			local function getCanvasSize()
				return (layout.AbsoluteContentSize.Y + 400) / GuiScale.Scale
			end
			
			layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
				children.CanvasSize = UDim2.new(1, 0, 0, getCanvasSize())
			end)
			children.CanvasSize = UDim2.new(1, 0, 0, getCanvasSize())
			
			local closeFunction = function()
				ModulesTopBar:Select()
			end
			
			close.MouseButton1Click:Connect(function()
				topbar.Visible = false
				closeFunction()
			end)
			
			function Menu:BindToClose(fn)
				if typeof(fn) == 'function' then
					closeFunction = fn
				end
			end
			
			function Menu:Show()
				topbar.Position = getMiddlePosition()
				topbar.Visible = true
			end
			
			function Menu:Hide()
				topbar.Visible = false
			end
			
			function Menu:HideOptions()
				for _, option in Menu.Options do
					option.Object.Visible = false
				end
			end
			
			function Menu:HideChildren()
				for _, obj in children:GetChildren() do
					if obj:IsA('GuiObject') then
						obj.Visible = false
					end
				end
			end
			
			function Menu:ShowOptions()
				for _, option in Menu.Options do
					option.Object.Visible = if option.Visible ~= nil then option.Visible else true
				end
			end
			
			function Menu:ShowChildren()
				for _, obj in children:GetChildren() do
					if obj:IsA('GuiObject') then
						obj.Visible = true
					end
				end
			end
			
			function Menu:ClearAllChildren()
				for _, option in Menu.Options do
					if option.Enabled then
						option:Toggle()
					end
					option.Object:Destroy()
				end
				table.clear(Menu.Options)
				table.clear(Menu.Keybinds)
			end
			
			function Menu:CreateOption(properties)
				properties.Parent = children
				properties.LayoutOrder = table.len(Menu.Options) + table.len(Menu.Keybinds)
				properties.Module = Menu
			
				local Toggle = Components.Options.Toggle(properties)
				Toggle.Options = {}
				Toggle.Buttons = {}
				Toggle.Keybinds = {}
			
				local function ShowOptions()
					MenuOptions.Object.Title.Text = name
					for i, v in TidalWave.Menus do
						if i == 'MenuOptions' then
							v:Show()
						else
							v:Hide()
						end
					end
					
					for _, option in MenuOptions.Options do
						if option.Hide then
							option:Hide()
						else
							option.Object.Visible = false
						end
					end
					for _, option in MenuOptions.Keybinds do
						option.Object.Visible = false
					end
					for _, option in MenuOptions.Buttons do
						option.Object.Visible = false
					end
			
					for _, option in Toggle.Options do
						if option.Show then
							option:Show()
						else
							option.Object.Visible = option.Visible
						end
					end
					for _, button in Toggle.Buttons do
						button.Object.Visible = button.Visible
					end
				end
				
				Toggle.Object.Button.MouseButton2Click:Connect(ShowOptions)
				if InputService.TouchEnabled then
					Toggle.Object.Button.TouchLongPress:Connect(ShowOptions)
				end
			
				const subbedOptionName = properties.Name:gsub(' ', '')
			
				for i, v in Components.Options do
					Toggle[`Create{i}`] = function(_, properties)
						properties.Parent = MenuOptions.Children
						properties.LayoutOrder = table.len(Toggle.Options)
						properties.Module = Toggle
						const subbedComponentName = properties.Name:gsub(' ', '')
						local Component = v(properties)
						local tbl = if i == 'Keybind' then MenuOptions.Keybinds else if i == 'Button' then MenuOptions.Buttons else MenuOptions.Options
						tbl[`{subbedOptionName}_{subbedComponentName}`] = Component
			
						return Component
					end
				end
			
				Menu.Options[subbedOptionName] = Toggle
			
				return Toggle
			end
			
			for i, v in Components.Options do
				Menu[`Create{i}`] = function(_, properties)
					properties.Parent = children
					properties.LayoutOrder = table.len(Menu.Options) + table.len(Menu.Keybinds)
					properties.Module = Menu
					return v(properties)
				end
			end
			
			Menu.Object = topbar
			Menu.Children = children
			
			TidalWave.Menus[subbedName] = Menu
			
			return Menu
		end,
		TextGUI = function(properties)
			local function createRGBTable(enabled)
				return {
					Enabled = enabled or false,
					Saturation = 1,
					Value = 1,
				}
			end
			
			local textGUI = {
				Sorting = 'Biggest',
				Alignment = 'Right',
				Text = `<font color = 'rgb(255, 215, 0)'>Tidal</font> <font color = 'rgb(20, 135, 255)'>Wave</font> v{TidalWave.Version}`,
				TextColor = Color3.fromRGB(30, 150, 255),
				OutlineOffset = 1,
				Scale = 1,
				Spacing = 0,
				CornerRadius = 4,
				Font = getFont('Medium'),
				Padding = {
					Left = 4,
					Right = 8,
				},
				Animation = {
					Enabled = true,
				},
				Bar = {
					Enabled = true,
					Thickness = 4,
					Color = Color3.fromRGB(0, 200, 255),
				},
				Background = {
					Enabled = true,
					Transparency = 0.5,
					Color = Color3.Black,
				},
				Watermark = {
					Enabled = true,
					TextShadow = true,
					Color = getColor('Text/Primary'),
					Font = getFont('Bold'),
				},
				Image = {
					Enabled = false,
					Image = '',
					Width = 200,
					Height = 50,
					Order = 2,
					Rect = {
						Enabled = false,
						Offset = Vector2.zero,
						Size = Vector2.new(200, 50),
					},
				},
				RGB = {
					Enabled = false,
					Gradient = false,
					Text = createRGBTable(true),
					Background = createRGBTable(),
					Bar = createRGBTable(true),
					Watermark = createRGBTable(),
					Image = createRGBTable(),
					RefreshRate = 60,
					Speed = 1,
					Spread = 1,
					Direction = 'Down',
				},
			}
			
			type moduleEntry = {
				Frame: Frame,
				TextShadow: TextLabel,
				TextLabel: TextLabel,
				Bar: Frame,
				BarCorner: UICorner,
				BarGradient: UIGradient,
				Corner: UICorner,
				Gradient: UIGradient,
				Padding: UIPadding,
				Name: string,
				ExtraText: (string | (() -> string))?,
			}
			
			type horizontalTween = {
				Tween: Tween,
				Closing: boolean,
			}
			
			local modules = {} :: {moduleEntry}
			local modulesDictionary = {} :: {[string]: moduleEntry}
			
			local tweens = {
				horizontal = {} :: {[Frame]: horizontalTween},
				vertical = {} :: {[Frame]: Tween},
			}
			local tweenInfo = TweenInfo.new(0.4, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out)
			
			local function isRGBActive(name: string): boolean
				local rgb = textGUI.RGB
				return rgb.Enabled and rgb[name].Enabled
			end
			
			local function getFullText(module: moduleEntry): (string, string?)
				local name = module.Name
				local extraText = module.ExtraText
				if typeof(extraText) == 'function' then
					extraText = extraText()
				end
			
				if not extraText or extraText == '' then
					return name, nil
				end
			
				local color = getColor('Text/Secondary')
				return `{name} {extraText}`, `{name} <font color = '#{color:ToHex()}'>{extraText}</font>`
			end
			
			local sortingMethods = {
				['a-z'] = function(a, b)
					return a < b
				end,
				['z-a'] = function(a, b)
					return a > b
				end,
			}
			sortingMethods.Smallest = sortingMethods['a-z']
			sortingMethods.Biggest = sortingMethods['z-a']
			
			local function sort()
				local sorting = textGUI.Sorting
				local compare = sortingMethods[sorting] or sortingMethods.Biggest
				local isAlphabetical = sorting == 'a-z' or sorting == 'z-a'
				local textSize = 16 * textGUI.Scale
				local font = textGUI.Font
			
				local keys = {}
				for _, module in modules do
					local text = getFullText(module)
					keys[module] = {
						Text = text:lower(),
						Width = if isAlphabetical then 0 else getTextBounds(text, textSize, font).X,
					}
				end
			
				table.sort(modules, function(a, b)
					local keyA, keyB = keys[a], keys[b]
					if isAlphabetical then
						return compare(keyA.Text, keyB.Text)
					end
					if keyA.Width == keyB.Width then
						return keyA.Text < keyB.Text
					end
					return compare(keyA.Width, keyB.Width)
				end)
			end
			
			local function getModuleWidth(text: string): number
				return getTextBounds(text, 16 * textGUI.Scale, textGUI.Font).X + textGUI.Padding.Right + textGUI.Padding.Left
			end
			
			local function getWidthFromModuleEntry(module: moduleEntry): number
				return module.Frame.Size.X.Offset
			end
			
			local function getModuleWidthAt(index: number): number
				local module = modules[index]
				return module and getWidthFromModuleEntry(module) or 0
			end
			
			local function getClampedRadius(diff: number): number
				return math.min(math.abs(diff), textGUI.CornerRadius)
			end
			
			local function getInnerSide(): string
				return textGUI.Alignment == 'Right' and 'Left' or 'Right'
			end
			
			
			local topbar = Instance.new('Frame')
			
			local function updateTopbarWidth()
				local bounds = getTextBounds(removeTags(textGUI.Text), 24 * textGUI.Scale, textGUI.Watermark.Font)
				local width = bounds.X
				for _, module in modules do
					width = math.max(width, getWidthFromModuleEntry(module))
				end
			
				topbar.Size = UDim2.fromOffset(width + 10, bounds.Y)
			end
			
			topbar.Name = 'TextGUI'
			topbar.AnchorPoint = Vector2.xAxis
			topbar.Position = UDim2.new(1, -7, 0, 7)
			topbar.BackgroundTransparency = 1
			topbar.Active = false
			topbar.Visible = false
			topbar.Parent = HudFolder
			
			textGUI.Object = topbar
			
			local layout = Instance.new('UIListLayout')
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = topbar
			
			local watermarkShadow = Instance.new('TextLabel')
			watermarkShadow.Name = 'Watermark'
			watermarkShadow.Size = UDim2.fromScale(1, 1)
			watermarkShadow.BackgroundTransparency = 1
			watermarkShadow.Text = removeTags(textGUI.Text)
			watermarkShadow.TextColor3 = getColor('Text/Shadow')
			watermarkShadow.TextSize = 24 * textGUI.Scale
			watermarkShadow.FontFace = textGUI.Watermark.Font
			watermarkShadow.RichText = not textGUI.Watermark.TextShadow
			watermarkShadow.TextXAlignment = Enum.TextXAlignment[textGUI.Alignment]
			watermarkShadow.LayoutOrder = 1
			watermarkShadow.Visible = textGUI.Watermark.Enabled
			watermarkShadow.Parent = topbar
			
			local watermarkShadowPadding = Instance.new('UIPadding')
			watermarkShadowPadding.PaddingRight = UDim.new(0, 5)
			watermarkShadowPadding.Parent = watermarkShadow
			
			local watermark = Instance.fromExisting(watermarkShadow)
			watermark.RichText = true
			watermark.TextColor3 = textGUI.Watermark.Color
			watermark.Size = UDim2.fromScale(1, 1)
			watermark.Text = textGUI.Text
			watermark.Position = UDim2.fromOffset(-textGUI.OutlineOffset, -textGUI.OutlineOffset)
			watermark.Visible = textGUI.Watermark.TextShadow
			watermark.Parent = watermarkShadow
			
			local watermarkGradient = Instance.new('UIGradient')
			watermarkGradient.Rotation = 90
			watermarkGradient.Enabled = false
			watermarkGradient.Parent = watermark
			
			local image = Instance.new('ImageLabel')
			image.Size = UDim2.fromOffset(textGUI.Image.Width, textGUI.Image.Height)
			image.BackgroundTransparency = 1
			image.Image = textGUI.Image.Image
			image.Visible = textGUI.Image.Enabled
			image.LayoutOrder = textGUI.Image.Order
			image.Parent = topbar
			
			local imageGradient = Instance.new('UIGradient')
			imageGradient.Rotation = 90
			imageGradient.Enabled = false
			imageGradient.Parent = image
			
			local children = Instance.new('Frame')
			children.Name = 'Children'
			children.Size = UDim2.new(4, 0, 0, 0)
			children.Position = UDim2.fromOffset(0, 32)
			children.AutomaticSize = Enum.AutomaticSize.Y
			children.BackgroundTransparency = 1
			children.ClipsDescendants = true
			children.Active = false
			children.LayoutOrder = 3
			children.Parent = topbar
			
			updateTopbarWidth()
			local function getWatermarkText(): string
				return isRGBActive('Watermark') and removeTags(textGUI.Text) or textGUI.Text
			end
			
			local function applyModuleRGB(module: moduleEntry)
				local useGradient = textGUI.RGB.Gradient
				local backgroundActive = isRGBActive('Background')
				local barActive = isRGBActive('Bar')
			
				module.Gradient.Enabled = backgroundActive and useGradient
				module.TextShadow.BackgroundColor3 = backgroundActive and useGradient and Color3.White or textGUI.Background.Color
				module.BarGradient.Enabled = barActive and useGradient
				module.Bar.BackgroundColor3 = barActive and useGradient and Color3.White or textGUI.Bar.Color
			
				if not isRGBActive('Text') then
					module.TextLabel.TextColor3 = textGUI.TextColor
				end
			end
			
			local function applyWatermarkRGB()
				local useGradient = isRGBActive('Watermark') and textGUI.RGB.Gradient
			
				watermark.Text = getWatermarkText()
				watermarkGradient.Enabled = useGradient
				watermark.TextColor3 = useGradient and Color3.White or textGUI.Watermark.Color
			end
			
			local function applyImageRGB()
				local active = isRGBActive('Image')
				local useGradient = textGUI.RGB.Gradient
			
				imageGradient.Enabled = active and useGradient
				if not active or useGradient then
					image.ImageColor3 = Color3.White
				end
			end
			
			local function applyRGBState()
				for _, module in modules do
					applyModuleRGB(module)
				end
				applyWatermarkRGB()
				applyImageRGB()
			end
			
			local function updateCorners()
				local length = #modules
				if length == 0 then return end
			
				local sorting = textGUI.Sorting
				local alignment = textGUI.Alignment
				local isAlphabetical = sorting == 'a-z' or sorting == 'z-a'
				local innerSide = getInnerSide()
				local regularVertical = sorting == 'Biggest' and 'Bottom' or 'Top'
			
				for index, module in modules do
					local moduleWidth = getWidthFromModuleEntry(module)
					local sizeDiff = moduleWidth - getModuleWidthAt(index + 1)
					local cornerRadius = UDim.new(0, getClampedRadius(sizeDiff))
			
					local corner = module.Corner
					local barCorner = module.BarCorner
			
					corner.CornerRadius = UDim.zero
					barCorner.CornerRadius = UDim.zero
			
					if isAlphabetical then
						corner[`Bottom{innerSide}Radius`] = sizeDiff > 0 and cornerRadius or UDim.zero
			
						if index ~= 1 then
							local sizeDiffFromLast = getModuleWidthAt(index - 1) - moduleWidth
							corner[`Top{innerSide}Radius`] = sizeDiffFromLast > 0 and UDim.new(0, getClampedRadius(sizeDiffFromLast)) or UDim.zero
						end
					else
						corner[`{regularVertical}{innerSide}Radius`] = cornerRadius
					end
			
					if index == 1 then
						corner.TopLeftRadius = cornerRadius
						corner.TopRightRadius = cornerRadius
						barCorner[`Top{alignment}Radius`] = cornerRadius
					end
					if index == length then
						corner.BottomRightRadius = cornerRadius
						barCorner[`Bottom{alignment}Radius`] = cornerRadius
					end
				end
			end
			
			local function setPadding(padding: UIPadding)
				local amount = UDim.new(0, textGUI.Padding.Right)
				local isRight = textGUI.Alignment == 'Right'
			
				padding.PaddingLeft = isRight and UDim.zero or amount
				padding.PaddingRight = isRight and amount or UDim.zero
			end
			
			local function updateModuleSizes()
				local height = 20 * textGUI.Scale
				local textSize = 16 * textGUI.Scale
				local barSize = UDim2.fromOffset(textGUI.Bar.Thickness, height)
			
				for _, module in modules do
					module.Frame.Size = UDim2.fromOffset(getModuleWidth(getFullText(module)), height)
					module.Bar.Size = barSize
					module.TextShadow.TextSize = textSize
					module.TextLabel.TextSize = textSize
				end
			end
			
			local function cancelVerticalTween(frame: Frame)
				local tween = tweens.vertical[frame]
				if tween then
					tween:Cancel()
					tweens.vertical[frame] = nil
				end
			end
			
			local function updateModuleVerticalPositions(skipAnimation: boolean?)
				local height = 20 * textGUI.Scale
				local animate = textGUI.Animation.Enabled and not skipAnimation
			
				for index, module in modules do
					local frame = module.Frame
					local goal = UDim2.new(frame.Position.X, UDim.new(0, (height + textGUI.Spacing) * (index - 1)))
			
					cancelVerticalTween(frame)
			
					if not animate then
						frame.Position = goal
					elseif frame.Position ~= goal then
						local tween = TweenService:Create(frame, tweenInfo, {Position = goal})
						tweens.vertical[frame] = tween
			
						tween.Completed:Once(function(state)
							if state == Enum.PlaybackState.Completed then
								tweens.vertical[frame] = nil
							end
						end)
			
						tween:Play()
					end
				end
			end
			
			local function refreshLayout(skipAnimation: boolean?)
				sort()
				updateModuleVerticalPositions(skipAnimation)
				updateCorners()
			end
			
			local function updateExtraText(module: moduleEntry)
				local fullText, richText = getFullText(module)
			
				module.Frame.Size = UDim2.fromOffset(getModuleWidth(fullText), 20 * textGUI.Scale)
				module.TextShadow.Text = fullText
				module.TextLabel.Text = richText or fullText
			end
			
			local function getOpenAnchor(): Vector2
				return textGUI.Alignment == 'Right' and Vector2.xAxis or Vector2.zero
			end
			
			local function getClosedAnchor(): Vector2
				return textGUI.Alignment == 'Right' and Vector2.zero or Vector2.xAxis
			end
			
			local function cancelHorizontalTween(frame: Frame)
				local entry = tweens.horizontal[frame]
				if entry then
					entry.Tween:Cancel()
					tweens.horizontal[frame] = nil
				end
			end
			
			local function playAnchorTween(frame: Frame, anchor: Vector2, closing: boolean, onCompleted: (() -> ())?)
				local tween = TweenService:Create(frame, tweenInfo, {AnchorPoint = anchor})
				tweens.horizontal[frame] = {Tween = tween, Closing = closing}
			
				tween.Completed:Once(function(state)
					if state ~= Enum.PlaybackState.Completed then return end
			
					tweens.horizontal[frame] = nil
					if onCompleted then
						onCompleted()
					end
				end)
			
				tween:Play()
			end
			
			local function animateModuleIn(frame: Frame)
				cancelHorizontalTween(frame)
			
				if textGUI.Animation.Enabled then
					playAnchorTween(frame, getOpenAnchor(), false)
				else
					frame.AnchorPoint = getOpenAnchor()
				end
			end
			
			local function cancelModuleRemoval(moduleName: string, extraText)
				local module = modulesDictionary[moduleName]
				local horizontal = module and tweens.horizontal[module.Frame]
				if not horizontal or not horizontal.Closing then return end
			
				module.ExtraText = extraText
				table.insert(modules, module)
			
				updateExtraText(module)
				animateModuleIn(module.Frame)
				refreshLayout()
			end
			
			function textGUI:AddModule(moduleName: string, extraText)
				if modulesDictionary[moduleName] then
					cancelModuleRemoval(moduleName, extraText)
					return
				end
			
				local frame = Instance.new('Frame')
				local textShadow = Instance.new('TextLabel')
				local corner = Instance.new('UICorner')
				local gradient = Instance.new('UIGradient')
				local textLabel = Instance.new('TextLabel')
				local bar = Instance.new('Frame')
				local barCorner = Instance.new('UICorner')
				local barGradient = Instance.new('UIGradient')
				local padding = Instance.new('UIPadding')
			
				local entry: moduleEntry = {
					Frame = frame,
					TextShadow = textShadow,
					TextLabel = textLabel,
					Bar = bar,
					BarCorner = barCorner,
					BarGradient = barGradient,
					Corner = corner,
					Gradient = gradient,
					Padding = padding,
					Name = moduleName,
					ExtraText = extraText,
				}
			
				table.insert(modules, entry)
				modulesDictionary[moduleName] = entry
				sort()
			
				local index = table.find(modules, entry) :: number
				local text, richText = getFullText(entry)
				local height = 20 * self.Scale
				local textSize = 16 * self.Scale
				local isRight = self.Alignment == 'Right'
				local textAlignment = Enum.TextXAlignment[self.Alignment]
			
				frame.Name = moduleName
				frame.BackgroundTransparency = 1
				frame.Size = UDim2.fromOffset(getModuleWidth(text), height)
				frame.Position = UDim2.new(isRight and 1 or 0, 0, 0, (height + self.Spacing) * (index - 1))
				frame.AnchorPoint = self.Animation.Enabled and getClosedAnchor() or getOpenAnchor()
			
				textShadow.Name = 'TextShadow'
				textShadow.Size = UDim2.fromScale(1, 1)
				textShadow.BackgroundColor3 = self.Background.Color
				textShadow.BackgroundTransparency = self.Background.Enabled and self.Background.Transparency or 1
				textShadow.BorderSizePixel = 0
				textShadow.TextColor3 = getColor('Text/Shadow')
				textShadow.FontFace = self.Font
				textShadow.TextSize = textSize
				textShadow.Text = text
				textShadow.TextXAlignment = textAlignment
			
				setPadding(padding)
			
				corner.CornerRadius = UDim.zero
				gradient.Rotation = 90
			
				textLabel.Name = 'TextLabel'
				textLabel.Size = UDim2.fromScale(1, 1)
				textLabel.FontFace = self.Font
				textLabel.TextSize = textSize
				textLabel.TextXAlignment = textAlignment
				textLabel.TextColor3 = self.TextColor
				textLabel.Position = UDim2.fromOffset(-self.OutlineOffset, -self.OutlineOffset)
				textLabel.BackgroundTransparency = 1
				textLabel.Text = richText or text
				textLabel.RichText = true
			
				bar.Name = 'Bar'
				bar.BorderSizePixel = 0
				bar.BackgroundColor3 = self.Bar.Color
				bar.Size = UDim2.fromOffset(self.Bar.Thickness, height)
				bar.Position = UDim2.fromScale(isRight and 1 or 0, 0)
				bar.AnchorPoint = isRight and Vector2.xAxis or Vector2.zero
				bar.Visible = self.Bar.Enabled
			
				barCorner.CornerRadius = UDim.zero
				barGradient.Rotation = 90
			
				applyModuleRGB(entry)
			
				textShadow.Parent = frame
				padding.Parent = textShadow
				corner.Parent = textShadow
				gradient.Parent = textShadow
				textLabel.Parent = textShadow
				bar.Parent = frame
				barCorner.Parent = bar
				barGradient.Parent = bar
				frame.Parent = children
			
				animateModuleIn(frame)
				updateModuleVerticalPositions()
				updateCorners()
			end
			
			function textGUI:RemoveModule(moduleName: string)
				local module = modulesDictionary[moduleName]
				if not module then return end
			
				local frame = module.Frame
				local existing = tweens.horizontal[frame]
				if existing and existing.Closing then return end
			
				local index = table.find(modules, module)
				if index then
					table.remove(modules, index)
				end
			
				local function destroy()
					cancelVerticalTween(frame)
					frame:Destroy()
					modulesDictionary[moduleName] = nil
				end
			
				cancelHorizontalTween(frame)
			
				if self.Animation.Enabled then
					playAnchorTween(frame, getClosedAnchor(), true, destroy)
				else
					destroy()
				end
			
				updateModuleVerticalPositions()
				updateCorners()
			end
			
			function textGUI:UpdateExtraText(moduleName: string?)
				if moduleName then
					local module = modulesDictionary[moduleName]
					if module then
						updateExtraText(module)
					end
				else
					for _, module in modules do
						updateExtraText(module)
					end
				end
			
				refreshLayout()
			end
			
			function textGUI:SetWatermarkFont(font)
				self.Watermark.Font = font
				watermarkShadow.FontFace = font
				watermark.FontFace = font
			
				updateTopbarWidth()
			end
			
			function textGUI:SetFont(font)
				self.Font = font
			
				for _, module in modules do
					module.TextShadow.FontFace = font
					module.TextLabel.FontFace = font
				end
			
				updateModuleSizes()
				refreshLayout()
			end
			
			function textGUI:SetScale(scale)
				self.Scale = scale
			
				local watermarkTextSize = 24 * scale
				watermarkShadow.TextSize = watermarkTextSize
				watermark.TextSize = watermarkTextSize
			
				updateModuleSizes()
				updateTopbarWidth()
				refreshLayout(true)
			end
			
			function textGUI:SetSpacing(spacing)
				self.Spacing = spacing
				updateModuleVerticalPositions(true)
			end
			
			function textGUI:SetRightPadding(padding)
				self.Padding.Right = padding
			
				updateModuleSizes()
				for _, module in modules do
					setPadding(module.Padding)
				end
			end
			
			function textGUI:SetLeftPadding(padding)
				self.Padding.Left = padding
				updateModuleSizes()
			end
			
			function textGUI:SetCornerRadius(cornerRadius)
				self.CornerRadius = cornerRadius
				updateCorners()
			end
			
			function textGUI:SetOutlineOffset(offset)
				self.OutlineOffset = offset
			
				local position = UDim2.fromOffset(-offset, -offset)
				watermark.Position = position
				for _, module in modules do
					module.TextLabel.Position = position
				end
			end
			
			function textGUI:SetSortingMethod(method)
				self.Sorting = method
				refreshLayout(true)
			end
			
			function textGUI:SetAlignment(alignment)
				self.Alignment = alignment
			
				local isRight = alignment == 'Right'
				local textAlignment = Enum.TextXAlignment[alignment]
				local height = 20 * self.Scale
				local openAnchor = getOpenAnchor()
				local edge = isRight and 1 or 0
			
				watermarkShadow.TextXAlignment = textAlignment
				watermark.TextXAlignment = textAlignment
				watermarkShadowPadding.PaddingLeft = isRight and UDim.zero or UDim.new(0, 5)
				watermarkShadowPadding.PaddingRight = isRight and UDim.new(0, 5) or UDim.zero
			
				for index, module in modules do
					cancelHorizontalTween(module.Frame)
					cancelVerticalTween(module.Frame)
			
					module.Frame.Position = UDim2.new(edge, 0, 0, (height + self.Spacing) * (index - 1))
					module.Frame.AnchorPoint = openAnchor
					module.Bar.Position = UDim2.fromScale(edge, 0)
					module.Bar.AnchorPoint = openAnchor
					module.TextShadow.TextXAlignment = textAlignment
					module.TextLabel.TextXAlignment = textAlignment
			
					setPadding(module.Padding)
				end
			
				updateCorners()
			end
			
			function textGUI:SetAnimationEnabled(enabled)
				self.Animation.Enabled = enabled
			end
			
			function textGUI:SetAnimationDuration(duration)
				tweenInfo = TweenInfo.new(duration, tweenInfo.EasingStyle, tweenInfo.EasingDirection)
			end
			
			function textGUI:SetWatermarkEnabled(enabled)
				self.Watermark.Enabled = enabled
				watermarkShadow.Visible = enabled
			end
			
			function textGUI:SetWatermarkText(text)
				self.Text = text
			
				watermarkShadow.Text = self.Watermark.TextShadow and removeTags(text) or text
				watermark.Text = getWatermarkText()
			
				updateTopbarWidth()
			end
			
			function textGUI:SetWatermarkTextShadowEnabled(enabled)
				self.Watermark.TextShadow = enabled
			
				watermark.Visible = enabled
				watermarkShadow.RichText = not enabled
				watermarkShadow.Text = enabled and removeTags(self.Text) or self.Text
				watermarkShadow.TextColor3 = enabled and getColor('Text/Shadow') or self.Watermark.Color
			end
			
			function textGUI:SetWatermarkTextColor(color)
				self.Watermark.Color = color
			
				if not self.Watermark.TextShadow then
					watermarkShadow.TextColor3 = color
				end
				if isRGBActive('Watermark') then return end
			
				watermark.TextColor3 = color
			end
			
			function textGUI:SetImageEnabled(enabled)
				self.Image.Enabled = enabled
				image.Visible = enabled
			end
			
			function textGUI:SetImage(asset)
				self.Image.Image = asset
				image.Image = asset
			end
			
			function textGUI:SetImageWidth(width)
				self.Image.Width = width
				image.Size = UDim2.fromOffset(width, self.Image.Height)
			end
			
			function textGUI:SetImageHeight(height)
				self.Image.Height = height
				image.Size = UDim2.fromOffset(self.Image.Width, height)
			end
			
			function textGUI:SetImageOrder(order)
				self.Image.Order = order
				image.LayoutOrder = order
			end
			
			function textGUI:SetImageAlignment(alignment)
				layout.HorizontalAlignment = Enum.HorizontalAlignment[alignment]
			end
			
			function textGUI:SetLayoutPadding(padding)
				layout.Padding = UDim.new(0, padding)
			end
			
			local function applyImageRect()
				local rect = textGUI.Image.Rect
			
				image.ImageRectOffset = rect.Enabled and rect.Offset or Vector2.zero
				image.ImageRectSize = rect.Enabled and rect.Size or Vector2.zero
			end
			
			function textGUI:SetImageRectEnabled(enabled)
				self.Image.Rect.Enabled = enabled
				applyImageRect()
			end
			
			function textGUI:SetImageRectOffsetX(x)
				self.Image.Rect.Offset = Vector2.new(x, self.Image.Rect.Offset.Y)
				applyImageRect()
			end
			
			function textGUI:SetImageRectOffsetY(y)
				self.Image.Rect.Offset = Vector2.new(self.Image.Rect.Offset.X, y)
				applyImageRect()
			end
			
			function textGUI:SetImageRectSizeX(x)
				self.Image.Rect.Size = Vector2.new(x, self.Image.Rect.Size.Y)
				applyImageRect()
			end
			
			function textGUI:SetImageRectSizeY(y)
				self.Image.Rect.Size = Vector2.new(self.Image.Rect.Size.X, y)
				applyImageRect()
			end
			
			function textGUI:SetBackgroundEnabled(enabled)
				self.Background.Enabled = enabled
			
				local transparency = enabled and self.Background.Transparency or 1
				for _, module in modules do
					module.TextShadow.BackgroundTransparency = transparency
				end
			end
			
			function textGUI:SetBackgroundTransparency(transparency)
				self.Background.Transparency = transparency
				if not self.Background.Enabled then return end
			
				for _, module in modules do
					module.TextShadow.BackgroundTransparency = transparency
				end
			end
			
			function textGUI:SetBackgroundColor(color)
				self.Background.Color = color
				if isRGBActive('Background') then return end
			
				for _, module in modules do
					module.TextShadow.BackgroundColor3 = color
				end
			end
			
			function textGUI:SetBarEnabled(enabled)
				self.Bar.Enabled = enabled
			
				for _, module in modules do
					module.Bar.Visible = enabled
				end
			end
			
			function textGUI:SetBarThickness(thickness)
				self.Bar.Thickness = thickness
				updateModuleSizes()
			end
			
			function textGUI:SetBarColor(color)
				self.Bar.Color = color
				if isRGBActive('Bar') then return end
			
				for _, module in modules do
					module.Bar.BackgroundColor3 = color
				end
			end
			
			function textGUI:SetTextColor(color)
				self.TextColor = color
				if isRGBActive('Text') then return end
			
				for _, module in modules do
					module.TextLabel.TextColor3 = color
				end
			end
			
			local function getRGBHue(index: number, length: number, spread: number, now: number, isDown: boolean): number
				local alpha = (index / length) / spread
				return (now - (isDown and alpha or -alpha)) % 1
			end
			
			local function rgbSequence(color: Color3, nextColor: Color3): ColorSequence
				return ColorSequence.new({
					ColorSequenceKeypoint.new(0, color),
					ColorSequenceKeypoint.new(1, nextColor),
				})
			end
			
			local function paint(settings, hue: number, nextHue: number, gradient: UIGradient, target: Instance, property: string)
				local saturation, value = settings.Saturation, settings.Value
				local color = Color3.fromHSV(hue, saturation, value)
			
				if textGUI.RGB.Gradient then
					gradient.Color = rgbSequence(color, Color3.fromHSV(nextHue, saturation, value))
				else
					target[property] = color
				end
			end
			
			local function colorModule(module: moduleEntry, index: number, length: number, spread: number, now: number, isDown: boolean)
				local rgb = textGUI.RGB
				local hue = getRGBHue(index, length, spread, now, isDown)
				local nextHue = getRGBHue(index + 1, length, spread, now, isDown)
			
				if rgb.Text.Enabled then
					module.TextLabel.TextColor3 = Color3.fromHSV(hue, rgb.Text.Saturation, rgb.Text.Value)
				end
				if rgb.Background.Enabled then
					paint(rgb.Background, hue, nextHue, module.Gradient, module.TextShadow, 'BackgroundColor3')
				end
				if rgb.Bar.Enabled then
					paint(rgb.Bar, hue, nextHue, module.BarGradient, module.Bar, 'BackgroundColor3')
				end
			end
			
			local function rgbLoop()
				while textGUI.RGB.Enabled do
					local rgb = textGUI.RGB
					local paintWatermark = rgb.Watermark.Enabled
					local paintImage = rgb.Image.Enabled
					local length = #modules + (paintWatermark and 1 or 0) + (paintImage and 1 or 0)
			
					if length > 0 then
						local now = (os.clock() * (rgb.Speed / 5)) % 1
						local spread = math.max(rgb.Spread, 0.01) * 5
						local isDown = rgb.Direction == 'Down'
						local offset = 0
			
						if paintWatermark then
							offset += 1
							local hue = getRGBHue(offset, length, spread, now, isDown)
							local nextHue = getRGBHue(offset + 1, length, spread, now, isDown)
							paint(rgb.Watermark, hue, nextHue, watermarkGradient, watermark, 'TextColor3')
						end
			
						if paintImage then
							offset += 1
							local hue = getRGBHue(offset, length, spread, now, isDown)
							local nextHue = getRGBHue(offset + 1, length, spread, now, isDown)
							paint(rgb.Image, hue, nextHue, imageGradient, image, 'ImageColor3')
						end
			
						for index, module in modules do
							colorModule(module, index + offset, length, spread, now, isDown)
						end
					end
			
					task.wait(1 / math.max(rgb.RefreshRate, 1))
				end
			end
			
			local function stopRGBThread()
				local thread = textGUI.RGB.Thread
				if thread then
					pcall(task.cancel, thread)
					textGUI.RGB.Thread = nil
				end
			end
			
			function textGUI:SetRGBEnabled(enabled)
				self.RGB.Enabled = enabled
				stopRGBThread()
				applyRGBState()
			
				if enabled then
					self.RGB.Thread = task.spawn(rgbLoop)
				end
			end
			
			function textGUI:SetRGBGradientEnabled(enabled)
				self.RGB.Gradient = enabled
				applyRGBState()
			end
			
			function textGUI:SetRGBSpeed(speed)
				self.RGB.Speed = speed
			end
			
			function textGUI:SetRGBSpread(spread)
				self.RGB.Spread = spread
			end
			
			function textGUI:SetRGBDirection(direction)
				self.RGB.Direction = direction
			end
			
			function textGUI:SetRGBRefreshRate(rate)
				self.RGB.RefreshRate = rate
			end
			
			for _, name in {'Text', 'Background', 'Bar', 'Watermark', 'Image'} do
				textGUI[`SetRGB{name}Enabled`] = function(self, enabled)
					self.RGB[name].Enabled = enabled
					applyRGBState()
				end
			
				textGUI[`SetRGB{name}Saturation`] = function(self, saturation)
					self.RGB[name].Saturation = saturation
				end
			
				textGUI[`SetRGB{name}Value`] = function(self, value)
					self.RGB[name].Value = value
				end
			end
			
			TidalWave:Clean(stopRGBThread)
			
			return textGUI
		end,
	},
	Options = {
		AssetTextBox = function(properties)
			local TextBox
			
			local fn = properties.Function
			local name = properties.Name
			local subbedName = name:gsub(' ', '')
			local currentText = properties.Default or ''
			
			properties.Function = function(newText, isFromLoad)
				local asset, result = getAssetFromText(newText)
			
				TextBox.Value = asset or properties.Default or ''
				currentText = newText
				
				if asset then
					if fn then
						fn(asset)
					end
				elseif result and not isFromLoad then
					Notify({
						Text = result,
						Duration = 10,
						Type = 'Error'
					})
				end
			
				if properties.Restart then
					properties.Module:Restart()
				end
			end
			
			TextBox = Components.Options.TextBox(properties)
			
			function TextBox:Save(data)
				data[subbedName] = {
					Value = currentText
				}
			end
			
			return TextBox
		end,
		Button = function(properties)
			local Button = {
				Visible = if properties.Visible ~= nil then properties.Visible else true
			}
			
			const name = properties.Name
			const subbedName = name:gsub(' ', '')
			
			local ButtonObject = Instance.new('TextButton')
			ButtonObject.Name = `{properties.Module.Name}_{name}_Button`
			ButtonObject.BackgroundColor3 = getColor('Background/Button')
			ButtonObject.Size = UDim2.new(1, -100, 0, 40)
			ButtonObject.LayoutOrder = properties.LayoutOrder
			ButtonObject.TextXAlignment = Enum.TextXAlignment.Left
			ButtonObject.TextSize = 24
			ButtonObject.FontFace = getFont('Regular')
			ButtonObject.Text = name
			ButtonObject.AutoButtonColor = false
			ButtonObject.TextColor3 = getColor('Text/Primary')
			ButtonObject.Parent = properties.Parent
			addCorner(ButtonObject, UDim.new(0, 7))
			addTooltip(ButtonObject, properties.Tooltip or properties.Info)
			AddHighlight(ButtonObject)
			listenColor(ButtonObject, {'Background/Button', 'Text/Primary'})
			listenFont(ButtonObject, 'Regular')
			
			local Padding = Instance.new('UIPadding')
			Padding.PaddingLeft = UDim.new(0, 5)
			Padding.Parent = ButtonObject
			
			if properties.Function then
				ButtonObject.MouseButton1Click:Connect(properties.Function)
				Button.Toggle = properties.Function
			else
				Button.Toggle = function() end
			end
			
			Button.Object = ButtonObject
			properties.Module.Buttons[subbedName] = Button
			
			return Button
		end,
		ColorPicker = function(properties)
			local DefaultColor = properties.Default or properties.Color or Color3.White
			local DefaultHue, DefaultSaturation, DefaultValue = DefaultColor:ToHSV()
			local DefaultR = math.round(DefaultColor.R * 255)
			local DefaultG = math.round(DefaultColor.G * 255)
			local DefaultB = math.round(DefaultColor.B * 255)
			
			local UseTransparency = properties.UseTransparency or false
			local DefaultTransparency = properties.Transparency or properties.DefaultTransparency or 0
			local DefaultRainbow = if properties.Rainbow ~= nil then properties.Rainbow else false
			
			local ColorPicker = {
				Color = DefaultColor,
				R = DefaultR,
				G = DefaultG,
				B = DefaultB,
				Transparency = DefaultTransparency,
				UseTransparency = UseTransparency,
				Rainbow = DefaultRainbow,
				Visible = if properties.Visible ~= nil then properties.Visible else true
			}
			
			local Hue, Sat, Val = DefaultHue, DefaultSaturation, DefaultValue
			local HoldHSV = false
			
			local name = properties.Name
			local subbedName = name:gsub(' ', '')
			
			local InitialTextBounds = getTextBounds(name, 24)
			
			local Frame = Instance.new('Frame')
			Frame.Name = `{properties.Module.Name}_{subbedName}_ColorPicker`
			Frame.BackgroundTransparency = 1
			Frame.Size = UDim2.new(1, -100, 0, 40)
			Frame.LayoutOrder = properties.LayoutOrder
			Frame.Parent = properties.Parent
			
			local Background = Instance.new('Frame')
			Background.Name = 'Background'
			Background.BackgroundColor3 = getColor('Background/Button')
			Background.BorderSizePixel = 0
			Background.Size = UDim2.new(1, -45, 1, 0)
			Background.Parent = Frame
			addCorner(Background, UDim.new(0, 7))
			listenColor(Background, {'Background/Button'})
			
			local NameLabel = Instance.new('TextLabel')
			NameLabel.Position = UDim2.fromOffset(5, 0)
			NameLabel.Size = UDim2.fromOffset(InitialTextBounds.X + 5, 40)
			NameLabel.BackgroundTransparency = 1
			NameLabel.FontFace = getFont('Regular')
			NameLabel.TextSize = 24
			NameLabel.TextColor3 = getColor('Text/Primary')
			NameLabel.Text = name
			NameLabel.TextXAlignment = Enum.TextXAlignment.Left
			NameLabel.Parent = Background
			listenColor(NameLabel, {'Text/Primary'})
			listenFont(NameLabel, 'Regular')
			
			local RGBFrame = Instance.new('Frame')
			RGBFrame.Name = 'RGBFrame'
			RGBFrame.BackgroundColor3 = getColor('Background/Secondary')
			RGBFrame.BorderSizePixel = 0
			RGBFrame.Position = UDim2.fromOffset(InitialTextBounds.X + 10, 4)
			RGBFrame.Size = UDim2.fromOffset(200, 32)
			RGBFrame.Parent = Background
			addCorner(RGBFrame, UDim.new(0, 7))
			listenColor(RGBFrame, {'Background/Secondary'})
			
			local RGBInput = Instance.new('TextBox')
			RGBInput.Name = 'RGBInput'
			RGBInput.BackgroundTransparency = 1
			RGBInput.Position = UDim2.fromOffset(4, 0)
			RGBInput.Size = UDim2.fromOffset(130, 32)
			RGBInput.FontFace = getFont('Regular')
			RGBInput.TextColor3 = getColor('Text/Primary')
			RGBInput.TextSize = 24
			RGBInput.PlaceholderColor3 = getColor('Text/Placeholder')
			RGBInput.PlaceholderText = '[R, G, B]'
			RGBInput.Text = `{ColorPicker.R}, {ColorPicker.G}, {ColorPicker.B}`
			RGBInput.ClearTextOnFocus = false
			RGBInput.ClipsDescendants = true
			RGBInput.Parent = RGBFrame
			listenColor(RGBInput, {'Text/Primary', 'Text/Placeholder'})
			listenFont(RGBInput, 'Regular')
			
			local ColorDisplay = Instance.new('ImageButton')
			ColorDisplay.Name = 'ColorDisplay'
			ColorDisplay.BackgroundColor3 = DefaultColor
			ColorDisplay.BorderSizePixel = 0
			ColorDisplay.Position = UDim2.fromOffset(136, 4)
			ColorDisplay.Size = UDim2.fromOffset(24, 24)
			ColorDisplay.ImageTransparency = 1
			ColorDisplay.AutoButtonColor = false
			ColorDisplay.Parent = RGBFrame
			addCorner(ColorDisplay, UDim.new(0, 7))
			
			local OpenMenuButton = Instance.new('ImageButton')
			OpenMenuButton.Name = 'OpenMenuButton'
			OpenMenuButton.BackgroundTransparency = 1
			OpenMenuButton.Position = UDim2.fromOffset(168, 4)
			OpenMenuButton.Size = UDim2.fromOffset(24, 24)
			OpenMenuButton.AutoButtonColor = false
			setIcon(OpenMenuButton, 'pencil')
			OpenMenuButton.Parent = RGBFrame
			
			local PickerMenu = Instance.new('TextButton')
			PickerMenu.Name = `{subbedName}_ColorPicker_Menu`
			PickerMenu.Position = UDim2.new(0.5, -370 / 2, 0.5, 0)
			PickerMenu.Size = UDim2.fromOffset(370, 32)
			PickerMenu.BackgroundColor3 = getColor('Main/Accent')
			PickerMenu.Text = ''
			PickerMenu.AutoButtonColor = false
			PickerMenu.Visible = false
			PickerMenu.Parent = ColorPickerHolder
			listenColor(PickerMenu, {'Main/Accent'})
			
			local PickerMenuCorner = Instance.new('UICorner')
			PickerMenuCorner.CornerRadius = UDim.zero
			PickerMenuCorner.TopLeftRadius = UDim.new(0, 10)
			PickerMenuCorner.TopRightRadius = UDim.new(0, 10)
			PickerMenuCorner.Parent = PickerMenu
			
			local PickerMenuTitle = Instance.new('TextLabel')
			PickerMenuTitle.Name = 'Title'
			PickerMenuTitle.Size = UDim2.fromScale(1, 1)
			PickerMenuTitle.BackgroundTransparency = 1
			PickerMenuTitle.Text = `  {name}`
			PickerMenuTitle.TextSize = 28
			PickerMenuTitle.FontFace = getFont('Medium')
			PickerMenuTitle.TextColor3 = getColor('Text/Primary')
			PickerMenuTitle.Parent = PickerMenu
			listenColor(PickerMenuTitle, {'Text/Primary'})
			listenFont(PickerMenuTitle, 'Medium')
			
			local ColorPickerDropdown = Instance.new('Frame')
			ColorPickerDropdown.Name = 'Children'
			ColorPickerDropdown.Size = UDim2.fromScale(1, 0)
			ColorPickerDropdown.Position = UDim2.fromScale(0, 1)
			ColorPickerDropdown.BackgroundColor3 = getColor('Background/Primary')
			ColorPickerDropdown.BorderSizePixel = 0
			ColorPickerDropdown.Parent = PickerMenu
			listenColor(ColorPickerDropdown, {'Background/Primary'})
			
			local PickerBodyCorner = Instance.new('UICorner')
			PickerBodyCorner.CornerRadius = UDim.zero
			PickerBodyCorner.BottomLeftRadius = UDim.new(0, 10)
			PickerBodyCorner.BottomRightRadius = UDim.new(0, 10)
			PickerBodyCorner.Parent = ColorPickerDropdown
			
			local PickerClose = Instance.new('TextButton')
			PickerClose.Name = 'Close'
			PickerClose.Size = UDim2.fromOffset(32, 32)
			PickerClose.Position = UDim2.new(1, -32, 0, 0)
			PickerClose.BackgroundTransparency = 1
			PickerClose.Text = ''
			PickerClose.Parent = PickerMenu
			
			local PickerCloseImage = Instance.new('ImageLabel')
			PickerCloseImage.Name = 'Image'
			PickerCloseImage.Size = UDim2.fromOffset(28, 28)
			PickerCloseImage.Position = UDim2.fromOffset(2, 2)
			PickerCloseImage.BackgroundTransparency = 1
			setIcon(PickerCloseImage, 'x')
			PickerCloseImage.Parent = PickerClose
			listenColor(PickerCloseImage, {'Main/Icons'})
			
			local MenuColorDisplay = Instance.new('Frame')
			MenuColorDisplay.Name = 'MenuColorDisplay'
			MenuColorDisplay.BackgroundColor3 = DefaultColor
			MenuColorDisplay.BackgroundTransparency = ColorPicker.Transparency
			MenuColorDisplay.BorderSizePixel = 0
			MenuColorDisplay.Position = UDim2.fromOffset(10, 10)
			MenuColorDisplay.Size = UDim2.new(1, -20, 0, 30)
			MenuColorDisplay.ZIndex = 2
			MenuColorDisplay.Parent = ColorPickerDropdown
			
			local RainbowRow = Instance.new('Frame')
			RainbowRow.Name = 'RainbowToggle'
			RainbowRow.BackgroundTransparency = 1
			RainbowRow.Position = UDim2.fromOffset(10, 0)
			RainbowRow.Size = UDim2.new(1, -20, 0, 30)
			RainbowRow.ZIndex = 2
			RainbowRow.Parent = ColorPickerDropdown
			
			local RainbowLabel = Instance.new('TextLabel')
			RainbowLabel.Name = 'Label'
			RainbowLabel.BackgroundTransparency = 1
			RainbowLabel.Position = UDim2.fromOffset(5, 0)
			RainbowLabel.Size = UDim2.new(1, -60, 1, 0)
			RainbowLabel.FontFace = getFont('Regular')
			RainbowLabel.TextSize = 24
			RainbowLabel.TextColor3 = getColor('Text/Primary')
			RainbowLabel.Text = 'Rainbow'
			RainbowLabel.TextXAlignment = Enum.TextXAlignment.Left
			RainbowLabel.ZIndex = 2
			RainbowLabel.Parent = RainbowRow
			listenColor(RainbowLabel, {'Text/Primary'})
			listenFont(RainbowLabel, 'Regular')
			
			local RainbowSwitch = Instance.new('TextButton')
			RainbowSwitch.Name = 'Switch'
			RainbowSwitch.AnchorPoint = Vector2.new(1, 0.5)
			RainbowSwitch.Position = UDim2.new(1, -5, 0.5, 0)
			RainbowSwitch.Size = UDim2.fromOffset(44, 22)
			RainbowSwitch.BackgroundColor3 = getColor('Background/Button')
			RainbowSwitch.BorderSizePixel = 0
			RainbowSwitch.Text = ''
			RainbowSwitch.AutoButtonColor = false
			RainbowSwitch.ZIndex = 2
			RainbowSwitch.Parent = RainbowRow
			addCorner(RainbowSwitch, UDim.new(1, 0))
			
			local RainbowKnob = Instance.new('Frame')
			RainbowKnob.Name = 'Knob'
			RainbowKnob.AnchorPoint = Vector2.new(0, 0.5)
			RainbowKnob.Position = UDim2.new(0, 3, 0.5, 0)
			RainbowKnob.Size = UDim2.fromOffset(16, 16)
			RainbowKnob.BackgroundColor3 = getColor('Main/DisabledBar')
			RainbowKnob.BorderSizePixel = 0
			RainbowKnob.ZIndex = 2
			RainbowKnob.Parent = RainbowSwitch
			addCorner(RainbowKnob, UDim.new(1, 0))
			listenColor(RainbowKnob, {'Main/DisabledBar', 'Main/EnabledBar'}, function()
				RainbowKnob.BackgroundColor3 = ColorPicker.Rainbow and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
			end)
			
			RainbowSwitch.MouseButton1Click:Connect(function()
				ColorPicker:SetRainbow(not ColorPicker.Rainbow, true)
			end)
			
			local function OpenColorPickerMenu()
				if MenuOptions.Object.Visible then
					MenuOptions.Object.Visible = false
					ColorPickerHidMenuOptions = true
				else
					ColorPickerHidMenuOptions = false
					for i, v in TidalWave.Menus do
						if v.Object.Visible then
							v.Object.Visible = false
							PrevMenu = i
							break
						end
					end
				end
				CurrentColorPicker = PickerMenu
				PickerMenu.Visible = true
			end
			
			local function CloseColorPickerMenu()
				if ColorPickerHidMenuOptions then
					ColorPickerHidMenuOptions = false
					MenuOptions:Show()
				else
					for i, v in TidalWave.Menus do
						if i == PrevMenu then
							v:Show()
							break
						end
					end
				end
			
				CurrentColorPicker = nil
				PickerMenu.Visible = false
			end
			
			local ColorBackground = Instance.new('ImageButton')
			ColorBackground.Name = 'ColorBackground'
			ColorBackground.BackgroundTransparency = 1
			ColorBackground.Position = UDim2.fromOffset(10, 50)
			ColorBackground.Size = UDim2.fromOffset(300, 180)
			ColorBackground.ZIndex = 2
			ColorBackground.Image = 'rbxassetid://1072518406'
			ColorBackground.ClipsDescendants = true
			ColorBackground.Parent = ColorPickerDropdown
			
			local ColorBackgroundDragDetector = Instance.new('UIDragDetector')
			ColorBackgroundDragDetector.CursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			ColorBackgroundDragDetector.ActivatedCursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			ColorBackgroundDragDetector.DragStyle = Enum.UIDragDetectorDragStyle.Scriptable
			ColorBackgroundDragDetector.ResponseStyle = Enum.UIDragDetectorResponseStyle.Offset
			ColorBackgroundDragDetector.Parent = ColorBackground
			
			local Plus = Instance.new('Frame')
			Plus.Name = 'Plus'
			Plus.BackgroundTransparency = 1
			Plus.AnchorPoint = Vector2.new(0.5, 0.5)
			Plus.Size = UDim2.fromOffset(24, 24)
			Plus.ZIndex = 2
			Plus.Parent = ColorBackground
			
			local PlusHorizontal = Instance.new('Frame')
			PlusHorizontal.Name = 'Horizontal'
			PlusHorizontal.BackgroundColor3 = Color3.Black
			PlusHorizontal.BorderSizePixel = 0
			PlusHorizontal.Size = UDim2.fromOffset(24, 2)
			PlusHorizontal.Position = UDim2.fromOffset(0, 11)
			PlusHorizontal.ZIndex = 2
			PlusHorizontal.Parent = Plus
			
			local PlusVertical = Instance.fromExisting(PlusHorizontal)
			PlusVertical.Name = 'Vertical'
			PlusVertical.Size = UDim2.fromOffset(2, 24)
			PlusVertical.Position = UDim2.fromOffset(11, 0)
			PlusVertical.Parent = Plus
			
			local ColorStrip = Instance.new('ImageButton')
			ColorStrip.Name = 'ColorStrip'
			ColorStrip.BackgroundTransparency = 1
			ColorStrip.Position = UDim2.fromOffset(325, 50)
			ColorStrip.Size = UDim2.fromOffset(12, 180)
			ColorStrip.ZIndex = 2
			ColorStrip.Image = 'rbxassetid://1072518502'
			ColorStrip.Parent = ColorPickerDropdown
			
			local ColorStripDragDetector = Instance.new('UIDragDetector')
			ColorStripDragDetector.CursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			ColorStripDragDetector.ActivatedCursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			ColorStripDragDetector.DragStyle = Enum.UIDragDetectorDragStyle.Scriptable
			ColorStripDragDetector.DragAxis = Vector2.new(0, 1)
			ColorStripDragDetector.ResponseStyle = Enum.UIDragDetectorResponseStyle.Offset
			ColorStripDragDetector.Parent = ColorStrip
			
			local Arrow = Instance.new('ImageLabel')
			Arrow.Name = 'Arrow'
			Arrow.BackgroundTransparency = 1
			Arrow.Size = UDim2.fromOffset(24, 24)
			Arrow.Position = UDim2.fromScale(1, 0)
			Arrow.AnchorPoint = Vector2.new(0, 0.5)
			Arrow.ZIndex = 2
			setIcon(Arrow, 'chevron-left')
			Arrow.Parent = ColorStrip
			listenColor(Arrow, {'Main/Icons'})
			
			local Holder = Instance.new('Frame')
			Holder.Name = 'Holder'
			Holder.BackgroundTransparency = 1
			Holder.Size = UDim2.fromOffset(328, 160)
			Holder.Position = UDim2.fromOffset(10, 240)
			Holder.ZIndex = 2
			Holder.Parent = ColorPickerDropdown
			
			local Layout = Instance.new('UIListLayout')
			Layout.SortOrder = Enum.SortOrder.LayoutOrder
			Layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			Layout.VerticalAlignment = Enum.VerticalAlignment.Top
			Layout.Padding = UDim.new(0, 10)
			Layout.Parent = Holder
			
			local function FireCallback()
				if properties.Function then
					properties.Function(ColorPicker.Color, ColorPicker.Transparency)
				end
			end
			
			local function RefreshSwatch()
				RGBInput.Text = `{math.floor(ColorPicker.R)}, {math.floor(ColorPicker.G)}, {math.floor(ColorPicker.B)}`
				ColorStrip.ImageColor3 = Color3.fromHSV(Hue, Sat, 1)
				ColorDisplay.BackgroundColor3 = ColorPicker.Color
				ColorDisplay.BackgroundTransparency = ColorPicker.Transparency
				MenuColorDisplay.BackgroundColor3 = ColorPicker.Color
				MenuColorDisplay.BackgroundTransparency = ColorPicker.Transparency
			end
			
			local function RefreshHandles()
				local Scale = GuiScale.Scale
				local BackgroundMax = ColorBackground.AbsoluteSize / Scale
				Plus.Position = UDim2.fromOffset(
					math.clamp(BackgroundMax.X - (BackgroundMax.X * Hue), 0, BackgroundMax.X),
					math.clamp(BackgroundMax.Y - (BackgroundMax.Y * Sat), 0, BackgroundMax.Y)
				)
			
				local StripMax = ColorStrip.AbsoluteSize.Y / Scale
				Arrow.Position = UDim2.new(1, 0, 0, math.clamp(StripMax - (StripMax * Val), 0, StripMax))
			end
			
			local function SyncHSV()
				if HoldHSV then return end
				local H, S, V = ColorPicker.Color:ToHSV()
				if V > 0 then
					Sat = S
					if S > 0 then
						Hue = H
					end
				end
				Val = V
			end
			
			local function ApplyColor(SuppressCallback, SuppressHandles)
				ColorPicker.Color = Color3.fromRGB(ColorPicker.R, ColorPicker.G, ColorPicker.B)
				SyncHSV()
				RefreshSwatch()
				if not SuppressHandles then
					RefreshHandles()
				end
				if not SuppressCallback then
					FireCallback()
				end
			end
			
			local function CreateSlider(SliderProperties)
				local Max = SliderProperties.Max
				local InputDecimal = SliderProperties.InputDecimal
				local SliderDecimal = SliderProperties.SliderDecimal
			
				local Picker = Instance.new('Frame')
				Picker.Name = `{SliderProperties.Name}Picker`
				Picker.BackgroundTransparency = 1
				Picker.Size = UDim2.new(1, 0, 0, 30)
				Picker.ZIndex = 2
				Picker.Parent = Holder
			
				local Label = Instance.new('TextLabel')
				Label.Name = 'Label'
				Label.BackgroundTransparency = 1
				Label.Size = UDim2.new(0, 20, 1, 0)
				Label.Position = UDim2.fromOffset(5, 0)
				Label.FontFace = getFont('Regular')
				Label.TextSize = 24
				Label.TextColor3 = getColor('Text/Primary')
				Label.Text = SliderProperties.Text
				Label.TextXAlignment = Enum.TextXAlignment.Left
				Label.ZIndex = 2
				Label.Parent = Picker
				listenColor(Label, {'Text/Primary'})
				listenFont(Label, 'Regular')
			
				local Input = Instance.new('TextBox')
				Input.Name = 'Input'
				Input.BackgroundColor3 = getColor('Background/Button')
				Input.BorderSizePixel = 0
				Input.ClearTextOnFocus = false
				Input.Position = UDim2.fromOffset(30, 0)
				Input.Size = UDim2.new(0, 80, 1, 0)
				Input.FontFace = getFont('Regular')
				Input.TextSize = 24
				Input.TextColor3 = getColor('Text/Primary')
				Input.ZIndex = 2
				Input.Parent = Picker
				addCorner(Input, UDim.new(0, 7))
				listenColor(Input, {'Background/Button', 'Text/Primary'})
				listenFont(Input, 'Regular')
			
				local SliderFrame = Instance.new('ImageButton')
				SliderFrame.Name = 'SliderFrame'
				SliderFrame.BackgroundTransparency = 1
				SliderFrame.ImageTransparency = 1
				SliderFrame.Position = UDim2.fromOffset(120, 5)
				SliderFrame.Size = UDim2.fromOffset(200, 20)
				SliderFrame.ZIndex = 2
				SliderFrame.Parent = Picker
			
				local FrameDragDetector = Instance.new('UIDragDetector')
				FrameDragDetector.CursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
				FrameDragDetector.ActivatedCursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
				FrameDragDetector.DragStyle = Enum.UIDragDetectorDragStyle.Scriptable
				FrameDragDetector.DragAxis = Vector2.new(1, 0)
				FrameDragDetector.ResponseStyle = Enum.UIDragDetectorResponseStyle.Offset
				FrameDragDetector.Parent = SliderFrame
			
				local RightBar = Instance.new('Frame')
				RightBar.Name = 'RightBar'
				RightBar.BackgroundColor3 = getColor('Slider/RightBar')
				RightBar.ZIndex = 2
				RightBar.BorderSizePixel = 0
				listenColor(RightBar, {'Slider/RightBar'})
			
				local LeftBar = Instance.new('Frame')
				LeftBar.Name = 'LeftBar'
				LeftBar.BackgroundColor3 = getColor('Slider/LeftBar')
				LeftBar.BorderSizePixel = 0
				LeftBar.ZIndex = 2
				LeftBar.Position = UDim2.fromOffset(0, 9)
				listenColor(LeftBar, {'Slider/LeftBar'})
			
				local Handle = Instance.new('TextButton')
				Handle.Name = 'Handle'
				Handle.BackgroundColor3 = getColor('Slider/Handle')
				Handle.BorderSizePixel = 0
				Handle.Size = UDim2.fromOffset(15, 15)
				Handle.AnchorPoint = Vector2.new(0.5, 0)
				Handle.AutoButtonColor = false
				Handle.ZIndex = 2
				Handle.Text = ''
				addCorner(Handle, UDim.new(1, 0))
				listenColor(Handle, {'Slider/Handle'})
			
				local function PositionToValue(RawX, Decimal)
					local TrackWidth = SliderFrame.Size.X.Offset
					local Pos = math.clamp(RawX, 0, TrackWidth)
					local Scale = TrackWidth > 0 and (Pos / TrackWidth) or 0
					return Pos, math.round((Scale * Max) * Decimal) / Decimal
				end
			
				local function ValueToPosition(Value, Decimal)
					local TrackWidth = SliderFrame.Size.X.Offset
					return PositionToValue((Value / Max) * TrackWidth, Decimal)
				end
			
				local function SetVisuals(Pos, Value)
					Handle.Position = UDim2.new(0, Pos, 0, -7)
					LeftBar.Size = UDim2.fromOffset(Pos, 3)
					RightBar.Size = UDim2.fromOffset(SliderFrame.Size.X.Offset - Pos, 3)
					RightBar.Position = UDim2.fromOffset(Pos, 9)
					Input.Text = tostring(Value)
					ColorPicker[SliderProperties.Ref] = Value
				end
			
				local function OnFrameDragged(Source)
					local RawX = Source == 'Slider' and Handle.Position.X.Offset or (InputService:GetMouseLocation().X - SliderFrame.AbsolutePosition.X) / GuiScale.Scale
					local Pos, Value = PositionToValue(RawX, SliderDecimal)
					SetVisuals(Pos, Value)
					ApplyColor()
				end
			
				local function Set(Value, SuppressCallback, SuppressHandles)
					local Number = tonumber(Value)
					if Number then
						local Pos, RoundedValue = ValueToPosition(Number, InputDecimal)
						SetVisuals(Pos, RoundedValue)
						ApplyColor(SuppressCallback, SuppressHandles)
					end
					Input.Text = tostring(ColorPicker[SliderProperties.Ref])
				end
			
				local StartPos, StartValue = ValueToPosition(ColorPicker[SliderProperties.Ref], InputDecimal)
				SetVisuals(StartPos, StartValue)
			
				RightBar.Parent = SliderFrame
				LeftBar.Parent = SliderFrame
				Handle.Parent = LeftBar
			
				local DragDetector = Instance.new('UIDragDetector')
				DragDetector.CursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
				DragDetector.ActivatedCursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
				DragDetector.DragStyle = Enum.UIDragDetectorDragStyle.TranslateLine
				DragDetector.DragAxis = Vector2.new(1, 0)
				DragDetector.ResponseStyle = Enum.UIDragDetectorResponseStyle.Offset
				DragDetector.Parent = Handle
			
				FrameDragDetector.DragStart:Connect(OnFrameDragged)
				FrameDragDetector.DragContinue:Connect(OnFrameDragged)
				DragDetector.DragContinue:Connect(function()
					OnFrameDragged('Slider')
				end)
			
				Input.FocusLost:Connect(function()
					Set(Input.Text)
				end)
			
				Handle.MouseEnter:Connect(function()
					Handle.BackgroundColor3 = getColor('Slider/HandleHover')
				end)
				Handle.MouseLeave:Connect(function()
					Handle.BackgroundColor3 = getColor('Slider/Handle')
				end)
				DragDetector.DragStart:Connect(function()
					Handle.BackgroundColor3 = getColor('Slider/HandlePress')
				end)
				DragDetector.DragEnd:Connect(function()
					Handle.BackgroundColor3 = getColor('Slider/HandleHover')
				end)
			
				local tbl = {}
				tbl.Object = Picker
				function tbl:Set(Value, SuppressCallback, SuppressHandles)
					Set(Value, SuppressCallback, SuppressHandles)
				end
			
				return tbl
			end
			
			local RedSlider = CreateSlider({
				Name = 'Red',
				Text = 'R:',
				Ref = 'R',
				Max = 255,
				SliderDecimal = 1,
				InputDecimal = 1,
			})
			
			local GreenSlider = CreateSlider({
				Name = 'Green',
				Text = 'G:',
				Ref = 'G',
				Max = 255,
				SliderDecimal = 1,
				InputDecimal = 1,
			})
			
			local BlueSlider = CreateSlider({
				Name = 'Blue',
				Text = 'B:',
				Ref = 'B',
				Max = 255,
				SliderDecimal = 1,
				InputDecimal = 1,
			})
			
			local TransparencySlider = CreateSlider({
				Name = 'Transparency',
				Text = 'T:',
				Ref = 'Transparency',
				Max = 1,
				SliderDecimal = 100,
				InputDecimal = 100,
			})
			
			local function SetTransparencyValue(Value, SuppressCallback, SuppressHandles)
				if ColorPicker.UseTransparency then
					TransparencySlider:Set(Value, SuppressCallback, SuppressHandles)
				else
					ColorPicker.Transparency = Value
					ApplyColor(SuppressCallback, SuppressHandles)
				end
			end
			
			local function UpdateLayout()
				local SlidersHeight = ColorPicker.UseTransparency and 150 or 110
				TransparencySlider.Object.Visible = ColorPicker.UseTransparency
				Holder.Size = UDim2.fromOffset(328, SlidersHeight)
				RainbowRow.Position = UDim2.fromOffset(10, 240 + SlidersHeight + 10)
				local BodyHeight = 240 + SlidersHeight + 10 + 30 + 10
				ColorPickerDropdown.Size = UDim2.new(1, 0, 0, BodyHeight)
				PickerMenu.Position = UDim2.new(0.5, -370 / 2, 0.5, -(BodyHeight + 32) / 2)
			end
			
			Components.Options.Reset({
				Parent = Frame,
				Function = function()
					RedSlider:Set(DefaultR, true, true)
					GreenSlider:Set(DefaultG, true, true)
					BlueSlider:Set(DefaultB, true, true)
					SetTransparencyValue(DefaultTransparency)
			
					if ColorPicker.Rainbow ~= DefaultRainbow then
						ColorPicker:SetRainbow(DefaultRainbow)
					end
				end
			})
			
			local function PushHSV()
				local Color = Color3.fromHSV(Hue, Sat, Val)
				HoldHSV = true
				RedSlider:Set(math.round(Color.R * 255), true, true)
				GreenSlider:Set(math.round(Color.G * 255), true, true)
				BlueSlider:Set(math.round(Color.B * 255), true, true)
				ApplyColor(false, true)
				HoldHSV = false
			end
			
			local function OnColorAreaDragged()
				local Scale = GuiScale.Scale
				local MouseLocation = InputService:GetMouseLocation() - GuiService:GetGuiInset()
				local X = math.clamp((MouseLocation.X - ColorBackground.AbsolutePosition.X) / Scale, 0, ColorBackground.Size.X.Offset)
				local Y = math.clamp((MouseLocation.Y - ColorBackground.AbsolutePosition.Y) / Scale, 0, ColorBackground.Size.Y.Offset)
				Plus.Position = UDim2.fromOffset(X, Y)
			
				Hue = 1 - (X / ColorBackground.Size.X.Offset)
				Sat = 1 - (Y / ColorBackground.Size.Y.Offset)
			
				PushHSV()
			end
			
			local function OnColorStripDragged()
				local Scale = GuiScale.Scale
				local MouseLocation = InputService:GetMouseLocation() - GuiService:GetGuiInset()
				local Y = math.clamp((MouseLocation.Y - ColorStrip.AbsolutePosition.Y) / Scale, 0, ColorStrip.Size.Y.Offset)
				Arrow.Position = UDim2.new(1, 0, 0, Y)
			
				Val = 1 - (Y / ColorStrip.Size.Y.Offset)
			
				PushHSV()
			end
			
			UpdateLayout()
			RefreshSwatch()
			RefreshHandles()
			
			OpenMenuButton.MouseButton1Click:Connect(function()
				OpenColorPickerMenu()
				RefreshHandles()
			end)
			
			PickerClose.MouseButton1Click:Connect(function()
				CloseColorPickerMenu()
			end)
			
			ColorBackgroundDragDetector.DragStart:Connect(OnColorAreaDragged)
			ColorBackgroundDragDetector.DragContinue:Connect(OnColorAreaDragged)
			ColorStripDragDetector.DragStart:Connect(OnColorStripDragged)
			ColorStripDragDetector.DragContinue:Connect(OnColorStripDragged)
			
			RGBInput.FocusLost:Connect(function()
				local Match = RGBInput.Text:gmatch('%d+%.?%d*')
				local Numbers = {Match(), Match(), Match(), Match()}
				if #Numbers == 0 then
					RedSlider:Set(ColorPicker.R, true, true)
					GreenSlider:Set(ColorPicker.G, true, true)
					BlueSlider:Set(ColorPicker.B, false, false)
				else
					local R = tonumber(Numbers[1])
					local G = tonumber(Numbers[2]) or R
					local B = tonumber(Numbers[3]) or R
					local Transparency = tonumber(Numbers[4]) or ColorPicker.Transparency
					RedSlider:Set(R, true, true)
					GreenSlider:Set(G, true, true)
					BlueSlider:Set(B, true, true)
					TransparencySlider:Set(Transparency, false, false)
				end
			end)
			
			function ColorPicker:Save(data)
				data[subbedName] = {
					R = math.floor(self.R),
					G = math.floor(self.G),
					B = math.floor(self.B),
					Transparency = math.floor(self.Transparency * 100) / 100,
					Rainbow = self.Rainbow
				}
			end
			
			function ColorPicker:Load(data)
				local R, G, B, Transparency = data.R, data.G, data.B, data.Transparency
				if R and G and B then
					RedSlider:Set(R, true, true)
					GreenSlider:Set(G, true, true)
					BlueSlider:Set(B, Transparency ~= nil, Transparency ~= nil)
				end
				if Transparency then
					SetTransparencyValue(Transparency)
				end
				
				self:SetRainbow(data.Rainbow, false)
			end
			
			function ColorPicker:SetVisible(Visible)
				self.Visible = Visible
				Frame.Visible = self.Visible
			end
			
			function ColorPicker:OpenMenu()
				OpenColorPickerMenu()
				RefreshHandles()
			end
			
			function ColorPicker:CloseMenu()
				CloseColorPickerMenu()
			end
			
			function ColorPicker:SetUseTransparency(Use)
				self.UseTransparency = Use
				UpdateLayout()
				ApplyColor(false, true)
			end
			
			function ColorPicker:SetColor(Color, Transparency)
				RedSlider:Set(Color.R * 255, true, true)
				GreenSlider:Set(Color.G * 255, true, true)
				BlueSlider:Set(Color.B * 255, Transparency ~= nil, Transparency ~= nil)
				if Transparency then
					SetTransparencyValue(Transparency)
				end
			end
			
			function ColorPicker:SetTransparency(Transparency)
				SetTransparencyValue(Transparency)
			end
			
			local Info = TweenInfo.new(0.15)
			
			function ColorPicker:SetRainbow(Enabled, animateKnob)
				self.Rainbow = Enabled
				
				local KnobColor = self.Rainbow and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
				local KnobPosition = UDim2.new(0, self.Rainbow and 25 or 3, 0.5, 0)
				if animateKnob then
					TweenService:Create(RainbowKnob, Info, {Position = KnobPosition, BackgroundColor3 = KnobColor}):Play()
				else
					RainbowKnob.BackgroundColor3 = KnobColor
					RainbowKnob.Position = KnobPosition
				end
			
				if Enabled then
					TidalWave:AddRGB(self)
				else
					TidalWave:RemoveRGB(self)
				end
			end
			
			ColorPicker.Object = Frame
			ColorPicker.Menu = PickerMenu
			properties.Module.Options[subbedName] = ColorPicker
			
			if ColorPicker.Rainbow then
				ColorPicker:SetRainbow(true, false)
			end
			
			return ColorPicker
		end,
		Delete = function(properties)
			local Delete = Instance.new('TextButton')
			Delete.Name = 'Delete'
			Delete.BackgroundColor3 = getColor('Background/Button')
			Delete.Text = ''
			Delete.BorderSizePixel = 0
			Delete.Size = UDim2.fromOffset(40, 40)
			Delete.Position = UDim2.new(1, -40, 0, 0)
			Delete.AutoButtonColor = false
			Delete.Parent = properties.Parent
			addCorner(Delete, UDim.new(0, 7))
			AddHighlight(Delete)
			listenColor(Delete, {'Background/Button'})
			
			local Image = Instance.new('ImageLabel')
			Image.Name = 'Image'
			Image.BackgroundTransparency = 1
			Image.Size = UDim2.fromOffset(24, 24)
			Image.Position = UDim2.fromOffset(8, 8)
			setIcon(Image, 'x')
			Image.Parent = Delete
			listenColor(Image, {'Main/Icons'})
			
			if properties.Function then
				Delete.MouseButton1Click:Connect(properties.Function)
			end
			
			return Delete
		end,
		Dropdown = function(properties)
			local List = properties.List or {}
			local DefaultValue = List[1] or 'None'
			local Name = properties.Name
			local SubbedName = Name:gsub(' ', '')
			local Function = properties.Function
			local Module = properties.Module
			
			local Dropdown = {
				Value = DefaultValue,
				Visible = if properties.Visible ~= nil then properties.Visible else true,
				Expanded = false
			}
			
			local Frame = Instance.new('Frame')
			Frame.Name = `{properties.Module.Name}_{SubbedName}_Dropdown`
			Frame.BackgroundTransparency = 1
			Frame.Size = UDim2.new(1, -100, 0, 40)
			Frame.LayoutOrder = properties.LayoutOrder
			Frame.Parent = properties.Parent
			
			local Background = Instance.new('Frame')
			Background.Name = 'Background'
			Background.BackgroundColor3 = getColor('Background/Button')
			Background.BorderSizePixel = 0
			Background.Size = UDim2.new(1, -45, 1, 0)
			Background.Parent = Frame
			addCorner(Background, UDim.new(0, 7))
			listenColor(Background, {'Background/Button'})
			
			local TextLabel = Instance.new('TextLabel')
			TextLabel.TextColor3 = getColor('Text/Primary')
			TextLabel.BackgroundTransparency = 1
			TextLabel.Position = UDim2.fromOffset(5, 0)
			TextLabel.Size = UDim2.new(0, 200, 1, 0)
			TextLabel.FontFace = getFont('Regular')
			TextLabel.TextSize = 24
			TextLabel.TextXAlignment = Enum.TextXAlignment.Left
			TextLabel.Text = Name
			TextLabel.Parent = Background
			listenColor(TextLabel, {'Text/Primary'})
			listenFont(TextLabel, 'Regular')
			
			local TopBar = Instance.new('TextButton')
			TopBar.BackgroundColor3 = getColor('Background/Secondary')
			TopBar.Name = 'TopBar'
			TopBar.BorderSizePixel = 0
			TopBar.Size = UDim2.fromOffset(240, 30)
			TopBar.Position = UDim2.fromOffset(310, 5)
			TopBar.AutoButtonColor = false
			TopBar.Text = ''
			TopBar.Parent = Background
			addTooltip(TopBar, properties.Tooltip or properties.Info)
			listenColor(TopBar, {'Background/Secondary', 'Text/Primary'})
			listenFont(TopBar, 'Regular')
			
			local Corner = Instance.new('UICorner')
			Corner.CornerRadius = UDim.new(0, 7)
			Corner.Parent = TopBar
			
			local TopBarLabel = Instance.new('TextLabel')
			TopBarLabel.BackgroundTransparency = 1
			TopBarLabel.Name = 'TopBarLabel'
			TopBarLabel.Size = UDim2.fromScale(1, 1)
			TopBarLabel.Position = UDim2.fromOffset(10, 0)
			TopBarLabel.FontFace = getFont('Regular')
			TopBarLabel.TextColor3 = getColor('Text/Primary')
			TopBarLabel.TextSize = 24
			TopBarLabel.TextXAlignment = Enum.TextXAlignment.Left
			TopBarLabel.Text = Dropdown.Value
			TopBarLabel.Parent = TopBar
			
			local Arrow = Instance.new('TextButton')
			Arrow.Name = 'Arrow'
			Arrow.Size = UDim2.fromOffset(30, 30)
			Arrow.Position = UDim2.new(1, -30, 0, 0)
			Arrow.BackgroundTransparency = 1
			Arrow.Text = ''
			Arrow.Rotation = -90
			Arrow.Parent = TopBar
			addCorner(Arrow, UDim.new(0, 7))
			
			local ArrowImage = Instance.new('ImageLabel')
			ArrowImage.Name = 'Image'
			ArrowImage.Size = UDim2.fromOffset(30, 30)
			ArrowImage.BackgroundTransparency = 1
			setIcon(ArrowImage, 'chevron-down')
			ArrowImage.Parent = Arrow
			
			local Children = Instance.new('ScrollingFrame')
			Children.Name = 'Children'
			Children.Size = UDim2.fromScale(1, 0)
			Children.Position = UDim2.fromScale(0, 1)
			Children.BackgroundColor3 = getColor('Background/Secondary')
			Children.CanvasSize = UDim2.zero
			Children.ScrollBarThickness = 0
			Children.ScrollBarImageTransparency = 1
			Children.HorizontalScrollBarInset = Enum.ScrollBarInset.None
			Children.Active = true
			Children.ZIndex = 2
			Children.Visible = false
			Children.Parent = TopBar
			listenColor(Children, {'Background/Secondary'})
			
			local ChildrenCorner = Instance.new('UICorner')
			ChildrenCorner.CornerRadius = UDim.zero
			ChildrenCorner.BottomLeftRadius = UDim.new(0, 7)
			ChildrenCorner.BottomRightRadius = UDim.new(0, 7)
			ChildrenCorner.Parent = Children
			
			local Padding = Instance.new('UIPadding')
			Padding.PaddingTop = UDim.new(0, 10)
			Padding.PaddingBottom = UDim.new(0, 10)
			Padding.Parent = Children
			
			local Layout = Instance.new('UIListLayout')
			Layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			Layout.Padding = UDim.new(0, 5)
			Layout.SortOrder = Enum.SortOrder.LayoutOrder
			Layout.Parent = Children
			
			local function GetChildrenHeight()
				return math.min((Layout.AbsoluteContentSize.Y / GuiScale.Scale) + 16, 220)
			end
			
			local function GetContentHeight()
				return (Layout.AbsoluteContentSize.Y / GuiScale.Scale) + 16
			end
			
			Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
				Children.CanvasSize = UDim2.new(1, 0, 0, GetContentHeight())
			end)
			
			local Tween, ArrowTween
			
			local Info = TweenInfo.new(0.2)
			local CreatedButtons = {}
			local BindedOptions = {Whitelist = {}, Blacklist = {}}
			for _, Val in List do
				BindedOptions.Whitelist[Val] = {}
				BindedOptions.Blacklist[Val] = {}
			end
			
			local function ProcessWhitelist(Val)
				if typeof(Val) == 'string' then
					return Dropdown.Value == Val
				elseif typeof(Val) == 'table' then
					for _, Item in Val do
						if Dropdown.Value == Item then
							return true
						end
					end
				end
			
				return false
			end
			
			local function ProcessBlacklist(Val)
				if typeof(Val) == 'string' then
					return Dropdown.Value ~= Val
				elseif typeof(Val) == 'table' then
					for _, Item in Val do
						if Dropdown.Value ~= Item then
							return true
						end
					end
				end
			
				return false
			end
			
			local function CreateTemplate(Name, Order)
				local Button = Instance.new('TextButton')
				Button.Size = UDim2.fromOffset(225, 30)
				Button.BackgroundColor3 = getColor('Background/Button')
				Button.TextColor3 = getColor('Text/Primary')
				Button.FontFace = getFont('Regular')
				Button.TextSize = 20
				Button.Name = Name
				Button.Text = Name
				Button.LayoutOrder = Order or 0
				Button.ZIndex = 2
				Button.BorderSizePixel = 0
				Button.AutoButtonColor = false
				Button.TextXAlignment = Enum.TextXAlignment.Left
				Button.Parent = Children
				addCorner(Button, UDim.new(0, 7))
				AddHighlight(Button)
				listenColor(Button, {'Background/Button', 'Text/Primary'})
				listenFont(Button, 'Regular')
			
				local Padding = Instance.new('UIPadding')
				Padding.PaddingLeft = UDim.new(0, 5)
				Padding.Parent = Button
			
				Button.MouseButton1Click:Connect(function()
					Dropdown:SetValue(Name)
				end)
			
				table.insert(CreatedButtons, Button)
			end
			
			function Dropdown:SetValue(Val)
				if not table.find(List, Val) then
					Val = DefaultValue
				end
			
				if self.Value ~= Val then
					self.Value = Val
					TopBarLabel.Text = Val
			
					local AlreadySet = {}
			
					for Item, Options in BindedOptions.Whitelist do
						for _, Option in Options do
							if AlreadySet[Option] then continue end
							if Val == Item then
								AlreadySet[Option] = true
							end
							Option:SetVisible(Val == Item)
						end
					end
			
					for Item, Options in BindedOptions.Blacklist do
						for _, Option in Options do
							if AlreadySet[Option] then continue end
							if Val ~= Item then
								AlreadySet[Option] = true
							end
							Option:SetVisible(Val ~= Item)
						end
					end
			
					if Function then
						Function(Val)
					end
			
					if Module.Enabled and Module.ExtraText then
						TextGUI:UpdateExtraText()
					end
			
					if properties.Restart then
						Module:Restart()
					end
				end
			end
			
			function Dropdown:AddValue(Name)
				if not table.find(List, Name) then
					table.insert(List, Name)
			
					if self.Expanded then
						CreateTemplate(Name, #List)
					end
				end
			end
			
			function Dropdown:RemoveValue(Name)
				if table.removeValue(List, Name) and self.Expanded then
					for i, Button in CreatedButtons do
						if Button.Name == Name then
							Button:Destroy()
							table.remove(CreatedButtons, i)
							break
						end
					end
				end
			end
			
			function Dropdown:Expand()
				self.Expanded = not self.Expanded
			
				if Tween then
					Tween:Cancel()
				end
				if ArrowTween then
					ArrowTween:Cancel()
				end
				
				ArrowTween = TweenService:Create(Arrow, Info, {Rotation = self.Expanded and 0 or -90})
			
				if self.Expanded then
					if #CreatedButtons == 0 then
						for i, Name in List do
							CreateTemplate(Name, i)
						end
					end
			
					Tween = TweenService:Create(Children, Info, {Size = UDim2.new(1, 0, 0, GetChildrenHeight())})
					Children.Visible = true
					Corner.CornerRadius = UDim.zero
					Corner.TopLeftRadius = UDim.new(0, 7)
					Corner.TopRightRadius = UDim.new(0, 7)
				else
					Tween = TweenService:Create(Children, Info, {Size = UDim2.new(1, 0, 0, 0)})
					Tween.Completed:Once(function(State)
						if State == Enum.PlaybackState.Completed then
							Children.Visible = false
							Corner.CornerRadius = UDim.new(0, 7)
							for _, Button in CreatedButtons do
								stopListeningObject(Button)
								stopListeningFont(Button)
								Button:Destroy()
							end
							table.clear(CreatedButtons)
						end
					end)
				end
			
				Tween:Play()
				ArrowTween:Play()
			end
			
			function Dropdown:Save(data)
				data[SubbedName] = {
					Value = self.Value
				}
			end
			
			function Dropdown:Load(data)
				if Dropdown.Value ~= data.Value then
					Dropdown:SetValue(data.Value)
				end
			end
			
			function Dropdown:SetVisible(Visible)
				Dropdown.Visible = Visible
				Frame.Visible = Dropdown.Visible
			end
			
			function Dropdown:Show()
				Frame.Visible = self.Visible
				for _, item in BindedOptions.Whitelist do
					for _, component in item do
						component.Object.Visible = ProcessWhitelist(item)
					end
				end
				for _, item in BindedOptions.Blacklist do
					for _, component in item do
						component.Object.Visible = ProcessBlacklist(item)
					end
				end
			end
			
			function Dropdown:Hide()
				Frame.Visible = false
				for _, item in BindedOptions.Whitelist do
					for _, component in item do
						component.Object.Visible = false
					end
				end
				for _, item in BindedOptions.Blacklist do
					for _, component in item do
						component.Object.Visible = false
					end
				end
			end
			
			for i, v in Components.Options do
				Dropdown[`Bind{i}To`] = function(_, Val, Props)
					Props.Parent = properties.Parent
					Props.LayoutOrder = table.len(properties.Module.Options) + table.len(properties.Module.Keybinds)
					Props.Visible = ProcessWhitelist(Val)
					Props.Module = properties.Module
			
					local Component = v(Props)
					local SubbedName = Props.Name:gsub(' ', '')
			
					if typeof(Val) == 'table' then
						for _, Item in Val do
							BindedOptions.Whitelist[Val][SubbedName] = Component
						end
					elseif typeof(Val) == 'string' then
						BindedOptions.Whitelist[Val][SubbedName] = Component
					end
			
					return Component
				end
			
				Dropdown[`Bind{i}ToAllExcept`] = function(_, Val, Props)
					Props.Parent = properties.Parent
					Props.LayoutOrder = table.len(properties.Module.Options) + table.len(properties.Module.Keybinds)
					Props.Visible = ProcessBlacklist(Val)
					Props.Module = properties.Module
			
					local Component = v(Props)
					local SubbedName = Props.Name:gsub(' ', '')
			
					if typeof(Val) == 'table' then
						for _, Item in Val do
							BindedOptions.Blacklist[Val][SubbedName] = Component
						end
					elseif typeof(Val) == 'string' then
						BindedOptions.Blacklist[Val][SubbedName] = Component
					end
			
					return Component
				end
			end
			
			local function MouseEnter()
				if Children.AbsoluteCanvasSize.Y > Children.AbsoluteSize.Y then
					Frame.Parent.ScrollingEnabled = false
				end
			end
			
			local function MouseLeave()
				Frame.Parent.ScrollingEnabled = true
			end
			
			local function Expand()
				Dropdown:Expand()
			end
			
			Children.MouseEnter:Connect(MouseEnter)
			Children.MouseLeave:Connect(MouseLeave)
			Arrow.MouseButton1Click:Connect(Expand)
			Arrow.MouseButton2Click:Connect(Expand)
			TopBar.MouseButton1Click:Connect(Expand)
			TopBar.MouseButton2Click:Connect(Expand)
			
			Components.Options.Reset({
				Parent = Frame,
				Function = function()
					Dropdown:SetValue(DefaultValue)
				end
			})
			
			Dropdown.Object = Frame
			properties.Module.Options[SubbedName] = Dropdown
			
			return Dropdown
		end,
		Font = function(properties)
			local DefaultFont = properties.Default or properties.Blacklist or 'Montserrat'
			local DefaultFamily = DefaultFont:find('rbxasset') and DefaultFont or Font.fromName(DefaultFont).Family
			local DefaultWeight = properties.DefaultWeight or properties.Weight or 'Regular'
			
			local Fonts = {
				'AccanthisADFStd',
				'AmaticSC',
				'Arial',
				'Arimo',
				'Balthazar',
				'Bangers',
				'BuilderExtended',
				'BuilderMono',
				'BuilderSans',
				'ComicNeueAngular',
				'Creepster',
				'DenkOne',
				'Fondamento',
				'FredokaOne',
				'GrenzeGotisch',
				'Guru',
				'HighwayGothic',
				'Inconsolata',
				'IndieFlower',
				'JosefinSans',
				'Jura',
				'Kalam',
				'LegacyArial',
				'LegacyArimo',
				'LuckiestGuy',
				'Merriweather',
				'Michroma',
				'Montserrat',
				'NotoSansCJKFallback',
				'Nunito',
				'Oswald',
				'PatrickHand',
				'PermanentMarker',
				'PressStart2P',
				'Roboto',
				'RobotoCondensed',
				'RobotoMono',
				'RomanAntique',
				'Sarpanch',
				'SourceSansPro',
				'SpecialElite',
				'TitilliumWeb',
				'Ubuntu',
				'Zekton',
			}
			
			local Weights = {
				'Thin',
				'ExtraLight',
				'Light',
				'Regular',
				'Medium',
				'SemiBold',
				'Bold',
				'ExtraBold',
				'Heavy'
			}
			
			local Index = table.find(Fonts, DefaultFont)
			if Index then
				table.remove(Fonts, Index)
				table.insert(Fonts, 1, DefaultFont)
			end
			
			local function GetFontName(Font)
				if Font.Family:match('rbxasset://') then
					return Font.Family:match('(%w+)%.json$')
				elseif Font.Family:match('%d+') then
					local Success, Result = pcall(function()
						return MarketplaceService:GetProductInfoAsync(tonumber(Font.Family:match('%d+'))).Name
					end)
					
					if Success and Result then
						return Result
					end
				end
			
				return nil
			end
			
			local Dropdown = {
				Value = Font.new(DefaultFamily, Enum.FontWeight[DefaultWeight]),
				Weight = DefaultWeight,
				Visible = if properties.Visible ~= nil then properties.Visible else true
			}
			
			local Name = properties.Name
			local SubbedName = Name:gsub(' ', '')
			
			local Frame = Instance.new('Frame')
			Frame.Name = `{properties.Module.Name}_{Name}_FontDropdown`
			Frame.BackgroundTransparency = 1
			Frame.Size = UDim2.new(1, -100, 0, 40)
			Frame.LayoutOrder = properties.LayoutOrder
			Frame.Parent = properties.Parent
			
			local Background = Instance.new('Frame')
			Background.Name = 'Background'
			Background.BackgroundColor3 = getColor('Background/Button')
			Background.BorderSizePixel = 0
			Background.Size = UDim2.new(1, -45, 1, 0)
			Background.Parent = Frame
			addCorner(Background, UDim.new(0, 7))
			listenColor(Background, {'Background/Button'})
			
			local TextLabel = Instance.new('TextLabel')
			TextLabel.BackgroundTransparency = 1
			TextLabel.Size = UDim2.new(0, 200, 1, 0)
			TextLabel.Position = UDim2.fromOffset(5, 0)
			TextLabel.TextColor3 = getColor('Text/Primary')
			TextLabel.FontFace = getFont('Regular')
			TextLabel.TextXAlignment = Enum.TextXAlignment.Left
			TextLabel.TextSize = 24
			TextLabel.Text = Name
			TextLabel.Parent = Background
			listenColor(TextLabel, {'Text/Primary'})
			listenFont(TextLabel, 'Regular')
			
			local function CreateDropdown(properties)
				local TopBar = Instance.new('TextButton')
				TopBar.Name = 'TopBar'
				TopBar.BackgroundColor3 = getColor('Background/Secondary')
				TopBar.BorderSizePixel = 0
				TopBar.Size = UDim2.fromOffset(properties.Size, 30)
				TopBar.Position = UDim2.fromOffset(properties.Position, 5)
				TopBar.AutoButtonColor = false
				TopBar.Text = ''
				TopBar.Parent = Background
				listenColor(TopBar, {'Background/Secondary'})
				
				local Corner = Instance.new('UICorner')
				Corner.CornerRadius = UDim.new(0, 7)
				Corner.Parent = TopBar
				
				local TopBarLabel = Instance.new('TextLabel')
				TopBarLabel.Size = UDim2.fromScale(1, 1)
				TopBarLabel.Position = UDim2.fromOffset(10, 0)
				TopBarLabel.BackgroundTransparency = 1
				TopBarLabel.BorderSizePixel = 0
				TopBarLabel.Text = properties.Text
				TopBarLabel.TextSize = 24
				TopBarLabel.TextColor3 = getColor('Text/Primary')
				TopBarLabel.FontFace = getFont('Regular')
				TopBarLabel.TextXAlignment = Enum.TextXAlignment.Left
				TopBarLabel.Parent = TopBar
				listenColor(TopBarLabel, {'Text/Primary'})
				listenFont(TopBarLabel, 'Regular')
				
				local Arrow = Instance.new('TextButton')
				Arrow.Name = 'Arrow'
				Arrow.Size = UDim2.fromOffset(30, 30)
				Arrow.Position = UDim2.new(1, -30, 0, 0)
				Arrow.BackgroundTransparency = 1
				Arrow.Text = ''
				Arrow.Rotation = -90
				Arrow.Parent = TopBar
				addCorner(Arrow, UDim.new(0, 7))
				
				local ArrowImage = Instance.new('ImageLabel')
				ArrowImage.Name = 'Image'
				ArrowImage.Size = UDim2.fromOffset(30, 30)
				ArrowImage.Position = UDim2.zero
				ArrowImage.BackgroundTransparency = 1
				setIcon(ArrowImage, 'chevron-down')
				ArrowImage.Parent = Arrow
				
				local Children = Instance.new('ScrollingFrame')
				Children.Name = 'Children'
				Children.Size = UDim2.fromScale(1, 0)
				Children.Position = UDim2.fromScale(0, 1)
				Children.BackgroundColor3 = getColor('Background/Secondary')
				Children.CanvasSize = UDim2.zero
				Children.ScrollBarThickness = 0
				Children.ScrollBarImageTransparency = 1
				Children.HorizontalScrollBarInset = Enum.ScrollBarInset.None
				Children.Active = true
				Children.Visible = false
				Children.ZIndex = 2
				Children.Parent = TopBar
				listenColor(Children, {'Background/Secondary'})
				
				local ChildrenCorner = Instance.new('UICorner')
				ChildrenCorner.CornerRadius = UDim.zero
				ChildrenCorner.BottomLeftRadius = UDim.new(0, 7)
				ChildrenCorner.BottomRightRadius = UDim.new(0, 7)
				ChildrenCorner.Parent = Children
				
				local Padding = Instance.new('UIPadding')
				Padding.PaddingTop = UDim.new(0, 10)
				Padding.PaddingBottom = UDim.new(0, 10)
				Padding.Parent = Children
				
				local Layout = Instance.new('UIListLayout')
				Layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
				Layout.Padding = UDim.new(0, 5)
				Layout.SortOrder = Enum.SortOrder.LayoutOrder
				Layout.Parent = Children
			
				local function GetHeight()
					return (Layout.AbsoluteContentSize.Y + 16) / GuiScale.Scale
				end
			
				Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
					Children.CanvasSize = UDim2.new(1, 0, 0, GetHeight())
				end)
				Children.CanvasSize = UDim2.new(1, 0, 0, GetHeight())
			
				local Expanded = false
				local Tween, ArrowTween
				local CreatedButtons = {}
				local Info = TweenInfo.new(0.2)
				local LastCanvasPosition = Vector2.zero
			
				local tbl = {
					Label = TopBarLabel
				}
			
				local function Expand()
					Expanded = not Expanded
			
					if Tween then
						Tween:Cancel()
					end
					if ArrowTween then
						ArrowTween:Cancel()
					end
			
					Tween = TweenService:Create(Children, Info, {Size = UDim2.new(1, 0, 0, Expanded and 240 or 0)})
					ArrowTween = TweenService:Create(Arrow, Info, {Rotation = Expanded and 0 or -90})
			
					if Expanded then
						if #CreatedButtons == 0 then
							for i, Name in properties.Items do
								local Button = Instance.new('TextButton')
								Button.Size = UDim2.new(1, -16, 0, 30)
								Button.BackgroundColor3 = getColor('Background/Button')
								Button.TextColor3 = getColor('Text/Primary')
								Button.FontFace = getFont('Regular')
								Button.TextSize = 20
								Button.Text = Name
								Button.LayoutOrder = i
								Button.ZIndex = 2
								Button.BorderSizePixel = 0
								Button.AutoButtonColor = false
								Button.TextXAlignment = Enum.TextXAlignment.Left
								Button.Parent = Children
								addCorner(Button, UDim.new(0, 7))
								AddHighlight(Button)
								listenColor(Button, {'Background/Button', 'Text/Primary'})
								listenFont(Button, 'Regular')
			
								local Padding = Instance.new('UIPadding')
								Padding.PaddingLeft = UDim.new(0, 10)
								Padding.Parent = Button
				
								Button.MouseButton1Click:Connect(function()
									properties.Function(Name)
								end)
				
								table.insert(CreatedButtons, Button)
							end
						end
				
						Children.CanvasPosition = LastCanvasPosition
						Children.Visible = true
						Corner.CornerRadius = UDim.zero
						Corner.TopLeftRadius = UDim.new(0, 7)
						Corner.TopRightRadius = UDim.new(0, 7)
						task.defer(function()
							Children.CanvasPosition = LastCanvasPosition
						end)
					else
						LastCanvasPosition = Children.CanvasPosition
						Tween.Completed:Once(function(State)
							if State == Enum.PlaybackState.Completed then
								Children.Visible = false
								Corner.CornerRadius = UDim.new(0, 7)
								for _, v in CreatedButtons do
									stopListeningObject(v)
									stopListeningFont(v)
									v:Destroy()
								end
								table.clear(CreatedButtons)
							end
						end)
					end
			
					Tween:Play()
					ArrowTween:Play()
				end
			
				local function MouseEnter()
					if Children.AbsoluteCanvasSize.Y > Children.AbsoluteSize.Y then
						Frame.Parent.ScrollingEnabled = false
					end
				end
			
				local function MouseLeave()
					Frame.Parent.ScrollingEnabled = true
				end
			
				Children.MouseEnter:Connect(MouseEnter)
				Children.MouseLeave:Connect(MouseLeave)
				Arrow.MouseButton1Click:Connect(Expand)
				Arrow.MouseButton2Click:Connect(Expand)
				TopBar.MouseButton1Click:Connect(Expand)
				TopBar.MouseButton2Click:Connect(Expand)
			
				return tbl
			end
			
			local FontDropdown, WeightDropdown
			
			function Dropdown:SetFont(Name, Weight)
				if Name:find('rbxasset') then
					self.Value = Font.new(Name, Enum.FontWeight[Weight or self.Weight])
				else
					self.Value = Font.fromName(Name, Enum.FontWeight[Weight or self.Weight])
				end
				
				if Weight then
					WeightDropdown.Label.Text = Weight
				end
				
				FontDropdown.Label.Text = GetFontName(self.Value)
				if properties.Function then
					properties.Function(self.Value)
				end
			end
			
			function Dropdown:SetWeight(Weight)
				self.Value = Font.new(self.Value.Family, Enum.FontWeight[Weight])
				self.Weight = Weight
			
				WeightDropdown.Label.Text = Weight
				if properties.Function then
					properties.Function(self.Value)
				end
			end
			
			function Dropdown:Save(data)
				data[SubbedName] = {
					Family = self.Value.Family,
					Weight = self.Value.Weight.Name
				}
			end
			
			function Dropdown:Load(data)
				if Dropdown.Value.Family ~= data.Family or Dropdown.Value.Weight.Name ~= data.Weight then
					Dropdown:SetFont(data.Family, data.Weight)
				end
			end
			
			function Dropdown:SetVisible(Visible)
				self.Visible = Visible
				Frame.Visible = self.Visible
			end
			
			FontDropdown = CreateDropdown({
				Text = GetFontName(Dropdown.Value),
				Items = Fonts,
				Position = 330,
				Size = 220,
				Function = function(Val)
					Dropdown:SetFont(Val)
				end
			})
			
			WeightDropdown = CreateDropdown({
				Text = DefaultWeight,
				Items = Weights,
				Position = 160,
				Size = 160,
				Function = function(Val)
					Dropdown:SetWeight(Val)
				end
			})
			
			Components.Options.Reset({
				Parent = Frame,
				Function = function()
					if Dropdown.Value.Family ~= DefaultFamily or Dropdown.Value.Weight.Name ~= DefaultWeight then
						Dropdown:SetFont(DefaultFont, DefaultWeight)
					end
				end
			})
			
			Dropdown.Object = Frame
			properties.Module.Options[SubbedName] = Dropdown
			
			return Dropdown
		end,
		Keybind = function(properties)
			local Keybind = {
				Keybind = properties.Keybind or 'None',
				Hold = if properties.UseHold ~= nil then properties.Hold or false else nil,
				Visible = if properties.Visible ~= nil then properties.Visible else true,
				Triggered = Signal.new(),
			}
			
			local frame = Instance.new('Frame')
			frame.Name = `{properties.Module.Name}_{properties.Name}_Keybind`
			frame.BackgroundTransparency = 1
			frame.Size = UDim2.new(1, -100, 0, 40)
			frame.LayoutOrder = table.len(properties.Module.Options) + table.len(properties.Module.Keybinds)
			frame.Parent = properties.Parent
			
			local background = Instance.new('Frame')
			background.Name = 'Background'
			background.BackgroundColor3 = getColor('Background/Button')
			background.BorderSizePixel = 0
			background.Size = UDim2.new(1, -45, 1, 0)
			background.Parent = frame
			addCorner(background, UDim.new(0, 7))
			listenColor(background, {'Background/Button'})
			
			local nameLabel = Instance.new('TextLabel')
			nameLabel.Name = 'KeybindName'
			nameLabel.BackgroundTransparency = 1
			nameLabel.Size = UDim2.fromOffset(200, 40)
			nameLabel.Position = UDim2.fromOffset(5, 0)
			nameLabel.TextColor3 = getColor('Text/Primary')
			nameLabel.TextSize = 24
			nameLabel.FontFace = getFont('Regular')
			nameLabel.Text = properties.Text or `{properties.Name} Keybind`
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.Parent = background
			listenColor(nameLabel, {'Text/Primary'})
			listenFont(nameLabel, 'Regular')
			
			local bindButton = Instance.new('TextButton')
			bindButton.Name = 'BindButton'
			bindButton.BackgroundColor3 = getColor('Background/Secondary')
			bindButton.BorderSizePixel = 0
			bindButton.Size = UDim2.fromOffset(200, 30)
			bindButton.Position = UDim2.fromOffset(200, 5)
			bindButton.TextColor3 = getColor('Text/Primary')
			bindButton.TextSize = 24
			bindButton.FontFace = getFont('Regular')
			bindButton.Text = InputService.TouchEnabled and (properties.MobileButtton == false and 'Tap to add' or 'Added') or (properties.Keybind or 'None')
			bindButton.AutoButtonColor = false
			bindButton.Parent = background
			addCorner(bindButton, UDim.new(0, 7))
			AddHighlight(bindButton, 'Background/Secondary')
			addTooltip(bindButton, 'Click to bind')
			listenColor(bindButton, {'Background/Secondary', 'Text/Primary'})
			listenFont(bindButton, 'Regular')
			
			local enabledBar
			
			if properties.UseHold then
				local holdToggle = Instance.new('TextButton')
				holdToggle.Name = 'Hold'
				holdToggle.BackgroundColor3 = getColor('Background/Secondary')
				holdToggle.BorderSizePixel = 0
				holdToggle.Size = UDim2.fromOffset(140, 30)
				holdToggle.Position = UDim2.fromOffset(410, 5)
				holdToggle.TextColor3 = getColor('Text/Primary')
				holdToggle.TextSize = 24
				holdToggle.FontFace = getFont('Regular')
				holdToggle.AutoButtonColor = false
				holdToggle.Text = 'Hold'
				holdToggle.Parent = background
				addCorner(holdToggle, UDim.new(0, 7))
				AddHighlight(holdToggle, 'Background/Secondary')
				addTooltip(holdToggle, 'Changes the behavior of the keybind to require holding instead of toggling')
				listenColor(holdToggle, {'Background/Secondary', 'Text/Primary'})
				listenFont(holdToggle, 'Regular')
			
				enabledBar = Instance.new('Frame')
				enabledBar.Name = 'Enabled'
				enabledBar.BackgroundColor3 = Keybind.Hold and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
				enabledBar.Size = UDim2.fromOffset(2, 24)
				enabledBar.Position = UDim2.new(1, -8, 0, 3)
				enabledBar.BorderSizePixel = 0
				enabledBar.Parent = holdToggle
				listenColor(enabledBar, {'Main/EnabledBar'}, function()
					enabledBar.BackgroundColor3 = Keybind.Hold and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
				end)
			
				holdToggle.MouseButton1Click:Connect(function()
					Keybind:ToggleHold()
				end)
			else
				bindButton.Position += UDim2.fromOffset(150, 0)
			end
			
			bindButton.MouseButton1Click:Connect(function()
				if InputService.TouchEnabled then
					bindButton.Text = 'Added'
					Keybind:CreateMobileButton()
				else
					if TidalWave.Binding then
						TidalWave.Binding = nil
						bindButton.Text = Keybind.Keybind or 'None'
					else
						bindButton.Text = 'Press Key'
						task.wait()
						TidalWave.Binding = Keybind
					end
				end
			end)
			
			function Keybind:CreateMobileButton(position)
				self:RemoveMobileButton()
				if properties.MobileButton == false then return end
				self.MobileButton = Components.Other.MobileButton({
					Name = properties.IsModuleKeybind and properties.Module.Name or properties.Name,
					Position = position,
					Pressed = function()
						if self.Hold then
							self.Triggered:Fire(true)
						end
					end,
					Released = function()
						self.Triggered:Fire(not self.Hold)
					end
				})
			
				if properties.IsModuleKeybind then
					self.MobileButton.BackgroundColor3 = properties.Module.Enabled and getColor('Text/ModuleEnabled') or getColor('Background/MobileButton')
				end
			end
			
			function Keybind:RemoveMobileButton()
				if self.MobileButton then
					self.MobileButton:Destroy()
					self.MobileButton = nil
				end
			end
			
			function Keybind:SetKeybind(keybind)
				table.removeValue(TidalWave.ActiveKeybinds, self)
				self.Keybind = keybind or 'None'
				bindButton.Text = InputService.TouchEnabled and (properties.MobileButtton == false and 'Tap to add' or 'Added') or self.Keybind
				table.insert(TidalWave.ActiveKeybinds, self)
			
				if properties.Function then
					properties.Function(self.Keybind)
				end
			end
			
			function Keybind:ToggleHold()
				if self.Hold ~= nil and enabledBar then
					self.Hold = not self.Hold
					enabledBar.BackgroundColor3 = self.Hold and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
				end
			end
			
			local allowedInputTypes = {
				['MouseButton1'] = true,
				['MouseButton2'] = true,
				['MouseButton3'] = true,
			}
			
			local function isValidInput(input: InputObject): boolean
				if Keybind.Keybind == 'None' or input.KeyCode == Enum.KeyCode.Escape then
					return false
				elseif input.KeyCode == Enum.KeyCode.None then
					if TopBar.Visible then
						return false
					end
			
					if TidalWave.Menus.Config.Options.AllowMouseBinding.Enabled then
						return allowedInputTypes[input.UserInputType.Name] ~= nil
					else
						return false
					end
				end
			
				return true
			end
			
			local function getKeyName(input: InputObject): string
				return input.KeyCode == Enum.KeyCode.None and input.UserInputType.Name or input.KeyCode.Name
			end
			
			function Keybind:IsPressed()
				if self.Keybind == 'None' then
					return false
				end
			
				for _, key in self.Keybind:split('+') do
					if not table.find(TidalWave.PressedKeys, key) then
						return false
					end
				end
			
				return true
			end
			
			function Keybind:Check(input)
				if not isValidInput(input) then
					return false
				end
			
				local splitKeys = self.Keybind:split('+')
				local keyName = getKeyName(input)
				if splitKeys[1] == keyName then
					table.remove(splitKeys, 1)
					for _, key in splitKeys do
						if not table.find(TidalWave.PressedKeys, key) then
							return false
						end
					end
					return true
				end
			
				return false
			end
			
			function Keybind:SetVisible(visible)
				self.Visible = visible
				frame.Visible = visible
			end
			
			local name = properties.Name:gsub(' ', '')
			
			function Keybind:Save(data)
				data[name] = {
					Keybind = self.Keybind,
					Hold = self.Hold,
					Mobile = self.MobileButton and {
						X = self.MobileButton.Position.X.Offset,
						Y = self.MobileButton.Position.Y.Offset
					}
				}
			end
			
			function Keybind:Load(data)
				if self.Keybind ~= data.Keybind then
					self:SetKeybind(data.Keybind)
				end
				if self.Hold ~= nil and data.Hold ~= nil and self.Hold ~= data.Hold then
					self:ToggleHold()
				end
				if data.Mobile and data.Mobile.X and data.Mobile.Y then
					self:CreateMobileButton(UDim2.fromOffset(data.Mobile.X, data.Mobile.Y))
				end
			end
			
			Components.Options.Delete({
				Parent = frame,
				Function = function()
					if InputService.TouchEnabled then
						Keybind:RemoveMobileButton()
						bindButton.Text = 'Tap to add'
					else
						Keybind:SetKeybind('None')
					end
				end
			})
			
			if Keybind.Keybind ~= 'None' then
				table.insert(TidalWave.ActiveKeybinds, Keybind)
			end
			
			Keybind.Object = frame
			properties.Module.Keybinds[name] = Keybind
			
			return Keybind
		end,
		PlayerTextBox = function(properties)
			local OldFunction = properties.Function
			properties.Function = function(Text, NoNotify)
				if Text:match('%w+') then
					local Player = findPlayer(Text)
			
					OldFunction(Player)
			
					if NoNotify then return end
			
					if Player then
						Notify({
							Text = `Set player to {getFullPlayerName(Player)}`,
							Duration = 5
						})
					else
						Notify({
							Text = 'Failed to find player',
							Duration = 5,
							Type = 'Error'
						})
					end
				else
					OldFunction(nil)
				end
			end
			
			local TextBox = Components.Options.TextBox(properties)
			
			function TextBox:Refresh()
				properties.Function(TextBox.Value, true)
			end
			
			function TextBox:CheckPlayer(Player)
				return TextBox.Value:match('%w+') ~= nil and checkPlayer(Player, TextBox.Value)
			end
			
			return TextBox
		end,
		Reset = function(properties)
			local Reset = Instance.new('TextButton')
			Reset.Name = 'Reset'
			Reset.BackgroundColor3 = getColor('Background/Button')
			Reset.Text = ''
			Reset.BorderSizePixel = 0
			Reset.Size = UDim2.fromOffset(40, 40)
			Reset.Position = UDim2.new(1, -40, 0, 0)
			Reset.AutoButtonColor = false
			Reset.Parent = properties.Parent
			addCorner(Reset, UDim.new(0, 7))
			AddHighlight(Reset)
			listenColor(Reset, {'Background/Button'})
			
			local Image = Instance.new('ImageLabel')
			Image.Name = 'Image'
			Image.BackgroundTransparency = 1
			Image.Size = UDim2.fromOffset(24, 24)
			Image.Position = UDim2.fromOffset(8, 8)
			setIcon(Image, 'rotate-cw')
			Image.Parent = Reset
			listenColor(Image, {'Main/Icons'})
			
			Reset.MouseButton1Click:Connect(properties.Function)
			
			return Reset
		end,
		Slider = function(properties)
			local subbedName = properties.Name:gsub(' ', '')
			
			local Slider = {
				Value = properties.Default or 0,
				Visible = if properties.Visible ~= nil then properties.Visible else true
			}
			
			local Frame = Instance.new('Frame')
			Frame.Name = `{properties.Module.Name}_{subbedName}_Slider`
			Frame.BackgroundTransparency = 1
			Frame.Size = UDim2.new(1, -100, 0, 40)
			Frame.LayoutOrder = properties.LayoutOrder
			Frame.Visible = Slider.Visible
			Frame.Parent = properties.Parent
			
			local Background = Instance.new('Frame')
			Background.Name = 'Background'
			Background.BackgroundColor3 = getColor('Background/Button')
			Background.BorderSizePixel = 0
			Background.Size = UDim2.new(1, -45, 1, 0)
			Background.Parent = Frame
			addCorner(Background, UDim.new(0, 7))
			listenColor(Background, {'Background/Button'})
			
			local Input = Instance.new('TextBox')
			
			local function SetInputText(Number)
				local Suffix = typeof(properties.Suffix) == 'function' and properties.Suffix(Number) or properties.Suffix or ''
				Input.Text = `{Number}{Suffix}`
			end
			
			Input.Name = 'Input'
			Input.BackgroundColor3 = getColor('Background/Secondary')
			Input.TextColor3 = getColor('Text/Primary')
			Input.Size = UDim2.fromOffset(80, 30)
			Input.Position = UDim2.fromOffset(200, 5)
			SetInputText(properties.Default)
			Input.ClearTextOnFocus = false
			Input.FontFace = getFont('Regular')
			Input.TextSize = 24
			Input.ClipsDescendants = true
			Input.Parent = Background
			addCorner(Input, UDim.new(0, 7))
			listenColor(Input, {'Background/Secondary', 'Text/Primary'})
			listenFont(Input, 'Regular')
			
			local TextLabel = Instance.new('TextLabel')
			TextLabel.BackgroundTransparency = 1
			TextLabel.TextColor3 = getColor('Text/Primary')
			TextLabel.Size = UDim2.fromOffset(200, 40)
			TextLabel.FontFace = getFont('Regular')
			TextLabel.TextSize = 24
			TextLabel.Text = ` {properties.Name}`
			TextLabel.TextXAlignment = Enum.TextXAlignment.Left
			TextLabel.Parent = Background
			listenColor(TextLabel, {'Text/Primary'})
			listenFont(TextLabel, 'Regular')
			
			local SliderFrame = Instance.new('TextButton')
			SliderFrame.Name = 'SliderFrame'
			SliderFrame.BackgroundTransparency = 1
			SliderFrame.Text = ''
			SliderFrame.Size = UDim2.fromOffset(230, 20)
			SliderFrame.Position = UDim2.fromOffset(300, 10)
			SliderFrame.Parent = Background
			
			local FrameDragDetector = Instance.new('UIDragDetector')
			FrameDragDetector.CursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			FrameDragDetector.ActivatedCursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			FrameDragDetector.DragStyle = Enum.UIDragDetectorDragStyle.Scriptable
			FrameDragDetector.DragAxis = Vector2.new(1, 0)
			FrameDragDetector.ResponseStyle = Enum.UIDragDetectorResponseStyle.Offset
			FrameDragDetector.Parent = SliderFrame
			
			local RightBar = Instance.new('Frame')
			RightBar.Name = 'RightBar'
			RightBar.BackgroundColor3 = getColor('Slider/RightBar')
			RightBar.BorderSizePixel = 0
			RightBar.Parent = SliderFrame
			listenColor(RightBar, {'Slider/RightBar'})
			
			local LeftBar = Instance.new('Frame')
			LeftBar.Name = 'LeftBar'
			LeftBar.BackgroundColor3 = getColor('Slider/LeftBar')
			LeftBar.BorderSizePixel = 0
			LeftBar.Position = UDim2.fromOffset(0, 9)
			LeftBar.Parent = SliderFrame
			listenColor(LeftBar, {'Slider/LeftBar'})
			
			local Handle = Instance.new('TextButton')
			
			local Decimals = typeof(properties.Decimal) == 'number' and properties.Decimal or 1
			
			local function CalculatePosition(Type, CustomPosition)
				local X = Type == 'Mouse' and (InputService:GetMouseLocation().X - SliderFrame.AbsolutePosition.X) / GuiScale.Scale or Type == 'Slider' and Handle.Position.X.Offset or Type == 'Custom' and CustomPosition
				
				local MaxSize = math.floor(SliderFrame.AbsoluteSize.X / GuiScale.Scale)
				local Pos = math.clamp(X, 0, MaxSize)
				local Scale = math.clamp(Pos / MaxSize, 0, 1)
			
				local Value = properties.Min + (Scale * (properties.Max - properties.Min))
			
				if Type ~= 'Custom' then
					Value = math.clamp(Value, properties.Min, properties.Max)
				end
			
				Value = math.round(Value * Decimals) / Decimals
			
				return Pos, Value
			end
			
			local function CalculatePositionFromValue(Value)
				local Scale = (Value - properties.Min) / (properties.Max - properties.Min)
			
				local MaxSize = math.floor(SliderFrame.AbsoluteSize.X / GuiScale.Scale)
				local Position = Scale * MaxSize
			
				return CalculatePosition('Custom', Position)
			end
			
			local StartPos = CalculatePositionFromValue(properties.Default)
			
			LeftBar.Size = UDim2.fromOffset(StartPos, 3)
			RightBar.Size = UDim2.fromOffset(SliderFrame.Size.X.Offset - StartPos, 3)
			RightBar.Position = UDim2.fromOffset(StartPos, 9)
			Handle.Name = 'Handle'
			Handle.BackgroundColor3 = getColor('Slider/Handle')
			Handle.BorderSizePixel = 0
			Handle.Size = UDim2.fromOffset(15, 15)
			Handle.Position = UDim2.new(0, StartPos, 0, -7)
			Handle.AnchorPoint = Vector2.new(0.5, 0)
			Handle.AutoButtonColor = false
			Handle.Text = ''
			Handle.Parent = LeftBar
			addCorner(Handle, UDim.new(1, 0))
			listenColor(Handle, {'Slider/Handle'})
			
			local DragDetector = Instance.new('UIDragDetector')
			DragDetector.CursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			DragDetector.ActivatedCursorIcon = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
			DragDetector.DragStyle = Enum.UIDragDetectorDragStyle.TranslateLine
			DragDetector.DragAxis = Vector2.new(1, 0)
			DragDetector.ResponseStyle = Enum.UIDragDetectorResponseStyle.Offset
			DragDetector.Parent = Handle
			
			local function FrameDragged(Type)
				local Pos, Value = CalculatePosition(typeof(Type) == 'string' and Type or 'Mouse')
				Handle.Position = UDim2.new(0, Pos, 0, -7)
				LeftBar.Size = UDim2.fromOffset(Pos, 3)
				RightBar.Size = UDim2.fromOffset(SliderFrame.Size.X.Offset - Pos, 3)
				RightBar.Position = UDim2.fromOffset(Pos, 9)
				Slider.Value = Value
				SetInputText(Slider.Value)
				if properties.Function then
					properties.Function(Value, false)
				end
			end
			
			FrameDragDetector.DragStart:Connect(FrameDragged)
			FrameDragDetector.DragContinue:Connect(FrameDragged)
			FrameDragDetector.DragEnd:Connect(function()
				if properties.Function then
					properties.Function(Slider.Value, true)
				end
			end)
			
			DragDetector.DragStart:Connect(function()
				Handle.BackgroundColor3 = getColor('Slider/HandlePress')
			end)
			DragDetector.DragEnd:Connect(function()
				Handle.BackgroundColor3 = getColor('Slider/HandleHover')
				if properties.Function then
					properties.Function(Slider.Value, true)
				end
			end)
			Handle.MouseEnter:Connect(function()
				Handle.BackgroundColor3 = getColor('Slider/HandleHover')
			end)
			Handle.MouseLeave:Connect(function()
				Handle.BackgroundColor3 = getColor('Slider/Handle')
			end)
			
			DragDetector.DragContinue:Connect(function()
				FrameDragged('Slider')
			end)
			
			local function InputNumber(Number)
				Number = tonumber(Number)
				if Number then
					if properties.Clamp == true then
						Number = math.clamp(Number, properties.Min, properties.Max)
					elseif typeof(properties.Clamp) == 'table' then
						Number = math.clamp(Number, properties.Clamp[1], properties.Clamp[2])
					elseif typeof(properties.Clamp) == 'function' then
						Number = properties.Clamp(Number)
					end
					local Pos = CalculatePositionFromValue(Number)
					Handle.Position = UDim2.new(0, Pos, 0, -7)
					LeftBar.Size = UDim2.fromOffset(Pos, 3)
					RightBar.Size = UDim2.fromOffset(SliderFrame.Size.X.Offset - Pos, 3)
					RightBar.Position = UDim2.fromOffset(Pos, 9)
					Slider.Value = Number
					if properties.Function then
						properties.Function(Number, false)
					end
				end
				SetInputText(Slider.Value)
			end
			
			Input.Focused:Connect(function()
				Input.Text = tostring(Slider.Value)
			end)
			
			Input.FocusLost:Connect(function()
				InputNumber(Input.Text)
			end)
			
			Components.Options.Reset({
				Parent = Frame,
				Function = function()
					InputNumber(properties.Default)
				end
			})
			
			
			function Slider:Save(data)
				data[subbedName] = {
					Value = self.Value
				}
			end
			
			function Slider:Load(data)
				if Slider.Value ~= data.Value then
					InputNumber(data.Value)
				end
			end
			
			function Slider:SetVisible(Visible)
				Slider.Visible = Visible
				Frame.Visible = Slider.Visible
			end
			
			Slider.Object = Frame
			properties.Module.Options[subbedName] = Slider
			
			return Slider
		end,
		TextBox = function(properties)
			local DefaultText = properties.Text or properties.Default or ''
			local subbedName = properties.Name:gsub(' ', '')
			
			local TextBox = {
				Visible = if properties.Visible ~= nil then properties.Visible else true,
				Value = DefaultText
			}
			
			local Frame = Instance.new('Frame')
			Frame.Name = `{properties.Module.Name}_{properties.Name}_TextBox`
			Frame.BackgroundTransparency = 1
			Frame.Size = UDim2.new(1, -100, 0, 40)
			Frame.LayoutOrder = properties.LayoutOrder
			Frame.Visible = false
			Frame.Parent = properties.Parent
			
			local Background = Instance.new('Frame')
			Background.Name = 'Background'
			Background.BackgroundColor3 = getColor('Background/Button')
			Background.BorderSizePixel = 0
			Background.Size = UDim2.new(1, -45, 0, 40)
			Background.Parent = Frame
			addCorner(Background, UDim.new(0, 7))
			listenColor(Background, {'Background/Button'})
			
			local TextLabel = Instance.new('TextLabel')
			TextLabel.BackgroundTransparency = 1
			TextLabel.Position = UDim2.fromOffset(5, 0)
			TextLabel.Size = UDim2.fromOffset(200, 40)
			TextLabel.TextSize = 24
			TextLabel.FontFace = getFont('Regular')
			TextLabel.TextColor3 = getColor('Text/Primary')
			TextLabel.TextXAlignment = Enum.TextXAlignment.Left
			TextLabel.Text = properties.Name
			TextLabel.Parent = Background
			listenColor(TextLabel, {'Text/Primary'})
			listenFont(TextLabel, 'Regular')
			
			local TextBoxObject = Instance.new('TextBox')
			TextBoxObject.BackgroundColor3 = getColor('Background/Secondary')
			TextBoxObject.BorderSizePixel = 0
			TextBoxObject.Size = UDim2.fromOffset(335, 30)
			TextBoxObject.Position = UDim2.fromOffset(215, 5)
			TextBoxObject.ClearTextOnFocus = false
			TextBoxObject.PlaceholderText = properties.PlaceholderText or properties.Placeholder or ''
			TextBoxObject.TextColor3 = getColor('Text/Primary')
			TextBoxObject.PlaceholderColor3 = getColor('Text/Placeholder')
			TextBoxObject.FontFace = getFont('Regular')
			TextBoxObject.TextSize = 24
			TextBoxObject.Text = DefaultText
			TextBoxObject.ClipsDescendants = true
			TextBoxObject.Parent = Background
			addCorner(TextBoxObject, UDim.new(0, 7))
			listenColor(TextBoxObject, {'Background/Secondary', 'Text/Primary', 'Text/Placeholder'})
			listenFont(TextBoxObject, 'Regular')
			
			local Padding = Instance.new('UIPadding')
			Padding.PaddingLeft = UDim.new(0, 5)
			Padding.PaddingRight = UDim.new(0, 5)
			Padding.Parent = TextBoxObject
			
			Components.Options.Reset({
				Parent = Frame,
				Function = function()
					TextBox:Reset()
				end
			})
			
			TextBoxObject.FocusLost:Connect(function()
				TextBox.Value = TextBoxObject.Text
				if properties.Function then
					properties.Function(TextBox.Value, false)
				end
			
				if properties.Restart then
					properties.Module:Restart()
				end
			end)
			
			function TextBox:SetVisible(Visible)
				TextBox.Visible = Visible
				Frame.Visible = Visible
			end
			
			function TextBox:Save(data)
				data[subbedName] = {
					Value = self.Value
				}
			end
			
			function TextBox:Load(data)
				if self.Value ~= data.Value then
					self.Value = data.Value
					TextBoxObject.Text = self.Value
					if properties.Function then
						properties.Function(self.Value, true)
					end
				end
			end
			
			function TextBox:Reset()
				TextBox.Value = DefaultText
				TextBoxObject.Text = DefaultText
			end
			
			TextBox.Object = Frame
			properties.Module.Options[subbedName] = TextBox
			
			return TextBox
		end,
		TextList = function(properties)
			local DefaultList = properties.List or properties.Default or {}
			local DefaultEnabled = properties.Enabled or table.clone(DefaultList)
			
			local TextList = {
				List = DefaultList,
				Enabled = DefaultEnabled,
				Visible = if properties.Visible ~= nil then properties.Visible else true
			}
			
			local Name = properties.Name
			local subbedName = Name:gsub(' ', '')
			
			local Frame = Instance.new('Frame')
			Frame.Name = `{properties.Module.Name}_{subbedName}_TextList`
			Frame.BackgroundTransparency = 1
			Frame.Size = UDim2.new(1, -100, 0, 40)
			Frame.LayoutOrder = properties.LayoutOrder
			Frame.Parent = properties.Parent
			
			local Background = Instance.new('Frame')
			Background.Name = 'Background'
			Background.BackgroundColor3 = getColor('Background/Button')
			Background.BorderSizePixel = 0
			Background.Size = UDim2.new(1, -45, 1, 0)
			Background.Parent = Frame
			addCorner(Background, UDim.new(0, 7))
			listenColor(Background, {'Background/Button'})
			
			local TextLabel = Instance.new('TextLabel')
			TextLabel.TextColor3 = getColor('Text/Primary')
			TextLabel.BackgroundTransparency = 1
			TextLabel.Size = UDim2.new(0, 200, 1, 0)
			TextLabel.Position = UDim2.fromOffset(5, 0)
			TextLabel.FontFace = getFont('Regular')
			TextLabel.TextSize = 24
			TextLabel.TextXAlignment = Enum.TextXAlignment.Left
			TextLabel.Text = Name
			TextLabel.Parent = Background
			listenColor(TextLabel, {'Text/Primary'})
			listenFont(TextLabel, 'Regular')
			
			local TopBar = Instance.new('TextButton')
			TopBar.Name = 'TopBar'
			TopBar.Size = UDim2.fromOffset(240, 30)
			TopBar.Position = UDim2.fromOffset(310, 5)
			TopBar.BackgroundColor3 = getColor('Background/Secondary')
			TopBar.BorderSizePixel = 0
			TopBar.AutoButtonColor = false
			TopBar.Text = ''
			TopBar.Parent = Background
			listenColor(TopBar, {'Background/Secondary'})
			
			local Corner = Instance.new('UICorner')
			Corner.CornerRadius = UDim.new(0, 7)
			Corner.Parent = TopBar
			
			local TopBarLabel = Instance.new('TextLabel')
			
			local function UpdateLabel()
				TopBarLabel.Text = #TextList.Enabled > 0 and table.concat(TextList.Enabled, ', ') or 'None'
			end
			UpdateLabel()
			
			TopBarLabel.Size = UDim2.new(1, -20, 1, 0)
			TopBarLabel.Position = UDim2.fromOffset(10, 0)
			TopBarLabel.BackgroundTransparency = 1
			TopBarLabel.BorderSizePixel = 0
			TopBarLabel.TextSize = 24
			TopBarLabel.TextColor3 = getColor('Text/Primary')
			TopBarLabel.FontFace = getFont('Regular')
			TopBarLabel.TextXAlignment = Enum.TextXAlignment.Left
			TopBarLabel.TextTruncate = Enum.TextTruncate.AtEnd
			TopBarLabel.Parent = TopBar
			listenColor(TopBarLabel, {'Text/Primary'})
			listenFont(TopBarLabel, 'Regular')
			
			local Arrow = Instance.new('TextButton')
			Arrow.Name = 'Arrow'
			Arrow.Size = UDim2.fromOffset(30, 30)
			Arrow.Position = UDim2.new(1, -30, 0, 0)
			Arrow.BackgroundTransparency = 1
			Arrow.Text = ''
			Arrow.Rotation = -90
			Arrow.Parent = TopBar
			addCorner(Arrow, UDim.new(0, 7))
			
			local ArrowImage = Instance.new('ImageLabel')
			ArrowImage.Name = 'ArrowImage'
			ArrowImage.Size = UDim2.fromOffset(30, 30)
			ArrowImage.BackgroundTransparency = 1
			setIcon(ArrowImage, 'chevron-down')
			ArrowImage.Parent = Arrow
			listenColor(ArrowImage, {'Main/Icons'})
			
			local Children = Instance.new('ScrollingFrame')
			Children.Name = 'Children'
			Children.Size = UDim2.fromScale(1, 0)
			Children.Position = UDim2.fromScale(0, 1)
			Children.BackgroundColor3 = getColor('Background/Secondary')
			Children.CanvasSize = UDim2.zero
			Children.ScrollBarThickness = 0
			Children.ScrollBarImageTransparency = 1
			Children.HorizontalScrollBarInset = Enum.ScrollBarInset.None
			Children.Active = true
			Children.Visible = false
			Children.ZIndex = 2
			Children.Parent = TopBar
			listenColor(Children, {'Background/Secondary'})
			
			local ScrollingFrameUICorner = Instance.new('UICorner')
			ScrollingFrameUICorner.CornerRadius = UDim.zero
			ScrollingFrameUICorner.BottomLeftRadius = UDim.new(0, 7)
			ScrollingFrameUICorner.BottomRightRadius = UDim.new(0, 7)
			ScrollingFrameUICorner.Parent = Children
			
			local Padding = Instance.new('UIPadding')
			Padding.PaddingTop = UDim.new(0, 10)
			Padding.PaddingBottom = UDim.new(0, 10)
			Padding.Parent = Children
			
			local Layout = Instance.new('UIListLayout')
			Layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			Layout.Padding = UDim.new(0, 5)
			Layout.SortOrder = Enum.SortOrder.LayoutOrder
			Layout.Parent = Children
			
			local PlusButton
			
			if properties.CanCreate or properties.CanCreate == nil then
				PlusButton = Instance.new('TextButton')
				PlusButton.Name = 'Plus'
				PlusButton.BackgroundColor3 = getColor('Background/Button')
				PlusButton.Text = ''
				PlusButton.BorderSizePixel = 0
				PlusButton.Size = UDim2.fromOffset(32, 32)
				PlusButton.AutoButtonColor = false
				PlusButton.LayoutOrder = 69420
				PlusButton.ZIndex = 2
				PlusButton.Parent = Children
				addCorner(PlusButton, UDim.new(0, 7))
				AddHighlight(PlusButton)
				listenColor(PlusButton, {'Background/Button'})
			
				local PlusImage = Instance.new('ImageLabel')
				PlusImage.Name = 'Image'
				PlusImage.BackgroundTransparency = 1
				PlusImage.Size = UDim2.fromOffset(24, 24)
				PlusImage.Position = UDim2.fromOffset(4, 4)
				PlusImage.ZIndex = 2
				setIcon(PlusImage, 'plus')
				PlusImage.Parent = PlusButton
				listenColor(PlusImage, {'Main/Icons'})
			end
			
			local function GetHeight()
				return (Layout.AbsoluteContentSize.Y + 12) / GuiScale.Scale
			end
			
			Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
				Children.CanvasSize = UDim2.new(1, 0, 0, GetHeight())
			end)
			Children.CanvasSize = UDim2.new(1, 0, 0, GetHeight())
			
			local Expanded = false
			local Info = TweenInfo.new(0.2)
			local Tween, ArrowTween
			local CreatedButtons = {}
			
			local TextListProperties = properties
			
			local function CreateButton(properties)
				local Enabled = properties.Enabled == true
				local Button = Instance.new('TextButton')
				Button.Size = UDim2.fromOffset(220, 30)
				Button.BackgroundColor3 = getColor('Background/Button')
				Button.TextColor3 = getColor('Text/Primary')
				Button.FontFace = getFont('Regular')
				Button.TextSize = 20
				Button.Text = properties.Name
				Button.LayoutOrder = properties.LayoutOrder or 0
				Button.ZIndex = 2
				Button.BorderSizePixel = 0
				Button.AutoButtonColor = false
				Button.TextXAlignment = Enum.TextXAlignment.Left
				Button.Parent = Children
				addCorner(Button, UDim.new(0, 7))
				AddHighlight(Button)
				listenColor(Button, {'Background/Button', 'Text/Primary'})
				listenFont(Button, 'Regular')
			
				local Padding = Instance.new('UIPadding')
				Padding.PaddingLeft = UDim.new(0, 5)
				Padding.Parent = Button
			
				local EnabledBar = Instance.new('Frame')
				EnabledBar.Name = 'Enabled'
				EnabledBar.BackgroundColor3 = Enabled and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
				EnabledBar.Size = UDim2.new(0, 2, 1, -6)
				EnabledBar.Position = UDim2.new(1, -8, 0, 3)
				EnabledBar.BorderSizePixel = 0
				EnabledBar.ZIndex = 2
				EnabledBar.Parent = Button
				listenColor(EnabledBar, {'Main/EnabledBar', 'Main/DisabledBar'}, function()
					EnabledBar.BackgroundColor3 = Enabled and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
				end)
			
				local DeleteButton, DeleteButtonImage, RenameTextBox
			
				local CanDelete = (TextListProperties.CanDelete or TextListProperties.CanDelete == nil)
				local CanRename = (TextListProperties.CanRename or TextListProperties.CanRename == nil)
			
				if CanDelete then
					if typeof(CanDelete) == 'function' and not CanDelete(properties.Name) then return end
			
					DeleteButton = Instance.new('TextButton')
					DeleteButton.Name = 'Delete'
					DeleteButton.BackgroundTransparency = 1
					DeleteButton.BackgroundColor3 = getColor('Background/Button')
					DeleteButton.Text = ''
					DeleteButton.BorderSizePixel = 0
					DeleteButton.Size = UDim2.fromOffset(30, 30)
					DeleteButton.Position = UDim2.new(1, -40, 0, 0)
					DeleteButton.AutoButtonColor = false
					DeleteButton.ZIndex = 2
					DeleteButton.Parent = Button
					addCorner(DeleteButton, UDim.new(0, 7))
					addTooltip(DeleteButton, 'Click to remove from list')
					listenColor(DeleteButton, {'Background/Button'})
			
					DeleteButtonImage = Instance.new('ImageLabel')
					DeleteButtonImage.Name = 'Image'
					DeleteButtonImage.BackgroundTransparency = 1
					DeleteButtonImage.Size = UDim2.fromOffset(24, 24)
					DeleteButtonImage.Position = UDim2.fromOffset(3, 3)
					DeleteButtonImage.ZIndex = 2
					setIcon(DeleteButtonImage, 'x')
					DeleteButtonImage.Parent = DeleteButton
					listenColor(DeleteButtonImage, {'Main/Icons'})
			
					DeleteButton.MouseButton1Click:Connect(function()
						Tooltip.Visible = false
						TextList:Remove(properties.Name)
						table.removeValue(CreatedButtons, Frame)
						stopListeningFont(Button)
						if RenameTextBox then
							stopListeningFont(RenameTextBox)
						end
						for _, v in {Button, EnabledBar, DeleteButton, DeleteButtonImage, RenameTextBox} do
							stopListeningObject(v)
						end
						Button:Destroy()
					end)
				end
			
				if CanRename then
					if typeof(CanRename) == 'function' and not CanRename(properties.Name) then return end
			
					RenameTextBox = Instance.new('TextBox')
					RenameTextBox.Name = 'Rename'
					RenameTextBox.BackgroundTransparency = 1
					RenameTextBox.Size = UDim2.fromOffset(220, 30)
					RenameTextBox.TextSize = 20
					RenameTextBox.TextColor3 = getColor('Text/Primary')
					RenameTextBox.FontFace = getFont('Regular')
					RenameTextBox.ClearTextOnFocus = false
					RenameTextBox.TextXAlignment = Enum.TextXAlignment.Left
					RenameTextBox.Visible = false
					RenameTextBox.ZIndex = 2
					RenameTextBox.Parent = Button
					listenColor(RenameTextBox, {'Text/Primary'})
					listenFont(RenameTextBox, 'Regular')
			
					local function Select()
						Button.TextTransparency = 1
						RenameTextBox.Text = properties.Name
						RenameTextBox.Visible = true
						RenameTextBox:CaptureFocus()
						RenameTextBox.SelectionStart = 0
						RenameTextBox.CursorPosition = #RenameTextBox.Text + 1
						RenameTextBox.FocusLost:Once(function()
							local OldName, NewName = properties.Name, RenameTextBox.Text
							TextList:Remove(OldName)
							TextList:Add(NewName, Enabled)
							RenameTextBox.Visible = false
							Button.Text = NewName
							Button.TextTransparency = 0
							properties.Name = NewName
						end)
					end
			
					if properties.New then
						Select()
					end
			
					Button.MouseButton2Click:Connect(Select)
			
					if InputService.TouchEnabled then
						Button.TouchLongPress:Connect(Select)
					end
				end
			
				Button.MouseButton1Click:Connect(function()
					Enabled = not Enabled
					EnabledBar.BackgroundColor3 = Enabled and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
					if Enabled then
						TextList:Enable(properties.Name)
					else
						TextList:Disable(properties.Name)
					end
				end)
			
				table.insert(CreatedButtons, Button)
			end
			
			if PlusButton then
				PlusButton.MouseButton1Click:Connect(function()
					CreateButton({
						Name = 'new item',
						LayoutOrder = #TextList.List + 1,
						New = true,
						Enabled = true
					})
				end)
			end
			
			function TextList:Find(Val)
				local Index = table.find(TextList.Enabled, Val)
				if Index then
					return TextList.Enabled[Index], Index
				end
			
				return nil
			end
			
			function TextList:Add(Val, Enabled)
				if not table.find(TextList.List, Val) then
					table.insert(TextList.List, Val)
				end
				if Enabled and not table.find(TextList.Enabled, Val) then
					table.insert(TextList.Enabled, Val)
					if properties.Function then
						properties.Function(TextList.Enabled)
					end
					UpdateLabel()
				end
			end
			
			function TextList:Remove(Val)
				local Index = table.find(TextList.List, Val)
				if Index then
					table.remove(TextList.List, Index)
				end
				Index = table.find(TextList.Enabled, Val)
				if Index then
					table.remove(TextList.Enabled, Index)
					if properties.Function then
						properties.Function(TextList.Enabled)
					end
					UpdateLabel()
				end
			end
			
			function TextList:Enable(Val)
				if not table.find(TextList.Enabled, Val) then
					table.insert(TextList.Enabled, Val)
					if properties.Function then
						properties.Function(TextList.Enabled)
					end
					UpdateLabel()
				end
			end
			
			function TextList:Disable(Val)
				local Index = table.find(TextList.Enabled, Val)
				if Index then
					table.remove(TextList.Enabled, Index)
					if properties.Function then
						properties.Function(TextList.Enabled)
					end
					UpdateLabel()
				end
			end
			
			function TextList:Expand()
				Expanded = not Expanded
				if Tween then
					Tween:Cancel()
				end
				if ArrowTween then
					ArrowTween:Cancel()
				end
			
				Tween = TweenService:Create(Children, Info, {Size = UDim2.new(1, 0, 0, Expanded and 240 or 0)})
				ArrowTween = TweenService:Create(Arrow, Info, {Rotation = Expanded and 0 or -90})
			
				if Expanded then
					if #CreatedButtons == 0 then
						for i, v in TextList.List do
							CreateButton({
								Name = v,
								LayoutOrder = i,
								Enabled = TextList:Find(v) ~= nil
							})
						end
					end
					Children.Visible = true
					Corner.CornerRadius = UDim.zero
					Corner.TopLeftRadius = UDim.new(0, 7)
					Corner.TopRightRadius = UDim.new(0, 7)
				else
					Tween.Completed:Once(function(State)
						if State == Enum.PlaybackState.Completed then
							Corner.CornerRadius = UDim.new(0, 7)
							Children.Visible = false
							for _, v in CreatedButtons do
								for _, v2 in v:GetDescendants() do
									stopListeningObject(v2)
								end
								v:Destroy()
							end
							table.clear(CreatedButtons)
						end
					end)
				end
				Tween:Play()
				ArrowTween:Play()
			end
			
			function TextList:Save(data)
				data[subbedName] = {
					Enabled = TextList.Enabled,
					List = TextList.List
				}
			end
			
			function TextList:Load(data)
				for _, v in TextList.Enabled do
					TextList:Remove(v)
				end
				TextList.List = data.List
				TextList.Enabled = data.Enabled
				for _, v in TextList.Enabled do
					TextList:Add(v, true)
				end
				if properties.Function then
					properties.Function(TextList.Enabled)
				end
				UpdateLabel()
			end
			
			function TextList:SetVisible(Visible)
				TextList.Visible = Visible
				Frame.Visible = TextList.Visible
			end
			
			local function MouseEnter()
				if Children.AbsoluteCanvasSize.Y > Children.AbsoluteSize.Y then
					Frame.Parent.ScrollingEnabled = false
				end
			end
			
			local function MouseLeave()
				Frame.Parent.ScrollingEnabled = true
			end
			
			Children.MouseEnter:Connect(MouseEnter)
			Children.MouseLeave:Connect(MouseLeave)
			Arrow.MouseButton1Click:Connect(TextList.Expand)
			Arrow.MouseButton2Click:Connect(TextList.Expand)
			TopBar.MouseButton1Click:Connect(TextList.Expand)
			TopBar.MouseButton2Click:Connect(TextList.Expand)
			
			Components.Options.Delete({
				Parent = Frame,
				Function = function()
					if properties.CanDelete or properties.CanDelete == nil then
						for _, v in CreatedButtons do
							for _, v2 in v:GetDescendants() do
								stopListeningObject(v2)
							end
							v:Destroy()
						end
			
						table.clear(CreatedButtons)
						table.clear(TextList.List)
						table.clear(TextList.Enabled)
			
						if properties.Function then
							properties.Function(TextList.Enabled)
						end
					end
				end
			})
			
			TextList.Object = Frame
			properties.Module.Options[subbedName] = TextList
			
			return TextList
		end,
		ThemesDropdown = function(properties)
			local Dropdown = {
				Value = properties.List[1],
				List = properties.List,
				Visible = if properties.Visible ~= nil then properties.Visible else true,
				Expanded = false
			}
			
			local Name = properties.Name
			local subbedName = Name:gsub(' ', '')
			
			local Frame = Instance.new('Frame')
			Frame.Name = `{subbedName}_ThemesDropdown`
			Frame.BackgroundTransparency = 1
			Frame.Size = UDim2.new(1, -100, 0, 40)
			Frame.LayoutOrder = properties.LayoutOrder
			Frame.Parent = properties.Parent
			
			local Background = Instance.new('Frame')
			Background.Name = 'Background'
			Background.BackgroundColor3 = getColor('Background/Button')
			Background.BorderSizePixel = 0
			Background.Size = UDim2.new(1, -45, 1, 0)
			Background.Parent = Frame
			addCorner(Background, UDim.new(0, 7))
			listenColor(Background, {'Background/Button'})
			
			local TextLabel = Instance.new('TextLabel')
			TextLabel.TextColor3 = getColor('Text/Primary')
			TextLabel.BackgroundTransparency = 1
			TextLabel.Position = UDim2.fromOffset(5, 0)
			TextLabel.Size = UDim2.new(0, 200, 1, 0)
			TextLabel.FontFace = getFont('Regular')
			TextLabel.TextSize = 24
			TextLabel.TextXAlignment = Enum.TextXAlignment.Left
			TextLabel.Text = Name
			TextLabel.Parent = Background
			listenColor(TextLabel, {'Text/Primary'})
			listenFont(TextLabel, 'Regular')
			
			local TopBar = Instance.new('TextButton')
			TopBar.BackgroundColor3 = getColor('Background/Secondary')
			TopBar.Name = 'TopBar'
			TopBar.BorderSizePixel = 0
			TopBar.Size = UDim2.fromOffset(240, 30)
			TopBar.Position = UDim2.fromOffset(310, 5)
			TopBar.AutoButtonColor = false
			TopBar.Text = ''
			TopBar.Parent = Background
			addTooltip(TopBar, properties.Tooltip or properties.Info)
			listenColor(TopBar, {'Background/Secondary', 'Text/Primary'})
			listenFont(TopBar, 'Regular')
			
			local Corner = Instance.new('UICorner')
			Corner.CornerRadius = UDim.new(0, 7)
			Corner.Parent = TopBar
			
			local TopBarLabel = Instance.new('TextLabel')
			TopBarLabel.BackgroundTransparency = 1
			TopBarLabel.Name = 'TopBarLabel'
			TopBarLabel.Size = UDim2.fromScale(1, 1)
			TopBarLabel.Position = UDim2.fromOffset(10, 0)
			TopBarLabel.FontFace = getFont('Regular')
			TopBarLabel.TextColor3 = getColor('Text/Primary')
			TopBarLabel.TextSize = 24
			TopBarLabel.TextXAlignment = Enum.TextXAlignment.Left
			TopBarLabel.Text = Dropdown.Value
			TopBarLabel.Parent = TopBar
			
			local Arrow = Instance.new('TextButton')
			Arrow.Name = 'Arrow'
			Arrow.Size = UDim2.fromOffset(30, 30)
			Arrow.Position = UDim2.new(1, -30, 0, 0)
			Arrow.BackgroundTransparency = 1
			Arrow.Text = ''
			Arrow.Rotation = -90
			Arrow.Parent = TopBar
			addCorner(Arrow, UDim.new(0, 7))
			
			local ArrowImage = Instance.new('ImageLabel')
			ArrowImage.Name = 'Image'
			ArrowImage.Size = UDim2.fromOffset(30, 30)
			ArrowImage.BackgroundTransparency = 1
			setIcon(ArrowImage, 'chevron-down')
			ArrowImage.Parent = Arrow
			
			local Children = Instance.new('ScrollingFrame')
			Children.Name = 'Children'
			Children.Size = UDim2.fromScale(1, 0)
			Children.Position = UDim2.fromScale(0, 1)
			Children.BackgroundColor3 = getColor('Background/Secondary')
			Children.CanvasSize = UDim2.zero
			Children.ScrollBarThickness = 0
			Children.ScrollBarImageTransparency = 1
			Children.HorizontalScrollBarInset = Enum.ScrollBarInset.None
			Children.Active = true
			Children.ZIndex = 2
			Children.Visible = false
			Children.Parent = TopBar
			listenColor(Children, {'Background/Secondary'})
			
			local ChildrenCorner = Instance.new('UICorner')
			ChildrenCorner.CornerRadius = UDim.zero
			ChildrenCorner.BottomLeftRadius = UDim.new(0, 7)
			ChildrenCorner.BottomRightRadius = UDim.new(0, 7)
			ChildrenCorner.Parent = Children
			
			local Padding = Instance.new('UIPadding')
			Padding.PaddingTop = UDim.new(0, 10)
			Padding.PaddingBottom = UDim.new(0, 10)
			Padding.Parent = Children
			
			local Layout = Instance.new('UIListLayout')
			Layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
			Layout.Padding = UDim.new(0, 5)
			Layout.SortOrder = Enum.SortOrder.LayoutOrder
			Layout.Parent = Children
			
			local function GetChildrenHeight()
				return math.min((Layout.AbsoluteContentSize.Y / GuiScale.Scale) + 16, 220)
			end
			
			local function GetContentHeight()
				return (Layout.AbsoluteContentSize.Y / GuiScale.Scale) + 16
			end
			
			Layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
				Children.CanvasSize = UDim2.new(1, 0, 0, GetContentHeight())
			end)
			
			local Info = TweenInfo.new(0.2)
			local Tween, ArrowTween
			local CreatedButtons = {}
			
			function Dropdown:SetValue(Val)
				Dropdown.Value = Val
				TopBarLabel.Text = Val
				if properties.Function then
					properties.Function(Val)
				end
			end
			
			function Dropdown:Remove(Value)
				table.removeValue(self.List, Value)
			end
			
			function Dropdown:Add(Value)
				if not table.find(Dropdown.List, Value) then
					table.insert(self.List, Value)
				end
			end
			
			local PlusButton = Instance.new('TextButton')
			PlusButton.Name = 'Plus'
			PlusButton.BackgroundColor3 = getColor('Background/Button')
			PlusButton.Text = ''
			PlusButton.BorderSizePixel = 0
			PlusButton.Size = UDim2.fromOffset(32, 32)
			PlusButton.AutoButtonColor = false
			PlusButton.LayoutOrder = 69420
			PlusButton.ZIndex = 2
			PlusButton.Parent = Children
			addCorner(PlusButton, UDim.new(0, 7))
			AddHighlight(PlusButton)
			listenColor(PlusButton, {'Background/Button'})
			
			local PlusImage = Instance.new('ImageLabel')
			PlusImage.Name = 'Image'
			PlusImage.BackgroundTransparency = 1
			PlusImage.Size = UDim2.fromOffset(24, 24)
			PlusImage.Position = UDim2.fromOffset(4, 4)
			PlusImage.ZIndex = 2
			setIcon(PlusImage, 'plus')
			PlusImage.Parent = PlusButton
			listenColor(PlusImage, {'Main/Icons'})
			
			PlusButton.MouseButton1Click:Connect(function()
				Dropdown:CreateButton({
					Name = 'new theme',
					New = true,
					CanEdit = true,
					LayoutOrder = #CreatedButtons + 1,
				})
			end)
			
			function Dropdown:CreateButton(properties)
				local Index
				repeat
					Index = table.find(self.List, properties.Name)
					if Index and table.find(self.List, properties.Name, Index + 1) then
						properties.Name ..= ' 2'
					else
						break
					end
				until false
				
				local Button = Instance.new('TextButton')
				Button.Size = UDim2.fromOffset(220, 30)
				Button.BackgroundColor3 = getColor('Background/Button')
				Button.TextColor3 = getColor('Text/Primary')
				Button.FontFace = getFont('Regular')
				Button.TextSize = 20
				Button.Text = properties.Name
				Button.LayoutOrder = properties.LayoutOrder or 0
				Button.ZIndex = 2
				Button.BorderSizePixel = 0
				Button.AutoButtonColor = false
				Button.TextXAlignment = Enum.TextXAlignment.Left
				Button.Parent = Children
				addCorner(Button, UDim.new(0, 7))
				AddHighlight(Button)
				addTooltip(Button, properties.CanEdit and 'Left Click to select.\nRight Click to rename.' or 'Left Click to select.')
				listenColor(Button, {'Background/Button', 'Text/Primary'})
				listenFont(Button, 'Regular')
			
				local Padding = Instance.new('UIPadding')
				Padding.PaddingLeft = UDim.new(0, 5)
				Padding.Parent = Button
			
				if properties.CanEdit then
					local Delete = Instance.new('TextButton')
					Delete.Name = 'Delete'
					Delete.BackgroundTransparency = 1
					Delete.Size = UDim2.fromOffset(30, 30)
					Delete.Position = UDim2.new(1, -30, 0, 0)
					Delete.ZIndex = 2
					Delete.Text = ''
					Delete.Parent = Button
			
					local Image = Instance.new('ImageLabel')
					Image.Name = 'Image'
					Image.BackgroundTransparency = 1
					Image.Size = UDim2.fromOffset(24, 24)
					Image.Position = UDim2.fromOffset(3, 3)
					Image.ZIndex = 2
					setIcon(Image, 'x')
					Image.Parent = Delete
					listenColor(Image, {'Main/Icons'})
			
					local RenameTextBox = Instance.new('TextBox')
					RenameTextBox.Name = 'Rename'
					RenameTextBox.BackgroundTransparency = 1
					RenameTextBox.Size = UDim2.fromOffset(215, 30)
					RenameTextBox.Position = UDim2.fromOffset(0, 0)
					RenameTextBox.TextSize = 20
					RenameTextBox.TextColor3 = getColor('Text/Primary')
					RenameTextBox.FontFace = getFont('Regular')
					RenameTextBox.ClearTextOnFocus = false
					RenameTextBox.TextXAlignment = Enum.TextXAlignment.Left
					RenameTextBox.Visible = false
					RenameTextBox.ZIndex = 2
					RenameTextBox.Parent = Button
					listenColor(RenameTextBox, {'Text/Primary'})
					listenFont(RenameTextBox, 'Regular')
			
					Delete.MouseButton1Click:Connect(function()
						Tooltip.Visible = false
						Dropdown:Remove(properties.Name)
						table.removeValue(CreatedButtons, Button)
						for _, v in {Button, Delete, Image, RenameTextBox} do
							stopListeningObject(v)
							stopListeningFont(v)
						end
						Button:Destroy()
						TidalWave.Themes[properties.Name] = nil
						Dropdown:SetValue('TidalWave')
					end)
			
					local function Select()
						Button.TextTransparency = 1
						RenameTextBox.Text = properties.Name
						RenameTextBox.Visible = true
						RenameTextBox:CaptureFocus()
						RenameTextBox.SelectionStart = 0
						RenameTextBox.CursorPosition = #RenameTextBox.Text + 1
						RenameTextBox.FocusLost:Once(function()
							local OldName, NewName = properties.Name, RenameTextBox.Text
							Dropdown:Remove(OldName)
							Dropdown:Add(NewName)
							Dropdown:SetValue(NewName)
							RenameTextBox.Visible = false
							Button.Text = NewName
							Button.TextTransparency = 0
							properties.Name = NewName
						end)
					end
			
					if properties.New then
						Select()
					else
						Dropdown:Add(properties.Name)
					end
			
					Button.MouseButton2Click:Connect(Select)
					if InputService.TouchEnabled then
						Button.TouchLongPress:Connect(Select)
					end
				end
			
				Button.MouseButton1Click:Connect(function()
					Dropdown:SetValue(properties.Name)
				end)
			
				table.insert(CreatedButtons, Button)
			end
			
			function Dropdown:Expand()
				self.Expanded = not self.Expanded
			
				if Tween then
					Tween:Cancel()
				end
				if ArrowTween then
					ArrowTween:Cancel()
				end
				
				ArrowTween = TweenService:Create(Arrow, Info, {Rotation = self.Expanded and 0 or -90})
			
				if self.Expanded then
					if #CreatedButtons == 0 then
						for i, v in Dropdown.List do
							Dropdown:CreateButton({
								Name = v,
								CanEdit = not BuiltInThemes[v],
								LayoutOrder = i,
							})
						end
					end
			
					Tween = TweenService:Create(Children, Info, {Size = UDim2.new(1, 0, 0, GetChildrenHeight())})
					Children.Visible = true
					Corner.CornerRadius = UDim.zero
					Corner.TopLeftRadius = UDim.new(0, 7)
					Corner.TopRightRadius = UDim.new(0, 7)
				else
					Tween = TweenService:Create(Children, Info, {Size = UDim2.new(1, 0, 0, 0)})
					Tween.Completed:Once(function(State)
						if State == Enum.PlaybackState.Completed then
							Corner.CornerRadius = UDim.new(0, 7)
							Children.Visible = false
							for _, v in CreatedButtons do
								for _, v2 in v:GetDescendants() do
									stopListeningObject(v2)
								end
								v:Destroy()
							end
							table.clear(CreatedButtons)
						end
					end)
				end
			
				Tween:Play()
				ArrowTween:Play()
			end
			
			function Dropdown:Save(data)
				data[subbedName] = {
					List = self.List,
					Value = self.Value
				}
			end
			
			function Dropdown:Load(data)
				self.List = data.List
				Dropdown:SetValue(data.Value)
				if self.Expanded then
					for _, v in CreatedButtons do
						for _, v2 in v:GetDescendants() do
							stopListeningObject(v2)
						end
						v:Destroy()
					end
					table.clear(CreatedButtons)
					for i, v in Dropdown.List do
						Dropdown:CreateButton({
							Name = v,
							CanDelete = not BuiltInThemes[v],
							LayoutOrder = i,
						})
					end
				end
			end
			
			function Dropdown:SetVisible(Visible)
				Dropdown.Visible = Visible
				Frame.Visible = Dropdown.Visible
			end
			
			local function Expand()
				Dropdown:Expand()
			end
			
			Arrow.MouseButton1Click:Connect(Expand)
			Arrow.MouseButton2Click:Connect(Expand)
			TopBar.MouseButton1Click:Connect(Expand)
			TopBar.MouseButton2Click:Connect(Expand)
			
			Components.Options.Reset({
				Parent = Frame,
				Function = function()
					Dropdown:SetValue('TidalWave')
				end
			})
			
			Dropdown.Object = Frame
			
			GuiMenu.Options[subbedName] = Dropdown
			
			return Dropdown
		end,
		Toggle = function(properties)
			local Toggle = {
				Name = properties.Name,
				Enabled = false,
				Visible = if properties.Visible ~= nil then properties.Visible else true
			}
			Maid:Add(Toggle)
			Maid:AddInstance(Toggle)
			
			local BindedOptions = {}
			local SubbedName = properties.Name:gsub(' ', '')
			local RequiresRestart = properties.Restart == true
			local Module = properties.Module
			
			local Frame = Instance.new('Frame')
			Frame.Name = `{properties.Module.Name}_{SubbedName}_Toggle`
			Frame.BackgroundTransparency = 1
			Frame.Size = UDim2.new(1, -100, 0, 40)
			Frame.LayoutOrder = properties.LayoutOrder
			Frame.Visible = Toggle.Visible
			Frame.Parent = properties.Parent
			
			local Button = Instance.new('TextButton')
			Button.Name = 'Button'
			Button.BackgroundColor3 = getColor('Background/Button')
			Button.TextXAlignment = Enum.TextXAlignment.Left
			Button.Size = UDim2.new(1, -45, 0, 40)
			Button.TextColor3 = getColor('Text/Primary')
			Button.TextSize = 24
			Button.FontFace = getFont('Regular')
			Button.Text = ` {properties.Name}`
			Button.AutoButtonColor = false
			Button.Parent = Frame
			addCorner(Button, UDim.new(0, 7))
			addTooltip(Button, properties.Tooltip or properties.Info)
			AddHighlight(Button)
			listenColor(Button, {'Background/Button', 'Background/ButtonHover', 'Text/ModuleEnabled', 'Text/Primary'}, function()
				Button.BackgroundColor3 = (Button.GuiState == Enum.GuiState.Hover or searchMatches[Frame]) and getColor('Background/ButtonHover') or getColor('Background/Button')
				Button.TextColor3 = Toggle.Enabled and getColor('Text/ModuleEnabled') or getColor('Text/Primary')
			end)
			listenFont(Button, 'Regular')
			
			local EnabledBar = Instance.new('Frame')
			EnabledBar.Name = 'Enabled'
			EnabledBar.BackgroundColor3 = getColor('Main/DisabledBar')
			EnabledBar.Size = UDim2.new(0, 3, 1, -6)
			EnabledBar.Position = UDim2.new(1, -9, 0, 3)
			EnabledBar.BorderSizePixel = 0
			EnabledBar.Parent = Button
			listenColor(EnabledBar, {'Main/EnabledBar', 'Main/DisabledBar'}, function()
				EnabledBar.BackgroundColor3 = Toggle.Enabled and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
			end)
			
			Components.Options.Reset({
				Parent = Frame,
				Function = function()
					if Toggle.Enabled ~= (properties.Default or false) then
						Toggle:Toggle()
					end
				end
			})
			
			function Toggle:Toggle()
				self.Enabled = not self.Enabled
				EnabledBar.BackgroundColor3 = self.Enabled and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
				Button.TextColor3 = self.Enabled and getColor('Text/ModuleEnabled') or getColor('Text/Primary')
				for _, Object in BindedOptions do
					Object:SetVisible(self.Enabled and self.Visible)
				end
			
				if self.Enabled then
					if properties.Enabled then
						task.spawn(properties.Enabled)
					end
				else
					self:DisconnectAll()
					self:ClearInstances()
				end
			
				if properties.Function then
					task.spawn(properties.Function, self.Enabled)
				end
			
				if RequiresRestart then
					Module:Restart()
				end
			end
			
			function Toggle:Enable()
				if not self.Enabled then
					self:Toggle()
				end
			end
			
			function Toggle:Disable()
				if self.Enabled then
					self:Toggle()
				end
			end
			
			function Toggle:Restart()
				if self.Enabled then
					self:Toggle()
					self:Toggle()
				end
			end
			
			function Toggle:Show(bool)
				Frame.Visible = if bool ~= nil then bool else self.Visible
				for _, Object in BindedOptions do
					Object:SetVisible(self.Enabled and self.Visible)
				end
			end
			
			function Toggle:Hide()
				Frame.Visible = false
				for _, Object in BindedOptions do
					Object:Hide()
				end
			end
			
			function Toggle:SetVisible(Visible)
				self.Visible = Visible or false
				Frame.Visible = self.Visible
				for _, Object in BindedOptions do
					Object:SetVisible(self.Enabled and self.Visible)
				end
			end
			
			function Toggle:Save(data)
				data[SubbedName] = {
					Enabled = self.Enabled
				}
			end
			
			function Toggle:Load(data)
				if self.Enabled ~= data.Enabled and data.Enabled ~= nil then
					self:Toggle()
				end
			end
			
			Button.MouseButton1Click:Connect(function()
				local MouseLocation = InputService:GetMouseLocation()
				if guiCheck(Button, MouseLocation.X, MouseLocation.Y) then
					Toggle:Toggle()
				end
			end)
			
			for i, v in Components.Options do
				Toggle[`Create{i}`] = function(_, ComponentProperties)
					ComponentProperties.Parent = properties.Parent
					ComponentProperties.LayoutOrder = table.len(properties.Module.Options) + table.len(properties.Module.Keybinds)
					ComponentProperties.Visible = Toggle.Enabled and Toggle.Visible
					ComponentProperties.Module = properties.Module
			
					local Component = v(ComponentProperties)
					local ComponentName = ComponentProperties.Name:gsub(' ', '')
			
					BindedOptions[ComponentName] = {
						SetVisible = function(_, Visible)
							Component:SetVisible(Visible)
						end,
						Hide = function()
							if Component.Hide then
								Component:Hide()
							else
								Component.Object.Visible = false
							end
						end,
						Object = Component.Object,
					}
			
					return Component
				end
			end
			
			Toggle.Object = Frame
			
			properties.Module.Options[SubbedName] = Toggle
			
			if properties.Default then
				Toggle:Toggle()
			end
			
			return Toggle
		end,
		TransparencySlider = function(properties)
			properties.Min = 0
			properties.Max = 1
			properties.Decimal = 100
			
			if not properties.Default then
				properties.Default = 0
			end
			
			return Components.Options.Slider(properties)
		end,
	},
	Other = {
		FriendButton = function(properties)
			local Frame = Instance.new('Frame')
			Frame.Name = `{properties.Name}Button`
			Frame.BackgroundTransparency = 1
			Frame.Size = UDim2.new(1, -100, 0, 40)
			Frame.LayoutOrder = properties.LayoutOrder or table.len(FriendsMenu.Options)
			Frame.Parent = FriendsMenu.Children
			
			local Background = Instance.new('Frame')
			Background.BackgroundColor3 = getColor('Background/Button')
			Background.Size = UDim2.new(1, -45, 0, 40)
			Background.BorderSizePixel = 0
			Background.Parent = Frame
			addCorner(Background, UDim.new(0, 7))
			listenColor(Background, {'Background/Button'})
			
			local NameLabel = Instance.new('TextButton')
			NameLabel.BackgroundTransparency = 1
			NameLabel.Size = UDim2.fromOffset(400, 40)
			NameLabel.Position = UDim2.fromOffset(5, 0)
			NameLabel.TextXAlignment = Enum.TextXAlignment.Left
			NameLabel.Text = properties.Name
			NameLabel.TextSize = 24
			NameLabel.TextColor3 = getColor('Text/Primary')
			NameLabel.FontFace = getFont('Regular')
			NameLabel.AutoButtonColor = false
			NameLabel.Parent = Background
			AddHighlight(NameLabel)
			listenColor(NameLabel, {'Text/Primary'})
			listenFont(NameLabel, 'Regular')
			
			local Enabled = if properties.Enabled ~= nil then properties.Enabled else true
			
			local EnabledBar = Instance.new('Frame')
			EnabledBar.Name = 'Enabled'
			EnabledBar.BackgroundColor3 = Enabled and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
			EnabledBar.Size = UDim2.new(0, 2, 1, -6)
			EnabledBar.Position = UDim2.new(1, -8, 0, 3)
			EnabledBar.BorderSizePixel = 0
			EnabledBar.Parent = Background
			listenColor(EnabledBar, {'Main/EnabledBar', 'Main/DisabledBar'}, function()
				EnabledBar.BackgroundColor3 = Enabled and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
			end)
			
			local RenameTextBox = Instance.new('TextBox')
			RenameTextBox.Name = 'Rename'
			RenameTextBox.BackgroundTransparency = 1
			RenameTextBox.Size = UDim2.fromOffset(200, 40)
			RenameTextBox.TextSize = 24
			RenameTextBox.TextColor3 = getColor('Text/Primary')
			RenameTextBox.FontFace = getFont('Regular')
			RenameTextBox.ClearTextOnFocus = false
			RenameTextBox.TextXAlignment = Enum.TextXAlignment.Left
			RenameTextBox.Visible = false
			RenameTextBox.Parent = NameLabel
			listenColor(RenameTextBox, {'Text/Primary'})
			listenFont(RenameTextBox, 'Regular')
			
			local DeleteButton = Instance.new('TextButton')
			DeleteButton.Name = 'Delete'
			DeleteButton.BackgroundColor3 = getColor('Background/Button')
			DeleteButton.Text = ''
			DeleteButton.BorderSizePixel = 0
			DeleteButton.Size = UDim2.fromOffset(40, 40)
			DeleteButton.Position = UDim2.new(1, -40, 0, 0)
			DeleteButton.AutoButtonColor = false
			DeleteButton.Parent = Frame
			addCorner(DeleteButton, UDim.new(0, 7))
			AddHighlight(DeleteButton)
			addTooltip(DeleteButton, 'Click to remove friend')
			listenColor(DeleteButton, {'Background/Button'})
			
			local DeleteButtonImage = Instance.new('ImageLabel')
			DeleteButtonImage.Name = 'Image'
			DeleteButtonImage.BackgroundTransparency = 1
			DeleteButtonImage.Size = UDim2.fromOffset(24, 24)
			DeleteButtonImage.Position = UDim2.fromOffset(8, 8)
			setIcon(DeleteButtonImage, 'x')
			DeleteButtonImage.Parent = DeleteButton
			listenColor(DeleteButtonImage, {'Main/Icons'})
			
			local Rename = Instance.new('TextButton')
			Rename.Name = 'Rename'
			Rename.BackgroundColor3 = getColor('Background/Secondary')
			Rename.Text = 'Rename'
			Rename.BorderSizePixel = 0
			Rename.Size = UDim2.fromOffset(100, 30)
			Rename.Position = UDim2.new(1, -105, 0, 5)
			Rename.TextColor3 = getColor('Text/Primary')
			Rename.TextSize = 24
			Rename.FontFace = getFont('Regular')
			Rename.AutoButtonColor = false
			Rename.Parent = Background
			addCorner(Rename, UDim.new(0, 7))
			AddHighlight(Rename, 'Background/Secondary')
			listenColor(Rename, {'Background/Secondary', 'Text/Primary'})
			listenFont(Rename, 'Regular')
			
			local function Select()
				NameLabel.TextTransparency = 1
				RenameTextBox.Text = properties.Name
				RenameTextBox.Visible = true
				RenameTextBox:CaptureFocus()
				RenameTextBox.SelectionStart = 0
				RenameTextBox.CursorPosition = #RenameTextBox.Text + 1
				RenameTextBox.FocusLost:Once(function()
					properties.Name = RenameTextBox.Text
					TidalWave.Friends[properties.Name] = Enabled
					RenameTextBox.Visible = false
					NameLabel.Text = properties.Name
					NameLabel.TextTransparency = 0
				end)
			end
			
			if properties.New then
				Select()
			end
			
			NameLabel.MouseButton1Click:Connect(function()
				Enabled = not Enabled
				EnabledBar.BackgroundColor3 = Enabled and getColor('Main/EnabledBar') or getColor('Main/DisabledBar')
				TidalWave.Friends[properties.Name] = Enabled
			end)
			
			Rename.MouseButton1Click:Connect(function()
				Select()
			end)
			
			DeleteButton.MouseButton1Click:Connect(function()
				Tooltip.Visible = false
				TidalWave.Friends[properties.Name] = nil
				for _, v in {Frame, Background, NameLabel, EnabledBar, RenameTextBox, DeleteButton, DeleteButtonImage, Rename} do
					stopListeningObject(v)
				end
				Frame:Destroy()
			end)
		end,
		HudLabel = function(properties)
			local Option, TextSize, OutlineThickness, Font, TextColor
			local Background, BackgroundColor, BackgroundTransparency
			local Outline, OutlineColor, OutlineTransparency
			local CornerRadius, CornerMode, TopLeftRadius, TopRightRadius, BottomLeftRadius, BottomRightRadius
			local SizeX, SizeY
			
			local label = Instance.new('TextLabel')
			label.Name = properties.Name
			label.BorderSizePixel = 0
			label.Position = UDim2.fromOffset(0, 60)
			label.Text = properties.Text
			label.Visible = false
			
			local corner = Instance.new('UICorner')
			
			local outline = Instance.new('UIStroke')
			outline.BorderStrokePosition = Enum.BorderStrokePosition.Inner
			outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			
			local function updateLabel()
				if TextSize and TextColor and Background and BackgroundColor and BackgroundTransparency and Font then
					label.TextSize = TextSize.Value
					label.TextColor3 = TextColor.Color
					label.BackgroundTransparency = Background.Enabled and BackgroundTransparency.Value or 1
					label.BackgroundColor3 = BackgroundColor.Color
					label.FontFace = Font.Value
				end
			end
			
			local function updateLabelSize()
				label.Size = UDim2.fromOffset(SizeX.Value, SizeY.Value)
			end
			
			local function updateOutline()
				outline.Transparency = Outline.Enabled and OutlineTransparency.Value or 1
				outline.Color = OutlineColor.Color
				outline.Thickness = OutlineThickness.Value
			end
			
			local function updateCorner()
				if CornerMode.Value == 'Single' then
					corner.CornerRadius = UDim.new(0, CornerRadius.Value)
				else
					corner.CornerRadius = UDim.zero
					corner.TopLeftRadius = UDim.new(0, TopLeftRadius.Value)
					corner.TopRightRadius = UDim.new(0, TopRightRadius.Value)
					corner.BottomLeftRadius = UDim.new(0, BottomLeftRadius.Value)
					corner.BottomRightRadius = UDim.new(0, BottomRightRadius.Value)
				end
			end
			
			Option = HudMenu:CreateOption({
				Name = properties.Name,
				Enabled = properties.Enabled,
				Function = function(enabled)
					label.Visible = enabled
					if properties.Function then
						properties.Function(enabled)
					end
				end,
			})
			
			TextSize = Option:CreateSlider({
				Name = 'Text Size',
				Default = 16,
				Min = 8,
				Max = 32,
				Clamp = {1, 100},
				Function = updateLabel,
			})
			
			TextColor = Option:CreateColorPicker({
				Name = 'Text Color',
				Function = updateLabel,
			})
			
			Background = Option:CreateToggle({
				Name = 'Background',
				Tooltip = 'Toggles the background.',
				Default = true,
				Function = updateLabel,
			})
			
			BackgroundColor = Background:CreateColorPicker({
				Name = 'Background Color',
				Default = Color3.Black,
				Function = updateLabel,
			})
			
			BackgroundTransparency = Background:CreateTransparencySlider({
				Name = 'Background Transparency',
				Default = 0.5,
				Function = updateLabel,
			})
			
			Outline = Option:CreateToggle({
				Name = 'Outline',
				Tooltip = 'Toggles the outline.',
			})
			
			OutlineColor = Outline:CreateColorPicker({
				Name = 'Outline Color',
				Default = Color3.Black,
				Function = updateOutline,
			})
			
			OutlineTransparency = Outline:CreateTransparencySlider({
				Name = 'Outline Transparency',
				Function = updateOutline
			})
			
			OutlineThickness = Outline:CreateSlider({
				Name = 'Outline Thickness',
				Default = 1,
				Min = 0,
				Max = 5,
				Function = updateOutline,
			})
			
			Font = Option:CreateFont({
				Name = 'Font',
				Function = updateLabel,
			})
			
			CornerMode = Option:CreateDropdown({
				Name = 'Corner Mode',
				List = {'Single', 'Specific'},
				Function = updateCorner
			})
			
			local function createRadiusSlider(name, bind)
				local subbedName = name:gsub(' ', '')
				return CornerMode:BindSliderTo(bind, {
					Name = name,
					Default = 5,
					Min = 0,
					Max = 25,
					Function = function(val)
						corner[subbedName] = UDim.new(0, val)
					end
				})
			end
			
			CornerRadius = createRadiusSlider('Corner Radius', 'Single')
			TopLeftRadius = createRadiusSlider('Top Left Radius', 'Specific')
			TopRightRadius = createRadiusSlider('Top Right Radius', 'Specific')
			BottomLeftRadius = createRadiusSlider('Bottom Left Radius', 'Specific')
			BottomRightRadius = createRadiusSlider('Bottom Right Radius', 'Specific')
			
			SizeX = Option:CreateSlider({
				Name = 'X Size',
				Default = properties.SizeX or 90,
				Min = 50,
				Max = 150,
				Function = updateLabelSize
			})
			
			SizeY = Option:CreateSlider({
				Name = 'Y Size',
				Default = properties.SizeY or 24,
				Min = 20,
				Max = 60,
				Function = updateLabelSize
			})
			
			updateLabel()
			updateLabelSize()
			updateOutline()
			updateCorner()
			
			label.Parent = HudFolder
			corner.Parent = label
			outline.Parent = label
			Option.Label = label
			
			return Option
		end,
		MobileButton = function(properties)
			local Button = Instance.new('TextButton')
			Button.BackgroundColor3, Button.BackgroundTransparency = getColor('Background/MobileButton')
			Button.BorderSizePixel = 0
			Button.Size = properties.Size or UDim2.fromOffset(40, 40)
			Button.Position = properties.Position or UDim2.fromOffset(5, GuiService:GetGuiInset().Y)
			Button.Text = properties.Name or ''
			Button.TextColor3 = getColor('Text/Primary')
			Button.FontFace = getFont('Regular')
			Button.TextScaled = true
			listenColor(Button, {'Text/Primary', 'Background/MobileButton'})
			listenFont(Button, 'Regular')
			addCorner(Button, UDim.new(1, 0))
			
			if properties.Image then
				local Image = Instance.new('ImageLabel')
				Image.BackgroundTransparency = 1
				Image.Size = Button.Size - UDim2.fromOffset(8, 8)
				Image.Position = UDim2.fromOffset(4, 4)
				Image.Image = properties.Image
				Image.Parent = Button
			else
				local TextSizeConstraint = Instance.new('UITextSizeConstraint')
				TextSizeConstraint.MaxTextSize = 16
				TextSizeConstraint.Parent = Button
			end
			
			Button.Parent = MobileButtonHolder
			
			if properties.Function then
				Button.MouseButton1Click:Connect(properties.Function)
			end
			
			local Pressed = false
			Button.MouseButton1Down:Connect(function()
				Pressed = true
				if properties.Pressed then
					properties.Pressed()
				end
			end)
			
			if properties.Released then
				Button.MouseButton1Up:Connect(function()
					if Pressed then
						Pressed = false
						properties.Released()
					end
				end)
			
				Button.MouseLeave:Connect(function()
					if Pressed then
						Pressed = false
						properties.Released()
					end
				end)
			end
			
			return Button
		end,
		ProfileButton = function(properties)
			local Frame = Instance.new('Frame')
			Frame.Name = `{properties.Name}Button`
			Frame.BackgroundTransparency = 1
			Frame.Size = UDim2.new(1, -100, 0, 40)
			Frame.LayoutOrder = properties.LayoutOrder or #TidalWave.Profiles
			Frame.Parent = ProfilesMenu.Children
			
			local Background = Instance.new('Frame')
			Background.BackgroundColor3 = getColor('Background/Button')
			Background.Size = UDim2.new(1, -45, 0, 40)
			Background.BorderSizePixel = 0
			Background.Parent = Frame
			addCorner(Background, UDim.new(0, 7))
			listenColor(Background, {'Background/Button'})
			
			local NameLabel = Instance.new('TextButton')
			NameLabel.BackgroundTransparency = 1
			NameLabel.Size = UDim2.fromOffset(400, 40)
			NameLabel.Position = UDim2.fromOffset(5, 0)
			NameLabel.TextXAlignment = Enum.TextXAlignment.Left
			NameLabel.Text = properties.Name
			NameLabel.TextSize = 24
			NameLabel.TextColor3 = getColor('Text/Primary')
			NameLabel.FontFace = getFont('Regular')
			NameLabel.AutoButtonColor = false
			NameLabel.Parent = Background
			listenColor(NameLabel, {'Text/Primary'})
			listenFont(NameLabel, 'Regular')
			
			local RenameTextBox = Instance.new('TextBox')
			RenameTextBox.Name = 'Rename'
			RenameTextBox.BackgroundTransparency = 1
			RenameTextBox.Size = UDim2.fromOffset(200, 40)
			RenameTextBox.TextSize = 24
			RenameTextBox.TextColor3 = getColor('Text/Primary')
			RenameTextBox.FontFace = getFont('Regular')
			RenameTextBox.ClearTextOnFocus = false
			RenameTextBox.TextXAlignment = Enum.TextXAlignment.Left
			RenameTextBox.Visible = false
			RenameTextBox.Parent = NameLabel
			listenColor(RenameTextBox, {'Text/Primary'})
			listenFont(RenameTextBox, 'Regular')
			
			local DeleteButton = Instance.new('TextButton')
			DeleteButton.Name = 'Delete'
			DeleteButton.BackgroundColor3 = getColor('Background/Button')
			DeleteButton.Text = ''
			DeleteButton.BorderSizePixel = 0
			DeleteButton.Size = UDim2.fromOffset(40, 40)
			DeleteButton.Position = UDim2.new(1, -40, 0, 0)
			DeleteButton.AutoButtonColor = false
			DeleteButton.Parent = Frame
			addCorner(DeleteButton, UDim.new(0, 7))
			AddHighlight(DeleteButton)
			addTooltip(DeleteButton, 'Click to delete the profile')
			listenColor(DeleteButton, {'Background/Button'})
			
			local DeleteButtonImage = Instance.new('ImageLabel')
			DeleteButtonImage.Name = 'Image'
			DeleteButtonImage.BackgroundTransparency = 1
			DeleteButtonImage.Size = UDim2.fromOffset(24, 24)
			DeleteButtonImage.Position = UDim2.fromOffset(8, 8)
			setIcon(DeleteButtonImage, 'x')
			DeleteButtonImage.Parent = DeleteButton
			listenColor(DeleteButtonImage, {'Main/Icons'})
			
			local Load = Instance.new('TextButton')
			Load.Name = 'Load'
			Load.BackgroundColor3 = getColor('Background/Secondary')
			Load.Text = 'Load'
			Load.BorderSizePixel = 0
			Load.Size = UDim2.fromOffset(100, 30)
			Load.Position = UDim2.new(1, -105, 0, 5)
			Load.TextColor3 = getColor('Text/Primary')
			Load.TextSize = 24
			Load.FontFace = getFont('Regular')
			Load.AutoButtonColor = false
			Load.Parent = Background
			addCorner(Load, UDim.new(0, 7))
			AddHighlight(Load, 'Background/Secondary')
			listenColor(Load, {'Background/Secondary', 'Text/Primary'}, function()
				Load.BackgroundColor3 = Load.GuiState == Enum.GuiState.Hover and getColor('Background/ButtonHover') or getColor('Background/Secondary')
				Load.TextColor3 = getColor('Text/Primary')
			end)
			listenFont(Load, 'Regular')
			
			local Save = Instance.new('TextButton')
			Save.Name = 'Save'
			Save.BackgroundColor3 = getColor('Background/Secondary')
			Save.Text = 'Save'
			Save.BorderSizePixel = 0
			Save.Size = UDim2.fromOffset(100, 30)
			Save.Position = UDim2.new(1, -210, 0, 5)
			Save.TextColor3 = getColor('Text/Primary')
			Save.TextSize = 24
			Save.FontFace = getFont('Regular')
			Save.AutoButtonColor = false
			Save.Parent = Background
			addCorner(Save, UDim.new(0, 7))
			AddHighlight(Save, 'Background/Secondary')
			listenColor(Save, {'Background/Secondary', 'Text/Primary'})
			listenFont(Save, 'Regular')
			
			local Copy = Instance.new('TextButton')
			Copy.Name = 'Copy'
			Copy.BackgroundColor3 = getColor('Background/Secondary')
			Copy.Text = 'Copy'
			Copy.BorderSizePixel = 0
			Copy.Size = UDim2.fromOffset(100, 30)
			Copy.Position = UDim2.new(1, -315, 0, 5)
			Copy.TextColor3 = getColor('Text/Primary')
			Copy.TextSize = 24
			Copy.FontFace = getFont('Regular')
			Copy.AutoButtonColor = false
			Copy.Parent = Background
			addCorner(Copy, UDim.new(0, 7))
			AddHighlight(Copy, 'Background/Secondary')
			addTooltip(Copy, 'Copies the Config to your clipboard.')
			listenColor(Copy, {'Background/Secondary', 'Text/Primary'})
			listenFont(Copy, 'Regular')
			
			local function Select()
				NameLabel.TextTransparency = 1
				RenameTextBox.Text = properties.Name
				RenameTextBox.Visible = true
				RenameTextBox:CaptureFocus()
				RenameTextBox.SelectionStart = 0
				RenameTextBox.CursorPosition = #RenameTextBox.Text + 1
				RenameTextBox.FocusLost:Once(function()
					local Text
					if table.find(TidalWave.Profiles, RenameTextBox.Text) then
						Text = RenameTextBox.Text .. ' 2'
					else
						Text = RenameTextBox.Text
					end
			
					table.insert(TidalWave.Profiles, Text)
					TidalWave:Save(Text)
			
					local Path = `TidalWave/Profiles/{properties.Name}{game.PlaceId}.json`
					if delfile and isfile and isfile(Path) then
						delfile(Path)
					end
			
					local Index = table.find(TidalWave.Profiles, properties.Name)
					if Index then
						table.remove(TidalWave.Profiles, Index)
					end
			
					RenameTextBox.Visible = false
					NameLabel.Text = Text
					NameLabel.TextTransparency = 0
					properties.Name = Text
				end)
			end
			
			if properties.New then
				Select()
			elseif properties.Imported then
				local Text
				if table.find(TidalWave.Profiles, properties.Name) then
					Text = properties.Name .. ' 2'
				else
					Text = properties.Name
				end
			
				table.insert(TidalWave.Profiles, Text)
				TidalWave:Save(Text, properties.Imported)
			end
			
			local LastClick = 0
			
			NameLabel.MouseButton1Click:Connect(function()
				if os.clock() - LastClick <= 0.5 then
					Select()
					LastClick = 0
				else
					LastClick = os.clock()
				end
			end)
			
			Save.MouseButton1Click:Connect(function()
				TidalWave:Save(properties.Name)
			end)
			
			Load.MouseButton1Click:Connect(function()
				TidalWave:Load(properties.Name)
			end)
			
			Copy.MouseButton1Click:Connect(function()
				local Path = `TidalWave/Profiles/{properties.Name}{game.PlaceId}.json`
				if isfile and isfile(Path) then
					setclipboard(readfile(Path))
				end
			end)
			
			DeleteButton.MouseButton1Click:Connect(function()
				if not delfile then NotifyPoopSploit('delfile'); return end
				local Path = `TidalWave/Profiles/{properties.Name}{game.PlaceId}.json`
				Tooltip.Visible = false
				if isfile then
					if isfile(Path) then
						delfile(Path)
					end
				else
					pcall(delfile, Path)
				end
				table.removeValue(TidalWave.Profiles, properties.Name)
				for _, v in {Frame, Background, NameLabel, RenameTextBox, DeleteButton, DeleteButtonImage, Load, Save} do
					stopListeningObject(v)
					stopListeningFont(v)
				end
				Frame:Destroy()
			end)
		end,
		Search = function(properties)
			local searchBox = Instance.new('TextBox')
			searchBox.Text = ''
			searchBox.Name = 'Search'
			searchBox.LayoutOrder = #TopBar:GetChildren()
			searchBox.Size = UDim2.fromOffset(160, 36)
			searchBox.BackgroundColor3 = getColor('Background/Button')
			searchBox.BackgroundTransparency = 0.25
			searchBox.BorderSizePixel = 0
			searchBox.TextColor3 = getColor('Text/Primary')
			searchBox.FontFace = getFont('Regular')
			searchBox.TextSize = 24
			searchBox.TextXAlignment = Enum.TextXAlignment.Left
			searchBox.ClearTextOnFocus = false
			searchBox.PlaceholderText = 'Search'
			searchBox.PlaceholderColor3 = getColor('Text/Placeholder')
			searchBox.ClipsDescendants = true
			searchBox.Parent = TopBar
			addCorner(searchBox, UDim.new(0, 9))
			listenColor(searchBox, {'Background/Button', 'Text/Primary', 'Text/Placeholder'})
			listenFont(searchBox, 'Regular')
			TopBar.Size += UDim2.fromOffset(168, 0)
			
			local padding = Instance.new('UIPadding')
			padding.PaddingLeft = UDim.new(0, 8)
			padding.Parent = searchBox
			
			local icon = Instance.new('ImageLabel')
			icon.Name = 'SearchIcon'
			icon.BackgroundTransparency = 1
			icon.Size = UDim2.fromOffset(24, 24)
			icon.Position = UDim2.new(1, -32, 0, 6)
			setIcon(icon, 'search')
			icon.Parent = searchBox
			
			local function getButtons()
				local buttons = {}
				for _, module in TidalWave.Modules do
					table.insert(buttons, module.Object)
				end
				for _, button in TidalWave.Buttons do
					table.insert(buttons, button.Object)
				end
				return buttons
			end
			
			local function scrollTo(button)
				local scrollingFrame = button.Parent
				local minPosition = scrollingFrame.AbsolutePosition.Y + button.AbsoluteSize.Y
				local maxPosition = scrollingFrame.AbsolutePosition.Y - button.AbsoluteSize.Y
				if button.AbsolutePosition.Y < minPosition then
					local Diff = minPosition - button.AbsolutePosition.Y
					scrollingFrame.CanvasPosition -= Vector2.new(0, Diff)
				elseif button.AbsolutePosition.Y > maxPosition then
					local Diff = button.AbsolutePosition.Y - maxPosition
					scrollingFrame.CanvasPosition += Vector2.new(0, Diff)
				end
			end
			
			local function highlightButton(button)
				button.BackgroundColor3 = getColor('Background/ButtonHover')
				searchMatches[button] = true
			end
			
			local function clearHighlights()
				for Button in searchMatches do
					Button.BackgroundColor3 = getColor('Background/Button')
				end
				table.clear(searchMatches)
			end
			
			local function search()
				local query = searchBox.Text:lower():gsub(' ', '')
				if not query:match('%w+') then
					clearHighlights()
					return
				end
			
				local children = getButtons()
				local subMatches = {}
				local matches = {}
				
				local wasExact = false
				local wasSubMatchFound = false
			
				for _, button in children do
					local text = button.Text:gsub(' ', ''):lower()
			
					if text == query then
						clearHighlights()
						highlightButton(button)
						scrollTo(button)
						wasExact = true
						break
					elseif text:sub(1, #query) == query then
						highlightButton(button)
						subMatches[button] = #text
						wasSubMatchFound = true
					elseif not wasSubMatchFound and text:match(query) then
						matches[button] = true
					elseif searchMatches[button] then
						button.BackgroundColor3 = getColor('Background/Button')
						searchMatches[button] = nil
					end
				end
			
				if wasExact then return end
			
				if next(subMatches) then
					local searchLength = #query
					local closest, closestDiff = nil, math.huge
					for button, length in subMatches do
						local Diff = math.abs(searchLength - length)
						if Diff < closestDiff then
							closestDiff = Diff
							closest = button
						end
					end
			
					if closest then
						scrollTo(closest)
					end
				else
					for button in matches do
						highlightButton(button)
					end
				end
			end
			
			searchBox:GetPropertyChangedSignal('Text'):Connect(search)
		end,
	},
}

TidalWave:Init()