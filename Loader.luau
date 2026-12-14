if not game:IsLoaded() then
	game.Loaded:Wait()
end

local TidalWaveDev = shared.TidalWaveDev
local TidalWaveIndependent = shared.TidalWaveIndependent

if shared.TidalWave then
	shared.TidalWave:Shutdown()
end

shared.TidalWaveDev = TidalWaveDev
shared.TidalWaveIndependent = TidalWaveIndependent

if shared.TidalWaveLoading then return end
shared.TidalWaveLoading = true

const START_TIME = os.clock()

local cloneref = cloneref or function(obj: Instance): Instance
	return obj
end

local function getService(service: string): Instance
	return cloneref(game:GetService(service))
end

const RunService: RunService = getService('RunService')
const CoreGui: CoreGui = getService('CoreGui')
const Players: Players = getService('Players')
const TweenService: TweenService = getService('TweenService')

local localPlayer = Players.LocalPlayer
const IS_STUDIO = RunService:IsStudio()

local gethui = gethui or function()
	return CoreGui or localPlayer:FindFirstChildOfClass('PlayerGui')
end

local getcustomasset = getcustomasset or function(path: string): string
	return `rbxasset://{path}`
end

local isfolder = isfolder or function(path: string): boolean
	return false
end

local isfile = isfile or function(path: string): boolean
	return false
end

local request = request
local writefile, makefolder, readfile = writefile, makefolder, readfile

local function httpGet(url: string): string?
	local result = request({
		Url = url,
		Method = 'GET'
	})
	return result.Success and result.Body or nil
end

local TidalWavePath = IS_STUDIO and script.Parent or nil
local gui = 'TidalWave'
local commit = 'main'
local supportedGameContent: string?
local loopClean
local TidalWave
local loadingScreen
local loadingFrame
local loadingInfo
local progressBarFill

const FILE_WATERMARK = '-- This watermark is used to delete the file if its cached, remove it to make the file persist after TidalWave updates.'
const GITHUB_URL = `https://github.com/fluidnarrator30/Tidal-Wave`
const RAW_GITHUB_URL = `https://raw.githubusercontent.com/fluidnarrator30/Tidal-Wave`

if IS_STUDIO then
	shared.TidalWavePath = TidalWavePath

	request = require(TidalWavePath.Libraries.Request)

	local fileSystem = require(TidalWavePath.Libraries.FileSystem)
	writefile, makefolder, isfile, isfolder, readfile = fileSystem.writefile, fileSystem.makefolder, fileSystem.isfile, fileSystem.isfolder, fileSystem.readfile
end

local function downloadFile(path: string, fn)
	local filePath = `TidalWave/{path}`
	if not isfile(filePath) then
		local content = httpGet(`{RAW_GITHUB_URL}/{commit}/{path}`)
		if content then
			if path:match('.luau$') then
				content = FILE_WATERMARK .. '\n\n' .. content
			end
			writefile(filePath, content)
		end
	end
	
	return (fn or readfile)(filePath)
end

local function wipeFolder(path: string)
	if not isfolder(path) then return end
	for _, file in listfiles(path) do
		if isfile(file) and readfile(file):match(`^{FILE_WATERMARK}`) then
			delfile(file)
		end
	end
end

local function addCorner(object: GuiObject, cornerRadius: UDim)
	local corner = Instance.new('UICorner')
	corner.CornerRadius = cornerRadius
	corner.Parent = object
end

local function initUI()
	loadingScreen = Instance.new('ScreenGui')
	loadingScreen.Name = 'TidalWaveLoader'
	loadingScreen.DisplayOrder = 69420
	loadingScreen.IgnoreGuiInset = true
	loadingScreen.ResetOnSpawn = false
	loadingScreen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	loadingScreen.Parent = gethui()
	shared.TidalWaveLoader = loadingScreen

	loadingFrame = Instance.new('Frame')
	loadingFrame.Size = UDim2.fromOffset(300, 150)
	loadingFrame.Position = UDim2.new(0.5, -150, 0.5, -75)
	loadingFrame.BorderSizePixel = 0
	loadingFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
	loadingFrame.Parent = loadingScreen
	addCorner(loadingFrame, UDim.new(0, 6))

	local closeButton = Instance.new('TextButton')
	closeButton.Size = UDim2.fromOffset(16, 16)
	closeButton.Position = UDim2.new(1, -20, 0, 4)
	closeButton.BackgroundTransparency = 1
	closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
	closeButton.TextSize = 16
	closeButton.Text = 'x'
	closeButton.Parent = loadingFrame

	local loadingIcon = Instance.new('ImageLabel')
	loadingIcon.Size = UDim2.fromOffset(125, 72)
	loadingIcon.BackgroundTransparency = 1
	loadingIcon.Position = UDim2.fromOffset(87, 10)
	loadingIcon.Image = downloadFile('Assets/LoadingIcon.webp', getcustomasset)
	loadingIcon.Parent = loadingFrame

	loadingInfo = Instance.new('TextLabel')
	loadingInfo.Size = UDim2.fromOffset(290, 35)
	loadingInfo.BackgroundTransparency = 1
	loadingInfo.Position = UDim2.fromOffset(5, 96)
	loadingInfo.TextSize = 20
	loadingInfo.TextColor3 = Color3.fromRGB(255, 255, 255)
	loadingInfo.FontFace = Font.fromEnum(Enum.Font.Gotham)
	loadingInfo.Text = ''
	loadingInfo.Parent = loadingFrame

	local progressBar = Instance.new('CanvasGroup')
	progressBar.Size = UDim2.fromOffset(290, 5)
	progressBar.Position = UDim2.new(0, 5, 0, 140)
	progressBar.BorderSizePixel = 0
	progressBar.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	progressBar.Parent = loadingFrame
	addCorner(progressBar, UDim.new(0, 6))

	progressBarFill = Instance.new('Frame')
	progressBarFill.Size = UDim2.fromScale(0, 1)
	progressBarFill.BorderSizePixel = 0
	progressBarFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	progressBarFill.Parent = progressBar

	closeButton.MouseButton1Click:Connect(function()
		shared.TidalWaveLoading = nil
		loadingScreen:Destroy()
		
		if TidalWave then
			if TidalWave.Gui then
				TidalWave.Gui:Destroy()
			end

			if TidalWave.Shutdown then
				TidalWave:Shutdown()
			end

			if loopClean then
				loopClean(TidalWave, true)
			end

			TidalWave = nil
			shared.TidalWave = nil
			shared.TidalWaveDev = nil
			shared.TidalWaveIndependent = nil
		end
	end)
end

for _, folder in {'TidalWave', 'TidalWave/Games', 'TidalWave/Guis', 'TidalWave/Libraries', 'TidalWave/Profiles', 'TidalWave/Assets'} do
	if not isfolder(folder) then
		makefolder(folder)
	end
end

if isfile('TidalWave/Profiles/Gui.txt') then
	gui = readfile('TidalWave/Profiles/Gui.txt')
else
	writefile('TidalWave/Profiles/Gui.txt', gui)
end

if not IS_STUDIO and not TidalWaveIndependent then
	local placePath = `TidalWave/Games/{game.PlaceId}.luau`
	if TidalWaveDev then
		supportedGameContent = isfile(placePath) and readfile(placePath) or nil
	else
		local github = httpGet(GITHUB_URL)
		commit = github and github:match('"currentOid":"(%w+)"') or 'main'

		if commit == 'main' or (isfile('TidalWave/Profiles/Commit.txt') and readfile('TidalWave/Profiles/Commit.txt') or '') ~= commit then
			wipeFolder('TidalWave/Games')
			wipeFolder('TidalWave/Guis')
			wipeFolder('TidalWave/Libraries')
		end

		writefile('TidalWave/Profiles/Commit.txt', commit)

		if isfile(placePath) then
			supportedGameContent = readfile(placePath)
		else
			supportedGameContent = httpGet(`{RAW_GITHUB_URL}/{commit}/Games/{game.PlaceId}.luau`)
			if supportedGameContent then
				writefile(placePath, FILE_WATERMARK .. '\n\n' .. supportedGameContent)
			end
		end
	end
end

initUI()

local currentLoaded = 0
local amountToLoad = 16 + (TidalWaveIndependent and 0 or 1) + ((supportedGameContent and not TidalWaveIndependent) and 1 or 0)
local progressBarTweenInfo = TweenInfo.new(0.4, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)

local function incrementBar()
	currentLoaded += 1
	TweenService:Create(progressBarFill, progressBarTweenInfo, {Size = UDim2.fromScale(currentLoaded / amountToLoad, 1)}):Play()
end

local function studioLoad(path)
	local currentObj = TidalWavePath
	for _, path in path:gsub('%.luau$', ''):split('/') do
		currentObj = currentObj[path]
	end
	local result = require(currentObj)
	incrementBar()
	return result
end

local function load(path, name)
	loadingInfo.Text = `Loading {name}...`

	if IS_STUDIO then
		return studioLoad(path)
	end

	local fn, loadError = loadstring(downloadFile(path), name)
	if fn then
		local result = fn()
		incrementBar()
		return result
	else
		if TidalWave and TidalWave.Notify then
			TidalWave:Notify({
				Text = `Failed to load '{name}'\nCheck logs for more info.`,
				Type = 'Error',
				Duration = 10
			})
		end

		error(`[TidalWave]: Failed to load '{name}': {loadError}`)
	end
end

loopClean = load('Libraries/LoopClean.luau', 'LoopClean')

TidalWave = {}
local Libraries = {}
TidalWave.Libraries = Libraries
shared.TidalWave = TidalWave

Libraries.LoopClean = loopClean
Libraries.Signal = load('Libraries/Signal.luau', 'Signal')
Libraries.Color3 = load('Libraries/Color3.luau', 'Color3')
Libraries.vector = load('Libraries/vector.luau', 'vector')
Libraries.table = load('Libraries/table.luau', 'table')
Libraries.Themes = load('Libraries/Themes.luau', 'Themes')
Libraries.Maid = load('Libraries/Maid.luau', 'Maid')
Libraries.Util = load('Libraries/Util.luau', 'Util')
Libraries.DownloadFile = downloadFile
Libraries.HttpGet = httpGet

load(`Guis/{gui}.luau`, 'Gui')

Libraries.Drawing = load('Libraries/Drawing.luau', 'Drawing')
Libraries.Prediction = load('Libraries/Prediction.luau', 'Prediction')
Libraries.Hash = load('Libraries/Hash.luau', 'Hash')
Libraries.EntityLib = load('Libraries/EntityLib.luau', 'EntityLib')
Libraries.Communication = load('Libraries/Communication.luau', 'Communication')
Libraries.Whitelist = load('Libraries/Whitelist.luau', 'Whitelist')
Libraries.AuraAnimations = load('Libraries/AuraAnimations.luau', 'AuraAnimations')

if not TidalWaveIndependent then
	load('Games/Universal.luau', 'Universal')

	if supportedGameContent then
		load(`Games/{game.PlaceId}.luau`, tostring(game.PlaceId))
	end
end

loadingInfo.Text = 'Finished Loading!'

shared.TidalWaveLoading = nil
shared.TidalWaveLoader = nil

local tween = TweenService:Create(loadingFrame, TweenInfo.new(0.6, Enum.EasingStyle.Cubic, Enum.EasingDirection.In, 0, false, 0.75), {Position = UDim2.new(0.5, -150, 0, -150)})
tween:Play()
tween.Completed:Once(function()
	loadingScreen:Destroy()
end)

TidalWave:Load()

local ConfigMenu = TidalWave.Menus.Config
if ConfigMenu.Options.TidalWaveLoadNotification.Enabled then
	local timeTaken = os.clock() - START_TIME
	timeTaken = math.floor(timeTaken * 1000) / 1000

	TidalWave:Notify({
		Text = `Loaded TidalWave in {timeTaken} seconds.\nPress {ConfigMenu.Keybinds.Menu.Keybind} to open gui.`,
		Duration = 5
	})
end