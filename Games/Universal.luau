local cloneref = cloneref or function(obj)
	return obj
end

local function getService(Service)
	return cloneref(game:GetService(Service))
end

const Lighting: Lighting = getService('Lighting')
const Players: Players = getService('Players')
const RunService: RunService = getService('RunService')
const TeleportService: TeleportService = getService('TeleportService')
const TextService: TextService = getService('TextService')
const InputService: UserInputService = getService('UserInputService')
const HttpService: HttpService = getService('HttpService')
const ProximityPromptService: ProximityPromptService = getService('ProximityPromptService')
const ContextActionService: ContextActionService = getService('ContextActionService')
const GuiService: GuiService = getService('GuiService')
const TweenService: TweenService = getService('TweenService')
const Stats: Stats = getService('Stats')
const TextChatService: TextChatService = getService('TextChatService')
const UserGameSettings = UserSettings():GetService('UserGameSettings')
const VirtualInputManager = cloneref(Instance.new('VirtualInputManager'))

const IS_STUDIO = RunService:IsStudio()
local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
local textBoundParams = Instance.new('GetTextBoundsParams')
local rng = Random.new()

local viewmodelTool
local viewmodelMotor
local targetStrafeVector
local frictionAddedConnection
local frictionRemovedConnection

local frictionTable = {}
local oldPhysicalProperties = {}

local UDim2 = table.clone(UDim2)
UDim2.zero = UDim2.new()

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Modules = TidalWave.Modules
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Drawing = Libraries.Drawing
local Util = Libraries.Util
local Signal = Libraries.Signal
local AuraAnimations = Libraries.AuraAnimations
local Prediction = Libraries.Prediction
local Color3 = Libraries.Color3
local table = Libraries.table
local vector = Libraries.vector
local httpGet = Libraries.HttpGet

local Combat = Categories.Combat
local PlayerCategory = Categories.Player
local Movement = Categories.Movement
local Visuals = Categories.Visuals
local World = Categories.World
local Other = Categories.Other
local Animations = Categories.Animations
local Hud = TidalWave.Menus.HUD

local safeRef = Util.SafeRef
local getFullName = Util.GetFullName
local waitForChildOfClass = Util.WaitForChildOfClass
local rollChance = Util.RollChance
local getMouseLocation = Util.GetMouseLocation
local filtergc = Util.filtergc

local require = if identifyexecutor and table.find({'solara', 'xeno', 'jjsploit'}, identifyexecutor():lower()) then nil else require
local isrbxactive = isrbxactive or iswindowactive
local queueonteleport = queueonteleport or queue_on_teleport
local loadstring = if IS_STUDIO then require(script.Parent.Parent.Libraries.Loadstring) else loadstring
local newcclosure = newcclosure or function(fn)
	return fn
end
local checkcaller = checkcaller or function()
	return false
end
local mouse1press = mouse1press or function()
	local mouseLocation = getMouseLocation() - GuiService:GetGuiInset()
	VirtualInputManager:SendMouseButtonEvent(mouseLocation.X, mouseLocation.Y, 0, true, game, 0)
end
local mouse1release = mouse1release or function()
	local mouseLocation = getMouseLocation() - GuiService:GetGuiInset()
	VirtualInputManager:SendMouseButtonEvent(mouseLocation.X, mouseLocation.Y, 0, false, game, 0)
end

TidalWave:Clean(workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
	camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
end))

TidalWave:Clean(function()
	VirtualInputManager:Destroy()
	textBoundParams:Destroy()
end)

local function notify(Properties)
	TidalWave:Notify(Properties)
end

local function NotifyPoopSploit(FunctionName: string)
	notify({
		Title = 'Poop Sploit',
		Text = `Your executor doesn't support '{FunctionName}'`,
		Type = 'Error',
	})
end

local function notifyAnimatorNotFound(title: string)
	notify({
		Title = title,
		Text = 'Failed to play animation (No Animator found)',
		Type = 'Error',
	})
end

local function notifyIncompatibleRigType(title: string, rigType: string)
	notify({
		Title = title,
		Text = `{title} only works on {rigType}`,
		Type = 'Error'
	})
end

local function run(fn)
	return fn()
end

local function getTextBounds(Text: string, TextSize: number, Font: Font, Width: number?): Vector2
	textBoundParams.Text = Text
	textBoundParams.Font = Font
	textBoundParams.Size = TextSize
	textBoundParams.Width = Width or 9e9
	textBoundParams.RichText = Text:match('<[^<>]->') ~= nil

	return TextService:GetTextBoundsAsync(textBoundParams)
end

local function getFullPlayerName(Player): string
	return Player.DisplayName == Player.Name and Player.Name or `{Player.DisplayName} (@{Player.Name})`
end

local function CanClick(): boolean
	if TidalWave.TopBar.Visible then return false end
	if InputService:GetFocusedTextBox() then return false end
	if isrbxactive and not isrbxactive() then return false end

	return true
end

local function IsThirdPerson(): boolean
	return vector.magnitude(camera.CFrame.Position - camera.Focus.Position) > 0.6
end

local function PriorityCheck(entity, Priority: string): boolean
	if Priority == 'All' then
		return true
	end
	if Priority == 'Enemies' and entity.Teammate then
		return false
	end
	if Priority == 'Teammates' and not entity.Teammate then
		return false
	end
	if Priority == 'Friends' and not TidalWave:IsFriend(entity.Player) then
		return false
	end

	return true
end

local function createRootAttachment(Module, Name: string?): Attachment
	return Module:CreateInstance('Attachment', Name or 'Attachment', {
		Name = 'RootAttachment',
		WorldPosition = EntityLib.Root.AssemblyCenterOfMass,
		Parent = EntityLib.Root
	})
end

local function bindFunctionToMobileJumpButton(module, fn)
	const button: ImageLabel? = if InputService.TouchEnabled then safeRef(localPlayer, {'PlayerGui', 'TouchGui', 'TouchControlFrame', 'JumpButton'}) else nil
	if button then
		module:Clean(button:GetPropertyChangedSignal('ImageRectOffset'):Connect(function()
			fn(button.ImageRectOffset.X == 146)
		end))
	end
end

local function frictionChildAdded(part)
	if part:IsA('BasePart') and part ~= EntityLib.Root and not oldPhysicalProperties[part] then
		oldPhysicalProperties[part] = part.CustomPhysicalProperties or 'None'
		part.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0.2, 0.5, 1, 1)
	end
end

local function disconnectFrictionConnections()
	if frictionAddedConnection then
		frictionAddedConnection:Disconnect()
		frictionAddedConnection = nil
	end
	if frictionRemovedConnection then
		frictionRemovedConnection:Disconnect()
		frictionRemovedConnection = nil
	end
end

local function updateFriction()
	if table.len(frictionTable) > 0 then
		if EntityLib.Alive then
			for _, obj in EntityLib.Character:GetChildren() do
				frictionChildAdded(obj)
			end

			disconnectFrictionConnections()

			frictionAddedConnection = EntityLib.Character.ChildAdded:Connect(frictionChildAdded)
			frictionRemovedConnection = EntityLib.Character.ChildRemoved:Connect(function(obj)
				oldPhysicalProperties[obj] = nil
			end)
		end
	else
		disconnectFrictionConnections()
		
		for part, old in oldPhysicalProperties do
			part.CustomPhysicalProperties = old ~= 'None' and old or nil
		end
		table.clear(oldPhysicalProperties)
	end
end

local function updateFrictionItem(name: string, value: boolean?)
	frictionTable[name] = value or nil
	updateFriction()
end

TidalWave:Clean(EntityLib.Events.LocalAdded:Connect(updateFriction))
TidalWave:Clean(EntityLib.Events.LocalRemoved:Connect(disconnectFrictionConnections))
TidalWave:Clean(disconnectFrictionConnections)

local serverHop

run(function()
	local cache
	local cacheExpireTime = 0
	local attempted = {}
	local visited = {}

	const ROBLOX_FORMAT_URL = 'https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%d&excludeFullGames=true&limit=100%s'
	const SHARED_FORMAT_CODE = [[
		shared.TidalWaveServerHopList = '%s'
		shared.PreviousTidalWaveServer = '%s'
	]]

	serverHop = function(cursor, filter)
		visited = shared.TidalWaveServerHopList and shared.TidalWaveServerHopList:split('/') or {}
		if not table.find(visited, game.JobId) then
			table.insert(visited, game.JobId)
		end
		
		local url = ROBLOX_FORMAT_URL:format(
			game.PlaceId,
			filter == 'Ascending' and 1 or 2,
			cursor and `&cursor={cursor}` or ''
		)

		local data = os.clock() < cacheExpireTime and cache or httpGet(url)
		local success, body = pcall(HttpService.JSONDecode, HttpService, data)
		if success and body.data then
			for _, tbl in body.data do
				if tonumber(tbl.playing) < Players.MaxPlayers and tbl.id ~= game.JobId and not table.find(attempted, tbl.id) then
					cache, cacheExpireTime = data, os.clock()

					table.insert(attempted, tbl.id)
					TeleportService:TeleportToPlaceInstance(game.PlaceId, tbl.id)
					return
				end
			end

			if body.nextPageCursor then
				serverHop(body.nextPageCursor)
			end
		else
			notify({
				Title = 'ServerHop',
				Text = 'Failed to grab servers',
				Type = 'Error',
			})
		end
	end

	if queueonteleport then
		local teleported = false
		
		TidalWave:Clean(localPlayer.OnTeleport:Connect(function(state)
			if state ~= Enum.TeleportState.Failed and not teleported then
				teleported = true
				queueonteleport(SHARED_FORMAT_CODE:format(table.concat(visited, '/'), game.JobId))
			end
		end))
	end
end)

run(function() -- Combat
	run(function() -- Aimbot
		local Aimbot, Method, WallCheck, TargetPart, Range, Speed
		local Circle, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		
		local circleObject
		
		local function updateCircle()
			if circleObject then
				circleObject.Radius = Range.Value
				circleObject.FillTransparency = FillTransparency.Value
				circleObject.OutlineTransparency = OutlineTransparency.Value
				circleObject.FillColor = FillColor.Color
				circleObject.OutlineColor = OutlineColor.Color
				circleObject.Thickness = Thickness.Value
			end
		end
		
		local function removeCircle()
			if circleObject then
				circleObject:Destroy()
				circleObject = nil
			end
		end
		
		local function createCircle()
			removeCircle()
		
			circleObject = Drawing.new('Circle')
			circleObject.Position = getMouseLocation()
		
			updateCircle()
		
			circleObject.Visible = Aimbot.Enabled
			circleObject.Parent = TidalWave.Gui
		end
		
		Aimbot = Combat:CreateModule({
			Name = 'Aimbot',
			Tooltip = 'Automatically moves your mouse towards the closest player',
			Enabled = function()
				if Circle.Enabled and not circleObject then
					createCircle()
				end
				
				Aimbot:Clean(removeCircle)
				Aimbot:Clean(RunService.PreRender:Connect(function(Delta)
					if circleObject then
						circleObject.Position = getMouseLocation()
					end
		
					if EntityLib.Alive and CanClick() then
						local entity, screenPoint = EntityLib:GetClosestEntityWithinMouse({
							Part = TargetPart.Value,
							Range = Range.Value,
							Origin = camera.CFrame.Position,
							WallCheck = WallCheck.Enabled,
							NPCs = true,
							Players = true
						})
		
						if entity then
							if Method.Value == 'Camera' then
								camera.CFrame = CFrame.lookAt(camera.CFrame.Position, entity[TargetPart.Value].Position)
							else
								local mouseLocation = getMouseLocation()
								local mouseDelta = Vector2.new(screenPoint.X - mouseLocation.X, screenPoint.Y - mouseLocation.Y) / UserGameSettings.MouseSensitivity
								if mouseDelta.Magnitude > 1 then
									mouseDelta *= math.min(Speed.Value * Delta, 1)
									mousemoverel(mouseDelta.X, mouseDelta.Y)
								end
							end
						end
					end
				end))
			end
		})
		
		Method = Aimbot:CreateDropdown({
			Name = 'Method',
			List = {'Mouse', 'Camera'}
		})
		
		WallCheck = Aimbot:CreateToggle({
			Name = 'Wall Check',
			Default = true
		})
		
		TargetPart = Aimbot:CreateDropdown({
			Name = 'Target',
			List = {'Head', 'Root', 'Closest'}
		})
		
		Range = Aimbot:CreateSlider({
			Name = 'Range',
			Default = 100,
			Min = 0,
			Max = 1000,
			Function = updateCircle
		})
		
		Speed = Aimbot:CreateSlider({
			Name = 'Speed',
			Default = 10,
			Min = 1,
			Max = 30,
			Decimal = 10
		})
		
		Circle = Aimbot:CreateToggle({
			Name = 'Range Circle',
			Function = function(enabled)
				if enabled and Aimbot.Enabled then
					createCircle()
				else
					removeCircle()
				end
			end
		})
		
		OutlineColor = Circle:CreateColorPicker({
			Name = 'Outline Color',
			Function = updateCircle
		})
		
		FillColor = Circle:CreateColorPicker({
			Name = 'Fill Color',
			Function = updateCircle
		})
		
		OutlineTransparency = Circle:CreateColorPicker({
			Name = 'Outline Transparency',
			Function = updateCircle
		})
		
		FillTransparency = Circle:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 1,
			Function = updateCircle
		})
		
		Thickness = Circle:CreateSlider({
			Name = 'Thickness',
			Default = 1,
			Min = 1,
			Max = 10,
			Function = updateCircle
		})
	end)

	run(function() -- AutoClicker
		local AutoClicker, CPS
		
		local tool
		
		local function mousePressed()
			repeat
				tool:Activate()
				task.wait(1 / CPS.Value)
			until not tool or not (AutoClicker.Enabled and InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and CanClick())
		end
		
		local function childAdded(obj)
			if obj:IsA('Tool') then
				tool = obj
				
				if InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) and CanClick() then
					mousePressed()
				end
			end
		end
		
		local function localAdded()
			local CurrentTool = EntityLib.Character:FindFirstChildOfClass('Tool')
			if CurrentTool then
				childAdded(CurrentTool)
			end
		
			AutoClicker:Clean(EntityLib.Character.ChildAdded:Connect(childAdded))
			AutoClicker:Clean(EntityLib.Character.ChildRemoved:Connect(function(obj)
				if obj == tool then
					tool = nil
				end
			end))
		end
		
		local function localRemoved()
			AutoClicker:CleanUp()
			tool = nil
		end
		
		AutoClicker = Combat:CreateModule({
			Name = 'AutoClicker',
			Tooltip = 'Automatically clicks for you',
			Function = function(Enabled)
				if Enabled then
					if EntityLib.Alive then
						localAdded()
					end
		
					AutoClicker:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					AutoClicker:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
					AutoClicker:Clean(InputService.InputBegan:Connect(function(Input)
						if Input.UserInputType == Enum.UserInputType.MouseButton1 and tool and CanClick() then
							mousePressed()
						end
					end))
				else
					tool = nil
				end
			end
		})
		
		CPS = AutoClicker:CreateSlider({
			Name = 'Clicks per second',
			Default = 5,
			Min = 1,
			Max = 20
		})
	end)

	run(function() -- HitboxExpander
		local HitboxExpander, Target, Color, Transparency, X, Y, Z, Collision
				
		local sizedParts = {}
		local db = {}
		local size = vector.zero
		
		local function AddPart(part)
			local tbl = {
				Size = part.Size,
				Color = part.Color,
				Transparency = part.Transparency,
				CanCollide = part.CanCollide
			}
		
			part.Size = size
			part.Color = Color.Color
			part.Transparency = Transparency.Value
			part.CanCollide = Collision.Enabled
			
			HitboxExpander:Clean(part.Changed:Connect(function(Property)
				if tbl[Property] then
					if db[part] then return end
					db[part] = true
		
					if Property == 'CanCollide' then
						part.CanCollide = Collision.Enabled
					end
		
					tbl[Property] = part[Property]
					db[part] = nil
				end
			end))
		
			sizedParts[part] = tbl
		end
		
		local function handleEntity(entity)
			if entity.Teammate then return end
			if Target.Value == 'Head' then
				if entity.Head and not sizedParts[entity.Head] then
					AddPart(entity.Head)
				end
			elseif Target.Value == 'Root' then
				if entity.Root and not sizedParts[entity.Root] then
					AddPart(entity.Root)
				end
			elseif Target.Value == 'All' then
				for _, part in entity.Character:QueryDescendants('BasePart') do
					if sizedParts[part] then continue end
					AddPart(part)
				end
			end
		end
		
		HitboxExpander = Combat:CreateModule({
			Name = 'HitboxExpander',
			Tooltip = 'Expands the hitbox of enemies',
			Function = function(enabled)
				if enabled then
					HitboxExpander:Clean(RunService.PreSimulation:Connect(function()
						for _, entity in EntityLib.List do
							handleEntity(entity)
						end
					end))
				else
					for part, Properties in sizedParts do
						for Property, Value in Properties do
							part[Property] = Value
						end
					end
					table.clear(sizedParts)
					table.clear(db)
				end
			end
		})
		
		local function updateSize()
			if HitboxExpander.Disabled then return end
			size = vector.create(X.Value, Y.Value, Z.Value)
			for part in sizedParts do
				db[part] = true
				part.Size = size
			end
			table.clear(db)
		end
		
		X = HitboxExpander:CreateSlider({
			Name = 'X Size',
			Default = 5,
			Min = 1,
			Max = 20,
			Function = updateSize
		})
		
		Y = HitboxExpander:CreateSlider({
			Name = 'Y Size',
			Default = 5,
			Min = 1,
			Max = 20,
			Function = updateSize
		})
		
		Z = HitboxExpander:CreateSlider({
			Name = 'Z Size',
			Default = 5,
			Min = 1,
			Max = 20,
			Function = updateSize
		})
		
		updateSize()
		
		Target = HitboxExpander:CreateDropdown({
			Name = 'Target',
			List = {'Head', 'Root', 'All'},
			Restart = true
		})
		
		Color = HitboxExpander:CreateColorPicker({
			Name = 'Color',
			Default = Color3.fromRGB(163, 162, 165),
			Function = function(color, transparency)
				for part in sizedParts do
					db[part] = true
					part.Color = color
					part.Transparency = transparency
				end
				table.clear(db)
			end
		})
		
		Transparency = HitboxExpander:CreateTransparencySlider({
			Name = 'Transparency',
			Default = 0.5
		})
		
		Collision = HitboxExpander:CreateToggle({
			Name = 'Collision',
			Tooltip = 'Toggles the collision of modified parts',
			Function = function(enabled)
				for part in sizedParts do
					db[part] = true
					part.CanCollide = enabled
				end
				table.clear(db)
			end
		})
	end)

	run(function() -- Killaura
		local Killaura, UsePlayers, UseNPCs, WallCheck, MaxTargets, CPS, SwingRange, AttackRange, AngleSlider, RequireMouseDown, Lunge
		local BoxSwingColor, BoxAttackColor, BoxSwingTransparency, BoxAttackTransparency, ParticleTexture, ParticleSize, ParticleColor1, ParticleColor2, Face
		local AnimationEnabled, Animation, AnimationSpeed, UpdateRate
		
		local oldC0, swordTween, endingTween, attacking
		local tool, touchInterest
		local attackDelay = 0
		local firstKeyframe = false
		
		local particles = {}
		local boxes = {}
		local BOUND_SIZE = vector.create(4, 4, 4)
		
		local overlapParams = OverlapParams.new()
		overlapParams.FilterType = Enum.RaycastFilterType.Include
		
		local function mouseCheck()
			if RequireMouseDown.Enabled and not InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				return false
			end
		
			return true
		end
		
		local function localAdded()
			tool = EntityLib.Character:FindFirstChildWhichIsA('Tool', true)
			touchInterest = tool and tool:FindFirstChildWhichIsA('TouchTransmitter', true) or nil
		
			Killaura:Clean(EntityLib.Character.ChildAdded:Connect(function(obj)
				if obj:IsA('Tool') then
					tool = obj
					touchInterest = tool:FindFirstChildWhichIsA('TouchTransmitter', true)
				end
			end))
		
			Killaura:Clean(EntityLib.Character.ChildRemoved:Connect(function(obj)
				if obj == tool then
					tool = nil
					touchInterest = nil
				end
			end))
		end
		
		local function localRemoved()
			Killaura:CleanUp()
			tool = nil
			touchInterest = nil
		end
		
		local function endSwordTween()
			firstKeyframe = true
			swordTween:Cancel()
			swordTween = nil
		
			endingTween = TweenService:Create(viewmodelMotor, TweenInfo.new(0.3 / AnimationSpeed.Value, Enum.EasingStyle.Exponential), {C0 = oldC0})
			endingTween:Play()
			endingTween.Completed:Once(function(State)
				if State == Enum.PlaybackState.Completed then
					endingTween = nil
				end
			end)
		end
		
		local function startAnimationLoop()
			Killaura:Clean(task.spawn(function()
				while Killaura.Enabled do
					if not oldC0 and viewmodelMotor then
						oldC0 = viewmodelMotor.C0
					end
		
					if viewmodelMotor and oldC0 then
						if attacking then
							if endingTween then
								endingTween:Cancel()
								endingTween = nil
							end
		
							for _, keyframe in AuraAnimations[Animation.Value] do
								local tweenInfo = TweenInfo.new(
									(firstKeyframe and 0.1 or keyframe.Duration) / AnimationSpeed.Value,
									keyframe.EasingStyle or Enum.EasingStyle.Linear,
									keyframe.EasingDirection or Enum.EasingDirection.Out
								)
		
								firstKeyframe = false
		
								swordTween = TweenService:Create(viewmodelMotor, tweenInfo, {C0 = oldC0 * keyframe.CFrame})
								swordTween:Play()
								swordTween.Completed:Wait()
		
								if not (attacking and viewmodelMotor) then break end
							end
						elseif swordTween and not attacking then
							endSwordTween()
						end
					end
		
					task.wait(1 / UpdateRate.Value)
				end
			end))
		end
		
		local function attackEntities(entities)
			local faced = false
			local attacked = {}
			local localPosition = EntityLib.Root.Position
			local localDirection = EntityLib.Root.CFrame.LookVector * vector.hort
			local maxAngle = math.rad(AngleSlider.Value / 2)
			local now = os.clock()
		
			for _, entity in entities do
				const direction = (entity.Root.Position - localPosition)
				local hortDirection = vector.normalize(direction * vector.hort)
				local angle = vector.angle(localDirection, hortDirection)
				if angle > maxAngle then continue end
		
				local isPastAttackRange = vector.magnitude(direction) > AttackRange.Value
		
				table.insert(attacked, {
					Entity = entity,
					Color = isPastAttackRange and BoxSwingColor.Color or BoxAttackColor.Color,
					Transparency = isPastAttackRange and BoxSwingTransparency.Value or BoxAttackTransparency.Value
				})
		
				attacking = true
		
				if Face.Enabled and not faced then
					faced = true
					EntityLib.Root.CFrame = CFrame.lookAlong(localPosition, hortDirection)
				end
		
				if attackDelay < now then
					attackDelay = now + (1 / CPS.Value)
					tool:Activate()
				end
		
				if firetouchinterest and not isPastAttackRange then
					overlapParams.FilterDescendantsInstances = {entity.Character}
					for _, Part in workspace:GetPartBoundsInBox(entity.Root.CFrame, BOUND_SIZE, overlapParams) do
						firetouchinterest(touchInterest.Parent, Part, true)
						firetouchinterest(touchInterest.Parent, Part, false)
					end
				end
			end
		
			return attacked
		end
		
		local function playVisuals(attacked)
			for i, box in boxes do
				const tbl = attacked[i]
				if tbl then
					box.Color3 = tbl.Color
					box.Transparency = tbl.Transparency
				end
		
				box.Adornee = if tbl then tbl.Entity.Root else nil
			end
		
			for i, particle in particles do
				const tbl = attacked[i]
				if tbl then
					particle.Position = tbl.Entity.Root.Position
				end
		
				particle.Parent = if tbl then camera else nil
			end
		end
		
		local function clearVisuals()
			for i, box in boxes do
				box.Adornee = nil
			end
			for i, particle in particles do
				particle.Parent = nil
			end
		end
		
		Killaura = Combat:CreateModule({
			Name = 'Killaura',
			Tooltip = 'Automatically attacks players around you.',
			Function = function(enabled)
				if enabled then
					Killaura:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					Killaura:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
					
					if EntityLib.Alive then
						localAdded()
					end
		
					if AnimationEnabled.Enabled then
						startAnimationLoop()
					end
					
					while Killaura.Enabled do
						if tool and touchInterest and mouseCheck() then
							if Lunge.Enabled and tool.GripUp.X == 0 then return end
							attacking = false
		
							local entities = EntityLib:GetClosestEntities({
								Range = SwingRange.Value,
								WallCheck = WallCheck.Enabled,
								Players = UsePlayers.Enabled,
								NPCs = UseNPCs.Enabled,
								Limit = MaxTargets.Value,
								Part = 'Root',
							})
		
							if #entities > 0 then
								local attacked = attackEntities(entities)
								playVisuals(attacked)
							else
								clearVisuals()
							end
						else
							clearVisuals()
						end
		
						if not attacking and swordTween then
							endSwordTween()
						end
		
						task.wait()
					end
				else
					if swordTween then
						endSwordTween()
					end
		
					clearVisuals()
		
					tool = nil
					touchInterest = nil
					attacking = false
				end
			end,
		})
		
		UsePlayers = Killaura:CreateToggle({
			Name = 'Players',
			Default = true,
		})
		
		UseNPCs = Killaura:CreateToggle({
			Name = 'NPCs',
			Default = true,
		})
		
		WallCheck = Killaura:CreateToggle({
			Name = 'Wall Check',
		})
		
		CPS = Killaura:CreateSlider({
			Name = 'Attacks Per Second',
			Default = 10,
			Min = 1,
			Max = 20,
		})
		
		SwingRange = Killaura:CreateSlider({
			Name = 'Swing Range',
			Min = 1,
			Max = 30,
			Default = 13,
		})
		
		AttackRange = Killaura:CreateSlider({
			Name = 'Attack Range',
			Min = 1,
			Max = 30,
			Default = 13,
		})
		
		AngleSlider = Killaura:CreateSlider({
			Name = 'Max Angle',
			Min = 1,
			Max = 360,
			Default = 90,
			Clamp = {0, 360},
		})
		
		MaxTargets = Killaura:CreateSlider({
			Name = 'Max Targets',
			Min = 1,
			Max = 10,
			Default = 10,
		})
		
		RequireMouseDown = Killaura:CreateToggle({
			Name = 'Require Mouse Down',
			Tooltip = 'Killaura only attacks while holding down left click.',
		})
		
		Lunge = Killaura:CreateToggle({
			Name = 'Sword Lunge Only',
			Tooltip = 'Only damages targets while you are lunging with your sword.',
		})
		
		Face = Killaura:CreateToggle({
			Name = 'Face target',
			Tooltip = 'Makes you face the target when they enter range.',
		})
		
		local ShowTarget
		ShowTarget = Killaura:CreateToggle({
			Name = 'Show target',
			Tooltip = 'Renders a box on targets when attacking them.',
			Function = function(enabled)
				if enabled then
					local folder = Instance.new('Folder')
					folder.Name = 'KillAuraTargets'
					folder.Parent = TidalWave.Gui
					ShowTarget:Clean(folder)
		
					for i = 1, 10 do
						local box = Instance.new('BoxHandleAdornment')
						box.AlwaysOnTop = true
						box.Size = vector.create(3, 5, 3)
						box.CFrame = CFrame.new(0, -0.5, 0)
						box.ZIndex = 0
						box.Parent = folder
						boxes[i] = box
					end
				else
					table.clear(boxes)
				end
			end,
		})
		
		BoxSwingColor = ShowTarget:CreateColorPicker({
			Name = 'Target Color',
			Color = Color3.fromRGB(0, 100, 255),
		})
		
		BoxAttackColor = ShowTarget:CreateColorPicker({
			Name = 'Attack Color',
			Color = Color3.fromRGB(255, 0, 0),
		})
		
		BoxSwingTransparency = ShowTarget:CreateTransparencySlider({
			Name = 'Target Transparency',
			Default = 0.5,
		})
		
		BoxAttackTransparency = ShowTarget:CreateTransparencySlider({
			Name = 'Attack Transparency',
			Default = 0.5,
		})
		
		local TargetParticles = Killaura:CreateToggle({
			Name = 'Target Particles',
			Function = function(enabled)
				if enabled then
					for i = 1, 10 do
						local part = Instance.new('Part')
						part.Size = vector.create(2, 4, 2)
						part.Anchored = true
						part.CanCollide = false
						part.CanTouch = false
						part.CanQuery = false
						part.AudioCanCollide = false
						part.Transparency = 1
						part.Parent = Killaura.Enabled and camera or nil
						
						local particle = Instance.new('ParticleEmitter')
						particle.Name = 'Emitter'
						particle.Brightness = 1.5
						particle.Size = NumberSequence.new(ParticleSize.Value)
						particle.Shape = Enum.ParticleEmitterShape.Sphere
						particle.Texture = ParticleTexture.Value
						particle.Transparency = NumberSequence.new(0)
						particle.Lifetime = NumberRange.new(0.4)
						particle.Speed = NumberRange.new(16)
						particle.Rate = 128
						particle.Drag = 16
						particle.ShapePartial = 1
						particle.Color = ColorSequence.new(ParticleColor1.Color, ParticleColor2.Color)
						particle.Parent = part
		
						particles[i] = part
					end
				else
					for _, particle in particles do
						particle:Destroy()
					end
					table.clear(particles)
				end
			end,
		})
		
		local function updateParticles()
			for _, part in particles do
				part.Emitter.Texture = ParticleTexture.Value
				part.Emitter.Color = ColorSequence.new(ParticleColor1.Color, ParticleColor2.Color)
				part.Emitter.Size = NumberSequence.new(ParticleSize.Value)
			end
		end
		
		ParticleTexture = TargetParticles:CreateAssetTextBox({
			Name = 'Texture',
			Default = 'rbxassetid://14736249347',
			Placeholder = '[rbxassetid://1234567890]',
			Function = updateParticles,
		})
		
		ParticleColor1 = TargetParticles:CreateColorPicker({
			Name = 'Color Begin',
			Function = updateParticles,
		})
		
		ParticleColor2 = TargetParticles:CreateColorPicker({
			Name = 'Color End',
			Function = updateParticles,
		})
		
		ParticleSize = TargetParticles:CreateSlider({
			Name = 'Size',
			Min = 0,
			Max = 1,
			Default = 0.2,
			Decimal = 100,
			Function = updateParticles,
		})
		
		AnimationEnabled = Killaura:CreateToggle({
			Name = 'Custom Animation',
			Tooltip = 'Plays a custom Viewmodel animation',
			Restart = true,
			Function = function(enabled)
				if enabled then
					Modules.Viewmodel:Enable(true)
				end
			end
		})
		
		local animationList = {}
		for name in AuraAnimations do
			table.insert(animationList, name)
		end
		
		Animation = AnimationEnabled:CreateDropdown({
			Name = 'Aura Animation',
			List = animationList
		})
		
		AnimationSpeed = AnimationEnabled:CreateSlider({
			Name = 'Animation Speed',
			Default = 1,
			Min = 0,
			Max = 2,
			Decimal = 100
		})
		
		UpdateRate = AnimationEnabled:CreateSlider({
			Name = 'Update Rate',
			Default = 60,
			Min = 10,
			Max = 240
		})
	end)

	run(function() -- Reach
		local Reach, UsePlayers, UseNPCs, Mode, Range, Chance
						
		local tool, touchInterest
		
		local Params = OverlapParams.new()
		Params.FilterType = Enum.RaycastFilterType.Include
		
		local modified = {}
		
		local function LocalAdded()
			tool = EntityLib.Character:FindFirstChildWhichIsA('Tool', true)
			touchInterest = tool and tool:FindFirstChildWhichIsA('TouchTransmitter', true) or nil
		
			Reach:Clean(EntityLib.Character.ChildAdded:Connect(function(Child)
				if Child:IsA('Tool') then
					tool = Child
					touchInterest = tool:FindFirstChildWhichIsA('TouchTransmitter', true)
				end
			end))
		
			Reach:Clean(EntityLib.Character.ChildRemoved:Connect(function(Child)
				if Child == tool then
					tool = nil
					touchInterest = nil
				end
			end))
		end
		
		local function LocalRemoved()
			Reach:CleanUp()
			tool = nil
			touchInterest = nil
		end
		
		Reach = Combat:CreateModule({
			Name = 'Reach',
			Tooltip = 'Extends tool attack reach',
			Function = function(Enabled)
				if Enabled then
					if EntityLib.Alive then
						LocalAdded()
					end
		
					Reach:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					Reach:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
		
					repeat
						if tool and touchInterest then
							if Mode.Value == 'TouchInterest' and firetouchinterest then
								local Entities = {}
								for _, Entity in EntityLib.List do
									if Entity.Player and not UsePlayers.Enabled then continue end
									if Entity.NPC and not UseNPCs.Enabled then continue end
									if Entity.Teammate then continue end
									if EntityLib:CanAttack(Entity) then
										table.insert(Entities, Entity.Character)
									end
								end
		
								Params.FilterDescendantsInstances = Entities
								local Parts = workspace:GetPartBoundsInBox(touchInterest.Parent.CFrame * CFrame.new(0, 0, Range.Value / 2), touchInterest.Parent.Size + vector.create(0, 0, Range.Value), Params)
		
								for _, Part in Parts do
									if rollChance(Chance.Value) then
										firetouchinterest(touchInterest.Parent, Part, true)
										firetouchinterest(touchInterest.Parent, Part, false)
									else
										task.wait(0.2)
										break
									end
								end
							else
								if not modified[touchInterest.Parent] then
									modified[touchInterest.Parent] = {
										Size = touchInterest.Parent.Size,
										Massless = touchInterest.Parent.Massless
									}
								end
		
								touchInterest.Parent.Size = modified[touchInterest.Parent].Size + vector.create(0, 0, Range.Value)
								touchInterest.Parent.Massless = true
							end
						end
		
						task.wait()
					until not Reach.Enabled
				else
					tool = nil
					touchInterest = nil
		
					for part, properties in modified do
						for property, value in properties do
							part[property] = value
						end
					end
					table.clear(modified)
				end
			end,
		})
		
		UsePlayers = Reach:CreateToggle({
			Name = 'Players',
			Default = true
		})
		
		UseNPCs = Reach:CreateToggle({
			Name = 'NPCs',
		})
		
		Mode = Reach:CreateDropdown({
			Name = 'Mode',
			List = {'TouchInterest', 'Resize'},
			Tooltip = 'TouchInterest - Reports fake collision events to the server\n Resize - Physically modifies the tools size',
		})
		
		Range = Reach:CreateSlider({
			Name = 'Range',
			Default = 2,
			Min = 0,
			Max = 2,
			Decimal = 10
		})
		
		Chance = Mode:BindSliderTo('TouchInterest', {
			Name = 'Chance',
			Default = 100,
			Min = 1,
			Max = 100,
			Suffix = '%'
		})
	end)

	run(function() -- SilentAim
		local SilentAim, UsePlayers, UseNPCs, WallCheck, Mode, Method, RayMethod, IgnoredScripts, Range, HitChance, HeadshotChance
		local AutoFire, AutoFireShootDelay, AutoFireMode, Wallbang, FunctionHook, NoNamecall, OthHook
		local Circle, OutlineColor, FillColor, OutlineTransparency, FillTransparency, Thickness
		local Projectile, ProjectileSpeed, ProjectileGravity
		
		local raycastWhitelist = RaycastParams.new()
		raycastWhitelist.FilterType = Enum.RaycastFilterType.Include
		
		local projectileRaycast = RaycastParams.new()
		projectileRaycast.RespectCanCollide = true
		
		local oldNamecall, oldHook, hookMethod, circleObject
		local fireOffset = CFrame.identity
		local didOth = false
		local mouseClicked = false
		local clickDelay = 0
		
		local function removeCircle()
			if circleObject then
				circleObject:Destroy()
				circleObject = nil
			end
		end
		
		local function createCircle()
			removeCircle()
			circleObject = Drawing.new('Circle')
			circleObject.Radius = Range.Value
			circleObject.FillTransparency = FillTransparency.Value
			circleObject.OutlineTransparency = OutlineTransparency.Value
			circleObject.FillColor = FillColor.Color
			circleObject.OutlineColor = OutlineColor.Color
			circleObject.Thickness = Thickness.Value
			circleObject.Position = getMouseLocation()
			circleObject.Visible = true
			circleObject.Parent = TidalWave.Gui
		end
		
		local function updateCircle()
			if circleObject then
				circleObject.Radius = Range.Value
				circleObject.FillTransparency = FillTransparency.Value
				circleObject.OutlineTransparency = OutlineTransparency.Value
				circleObject.FillColor = FillColor.Color
				circleObject.OutlineColor = OutlineColor.Color
				circleObject.Thickness = Thickness.Value
			end
		end
		
		local function entityFunction(...)
			local fn = Mode.Value == 'Mouse' and EntityLib.GetClosestEntityWithinMouse or EntityLib.GetClosestEntity
			fn(EntityLib, ...)
		end
		
		local function getTarget(origin, ignoreList)
			if rollChance(HitChance.Value) then
				local targetPart = rollChance(HeadshotChance.Value) and 'Head' or 'Root'
				local entity = entityFunction({
					Range = Range.Value,
					Part = targetPart,
					Origin = origin,
					IgnoreList = ignoreList,
					WallCheck = WallCheck.Enabled,
					Players = UsePlayers.Enabled,
					NPCs = UseNPCs.Enabled
				})
		
				if entity and Projectile.Enabled then
					projectileRaycast.FilterDescendantsInstances = {entity.Character}
					projectileRaycast.CollisionGroup = entity[targetPart].CollisionGroup
				end
		
				return entity, entity and entity[targetPart] or nil, origin
			end
			return nil
		end
		
		local hooks = {
			FindPartOnRayWithIgnoreList = {
				Hook = workspace.FindPartOnRayWithIgnoreList,
				Function = function(args)
					if typeof(args[1]) ~= 'Ray' then return end
					
					local entity, targetPart, origin = getTarget(args[1].Origin, {args[2]})
					if not entity then return end
		
					if Wallbang.Enabled then
						return {
							targetPart,
							targetPart.Position,
							targetPart:GetClosestPointOnSurface(origin),
							targetPart.Material
						}
					end
		
					local direction = vector.normalize(targetPart.Position - origin)
					local distance = vector.magnitude(args[1].Direction)
					args[1] = Ray.new(origin, direction * distance)
		
					return nil
				end
			},
			Raycast = {
				Hook = workspace.Raycast,
				Function = function(args)
					if typeof(args[1]) ~= 'Vector3' or typeof(args[2]) ~= 'Vector3' or (args[3] and typeof(args[3]) ~= 'RaycastParams') then return end
					if RayMethod.Value ~= 'All' and args[3] and args[3].FilterType ~= Enum.RaycastFilterType[RayMethod.Value] then return end
		
					local entity, targetPart, origin = getTarget(args[1])
					if not entity then return end
		
					local direction = vector.normalize(targetPart.Position - origin)
					args[2] = direction * vector.magnitude(args[2])
		
					if Wallbang.Enabled then
						raycastWhitelist.FilterDescendantsInstances = {targetPart}
						args[3] = raycastWhitelist
					end
				end
			},
			ScreenPointToRay = {
				Hook = Instance.new('Camera').ScreenPointToRay,
				Function = function(args)
					if typeof(args[1]) ~= 'number' or typeof(args[2]) ~= 'number' or (args[3] and typeof(args[3]) ~= 'number') then return end
		
					local entity, targetPart, origin = getTarget(camera.CFrame.Position)
					if not entity then return end
		
					local targetPosition
					if Projectile.Enabled then
						local trajectory = Prediction.SolveTrajectory(origin, ProjectileSpeed.Value, ProjectileGravity.Value, targetPart.Position, targetPart.AssemblyLinearVelocity, workspace.Gravity, entity.HipHeight, nil, projectileRaycast)
						if not trajectory then return end
						targetPosition = trajectory
					end
		
					local direction = vector.normalize(targetPosition - origin)
					return {
						Ray.new(origin + (args[3] and direction * args[3] or vector.zero), direction)
					}
				end
			},
			Ray = {
				Hook = Ray.new,
				Function = function(args)
					if typeof(args[1]) ~= 'Vector3' or typeof(args[2]) ~= 'Vector3' then return end
		
					local entity, targetPart, origin = getTarget(args[1])
					if not entity then return end
					
					local targetPosition
					if Projectile.Enabled then
						local trajectory = Prediction.SolveTrajectory(origin, ProjectileSpeed.Value, ProjectileGravity.Value, targetPart.Position, targetPart.AssemblyLinearVelocity, workspace.Gravity, entity.HipHeight, nil, projectileRaycast)
						if not trajectory then return end
						targetPosition = trajectory
					else
						targetPosition = targetPart.Position
					end
		
					local direction = vector.normalize(targetPosition - origin)
					args[2] = direction * vector.magnitude(args[2])
				end,
				NoNamecall = true
			}
		}
		
		for _, method in {'FindPartOnRayWithWhitelist', 'FindPartOnRay'} do
			hooks[method] = table.clone(hooks.FindPartOnRayWithIgnoreList)
			hooks[method].Hook = workspace[method]
		end
		
		hooks.ViewportPointToRay = table.clone(hooks.ScreenPointToRay)
		hooks.ViewportPointToRay.Hook = Instance.new('Camera').ViewportPointToRay
		
		local function namecallHook(...)
			if getnamecallmethod() ~= Method.Value or checkcaller() then
				return oldNamecall(...)
			end
		
			local caller = getcallingscript()
			if caller and table.find(IgnoredScripts.Enabled, tostring(caller)) then
				return oldNamecall(...)
			end
		
			local self, args = ..., table.pack(select(2, ...))
			local data = hookMethod.Function(args)
			if data then
				return table.unpack(data)
			end
		
			return oldNamecall(self, table.unpack(args, 1, args.n))
		end
		
		local function indexHook(...)
			if checkcaller() then
				return oldHook(...)
			end
			
			local caller = getcallingscript()
			if caller and table.find(IgnoredScripts.Enabled, tostring(caller)) then
				return oldHook(...)
			end
		
			if hookMethod.NoNamecall then
				local args = table.pack(...)
				local data = hookMethod.Function(args)
				if data then
					return table.unpack(data)
				end
		
				return oldHook(table.unpack(args, 1, args.n))
			else
				local self, args = ..., table.pack(select(2, ...))
				if typeof(self) ~= 'Instance' then
					return oldHook(...)
				end
				
				local data = hookMethod.Function(args)
				if data then
					return table.unpack(data)
				end
		
				return oldHook(self, table.unpack(args, 1, args.n))
			end
		end
		
		local function getAutoFireOrigin(): CFrame
			return (AutoFireMode.Value == 'Camera' and camera.CFrame) or (EntityLib.Alive and EntityLib.Root.CFrame) or CFrame.identity
		end
		
		SilentAim = Combat:CreateModule({
			Name = 'SilentAim',
			Tooltip = 'Silently adjusts your aim towards the enemy',
			Function = function(Enabled)
				if Enabled then
					hookMethod = hooks[Method.Value]
					didOth = OthHook.Enabled
					
					if FunctionHook.Enabled or hookMethod.NoNamecall then
						oldHook = (OthHook.Enabled and oth.hook or hookfunction)(hookMethod.Hook, indexHook)
					end
		
					if not hookMethod.NoNamecall and if FunctionHook.Enabled then not NoNamecall.Enabled else true then
						oldNamecall = OthHook.Enabled and oth.hook(getrawmetatable(game).__namecall, namecallHook) or hookmetamethod(game, '__namecall', namecallHook)
					end
		
					if Circle.Enabled then
						createCircle()
					end
		
					SilentAim:Clean(RunService.PreRender:Connect(function()
						if circleObject then
							circleObject.Position = getMouseLocation()
						end
		
						if AutoFire.Enabled and mouse1press and mouse1release then
							local origin = getAutoFireOrigin()
							local entity = entityFunction({
								Range = Range.Value,
								WallCheck = WallCheck.Enabled,
								Part = 'Head',
								Origin = (origin * fireOffset).Position,
								Players = UsePlayers.Enabled,
								NPCs = UseNPCs.Enabled
							})
							
							if entity and CanClick() then
								local Now = os.clock()
								if clickDelay < Now then
									if mouseClicked then
										mouse1release()
										clickDelay = Now + AutoFireShootDelay.Value
									else
										mouse1press()
									end
		
									mouseClicked = not mouseClicked
								end
							else
								if mouseClicked then
									mouse1release()
								end
		
								mouseClicked = false
							end
						end
					end))
				else
					removeCircle()
		
					local restore = didOth and oth.unhook or restorefunction
		
					if oldHook then
						restore(hookMethod.Hook)
						oldHook = nil
					end
		
					if oldNamecall then
						restore(getrawmetatable(game).__namecall)
						oldNamecall = nil
					end
				end
			end,
			ExtraText = function()
				local _, Index = Method.Value:find('FindPartOnRayWith')
				return Index and 'RayWith' .. Method.Value:sub(Index + 1) or Method.Value
			end,
		})
		
		UsePlayers = SilentAim:CreateToggle({
			Name = 'Players',
			Default = true
		})
		
		UseNPCs = SilentAim:CreateToggle({
			Name = 'NPCs'
		})
		
		WallCheck = SilentAim:CreateToggle({
			Name = 'Wall Check',
			Default = true
		})
		
		Mode = SilentAim:CreateDropdown({
			Name = 'Mode',
			List = {'Mouse', 'Position'},
			Tooltip = 'Mouse - Checks for entities near the mouse\'s position\nPosition - Checks for entities near the local character',
			Function = function(Val)
				if Val == 'Mouse' and SilentAim.Enabled and Circle.Enabled then
					createCircle()
				else
					removeCircle()
				end
			end,
		})
		
		Method = SilentAim:CreateDropdown({
			Name = 'Method',
			List = {'FindPartOnRay', 'FindPartOnRayWithIgnoreList', 'FindPartOnRayWithWhitelist', 'ScreenPointToRay', 'ViewportPointToRay', 'Raycast', 'Ray'},
			Tooltip = 'FindPartOnRay* - Deprecated methods of raycasting used in old games\nRaycast - The modern raycast method\nPointToRay* - Method to generate a ray from a screen position\nRay* - Used in old games',
			Restart = true
		})
		
		RayMethod = Method:BindDropdownTo('Raycast', {
			Name = 'Raycast Type',
			List = {'All', 'Exclude', 'Include'}
		})
		
		IgnoredScripts = SilentAim:CreateTextList({
			Name = 'Ignored Scripts',
			Default = {'CameraModule', 'Invisicam', 'Popper', 'ClickToMoveController', 'ClickToMoveDisplay', 'PathDisplay'}
		})
		
		Range = SilentAim:CreateSlider({
			Name = 'Range',
			Default = 100,
			Min = 1,
			Max = 1000,
			Function = updateCircle,
		})
		
		HitChance = SilentAim:CreateSlider({
			Name = 'Hit Chance',
			Default = 100,
			Min = 0,
			Max = 100,
			Suffix = '%'
		})
		
		HeadshotChance = SilentAim:CreateSlider({
			Name = 'Headshot Chance',
			Default = 65,
			Min = 0,
			Max = 100,
			Suffix = '%'
		})
		
		AutoFire = SilentAim:CreateToggle({
			Name = 'AutoFire',
		})
		
		AutoFireShootDelay = AutoFire:CreateSlider({
			Name = 'Next Shot Delay',
			Default = 0.1,
			Min = 0,
			Max = 1,
			Decimal = 100,
			Suffix = 's'
		})
		
		AutoFireMode = AutoFire:CreateDropdown({
			Name = 'Origin',
			List = {'RootPart', 'Camera'},
			Tooltip = 'Determines the position to check for before shooting'
		})
		
		AutoFire:CreateTextBox({
			Name = 'Offset',
			Default = '0, 0, 0',
			Function = function(Text)
				local X, Y, Z = table.unpack(Text:split(','))
				X, Y, Z = tonumber(X), tonumber(Y), tonumber(Z)
				if X and Y and Z then
					fireOffset = CFrame.new(X, Y, Z)
				end
			end,
		})
		
		Wallbang = SilentAim:CreateToggle({
			Name = 'Wallbang',
		})
		
		FunctionHook = SilentAim:CreateToggle({
			Name = 'Function hook',
			Tooltip = 'Hook the function used for index calling (used on some games)',
			Restart = true
		})
		
		NoNamecall = FunctionHook:CreateToggle({
			Name = 'No Namecall',
			Tooltip = 'Stops hooking namecalls and only hooks index calling',
			Restart = true
		})
		
		OthHook = SilentAim:CreateToggle({
			Name = 'Oth hook',
			Tooltip = 'Hook the function using a less detected method (useful on some games)',
			Restart = true
		})
		
		Circle = Mode:BindToggleTo('Mouse', {
			Name = 'Range Circle',
			Function = function(Enabled)
				if Enabled and SilentAim.Enabled then
					createCircle()
				else
					removeCircle()
				end
			end
		})
		
		OutlineColor = Circle:CreateColorPicker({
			Name = 'Outline Color',
			Function = updateCircle
		})
		
		FillColor = Circle:CreateColorPicker({
			Name = 'Fill Color',
			Transparency = 1,
			Function = updateCircle
		})
		
		OutlineTransparency = Circle:CreateTransparencySlider({
			Name = 'Outline Transparency',
			Function = updateCircle
		})
		
		FillTransparency = Circle:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 1,
			Function = updateCircle,
		})
		
		Thickness = Circle:CreateSlider({
			Name = 'Thickness',
			Default = 1,
			Min = 1,
			Max = 10,
			Function = updateCircle
		})
		
		Projectile = SilentAim:CreateToggle({
			Name = 'Projectile',
		})
		
		ProjectileSpeed = Projectile:CreateSlider({
			Name = 'Speed',
			Default = 1000,
			Min = 1,
			Max = 1000
		})
		
		ProjectileGravity = Projectile:CreateSlider({
			Name = 'Gravity',
			Default = 196.2,
			Min = 0,
			Max = 500
		})
	end)

	run(function() -- TriggerBot
		local TriggerBot, UsePlayers, UseNPCs, Mode, Interval, MaxDistance
		
		local rayParams = RaycastParams.new()
		rayParams.RespectCanCollide = true
		
		local clickDelay = 0
		local mouseClicked = false
		
		local function getTarget()
			local mouseLocation = getMouseLocation()
			local mouseRay = camera:ViewportPointToRay(mouseLocation.X, mouseLocation.Y)
			local ray = workspace:Raycast(mouseRay.Origin, mouseRay.Direction * MaxDistance.Value, rayParams)
			local hit = ray and ray.Instance or nil
			if not hit then return end
			
			for _, entity in EntityLib.List do
				if entity.Player and not UsePlayers.Enabled then continue end
				if entity.NPC and not UseNPCs.Enabled then continue end
				if entity.Teammate then continue end
		
				if EntityLib:CanAttack(entity) and hit:IsDescendantOf(entity.Character) then
					return entity
				end
			end
			return nil
		end
		
		TriggerBot = Combat:CreateModule({
			Name = 'TriggerBot',
			Tooltip = 'Automatically clicks when hovering over another player',
			Enabled = function()
				TriggerBot:Clean(RunService.PreRender:Connect(function()
					local entity = EntityLib.Alive and CanClick() and getTarget() or nil
		
					if entity then
						if Mode.Value == 'Hold' then
							if not mouseClicked then
								mouse1press()
								mouseClicked = true
							end
						else
							local Now = os.clock()
							if clickDelay < Now then
								if mouseClicked then
									mouse1release()
									clickDelay = Now + Interval.Value
								else
									mouse1press()
								end
		
								mouseClicked = not mouseClicked
							end
						end
					elseif mouseClicked then
						mouse1release()
						mouseClicked = false
					end
				end))
		
				local Exclusions = {}
		
				local function refreshExclusions()
					table.clear(Exclusions)
					if EntityLib.Alive then
						table.insert(Exclusions, EntityLib.Character)
					end
		
					for _, entity in EntityLib.List do
						if entity.Teammate then
							table.insert(Exclusions, entity.Character)
						end
					end
		
					rayParams.FilterDescendantsInstances = Exclusions
				end
		
				refreshExclusions()
		
				TriggerBot:Clean(EntityLib.Events.EntityAdded:Connect(refreshExclusions))
				TriggerBot:Clean(EntityLib.Events.EntityRemoved:Connect(refreshExclusions))
				TriggerBot:Clean(EntityLib.Events.LocalAdded:Connect(refreshExclusions))
				TriggerBot:Clean(EntityLib.Events.LocalRemoved:Connect(refreshExclusions))
			end,
		})
		
		UsePlayers = TriggerBot:CreateToggle({
			Name = 'Players',
			Default = true
		})
		
		UseNPCs = TriggerBot:CreateToggle({
			Name = 'NPCs'
		})
		
		Mode = TriggerBot:CreateDropdown({
			Name = 'Mode',
			List = {'Click', 'Hold'},
		})
		
		Interval = Mode:BindSliderTo('Click', {
			Name = 'Interval',
			Default = 0.1,
			Min = 0,
			Max = 1,
			Decimal = 100
		})
		
		MaxDistance = TriggerBot:CreateSlider({
			Name = 'Max Distance',
			Default = 1000,
			Min = 0,
			Max = 1000
		})
	end)
end)

run(function() -- Player
	run(function() -- AntiRagdoll
		local AntiRagdoll
				
		local OldFallingDown = true
		
		local function LocalAdded()
			local db = false
		
			OldFallingDown = EntityLib.Humanoid:GetStateEnabled(Enum.HumanoidStateType.FallingDown)
			EntityLib.Humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		
			if EntityLib.Humanoid:GetState() == Enum.HumanoidStateType.FallingDown then
				EntityLib.Humanoid:ChangeState(Enum.HumanoidStateType.Running)
			end
		
			AntiRagdoll:Clean(EntityLib.Humanoid.StateEnabledChanged:Connect(function(State, Enabled)
				if db then
					db = false
					return
				end
		
				if State == Enum.HumanoidStateType.FallingDown then
					OldFallingDown = Enabled
					if Enabled then
						db = true
						EntityLib.Humanoid:SetStateEnabled(State, false)
					end
				end
			end))
		end
		
		AntiRagdoll = PlayerCategory:CreateModule({
			Name = 'AntiRagdoll',
			Tooltip = 'Prevents your character from falling over',
			Function = function(Enabled)
				if Enabled then
					AntiRagdoll:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					if EntityLib.Alive then
						LocalAdded()
					end
				else
					if EntityLib.Alive then
						EntityLib.Humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, OldFallingDown)
					end
				end
			end
		})
	end)

	run(function() -- DropTools
		local DropTools
				
		local function Parent(Obj, Parent)
			Obj.Parent = Parent
			local TimeOut = os.clock() + 0.2
			repeat task.wait() until Obj.Parent == Parent or not DropTools.Enabled or os.clock() >= TimeOut
			Obj.Parent = workspace
		end
		
		local function ToolAdded(Tool)
			if EntityLib.Alive and Tool:IsA('Tool') then
				task.defer(Parent, Tool, EntityLib.Character)
			end
		end
		
		local function BackpackAdded(Backpack)
			if Backpack:IsA('Backpack') then
				DropTools:Clean(Backpack.ChildAdded:Connect(ToolAdded))
				
				for _, Obj in Backpack:GetChildren() do
					if Obj:IsA('Tool') then
						ToolAdded(Obj)
					end
				end
			end
		end
		
		local function LocalAdded()
			DropTools:Clean(EntityLib.Character.ChildAdded:Connect(ToolAdded))
		
			local Tool = EntityLib.Character:FindFirstChildOfClass('Tool')
			if Tool then
				ToolAdded(Tool)
			end
		end
		
		DropTools = PlayerCategory:CreateModule({
			Name = 'DropTools',
			Tooltip = 'Drops all the tools in your backpack',
			Function = function(Enabled)
				DropTools:Clean(localPlayer.ChildAdded:Connect(BackpackAdded))
				DropTools:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
		
				if EntityLib.Alive then
					LocalAdded()
				end
		
				local Backpack = localPlayer:FindFirstChildOfClass('Backpack')
				if Backpack then
					BackpackAdded(Backpack)
				end
			end,
		})
	end)

	run(function() -- EmoteClip
		local Thread
		local Con
		
		PlayerCategory:CreateButton({
			Name = 'EmoteClip',
			Tooltip = 'Clips through walls using /e dance2',
			Function = function()
				if Thread then
					task.cancel(Thread)
					Thread = nil
				end
				if Con then
					Con:Disconnect()
					Con = nil
				end
		
				local TargetTextChannel = TextChatService.ChatInputBarConfiguration.TargetTextChannel
				task.spawn(TargetTextChannel.SendAsync, TargetTextChannel, '/e dance2')
		
				Thread = task.delay(0.75, function()
					local Components = {camera.CFrame:GetComponents()}
		
					camera.CFrame *= CFrame.Angles(0, math.rad(90), 0)
		
					task.wait(1 / 60)
		
					camera.CFrame = CFrame.new(camera.CFrame.X, camera.CFrame.Y, camera.CFrame.Z, table.unpack(Components, 4, 12))
		
					Thread = nil
					if Con then
						Con:Disconnect()
						Con = nil
					end
				end)
		
				Con = RunService.PostSimulation:Connect(function()
					if Thread and EntityLib.Alive and EntityLib.Humanoid.MoveDirection ~= vector.zero then
						task.cancel(Thread)
						Thread = nil
						Con:Disconnect()
						Con = nil
					end
				end)
			end
		})
	end)

	run(function() -- Fling
		local Fling, Method, Range, Speed, SkipTime
		
		local regularOffset = vector.create(0, 10000, 0)
		local skipDuration = 10
		
		local function getPingSeconds()
			return (Stats.PerformanceStats.Ping:GetValue() / 1000) + 0.5
		end
		
		local flungEntities = {}
		local skippedEntities = {}
		local currentTarget = nil
		local targetStartTime = 0
		local targetSwitchCooldown = 0
		
		local rayParams = RaycastParams.new()
		rayParams.RespectCanCollide = true
		
		local function predictPosition(entity, Ping)
			local root = entity.Root
			local position = root.Position
			local velocity = root.AssemblyLinearVelocity
		
			local predictedPosition = position + (velocity * Ping)
		
			if velocity.Y > 0 then
				predictedPosition = predictedPosition + (vector.yAxis * velocity.Y * Ping * 0.5)
			end
		
			local horizontalVel = velocity * vector.hort
			predictedPosition = predictedPosition + (horizontalVel * Ping * 0.3)
		
			return predictedPosition
		end
		
		local function updateCooldown(entity, isZero)
			local character = entity.Character
			local now = os.clock()
		
			flungEntities[character] = {
				TimeOut = now + (isZero and 1.5 or 4),
				WasZero = isZero,
				LastSeen = now
			}
		end
		
		local function isSkipped(entity)
			local expires = skippedEntities[entity.Character]
			return expires ~= nil and os.clock() < expires
		end
		
		local function cleanUpFlungEntities()
			local now = os.clock()
			for character, info in flungEntities do
				if now - info.LastSeen > 10 then
					flungEntities[character] = nil
				end
			end
			for character, expires in skippedEntities do
				if now >= expires then
					skippedEntities[character] = nil
				end
			end
		end
		
		local function findTarget()
			local closest = EntityLib:GetClosestEntity({
				Range = Range.Value,
				Players = true,
				NPCs = false
			})
			
			if not closest then return end
			if not isSkipped(closest) then
				return closest
			end
		
			local MyPosition = EntityLib.Root.Position
			local closestEntity, closestDistance = nil, Range.Value
		
			for _, entity in EntityLib.List do
				if entity.Character and entity.Root and entity.Character ~= EntityLib.Character and not isSkipped(entity) then
					local Dist = vector.magnitude(entity.Root.Position - MyPosition)
					if Dist <= closestDistance then
						closestEntity = entity
						closestDistance = Dist
					end
				end
			end
		
			return closestEntity
		end
		
		local Methods = {
			Regular = {
				Function = function()
					local oldVel = EntityLib.Root.AssemblyLinearVelocity
		
					EntityLib.Root.AssemblyLinearVelocity = oldVel * 10000 + regularOffset
		
					RunService.PreRender:Wait()
		
					if EntityLib.Alive then
						EntityLib.Root.AssemblyLinearVelocity = oldVel
					end
				end
			},
			HeatSeeker = {
				Init = function()
					currentTarget = nil
					targetStartTime = 0
					targetSwitchCooldown = 0
					table.clear(skippedEntities)
				end,
				Function = function()
					local now = os.clock()
		
					if now % 2 < 0.016 then
						cleanUpFlungEntities()
					end
		
					if targetSwitchCooldown > 0 then
						targetSwitchCooldown = math.max(0, targetSwitchCooldown - 0.016)
					end
		
					if currentTarget and isSkipped(currentTarget) then
						currentTarget = nil
					end
		
					local entity = findTarget()
					if not entity then return end
		
					if currentTarget and currentTarget.Character ~= entity.Character then
						if targetSwitchCooldown > 0 then
							entity = currentTarget
						else
							targetSwitchCooldown = 0.5
						end
					end
		
					if not currentTarget or currentTarget.Character ~= entity.Character then
						targetStartTime = now
					end
					currentTarget = entity
		
					if now - targetStartTime > SkipTime.Value then
						skippedEntities[entity.Character] = now + skipDuration
						currentTarget = nil
						targetStartTime = 0
						return
					end
		
					local oldVel = EntityLib.Root.AssemblyLinearVelocity
					local oldCFrame = EntityLib.Root.CFrame
					local Ping = getPingSeconds()
		
					local predictedPositions = predictPosition(entity, Ping)
					local direction = predictedPositions - oldCFrame.Position
		
					if direction.Y < 0 then
						local IgnoreList = {EntityLib.Character, entity.Character}
						for _, OtherEntity in EntityLib.List do
							table.insert(IgnoreList, OtherEntity.Character)
						end
						rayParams.FilterDescendantsInstances = IgnoreList
		
						local ray = workspace:Raycast(oldCFrame.Position, direction, rayParams)
						if ray then
							predictedPositions = vector.create(
								predictedPositions.X,
								math.max(predictedPositions.Y, ray.Position.Y + EntityLib.HipHeight),
								predictedPositions.Z
							)
							direction = predictedPositions - oldCFrame.Position
						end
					end
		
					local Distance = direction.Magnitude
					if Distance < 0.1 then return end
		
					local unitDirection = direction / Distance
					local isZero = entity.Root.AssemblyLinearVelocity.Magnitude < 0.1
		
					local MaxSpeed = Speed.Value
					local ChaseSpeed = math.clamp(Distance * 10, 30, MaxSpeed)
		
					local yVel = oldVel.Y
					if direction.Y < -1 then
						yVel = math.min(oldVel.Y, unitDirection.Y * ChaseSpeed)
					end
		
					local chaseVel = vector.create(
						unitDirection.X * ChaseSpeed,
						yVel,
						unitDirection.Z * ChaseSpeed
					)
		
					EntityLib.Root.AssemblyLinearVelocity = chaseVel * 10000 + unitDirection * 10000
		
					RunService.PreRender:Wait()
		
					if EntityLib.Alive then
						EntityLib.Root.AssemblyLinearVelocity = chaseVel
					end
		
					updateCooldown(entity, isZero)
				end
			}
		}
		
		Fling = PlayerCategory:CreateModule({
			Name = 'Fling',
			Tooltip = 'Flings players when you touch them',
			Function = function(Enabled)
				if Enabled then
					if Modules.Phase then
						Modules.Phase:Enable(true)
					end
		
					if const init = Methods[Method.Value].Init then
						init()
					end
		
					Fling:Clean(RunService.PostSimulation:Connect(function()
						if EntityLib.Alive then
							Methods[Method.Value].Function()
						end
					end))
				else
					table.clear(flungEntities)
					table.clear(skippedEntities)
					currentTarget = nil
					targetStartTime = 0
					targetSwitchCooldown = 0
				end
			end
		})
		
		Method = Fling:CreateDropdown({
			Name = 'Method',
			List = {'Regular', 'HeatSeeker'},
			Tooltip = 'Regular - Just regular fling.\nHeatSeeker - Automatically directs your velocity towards the closest player.',
			Restart = true
		})
		
		Range = Method:BindSliderTo('HeatSeeker', {
			Name = 'Range',
			Default = 10,
			Min = 1,
			Max = 30
		})
		
		Speed = Method:BindSliderTo('HeatSeeker', {
			Name = 'Speed',
			Default = 100,
			Min = 30,
			Max = 250
		})
		
		SkipTime = Method:BindSliderTo('HeatSeeker', {
			Name = 'Skip Time',
			Default = 3,
			Min = 1,
			Max = 10
		})
	end)

	run(function() -- HipHeight
		local HipHeight, Value
		local Old, db
		
		local function LocalAdded()
			Old = EntityLib.Humanoid.HipHeight
			EntityLib.Humanoid.HipHeight = Value.Value
			EntityLib.HipHeight = Value.Value + (EntityLib.Root.Size.Y / 2) + (EntityLib.Humanoid.RigType == Enum.HumanoidRigType.R6 and 2 or 0)
			HipHeight:Clean(EntityLib.Humanoid:GetPropertyChangedSignal('HipHeight'):Connect(function()
				if db then return end
				db = true
				Old = EntityLib.Humanoid.HipHeight
				EntityLib.Humanoid.HipHeight = Value.Value
				EntityLib.HipHeight = Value.Value + (EntityLib.Root.Size.Y / 2) + (EntityLib.Humanoid.RigType == Enum.HumanoidRigType.R6 and 2 or 0)
				db = nil
			end))
		end
		
		HipHeight = PlayerCategory:CreateModule({
			Name = 'HipHeight',
			Tooltip = 'Sets the hip height of your humanoid',
			Function = function(Enabled)
				if Enabled then
					HipHeight:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					if EntityLib.Alive then
						LocalAdded()
					end
				else
					if EntityLib.Alive then
						EntityLib.Humanoid.HipHeight = Old
						EntityLib.HipHeight = Old
					end
					Old, db = nil, nil
				end
			end
		})
		
		Value = HipHeight:CreateSlider({
			Name = 'Hip Height',
			Default = EntityLib.Alive and math.floor(EntityLib.Humanoid.HipHeight * 100) / 100 or 2,
			Min = 0,
			Max = 10,
			Decimal = 100,
			Function = function(Val)
				if HipHeight.Enabled and EntityLib.Alive then
					db = true
					EntityLib.Humanoid.HipHeight = Val
					db = nil
				end
			end
		})
	end)

	run(function() -- JumpPower
		local JumpPower, Value
		local db, db2, OldJumpPower, OldUseJumpPower
		
		local function LocalAdded()
			OldJumpPower, OldUseJumpPower = EntityLib.Humanoid.JumpPower, EntityLib.Humanoid.UseJumpPower
			EntityLib.Humanoid.JumpPower = Value.Value
			EntityLib.Humanoid.UseJumpPower = true
		
			JumpPower:Clean(EntityLib.Humanoid:GetPropertyChangedSignal('JumpPower'):Connect(function()
				if db then return end
				db = true
				OldJumpPower = EntityLib.Humanoid.JumpPower
				EntityLib.Humanoid.JumpPower = Value.Value
				db = nil
			end))
		
			JumpPower:Clean(EntityLib.Humanoid:GetPropertyChangedSignal('UseJumpPower'):Connect(function()
				if db2 then return end
				db2 = true
				OldUseJumpPower = EntityLib.Humanoid.UseJumpPower
				EntityLib.Humanoid.UseJumpPower = true
				db2 = nil
			end))
		end
		
		JumpPower = PlayerCategory:CreateModule({
			Name = 'JumpPower',
			Tooltip = 'Sets the jump power of your humanoid',
			Function = function(Enabled)
				if Enabled then
					if EntityLib.Alive then
						LocalAdded()
					end
					
					JumpPower:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
				else
					if EntityLib.Alive then
						if OldJumpPower then
							EntityLib.Humanoid.JumpPower = OldJumpPower
						end
						if OldUseJumpPower then
							EntityLib.Humanoid.UseJumpPower = OldUseJumpPower
						end
					end
				end
			end
		})
		
		Value = JumpPower:CreateSlider({
			Name = 'Jump Power',
			Default = 50,
			Min = 0,
			Max = 500,
			Function = function()
				if JumpPower.Enabled and EntityLib.Alive then
					db, db2 = true, true
					EntityLib.Humanoid.JumpPower = Value.Value
					EntityLib.Humanoid.UseJumpPower = true
					db, db2 = nil, nil
				end
			end
		})
	end)

	run(function() -- MaxSlopeAngle
		local MaxSlopeAngle, Value
		local Old, db
		
		local function LocalAdded()
			Old = EntityLib.Humanoid.MaxSlopeAngle
			EntityLib.Humanoid.MaxSlopeAngle = Value.Value
			MaxSlopeAngle:Clean(EntityLib.Humanoid:GetPropertyChangedSignal('MaxSlopeAngle'):Connect(function()
				if db then return end
				db = true
				Old = EntityLib.Humanoid.MaxSlopeAngle
				EntityLib.Humanoid.MaxSlopeAngle = Value.Value
				db = nil
			end))
		end
		
		MaxSlopeAngle = PlayerCategory:CreateModule({
			Name = 'MaxSlopeAngle',
			Tooltip = 'Sets the max angle you can climb up slopes',
			Function = function(Enabled)
				if Enabled then
					if EntityLib.Alive then
						LocalAdded()
					end
					MaxSlopeAngle:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
				else
					if EntityLib.Alive then
						EntityLib.Humanoid.MaxSlopeAngle = Old
					end
					Old, db = nil, nil
				end
			end
		})
		
		Value = MaxSlopeAngle:CreateSlider({
			Name = 'Angle',
			Default = 90,
			Min = 0,
			Max = 90,
			Decimal = 10,
			Function = function(Val)
				if MaxSlopeAngle.Enabled and EntityLib.Alive then
					db = true
					EntityLib.Humanoid.MaxSlopeAngle = Val
					db = nil
				end
			end
		})
	end)

	run(function() -- Phase
		local Phase, Method
				
		local Modified = {}
		
		local Params = OverlapParams.new()
		Params.MaxParts = 9e9
		
		local Functions = {
			Character = function()
				for _, Part in EntityLib.Character:QueryDescendants('BasePart[CanCollide = true]') do
					Modified[Part] = true
					Part.CanCollide = false
				end
			end,
			Part = function()
				local IgnoreList = {EntityLib.Character}
				for _, Entity in EntityLib.List do
					table.insert(IgnoreList, Entity.Character)
				end
				Params.FilterDescendantsInstances = IgnoreList
		
				local TouchingParts = workspace:GetPartBoundsInBox(EntityLib.Root.CFrame, vector.create(7, EntityLib.HipHeight, 7), Params)
				for Part in Modified do
					if not table.find(TouchingParts, Part) then
						Part.CanCollide = true
						Modified[Part] = nil
					end
				end
				for _, Part in TouchingParts do
					if Part.CanCollide then
						Modified[Part] = true
						Part.CanCollide = false
					end
				end
			end
		}
		
		Phase = PlayerCategory:CreateModule({
			Name = 'Phase',
			Tooltip = 'Allows you to phase through walls',
			Function = function(Enabled)
				if Enabled then
					Phase:Clean(RunService.PreSimulation:Connect(function()
						if EntityLib.Alive then
							Functions[Method.Value]()
						end
					end))
				else
					for Part in Modified do
						Part.CanCollide = true
					end
					table.clear(Modified)
				end
			end,
		})
		
		Method = Phase:CreateDropdown({
			Name = 'Method',
			List = {'Character', 'Part'},
			Tooltip = 'Character - Disables the collision of your character.\nPart - Disables the collision of parts around you',
			Restart = true
		})
	end)

	run(function() -- StateSpoofer
		local StateSpoofer, State, SpoofJump, JumpValue
				
		StateSpoofer = PlayerCategory:CreateModule({
			Name = 'StateSpoofer',
			Tooltip = 'Spoofs humanoid states on the server',
			Enabled = function()
				if not sethiddenproperty then NotifyPoopSploit('sethiddenproperty'); return end
		
				StateSpoofer:Clean(RunService.PostSimulation:Connect(function()
					if EntityLib.Alive then
						if State.Value ~= 'None' then
							sethiddenproperty(EntityLib.Humanoid, 'NetworkHumanoidState', Enum.HumanoidStateType[State.Value].Value)
						end
		
						if SpoofJump.Enabled then
							sethiddenproperty(EntityLib.Humanoid, 'JumpReplicate', JumpValue.Enabled)
						end
					end
				end))
			end,
		})
		
		local List = {'None'}
		for _, StateType in Enum.HumanoidStateType:GetEnumItems() do
			if StateType.Name ~= 'None' then
				table.insert(List, StateType.Name)
			end
		end
		
		State = StateSpoofer:CreateDropdown({
			Name = 'Humanoid State',
			List = List
		})
		
		SpoofJump = StateSpoofer:CreateToggle({
			Name = 'Spoof Jump',
			Tooltip = 'Spoofs your Humanoid.Jump property',
		})
		
		JumpValue = SpoofJump:CreateToggle({
			Name = 'Jump Value',
			Tooltip = 'Value to spoof Humanoid.Jump to'
		})
	end)
end)

run(function() -- Movement
	run(function() -- AirJump
		local AirJump, Hold, JumpInterval, CustomJump, JumpPower
				
		local function Jump()
			if CustomJump.Enabled then
				local oldVel = EntityLib.Root.AssemblyLinearVelocity
				EntityLib.Root.AssemblyLinearVelocity = vector.create(oldVel.X, JumpPower.Value, oldVel.Z)
			else
				EntityLib.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
			end
		end
		
		AirJump = Movement:CreateModule({
			Name = 'AirJump',
			Tooltip = 'Allows you to jump midair',
			Enabled = function()
				AirJump:Clean(InputService.InputBegan:Connect(function(input)
					if input.KeyCode == Enum.KeyCode.Space and EntityLib.Alive and not InputService:GetFocusedTextBox() then
						if Hold.Enabled then
							repeat
								if EntityLib.Humanoid.FloorMaterial == Enum.Material.Air then
									Jump()
									task.wait(JumpInterval.Value)
								else
									RunService.PostSimulation:Wait()
								end
							until not AirJump.Enabled or not Hold.Enabled or not EntityLib.Alive or not InputService:IsKeyDown(Enum.KeyCode.Space)
						elseif EntityLib.Humanoid.FloorMaterial == Enum.Material.Air then
							Jump()
						end
					end
				end))
			end
		})
		
		Hold = AirJump:CreateToggle({
			Name = 'Hold',
			Tooltip = 'Allows you to hold jump instead of spamming it',
		})
		
		JumpInterval = Hold:CreateSlider({
			Name = 'Jump Interval',
			Default = 0.1,
			Min = 0,
			Max = 1,
			Decimal = 100
		})
		
		CustomJump = AirJump:CreateToggle({
			Name = 'Custom Jump',
			Tooltip = 'Allows you to have a custom air jump',
		})
		
		JumpPower = CustomJump:CreateSlider({
			Name = 'Jump Power',
			Default = 35,
			Min = 5,
			Max = 70
		})
	end)

	run(function() -- ClickTP
		local ClickTP, Keybind
				
		local rayParams = RaycastParams.new()
		rayParams.RespectCanCollide = true
		
		ClickTP = Movement:CreateModule({
			Name = 'ClickTP',
			Tooltip = 'Teleports you to your mouse\'s location when you click while holding your keybind',
			Enabled = function()
				ClickTP:Clean(InputService.InputBegan:Connect(function(Input)
					if InputService:GetFocusedTextBox() or not EntityLib.Alive then return end
					if Input.UserInputType == Enum.UserInputType.MouseButton1 and Keybind:IsPressed() then
						rayParams.FilterDescendantsInstances = {EntityLib.Character}
		
						local mouseLocation = getMouseLocation()
						local mouseRay = camera:ViewportPointToRay(mouseLocation.X, mouseLocation.Y)
						local ray = workspace:Raycast(mouseRay.Origin, mouseRay.Direction * 9e9, rayParams)
		
						if ray then
							local hitPos = ray.Position + vector.create(0, EntityLib.HipHeight, 0)
							local _, Y = CFrame.lookAt(EntityLib.Root.Position, hitPos):ToOrientation()
							EntityLib.Root.CFrame = CFrame.new(hitPos) * CFrame.Angles(0, Y, 0)
						end
					end
				end))
			end
		})
		
		Keybind = ClickTP:CreateKeybind({
			Name = 'Teleport',
			Keybind = 'R'
		})
	end)

	run(function() -- ClientFly
		local ClientFly, MoveMethod, HortSpeed, VertSpeed, AlignCharacter, TPBack
		local OriginTracer, TracerColor, TracerThickness, Preset
		local UpKeybind, DownKeybind
		
		const POSITION_PRESETS = {
			TopLeft = Path2DControlPoint.new(UDim2.fromScale(0, 0)),
			Top = Path2DControlPoint.new(UDim2.fromScale(0.5, 0)),
			TopRight = Path2DControlPoint.new(UDim2.fromScale(1, 0)),
			Left = Path2DControlPoint.new(UDim2.fromScale(0, 0.5)),
			Middle = Path2DControlPoint.new(UDim2.fromScale(0.5, 0.5)),
			Right = Path2DControlPoint.new(UDim2.fromScale(1, 0.5)),
			BottomLeft = Path2DControlPoint.new(UDim2.fromScale(0, 1)),
			Bottom = Path2DControlPoint.new(UDim2.fromScale(0.5, 1)),
			BottomRight = Path2DControlPoint.new(UDim2.fromScale(1, 1)),
		}
		
		const currentControlPoints = {
			[1] = POSITION_PRESETS.Bottom,
			[2] = Path2DControlPoint.new()
		}
		
		local movementKeys = {
			W = 0,
			A = 0,
			S = 0,
			D = 0,
		}
		
		local e, q
		
		local function getHortVel()
			const cframe = camera.CFrame
			const direction = if MoveMethod.Value == 'Camera' then ((cframe.RightVector * (movementKeys.D - movementKeys.A)) + (cframe.LookVector * (movementKeys.W - movementKeys.S))) else EntityLib.Humanoid.MoveDirection
			return direction * HortSpeed.Value
		end
		
		local function getVertVel()
			const direction = if MoveMethod.Value == 'Camera' then (camera.CFrame.UpVector * (e - q)) * VertSpeed.Value else vector.fromY(e - q)
			return direction * VertSpeed.Value
		end
		
		local oldCFrame
		
		ClientFly = Movement:CreateModule({
			Name = 'ClientFly',
			Tooltip = 'Works like normal fly except it only updates your position client-sided',
			Function = function(enabled)
				if enabled then
					if const fly = Modules.Fly then
						fly:Disable()
					end
		
					local gui = ClientFly:CreateInstance('ScreenGui', 'ScreenGui', {
						IgnoreGuiInset = true,
						Name = 'ClientFly_Tracers',
						Parent = TidalWave.Gui
					})
		
					local tracer = ClientFly:CreateInstance('Path2D', 'Tracer', {
						Name = 'OriginalLocation',
						Color3 = TracerColor.Color,
						Thickness = TracerThickness.Value,
						Visible = false,
						Parent = gui
					})
		
					for key in movementKeys do
						movementKeys[key] = InputService:IsKeyDown(Enum.KeyCode[key]) and 1 or 0
					end
		
					e = UpKeybind:IsPressed() and 1 or 0
					q = DownKeybind:IsPressed() and 1 or 0
		
					ClientFly:Clean(RunService.PreRender:Connect(function()
						if EntityLib.Alive then
							if not oldCFrame then
								oldCFrame = EntityLib.Root.CFrame
							end
		
							if OriginTracer.Enabled then
								local screenPoint, visible = camera:WorldToViewportPoint(oldCFrame.Position)
								if visible then
									if Preset.Value == 'Mouse' then
										local mouseLocation = getMouseLocation()
										currentControlPoints[1].Position = UDim2.fromOffset(mouseLocation.X, mouseLocation.Y)
									end
		
									currentControlPoints[2].Position = UDim2.fromOffset(screenPoint.X, screenPoint.Y)
		
									tracer:SetControlPoints(currentControlPoints)
								end
		
								tracer.Visible = visible
							else
								tracer.Visible = false
							end
						else
							oldCFrame = nil
						end
					end))
		
					ClientFly:Clean(RunService.PreSimulation:Connect(function(delta)
						if EntityLib.Alive then
							const root = EntityLib.Root
							root.Anchored = true
							
							const vel = (getHortVel() + getVertVel()) * delta
							if AlignCharacter.Enabled then
								root.CFrame = CFrame.lookAlong(root.Position + vel, camera.CFrame.LookVector)
							else
								root.CFrame += vel
							end
						end
					end))
		
					ClientFly:Clean(UpKeybind.Triggered:Connect(function(pressed)
						e = pressed and 1 or 0
					end))
					ClientFly:Clean(DownKeybind.Triggered:Connect(function(pressed)
						q = pressed and 1 or 0
					end))
		
					for i = 1, 0, -1 do
						local signal = i == 1 and InputService.InputBegan or InputService.InputEnded
						ClientFly:Clean(signal:Connect(function(input)
							if i == 1 and InputService:GetFocusedTextBox() then return end
							const name = input.KeyCode.Name
							if movementKeys[name] then
								movementKeys[name] = i
							end
						end))
					end
				else
					if EntityLib.Alive then
						if TPBack.Enabled then
							EntityLib.Root.CFrame = oldCFrame
						end
						EntityLib.Root.Anchored = false
					end
		
					oldCFrame = nil
				end
			end,
		})
		
		local function updateTracer()
			local tracer = ClientFly:GetInstance('Tracer')
			if tracer then
				tracer.Color3 = TracerColor.Color
				tracer.Thickness = TracerThickness.Value
			end
		end
		
		HortSpeed = ClientFly:CreateSlider({
			Name = 'Horizontal Speed',
			Default = 50,
			Min = 0,
			Max = 500,
		})
		
		VertSpeed = ClientFly:CreateSlider({
			Name = 'Vertical Speed',
			Default = 50,
			Min = 0,
			Max = 500,
		})
		
		MoveMethod = ClientFly:CreateDropdown({
			Name = 'Move Method',
			List = {'MoveDirection', 'Camera'}
		})
		
		AlignCharacter = ClientFly:CreateToggle({
			Name = 'Align Character',
			Tooltip = 'Aligns your character with your camera.',
		})
		
		TPBack = ClientFly:CreateToggle({
			Name = 'TP Back',
			Tooltip = 'Teleports you to the original location you started flying at',
		})
		
		OriginTracer = ClientFly:CreateToggle({
			Name = 'Origin Tracer',
			Tooltip = 'Creates a tracer pointing to the location you started flying at',
		})
		
		TracerColor = OriginTracer:CreateColorPicker({
			Name = 'Tracer Color',
			Function = updateTracer
		})
		
		TracerThickness = OriginTracer:CreateSlider({
			Name = 'Tracer Thickness',
			Default = 1,
			Min = 1,
			Max = 5,
			Function = updateTracer,
		})
		
		Preset = OriginTracer:CreateDropdown({
			Name = 'Position',
			List = {'Bottom', 'Bottom Left', 'Bottom Right', 'Top Left', 'Top', 'Top Right', 'Left', 'Middle', 'Right', 'Mouse'},
			Function = function(val)
				if val ~= 'Mouse' then
					currentControlPoints[1].Position = POSITION_PRESETS[val]
				end
			end
		})
		
		UpKeybind = ClientFly:CreateKeybind({
			Name = 'Up',
			Keybind = 'E',
			Secondary = true,
		})
		
		DownKeybind = ClientFly:CreateKeybind({
			Name = 'Down',
			Keybind = 'Q',
			Secondary = true,
		})
	end)

	run(function() -- FastClimb
		local FastClimb, Speed, Method, ResetVel
				
		local wasVelocityModified = false
		
		local methods = {
			Velocity = function()
				if math.abs(EntityLib.Root.AssemblyLinearVelocity.Y) >= (wasVelocityModified and Speed.Value or EntityLib.Humanoid.WalkSpeed) / 10 then
					wasVelocityModified = true
					local vel = EntityLib.Root.AssemblyLinearVelocity
					local direction = math.sign(EntityLib.Root.AssemblyLinearVelocity.Y)
					EntityLib.Root.AssemblyLinearVelocity = vector.create(vel.X, direction * Speed.Value, vel.Z)
				else
					wasVelocityModified = false
				end
			end,
		}
		
		FastClimb = Movement:CreateModule({
			Name = 'FastClimb',
			Tooltip = 'Increases the speed at which you climb ladders',
			Enabled = function()
				local didClimb
				FastClimb:Clean(RunService.PreSimulation:Connect(function(delta)
					if not EntityLib.Alive then return end
					local state = EntityLib.Humanoid:GetState()
					if state == Enum.HumanoidStateType.Climbing then
						if EntityLib.Humanoid.MoveDirection ~= vector.zero then
							methods[Method.Value](delta)
							didClimb = true
						end
					elseif didClimb then
						if Method.Value == 'Velocity' and ResetVel.Enabled then
							const vel = EntityLib.Root.AssemblyLinearVelocity
							EntityLib.Root.AssemblyLinearVelocity = vector.create(vel.X, 16, vel.X)
						end
						didClimb = false
						wasVelocityModified = false
					end
				end))
			end,
			ExtraText = function()
				return Method.Value
			end,
		})
		
		Speed = FastClimb:CreateSlider({
			Name = 'Speed',
			Default = 20,
			Min = 1,
			Max = 200
		})
		
		Method = FastClimb:CreateDropdown({
			Name = 'Method',
			List = {'Velocity'},
			Tooltip = 'Velocity - Increases the Y velocity of your character.',
		})
		
		ResetVel = Method:BindToggleTo('Velocity', {
			Name = 'Reset Y Velocity',
			Tooltip = 'Resets your Y velocity to zero after climbing a ladder',
		})
	end)

	run(function() -- Float
		local Float, Method, Color, Transparency, UpOffset, DownOffset, UpSpeed, DownSpeed, UpKeybind, DownKeybind
		
		local e, q, eDown, qDown
		local part
		
		Float = Movement:CreateModule({
			Name = 'Float',
			Tooltip = 'Uses various different methods to make you float',
			Function = function(Enabled)
				if Enabled then
					eDown, qDown = UpKeybind:IsPressed(), DownKeybind:IsPressed()
					e, q = eDown and 1 or 0, qDown and 1 or 0
		
					if Method.Value == 'Part' then
						part = Float:CreateInstance('Part', 'Part', {
							Color = Color.Color,
							Transparency = Transparency.Value,
							Size = vector.create(2, 0.2, 2),
							Anchored = true,
							CanTouch = false,
							CanQuery = false,
							CastShadow = false,
							AudioCanCollide = false,
							Parent = workspace
						})
						
						Float:Clean(RunService.PostSimulation:Connect(function()
							if not EntityLib.Alive then return end
							local offset = (EntityLib.HipHeight - EntityLib.Root.Size.Y)
							local y = -(EntityLib.HipHeight + 0.1) + ((e - q) * offset) + ((eDown and UpOffset.Value or 0) - (qDown and DownOffset.Value or 0))
							part.CFrame = EntityLib.Root.CFrame * CFrame.new(0, y, 0)
						end))
					else
						local attachment, linearVelocity
		
						local function localAdded()
							attachment = Float:CreateInstance('Attachment', 'Attachment', {
								Name = 'RootAttachment',
								WorldPosition = EntityLib.Root.AssemblyCenterOfMass,
								Parent = EntityLib.Root
							})
		
							linearVelocity = Float:CreateInstance('LinearVelocity', 'LinearVelocity', {
								VelocityConstraintMode = Enum.VelocityConstraintMode.Line,
								LineDirection = vector.yAxis,
								ForceLimitsEnabled = false,
								LineVelocity = 0,
								Attachment0 = attachment,
								Enabled = false,
								Parent = workspace
							})
						end
		
						local function localRemoved()
							Float:RemoveInstance('Attachment')
							attachment = nil
						end
		
						if EntityLib.Alive then
							localAdded()
						end
		
						Float:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
						Float:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
						Float:Clean(RunService.PreSimulation:Connect(function()
							if not (EntityLib.Alive and attachment and linearVelocity) then return end
							if (eDown or qDown) or (EntityLib.Humanoid.FloorMaterial == Enum.Material.Air and EntityLib.Root.AssemblyLinearVelocity.Y <= 0) then
								local vel = (e * UpSpeed.Value) - (q * DownSpeed.Value)
								if vel < 0 and EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air then
									linearVelocity.LineVelocity = 0
								else
									linearVelocity.LineVelocity = vel
									attachment.WorldPosition = EntityLib.Root.AssemblyCenterOfMass
									linearVelocity.Enabled = true
								end
							elseif EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air then
								linearVelocity.Enabled = false
							else
								linearVelocity.LineVelocity = 0
							end
						end))
					end
		
					for i = 1, 0, -1 do
						local Signal = i == 1 and InputService.InputBegan or InputService.InputEnded
						Float:Clean(Signal:Connect(function(Input)
							if i == 1 and InputService:GetFocusedTextBox() then return end
							if UpKeybind:Check(Input) then
								e = i
								eDown = e == 1
							elseif DownKeybind:Check(Input) then
								q = i
								qDown = q == 1
							end
						end))
					end
				else
					part = nil
				end
			end,
			ExtraText = function()
				return Method.Value
			end,
		})
		
		Method = Float:CreateDropdown({
			Name = 'Method',
			List = {'Part', 'LinearVelocity'},
			Restart = true
		})
		
		UpOffset = Method:BindSliderTo('Part', {
			Name = 'Up Offset',
			Default = 0,
			Min = 0,
			Max = 1,
			Decimal = 1000
		})
		
		DownOffset = Method:BindSliderTo('Part', {
			Name = 'Down Offset',
			Default = 0,
			Min = 0,
			Max = 1,
			Decimal = 1000
		})
		
		Color = Method:BindColorPickerTo('Part', {
			Name = 'Color',
			Default = Color3.fromRGB(163, 162, 165),
			Function = function(color)
				if part then
					part.Color = color
				end
			end
		})
		
		Transparency = Method:BindTransparencySliderTo('Part', {
			Name = 'Transparency',
			Default = 1,
			Function = function(transparency)
				if part then
					part.Transparency = transparency
				end
			end
		})
		
		UpSpeed = Method:BindSliderTo('LinearVelocity', {	
			Name = 'Up Speed',
			Default = 20,
			Min = 1,
			Max = 100
		})
		
		DownSpeed = Method:BindSliderTo('LinearVelocity', {
			Name = 'Down Speed',
			Default = 20,
			Min = 1,
			Max = 100
		})
		
		UpKeybind = Float:CreateKeybind({
			Name = 'Up',
			Keybind = 'E',
			Secondary = true
		})
		
		DownKeybind = Float:CreateKeybind({
			Name = 'Down',
			Keybind = 'Q',
			Secondary = true
		})
	end)

	run(function() -- Fly
		local Fly, HortSpeed, VertSpeed, FlyMethod, FloatMethod, AlignMethod, MoveMethod, PlatformStand, Sit, SpoofJump, JumpValue, State, StateMode
		local UpKeybind, DownKeybind
		local UsePercentage, Percentage
		local UseLimits, MinSpeed, MaxSpeed
		local Shift, ShiftSpeed
		local ShiftUsePercentage, ShiftPercentage
		local UseShiftLimits, MinShiftSpeed, MaxShiftSpeed, ShiftKeybind
		
		local w, a, s, d, e, q, shiftPressed
		
		local function getCameraDirection()
			const cframe = camera.CFrame
			return (cframe.LookVector * (w - s)) + (cframe.RightVector * (d - a))
		end
		
		local function getMoveDirection()
			return if MoveMethod.Value == 'MoveDirection' then EntityLib.Humanoid.MoveDirection else getCameraDirection()
		end
		
		local function getVerticalDirection()
			return if MoveMethod.Value == 'MoveDirection' then vector.fromY(e - q) else camera.CFrame.UpVector * (e - q)
		end
		
		local function percentageToSpeed(percentage: number): number
			return EntityLib.Humanoid.WalkSpeed * (percentage / 100)
		end
		
		local function clampSpeed(speed: number): number
			local useShiftLimits = Shift.Enabled and shiftPressed and ShiftUsePercentage.Enabled and UseShiftLimits.Enabled
			local useNormalLimits = UsePercentage.Enabled and UseLimits.Enabled
		
			if useShiftLimits then
				return math.clamp(speed, MinShiftSpeed.Value, MaxShiftSpeed.Value)
			elseif useNormalLimits then
				return math.clamp(speed, MinSpeed.Value, MaxSpeed.Value)
			end
		
			return speed
		end
		
		local function calculateSpeed(): number
			local speed
			if Shift.Enabled and shiftPressed then
				speed = if ShiftUsePercentage.Enabled then percentageToSpeed(ShiftPercentage.Value) else ShiftSpeed.Value
			else
				speed = if UsePercentage.Enabled then percentageToSpeed(Percentage.Value) else HortSpeed.Value
			end
		
			return clampSpeed(speed)
		end
		
		local function getHortVel()
			return (targetStrafeVector or getMoveDirection()) * calculateSpeed()
		end
		
		local function getVertVel()
			local direction = getVerticalDirection()
			return direction * VertSpeed.Value
		end
		
		local function createHortLinearVelocity(Attachment)
			return Fly:CreateInstance('LinearVelocity', 'HortLinearVelocity', {
				ForceLimitMode = Enum.ForceLimitMode.PerAxis,
				MaxAxesForce = vector.huge,
				VectorVelocity = getHortVel(),
				Attachment0 = Attachment,
				Parent = workspace
			})
		end
		
		local function createVertLinearVelocity(Attachment)
			return Fly:CreateInstance('LinearVelocity', 'VertLinearVelocity', {
				ForceLimitMode = Enum.ForceLimitMode.PerAxis,
				MaxAxesForce = vector.huge,
				VectorVelocity = getVertVel(),
				Attachment0 = Attachment,
				Parent = workspace
			})
		end
		
		local flyMethods = {
			LinearVelocity = {
				Init = function()
					local attachment = createRootAttachment(Fly, 'HortAttachment')
					createHortLinearVelocity(attachment)
				end,
				Function = function()
					local attachment = Fly:GetInstance('HortAttachment') or createRootAttachment(Fly, 'HortAttachment')
					local hortLinearVelocity = Fly:GetInstance('HortLinearVelocity') or createHortLinearVelocity(attachment)
					if attachment and hortLinearVelocity then
						attachment.WorldPosition = EntityLib.Root.AssemblyCenterOfMass
						hortLinearVelocity.VectorVelocity = getHortVel()
					end
				end
			},
			Velocity = {
				Function = function()
					if const vertLinearVelocity = Fly:GetInstance('VertLinearVelocity') then
						vertLinearVelocity.VectorVelocity += getHortVel()
					else
						EntityLib.Root.AssemblyLinearVelocity = vector.modY(getHortVel(), EntityLib.Root.AssemblyLinearVelocity)
					end
				end,
			},
			CFrame = {
				Function = function(delta)
					EntityLib.Character:TranslateBy(getHortVel() * delta)
				end,
			},
		}
		
		local floatMethods = {
			LinearVelocity = {
				Init = function()
					local attachment = Fly:GetInstance('VertAttachment') or createRootAttachment(Fly, 'VertAttachment')
					createVertLinearVelocity(attachment)
				end,
				Function = function()
					const vertAttachment = Fly:GetInstance('VertAttachment') or createRootAttachment(Fly, 'VertAttachment')
					const vertLinearVelocity = Fly:GetInstance('VertLinearVelocity') or createVertLinearVelocity(vertAttachment)
					if const hortLinearVelocity = Fly:GetInstance('HortLinearVelocity') then
						if vertLinearVelocity then
							vertLinearVelocity.Enabled = false
						end
						hortLinearVelocity.VectorVelocity += getVertVel()
					else
						if vertLinearVelocity and vertAttachment then
							vertLinearVelocity.Enabled = true
							vertAttachment.WorldPosition = EntityLib.Root.AssemblyCenterOfMass
							vertLinearVelocity.VectorVelocity = getVertVel()
						end
					end
				end,
			},
			Velocity = {
				Function = function()
					if const hortLinearVelocity = Fly:GetInstance('HortLinearVelocity') then
						hortLinearVelocity.VectorVelocity += getVertVel()
					else
						EntityLib.Root.AssemblyLinearVelocity = getVertVel() + vector.yAxis
					end
				end,
			},
			CFrame = {
				Function = function(Delta)
					EntityLib.Root.AssemblyLinearVelocity = vector.yAxis
					EntityLib.Character:TranslateBy(getVertVel() * Delta)
				end
			}
		}
		
		local function CreateAlignOrientation(attachment)
			return Fly:CreateInstance('AlignOrientation', 'AlignOrientation', {
				Mode = Enum.OrientationAlignmentMode.OneAttachment,
				Attachment0 = attachment,
				RigidityEnabled = true,
				CFrame = camera.CFrame,
				Parent = workspace
			})
		end
		
		local AlignMethods = {
			AlignOrientation = {
				Init = function()
					local attachment = createRootAttachment(Fly, 'AlignAttachment')
					CreateAlignOrientation(attachment)
				end,
				Function = function()
					local attachment = Fly:GetInstance('AlignAttachment') or createRootAttachment(Fly, 'AlignAttachment')
					local alignOrientation = Fly:GetInstance('AlignOrientation') or CreateAlignOrientation(attachment)
					if attachment and alignOrientation then
						attachment.WorldPosition = EntityLib.Root.AssemblyCenterOfMass
						alignOrientation.CFrame = camera.CFrame
					end
				end,
			},
			CFrame = {
				Function = function()
					EntityLib.Root.CFrame = CFrame.lookAlong(EntityLib.Root.Position, camera.CFrame.LookVector)
					EntityLib.Root.AssemblyAngularVelocity = vector.zero
				end,
			}
		}
		
		local function LocalRemoved()
			updateFrictionItem('Fly')
			Fly:CleanUp()
			Fly:ClearInstances()
		end
		
		local function LocalAdded()
			LocalRemoved()
			local CurrentFlyMethod = flyMethods[FlyMethod.Value]
			if CurrentFlyMethod and CurrentFlyMethod.Init then
				CurrentFlyMethod.Init()
			end
		
			local CurrentFloatMethod = floatMethods[FloatMethod.Value]
			if CurrentFloatMethod and CurrentFloatMethod.Init then
				CurrentFloatMethod.Init()
			end
			
			local CurrentAlignMethod = AlignMethods[AlignMethod.Value]
			if CurrentAlignMethod and CurrentAlignMethod.Init then
				CurrentAlignMethod.Init()
			end
		end
		
		Fly = Movement:CreateModule({
			Name = 'Fly',
			Tooltip = 'Allows you to fly through the air using extra detected methods',
			Function = function(enabled)
				if enabled then
					const speed = Modules.Speed
					if speed and speed.DisableMovers then
						speed:DisableMovers()
					end
					if const LongJump = Modules.LongJump then
						LongJump:Disable(true)
					end
					if const HighJump = Modules.HighJump then
						HighJump:Disable(true)
					end
					
					w = InputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0
					a = InputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0
					s = InputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0
					d  = InputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0
					e = UpKeybind:IsPressed() and 1 or 0
					q = DownKeybind:IsPressed() and 1 or 0
					shiftPressed = ShiftKeybind:IsPressed()
			
					updateFrictionItem('Fly', FlyMethod.Value == 'Velocity')
			
					if EntityLib.Alive then
						LocalAdded()
					end
			
					Fly:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					Fly:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
					Fly:Clean(RunService.PreRender:Connect(function()
						if AlignMethod.Value ~= 'None' and EntityLib.Alive then
							AlignMethods[AlignMethod.Value].Function()
						end
					end))
			
					Fly:Clean(RunService.PreSimulation:Connect(function(Delta)
						if not EntityLib.Alive then return end
						if PlatformStand.Enabled then
							EntityLib.Humanoid.PlatformStand = true
						end
			
						if Sit.Enabled then
							EntityLib.Humanoid.Sit = true
						end
			
						if SpoofJump.Enabled then
							sethiddenproperty(EntityLib.Humanoid, 'JumpReplicate', JumpValue.Enabled)
						end
			
						if State.Value ~= 'None' then
							if StateMode.Value == 'Regular' then
								EntityLib.Humanoid:ChangeState(Enum.HumanoidStateType[State.Value])
							else
								sethiddenproperty(EntityLib.Humanoid, 'NetworkHumanoidState', Enum.HumanoidStateType[State.Value].Value)
							end
						end
			
						flyMethods[FlyMethod.Value].Function(Delta)
						floatMethods[FloatMethod.Value].Function(Delta)
					end))
					
					for i = 1, 0, -1 do
						local Signal = i == 1 and InputService.InputBegan or InputService.InputEnded
						Fly:Clean(Signal:Connect(function(Input)
							if i == 1 and InputService:GetFocusedTextBox() then return end
							if Input.KeyCode == Enum.KeyCode.W then
								w = i
							elseif Input.KeyCode == Enum.KeyCode.A then
								a = i
							elseif Input.KeyCode == Enum.KeyCode.S then
								s = i
							elseif Input.KeyCode == Enum.KeyCode.D then
								d = i
							end
						end))
					end
			
					Fly:Clean(UpKeybind.Triggered:Connect(function(Pressed)
						e = Pressed and 1 or 0
					end))
					Fly:Clean(DownKeybind.Triggered:Connect(function(Pressed)
						q = Pressed and 1 or 0
					end))
					Fly:Clean(ShiftKeybind.Triggered:Connect(function(Pressed)
						shiftPressed = Pressed
					end))
			
					bindFunctionToMobileJumpButton(Fly, function(pressed)
						e = pressed and 1 or 0
					end)
				else
					Modules.Speed:EnableMovers()
					updateFrictionItem('Fly')
					
					if EntityLib.Alive and PlatformStand.Enabled then
						EntityLib.Humanoid.PlatformStand = false
					end
			
					if EntityLib.Alive and Sit.Enabled then
						EntityLib.Humanoid.Sit = false
					end
			
					if EntityLib.Alive and State.Value ~= 'None' then
						EntityLib.Humanoid:ChangeState(EntityLib.Humanoid.FloorMaterial == Enum.Material.Air and Enum.HumanoidStateType.Freefall or Enum.HumanoidStateType.Running)
					end
			
					w, a, s, d, e, q = nil, nil, nil, nil, nil, nil
					shiftPressed = false
				end
			end,
			ExtraText = function()
				return FlyMethod.Value
			end,
		})
		
		UpKeybind = Fly:CreateKeybind({
			Name = 'Up',
			Keybind = 'E',
			Secondary = true
		})
		
		DownKeybind = Fly:CreateKeybind({
			Name = 'Down',
			Keybind = 'Q',
			Secondary = true
		})
		
		HortSpeed = Fly:CreateSlider({
			Name = 'Horizontal Speed',
			Default = 50,
			Min = 0,
			Max = 500,
		})
		
		VertSpeed = Fly:CreateSlider({
			Name = 'Vertical Speed',
			Default = 50,
			Min = 0,
			Max = 500,
		})
		
		FlyMethod = Fly:CreateDropdown({
			Name = 'Fly Method',
			List = {'LinearVelocity', 'Velocity', 'CFrame'},
			Tooltip = {
				'LinearVelocity - Uses a LinearVelocity object to modify your velocity.',
				'Velocity - Adjusts the velocity of your character.',
				'CFrame - Adjusts the position of your character',
			},
			Restart = true
		})
		
		FloatMethod = Fly:CreateDropdown({
			Name = 'Float Method',
			List = {'LinearVelocity', 'Velocity', 'CFrame'},
			Tooltip = {
				'LinearVelocity - Uses a LinearVelocity object to modify your velocity.',
				'Velocity - Adjusts the velocity of your character.',
				'CFrame - Adjusts the position of the character.',
			},
			Restart = true
		})
		
		AlignMethod = Fly:CreateDropdown({
			Name = 'Align Method',
			List = {'None', 'AlignOrientation', 'CFrame'},
			Tooltip = {
				'<b>Method to align your character with your camera.</b>\n',
				'AlignOrientation - Smoothly orientates your character.',
				'CFrame - Directly adjusts the orientation of your character.',
				'None - Doesn\'t align your character at all.',
			},
			Restart = true
		})
		
		MoveMethod = Fly:CreateDropdown({
			Name = 'Move Method',
			List = {'MoveDirection', 'Camera'},
			Tooltip = {
				'MoveDirection - Moves based off the move direction of your humanoid.',
				'Camera - Moves based off the look direction of your camera.',
			},
		})
		
		PlatformStand = Fly:CreateToggle({
			Name = 'Platform Stand',
			Tooltip = {
				'Puts your Humanoid into the PlatformStandind state',
				'Which disables regular physics allowing for smoother character alignment.',
				'(may cause detections)'
			},
			Function = function(enabled)
				if EntityLib.Alive and Fly.Enabled then
					EntityLib.Humanoid.PlatformStand = enabled
				end
			end
		})
		
		Sit = Fly:CreateToggle({
			Name = 'Sit',
			Tooltip = 'Makes your character sit while flying.',
			Function = function(enabled)
				if EntityLib.Alive and Fly.Enabled then
					EntityLib.Humanoid.Sit = enabled
				end
			end
		})
		
		SpoofJump = Fly:CreateToggle({
			Name = 'Spoof Jump',
			Tooltip = 'Spoofs your Humanoid.Jump property to the server, which is used to tell the server if you are currently holding jump.'
		})
		
		JumpValue = SpoofJump:CreateToggle({
			Name = 'Jump Value',
			Tooltip = 'Value to spoof Humanoid.Jump to'
		})
		
		State = Fly:CreateDropdown({
			Name = 'State',
			List = {'None', 'FallingDown', 'Ragdoll', 'GettingUp', 'Jumping', 'Swimming', 'Freefall', 'Flying', 'Landed', 'Running', 'RunningNoPhysics', 'StrafingNoPhysics', 'Climbing', 'Seated', 'Physics'},
			Function = function(Val)
				if Fly.Enabled and EntityLib.Alive and Val == 'None' then
					EntityLib.Humanoid:ChangeState(EntityLib.Humanoid.FloorMaterial == Enum.Material.Air and Enum.HumanoidStateType.Freefall or Enum.HumanoidStateType.Running)
				end
				StateMode:SetVisible(Val ~= 'None')
			end
		})
		
		StateMode = Fly:CreateDropdown({
			Name = 'State Mode',
			List = {'Regular', 'Spoof'},
			Tooltip = 'Regular - Changes your Humanoid\'s state normally.\nSpoof - Spoofs your Humanoid\'s state to the server, while not affecting your Humanoid\'s actual state.',
			Visible = false
		})
		
		UsePercentage = Fly:CreateToggle({
			Name = 'Use Percentage',
			Tooltip = 'Uses speed based off a percentage of your Humanoid\'s walk speed',
		})
		
		Percentage = UsePercentage:CreateSlider({
			Name = 'Percentage',
			Default = 110,
			Min = 0,
			Max = 200,
			Suffix = '%'
		})
		
		UseLimits = UsePercentage:CreateToggle({
			Name = 'Use Limits',
			Tooltip = 'Limits the speed calculated by Speed Percentage between the minimum and maximum values',
		})
		
		MinSpeed = UseLimits:CreateSlider({
			Name = 'Min Speed',
			Default = 0,
			Min = 0,
			Max = 32
		})
		
		MaxSpeed = UseLimits:CreateSlider({
			Name = 'Max Speed',
			Default = 32,
			Min = 0,
			Max = 64
		})
		
		Shift = Fly:CreateToggle({
			Name = 'Shift',
			Tooltip = 'Allows you to toggle a faster speed when holding your keybind'
		})
		
		ShiftSpeed = Shift:CreateSlider({
			Name = 'Shift Speed',
			Default = 32,
			Min = 16,
			Max = 200,
		})
		
		ShiftUsePercentage = Shift:CreateToggle({
			Name = 'Shift Use Percentage',
		})
		
		ShiftPercentage = ShiftUsePercentage:CreateSlider({
			Name = 'Shift Percentage',
			Default = 120,
			Min = 0,
			Max = 300,
			Suffix = '%',
		})
		
		UseShiftLimits = ShiftUsePercentage:CreateToggle({
			Name = 'Use Shift Limits',
			Tooltip = 'Limits the speed calculated by Speed Percentage between the minimum and maximum values'
		})
		
		MinShiftSpeed = UseShiftLimits:CreateSlider({
			Name = 'Min Shift Speed',
			Default = 0,
			Min = 0,
			Max = 32
		})
		
		MaxShiftSpeed = UseShiftLimits:CreateSlider({
			Name = 'Max Shift Speed',
			Default = 32,
			Min = 0,
			Max = 64
		})
		
		ShiftKeybind = Shift:CreateKeybind({
			Name = 'Shift',
			Keybind = 'LeftShift'
		})
	end)

	run(function() -- HighJump
		local HighJump, Method, JumpPower, ResetVelocity, CustomGravity, JumpingGravity, FallingGravity, AutoDisable
		
		local customVel
		local jumpPressed = false
		
		local function stepCFrame(delta)
			customVel -= (CustomGravity.Enabled and (customVel > 0 and JumpingGravity.Value or FallingGravity.Value) or workspace.Gravity) * delta
			EntityLib.Root.AssemblyLinearVelocity = vector.create(EntityLib.Root.AssemblyLinearVelocity.X, 0, EntityLib.Root.AssemblyLinearVelocity.Z)
			EntityLib.Character:TranslateBy(vector.create(0, customVel * delta, 0))
			RunService.PostSimulation:Wait()
			if not EntityLib.Alive then return end
			EntityLib.Root.AssemblyLinearVelocity = vector.create(EntityLib.Root.AssemblyLinearVelocity.X, 0, EntityLib.Root.AssemblyLinearVelocity.Z)
		end
		
		local function stepLinearVelocity(delta)
			customVel -= (CustomGravity.Enabled and (customVel > 0 and JumpingGravity.Value or FallingGravity.Value) or workspace.Gravity) * delta
			local linearVelocity, attachment = HighJump:GetInstance('LinearVelocity'), HighJump:GetInstance('Attachment')
			if linearVelocity and attachment then
				linearVelocity.LineVelocity = customVel
				attachment.WorldPosition = EntityLib.Root.AssemblyCenterOfMass
			end
		end
		
		local Methods = {
			LinearVelocity = {
				Init = function()
					if not EntityLib.Alive then return end
		
					customVel = JumpPower.Value
		
					local attachment = HighJump:CreateInstance('Attachment', 'Attachment', {
						Name = 'RootAttachment',
						WorldPosition = EntityLib.Root.AssemblyCenterOfMass,
						Parent = EntityLib.Root
					})
		
					HighJump:CreateInstance('LinearVelocity', 'LinearVelocity', {
						VelocityConstraintMode = Enum.VelocityConstraintMode.Line,
						LineDirection = vector.yAxis,
						ForceLimitsEnabled = false,
						LineVelocity = customVel,
						Attachment0 = attachment,
						Parent = workspace
					})
		
					const timeOut = os.clock() + 1
					repeat
						local delta = RunService.PreSimulation:Wait()
						if not EntityLib.Alive then break end
						stepLinearVelocity(delta)
						RunService.PostSimulation:Wait()
					until not HighJump.Enabled or not EntityLib.Alive or EntityLib.Humanoid.FloorMaterial == Enum.Material.Air or os.clock() >= timeOut
				end,
				Function = stepLinearVelocity
			},
			Velocity = {
				Init = function()
					if not EntityLib.Alive then return end
		
					EntityLib.Root.AssemblyLinearVelocity = vector.create(EntityLib.Root.AssemblyLinearVelocity.X, JumpPower.Value, EntityLib.Root.AssemblyLinearVelocity.Z)
					
					const timeOut = os.clock() + 1
					repeat
						RunService.PostSimulation:Wait()
					until not EntityLib.Alive or EntityLib.Humanoid.FloorMaterial == Enum.Material.Air or not HighJump.Enabled or os.clock() >= timeOut
				end,
				Function = function(delta)
					if CustomGravity.Enabled then
						EntityLib.Root.AssemblyLinearVelocity += vector.create(0, delta * (workspace.Gravity - (EntityLib.Root.AssemblyLinearVelocity.Y > 0 and JumpingGravity.Value or FallingGravity.Value)), 0)
					end
				end
			},
			CFrame = {
				Init = function()
					customVel = JumpPower.Value
					const timeOut = os.clock() + 1
					if not EntityLib.Alive then return end
					repeat
						local delta = RunService.PreSimulation:Wait()
						if not EntityLib.Alive then break end
						stepCFrame(delta)
						RunService.PostSimulation:Wait()
					until not HighJump.Enabled or not EntityLib.Alive or EntityLib.Humanoid.FloorMaterial == Enum.Material.Air or os.clock() >= timeOut
				end,
				Function = stepCFrame
			}
		}
		
		local function jump()
			if not EntityLib.Alive then return end
			if EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air then
				Methods[Method.Value].Init()
				if Methods[Method.Value].Function then
					repeat
						local delta = RunService.PreSimulation:Wait()
						if not EntityLib.Alive then break end
						Methods[Method.Value].Function(delta)
					until not HighJump.Enabled or EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air
				end
			end
			if HighJump.Enabled and AutoDisable.Enabled then
				HighJump:Toggle(true)
			end
		end
		
		local function localRemoved()
			HighJump:CleanUp()
		end
		
		local function localAdded()
			HighJump:Clean(EntityLib.Humanoid:GetPropertyChangedSignal('FloorMaterial'):Connect(function()
				if EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air and jumpPressed then
					jump()
				end
			end))
		end
		
		HighJump = Movement:CreateModule({
			Name = 'HighJump',
			Tooltip = 'Makes you jump high',
			Function = function(enabled)
				if enabled then
					if AutoDisable.Enabled then
						jump()
					else
						jumpPressed = false
			
						HighJump:Clean(InputService.InputBegan:Connect(function(input)
							if input.KeyCode == Enum.KeyCode.Space and not InputService:GetFocusedTextBox() then
								jumpPressed = true
								if EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air then
									jump()
								end
							end
						end))
			
						HighJump:Clean(InputService.InputEnded:Connect(function(input)
							if input.KeyCode == Enum.KeyCode.Space then
								jumpPressed = false
							end
						end))
			
						HighJump:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
						HighJump:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
						if EntityLib.Alive then
							localAdded()
						end
			
						bindFunctionToMobileJumpButton(HighJump, function(pressed)
							jumpPressed = pressed
							if jumpPressed and EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air then
								jump()
							end
						end)
					end
				else
					if ResetVelocity.Enabled and EntityLib.Alive and EntityLib.Root.AssemblyLinearVelocity.Y > 0 then
						const vel = EntityLib.Root.AssemblyLinearVelocity
						EntityLib.Root.AssemblyLinearVelocity = vector.create(vel.X, 0, vel.Z)
					end
				end
			end,
			ExtraText = function()
				return Method.Value
			end,
		})
		
		Method = HighJump:CreateDropdown({
			Name = 'Method',
			List = {'LinearVelocity', 'Velocity', 'CFrame'},
		})
		
		JumpPower = HighJump:CreateSlider({
			Name = 'Jump Power',
			Default = 100,
			Min = 1,
			Max = 250
		})
		
		ResetVelocity = Method:BindToggleToAllExcept('CFrame', {
			Name = 'Reset Velocity',
			Tooltip = 'Resets your Y velocity to zero after disabling HighJump.',
		})
		
		CustomGravity = HighJump:CreateToggle({
			Name = 'Custom Gravity',
			Tooltip = 'Enables custom gravity while doing a high jump.'
		})
		
		JumpingGravity = CustomGravity:CreateSlider({
			Name = 'Jumping Gravity',
			Default = 196.2,
			Min = 0,
			Max = 500,
			Decimal = 10,
		})
		
		FallingGravity = CustomGravity:CreateSlider({
			Name = 'Falling Gravity',
			Default = 196.2,
			Min = 0,
			Max = 500,
			Decimal = 10,
		})
		
		AutoDisable = HighJump:CreateToggle({
			Name = 'Auto Disable',
			Default = true,
			Function = function(enabled)
				if HighJump.Enabled then
					HighJump:Toggle(true)
					if not enabled then
						HighJump:Toggle(true)
					end
				end
			end
		})
	end)

	run(function() -- LongJump
		local LongJump, Method, Speed
		local CustomJump, CustomJumpPower, CustomJumpMethod, JumpPower
		local CustomGravity, JumpingGravity, FallingGravity, AutoDisable
		
		local jumpPressed = false
				
		local Methods = {
			LinearVelocity = {
				Init = function()
					local Attachment = LongJump:CreateInstance('Attachment', 'Attachment', {
						Name = 'RootAttachment',
						WorldPosition = EntityLib.Root.AssemblyCenterOfMass,
						Parent = EntityLib.Root
					})
					LongJump:CreateInstance('LinearVelocity', 'LinearVelocity', {
						ForceLimitMode = Enum.ForceLimitMode.PerAxis,
						MaxAxesForce = vector.hugeXZ,
						VectorVelocity = EntityLib.Humanoid.MoveDirection * Speed.Value,
						Attachment0 = Attachment,
						Parent = workspace
					})
				end,
				Function = function()
					local LinearVelocity, Attachment = LongJump:GetInstance('LinearVelocity'), LongJump:GetInstance('Attachment')
					if LinearVelocity and Attachment then
						Attachment.WorldPosition = EntityLib.Root.AssemblyCenterOfMass
						LinearVelocity.VectorVelocity = EntityLib.Humanoid.MoveDirection * Speed.Value
					end
				end,
			},
			Velocity = {
				Function = function()
					local MoveDirection = EntityLib.Humanoid.MoveDirection
					EntityLib.Root.AssemblyLinearVelocity = vector.create(MoveDirection.X * Speed.Value, EntityLib.Root.AssemblyLinearVelocity.Y, MoveDirection.Z * Speed.Value)
				end,
			},
			CFrame = {
				Function = function(Delta)
					local Vel = EntityLib.Humanoid.MoveDirection * (Speed.Value - EntityLib.Humanoid.WalkSpeed)
					EntityLib.Character:TranslateBy(Vel * Delta)
				end,
			},
		}
		
		local CustomVel
		
		local function StepCFrame(Delta)
			CustomVel -= (CustomGravity.Enabled and (CustomVel > 0 and JumpingGravity.Value or FallingGravity.Value) or workspace.Gravity) * Delta
			EntityLib.Root.AssemblyLinearVelocity = vector.create(EntityLib.Root.AssemblyLinearVelocity.X, 0, EntityLib.Root.AssemblyLinearVelocity.Z)
			EntityLib.Character:TranslateBy(vector.create(0, CustomVel * Delta, 0))
			RunService.PostSimulation:Wait()
			if not EntityLib.Alive then return end
			EntityLib.Root.AssemblyLinearVelocity = vector.create(EntityLib.Root.AssemblyLinearVelocity.X, 0, EntityLib.Root.AssemblyLinearVelocity.Z)
		end
		
		local function StepLinearVel(Delta)
			CustomVel -= (CustomGravity.Enabled and (CustomVel > 0 and JumpingGravity.Value or FallingGravity.Value) or workspace.Gravity) * Delta
			local LinearVelocity, Attachment = LongJump:GetInstance('VertLinearVelocity'), LongJump:GetInstance('VertAttachment')
			if LinearVelocity and Attachment then
				Attachment.WorldPosition = EntityLib.Root.AssemblyCenterOfMass
				LinearVelocity.LineVelocity = CustomVel
			end
		end
		
		local CustomJumpMethods = {
			LinearVelocity = {
				Init = function()
					CustomVel = CustomJumpPower.Enabled and JumpPower.Value or EntityLib.Humanoid.JumpPower
		
					local Attachment = LongJump:CreateInstance('Attachment', 'VertAttachment', {
						Name = 'RootAttachment',
						WorldPosition = EntityLib.Root.AssemblyCenterOfMass,
						Parent = EntityLib.Root
					})
		
					LongJump:CreateInstance('LinearVelocity', 'VertLinearVelocity', {
						VelocityConstraintMode = Enum.VelocityConstraintMode.Line,
						LineDirection = vector.yAxis,
						ForceLimitsEnabled = false,
						LineVelocity = CustomVel,
						Attachment0 = Attachment,
						Parent = workspace
					})
		
					repeat
						local Delta = RunService.PreSimulation:Wait()
						if EntityLib.Alive then
							StepLinearVel(Delta)
						end
					until not LongJump.Enabled or not EntityLib.Alive or EntityLib.Humanoid.FloorMaterial == Enum.Material.Air
				end,
				Function = StepLinearVel,
			},
			Velocity = {
				Init = function()
					EntityLib.Root.AssemblyLinearVelocity = vector.create(EntityLib.Root.AssemblyLinearVelocity.X, JumpPower.Value, EntityLib.Root.AssemblyLinearVelocity.Z)
					repeat
						RunService.PostSimulation:Wait()
					until not LongJump.Enabled or not EntityLib.Alive or EntityLib.Humanoid.FloorMaterial == Enum.Material.Air
				end,
				Function = function(Delta)
					if CustomGravity.Enabled then
						EntityLib.Root.AssemblyLinearVelocity += vector.create(0, Delta * (workspace.Gravity - (EntityLib.Root.AssemblyLinearVelocity.Y > 0 and JumpingGravity.Value or FallingGravity.Value)), 0)
					end
				end
			},
			CFrame = {
				Init = function()
					CustomVel = CustomJumpPower.Enabled and JumpPower.Value or EntityLib.Humanoid.JumpPower
					repeat
						local Delta = RunService.PreSimulation:Wait()
						if EntityLib.Alive then
							StepCFrame(Delta)
						end
					until not LongJump.Enabled or not EntityLib.Alive or EntityLib.Humanoid.FloorMaterial == Enum.Material.Air
				end,
				Function = StepCFrame
			}
		}
		
		local END_STATES = {
			[Enum.HumanoidStateType.FallingDown] = true,
			[Enum.HumanoidStateType.Swimming] = true,
			[Enum.HumanoidStateType.Ragdoll] = true
		}
		
		local function Jump()
			if EntityLib.Alive and EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air then
				if Modules.Speed and Modules.Speed.DisableMovers then
					Modules.Speed:DisableMovers()
				end
		
				if Methods[Method.Value].Init then
					Methods[Method.Value].Init()
				end
		
				updateFrictionItem('LongJump', Method.Value == 'Velocity')
				
				if CustomJump.Enabled then
					CustomJumpMethods[CustomJumpMethod.Value].Init()
				else
					EntityLib.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
					repeat
						RunService.PostSimulation:Wait()
					until EntityLib.Humanoid.FloorMaterial == Enum.Material.Air or not LongJump.Enabled
				end
				
				if LongJump.Enabled and EntityLib.Alive then
					repeat
						local Delta = RunService.PreSimulation:Wait()
						if not EntityLib.Alive then break end
		
						if CustomJump.Enabled then
							local CurrentJumpMethod = CustomJumpMethods[CustomJumpMethod.Value]
							if CurrentJumpMethod.Function then
								CustomJumpMethods[CustomJumpMethod.Value].Function(Delta)
							end
						end
		
						Methods[Method.Value].Function(Delta)
					until EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air or END_STATES[EntityLib.Humanoid:GetState()] or not LongJump.Enabled
				else
					updateFrictionItem('LongJump')
				end
			end
		
			if Modules.Speed and Modules.Speed.EnableMovers then
				Modules.Speed:EnableMovers()
			end
		
			if LongJump.Enabled and AutoDisable.Enabled then
				LongJump:Toggle(true)
			end
		end
		
		local function LocalAdded()
			LongJump:Clean(EntityLib.Humanoid:GetPropertyChangedSignal('FloorMaterial'):Connect(function()
				if EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air and jumpPressed then
					Jump()
				end
			end))
		end
		
		local function LocalRemoved()
			LongJump:CleanUp()
		end
		
		LongJump = Movement:CreateModule({
			Name = 'LongJump',
			Tooltip = 'Makes your jump very much long',
			Function = function(Enabled)
				if Enabled then
					if AutoDisable.Enabled then
						Jump()
					else
						LongJump:Clean(InputService.InputBegan:Connect(function(Input)
							if Input.KeyCode == Enum.KeyCode.Space and not InputService:GetFocusedTextBox() then
								jumpPressed = true
								if EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air then
									Jump()
								end
							end
						end))
		
						LongJump:Clean(InputService.InputEnded:Connect(function(Input)
							if Input.KeyCode == Enum.KeyCode.Space then 
								jumpPressed = false
							end
						end))
						LongJump:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
						LongJump:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
		
						if EntityLib.Alive then
							LocalAdded()
						end
		
						bindFunctionToMobileJumpButton(LongJump, function(pressed)
							jumpPressed = pressed
							if jumpPressed and EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air then
								Jump()
							end
						end)
					end
				else
					jumpPressed = false
				end
			end,
			ExtraText = function()
				return Method.Value
			end
		})
		
		Method = LongJump:CreateDropdown({
			Name = 'Method',
			List = {'LinearVelocity', 'Velocity', 'CFrame'}
		})
		
		Speed = LongJump:CreateSlider({
			Name = 'Speed',
			Default = 50,
			Min = 1,
			Max = 500
		})
		
		CustomJump = LongJump:CreateToggle({
			Name = 'Custom Jump',
		})
		
		CustomJumpMethod = CustomJump:CreateDropdown({
			Name = 'Custom Jump Method',
			List = {'LinearVelocity', 'Velocity', 'CFrame'},
		})
		
		CustomJumpPower = CustomJump:CreateToggle({
			Name = 'Custom Jump Power',
			Default = true
		})
		
		JumpPower = CustomJumpPower:CreateSlider({
			Name = 'Jump Power',
			Default = 50,
			Min = 1,
			Max = 100,
		})
		
		CustomGravity = CustomJump:CreateToggle({
			Name = 'Custom Gravity',
		})
		
		JumpingGravity = CustomGravity:CreateSlider({
			Name = 'Jumping Gravity',
			Default = 196.2,
			Min = 0,
			Max = 500,
			Decimal = 10
		})
		
		FallingGravity = CustomGravity:CreateSlider({
			Name = 'Falling Gravity',
			Default = 196.2,
			Min = 0,
			Max = 500,
			Decimal = 10
		})
		
		AutoDisable = LongJump:CreateToggle({
			Name = 'Auto Disable',
			Default = true,
			Function = function(enabled)
				if LongJump.Enabled then
					LongJump:Toggle(true)
					if not enabled then
						LongJump:Toggle(true)
					end
				end
			end
		})
	end)

	run(function() -- MoonWalk
		local MoonWalk, Method, Sway, SwayAngle, SwayDuration
		
		local moonWalkStart
		
		local function GetSwayCFrame()
			const phase = ((os.clock() - moonWalkStart) % SwayDuration.Value) * (1 / SwayDuration.Value)
			const multi = 1 - (4 * math.abs(phase - 0.5))
		
			return CFrame.Angles(0, math.rad(SwayAngle.Value) * multi, 0)
		end
		
		local function GetDirection()
			if EntityLib.Humanoid.MoveDirection == vector.zero then
				return EntityLib.Root.CFrame
			elseif not moonWalkStart then
				moonWalkStart = os.clock()
			end
		
			local cf = CFrame.lookAlong(EntityLib.Root.Position, -EntityLib.Humanoid.MoveDirection)
		
			if Sway.Enabled then
				cf *= GetSwayCFrame()
			end
		
			return cf
		end
		
		local methods = {
			CFrame = {
				Function = function()
					EntityLib.Root.CFrame = GetDirection()
					EntityLib.Root.AssemblyAngularVelocity = vector.zero
				end,
			},
			AlignOrientation = {
				Init = function()
					local attachment = MoonWalk:CreateInstance('Attachment', 'Attachment', {
						Name = 'RootAttachment',
						WorldPosition = EntityLib.Root.AssemblyCenterOfMass,
						Parent = EntityLib.Root
					})
		
					MoonWalk:CreateInstance('AlignOrientation', 'AlignOrientation', {
						Name = 'Part',
						Mode = Enum.OrientationAlignmentMode.OneAttachment,
						Attachment0 = attachment,
						RigidityEnabled = true,
						CFrame = GetDirection(),
						Parent = workspace
					})
				end,
				Function = function()
					if const alignOrientation = MoonWalk:GetInstance('AlignOrientation') then
						alignOrientation.CFrame = GetDirection()
					end
				end
			}
		}
		
		local function localRemoved()
			MoonWalk:CleanUp()
		end
		
		local function localAdded()
			localRemoved()
			if const init = methods[Method.Value].Init then
				init()
			end
		end
		
		MoonWalk = Movement:CreateModule({
			Name = 'MoonWalk',
			Tooltip = 'hee hee',
			Enabled = function()
				if EntityLib.Alive then
					localAdded()
				end
		
				MoonWalk:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
				MoonWalk:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
				MoonWalk:Clean(RunService.PreRender:Connect(function(delta)
					if not EntityLib.Alive then return end
					if const fn = methods[Method.Value].Function then
						fn(delta)
					end
				end))
			end,
			ExtraText = function()
				return Method.Value
			end
		})
		
		Method = MoonWalk:CreateDropdown({
			Name = 'Method',
			List = {'CFrame', 'AlignOrientation'},
			Restart = true
		})
		
		Sway = MoonWalk:CreateToggle({
			Name = 'Sway',
			Tooltip = 'Sways while moonwalking',	
		})
		
		SwayAngle = Sway:CreateSlider({
			Name = 'Sway Angle',
			Default = 30,
			Min = 0,
			Max = 90
		})
		
		SwayDuration = Sway:CreateSlider({
			Name = 'Sway Duration',
			Default = 0.2,
			Min = 0,
			Max = 1,
			Decimal = 100
		})
	end)

	run(function() -- Speed
		local Speed, Value, Method, UsePercentage, Percentage, UseLimits, MinSpeed, MaxSpeed, AutoJump, CustomJump, CustomJumpPower
		local IgnoreCars, IgnoreLadders, IgnoreWalls
		local Shift, ShiftSpeed, ShiftUsePercentage, ShiftPercentage, UseShiftLimits, MinShiftSpeed, MaxShiftSpeed, ShiftKeybind
		
		local oldWalkSpeed, walkSpeedConnection, walkSpeedCooldown
		local shiftPressed = false
		
		local rayParams = RaycastParams.new()
		rayParams.RespectCanCollide = true
		
		local function clampSpeed(speed: number): number
			local useShiftLimits = Shift.Enabled and shiftPressed and ShiftUsePercentage.Enabled and UseShiftLimits.Enabled
			local useNormalLimits = UsePercentage.Enabled and UseLimits.Enabled
		
			if useShiftLimits then
				return math.clamp(speed, MinShiftSpeed.Value, MaxShiftSpeed.Value)
			elseif useNormalLimits then
				return math.clamp(speed, MinSpeed.Value, MaxSpeed.Value)
			end
		
			return speed
		end
		
		local function percentageToSpeed(percentage: number): number
			return (oldWalkSpeed or EntityLib.Humanoid.WalkSpeed) * (percentage / 100)
		end
		
		local function calculateSpeed(): number
			local speed
			if Shift.Enabled and shiftPressed then
				speed = if ShiftUsePercentage.Enabled then percentageToSpeed(ShiftPercentage.Value) else ShiftSpeed.Value
			else
				speed = if UsePercentage.Enabled then percentageToSpeed(Percentage.Value) else Value.Value
			end
		
			return clampSpeed(speed)
		end
		
		local function getMoveDirection()
			return (targetStrafeVector or EntityLib.Humanoid.MoveDirection) * calculateSpeed()
		end
		
		local function modifyWalkSpeed(value)
			walkSpeedCooldown = true
			EntityLib.Humanoid.WalkSpeed = value
			task.defer(function()
				walkSpeedCooldown = false
			end)
		end
		
		local function updateWalkSpeed()
			if Speed.Enabled and Method.Value == 'WalkSpeed' and EntityLib.Alive then
				local speed = calculateSpeed()
				modifyWalkSpeed(speed)
			end
		end
		
		local function createLinearVelocity(attachment)
			return Speed:CreateInstance('LinearVelocity', 'LinearVelocity', {
				ForceLimitMode = Enum.ForceLimitMode.PerAxis,
				MaxAxesForce = vector.hugeXZ,
				Attachment0 = attachment,
				VectorVelocity = getMoveDirection(),
				Parent = workspace
			})
		end
		
		const methods = {
			LinearVelocity = {
				Init = function()
					const attachment = createRootAttachment(Speed)
					createLinearVelocity(attachment)
				end,
				Function = function()
					const attachment = Speed:GetInstance('Attachment') or createRootAttachment(Speed)
					const linearVelocity = Speed:GetInstance('LinearVelocity') or createLinearVelocity(attachment)
					if attachment and linearVelocity then
						attachment.WorldPosition = EntityLib.Root.AssemblyCenterOfMass
						linearVelocity.VectorVelocity = getMoveDirection()
					end
				end,
				Disable = function()
					if const linearVelocity = Speed:GetInstance('LinearVelocity') then
						linearVelocity.Enabled = false
						linearVelocity.VectorVelocity = vector.zero
					end
				end,
				Enable = function()
					if const linearVelocity = Speed:GetInstance('LinearVelocity') then
						linearVelocity.Enabled = true
					end
				end,
			},
			Velocity = {
				Function = function()
					const root = EntityLib.Root
					root.AssemblyLinearVelocity = vector.modY(getMoveDirection(), root.AssemblyLinearVelocity.Y)
				end,
			},
			CFrame = {
				Function = function(delta)
					const humanoid = EntityLib.Humanoid
					const relative = getMoveDirection() - (humanoid.MoveDirection * humanoid.WalkSpeed)
		
					EntityLib.Character:TranslateBy(relative * delta)
				end,
			},
		}
		
		local function updateRayParamExclusions()
			local exclusions = {}
			for _, entity in EntityLib.List do
				table.insert(exclusions, entity.Character)
			end
			rayParams.FilterDescendantsInstances = exclusions
			
			if EntityLib.Alive then
				rayParams.CollisionGroup = EntityLib.Root.CollisionGroup
			end
		end
		
		local function localRemoved()
			if walkSpeedConnection then
				walkSpeedConnection:Disconnect()
				walkSpeedConnection = nil
			end
			Speed:CleanUp()
			Speed:ClearInstances()
			updateFrictionItem('Speed')
			updateRayParamExclusions()
		end
		
		local function localAdded()
			localRemoved()
			updateRayParamExclusions()
			if Method.Value == 'WalkSpeed' then
				const humanoid = EntityLib.Humanoid
				oldWalkSpeed = humanoid.WalkSpeed
				updateWalkSpeed()
				
				walkSpeedConnection = Speed:Clean(humanoid:GetPropertyChangedSignal('WalkSpeed'):Connect(function()
					if walkSpeedCooldown then return end
					oldWalkSpeed = humanoid.WalkSpeed
					updateWalkSpeed()
				end))
			elseif const init = methods[Method.Value].Init then
				init()
			end
		end
		
		local function disableCurrentMethod()
			if const disable = methods[Method.Value].Disable then
				disable()
			end
		end
		
		local function enableCurrentMethod()
			if const enable = methods[Method.Value].Enable then
				enable()
			end
		end
		
		local sat = false
		local function seatCheck(): boolean
			if IgnoreCars.Enabled then
				if EntityLib.Humanoid.SeatPart then
					if not sat then
						sat = true
						disableCurrentMethod()
						return true
					end
				elseif sat then
					sat = false
					enableCurrentMethod()
				end
			end
		
			return false
		end
		
		local climbed = false
		local function climbCheck(): boolean
			if IgnoreLadders.Enabled then
				const state = EntityLib.Humanoid:GetState()
				if state == Enum.HumanoidStateType.Climbing then
					if not climbed then
						climbed = true
						disableCurrentMethod()
					end
					return true
				elseif climbed then
					climbed = false
					enableCurrentMethod()
				end
			end
		
			return false
		end
		
		local hitWall = false
		local function wallCheck(): boolean
			const moveDirection = EntityLib.Humanoid.MoveDirection
			if IgnoreWalls.Enabled and moveDirection ~= vector.zero then
				const root = EntityLib.Root
				const ray = workspace:Blockcast(root.CFrame, root.Size, moveDirection * 1, rayParams)
				if ray then
					if not hitWall then
						hitWall = true
						disableCurrentMethod()
					end
					return true
				elseif hitWall then
					hitWall = false
					enableCurrentMethod()
				end
			end
		
			return false
		end
		
		local function moduleCheck(): boolean
			const module = Modules.Fly or Modules.LongJump
			return module and module.Enabled
		end
		
		Speed = Movement:CreateModule({
			Name = 'Speed',
			Tooltip = 'Increases your speed using various methods',
			Function = function(enabled)
				if enabled then
					shiftPressed = ShiftKeybind:IsPressed()
					climbed = false
					sat = false
					hitWall = false
					updateFrictionItem('Speed', Method.Value == 'Velocity')
		
					Speed:Clean(ShiftKeybind.Triggered:Connect(function(pressed)
						shiftPressed = pressed
						if Method.Value == 'WalkSpeed' then
							updateWalkSpeed()
						end
					end))
		
					Speed:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					Speed:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
					Speed:Clean(EntityLib.Events.EntityAdded:Connect(updateRayParamExclusions))
					Speed:Clean(EntityLib.Events.EntityRemoved:Connect(updateRayParamExclusions))
		
					if EntityLib.Alive then
						localAdded()
					end
					
					if Method.Value ~= 'WalkSpeed' then
						Speed:Clean(RunService.PreSimulation:Connect(function(delta)
							if not EntityLib.Alive or moduleCheck() or seatCheck() or climbCheck() or wallCheck() then
								return
							end
		
							const humanoid = EntityLib.Humanoid
							const root = EntityLib.Root
		
							if AutoJump.Enabled and humanoid.MoveDirection ~= vector.zero and humanoid.FloorMaterial ~= Enum.Material.Air then
								if CustomJump.Enabled then
									root.AssemblyLinearVelocity = vector.modY(root.AssemblyLinearVelocity, CustomJumpPower.Value)
								else
									humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
								end
							end
		
							methods[Method.Value].Function(delta)
						end))
					end
				else
					updateFrictionItem('Speed')
					if Method.Value == 'WalkSpeed' and oldWalkSpeed and EntityLib.Alive then
						EntityLib.Humanoid.WalkSpeed = oldWalkSpeed
					end
					oldWalkSpeed = nil
				end
			end,
			ExtraText = function()
				return Method.Value
			end,
		})
		
		function Speed:DisableMovers()
			sat = false
			climbed = false
			disableCurrentMethod()
		end
		
		function Speed:EnableMovers()
			if not seatCheck() and not climbCheck() then
				enableCurrentMethod()
			end
		end
		
		Value = Speed:CreateSlider({
			Name = 'Speed',
			Default = 16,
			Min = 0,
			Max = 200,
			Function = updateWalkSpeed
		})
		
		Method = Speed:CreateDropdown({
			Name = 'Method',
			List = {'LinearVelocity', 'Velocity', 'CFrame', 'WalkSpeed'},
			Tooltip = {
				'LinearVelocity - Uses a LinearVelocity object to modify you velocity.',
				'Velocity - Adjusts the velocity of your character.',
				'CFrame - Adjusts the position of your character.',
				'WalkSpeed - Adjusts the walk speed of your humanoid.',
			},
			Restart = true,
			Function = function(val)
				if Speed.Enabled and val ~= 'WalkSpeed' and oldWalkSpeed then
					if EntityLib.Alive then
						localRemoved()
						EntityLib.Humanoid.WalkSpeed = oldWalkSpeed
					end
					oldWalkSpeed = nil
				end
			end
		})
		
		UsePercentage = Speed:CreateToggle({
			Name = 'Use Percentage',
			Tooltip = 'Uses speed based off a percentage of your humanoid\'s walk speed.',
			Function = updateWalkSpeed,
		})
		
		Percentage = UsePercentage:CreateSlider({
			Name = 'Percentage',
			Min = 0,
			Default = 110,
			Max = 200,
			Suffix = '%',
			Function = updateWalkSpeed
		})
		
		UseLimits = UsePercentage:CreateToggle({
			Name = 'Use Limits',
			Tooltip = 'Limits the speed calculated by speed percentage between the minimum and maximum values.',
			Function = updateWalkSpeed,
		})
		
		MinSpeed = UseLimits:CreateSlider({
			Name = 'Min Speed',
			Default = 0,
			Min = 0,
			Max = 32,
			Function = updateWalkSpeed
		})
		
		MaxSpeed = UseLimits:CreateSlider({
			Name = 'Max Speed',
			Default = 32,
			Min = 0,
			Max = 64,
			Function = updateWalkSpeed
		})
		
		AutoJump = Speed:CreateToggle({
			Name = 'Auto Jump',
			Tooltip = 'Automatically jumps when moving.',
		})
		
		CustomJump = AutoJump:CreateToggle({
			Name = 'Custom Jump',
			Tooltip = 'Allows you to have a custom jump.',
		})
		
		CustomJumpPower = CustomJump:CreateSlider({
			Name = 'Jump Power',
			Default = 30,
			Min = 1,
			Max = 75,
		})
		
		Shift = Speed:CreateToggle({
			Name = 'Shift',
			Tooltip = 'Allows you to toggle a faster speed when holding your keybind.',
		})
		
		ShiftSpeed = Shift:CreateSlider({
			Name = 'Shift Speed',
			Default = 32,
			Min = 16,
			Max = 200,
		})
		
		ShiftUsePercentage = Shift:CreateToggle({
			Name = 'Shift Use Percentage',
		})
		
		ShiftPercentage = ShiftUsePercentage:CreateSlider({
			Name = 'Shift Percentage',
			Default = 120,
			Min = 0,
			Max = 300,
			Suffix = '%',
		})
		
		UseShiftLimits = ShiftUsePercentage:CreateToggle({
			Name = 'Use Shift Limits',
			Tooltip = 'Limits the speed calculated by shift percentage between the minimum and maximum values.',
			Function = updateWalkSpeed,
		})
		
		MinShiftSpeed = UseShiftLimits:CreateSlider({
			Name = 'Min Shift Speed',
			Default = 0,
			Min = 0,
			Max = 32,
			Function = updateWalkSpeed
		})
		
		MaxShiftSpeed = UseShiftLimits:CreateSlider({
			Name = 'Max Shift Speed',
			Default = 32,
			Min = 0,
			Max = 64,
			Function = updateWalkSpeed
		})
		
		ShiftKeybind = Shift:CreateKeybind({
			Name = 'Shift',
			Keybind = 'LeftShift',
		})
		
		IgnoreCars = Speed:CreateToggle({
			Name = 'Ignore Cars',
			Tooltip = 'Disables speed while inside a car.',
			Default = true,
			Function = function(Enabled)
				if Speed.Enabled and not Enabled and sat then
					sat = false
					enableCurrentMethod()
				end
			end
		})
		
		IgnoreLadders = Speed:CreateToggle({
			Name = 'Ignore Ladders',
			Tooltip = 'Disables speed while climbing a ladder.',
			Default = true,
			Function = function(enabled)
				if Speed.Enabled and not enabled and sat then
					sat = false
					enableCurrentMethod()
				end
			end
		})
		
		IgnoreWalls = Speed:CreateToggle({
			Name = 'Ignore Walls',
			Tooltip = 'Disables speed when running into walls, which can prevent getting flung from speed.',
			Function = function(enabled)
				if Speed.Enabled and not enabled and hitWall then
					hitWall = false
					enableCurrentMethod()
				end
			end
		})
	end)

	run(function() -- Spider
		local Spider, Speed, Radius, Method, ResetVelocity
		
		local rayParams = RaycastParams.new()
		rayParams.RespectCanCollide = true
		rayParams.IgnoreWater = true
		
		local didClimb = false
		local exclusions = {}
		local maxAngle = 0
		
		local function RefreshExclusions()
			table.clear(exclusions)
			if EntityLib.Alive then
				exclusions[1] = EntityLib.Character
				rayParams.CollisionGroup = EntityLib.Root.CollisionGroup
			end
		
			for _, entity in EntityLib.List do
				table.insert(exclusions, entity.Character)
			end
		
			rayParams.FilterDescendantsInstances = exclusions
		end
		
		local function updateMaxAngle(val)
			maxAngle = 1 - math.cos(math.rad(val))
		end
		
		local methods = {
			Velocity = function()
				EntityLib.Root.AssemblyLinearVelocity += vector.create(0, Speed.Value, 0)
			end,
			CFrame = function(delta)
				EntityLib.Character:TranslateBy(vector.create(0, Speed.Value * delta, 0))
			end,
		}
		
		Spider = Movement:CreateModule({
			Name = 'Spider',
			Tooltip = 'Makes you climb up walls like a spider 🕷️',
			Enabled = function()
				RefreshExclusions()
		
				didClimb = false
		
				Spider:Clean(EntityLib.Events.LocalAdded:Connect(RefreshExclusions))
				Spider:Clean(EntityLib.Events.LocalRemoved:Connect(RefreshExclusions))
				Spider:Clean(EntityLib.Events.EntityAdded:Connect(RefreshExclusions))
				Spider:Clean(EntityLib.Events.EntityRemoved:Connect(RefreshExclusions))
				Spider:Clean(RunService.PreSimulation:Connect(function(delta)
					if not EntityLib.Alive then return end
		
					const root = EntityLib.Root
					const humanoid = EntityLib.Humanoid
					const hipHeight = humanoid.HipHeight
					const rootSize = root.Size
		
					const offset = vector.create(0, (hipHeight / 2) - 0.5)
					const size = vector.create(rootSize.X, hipHeight / 2, rootSize.Z)
					const ray = workspace:Blockcast(root.CFrame - offset, size, humanoid.MoveDirection * Radius.Value)
		
					if ray and ray.Normal.Y <= maxAngle then
						didClimb = true
						methods[Method.Value](delta)
					elseif didClimb then
						if ResetVelocity.Enabled then
							root.AssemblyLinearVelocity = vector.modY(root.AssemblyLinearVelocity, 0)
						end
						didClimb = false
					end
				end))
			end,
			ExtraText = function()
				return Method.Value
			end,
		})
		
		Speed = Spider:CreateSlider({
			Name = 'Speed',
			Default = 20,
			Min = 0,
			Max = 100,
		})
		
		Radius = Spider:CreateSlider({
			Name = 'Radius',
			Default = 2.5,
			Min = 1,
			Max = 9,
			Decimal = 10
		})
		
		local MaxAngle = Spider:CreateSlider({
			Name = 'Max Angle',
			Default = 10,
			Min = 0,
			Max = 90,
			Function = updateMaxAngle,
		})
		
		updateMaxAngle(MaxAngle.Value)
		
		Method = Spider:CreateDropdown({
			Name = 'Method',
			List = {'Velocity', 'CFrame'},
		})
		
		ResetVelocity = Method:BindToggleTo('Velocity', {
			Name = 'Reset Velocity',
			Tooltip = 'Resets your Y velocity to zero after climbing a wall.',
		})
	end)

	run(function() -- SpinBot
		local SpinBot, Speed, Method, RandomizeSpeed, MinSpeed, MaxSpeed, RandomizeInterval, IgnoreCars
		
		local LastChanged = 0
		local LastValue
		
		local function GetSpeed()
			local SpeedValue
			if RandomizeSpeed.Enabled then
				local now = os.clock()
				if now - LastChanged >= RandomizeInterval.Value then
					LastChanged = now
					SpeedValue = rng:NextNumber(MinSpeed.Value, MaxSpeed.Value)
					LastValue = SpeedValue
				else
					SpeedValue = LastValue
				end
			else
				SpeedValue = Speed.Value
			end
		
			return SpeedValue
		end
		
		local Methods = {
			Velocity = {
				Function = function()
					local Vel = EntityLib.Root.AssemblyAngularVelocity
					EntityLib.Root.AssemblyAngularVelocity = vector.create(Vel.X, GetSpeed(), Vel.Z)
				end,
				Toggle = function(Enabled)
					if not Enabled then
						EntityLib.Root.AssemblyAngularVelocity = vector.zero
					end
				end,
			},
			AngularVelocity = {
				Init = function()
					local Attachment = SpinBot:CreateInstance('Attachment', 'Attachment', {
						Name = 'RootAttachment',
						WorldPosition = EntityLib.Root.AssemblyCenterOfMass,
						Parent = EntityLib.Root
					})
		
					SpinBot:CreateInstance('AngularVelocity', 'AngularVelocity', {
						Name = 'Part',
						Attachment0 = Attachment,
						AngularVelocity = vector.create(0, GetSpeed(), 0),
						MaxTorque = math.huge,
						Parent = workspace
					})
				end,
				Function = function()
					local AngularVelocity = SpinBot:GetInstance('AngularVelocity')
					if AngularVelocity then
						AngularVelocity.AngularVelocity = vector.create(0, GetSpeed(), 0)
					end
				end,
				Toggle = function(Enabled)
					local AngularVelocity = SpinBot:GetInstance('AngularVelocity')
					if AngularVelocity then
						AngularVelocity.Enabled = Enabled
					end
				end,
			},
			CFrame = {
				Function = function(Delta)
					EntityLib.Root.CFrame *= CFrame.Angles(0, (GetSpeed() - EntityLib.Root.AssemblyAngularVelocity.Y) * Delta, 0)
				end,
			},
		}
		
		local function LocalRemoved()
			SpinBot:CleanUp()
		end
		
		local function LocalAdded()
			LocalRemoved()
		
			local CurrentMethod = Methods[Method.Value]
			if CurrentMethod and CurrentMethod.Init then
				CurrentMethod.Init()
			end
		end
		
		SpinBot = Movement:CreateModule({
			Name = 'SpinBot',
			Tooltip = 'Makes you spin (Doesn\'t work in first person)',
			Function = function(Enabled)
				updateFrictionItem('SpinBot', Enabled and Method.Value == 'Velocity')
		
				if Enabled then
					local WasDisabled = false
		
					if EntityLib.Alive then
						LocalAdded()
					end
		
					SpinBot:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					SpinBot:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
					SpinBot:Clean(RunService.PreSimulation:Connect(function(Delta)
						if not EntityLib.Alive then return end
						local CurrentMethod = Methods[Method.Value]
						if IgnoreCars.Enabled then
							if EntityLib.Humanoid.SeatPart and CurrentMethod.Toggle then
								if WasDisabled then return end
								WasDisabled = true
								CurrentMethod.Toggle(false)
								return
							elseif WasDisabled and CurrentMethod.Toggle then
								CurrentMethod.Toggle(true)
							end
						end
						
						if CurrentMethod.Function then
							CurrentMethod.Function(Delta)
						end
					end))
				end
			end,
			ExtraText = function()
				return Method.Value
			end,
		})
		
		Method = SpinBot:CreateDropdown({
			Name = 'Method',
			List = {'Velocity', 'AngularVelocity', 'CFrame'},
			Restart = true
		})
		
		Speed = SpinBot:CreateSlider({
			Name = 'Speed',
			Default = 180,
			Min = 0,
			Max = 360
		})
		
		RandomizeSpeed = SpinBot:CreateToggle({
			Name = 'Randomize Speed',
			Tooltip = 'Randomizes the rotation speed.',
			Function = function(Enabled)
				Speed:SetVisible(not Enabled)
			end
		})
		
		MinSpeed = RandomizeSpeed:CreateSlider({
			Name = 'Min Speed',
			Default = 90,
			Min = 0,
			Max = 360
		})
		
		MaxSpeed = RandomizeSpeed:CreateSlider({
			Name = 'Max Speed',
			Default = 180,
			Min = 0,
			Max = 360
		})
		
		RandomizeInterval = RandomizeSpeed:CreateSlider({
			Name = 'Randomize Interval',
			Default = 0.1,
			Min = 0,
			Max = 1,
			Decimal = 100
		})
		
		IgnoreCars = SpinBot:CreateToggle({
			Name = 'Ignore Cars',
			Default = true
		})
	end)

	run(function() -- Swim
		local Swim, Speed, UsePercentage, Percentage, UseLimits, MinSpeed, MaxSpeed
		local UpKeybind, DownKeybind
		
		local disabledStates = Enum.HumanoidStateType:GetEnumItems()
		table.remove(disabledStates, 17)
		local w, a, s, d, e, q
		local prevStates = {}
		
		local function LocalRemoved()
			Swim:CleanUp()
			table.clear(prevStates)
		end
		
		local function LocalAdded()
			for _, state in disabledStates do
				prevStates[state] = EntityLib.Humanoid:GetStateEnabled(state)
				if prevStates[state] then
					EntityLib.Humanoid:SetStateEnabled(state, false)
				end
			end
		
			EntityLib.Humanoid:ChangeState(Enum.HumanoidStateType.Swimming)
		
			local cooldown = false
			Swim:Clean(EntityLib.Humanoid.StateEnabledChanged:Connect(function(state, enabled)
				if cooldown then return end
				cooldown = true
				prevStates[state] = enabled
				if enabled then
					EntityLib.Humanoid:SetStateEnabled(state, false)
				end
				cooldown = false
			end))
		end
		
		local function getMulti()
			local multi = UsePercentage.Enabled and (EntityLib.Humanoid.WalkSpeed * (Percentage.Value / 100)) or Speed.Value
			if UsePercentage.Enabled and UseLimits.Enabled then
				multi = math.clamp(multi, MinSpeed.Value, MaxSpeed.Value)
			end
			return multi
		end
		
		Swim = Movement:CreateModule({
			Name = 'Swim',
			Tooltip = 'Makes you swim',
			Function = function(enabled)
				if enabled then
					Swim:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					Swim:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
					if EntityLib.Alive then
						LocalAdded()
					end
		
					w = InputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0
					a = InputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0
					s = InputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0
					d = InputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0
					e, q = UpKeybind:IsPressed() and 1 or 0, DownKeybind:IsPressed() and 1 or 0
					local isAnyPressed = false
					
					Swim:Clean(RunService.PreSimulation:Connect(function(Delta)
						if EntityLib.Alive then
							EntityLib.Root.AssemblyLinearVelocity += vector.create(0, Delta * workspace.Gravity, 0)
		
							if isAnyPressed then
								local multi = getMulti()
			
								local cameraCFrame = camera.CFrame
								local forward = cameraCFrame.LookVector * (w - s)
								local horizontal = cameraCFrame.RightVector * (d - a)
								local vertical = vector.yAxis * (e - q)
			
								EntityLib.Root.AssemblyLinearVelocity = vector.normalize(forward + horizontal + vertical) * multi
							end
						end
					end))
		
					for i = 1, 0, -1 do
						local signal = i == 1 and InputService.InputBegan or InputService.InputEnded
						Swim:Clean(signal:Connect(function(input)
							if input.KeyCode == Enum.KeyCode.W then
								w = i
							elseif input.KeyCode == Enum.KeyCode.A then
								a = i
							elseif input.KeyCode == Enum.KeyCode.S then
								s = i
							elseif input.KeyCode == Enum.KeyCode.D then
								d = i
							elseif UpKeybind:Check(input) then
								e = i
							elseif DownKeybind:Check(input) then
								q = i
							end
		
							isAnyPressed = math.max(w, a, s, d, e, q) ~= 0
						end))
					end
				else
					if EntityLib.Alive then
						for state, enabled in prevStates do
							EntityLib.Humanoid:SetStateEnabled(state, enabled)
						end
					end
					table.clear(prevStates)
				end
			end
		})
		
		UpKeybind = Swim:CreateKeybind({
			Name = 'Up',
			Keybind = 'Space',
		})
		
		DownKeybind = Swim:CreateKeybind({
			Name = 'Down',
		})
		
		Speed = Swim:CreateSlider({
			Name = 'Speed',
			Default = 16,
			Min = 0,
			Max = 64,
		})
		
		UsePercentage = Swim:CreateToggle({
			Name = 'Use Percentage',
			Tooltip = 'Uses speed based off a percentage of your Humanoid\'s walk speed',
		})
		
		Percentage = UsePercentage:CreateSlider({
			Name = 'Percentage',
			Min = 0,
			Default = 110,
			Max = 200,
			Suffix = '%',
		})
		
		UseLimits = UsePercentage:CreateToggle({
			Name = 'Use Limits',
			Tooltip = 'Limits the speed calculated by Speed Percentage between the minimum and maximum values',
		})
		
		MinSpeed = UseLimits:CreateSlider({
			Name = 'Min Speed',
			Default = 0,
			Min = 0,
			Max = 32,
		})
		
		MaxSpeed = UseLimits:CreateSlider({
			Name = 'Max Speed',
			Default = 32,
			Min = 0,
			Max = 64,
		})
	end)

	run(function() -- TargetStrafe
		-- completely skidded from Vape V4
				
		local TargetStrafe, SearchRange, StrafeRange, YFactor, UsePlayers, UseNPCs, WallCheck
		
		local Params = RaycastParams.new()
		Params.RespectCanCollide = true
		
		local AirCheckVector = vector.create(0, -70, 0)
		
		local Module, Old, Fly, Angle, LastEntity
		
		local moveFunction = function(self, MoveDirection, Face)
			local Entity = not InputService:IsKeyDown(Enum.KeyCode.S) and EntityLib:GetClosestEntity({
				Range = SearchRange.Value,
				WallCheck = WallCheck.Enabled,
				Players = UsePlayers.Enabled,
				NPCs = UseNPCs.Enabled,
				Part = 'Root'
			}) or nil
		
			if Entity then
				local RootPos = Entity.Root.Position
				Params.FilterDescendantsInstances = {EntityLib.Character, Entity.Character}
				Params.CollisionGroup = EntityLib.Root.CollisionGroup
		
				if Fly.Enabled or workspace:Raycast(RootPos, AirCheckVector, Params) then
					local LocalPos = EntityLib.Root.Position
					local Factor = 0
					if Entity ~= LastEntity then
						local _, Y = CFrame.lookAt(RootPos, EntityLib.Root.Position):ToOrientation()
						Angle = math.deg(Y)
					end
		
					local yFactor = math.abs(LocalPos.Y - RootPos.Y) * (YFactor.Value / 100)
					local CharPos = vector.create(RootPos.X, LocalPos.Y, RootPos.Z)
					local LookVector = CFrame.Angles(0, math.rad(Angle), 0).LookVector
					local NewPos = CharPos + (LookVector * (StrafeRange.Value - yFactor))
					local Origin = CharPos
					local Target = NewPos
		
					if not WallCheck.Enabled and workspace:Raycast(RootPos, (LocalPos - RootPos), Params) then
						Origin = CharPos + (LookVector * vector.magnitude(CharPos - LocalPos))
						Target = CharPos
					end
					
					local Magnitude = vector.magnitude(LocalPos - NewPos)
					if Magnitude < 3 then
						Factor = (8 - math.min(Magnitude, 3))
					else
						local Blockcast = workspace:Blockcast(CFrame.new(Origin), vector.create(1, EntityLib.HipHeight + (EntityLib.Root.Size.Y / 2), 1), (Target - Origin), Params)
						if Blockcast then
							NewPos = Blockcast.Position + (Blockcast.Normal * 1.5)
							Factor = Magnitude > 3 and 0 or (8 - math.min(Magnitude, 3))
						end
					end
		
					local Raycast = workspace:Raycast(NewPos, AirCheckVector, Params)
					
					if not Fly.Enabled and not Raycast then
						NewPos = CharPos
						Factor = 40
					end
		
					Angle += Factor % 360
					MoveDirection = (NewPos - LocalPos) * vector.hort
					MoveDirection = MoveDirection ~= vector.zero and vector.normalize(MoveDirection) or vector.zero
					LastEntity = Entity
				else
					Entity = nil
				end
			end
		
			targetStrafeVector = Entity and MoveDirection or nil
			LastEntity = Entity
		
			return Old(self, MoveDirection, Face)
		end
		
		TargetStrafe = Movement:CreateModule({
			Name = 'TargetStrafe',
			Tooltip = 'Automatically strafes around enemies',
			Enabled = function()
				Fly = Modules.Fly or {Enabled = false}
		
				if require then
					if not Module then
						local PlayerScripts = localPlayer:FindFirstChildOfClass('PlayerScripts')
						local PlayerModule = PlayerScripts and PlayerScripts:FindFirstChild('PlayerModule')
						if not PlayerModule then
							notify({
								Text = 'Failed to find player module',
								Duration = 5,
								Type = 'Error'
							})
		
							return
						end
						
						Module = require(PlayerModule).controls
					end
		
					Old = Module.moveFunction
					Module.moveFunction = moveFunction
		
					TargetStrafe:Clean(function()
						if Module and Old then
							Module.moveFunction = Old
						end
						Old = nil
						LastEntity = nil
						targetStrafeVector = nil
						Fly = nil
					end)
				else
					Old = localPlayer.Move
		
					TargetStrafe:Clean(RunService.PreRender:Connect(function()
						if EntityLib.Alive then
							moveFunction(localPlayer, EntityLib.Humanoid.MoveDirection, false)
						end
					end))
		
					TargetStrafe:Clean(function()
						Old = nil
						LastEntity = nil
						targetStrafeVector = nil
						Fly = nil
					end)
				end
			end,
		})
		
		UsePlayers = TargetStrafe:CreateToggle({
			Name = 'Use Players',
			Default = true
		})
		
		UseNPCs = TargetStrafe:CreateToggle({
			Name = 'Use NPCs',
		})
		
		WallCheck = TargetStrafe:CreateToggle({
			Name = 'Wall Check',
			Tooltip = 'Ignores enemies through walls',
			Default = true
		})
		
		SearchRange = TargetStrafe:CreateSlider({
			Name = 'Search Range',
			Min = 1,
			Max = 30,
			Default = 15,
		})
		
		StrafeRange = TargetStrafe:CreateSlider({
			Name = 'Strafe Range',
			Min = 1,
			Max = 20,
			Default = 10,
		})
		
		YFactor = TargetStrafe:CreateSlider({
			Name = 'Y Factor',
			Min = 0,
			Max = 100,
			Default = 100,
			Suffix = '%'
		})
	end)

	run(function() -- Timer
		local Timer, Speed
			
		Timer = Movement:CreateModule({
			Name = 'Timer',
			Tooltip = 'Changes the speed of your character',
			Enabled = function()
				Timer:Clean(RunService.PreRender:Connect(function(Delta)
					if EntityLib.Alive and Speed.Value > 1 then
						RunService:Pause()
						workspace:StepPhysics(Delta * (Speed.Value - 1), {EntityLib.Root})
						RunService:Run()
					end
				end))
			end
		})
		
		Speed = Timer:CreateSlider({
			Name = 'Speed',
			Default = 1,
			Min = 1,
			Max = 5,
			Decimal = 10,
		})
	end)

	run(function() -- Wallhop
		local Wallhop, Offset, FPSCap
		
		local Params = OverlapParams.new()
		Params.RespectCanCollide = true
		
		local OldFPS
		local TimeOut = 0
		local Components
		
		local function DoCheck()
			if Components then
				local CameraPosition = camera.CFrame.Position
				camera.CFrame = CFrame.new(CameraPosition.X, CameraPosition.Y, CameraPosition.Z, table.unpack(Components, 4, 12))
				Components = nil
			end
		
			local Humanoid = EntityLib.Alive and EntityLib.Humanoid
			if Humanoid and Humanoid.Jump and vector.magnitude(Humanoid.MoveDirection) > 0 then
				local Root = EntityLib.Root
				Params.CollisionGroup = Root.CollisionGroup
				Params.FilterDescendantsInstances = {EntityLib.Character}
		
				if Root.AssemblyLinearVelocity.Y < 0 and Humanoid.FloorMaterial == Enum.Material.Air then
					local Bounds = CFrame.new(Root.Position - vector.create(0, EntityLib.HipHeight / 2, 0))
					local Size = vector.create(3, EntityLib.HipHeight, 3)
					local Parts = workspace:GetPartBoundsInBox(Bounds, Size, Params)
		
					for _, Part in Parts do
						local Pos = Part:GetClosestPointOnSurface(Root.Position)
						local Diff = (Root.Position.Y - Pos.Y)
		
						if Diff > Root.Size.Y / 2 then
							local now = os.clock()
							if (now - TimeOut) >= 0.2 then
								Components = {camera.CFrame:GetComponents()}
								camera.CFrame *= CFrame.Angles(0, math.rad(Offset.Value), 0)
							end
		
							break
						end
					end
				end
			end
		end
		
		Wallhop = Movement:CreateModule({
			Name = 'Wallhop',
			Tooltip = 'Automatically rotates camera for wallhopping.',
			Function = function(Enabled)
				if Enabled then
					if FPSCap.Enabled then
						OldFPS = getfpscap()
						setfpscap(60)
					end
		
					if workspace.AuthorityMode == Enum.AuthorityMode.Server then
						Wallhop:Clean(RunService:BindToSimulation(DoCheck))
					else
						Wallhop:Clean(RunService.PreRender:Connect(DoCheck))
					end
				else
					if OldFPS then
						setfpscap(OldFPS)
						OldFPS = nil
					end
		
					Components = nil
				end
			end,
		})
		
		Offset = Wallhop:CreateSlider({
			Name = 'Offset',
			Min = -45,
			Max = 45,
			Default = 45
		})
		
		FPSCap = Wallhop:CreateToggle({
			Name = 'FPS Cap',
			Tootip = 'Set the FPS to 60 while the module is enabled.',
			Restart = true
		})
	end)
end)

run(function() -- Visuals
	run(function() -- AntiLag
		local AntiLag
				
		local Objects = {}
		
		local function EnabledFunction(Obj, Property)
			Property = Property or 'Enabled'
			local OldValues = {[Property] = Obj[Property]}
			Obj[Property] = false
		
			AntiLag:Clean(Obj:GetPropertyChangedSignal(Property):Connect(function()
				OldValues[Property] = Obj[Property]
				Obj[Property] = false
			end))
		
			Objects[Obj] = OldValues
		end
		
		local function VisibleFunction(Obj)
			EnabledFunction(Obj, 'Visible')
		end
		
		local function PartFunction(Part)
			local OldValues = {Material = Part.Material, Reflectance = Part.Reflectance, CastShadow = Part.CastShadow}
		
			for Property, Value in {Material = Enum.Material.Plastic, Reflectance = 0, CastShadow = false} do
				Part[Property] = Value
				Part:GetPropertyChangedSignal(Property):Connect(function()
					OldValues[Property] = Part[Property]
					Part[Property] = Value
				end)
			end
		
			Objects[Part] = OldValues
		end
		
		local function TransparencyFunction(Obj)
			local OldValues = {Transparency = Obj.Transparency}
			Obj.Transparency = 1
			
			AntiLag:Clean(Obj:GetPropertyChangedSignal('Transparency'):Connect(function()
				OldValues.Transparency = Obj.Transparency
				Obj.Transparency = 1
			end))
			
			Objects[Obj] = OldValues
		end
		
		local Functions = {
			Decal = TransparencyFunction,
			Texture = TransparencyFunction,
			ParticleEmitter = EnabledFunction,
			Trail = EnabledFunction,
			Sparkles = EnabledFunction,
			Smoke = EnabledFunction,
			Fire = EnabledFunction,
			ForceField = VisibleFunction,
			Explosion = VisibleFunction,
		}
		
		local function DescendantAdded(Obj, AlreadyAdded)
			local Function = Obj:IsA('BasePart') and PartFunction or Functions[Obj.ClassName]
			if Function then
				Function(Obj)
			end
		end
		
		local function DescendantRemoved(Obj)
			if Objects[Obj] then
				Objects[Obj] = nil
			end
		end
		
		AntiLag = Visuals:CreateModule({
			Name = 'AntiLag',
			Tooltip = 'Removes textures and effects to improve performance.',
			Function = function(Enabled)
				if Enabled then
					AntiLag:Clean(workspace.DescendantAdded:Connect(DescendantAdded))
					AntiLag:Clean(workspace.DescendantRemoving:Connect(DescendantRemoved))
		
					local Children = workspace:QueryDescendants('BasePart, Decal, Texture, ParticleEmitter, Trail, Explosion, Sparkles, Smoke, Fire, ForceField')
					table.remove(Children, table.find(Children, workspace.Terrain))
					
					for _, Obj in Children do
						DescendantAdded(Obj, true)
					end
				else
					for Obj, Properties in Objects do
						for Property, OldValue in Properties do
							Obj[Property] = OldValue
						end
					end
					table.clear(Objects)
				end
			end
		})
	end)

	run(function() -- BoxESP
		local BoxESP, Mode, Priority, UseTeamColor, Thickness, SizeX, SizeY
		local UsePlayers, OutlineColor, FillColor, OutlineTransparency, FillTransparency
		local UseNPCs, NPC_FillColor, NPC_OutlineColor, NPC_OutlineTransparency, NPC_FillTransparency
		local UseLimits, MinDistance, MaxDistance
		
		local Folder
		local ScreenGui
		local Boxes = {}
		local Entities = 0
		
		local function EntityRemoved(Entity)
			local Box = Boxes[Entity.Character]
			if Box then
				Entities -= 1
				BoxESP:UpdateTextGUI()
				local Obj = Box.Frame or Box.Canvas
				Obj:Destroy()
				Boxes[Entity.Character] = nil
			end
		end
		
		local function CreateControlPointsTable(Amount)
			local tbl = {}
			for i = 1, Amount do
				tbl[i] = Path2DControlPoint.new()
			end
			return tbl
		end
		
		local function CreateLine(Name, Parent)
			local Line = Instance.new('Path2D')
			Line.Name = Name
			Line.Color3 = Color3.White
			Line.Thickness = Thickness.Value
			Line.Parent = Parent
			return Line
		end
		
		local function Vector2ToUDim2(Vec)
			return UDim2.fromOffset(Vec.X, Vec.Y)
		end
		
		local function EntityAdded(Entity)
			if Entity.Player and not UsePlayers.Enabled then return end
			if Entity.NPC and not UseNPCs.Enabled then return end
			if not PriorityCheck(Entity, Priority.Value) then return end
			
			Entities += 1
			BoxESP:UpdateTextGUI()
		
			local Player = Entity.Player
			local Name = Player and Player.Name or Entity.Character.Name
			local EntityColor = UseTeamColor.Enabled and EntityLib:GetEntityColor(Entity) or nil
			local OutlineTransparency = Player and OutlineTransparency.Value or NPC_OutlineTransparency.Value
			local FillTransparency = Player and FillTransparency.Value or NPC_FillTransparency.Value
			local OutlineColor = EntityColor or (Player and OutlineColor.Color or NPC_OutlineColor.Color)
			local FillColor = EntityColor or (Player and FillColor.Color or NPC_FillColor.Color)
		
			if Mode.Value == '2D' then
				local Box = Instance.new('Frame')
				Box.Name = `{Name}_BoxESP`
				Box.BackgroundColor3 = FillColor
				Box.BackgroundTransparency = FillTransparency
				Box.Active = false
				Box.Interactable = false
				Box.AnchorPoint = Vector2.new(0.5, 0.5)
				Box.ZIndex = 0
				Box.BorderSizePixel = 0
				Box.Visible = false
				Box.Parent = Folder
				
				local Outline = Instance.new('UIStroke')
				Outline.Thickness = Thickness.Value
				Outline.Color = OutlineColor
				Outline.Transparency = OutlineTransparency
				Outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				Outline.LineJoinMode = Enum.LineJoinMode.Miter
				Outline.BorderStrokePosition = Enum.BorderStrokePosition.Inner
				Outline.Parent = Box
			
				Boxes[Entity.Character] = {
					Frame = Box,
					Entity = Entity
				}
			elseif Mode.Value == '3D' then
				local Canvas = Instance.new('CanvasGroup')
				Canvas.Name = `{Name}_BoxESP`
				Canvas.Size = UDim2.fromScale(1, 1)
				Canvas.BackgroundTransparency = 1
				Canvas.Active = false
				Canvas.Interactable = false
				Canvas.GroupTransparency = OutlineTransparency
				Canvas.GroupColor3 = OutlineColor
				Canvas.Visible = false
				Canvas.Parent = ScreenGui
		
				local MainLine = CreateLine('Main', Canvas)
				local ExtraLine1 = CreateLine('Extra1', Canvas)
				local ExtraLine2 = CreateLine('Extra2', Canvas)
				local ExtraLine3 = CreateLine('Extra3', Canvas)
		
				Boxes[Entity.Character] = {
					Canvas = Canvas,
					MainLine = MainLine,
					ExtraLine1 = ExtraLine1,
					ExtraLine2 = ExtraLine2,
					ExtraLine3 = ExtraLine3,
					Entity = Entity,
					MainControlPoints = CreateControlPointsTable(10),
					ExtraControlPoints1 = CreateControlPointsTable(2),
					ExtraControlPoints2 = CreateControlPointsTable(2),
					ExtraControlPoints3 = CreateControlPointsTable(2),
				}
			end
		end
		
		local function RenderBoxes()
			local CameraPosition: vector = camera.CFrame.Position
			local CameraLookDirection: vector = camera.CFrame.LookVector
		
			for _, tbl in Boxes do
				local Box = tbl.Frame
				local Entity = tbl.Entity
		
				if EntityLib.Alive and UseLimits.Enabled then
					local Magnitude = vector.magnitude(EntityLib.Root.Position - Entity.Root.Position)
					if Magnitude > MaxDistance.Value or Magnitude < MinDistance.Value then
						Box.Visible = false
						continue
					end
				end
		
				if vector.dot(vector.normalize(Entity.Root.Position - CameraPosition), CameraLookDirection) < 0 then
					Box.Visible = false
					continue
				end
				
				local ScreenPoint, Visible = camera:WorldToViewportPoint(Entity.Root.Position)
		
				if Visible then
					Box.Size = UDim2.fromOffset(((134400 * SizeX.Value) / camera.FieldOfView) / ScreenPoint.Z, ((134400 * SizeY.Value) / camera.FieldOfView) / ScreenPoint.Z)
					Box.Position = UDim2.fromOffset(ScreenPoint.X, ScreenPoint.Y)
					Box.Visible = true
				else
					Box.Visible = false
				end
			end
		end
		
		local function Render3D_Boxes()
			local CameraPosition: vector = camera.CFrame.Position
			local CameraLookDirection: vector = camera.CFrame.LookVector
		
			for _, tbl in Boxes do
				local Entity = tbl.Entity
		
				if EntityLib.Alive and UseLimits.Enabled then
					local Magnitude = vector.magnitude(EntityLib.Root.Position - Entity.Root.Position)
					if Magnitude > MaxDistance.Value or Magnitude < MinDistance.Value then
						tbl.Canvas.Visible = false
						continue
					end
				end
		
				if vector.dot(vector.normalize(Entity.Root.Position - CameraPosition), CameraLookDirection) < 0 then
					tbl.Canvas.Visible = false
					continue
				end
		
				local MainLine = tbl.MainLine
				local ExtraLine1 = tbl.ExtraLine1
				local ExtraLine2 = tbl.ExtraLine2
				local ExtraLine3 = tbl.ExtraLine3
		
				local MiddleCFrame = CFrame.Angles(Entity.Root.CFrame:ToOrientation()) + Entity.Root.AssemblyCenterOfMass
		
				if select(2, camera:WorldToViewportPoint(Entity.Root.Position)) then
					local MainControlPoints = tbl.MainControlPoints
					local ExtraControlPoints1 = tbl.ExtraControlPoints1
					local ExtraControlPoints2 = tbl.ExtraControlPoints2
					local ExtraControlPoints3 = tbl.ExtraControlPoints3
		
					local Size = Entity.Character:GetExtentsSize() / 2
					local X = Size.X
					local Y = Size.Y
					local Z = Size.X
		
					local FrontTopLeftPoint = camera:WorldToViewportPoint(MiddleCFrame:ToWorldSpace(CFrame.new(-X, Y, -Z)).Position)
					local FrontTopRightPoint = camera:WorldToViewportPoint(MiddleCFrame:ToWorldSpace(CFrame.new(X, Y, -Z)).Position)
					local FrontBottomRightPoint = camera:WorldToViewportPoint(MiddleCFrame:ToWorldSpace(CFrame.new(X, -Y, -Z)).Position)
					local FrontBottomLeftPoint = camera:WorldToViewportPoint(MiddleCFrame:ToWorldSpace(CFrame.new(-X, -Y, -Z)).Position)
		
					local BackBottomLeftPoint = camera:WorldToViewportPoint(MiddleCFrame:ToWorldSpace(CFrame.new(-X, -Y, Z)).Position)
					local BackBottomRightPoint = camera:WorldToViewportPoint(MiddleCFrame:ToWorldSpace(CFrame.new(X, -Y, Z)).Position)
					local BackTopRightPoint = camera:WorldToViewportPoint(MiddleCFrame:ToWorldSpace(CFrame.new(X, Y, Z)).Position)
					local BackTopLeftPoint = camera:WorldToViewportPoint(MiddleCFrame:ToWorldSpace(CFrame.new(-X, Y, Z)).Position)
		
					MainControlPoints[1].Position = Vector2ToUDim2(FrontBottomLeftPoint)
					MainControlPoints[2].Position = Vector2ToUDim2(FrontBottomRightPoint)
					MainControlPoints[3].Position = Vector2ToUDim2(BackBottomRightPoint)
					MainControlPoints[4].Position = Vector2ToUDim2(BackBottomLeftPoint)
					MainControlPoints[5].Position = Vector2ToUDim2(FrontBottomLeftPoint)
					MainControlPoints[6].Position = Vector2ToUDim2(FrontTopLeftPoint)
					MainControlPoints[7].Position = Vector2ToUDim2(FrontTopRightPoint)
					MainControlPoints[8].Position = Vector2ToUDim2(BackTopRightPoint)
					MainControlPoints[9].Position = Vector2ToUDim2(BackTopLeftPoint)
					MainControlPoints[10].Position = Vector2ToUDim2(FrontTopLeftPoint)
		
					ExtraControlPoints1[1].Position = Vector2ToUDim2(FrontBottomRightPoint)
					ExtraControlPoints1[2].Position = Vector2ToUDim2(FrontTopRightPoint)
		
					ExtraControlPoints2[1].Position = Vector2ToUDim2(BackBottomRightPoint)
					ExtraControlPoints2[2].Position = Vector2ToUDim2(BackTopRightPoint)
		
					ExtraControlPoints3[1].Position = Vector2ToUDim2(BackBottomLeftPoint)
					ExtraControlPoints3[2].Position = Vector2ToUDim2(BackTopLeftPoint)
		
					MainLine:SetControlPoints(MainControlPoints)
					ExtraLine1:SetControlPoints(ExtraControlPoints1)
					ExtraLine2:SetControlPoints(ExtraControlPoints2)
					ExtraLine3:SetControlPoints(ExtraControlPoints3)
		
					tbl.Canvas.Visible = true
				else
					tbl.Canvas.Visible = false
				end
			end
		end
		
		local function UpdateBoxes()
			for _, tbl in Boxes do
				local Entity = tbl.Entity
				local Player = Entity.Player
				local EntityColor = UseTeamColor.Enabled and EntityLib:GetEntityColor(Entity) or nil
		
				if Mode.Value == '2D' then
					local Frame = tbl.Frame
					local Outline = Frame.UIStroke
			
					Frame.BackgroundColor3 = EntityColor or (Player and FillColor.Color or NPC_FillColor.Color)
					Frame.BackgroundTransparency = Player and FillTransparency.Value or NPC_FillTransparency.Value
					Outline.Transparency = Player and OutlineTransparency.Value or NPC_OutlineTransparency.Value
					Outline.Color = EntityColor or (Player and OutlineColor.Color or NPC_OutlineColor.Color)
					Outline.Thickness = Thickness.Value
				else
					tbl.Canvas.GroupColor3 = EntityColor or (Player and OutlineColor.Color or NPC_OutlineColor.Color)
					tbl.Canvas.GroupTransparency = Player and OutlineTransparency.Value or NPC_OutlineTransparency.Value
					tbl.MainLine.Thickness = Thickness.Value
					tbl.ExtraLine1.Thickness = Thickness.Value
					tbl.ExtraLine2.Thickness = Thickness.Value
					tbl.ExtraLine3.Thickness = Thickness.Value
				end
			end
		end
		
		BoxESP = Visuals:CreateModule({
			Name = 'BoxESP',
			Tooltip = 'Renders Boxes over Players/NPCs',
			Function = function(Enabled)
				if Enabled then
					if Mode.Value == '2D' then
						Folder = Instance.new('Folder')
						Folder.Name = 'BoxESP'
						Folder.Parent = TidalWave.Gui
					else
						ScreenGui = Instance.new('ScreenGui')
						ScreenGui.Name = 'BoxESP'
						ScreenGui.IgnoreGuiInset = true
						ScreenGui.DisplayOrder = -1
						ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
						ScreenGui.Parent = TidalWave.Gui
					end
					
					BoxESP:Clean(RunService.PreRender:Connect(Mode.Value == '2D' and RenderBoxes or Render3D_Boxes))
					BoxESP:Clean(EntityLib.Events.EntityAdded:Connect(EntityAdded))
					BoxESP:Clean(EntityLib.Events.EntityRemoved:Connect(EntityRemoved))
					for _, Entity in EntityLib.List do
						EntityAdded(Entity)
					end
				else
					if Folder then
						Folder:Destroy()
						Folder = nil
					end
					if ScreenGui then
						ScreenGui:Destroy()
						ScreenGui = nil
					end
		
					Entities = 0
					table.clear(Boxes)
				end
			end,
			ExtraText = function()
				return tostring(Entities)
			end
		})
		
		Mode = BoxESP:CreateDropdown({
			Name = 'Mode',
			List = {'2D', '3D'},
			Restart = true
		})
		
		Priority = BoxESP:CreateDropdown({
			Name = 'Priority',
			List = {'All', 'Enemies', 'Teammates', 'Friends'},
			Restart = true
		})
		
		UseTeamColor = BoxESP:CreateToggle({
			Name = 'Use Team Color',
			Tooltip = 'Uses team based coloring for boxes.',
			Default = true,
			Function = UpdateBoxes
		})
		
		UsePlayers = BoxESP:CreateToggle({
			Name = 'Players',
			Tooltip = 'Whether or not to show players',
			Default = true,
			Restart = true
		})
		
		OutlineColor = UsePlayers:CreateColorPicker({
			Name = 'Outline Color',
			Function = UpdateBoxes
		})
		
		FillColor = UsePlayers:CreateColorPicker({
			Name = 'Fill Color',
			Function = UpdateBoxes
		})
		
		OutlineTransparency = UsePlayers:CreateTransparencySlider({
			Name = 'Outline Transparency',
			Function = UpdateBoxes
		})
		
		FillTransparency = UsePlayers:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 1,
			Function = UpdateBoxes
		})
		
		UseNPCs = BoxESP:CreateToggle({
			Name = 'NPCs',
			Tooltip = 'Whether or not to show NPCs',
			Restart = true
		})
		
		NPC_OutlineColor = UseNPCs:CreateColorPicker({
			Name = 'NPC Outline Color',
			Function = UpdateBoxes
		})
		
		NPC_FillColor = UseNPCs:CreateColorPicker({
			Name = 'NPC Fill Color',
			Transparency = 1,
			Function = UpdateBoxes
		})
		
		NPC_OutlineTransparency = UseNPCs:CreateTransparencySlider({
			Name = 'NPC Outline Transparency',
			Function = UpdateBoxes
		})
		
		NPC_FillTransparency = UseNPCs:CreateTransparencySlider({
			Name = 'NPC Fill Transparency',
			Default = 1,
			Function = UpdateBoxes
		})
		
		Thickness = BoxESP:CreateSlider({
			Name = 'Outline Thickness',
			Default = 1,
			Min = 1,
			Max = 5,
			Function = UpdateBoxes
		})
		
		SizeX = BoxESP:CreateSlider({
			Name = 'X Size',
			Default = 1.5,
			Min = 0,
			Max = 3,
			Decimal = 100,
		})
		
		SizeY = BoxESP:CreateSlider({
			Name = 'Y Size',
			Default = 2.5,
			Min = 0,
			Max = 3,
			Decimal = 100,
		})
		
		UseLimits = BoxESP:CreateToggle({
			Name = 'Use Limits',
			Tooltip = 'Sets a minimum and maximum distance to render boxes inside.',
		})
		
		MinDistance = UseLimits:CreateSlider({
			Name = 'Min Distance',
			Default = 0,
			Min = 0,
			Max = 50
		})
		
		MaxDistance = UseLimits:CreateSlider({
			Name = 'Max Distance',
			Default = 1000,
			Min = 100,
			Max = 1000
		})
	end)

	run(function() -- Breadcrumbs
		local Breadcrumbs, Texture, Lifetime, Thickness, FadeIn, FadeOut
		
		local Trail, Point, Point2
		
		local function LocalAdded()
			Point.Parent = EntityLib.Root
			Point2.Parent = EntityLib.Root
			Trail.Parent = camera
		end
		
		Breadcrumbs = Visuals:CreateModule({
			Name = 'Breadcrumbs',
			Tooltip = 'Shows a trail behind your character.',
			Function = function(Enabled)
				if Enabled then
					Point = Instance.new('Attachment')
					Point.Position = vector.create(0, Thickness.Value - 2.7, 0)
		
					Point2 = Instance.new('Attachment')
					Point2.Position = vector.create(0, -Thickness.Value - 2.7, 0)
		
					Trail = Instance.new('Trail')
					Trail.Texture = Texture.Value
					Trail.TextureMode = Enum.TextureMode.Static
					Trail.Color = ColorSequence.new(FadeIn.Color, FadeOut.Color)
					Trail.Lifetime = Lifetime.Value
					Trail.Attachment0 = Point
					Trail.Attachment1 = Point2
					Trail.FaceCamera = true
		
					Breadcrumbs:Clean(Trail.Destroying:Once(function()
						task.delay(0, Breadcrumbs.Restart, Breadcrumbs)
					end))
		
					Breadcrumbs:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
		
					if EntityLib.Alive then
						LocalAdded()
					end
				else
					Trail:Destroy()
					Trail = nil
		
					Point:Destroy()
					Point = nil
		
					Point2:Destroy()
					Point2 = nil
				end
			end,
		})
		
		Texture = Breadcrumbs:CreateAssetTextBox({
			Name = 'Texture',
			Default = 'rbxassetid://14166981368',
			Placeholder = '[rbxassetid://12345]',
			Function = function(Asset)
				Trail.Texture = Asset
			end
		})
		
		FadeIn = Breadcrumbs:CreateColorPicker({
			Name = 'Fade In',
			Function = function(Color)
				if Trail then
					Trail.Color = ColorSequence.new(Color, FadeOut.Color)
				end
			end
		})
		
		FadeOut = Breadcrumbs:CreateColorPicker({
			Name = 'Fade Out',
			Function = function(Color)
				if Trail then
					Trail.Color = ColorSequence.new(FadeIn.Color, Color)
				end
			end
		})
		
		Lifetime = Breadcrumbs:CreateSlider({
			Name = 'Lifetime',
			Default = 3,
			Min = 1,
			Max = 5,
			Decimal = 10,
			Function = function(Val)
				if Trail then
					Trail.Lifetime = Val
				end
			end,
		})
		
		Thickness = Breadcrumbs:CreateSlider({
			Name = 'Thickness',
			Default = 0.1,
			Min = 0,
			Max = 2,
			Decimal = 100,
			Function = function(Val)
				if Point then
					Point.Position = vector.create(0, Val - 2.7, 0)
				end
		
				if Point2 then
					Point2.Position = vector.create(0, -Val - 2.7, 0)
				end
			end,
		})
	end)

	run(function() -- CameraMode
		local CameraMode, Mode
		local db, OldCameraMode
		
		local function GetCameraMode()
			return Mode.Value == 'First Person' and Enum.CameraMode.LockFirstPerson or Enum.CameraMode.Classic
		end
		
		CameraMode = Visuals:CreateModule({
			Name = 'CameraMode',
			Tooltip = 'Sets your camera to third/first person',
			Function = function(Enabled)
				if Enabled then
					OldCameraMode = localPlayer.CameraMode
					localPlayer.CameraMode = GetCameraMode()
					CameraMode:Clean(localPlayer:GetPropertyChangedSignal('CameraMode'):Connect(function()
						if db then return end
						db = true
						OldCameraMode = localPlayer.CameraMode
						localPlayer.CameraMode = GetCameraMode()
						db = false
					end))
				else
					if OldCameraMode then
						localPlayer.CameraMode = OldCameraMode
						OldCameraMode = nil
					end
		
					db = nil
				end
			end
		})
		
		Mode = CameraMode:CreateDropdown({
			Name = 'Camera Mode',
			List = {'Third Person', 'First Person'},
			Function = function(Val)
				if CameraMode.Enabled then
					db = true
					localPlayer.CameraMode = GetCameraMode()
					db = false
				end
			end
		})
	end)

	run(function() -- CameraZoom
		local CameraZoom, MinZoom, MaxZoom
		
		local db, db2, OldMinZoom, OldMaxZoom
		
		CameraZoom = Visuals:CreateModule({
			Name = 'CameraZoom',
			Tooltip = 'Sets your camera min/max zoom to the specified values.',
			Function = function(Enabled)
				if Enabled then
					OldMinZoom = localPlayer.CameraMinZoomDistance
					OldMaxZoom = localPlayer.CameraMaxZoomDistance
					localPlayer.CameraMaxZoomDistance = MaxZoom.Value
					localPlayer.CameraMinZoomDistance = MinZoom.Value
		
					CameraZoom:Clean(localPlayer:GetPropertyChangedSignal('CameraMinZoomDistance'):Connect(function()
						if db then return end
						db = true
						OldMinZoom = localPlayer.CameraMinZoomDistance
						localPlayer.CameraMinZoomDistance = MinZoom.Value
						db = false
					end))
		
					CameraZoom:Clean(localPlayer:GetPropertyChangedSignal('CameraMaxZoomDistance'):Connect(function()
						if db2 then return end
						db2 = true
						OldMaxZoom = localPlayer.CameraMaxZoomDistance
						localPlayer.CameraMaxZoomDistance = MaxZoom.Value
						db2 = false
					end))
				else
					localPlayer.CameraMinZoomDistance = OldMinZoom
					localPlayer.CameraMaxZoomDistance = OldMaxZoom
					OldMinZoom, OldMaxZoom = nil, nil
					db, db2 = nil, nil
				end
			end,
		})
		
		MinZoom = CameraZoom:CreateSlider({
			Name = 'Min Zoom',
			Default = math.round(localPlayer.CameraMinZoomDistance * 10) / 10,
			Min = 0.5,
			Max = 100,
			Decimal = 10,
			Function = function(Val)
				if CameraZoom.Enabled then
					db = true
					localPlayer.CameraMinZoomDistance = Val
					db = false
				end
			end
		})
		
		MaxZoom = CameraZoom:CreateSlider({
			Name = 'Max Zoom',
			Default = math.round(localPlayer.CameraMaxZoomDistance),
			Min = 1,
			Max = 1000,
			Function = function(Val)
				if CameraZoom.Enabled then
					db2 = true
					localPlayer.CameraMaxZoomDistance = Val
					db2 = false
				end
			end
		})
	end)

	run(function() -- Cape
		-- not vibe coded trust
		
		local Cape, Texture, Part, Motor
		
		local function CreateMotor()
			if Motor then
				Motor:Destroy()
				Motor = nil
			end
		
			local Part1 = EntityLib.Torso or EntityLib.Root
		
			Part.Parent = camera
			Motor = Instance.new('Motor6D')
			Motor.MaxVelocity = 0.08
			Motor.Part0 = Part
			Motor.Part1 = Part1
			Motor.C0 = CFrame.new(0, 2, 0) * CFrame.Angles(0, math.rad(-90), 0)
			Motor.C1 = CFrame.new(0, Part1.Size.Y / 2, 0.45) * CFrame.Angles(0, math.rad(90), 0)
			Motor.Parent = Part
		end
		
		local function LocalRemoved()
			Part.Parent = nil
		end
		
		local BASE_ANGLE_DEG       = 8    -- resting flare when standing still
		local SPEED_ANGLE_MULTI    = 0.9  -- how much horizontal speed pushes the cape back (deg per stud/s)
		local MAX_SPEED            = 90   -- cap used for the speed contribution
		local FALL_LIFT_MULTI      = 1    -- how much falling makes the cape billow upward
		local FALL_LIFT_CLAMP_UP   = 90   -- max degrees of lift from vertical velocity
		local FALL_LIFT_CLAMP_DOWN = 8    -- max degress of drop from vertical velocity
		local FLUTTER_SPEED_A      = 9    -- flutter speed a
		local FLUTTER_SPEED_B      = 13.7 -- flutter speed b
		local FLUTTER_STRENGTH     = 32   -- degrees, scaled down at low speed
		local SPRING_STIFFNESS     = 50   -- higher = snappier
		local SPRING_DAMPING       = 1    -- higher = less overshoot/wobble
		
		Cape = Visuals:CreateModule({
			Name = 'Cape',
			Tooltip = 'Adds a cool cape to your character',
			Function = function(Enabled)
				if Enabled then
					Part = Instance.new('Part')
					Part.Size = vector.create(2, 4, 0.1)
					Part.CanCollide = false
					Part.CanQuery = false
					Part.CastShadow = false
					Part.AudioCanCollide = false
					Part.Massless = true
					Part.Material = Enum.Material.SmoothPlastic
					Part.Color = Color3.Black
					Part.Parent = camera
		
					Cape:Clean(Part.Destroying:Once(function() -- me when violence district calls Destroy() for all Instances inside the Camera
						task.delay(0, Cape.Restart, Cape)
					end))
		
					if EntityLib.Alive then
						CreateMotor()
					end
					
					local SurfaceGui = Instance.new('SurfaceGui')
					SurfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
					SurfaceGui.Adornee = Part
					SurfaceGui.Parent = Part
		
					if Texture.Value:find('.webm') then
						local VideoFrame = Instance.new('VideoFrame')
						VideoFrame.Video = Texture.Value
						VideoFrame.Size = UDim2.fromScale(1, 1)
						VideoFrame.BackgroundTransparency = 1
						VideoFrame.Looped = true
						VideoFrame.Parent = SurfaceGui
						VideoFrame:Play()
					else
						local Image = Instance.new('ImageLabel')
						Image.Image = Texture.Value
						Image.Size = UDim2.fromScale(1, 1)
						Image.BackgroundTransparency = 1
						Image.Parent = SurfaceGui
					end
		
					local CurrentAngle = 0
					local AngleVelocity = 0
		
					Cape:Clean(EntityLib.Events.LocalAdded:Connect(CreateMotor))
					Cape:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
					Cape:Clean(RunService.PreRender:Connect(function(Delta)
						if EntityLib.Alive and Motor then
							local Vel = EntityLib.Root.AssemblyLinearVelocity
							local FlatVel = vector.create(Vel.X, 0, Vel.Z)
							local HorizontalVel = math.min(vector.magnitude(FlatVel), MAX_SPEED)
							local VerticalVel = Vel.Y
		
							local TargetAngle = math.rad(BASE_ANGLE_DEG + HorizontalVel * SPEED_ANGLE_MULTI) - math.rad(math.clamp(VerticalVel * FALL_LIFT_MULTI, -FALL_LIFT_CLAMP_UP, FALL_LIFT_CLAMP_DOWN))
		
							if HorizontalVel > 1 then
								local Now = os.clock()
								local Flutter = math.sin(Now * FLUTTER_SPEED_A) * 0.5 + math.sin(Now * FLUTTER_SPEED_B + 1.3) * 0.3
								local SpeedScale = math.clamp(HorizontalVel / 20, 0, 1)
								TargetAngle += math.rad(Flutter * SpeedScale * FLUTTER_STRENGTH)
							end
		
							local Diff = TargetAngle - CurrentAngle
							AngleVelocity += Diff * SPRING_STIFFNESS * Delta
							AngleVelocity *= math.exp(-SPRING_DAMPING * 10 * Delta)
							CurrentAngle += AngleVelocity * Delta
		
							Motor.DesiredAngle = CurrentAngle
						end
		
						local ThirdPerson = IsThirdPerson()
						SurfaceGui.Enabled = ThirdPerson
						Part.Transparency = ThirdPerson and 0 or 1
					end))
				else
					Part:Destroy()
					Part = nil
					
					if Motor then
						Motor:Destroy()
						Motor = nil
					end
				end
			end,
		})
		
		Texture = Cape:CreateAssetTextBox({
			Name = 'Texture',
			Default = 'rbxassetid://14637958134',
			Placeholder = '[rbxassetid://12345 | coolimage.png]',
			Restart = true
		})
	end)

	run(function() -- Chams
		local Chams, Mode, Priority, UseTeamColor, UseLimits, MinDistance, MaxDistance
		local ShowPlayers, OutlineColor, FillColor, OutlineTransparency, FillTransparency
		local ShowNPCs, NPC_OutlineColor, NPC_FillColor, NPC_OutlineTransparency, NPC_FillTransparency
		
		local Folder
		local Objects = {}
		local Threads = {}
		local Entities = 0
		local ViewportFrame, WorldModel
		
		local function EntityRemoved(Entity)
			if Threads[Entity.Character] then
				task.cancel(Threads[Entity.Character])
				Threads[Entity.Character] = nil
			end
		
			local tbl = Objects[Entity.Character]
			if tbl then
				Entities -= 1
				Chams:UpdateTextGUI()
				local Object = tbl.Highlight or tbl.Entity.Character
				Object:Destroy()
				Objects[Entity.Character] = nil
			end
		end
		
		local function EntityAdded(Entity)
			if not ShowPlayers.Enabled and Entity.Player then return end
			if not ShowNPCs.Enabled and Entity.NPC then return end
			if not PriorityCheck(Entity, Priority.Value) then return end
		
			Entities += 1
			Chams:UpdateTextGUI()
		
			local EntityColor = UseTeamColor.Enabled and EntityLib:GetEntityColor(Entity) or nil
			local Player = Entity.Player
			local Name = Player and Player.Name or Entity.Character.Name
		
			if Mode.Value == 'Highlight' then
				local Highlight = Instance.new('Highlight')
				Highlight.Name = Name .. '_Chams'
				Highlight.OutlineColor = EntityColor or (Player and OutlineColor.Color or NPC_OutlineColor.Color)
				Highlight.FillColor = EntityColor or (Player and FillColor.Color or NPC_FillColor.Color)
				Highlight.OutlineTransparency = (Player and OutlineTransparency.Value or NPC_OutlineTransparency.Value)
				Highlight.FillTransparency = (Player and FillTransparency.Value or NPC_FillTransparency.Value)
				Highlight.Adornee = Entity.Character
		
				if UseLimits.Enabled and EntityLib.Alive then
					local Distance = vector.magnitude(Entity.Root.Position - EntityLib.Root.Position)
					Highlight.Enabled = Distance >= MinDistance.Value and Distance <= MaxDistance.Value 
				end
		
				Highlight.Parent = Folder
			
				Objects[Entity.Character] = {
					Highlight = Highlight,
					Entity = Entity
				}
			else
				Threads[Entity.Character] = task.spawn(function()
					local OriginalAnimator = Entity.Animator or waitForChildOfClass(Entity.Character, 'Animator', 10)
					Entity.Character.Archivable = true
					local Clone = Entity.Character:Clone()
					Entity.Character.Archivable = false
					for _, Obj in Clone:QueryDescendants('LocalScript, Tool') do
						Obj:Destroy()
					end
					Clone.Parent = WorldModel
		
					local Humanoid = Clone:FindFirstChildOfClass('Humanoid')
					local Animator = Humanoid and Humanoid:FindFirstChildOfClass('Animator')
					if OriginalAnimator and Animator then
						Animator:SynchronizeWith(OriginalAnimator)
					end
		
					Objects[Entity.Character] = {
						Entity = Entity,
						Clone = Clone,
						Root = Humanoid.RootPart
					}
		
					Threads[Entity.Character] = nil
				end)
			end
		end
		
		local function UpdateHighlights()
			if Mode.Value == 'Highlight' then
				for _, tbl in Objects do
					local Entity = tbl.Entity
					local Highlight = tbl.Highlight
					local Player = Entity.Player
					local EntityColor = UseTeamColor.Enabled and EntityLib:GetEntityColor(Entity) or nil
			
					Highlight.OutlineColor = EntityColor or (Player and OutlineColor.Color or NPC_OutlineColor.Color)
					Highlight.FillColor = EntityColor or (Player and FillColor.Color or NPC_FillColor.Color)
					Highlight.OutlineTransparency = (Player and OutlineTransparency.Value or NPC_OutlineTransparency.Value)
					Highlight.FillTransparency = (Player and FillTransparency.Value or NPC_FillTransparency.Value)
				end
			end
		end
		
		local function ToggleHighlight(Object, Value)
			if Object.Highlight then
				Object.Highlight.Enabled = Value
			else
				Object.Clone.Parent = Value and WorldModel or nil
			end
		end
		
		Chams = Visuals:CreateModule({
			Name = 'Chams',
			Tooltip = 'Renders Players/NPCs through walls',
			Function = function(Enabled)
				if Enabled then
					if Mode.Value == 'Highlight' then
						Folder = Instance.new('Folder')
						Folder.Name = 'Chams'
						Folder.Parent = TidalWave.Gui
					else
						ViewportFrame = Instance.new('ViewportFrame')
						ViewportFrame.Name = 'Chams_Viewport'
						ViewportFrame.Size = UDim2.fromScale(1, 1)
						ViewportFrame.BackgroundTransparency = 1
						ViewportFrame.CurrentCamera = camera
						ViewportFrame.Ambient = Color3.White
						ViewportFrame.LightColor = Color3.White
						ViewportFrame.ImageColor3 = Color3.White
						ViewportFrame.ImageTransparency = 0
						ViewportFrame.LightDirection = vector.zero
						ViewportFrame.ZIndex = -1
						ViewportFrame.Parent = TidalWave.Gui
			
						WorldModel = Instance.new('WorldModel')
						WorldModel.Name = 'ChamsWorldModel'
						WorldModel.Parent = ViewportFrame
		
						Chams:Clean(RunService.PreRender:Connect(function()
							for _, Object in Objects do
								local Entity = Object.Entity
								if Object.Clone.Parent ~= nil then
									Object.Root.CFrame = Entity.Root.CFrame
								end
							end
						end))
					end
					
					Chams:Clean(EntityLib.Events.EntityAdded:Connect(EntityAdded))
					Chams:Clean(EntityLib.Events.EntityRemoved:Connect(EntityRemoved))
					for _, Entity in EntityLib.List do
						EntityAdded(Entity)
					end
		
					if UseLimits.Enabled then
						Chams:Clean(task.spawn(function()
							while task.wait(0.05) do
								if not EntityLib.Alive then continue end
		
								local LocalPosition = EntityLib.Root.Position
								for _, tbl in Objects do
									local Distance = vector.magnitude(tbl.Entity.Root.Position - LocalPosition)
									local WithinRange = Distance >= MinDistance.Value and Distance <= MaxDistance.Value
									ToggleHighlight(tbl, WithinRange)
								end
							end
						end))
					end
				else
					if Folder then
						Folder:Destroy()
						Folder = nil
					end
					if WorldModel then
						WorldModel:Destroy()
						WorldModel = nil
					end
					if ViewportFrame then
						ViewportFrame:Destroy()
						ViewportFrame = nil
					end
					Entities = 0
					table.clear(Objects)
				end
			end,
			ExtraText = function()
				return tostring(Entities)
			end,
		})
		
		Mode = Chams:CreateDropdown({
			Name = 'Mode',
			List = {'Highlight', 'ViewportFrame'},
			Tooltip = 'Highlight - Uses Roblox\'s highlights to render characters through walls.\nViewportFrame - Uses ViewportFrames to render characters through walls.',
			Restart = true
		})
		
		Priority = Chams:CreateDropdown({
			Name = 'Priority',
			List = {'All', 'Enemies', 'Teammates', 'Friends'},
			Restart = true
		})
		
		UseTeamColor = Chams:CreateToggle({
			Name = 'Use Team Color',
			Tooltip = 'Uses team based coloring for chams.',
			Default = true,
			Function = UpdateHighlights
		})
		
		ShowPlayers = Chams:CreateToggle({
			Name = 'Players',
			Tooltip = 'Whether or not to show players',
			Default = true,
			Restart = true
		})
		
		OutlineColor = ShowPlayers:CreateColorPicker({
			Name = 'Outline Color',
			Function = UpdateHighlights
		})
		
		FillColor = ShowPlayers:CreateColorPicker({
			Name = 'Fill Color',
			Function = UpdateHighlights
		})
		
		OutlineTransparency = ShowPlayers:CreateTransparencySlider({
			Name = 'Outline Transparency',
			Function = UpdateHighlights
		})
		
		FillTransparency = ShowPlayers:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 0.5,
			Function = UpdateHighlights
		})
		
		ShowNPCs = Chams:CreateToggle({
			Name = 'NPCs',
			Tooltip = 'Whether or not to show NPCs',
			Restart = true
		})
		
		NPC_OutlineColor = ShowNPCs:CreateColorPicker({
			Name = 'NPC Outline Color',
			Function = UpdateHighlights
		})
		
		NPC_FillColor = ShowNPCs:CreateColorPicker({
			Name = 'NPC Fill Color',
			Function = UpdateHighlights
		})
		
		NPC_OutlineTransparency = ShowNPCs:CreateTransparencySlider({
			Name = 'NPC Outline Transparency',
			Function = UpdateHighlights
		})
		
		NPC_FillTransparency = ShowNPCs:CreateTransparencySlider({
			Name = 'NPC Fill Transparency',
			Default = 0.5,
			Function = UpdateHighlights
		})
		
		UseLimits = Chams:CreateToggle({
			Name = 'Use Limits',
			Tooltip = 'Sets a minimum and maximum distance to render chams inside',
			Restart = true
		})
		
		MinDistance = UseLimits:CreateSlider({
			Name = 'Min Distance',
			Default = 0,
			Min = 0,
			Max = 50
		})
		
		MaxDistance = UseLimits:CreateSlider({
			Name = 'Max Distance',
			Default = 1000,
			Min = 100,
			Max = 1000
		})
	end)

	run(function() -- FovChanger
		local FovChanger, Fov
				
		local OldFov, db
		
		FovChanger = Visuals:CreateModule({
			Name = 'FovChanger',
			Tooltip = 'Sets your field of view to the specified value',
			Function = function(Enabled)
				if Enabled then
					OldFov = camera.FieldOfView
					camera.FieldOfView = Fov.Value
		
					FovChanger:Clean(camera:GetPropertyChangedSignal('FieldOfView'):Connect(function()
						if db then return end
						db = true
						OldFov = camera.FieldOfView
						camera.FieldOfView = Fov.Value
						db = false
					end))
				else
					if OldFov then
						camera.FieldOfView = OldFov
						OldFov = nil
					end
		
					db = false
				end
			end,
			ExtraText = function()
				return tostring(Fov.Value)
			end
		})
		
		function FovChanger:Enable()
			db = false
		end
		
		function FovChanger:Disable()
			db = true
		end
		
		Fov = FovChanger:CreateSlider({
			Name = 'Field Of View',
			Default = math.floor(camera.FieldOfView),
			Min = 1,
			Max = 120,
			Function = function(Val)
				if FovChanger.Enabled then
					db = true
					camera.FieldOfView = Val
					db = false
					FovChanger:UpdateTextGUI()
				end
			end
		})
	end)

	run(function() -- Fullbright
		local Fullbright
		
		local Bloom, db
		
		local AtmosphereProperties = {Density = 0, Offset = 0, Glare = 0, Haze = 0}
		local LightingProperties = {}
		local EnabledProperties = {}
		local OldValues = {}
		
		local function AddAtmosphere(Atmosphere)
			local OldAtmosphereProperties = {}
			for Prop, Value in AtmosphereProperties do
				OldAtmosphereProperties[Prop] = Atmosphere[Prop]
				Atmosphere[Prop] = Value
			end
		
			local db2 = false
			Fullbright:Clean(Atmosphere.Changed:Connect(function(Property)
				if AtmosphereProperties[Property] and not db2 then
					db2 = true
					OldAtmosphereProperties[Property] = Atmosphere[Property]
					Atmosphere[Property] = AtmosphereProperties[Property]
					db2 = false
				end
			end))
		
			OldValues[Atmosphere] = OldAtmosphereProperties
		end
		
		local function AddEffect(Effect)
			local IsGameBloom = Effect ~= Bloom
		
			local OldEffectProperties = {
				Enabled = Effect.Enabled
			}
		
			Effect.Enabled = not IsGameBloom
			Fullbright:Clean(Effect:GetPropertyChangedSignal('Enabled'):Connect(function()
				OldEffectProperties.Enabled = Effect.Enabled
				Effect.Enabled = not IsGameBloom
			end))
		
			OldValues[Effect] = OldEffectProperties
		end
		
		local function Lighting_DescendantAdded(Obj)
			if Obj:IsA('Atmosphere') then
				AddAtmosphere(Obj)
			elseif Obj:IsA('PostEffect') then
				AddEffect(Obj)
			end
		end
		
		local function Camera_DescendantAdded(Obj)
			if Obj:IsA('PostEffect') then
				AddEffect(Obj)
			end
		end
		
		Fullbright = Visuals:CreateModule({
			Name = 'Fullbright',
			Tooltip = 'Increases the brightness of lighting and removes visual effects that can make it harder to see',
			Function = function(Enabled)
				if Enabled then
					Bloom = Instance.new('BloomEffect')
					Bloom.Intensity = 0
					Bloom.Size = 0
					Bloom.Threshold = 0
					Bloom.Parent = Lighting
		
					local OldLightingProperties = {}
					for Prop, v in LightingProperties do
						OldLightingProperties[Prop] = Lighting[Prop]
						if EnabledProperties[Prop].Enabled then
							Lighting[Prop] = v.Value or v.Color
						end
					end
		
					OldValues[Lighting] = OldLightingProperties
					Fullbright:Clean(Lighting.Changed:Connect(function(Property)
						local ConfiguredOption = LightingProperties[Property]
						if ConfiguredOption and EnabledProperties[Property].Enabled and not db then
							db = true
							OldLightingProperties[Property] = Lighting[Property]
							Lighting[Property] = ConfiguredOption.Value or ConfiguredOption.Color
							db = false
						end
					end))
		
					Fullbright:Clean(Lighting.DescendantAdded:Connect(Lighting_DescendantAdded))
					Fullbright:Clean(camera.DescendantAdded:Connect(Camera_DescendantAdded))
		
					for _, Effect in Lighting:QueryDescendants('Atmosphere, PostEffect') do
						Lighting_DescendantAdded(Effect)
					end
					for _, Effect in camera:QueryDescendants('PostEffect') do
						Camera_DescendantAdded(Effect)
					end
				else
					Bloom:Destroy()
					Bloom = nil
					db = nil
					for Obj, tbl in OldValues do
						for Prop, Value in tbl do
							Obj[Prop] = Value
						end
					end
					table.clear(OldValues)
				end
			end
		})
		
		local function ChangeProperty(Property, Val)
			if Fullbright.Enabled and EnabledProperties[Property].Enabled then
				db = true
				Lighting[Property] = Val
				db = false
			end
		end
		
		local function AddProperty(Name: string, Property: string, Default: boolean?)
			EnabledProperties[Property] = Fullbright:CreateToggle({
				Name = Name,
				Default = Default == true or Default == nil,
				Restart = true
			})
		end
		
		local function AddPropertySlider(Name: string, Property: string, Default: number, Min: number, Max: number, Decimal: number?)
			LightingProperties[Property] = EnabledProperties[Property]:CreateSlider({
				Name = Name,
				Default = Default,
				Min = Min,
				Max = Max,
				Decimal = Decimal,
				Function = function(Val)
					ChangeProperty(Property, Val)
				end
			})
		end
		
		local function AddPropertyColorPicker(Name: string, Property: string, Default: Color3?)
			LightingProperties[Property] = EnabledProperties[Property]:CreateColorPicker({
				Name = Name,
				Default = Default,
				Function = function(Color)
					ChangeProperty(Property, Color)
				end
			})
		end
		
		local function AddPropertyToggle(Name: string, Property: string, Default: boolean?)
			LightingProperties[Property] = EnabledProperties[Property]:CreateToggle({
				Name = Name,
				Default = Default == true or Default == nil,
				Function = function(Enabled)
					ChangeProperty(Property, Enabled)
				end
			})
		end
		
		AddProperty('Set Exposure', 'ExposureCompensation')
		AddPropertySlider('Exposure', 'ExposureCompensation', 0, -3, 3, 100)
		
		AddProperty('Set Brightness', 'Brightness')
		AddPropertySlider('Brightness', 'Brightness', 3, 0, 10, 10)
		
		AddProperty('Set Ambient', 'Ambient')
		AddPropertyColorPicker('Ambient', 'Ambient')
		
		AddProperty('Set Outdoor Ambient', 'OutdoorAmbient')
		AddPropertyColorPicker('Outdoor Ambient', 'OutdoorAmbient')
		
		AddProperty('Set Color Shift Bottom', 'ColorShift_Bottom')
		AddPropertyColorPicker('Color Shift Bottom', 'ColorShift_Bottom')
		
		AddProperty('Set Color Shift Top', 'ColorShift_Top')
		AddPropertyColorPicker('Color Shift Top', 'ColorShift_Top')
		
		AddProperty('Set Shadows', 'GlobalShadows')
		AddPropertyToggle('Shadows', 'GlobalShadows', false)
		
		AddProperty('Set Diffuse Scale', 'EnvironmentDiffuseScale')
		AddPropertySlider('Diffuse Scale', 'EnvironmentDiffuseScale', 0, 0, 1, 100)
		
		AddProperty('Set Specular Scale', 'EnvironmentSpecularScale')
		AddPropertySlider('Specular Scale', 'EnvironmentSpecularScale', 0, 0, 1, 100)
		
		AddProperty('Set Clock Time', 'ClockTime')
		AddPropertySlider('Clock Time', 'ClockTime', 12, 0, 24, 10)
		
		AddProperty('Set Fog Start', 'FogStart')
		AddPropertySlider('Fog Start', 'FogStart', 0, 0, 100)
		
		AddProperty('Set Fog End', 'FogEnd')
		AddPropertySlider('Fog End', 'FogEnd', 100000, 0, 100000)
		
		AddProperty('Set Fog Color', 'FogColor')
		AddPropertyColorPicker('Fog Color', 'FogColor')
	end)

	run(function() -- NameTags
		local NameTags, TextSize, Font, Priority, UseTeamColor, UseLimits, MinDistance, MaxDistance
		local UsePlayers, TextColor, BackgroundColor, BackgroundTransparency
		local UseNPCs, NPC_TextColor, NPC_BackgroundColor, NPC_BackgroundTransparency
		local ShowName, ShowDisplayName, ShowHealth, ShowHealthAsPercentage, ShowDistance, PixelsOffset
		
		local Folder
		local Entities = 0
		local Rendered = {}
		
		local function EntityRemoved(Entity)
			local tbl = Rendered[Entity.Character]
			if tbl then
				Entities -= 1
				NameTags:UpdateTextGUI()
				tbl.NameTag:Destroy()
				Rendered[Entity.Character] = nil
			end
		end
		
		local function EntityAdded(Entity)
			if Entity.Player and not UsePlayers.Enabled then return end
			if Entity.NPC and not UseNPCs.Enabled then return end
			if not PriorityCheck(Entity, Priority.Value) then return end
		
			Entities += 1
			NameTags:UpdateTextGUI()
		
			local Player = Entity.Player
			local EntityColor = UseTeamColor.Enabled and EntityLib:GetEntityColor(Entity) or nil
		
			local TextLabel = Instance.new('TextLabel')
			TextLabel.Active = false
			TextLabel.Interactable = false
			TextLabel.Name = `{Player and Player.Name or Entity.Character.Name}_NameTag`
			TextLabel.BorderSizePixel = 0
			TextLabel.BackgroundColor3 = Player and BackgroundColor.Color or NPC_BackgroundColor.Color
			TextLabel.BackgroundTransparency = Player and BackgroundTransparency.Value or NPC_BackgroundTransparency.Value
			TextLabel.TextColor3 = EntityColor or (Player and TextColor.Color or NPC_TextColor.Color)
			TextLabel.TextSize = TextSize.Value
			TextLabel.FontFace = Font.Value
			TextLabel.AnchorPoint = Vector2.new(0.5, 0.5)
			TextLabel.RichText = true
			TextLabel.ZIndex = 0
			TextLabel.Parent = Folder
		
			Rendered[Entity.Character] = {
				NameTag = TextLabel,
				Entity = Entity
			}
		
			return TextLabel
		end
		
		local StudsOffsetVector = vector.yAxis
		
		local function RenderNameTags()
			local CameraPosition: vector = camera.CFrame.Position
			local CameraLookDirection: vector = camera.CFrame.LookVector
		
			for _, tbl in Rendered do
				local NameTag = tbl.NameTag
				local Entity = tbl.Entity
		
				if vector.dot(vector.normalize(Entity.Root.Position - CameraPosition), CameraLookDirection) < 0 then
					NameTag.Visible = false
					continue
				end
		
				if EntityLib.Alive and UseLimits.Enabled then
					local Magnitude = vector.magnitude(EntityLib.Root.Position - Entity.Root.Position)
					if Magnitude > MaxDistance.Value or Magnitude < MinDistance.Value then
						NameTag.Visible = false
						continue
					end
				end
		
				local HeadPos, HeadOnScreen = camera:WorldToViewportPoint(Entity.Head.Position + StudsOffsetVector)
				if HeadOnScreen then
					local Text = ''
					local Player = Entity.Player
					local Character = Entity.Character
		
					if ShowDistance.Enabled and EntityLib.Alive then
						Text ..= `[<font color = 'rgb(255, 255, 255)'>{math.floor(vector.magnitude(EntityLib.Root.Position - Entity.Root.Position))}</font>]`
					end
		
					if ShowName.Enabled and ShowDisplayName.Enabled then
						Text ..= `{Text == '' and '' or ' '}{Player and getFullPlayerName(Player) or Character.Name}`
					elseif ShowName.Enabled then
						Text ..= `{Text == '' and '' or ' '}{Player and Player.Name or Character.Name}`
					elseif ShowDisplayName.Enabled then
						Text ..= `{Text == '' and '' or ' '}{Player and Player.DisplayName or Character.Name}`
					end
		
					if ShowHealth.Enabled then
						local Alpha = (Entity.Health or 100) / (Entity.MaxHealth or 100)
						local HealthColor = Color3.fromHSV((1 / 3) * Alpha, 1, 1)
						local Health = math.floor(ShowHealthAsPercentage.Enabled and Alpha * 100 or Entity.Health or 100)
						Text ..= `{Text == '' and '' or ' '}<font color = '#{HealthColor:ToHex()}'>{Health}{ShowHealthAsPercentage.Enabled and '%' or ''}</font>`
					end
		
					if NameTag.Text ~= Text then
						local TextBounds = getTextBounds(Text, TextSize.Value, Font.Value)
						NameTag.Text = Text
						NameTag.Size = UDim2.fromOffset(TextBounds.X + 8, TextBounds.Y + 8)
					end
					
					NameTag.Position = UDim2.fromOffset(HeadPos.X, HeadPos.Y - PixelsOffset.Value)
					NameTag.Visible = true
				else
					NameTag.Visible = false
				end
			end
		end
		
		local function UpdateNameTags()
			if not NameTags.Enabled then return end
			for _, tbl in Rendered do
				local NameTag = tbl.NameTag
				local Entity = tbl.Entity
				local Player = tbl.Entity.Player
				local EntityColor = UseTeamColor.Enabled and EntityLib:GetEntityColor(Entity) or nil
				
				NameTag.BackgroundColor3 = Player and BackgroundColor.Color or NPC_BackgroundColor.Color
				NameTag.BackgroundTransparency = Player and BackgroundTransparency.Value or NPC_BackgroundTransparency.Value
				NameTag.TextColor3 = EntityColor or (Player and TextColor.Color or NPC_TextColor.Color)
				NameTag.TextSize = TextSize.Value
				NameTag.FontFace = Font.Value
			end
		end
		
		NameTags = Visuals:CreateModule({
			Name = 'NameTags',
			Function = function(Enabled)
				if Enabled then
					Folder = Instance.new('Folder')
					Folder.Name = 'NameTags'
					Folder.Parent = TidalWave.Gui
		
					NameTags:Clean(EntityLib.Events.EntityAdded:Connect(EntityAdded))
					NameTags:Clean(EntityLib.Events.EntityRemoved:Connect(EntityRemoved))
					NameTags:Clean(RunService.PreRender:Connect(RenderNameTags))
					
					for _, Ent in EntityLib.List do
						EntityAdded(Ent)
					end
				else
					Folder:Destroy()
					Folder = nil
					
					Entities = 0
					table.clear(Rendered)
				end
			end,
			ExtraText = function()
				return tostring(Entities)
			end
		})
		
		Priority = NameTags:CreateDropdown({
			Name = 'Priority',
			List = {'All', 'Enemies', 'Teammates', 'Friends'},
			Restart = true
		})
		
		UseTeamColor = NameTags:CreateToggle({
			Name = 'Use Team Color',
			Tooltip = 'Uses team based coloring for NameTag text color.',
			Default = true,
			Function = UpdateNameTags
		})
		
		UsePlayers = NameTags:CreateToggle({
			Name = 'Players',
			Tooltip = 'Whether or not to show players',
			Default = true,
			Restart = true
		})
		
		TextColor = UsePlayers:CreateColorPicker({
			Name = 'Text Color',
			Function = UpdateNameTags
		})
		
		BackgroundColor = UsePlayers:CreateColorPicker({
			Name = 'Background Color',
			Default = Color3.Black,
			Function = UpdateNameTags
		})
		
		BackgroundTransparency = UsePlayers:CreateTransparencySlider({
			Name = 'Background Transparency',
			Default = 0.5,
			Function = UpdateNameTags
		})
		
		UseNPCs = NameTags:CreateToggle({
			Name = 'NPCs',
			Tooltip = 'Whether or not to show NPCs',
			Restart = true
		})
		
		NPC_TextColor = UseNPCs:CreateColorPicker({
			Name = 'NPC Text Color',
			Function = UpdateNameTags
		})
		
		NPC_BackgroundColor = UseNPCs:CreateColorPicker({
			Name = 'NPC Background Color',
			Default = Color3.Black,
			Function = UpdateNameTags
		})
		
		NPC_BackgroundTransparency = UseNPCs:CreateTransparencySlider({
			Name = 'NPC Background Transparency',
			Default = 0.5,
			Function = UpdateNameTags
		})
		
		TextSize = NameTags:CreateSlider({
			Name = 'Text Size',
			Default = 16,
			Min = 8,
			Max = 32,
			Function = UpdateNameTags
		})
		
		Font = NameTags:CreateFont({
			Name = 'Font',
			Function = UpdateNameTags
		})
		
		NameTags:CreateSlider({
			Name = 'Studs Offset',
			Default = 1,
			Min = 0,
			Max = 10,
			Decimal = 100,
			Function = function(Val)
				StudsOffsetVector = vector.create(0, Val, 0)
			end
		})
		
		PixelsOffset = NameTags:CreateSlider({
			Name = 'Pixels Offset',
			Default = 12,
			Min = 0,
			Max = 50
		})
		
		ShowName = NameTags:CreateToggle({
			Name = 'Name',
			Default = true
		})
		
		ShowDisplayName = NameTags:CreateToggle({
			Name = 'Display Name',
		})
		
		ShowHealth = NameTags:CreateToggle({
			Name = 'Health',
			Default = true
		})
		
		ShowHealthAsPercentage = ShowHealth:CreateToggle({
			Name = 'Show Health As Percentage',
		})
		
		ShowDistance = NameTags:CreateToggle({
			Name = 'Distance',
			Default = true
		})
		
		UseLimits = NameTags:CreateToggle({
			Name = 'Use Limits',
			Tooltip = 'Sets a minimum and maximum distance to render nametags inside',
		})
		
		MinDistance = UseLimits:CreateSlider({
			Name = 'Min Distance',
			Default = 0,
			Min = 0,
			Max = 50
		})
		
		MaxDistance = UseLimits:CreateSlider({
			Name = 'Max Distance',
			Default = 1000,
			Min = 100,
			Max = 1000
		})
	end)

	run(function() -- NoRender
		Visuals:CreateModule({
			Name = 'NoRender',
			Tooltip = 'Disables 3D Rendering',
			Function = function(Enabled)
				RunService:Set3dRenderingEnabled(not Enabled)
			end
		})
	end)

	run(function() -- PartESP
		local PartESP, NameCheckMethod, HighlightType, OutlineColor, OutlineTransparency, FillColor, FillTransparency, SearchMethod, Names, FilterType
				
		local DepthMode
		local Shading, ModelSizeMode
		
		local Folder, Path
		local Highlights = {}
		local BoxConnections = {}
		
		local function GetSize(Part)
			if Part:IsA('Model') then
				if ModelSizeMode.Value == 'ExtentsSize' or Part.PrimaryPart == nil then
					return Part:GetExtentsSize()
				else
					return Part.PrimaryPart.Size
				end
			else
				return Part.Size
			end
		end
		
		local function HighlightPart(Part)
			if HighlightType.Value == 'Highlight' then
				local Highlight = Instance.new('Highlight')
				Highlight.Name = `{Part.Name}_ESP`
				Highlight.OutlineColor = OutlineColor.Color
				Highlight.FillColor = FillColor.Color
				Highlight.OutlineTransparency = OutlineTransparency.Value
				Highlight.FillTransparency = FillTransparency.Value
				Highlight.DepthMode = Enum.HighlightDepthMode[DepthMode.Value]
				Highlight.Adornee = Part
				Highlight.Parent = Folder
		
				table.insert(Highlights, Highlight)
			else
				local Box = Instance.new('BoxHandleAdornment')
				Box.Shading = Enum.AdornShading[Shading.Value]
				Box.Size = GetSize(Part)
				Box.Name = `{Part.Name}_ESP`
				Box.Color3 = FillColor.Color
				Box.Transparency = FillTransparency.Value
				Box.Adornee = Part
				Box.ZIndex = 1
				Box.Parent = Folder
		
				BoxConnections[Box] = {
					PartESP:Clean(Part.ChildAdded:Connect(function(Child)
						if Child:IsA('BasePart') then
							Box.Size = GetSize(Part)
						end
					end)),
					PartESP:Clean(Part.ChildRemoved:Connect(function(Child)
						if Child:IsA('BasePart') then
							Box.Size = GetSize(Part)
						end
					end))
				}
			end
		end
		
		local function NameCheck(Child)
			if FilterType.Value == 'None' then return true end
			local Name = Child.Name:lower()
			for _, v in Names.Enabled do
				local ListName = v:lower()
				if NameCheckMethod.Value == 'Exact Name' then
					return if FilterType.Value == 'Include' then Name:sub(1, #ListName) == Name else Name:sub(1, #ListName) ~= Name
				else
					return if FilterType == 'Include' then Name:match(ListName) else not Name:match(ListName)
				end
			end
			return false
		end
		
		local function ChildRemoved(Child)
			for _, Highlight in Highlights do
				if Highlight.Adornee == Child then
					Highlight:Destroy()
					Highlights[Highlight] = nil
					break
				end
			end
		
			for Box, tbl in BoxConnections do
				if Box.Adornee == Child then
					Box:Destroy()
					for _, Connection in tbl do
						Connection:Disconnect()
					end
					table.clear(tbl)
					BoxConnections[Box] = nil
					break
				end
			end
		end
		
		local function Loop(Obj)
			for _, v in Obj:GetChildren() do
				if v:IsA('Folder') then
					Loop(v)
				elseif (v:IsA('BasePart') or v:IsA('Model')) and NameCheck(v) then
					HighlightPart(v)
				end
			end
		
			PartESP:Clean(Obj.ChildAdded:Connect(function(Child)
				if (Child:IsA('Model') or Child:IsA('BasePart')) and NameCheck(Child) then
					HighlightPart(Child)
				end
			end))
			
			PartESP:Clean(Obj.ChildRemoved:Connect(function(Child)
				if Child:IsA('Model') or Child:IsA('BasePart') then
					ChildRemoved(Child)
				end
			end))
		end
		
		local function UpdateHighlights()
			for Highlight in Highlights do
				Highlight.OutlineColor = OutlineColor.Color
				Highlight.FillColor = FillColor.Color
				Highlight.OutlineTransparency = OutlineTransparency.Value
				Highlight.FillTransparency = FillTransparency.Value
			end
		
			for Box in BoxConnections do
				Box.Color3 = FillColor.Color
				Box.Transparency = FillTransparency.Value
			end
		end
		
		PartESP = Visuals:CreateModule({
			Name = 'PartESP',
			Function = function(Enabled)
				if Enabled then
					Folder = Instance.new('Folder')
					Folder.Name = 'PartESP'
					Folder.Parent = TidalWave.Gui
		
					local RootPath = Path or workspace
		
					if SearchMethod.Value == 'Children' then
						Loop(RootPath)
					else
						for _, v in RootPath:QueryDescendants('BasePart, Model') do
							if NameCheck(v) then
								HighlightPart(v)
							end
						end
		
						PartESP:Clean(RootPath.DescendantAdded:Connect(function(Child)
							if Child:IsA('BasePart') or Child:IsA('Model') then
								if NameCheck(Child) then
									HighlightPart(Child)
								end
							end
						end))
		
						PartESP:Clean(RootPath.DescendantRemoving:Connect(function(Child)
							if Child:IsA('Model') or Child:IsA('BasePart') then
								ChildRemoved(Child)
							end
						end))
					end
				else
					Folder:Destroy()
					Folder = nil
					table.clear(Highlights)
					table.clear(BoxConnections)
				end
			end
		})
		
		HighlightType = PartESP:CreateDropdown({
			Name = 'Highlight Type',
			List = {'Highlight', 'BoxHandle'},
			Restart = true
		})
		
		Shading = HighlightType:BindDropdownTo('BoxHandle', {
			Name = 'Shading',
			List = {'AlwaysOnTop', 'Default', 'Shaded', 'XRay', 'XRayShaded'},
			Function = function(Val)
				for _, Highlight in Highlights do
					Highlight.Shading = Enum.AdornShading[Val]
				end
			end,
		})
		
		ModelSizeMode = HighlightType:BindDropdownTo('BoxHandle', {
			Name = 'Model Size Mode',
			List = {'ExtentsSize', 'PrimaryPart'},
			Function = function(Val)
				for Box in BoxConnections do
					Box.Size = GetSize(Box.Adornee)
				end
			end
		})
		
		DepthMode = HighlightType:BindDropdownTo('Highlight', {
			Name = 'Depth Mode',
			List = {'AlwaysOnTop', 'Occluded'},
			Function = function(Val)
				for _, Highlight in Highlights do
					Highlight.DepthMode = Enum.HighlightDepthMode[Val]
				end
			end,
		})
		
		OutlineColor = HighlightType:BindColorPickerTo('Highlight', {
			Name = 'Outline Color',
			Function = UpdateHighlights
		})
		
		FillColor = PartESP:CreateColorPicker({
			Name = 'Fill Color',
			Function = UpdateHighlights
		})
		
		OutlineTransparency = HighlightType:BindTransparencySliderTo('Highlight', {
			Name = 'Outline Transparency',
			Function = UpdateHighlights
		})
		
		FillTransparency = PartESP:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 0.5,
			Function = UpdateHighlights
		})
		
		PartESP:CreateTextBox({
			Name = 'Folder Path',
			PlaceholderText = 'Enter path',
			Function = function(Text, Loaded)
				if Text:match('%w+') then
					local Function = loadstring(`return {Text}`)
					if typeof(Function) == 'function' then
						local Success, Result = pcall(Function)
						if Success and typeof(Result) == 'Instance' then
							Path = Result
							if Loaded then return end
		
							notify({
								Text = `Set Object to {getFullName(Path)}`,
								Duration = 5
							})
						elseif typeof(Result) == 'string' then
							Path = nil
							if Loaded then return end
		
							notify({
								Text = Result,
								Duration = 10,
								Type = 'Error'
							})
						end
					elseif typeof(Function) == 'string' then
						notify({
							Text = Function,
							Duration = 10,
							Type = 'Error'
						})
					end
				else
					Path = nil
				end
			end
		})
		
		SearchMethod = PartESP:CreateDropdown({
			Name = 'Search Method',
			List = {'Children', 'Descendants'},
			Restart = true
		})
		
		FilterType = PartESP:CreateDropdown({
			Name = 'Filter Type',
			List = {'None', 'Include', 'Exclude'},
			Restart = true
		})
		
		NameCheckMethod = FilterType:BindDropdownToAllExcept('None', {
			Name = 'Name Method',
			List = {'Exact Name', 'Contains String'},
			Restart = true
		})
		
		Names = FilterType:BindTextListToAllExcept('None', {
			Name = 'Names',
			Restart = true
		})
	end)

	run(function() -- Tracers
		local Tracers, Priority, UseTeamColor, Thickness, TracerPosition, TracerTarget, TracerOffsetX, TracerOffsetY, TracerOffsetZ
		local UsePlayers, Color, Transparency
		local UseNPCs, NPC_Color, NPC_Transparency
		local XBoxConnect, HideMainTracer
		
		local ScreenGui, PlayerHolder, NPC_Holder
		local TracerOffset = vector.zero
		local Entities = 0
		
		local Presets = {
			['Top Left'] = Path2DControlPoint.new(UDim2.fromScale(0, 0)),
			['Top'] = Path2DControlPoint.new(UDim2.fromScale(0.5, 0)),
			['Top Right'] = Path2DControlPoint.new(UDim2.fromScale(1, 0)),
			['Left'] = Path2DControlPoint.new(UDim2.fromScale(0, 0.5)),
			['Middle'] = Path2DControlPoint.new(UDim2.fromScale(0.5, 0.5)),
			['Right'] = Path2DControlPoint.new(UDim2.fromScale(1, 0.5)),
			['Bottom Left'] = Path2DControlPoint.new(UDim2.fromScale(0, 1)),
			['Bottom'] = Path2DControlPoint.new(UDim2.fromScale(0.5, 1)),
			['Bottom Right'] = Path2DControlPoint.new(UDim2.fromScale(1, 1)),
			['Mouse'] = Path2DControlPoint.new()
		}
		
		local TracerPath = {
			R15 = {
				LeftFoot = {
					{'LowerTorso'},
					{'LeftUpperLeg'},
					{'LeftLowerLeg'},
					{'LeftFoot'}
				},
				RightFoot = {
					{'LowerTorso'},
					{'RightUpperLeg'},
					{'RightLowerLeg'},
					{'RightFoot'}
				},
				LeftHand = {
					{'LowerTorso'},
					{'UpperTorso', {vector.create(0, 0.25, 0)}},
					{'LeftUpperArm'},
					{'LeftLowerArm'},
					{'LeftHand'}
				},
				RightHand = {
					{'UpperTorso', {vector.create(0, 0.25, 0)}},
					{'RightUpperArm'},
					{'RightLowerArm'},
					{'RightHand'}
				},
				Head = {
					{'UpperTorso', {vector.create(0, 0.25, 0)}},
					{'Head'}
				}
			},
			R6 = {
				LeftFoot = {
					{'Torso', vector.create(0, -0.25, 0)},
					{'Left Leg', vector.create(0, 0.25, 0)},
					{'Left Leg', vector.create(0, -0.25, 0)},
				},
				RightFoot = {
					{'Torso', vector.create(0, -0.25, 0)},
					{'Right Leg', vector.create(0, 0.25, 0)},
					{'Right Leg', vector.create(0, -0.25, 0)}
				},
				LeftHand = {
					{'Torso', vector.create(0, -0.25, 0)},
					{'Torso', vector.create(0, 0.25, 0)},
					{'Left Arm', vector.create(0, 0.25, 0)},
					{'Left Arm', vector.create(0, -0.25, 0)}
				},
				RightHand = {
					{'Torso', vector.create(0, -0.25, 0)},
					{'Torso', vector.create(0, 0.25, 0)},
					{'Right Arm', vector.create(0, 0.25, 0)},
					{'Right Arm', vector.create(0, -0.25, 0)}
				},
				Head = {
					{'Torso', vector.create(0, 0.25, 0)},
					{'Head'}
				}
			}
		}
		
		local TracerObjects = {}
		local ScreenPointCache = {}
		
		local From = Presets.Bottom
		
		local function RenderTracers()
			local CameraCFrame = camera.CFrame
			local CameraLookDirection: vector = CameraCFrame.LookVector
			local CameraPosition: vector = CameraCFrame.Position
		
			if TracerPosition.Value == 'Mouse' then
				local MouseLocation = getMouseLocation()
				From.Position = UDim2.fromOffset(MouseLocation.X, MouseLocation.Y)
			end
		
			for _, tbl in TracerObjects do
				local Tracers = tbl.Tracers
				local Entity = tbl.Entity
				local ControlPoints = tbl.ControlPoints
				
				if vector.dot(vector.normalize(Entity.Root.Position - CameraPosition), CameraLookDirection) < 0 then
					for _, v in Tracers do
						v.Visible = false
					end
		
					continue
				end
		
				if HideMainTracer.Enabled then
					Tracers.Tracer.Visible = false
				else
					local Tracer = Tracers.Tracer
					local Part = Entity[TracerTarget.Value] or Entity.Root
					local ScreenPoint, Visible = camera:WorldToViewportPoint(Part.Position + TracerOffset)
					if Visible then
						local ControlPoint = ControlPoints[Tracer]
						ControlPoint.Position = UDim2.fromOffset(ScreenPoint.X, ScreenPoint.Y)
						Tracer:SetControlPoints({
							[1] = From,
							[2] = ControlPoint
						})
		
						Tracer.Visible = true
					else
						Tracer.Visible = false
					end
				end
		
				if XBoxConnect.Enabled then
					for LimbGroup, Data in TracerPath[Entity.RigType.Name] do
						local i = 0
						local AnyCreated
						local CurrentTracer = Tracers[LimbGroup]
						local CurrentControlPoints = ControlPoints[CurrentTracer]
						local RenderedControlPoints = {}
		
						for _, LimbData in Data do
							local Limb
							local LimbName = LimbData[1]
							local Cache = Entity[LimbName]
		
							if Cache then
								Limb = Cache
							else
								Limb = Entity.Character:FindFirstChild(LimbName)
								Entity[LimbName] = Limb
							end
		
							if not Limb then break end
		
							local LimbPos, LimbVisible
		
							if LimbData[2] then
								LimbPos = Limb.CFrame:ToWorldSpace(CFrame.new(Limb.Size * LimbData[2])).Position
							else
								LimbPos = Limb.Position
							end
		
							local CachedPoint = ScreenPointCache[LimbName]
		
							if CachedPoint and CachedPoint.CFrame == camera.CFrame and CachedPoint.Position == LimbPos then
								LimbPos, LimbVisible = CachedPoint.ScreenPoint, CachedPoint.Visible
							else
								local WorldPosition = LimbPos
								LimbPos, LimbVisible = camera:WorldToViewportPoint(LimbPos)
								ScreenPointCache[LimbName] = {
									CFrame = camera.CFrame,
									Position = WorldPosition,
									ScreenPoint = LimbPos,
									Visible = LimbVisible
								}
							end
							
							if LimbVisible then
								i += 1
								CurrentControlPoints[i].Position = UDim2.fromOffset(LimbPos.X, LimbPos.Y)
								RenderedControlPoints[i] = CurrentControlPoints[i]
								AnyCreated = true
							else
								break
							end
						end
		
						if AnyCreated then
							CurrentTracer:SetControlPoints(RenderedControlPoints)
							CurrentTracer.Visible = true
						else
							CurrentTracer.Visible = false
						end
					end
				end
			end
		end
		
		local function CreateTracer(Entity, LimbName)
			local Player = Entity.Player
			local Name = Player and Player.Name or Entity.Character.Name
			local EntityColor = UseTeamColor.Enabled and EntityLib:GetEntityColor(Entity) or nil
		
			local Line = Instance.new('Path2D')
			Line.Name = `{Name}_{LimbName}_Tracer`
			Line.Color3 = EntityColor or (Player and Color.Color or NPC_Color.Color)
			Line.Thickness = Thickness.Value
			Line.Parent = Entity.Player and PlayerHolder or NPC_Holder
		
			return Line
		end
		
		local function EntityRemoved(Entity)
			local tbl = TracerObjects[Entity.Character]
			if tbl then
				Entities -= 1
				Tracers:UpdateTextGUI()
		
				for _, Tracer in tbl.Tracers do
					Tracer:Destroy()
				end
				TracerObjects[Entity.Character] = nil
			end
		end
		
		local function EntityAdded(Entity)
			if Entity.Player and not UsePlayers.Enabled then return end
			if Entity.NPC and not UseNPCs.Enabled then return end
			if not PriorityCheck(Entity, Priority.Value) then return end
			
			Entities += 1
			Tracers:UpdateTextGUI()
			local MainControlPoint = Path2DControlPoint.new()
			local MainTracer = CreateTracer(Entity, 'Main')
			MainTracer:SetControlPoints({
				[1] = From,
				[2] = MainControlPoint
			})
		
			local Tracers = {
				Tracer = MainTracer
			}
		
			local ControlPoints = {
				[MainTracer] = MainControlPoint
			}
		
			for Limb, Data in TracerPath[Entity.RigType.Name] do
				local NewTracer = CreateTracer(Entity, Limb)
		
				local NewControlPoints = {}
				for i = 1, table.len(Data) do
					NewControlPoints[i] = Path2DControlPoint.new()
				end
		
				NewTracer:SetControlPoints(NewControlPoints)
				ControlPoints[NewTracer] = NewControlPoints
		
				Tracers[Limb] = NewTracer
			end
		
			local tbl = {
				Entity = Entity,
				Tracers = Tracers,
				ControlPoints = ControlPoints
			}
			
			TracerObjects[Entity.Character] = tbl
		end
		
		local function UpdateTracers()
			if not Tracers.Enabled then return end
			PlayerHolder.GroupTransparency = Transparency.Value
			NPC_Holder.GroupTransparency = NPC_Transparency.Value
		
			for _, tbl in TracerObjects do
				local Entity = tbl.Entity
				local EntityColor = UseTeamColor.Enabled and EntityLib:GetEntityColor(Entity) or nil
				local Color = EntityColor or (tbl.Entity.Player and Color.Color or NPC_Color.Color)
				for _, Tracer in tbl.Tracers do
					Tracer.Color3 = Color
					Tracer.Thickness = Thickness.Value
				end
			end
		end
		
		Tracers = Visuals:CreateModule({
			Name = 'Tracers',
			Tooltip = 'Creates tracers',
			Function = function(Enabled)
				if Enabled then
					ScreenGui = Instance.new('ScreenGui')
					ScreenGui.Name = 'Tracers'
					ScreenGui.IgnoreGuiInset = true
					ScreenGui.DisplayOrder = -1
					ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
					ScreenGui.Parent = TidalWave.Gui
		
					PlayerHolder = Instance.new('CanvasGroup')
					PlayerHolder.Name = 'Players'
					PlayerHolder.BackgroundTransparency = 1
					PlayerHolder.Active = false
					PlayerHolder.Interactable = false
					PlayerHolder.Size = UDim2.fromScale(1, 1)
					PlayerHolder.Parent = ScreenGui
		
					NPC_Holder = Instance.fromExisting(PlayerHolder)
					NPC_Holder.Name = 'NPCs'
					NPC_Holder.Parent = ScreenGui
		
					for _, Entity in EntityLib.List do
						EntityAdded(Entity)
					end
		
					Tracers:Clean(EntityLib.Events.EntityAdded:Connect(EntityAdded))
					Tracers:Clean(EntityLib.Events.EntityRemoved:Connect(EntityRemoved))
					Tracers:Clean(RunService.PreRender:Connect(RenderTracers))
				else
					ScreenGui:Destroy()
					ScreenGui = nil
		
					Entities = 0
					table.clear(TracerObjects)
				end
			end,
			ExtraText = function()
				return tostring(Entities)
			end
		})
		
		Priority = Tracers:CreateDropdown({
			Name = 'Priority',
			List = {'All', 'Enemies', 'Teammates', 'Friends'},
			Restart = true
		})
		
		UseTeamColor = Tracers:CreateToggle({
			Name = 'Use Team Color',
			Tooltip = 'Uses team based coloring for tracers.',
			Default = true,
			Function = UpdateTracers
		})
		
		UsePlayers = Tracers:CreateToggle({
			Name = 'Players',
			Tooltip = 'Renders tracers on Players.',
			Default = true,
			Restart = true
		})
		
		Color = UsePlayers:CreateColorPicker({
			Name = 'Color',
			Function = UpdateTracers
		})
		
		Transparency = UsePlayers:CreateTransparencySlider({
			Name = 'Transparency',
			Function = UpdateTracers
		})
		
		UseNPCs = Tracers:CreateToggle({
			Name = 'NPCs',
			Tooltip = 'Renders tracers on NPCs.',
			Restart = true
		})
		
		NPC_Color = UseNPCs:CreateColorPicker({
			Name = 'NPC Color',
			Function = UpdateTracers
		})
		
		NPC_Transparency = UseNPCs:CreateTransparencySlider({
			Name = 'NPC Transparency',
			Function = UpdateTracers
		})
		
		TracerPosition = Tracers:CreateDropdown({
			Name = 'Position',
			List = {'Bottom', 'Bottom Left', 'Bottom Right', 'Top Left', 'Top', 'Top Right', 'Left', 'Middle', 'Right', 'Mouse'},
			Function = function(Val)
				From = Presets[Val]
			end
		})
		
		Thickness = Tracers:CreateSlider({
			Name = 'Thickness',
			Default = 1,
			Min = 1,
			Max = 5,
			Function = UpdateTracers
		})
		
		TracerTarget = Tracers:CreateDropdown({
			Name = 'Tracer Target',
			List = {'Root', 'Head', 'Torso'}
		})
		
		XBoxConnect = Tracers:CreateToggle({
			Name = 'XBox Connect',
			Tooltip = 'It connects the xbox.',
			Function = function(Enabled)
				if not Enabled then
					for _, v in TracerObjects do
						for i2, v2 in v.Tracers do
							if i2 ~= 'Tracer' then
								v2.Visible = false
							end
						end
					end
				end
			end
		})
		
		HideMainTracer = XBoxConnect:CreateToggle({
			Name = 'Hide Main Tracer',
			Tooltip = 'Hides the main tracer for if you want to only see xbox connect'
		})
		
		TracerOffsetX = Tracers:CreateSlider({
			Name = 'Tracer Offset X',
			Default = 0,
			Min = -3,
			Max = 3,
			Decimal = 100,
			Function = function(Val)
				TracerOffset = vector.create(Val, TracerOffsetY.Value, TracerOffsetZ.Value)
			end
		})
		
		TracerOffsetY = Tracers:CreateSlider({
			Name = 'Tracer Offset Y',
			Default = 0,
			Min = -3,
			Max = 3,
			Decimal = 100,
			Function = function(Val)
				TracerOffset = vector.create(TracerOffsetX.Value, Val, TracerOffsetZ.Value)
			end
		})
		
		TracerOffsetZ = Tracers:CreateSlider({
			Name = 'Tracer Offset Z',
			Default = 0,
			Min = -3,
			Max = 3,
			Decimal = 100,
			Function = function(Val)
				TracerOffset = vector.create(TracerOffsetX.Value, TracerOffsetY.Value, Val)
			end
		})
	end)

	run(function() -- Viewmodel
		local Viewmodel, X, Y, Z, RotationX, RotationY, RotationZ
						
		local oldTool, handle
		local visualOffset, visualRotation
		local Offset = CFrame.new(2.6, -0.5, -4)
		local Rotation = CFrame.Angles(math.rad(90), 0, 0)
		
		local function toolAdded(tool)
			local TimeOut = os.clock() + 3
			repeat
				handle = tool:FindFirstChild('Handle')
			until handle or not Viewmodel.Enabled or os.clock() >= TimeOut
		
			if not (Viewmodel.Enabled and handle) then return end
		
			oldTool = tool
		
			viewmodelTool = Instance.fromExisting(handle)
			viewmodelTool.CanCollide = false
			viewmodelTool.Massless = true
			viewmodelTool.Anchored = true
			viewmodelTool.Parent = camera
		
			if const Mesh = handle:FindFirstChildWhichIsA('DataModelMesh', true) then
				Instance.fromExisting(Mesh).Parent = viewmodelTool
			end
		
			handle.LocalTransparencyModifier = 1
		end
		
		local function localAdded()
			if const tool = EntityLib.Character:FindFirstChildWhichIsA('Tool', true) then
				toolAdded(tool)
			end
		
			Viewmodel:Clean(EntityLib.Character.DescendantAdded:Connect(function(obj)
				if obj:IsA('Tool') then
					toolAdded(obj)
				end
			end))
			
			Viewmodel:Clean(EntityLib.Character.DescendantRemoving:Connect(function(obj)
				if obj == oldTool then 
					viewmodelTool:Destroy()
					viewmodelTool = nil
					oldTool = nil
					handle = nil
				end
			end))
		end
		
		local function localRemoved()
			if viewmodelTool then
				viewmodelTool:Destroy()
				viewmodelTool = nil
			end
			oldTool = nil
			handle = nil
		end
		
		Viewmodel = Visuals:CreateModule({
			Name = 'Viewmodel',
			Tooltip = 'Creates a custom viewmodel for tools',
			Function = function(Enabled)
				if Enabled then
					viewmodelMotor = Instance.new('Motor6D')
		
					if EntityLib.Alive then
						localAdded()
					end
		
					Viewmodel:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					Viewmodel:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
					Viewmodel:Clean(RunService.PreRender:Connect(function()
						if viewmodelTool then
							viewmodelTool.CFrame = ((camera.CFrame * Offset * Rotation) * viewmodelMotor.C0) * visualOffset * visualRotation
							local ThirdPerson = IsThirdPerson()
							viewmodelTool.LocalTransparencyModifier = ThirdPerson and 1 or 0
							handle.LocalTransparencyModifier = ThirdPerson and 0 or 1
						end
					end))
				else
					if handle then
						handle.LocalTransparencyModifier = 0
						handle = nil
					end
					
					oldTool = nil
		
					if viewmodelTool then 
						viewmodelTool:Destroy()
						viewmodelTool = nil
					end
					if viewmodelMotor then
						viewmodelMotor:Destroy()
						viewmodelMotor =  nil
					end
				end
			end,
		})
		
		local function updateOffset()
			visualOffset = CFrame.new(X.Value, Y.Value, Z.Value)
		end
		
		X = Viewmodel:CreateSlider({
			Name = 'X Offset',
			Default = 0,
			Min = -5,
			Max = 5,
			Decimal = 100,
			Function = updateOffset
		})
		
		Y = Viewmodel:CreateSlider({
			Name = 'Y Offset',
			Default = 0,
			Min = -5,
			Max = 5,
			Decimal = 100,
			Function = updateOffset
		})
		
		Z = Viewmodel:CreateSlider({
			Name = 'Z Offset',
			Default = 0,
			Min = -10,
			Max = 0,
			Decimal = 100,
			Function = updateOffset
		})
		
		local function updateRotation()
			visualRotation = CFrame.Angles(math.rad(RotationX.Value), math.rad(RotationY.Value), math.rad(RotationZ.Value))
		end
		
		RotationX = Viewmodel:CreateSlider({
			Name = 'X Rotation',
			Default = 0,
			Min = -360,
			Max = 360,
			Function = updateRotation
		})
		
		RotationY = Viewmodel:CreateSlider({
			Name = 'Y Rotation',
			Default = 0,
			Min = -360,
			Max = 360,
			Function = updateRotation
		})
		
		RotationZ = Viewmodel:CreateSlider({
			Name = 'Z Rotation',
			Default = 0,
			Min = -360,
			Max = 360,
			Function = updateRotation
		})
		
		updateOffset()
		updateRotation()
	end)

	run(function() -- WaterModifier
		local WaterModifier, WaterColor, WaterTransparency, WaterReflectance, WaterWaveSize, WaterWaveSpeed
				
		local Terrain = workspace.Terrain
		local Properties, db
		local OldValues = {}
		
		WaterModifier = Visuals:CreateModule({
			Name = 'WaterModifier',
			Tooltip = 'Allows you to modify different properties of terrain water',
			Function = function(Enabled)
				if Enabled then
					OldValues = {
						WaterColor = Terrain.WaterColor,
						WaterTransparency = Terrain.WaterTransparency,
						WaterReflectance = Terrain.WaterReflectance,
						WaterWaveSize = Terrain.WaterWaveSize,
						WaterWaveSpeed = Terrain.WaterWaveSpeed
					}
		
					for Prop, Option in Properties do
						OldValues[Prop] = Terrain[Prop]
						Terrain[Prop] = Option.Value or Option.Color
					end
		
					WaterModifier:Clean(Terrain.Changed:Connect(function(Prop)
						if OldValues[Prop] and not db then
							db = true
							OldValues[Prop] = Terrain[Prop]
							Terrain[Prop] = Properties[Prop].Value
							db = false
						end
					end))
				else
					db = false
					for Prop, Value in OldValues do
						Terrain[Prop] = Value
					end
					table.clear(OldValues)
				end
			end
		})
		
		WaterColor = WaterModifier:CreateColorPicker({
			Name = 'Water Color',
			Default = Terrain.WaterColor,
			Function = function(Color)
				if WaterModifier.Enabled then
					db = true
					Terrain.WaterColor = Color
					db = false
				end
			end
		})
		
		WaterTransparency = WaterModifier:CreateSlider({
			Name = 'Water Transparency',
			Default = Terrain.WaterTransparency,
			Min = 0,
			Max = 1,
			Function = function(Val)
				db = true
				Terrain.WaterTransparency = Val
				db = false
			end
		})
		
		WaterReflectance = WaterModifier:CreateSlider({
			Name = 'Water Reflectance',
			Default = Terrain.WaterReflectance,
			Min = 0,
			Max = 1,
			Decimal = 100,
			Function = function(Val)
				if WaterModifier.Enabled then
					db = true
					Terrain.WaterReflectance = Val
					db = false
				end
			end
		})
		
		WaterWaveSize = WaterModifier:CreateSlider({
			Name = 'Water Wave Size',
			Default = Terrain.WaterWaveSize,
			Min = 0,
			Max = 1,
			Decimal = 100,
			Function = function(Val)
				if WaterModifier.Enabled then
					db = true
					Terrain.WaterWaveSize = Val
					db = false
				end
			end
		})
		
		WaterWaveSpeed = WaterModifier:CreateSlider({
			Name = 'Water Wave Speed',
			Default = Terrain.WaterWaveSpeed,
			Min = 0,
			Max = 100,
			Function = function(Val)
				if WaterModifier.Enabled then
					db = true
					Terrain.WaterWaveSpeed = Val
					db = false
				end
			end
		})
		
		Properties = {
			WaterColor = WaterColor,
			WaterTransparency = WaterTransparency,
			WaterReflectance = WaterReflectance,
			WaterWaveSize = WaterWaveSize,
			WaterWaveSpeed = WaterWaveSpeed
		}
	end)

	run(function() -- Xray
		local Xray, Transparency, FilterType, Filter, Path
				
		local Modified = {}
		
		local function DescendantAdded(Part)
			if Part:IsA('BasePart') then
				if not Part.Parent then
					local TimeOut = os.clock() + 5
					repeat
						task.wait()
					until Part.Parent or os.clock() >= TimeOut or not Xray.Enabled
		
					if not Part.Parent or not Xray.Enabled then return end
				end
		
				if Part.Parent.ClassName == 'Model' and Players:GetPlayerFromCharacter(Part.Parent) then return end
		
				if FilterType.Value == 'None' or (FilterType.Value == 'Include' and not Filter:Find(Part.Name)) or (FilterType.Value == 'Exclude' and Filter:Find(Part.Name)) then
					Modified[Part] = Part.LocalTransparencyModifier
					Part.LocalTransparencyModifier = Transparency.Value
				end
			end
		end
			
		Xray = Visuals:CreateModule({
			Name = 'Xray',
			Tooltip = 'Makes parts transparent',
			Function = function(Enabled)
				if Enabled then
					for _, Part in workspace:QueryDescendants('BasePart') do
						task.spawn(DescendantAdded, Part)
					end
					Xray:Clean(workspace.DescendantAdded:Connect(DescendantAdded))
					Xray:Clean(workspace.DescendantRemoving:Connect(function(Descendant)
						if Modified[Descendant] then
							Modified[Descendant] = nil
						end
					end))
				else
					for Part, Transparency in Modified do
						Part.LocalTransparencyModifier = Transparency
					end
					table.clear(Modified)
				end
			end,
		})
		
		Transparency = Xray:CreateSlider({
			Name = 'Transparency',
			Default = 0.5,
			Min = 0,
			Max = 1,
			Decimal = 100,
			Function = function(Val)
				for Part in Modified do
					Part.LocalTransparencyModifier = Val
				end
			end
		})
		
		Xray:CreateTextBox({
			Name = 'Path',
			Tooltip = 'The folder/model to look through',
			PlaceholderText = '[Path]',
			Function = function(Text, Loaded)
				if Text:match('%w+') then
					local Function = loadstring(`return {Text}`)
					if typeof(Function) == 'function' then
						Path = Function() or Path
						if Loaded then return end
						if typeof(Path) == 'Instance' then
							notify({
								Text = `Set Object to {getFullName(Path)}`,
							})
						else
							Path = nil
							notify({
								Text = `Expected type 'Instance' got '{typeof(Path)}'`,
								Type = 'Error'
							})
						end
					elseif typeof(Function) == 'string' and not Loaded then
						notify({Text = Function, Duration = 6, Type = 'Error'})
					end
				else
					Path = nil
				end
			end
		})
		
		FilterType = Xray:CreateDropdown({
			Name = 'Filter Type',
			List = {'None', 'Exclude', 'Include'},
			Function = function()
				if Xray.Enabled then
					Xray:Toggle(true)
					Xray:Toggle(true)
				end
			end
		})
		
		Filter = Xray:CreateTextList({
			Name = 'Filter',
			Function = function()
				for Part, Transparency in Modified do
					if (FilterType.Value == 'Include' and not Filter:Find(Part.Name)) or (FilterType.Value == 'Exclude' and Filter:Find(Part.Name)) then
						Part.LocalTransparencyModifier = Transparency
						Modified[Part] = nil
					end
				end
			end
		})
	end)
end)

run(function() -- World
	run(function() -- AntiVoid
		local AntiVoid, AlignMethod, Y_Position, Y_Offset, Color, Transparency, Material, MoveMethod, Power
		
		local Part
		local LowestY = 0
		
		local AlignMethods = {
			DestroyHeight = function()
				local Pos = EntityLib.Root.Position
				Part.Position = vector.create(Pos.X, (workspace.FallenPartsDestroyHeight + 10) + Y_Offset.Value, Pos.Z)
			end,
			Dynamic = function()
				if EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air then
					Part.Position = EntityLib.Root.Position + vector.create(0, -15, 0) + vector.create(0, Y_Offset.Value, 0)
				end
			end,
			Position = function()
				local Pos = EntityLib.Root.Position
				Part.Position = vector.create(Pos.X, Y_Position.Value, Pos.Z)
			end,
			LowestPart = function()
				local Pos = EntityLib.Root.Position
				Part.Position = vector.create(Pos.X, LowestY + Y_Offset.Value, Pos.Z)
			end
		}
		
		local Limbs = {
			['Head'] = true,
			-- R15
			['LowerTorso'] = true,
			['UpperTorso'] = true,
			['UpperRightArm'] = true,
			['LowerRightArm'] = true,
			['UpperLeftArm'] = true,
			['LowerLeftArm'] = true,
			['UpperRightLeg'] = true,
			['LowerRightLeg'] = true,
			['UpperLeftLeg'] = true,
			['LowerLeftLeg'] = true,
			['HumanoidRootPart'] = true,
			-- R6
			['Torso'] = true,
			['Right Arm'] = true,
			['Left Arm'] = true,
			['Right Leg'] = true,
			['Left Leg'] = true,
		}
		
		AntiVoid = World:CreateModule({
			Name = 'AntiVoid',
			Tooltip = 'Prevents you from falling into the void',
			Function = function(Enabled)
				if Enabled then
					for _, Part in workspace:QueryDescendants('BasePart[CanCollide = true]') do
						if Limbs[Part.Name] then continue end
		
						if Part.Position.Y < LowestY then
							LowestY = Part.Position.Y
						end
					end
		
					AntiVoid:Clean(workspace.DescendantAdded:Connect(function(Obj)
						if Obj:IsA('BasePart') and Obj.CanCollide and not Limbs[Obj.Name] and Obj.Position.Y < LowestY then
							LowestY = Obj.Position.Y
						end
					end))
		
					Part = Instance.new('Part')
					Part.Anchored = true
					Part.CanCollide = MoveMethod.Value == 'Collide'
					Part.CanQuery = false
					Part.AudioCanCollide = false
					Part.Color = Color.Color
					Part.Transparency = Transparency.Value
					Part.Size = vector.create(2048, 1, 2048)
					Part.Material = Enum.Material[Material.Value]
					if EntityLib.Alive then
						AlignMethods[AlignMethod.Value]()
					end
					Part.Parent = workspace
		
					AntiVoid:Clean(Part.Touched:Connect(function(Hit)
						if MoveMethod.Value == 'Velocity' and EntityLib.Alive and Hit.Parent == EntityLib.Character then
							local OldVel = EntityLib.Root.AssemblyLinearVelocity
							EntityLib.Root.AssemblyLinearVelocity = vector.create(OldVel.X, Power.Value, OldVel.Z)
						end
					end))
		
					AntiVoid:Clean(task.spawn(function()
						repeat
							if EntityLib.Alive then
								AlignMethods[AlignMethod.Value]()
							end
		
							task.wait(0.05)
						until not AntiVoid.Enabled
					end))
				else
					Part:Destroy()
					Part = nil
					LowestY = nil
				end
			end
		})
		
		AlignMethod = AntiVoid:CreateDropdown({
			Name = 'Align Method',
			List = {'DestroyHeight', 'Dynamic', 'Position', 'LowestPart'},
			Function = function(Val)
				Y_Offset:SetVisible(Val ~= 'Position')
			end
		})
		
		Y_Position = AlignMethod:BindSliderTo('Position', {
			Name = 'Y Position',
			Default = 0,
			Min = -100,
			Max = 100
		})
		
		Y_Offset = AntiVoid:CreateSlider({
			Name = 'Y Offset',
			Default = 0,
			Min = -100,
			Max = 100
		})
		
		MoveMethod = AntiVoid:CreateDropdown({
			Name = 'Move Method',
			List = {'Collide', 'Velocity'},
			Function = function(Val)
				if Part then
					Part.CanCollide = Val == 'Collide'
				end
			end
		})
		
		Color = MoveMethod:BindColorPickerTo('Collide', {
			Name = 'Color',
			Default = Color3.fromRGB(0, 255, 255),
			Function = function(Color)
				if Part then
					Part.Color = Color
				end
			end
		})
		
		Transparency = MoveMethod:BindTransparencySliderTo('Collide', {
			Name = 'Transparency',
			Default = 0.5,
			Function = function(Val)
				if Part then
					Part.Transparency = Val
				end
			end
		})
		
		local List = {'ForceField'}
		for _, v in Enum.Material:GetEnumItems() do
			if v.Name ~= 'ForceField' then
				table.insert(List, v.Name)
			end
		end
		
		Material = MoveMethod:BindDropdownTo('Collide', {
			Name = 'Material',
			List = List,
			Function = function(Val)
				Part.Material = Enum.Material[Val]
			end
		})
		
		Power = MoveMethod:BindSliderTo('Velocity', {
			Name = 'Power',
			Default = 30,
			Min = 0,
			Max = 100
		})
	end)

	run(function() -- FastProximityPrompts
		local FastProximityPrompts, Duration, Mode, Thread
				
		local Modified = {}
		
		FastProximityPrompts = World:CreateModule({
			Name = 'FastProximityPrompts',
			Tooltip = 'Changes how fast you interact with proximity prompts',
			Function = function(Enabled)
				if Enabled then
					if Mode.Value == 'Signal' then
						FastProximityPrompts:Clean(ProximityPromptService.PromptButtonHoldBegan:Connect(function(Prompt, Player)
							if Player == localPlayer then
								Thread = task.delay(Prompt.HoldDuration * (Duration.Value / 100), function()
									Thread = nil
									fireproximityprompt(Prompt)
								end)
							end
						end))
						FastProximityPrompts:Clean(ProximityPromptService.PromptButtonHoldEnded:Connect(function(Prompt, Player)
							if Player == localPlayer and Thread then
								task.cancel(Thread)
								Thread = nil
							end
						end))
					else
						FastProximityPrompts:Clean(ProximityPromptService.PromptShown:Connect(function(Prompt)
							if not Modified[Prompt] then
								Modified[Prompt] = Prompt.HoldDuration
							end
							Prompt.HoldDuration = Modified[Prompt] * (Duration.Value / 100)
						end))
		
						FastProximityPrompts:Clean(ProximityPromptService.PromptHidden:Connect(function(Prompt)
							if Modified[Prompt] then
								Prompt.HoldDuration = Modified[Prompt]
								Modified[Prompt] = nil
							end
						end))
					end
				else
					if Thread then
						task.cancel(Thread)
						Thread = nil
					end
		
					for Prompt, OldDuration in Modified do
						Prompt.HoldDuration = OldDuration
					end
		
					table.clear(Modified)
				end
			end,
		})
		
		Mode = FastProximityPrompts:CreateDropdown({
			Name = 'Mode',
			List = {'Signal', 'Property'},
			Restart = true
		})
		
		Duration = FastProximityPrompts:CreateSlider({
			Name = 'Duration',
			Default = 50,
			Min = 0,
			Max = 100,
			Suffix = '%',
			Function = function(Val)
				for Prompt, OldDuration in Modified do
					Prompt.HoldDuration = OldDuration * (Val / 100)
				end
			end
		})
	end)

	run(function() -- Gravity
		local Gravity, Value, Method
		local OldGravity, db
		
		local Methods = {
			Velocity = {
				Function = function(Delta)
					EntityLib.Root.AssemblyLinearVelocity += vector.create(0, Delta * (workspace.Gravity - Value.Value), 0)
				end
			},
			Gravity = {
				Init = function()
					OldGravity = workspace.Gravity
					workspace.Gravity = Value.Value
					Gravity:Clean(workspace:GetPropertyChangedSignal('Gravity'):Connect(function()
						if db then return end
						db = true
						OldGravity = workspace.Gravity
						workspace.Gravity = Value.Value
						db = false
					end))
				end
			},
		}
		
		Gravity = World:CreateModule({
			Name = 'Gravity',
			Tooltip = 'Changes the speed at which you fall',
			Function = function(Enabled)
				if Enabled then
					local CurrentMethod = Methods[Method.Value]
					if CurrentMethod.Init then
						CurrentMethod:Init()
					end
		
					local Function = CurrentMethod.Function
					if Function then
						Gravity:Clean(RunService.PreSimulation:Connect(function(Delta)
							if EntityLib.Alive and EntityLib.Humanoid.FloorMaterial == Enum.Material.Air then
								Function(Delta)
							end
						end))
					end
				else
					if OldGravity then
						workspace.Gravity = OldGravity
						OldGravity = nil
					end
		
					db = nil
				end
			end
		})
		
		Value = Gravity:CreateSlider({
			Name = 'Gravity',
			Default = 196.2,
			Min = 0,
			Max = 1000,
			Decimal = 10,
			Function = function(Val)
				if Gravity.Enabled and Method.Value == 'Gravity' then
					db = true
					workspace.Gravity = Val
					db = false
				end
			end
		})
		
		Method = Gravity:CreateDropdown({
			Name = 'Method',
			List = {'Velocity', 'Gravity'},
			Restart = true
		})
	end)

	run(function() -- Jesus
		local Jesus
						
		local Params = RaycastParams.new()
		Params.RespectCanCollide = true
		Params.FilterType = Enum.RaycastFilterType.Include
		Params.FilterDescendantsInstances = {workspace.Terrain}
		
		local Part
		
		Jesus = World:CreateModule({
			Name = 'Jesus',
			Tooltip = 'Allows you to walk on water',
			Function = function(Enabled)
				if Enabled then
					Part = Instance.new('Part')
					Part.Transparency = 1
					Part.Size = vector.create(2, 0.2, 2)
					Part.Anchored = true
					Part.CanCollide = false
					Part.CanTouch = false
					Part.CanQuery = false
					Part.AudioCanCollide = false
					Part.CastShadow = false
					Part.Parent = workspace
		
					Jesus:Clean(RunService.PostSimulation:Connect(function()
						if not EntityLib.Alive then return end
						local Raycast = workspace:Raycast(EntityLib.Root.Position, vector.create(0, -(EntityLib.HipHeight + 0.1), 0), Params)
						if Raycast and Raycast.Material == Enum.Material.Water then
							Part.Position = Raycast.Position
							Part.CanCollide = true
						else
							Part.CanCollide = false
						end
					end))
				else
					Part:Destroy()
					Part = nil
				end
			end
		})
	end)

	run(function() -- Tpua
		local Tpua, Fling, Player
		
		local Limbs = {
			['Head'] = true,
			-- R15
			['LowerTorso'] = true,
			['UpperTorso'] = true,
			['UpperRightArm'] = true,
			['LowerRightArm'] = true,
			['UpperLeftArm'] = true,
			['LowerLeftArm'] = true,
			['UpperRightLeg'] = true,
			['LowerRightLeg'] = true,
			['UpperLeftLeg'] = true,
			['LowerLeftLeg'] = true,
			['HumanoidRootPart'] = true,
			-- R6
			['Torso'] = true,
			['Right Arm'] = true,
			['Left Arm'] = true,
			['Right Leg'] = true,
			['Left Leg'] = true,
		}
		
		local Movers = {}
		
		local function CharacterCheck(Obj)
			return Limbs[Obj.Name] or (EntityLib.Alive and Obj:IsDescendantOf(EntityLib.Character))
		end
		
		local function CreateBodyPosition(Obj)
			local BodyPosition = Instance.new('BodyPosition')
			BodyPosition.D = Fling.Enabled and 1 or 1250
			BodyPosition.MaxForce = vector.huge
			BodyPosition.Parent = Obj
			Movers[Obj] = BodyPosition
		end
		
		local function DescendantAdded(Obj)
			if Obj:IsA('BasePart') and not CharacterCheck(Obj) then
				CreateBodyPosition(Obj)
			end
		end
		
		local function DescendantRemoved(Obj)
			if Movers[Obj] then
				Movers[Obj]:Destroy()
				Movers[Obj] = nil
			end
		end
		
		Tpua = World:CreateModule({
			Name = 'Tpua',
			Tooltip = 'Teleports un-anchored parts to the specified player.\nYou must have network ownership of the parts for it to work.',
			Function = function(Enabled)
				if Enabled then
					for _, Part in workspace:QueryDescendants('BasePart') do
						if CharacterCheck(Part) then continue end
						CreateBodyPosition(Part)
					end
		
					Tpua:Clean(workspace.DescendantAdded:Connect(DescendantAdded))
					Tpua:Clean(workspace.DescendantRemoving:Connect(DescendantRemoved))
					Tpua:Clean(RunService.PostSimulation:Connect(function()
						local Entity = EntityLib:FindEntity(Player)
						if Entity then
							for _, AlignPosition in Movers do
								AlignPosition.Position = Entity.Root.Position
							end
						end
					end))
				else
					for _, Mover in Movers do
						Mover:Destroy()
					end
					table.clear(Movers)
				end
			end
		})
		
		Tpua:CreatePlayerTextBox({
			Name = 'Target',
			PlaceholderText = '[Player Name]',
			Function = function(NewPlayer)
				Player = NewPlayer
			end
		})
		
		Fling = Tpua:CreateToggle({
			Name = 'Fling',
			Tooltip = 'Flings people that touch the parts',
			Function = function(Enabled)
				for _, Mover in Movers do
					Mover.D = Enabled and 1 or 1250
				end
			end
		})
	end)

	run(function() -- VehiclePhase
		local VehiclePhase
				
		local Modified = {}
		
		VehiclePhase = World:CreateModule({
			Name = 'VehiclePhase',
			Tooltip = 'Allows the vehicle you\'re currently driving to phase through walls',
			Function = function(Enabled)
				if Enabled then
					local Vehicle
		
					local function SeatChanged()
						if EntityLib.Humanoid.SeatPart then
							Vehicle = EntityLib.Humanoid.SeatPart
							while Vehicle.Parent.ClassName == 'Model' do
								Vehicle = Vehicle.Parent
							end
						else
							Vehicle = nil
						end
					end
		
					local function LocalAdded()
						VehiclePhase:Clean(EntityLib.Humanoid:GetPropertyChangedSignal('SeatPart'):Connect(SeatChanged))
						if EntityLib.Humanoid.SeatPart then
							SeatChanged()
						end
					end
		
					local function LocalRemoved()
						Vehicle = nil
						VehiclePhase:CleanUp()
						for Part in Modified do
							Part.CanCollide = true
						end
						table.clear(Modified)
					end
		
					VehiclePhase:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					VehiclePhase:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
					VehiclePhase:Clean(RunService.PreSimulation:Connect(function()
						if Vehicle then
							for _, Part in Vehicle:QueryDescendants('BasePart[CanCollide = true]') do
								Modified[Part] = true
								Part.CanCollide = false
							end
						end
					end))
		
					if EntityLib.Alive then
						LocalAdded()
					end
				else
					for Part in Modified do
						Part.CanCollide = true
					end
					table.clear(Modified)
				end
			end
		})
	end)
end)

run(function() -- Other
	run(function() -- AntiAFK
		local AntiAFK
				
		AntiAFK = Other:CreateModule({
			Name = 'AntiAFK',
			Tooltip = 'Prevents you from getting kicked for being idle',
			Enabled = function()
				if getconnections then
					local connections = getconnections(localPlayer.Idled)
					for _, connection in connections do
						connection:Disable()
					end
					
					AntiAFK:Clean(function()
						for _, connection in connections do
							connection:Enable()
						end
					end)
				else
					AntiAFK:Clean(localPlayer.Idled:Connect(function()
						VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
						VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
					end))
				end
			end
		})
	end)

	run(function() -- AntiFling
		local AntiFling
				
		local modified = {}
		
		AntiFling = Other:CreateModule({
			Name = 'AntiFling',
			Tooltip = 'Prevents you from getting flung by other players',
			Function = function(Enabled)
				if Enabled then
					AntiFling:Clean(RunService.PreSimulation:Connect(function()
						for _, entity in EntityLib.List do
							for _, part in entity.Character:QueryDescendants('BasePart[CanCollide = true]') do
								modified[part] = true
								part.CanCollide = false
							end
						end
					end))
				else
					for part in modified do
						part.CanCollide = true
					end
					table.clear(modified)
				end
			end
		})
	end)

	run(function() -- AntiKick
		local AntiKick, OldIndex, OldNamecall
				
		AntiKick = Other:CreateModule({
			Name = 'AntiKick',
			Tooltip = 'Prevents you from getting kicked by local scripts',
			Enabled = function()
				if not hookmetamethod then NotifyPoopSploit('hookmetamethod'); return end
				if not getnamecallmethod then NotifyPoopSploit('getnamecallmethod'); return end
		
				OldIndex = hookmetamethod(game, '__index', newcclosure(function(self, Key)
					if self == localPlayer and Key:match('[kK]ick') and not checkcaller() then
						return error("Expected ':' not '.' calling member function Kick", 2)
					end
		
					return OldIndex(self, Key)
				end))
		
				OldNamecall = hookmetamethod(game, '__namecall', newcclosure(function(self, ...)
					if self == localPlayer and getnamecallmethod():match('[kK]ick') and not checkcaller() then return end
					return OldNamecall(self, ...)
				end))
		
				AntiKick:Clean(function()
					hookmetamethod(game, '__index', OldIndex)
					hookmetamethod(game, '__namecall', OldNamecall)
				end)
			end,
		})
	end)

	run(function() -- AntiTeleport
		local AntiTeleport, OldIndex, OldNamecall
				
		AntiTeleport = Other:CreateModule({
			Name = 'AntiTeleport',
			Tooltip = 'Prevents you from getting teleported by local scripts',
			Enabled = function()
				if not hookmetamethod then NotifyPoopSploit('hookmetamethod'); return end
				if not getnamecallmethod then NotifyPoopSploit('getnamecallmethod'); return end
		
				OldIndex = hookmetamethod(game, '__index', newcclosure(function(self, Key)
					if self == TeleportService and not checkcaller() then
						if Key:match('[tT]elport') then
							return error("Expected ':' not '.' calling member function Teleport", 2)
						elseif Key == 'TeleportToPlaceInstance' then
							return error("Expected ':' not '.' calling member function TeleportToPlaceInstance", 2)
						end
					end
		
					return OldIndex(self, Key)
				end))
		
				OldNamecall = hookmetamethod(game, '__namecall', newcclosure(function(self, ...)
					if self == TeleportService and not checkcaller() then
						local Method = getnamecallmethod()
						if Method:match('[tT]eleport') or Method == 'TeleportToPlaceInstance' then return end
					end
		
					return OldNamecall(self, ...)
				end))
		
				AntiTeleport:Clean(function()
					hookmetamethod(game, '__index', OldIndex)
					hookmetamethod(game, '__namecall', OldNamecall)
				end)
			end,
		})
	end)

	run(function() -- CameraPhase
		local CameraPhase
		
		local notified = false
		
		local function defaultCameraPhase()
			local functions = filtergc('function', {Name = 'queryPoint'})
			for _, fn in functions do
				if debug.info(fn, 's'):find('ZoomController%.Popper') then
					for i, value in debug.getconstants(fn) do
						if value == 0.25 then
							debug.setconstant(fn, i, 0)
							CameraPhase:Clean(debug.setconstant, fn, i, 0.25)
							break
						end
					end
					break
				end
			end
		end
		
		local function getUnsupportedFunctionsString()
			return table.concat({
				not debug.setconstant and 'setconstant' or nil,
				not debug.getconstants and 'getconstants' or nil,
				not filtergc and 'filtergc' or nil,
			}, ', ')
		end
		
		local function cameraPhaseFallback()
			if not notified then
				notified = true
				notify({
					Text = `Your executor doesn't support {getUnsupportedFunctionsString()}, Using Invisicam instead.`,
					Type = 'Warning'
				})
			end
		
			local old = localPlayer.DevCameraOcclusionMode
			CameraPhase:Clean(function()
				localPlayer.DevCameraOcclusionMode = old
			end)
		
			localPlayer.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
		end
		
		CameraPhase = Other:CreateModule({
			Name = 'CameraPhase',
			Tooltip = 'Allows your camera to phase through walls',
			Enabled = function()
				if debug.setconstant and debug.getconstants and filtergc then
					defaultCameraPhase()
				else
					cameraPhaseFallback()
				end
			end
		})
	end)

	run(function() -- Freecam
		local Freecam, Speed, ShiftMultiplier, Sensitivity, CameraLimits
				
		local oldCameraType, oldMouseBehavior, oldMouseIconEnabled
		local yaw: number?
		local pitch: number?
		local actionName
		
		local keyboard = {
			W = 0,
			A = 0,
			S = 0,
			D = 0,
			E = 0,
			Q = 0,
			LeftShift = 0,
			Space = 0
		}
		
		const HALF_PI = math.pi / 2
		
		local function keyPress(_, State, Input)
			keyboard[Input.KeyCode.Name] = State == Enum.UserInputState.Begin and 1 or 0
		end
		
		local function mouseMove(_, State, Input)
			if State ~= Enum.UserInputState.Change then return end
			local Delta = Input.Delta
			local Sens = Sensitivity.Value / 240
		
			yaw -= Delta.X * Sens
			pitch -= Delta.Y * Sens
		
			if CameraLimits.Enabled then
				pitch = math.clamp(pitch, -HALF_PI, HALF_PI)
			end
		end
		
		local function stepCamera(Delta)
			if InputService.MouseBehavior == Enum.MouseBehavior.Default and not InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
				oldMouseBehavior = InputService.MouseBehavior
				InputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			end
		
			local direction = vector.create(keyboard.D - keyboard.A, 0, keyboard.S - keyboard.W)
			if direction ~= vector.zero then
				direction = vector.normalize(direction)
			end
		
			direction = vector.modY(direction, keyboard.E - keyboard.Q) * Speed.Value
			if keyboard.LeftShift == 1 then
				direction *= ShiftMultiplier.Value
			end
		
			local rotation = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
			local step = rotation:VectorToWorldSpace(direction) * 50 * Delta
		
			camera.CFrame = CFrame.new(camera.CFrame.Position + step) * rotation
		end
		
		Freecam = Other:CreateModule({
			Name = 'Freecam',
			Function = function(enabled)
				if enabled then
					yaw, pitch = 0, 0
		
					local mouseBehavior = InputService.MouseBehavior == Enum.MouseBehavior.Default and not InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) and InputService.MouseBehavior or nil
		
					oldCameraType = camera.CameraType
					oldMouseBehavior = mouseBehavior
					oldMouseIconEnabled = InputService.MouseIconEnabled
		
					camera.CameraType = Enum.CameraType.Scriptable
					if mouseBehavior then
						InputService.MouseBehavior = Enum.MouseBehavior.LockCenter
					end
					InputService.MouseIconEnabled = false
		
					local cameraTypeCooldown = false
					local mouseEnabledCooldown = false
		
					Freecam:Clean(camera:GetPropertyChangedSignal('CameraType'):Connect(function()
						if cameraTypeCooldown then return end
						cameraTypeCooldown = true
						oldCameraType = camera.CameraType
						camera.CameraType = Enum.CameraType.Scriptable
						cameraTypeCooldown = false
					end))
		
					Freecam:Clean(InputService:GetPropertyChangedSignal('MouseEnabled'):Connect(function()
						if mouseEnabledCooldown then return end
						mouseEnabledCooldown = true
						oldMouseIconEnabled = InputService.MouseIconEnabled
						InputService.MouseIconEnabled = false
						mouseEnabledCooldown = false
					end))
		
					yaw = select(2, camera.CFrame:ToOrientation())
					pitch = CameraLimits.Enabled and math.asin(math.clamp(camera.CFrame.LookVector.Y, -1, 1)) or camera.CFrame.LookVector.Y
		
					actionName = HttpService:GenerateGUID(false)
		
					RunService:BindToRenderStep(`FreecamRenderStepped_{actionName}`, 200, stepCamera)
					ContextActionService:BindActionAtPriority(`FreecamKeyboard_{actionName}`, keyPress, false, 69420,
						Enum.KeyCode.W, Enum.KeyCode.A, Enum.KeyCode.S, Enum.KeyCode.D,
						Enum.KeyCode.E, Enum.KeyCode.Q, Enum.KeyCode.LeftShift, Enum.KeyCode.Space
					)
		
					ContextActionService:BindActionAtPriority(`FreecamMouse_{actionName}`, mouseMove, false, 69420, Enum.UserInputType.MouseMovement)
		
					for key in keyboard do
						key = Enum.KeyCode[key]
						if InputService:IsKeyDown(key) then
							keyPress(nil, Enum.UserInputState.Begin, {KeyCode = key})
						end
					end
				else
					yaw, pitch = nil, nil
		
					camera.CameraType = oldCameraType
					InputService.MouseIconEnabled = oldMouseIconEnabled
		
					if oldMouseBehavior then
						InputService.MouseBehavior = oldMouseBehavior
						oldMouseBehavior = nil
					end
		
					oldCameraType, oldMouseIconEnabled = nil, nil
		
					for key in keyboard do
						keyboard[key] = 0
					end
		
					ContextActionService:UnbindAction(`FreecamKeyboard_{actionName}`)
					ContextActionService:UnbindAction(`FreecamMouse_{actionName}`)
					RunService:UnbindFromRenderStep(`FreecamRenderStepped_{actionName}`)
					actionName = nil
				end
			end
		})
		
		Speed = Freecam:CreateSlider({
			Name = 'Speed',
			Default = 1,
			Min = 0,
			Max = 10,
			Decimal = 10
		})
		
		ShiftMultiplier = Freecam:CreateSlider({
			Name = 'Shift Multiplier',
			Default = 2,
			Min = 0,
			Max = 10,
			Decimal = 10
		})
		
		Sensitivity = Freecam:CreateSlider({
			Name = 'Sensitivity',
			Default = 1,
			Min = 0.1,
			Max = 3,
			Decimal = 10
		})
		
		CameraLimits = Freecam:CreateToggle({
			Name = 'Camera Limits',
			Tooltip = 'Limits the max angle you can look up/down',
			Default = true
		})
	end)

	run(function() -- Freelook
		local Freelook, ResetCamera
		
		local ControlModule
		
		local function grabControlModule()
			if ControlModule then return end
			const playerScripts = localPlayer:FindFirstAncestorOfClass('PlayerScripts')
			const module = safeRef(playerScripts, {'PlayerModule', 'ControlModule'})
			if module then
				ControlModule = require(module)
			end
		end
		
		Freelook = Other:CreateModule({
			Name = 'Freelook',
			Tooltip = 'Allows your camera to rotate freely without effecting your move direction.',
			Function = function(Enabled)
				if Enabled then
					grabControlModule()
		
					if not ControlModule then
						notify({
							Title = 'Freelook',
							Text = 'Failed to load ControlModule.',
							Type = 'Error'
						})
						return
					end
		
					local lookCFrame = EntityLib.Alive and EntityLib.Root.CFrame or vector.zero
					local OldCFrame = camera.CFrame
		
					local oldCalculate = ControlModule.calculateRawMoveVector
					function ControlModule:calculateRawMoveVector(_, moveVector)
						if moveVector ~= vector.zero then
							return lookCFrame:VectorToWorldSpace(moveVector)
						end
		
						return vector.zero
					end
		
					Freelook:Clean(EntityLib.Events.LocalAdded:Connect(function()
						lookCFrame = EntityLib.Root.CFrame
					end))
		
					Freelook:Clean(function()
						if ResetCamera.Enabled then
							camera.CFrame = OldCFrame
						end
						ControlModule.calculateRawMoveVector = oldCalculate
					end)
				end
			end
		})
		
		ResetCamera = Freelook:CreateToggle({
			Name = 'Reset Camera',
			Tooltip = 'Resets your camera\'s orientation after disabling Freelook.',
			Default = true
		})
	end)

	run(function() -- GameplayPausedDisabler
		Other:CreateModule({
			Name = 'GameplayPausedDisabler',
			Tooltip = 'Removes the gameplay paused popup',
			Function = function(Enabled)
				GuiService:SetGameplayPausedNotificationEnabled(not Enabled)
			end
		})
	end)

	run(function() -- Panic
		Other:CreateButton({
			Name = 'Panic',
			Tooltip = 'Disables all the currently enabled modules',
			Function = function()
				for _, module in Modules do
					module:Disable(true)
				end
			end,
		})
	end)

	run(function() -- PartPath
		local PartPath
		
		PartPath = Other:CreateModule({
			Name = 'Part Path',
			Tooltip = 'Copies the path of parts you click on',
			Enabled = function()
				if not setclipboard then
					NotifyPoopSploit('setclipboard')
					PartPath:Toggle(true)
					return
				end
		
				PartPath:Clean(InputService.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 and CanClick() then
						local mouseLocation = getMouseLocation()
						local mouseRay = camera:ViewportPointToRay(mouseLocation.X, mouseLocation.Y)
						local ray = workspace:Raycast(mouseRay.Origin, mouseRay.Direction * 1000)
						if ray then
							local FullName = getFullName(ray.Instance)
							setclipboard(FullName)
		
							notify({
								Text = 'Copied path to Clipboard',
								Duration = 3
							})
						end
					end
				end))
			end
		})
	end)

	run(function() -- Rejoin
		Other:CreateButton({
			Name = 'Rejoin',
			Function = function()
				if #Players:GetPlayers() > 1 then
					TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId)
				else
					TeleportService:Teleport(game.PlaceId)
				end
			end
		})
	end)

	run(function() -- ServerHop
		local ServerHop, SortOrder
		
		ServerHop = Other:CreateButton({
			Name = 'Server Hop',
			Function = function()
				serverHop(nil, SortOrder.Value)
			end
		})
		
		SortOrder = ServerHop:CreateDropdown({
			Name = 'Sort Order',
			List = {'Descending', 'Ascending'},
			Tooltip = {
				'Descending - Prefers full servers.',
				'Ascending - Prefers empty servers.',
			},
		})
		
		ServerHop:CreateButton({
			Name = 'Rejoin Previous Server',
			Tooltip = 'Rejoins the last server you were in with TidalWave open.',
			Function = function()
				if shared.PreviousTidalWaveServer then
					TeleportService:TeleportToPlaceInstance(game.PlaceId, shared.PreviousTidalWaveServer)
				end
			end
		})
	end)

	run(function() -- ShiftLock
		local ShiftLock, Keybinds
				
		local oldEnabled
		local oldKeys
		local boundKeys
		
		local function grabBoundKeys()
			local playerScripts = localPlayer:FindFirstChildOfClass('PlayerScripts')
			boundKeys = playerScripts and safeRef(playerScripts, {'PlayerModule', 'CameraModule', 'MouseLockController', 'BoundKeys'})
		end
		
		ShiftLock = Other:CreateModule({
			Name = 'ShiftLock',
			Tooltip = 'Enables the ShiftLock option in Roblox settings, and allows for custom ShiftLock keybinds.',
			Function = function(enabled)
				if enabled then
					if boundKeys then
						oldKeys = boundKeys.Value
						boundKeys.Value = table.concat(Keybinds.Enabled, ',')
					end
					oldEnabled = localPlayer.DevEnableMouseLock
					localPlayer.DevEnableMouseLock = true
				else
					if boundKeys and oldKeys then
						boundKeys.Value = oldKeys
						oldKeys = nil
					end
					localPlayer.DevEnableMouseLock = oldEnabled
					oldEnabled = nil
				end
			end,
		})
		
		grabBoundKeys()
		
		Keybinds = ShiftLock:CreateTextList({
			Name = 'Keybinds',
			List = boundKeys and boundKeys.Value:split(',') or {'LeftShift'},
			Function = function(list)
				if ShiftLock.Enabled then
					if not boundKeys then
						grabBoundKeys()
					end
		
					if boundKeys then
						if not oldKeys then
							oldKeys = boundKeys.Value
						end
						boundKeys.Value = table.concat(list, ',')
					end
				end
			end
		})
	end)

	run(function() -- View
		local View, TextBox, Player
				
		local function PlayerAdded(NewPlayer)
			if TextBox:CheckPlayer(NewPlayer) then
				Player = NewPlayer
			end
		end
		
		local function PlayerRemoved(PlayerRemoving)
			if PlayerRemoving == Player then
				notify({
					Title = 'View',
					Text = 'View has been disabled becuase the player left',
					Type = 'Warning',
					Duration = 10
				})
		
				Player = nil
				View:Toggle(true)
			end
		end
		
		local function EntityAdded(Entity)
			if Entity.Player and Entity.Player == Player then
				camera.CameraSubject = Entity.Humanoid
			end
		end
		
		local function EntityRemoved(Entity)
			if Entity.Player and Entity.Player == Player and EntityLib.Alive then
				camera.CameraSubject = EntityLib.Humanoid
			end
		end
		
		View = Other:CreateModule({
			Name = 'View',
			Tooltip = 'Views the specified player',
			Function = function(Enabled)
				if Enabled then
					TextBox:Refresh()
					
					local Entity = Player and EntityLib:FindEntity(Player) or nil
					if Entity then
						camera.CameraSubject = Entity.Humanoid
					end
					
					View:Clean(camera:GetPropertyChangedSignal('CameraSubject'):Connect(function()
						if Entity then
							camera.CameraSubject = Entity.Humanoid
						end
					end))
					
					View:Clean(EntityLib.Events.EntityAdded:Connect(EntityAdded))
					View:Clean(EntityLib.Events.EntityRemoved:Connect(EntityRemoved))
					View:Clean(Players.PlayerAdded:Connect(PlayerAdded))
					View:Clean(Players.PlayerRemoving:Connect(PlayerRemoved))
				else
					if EntityLib.Alive then
						camera.CameraSubject = EntityLib.Humanoid
					end
				end
			end
		})
		
		TextBox = View:CreatePlayerTextBox({
			Name = 'Target',
			Placeholder = '[Player Name]',
			Function = function(NewPlayer)
				Player = NewPlayer
				if View.Enabled then
					local Entity = Player and EntityLib:FindEntity(Player) or nil
					if Entity then
						camera.CameraSubject = Entity.Humanoid
					elseif EntityLib.Alive then
						camera.CameraSubject = EntityLib.Humanoid
					end
				end
			end
		})
	end)

	run(function() -- Zoom
		local Zoom, ZoomSpeed, ZoomFactor, AllowScrolling, ScrollSpeed, SensitivityFactor, IgnoreThirdPerson, Keybind
				
		local OldFov: number, OldSensitivity: number
		local Con, ActionName, db, db2, Zoomed
		
		local function ScrollFunction(_, _, Input)
			if InputService:GetFocusedTextBox() or not AllowScrolling.Enabled then return end
			if Zoomed then
				if Con then
					Con:Disconnect()
				end
				local Start = camera.FieldOfView
				local Goal = math.min(Start - (Input.Position.Z * ScrollSpeed.Value * (Start / 12)), 120)
				local Alpha = 0
		
				db, db2 = true, true
				Modules.FovChanger:Disable()
		
				Con = RunService.PreRender:Connect(function(Delta)
					Alpha = math.min(Alpha + Delta * 2.5, 1)
					local Value = TweenService:GetValue(Alpha, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
					camera.FieldOfView = math.lerp(Start, Goal, Value)
					InputService.MouseDeltaSensitivity = math.min((camera.FieldOfView / OldFov) * SensitivityFactor.Value, OldSensitivity)
		
					if Value >= 1 then
						Con:Disconnect()
						Con = nil
						task.wait()
						db, db2 = false, false
						Modules.FovChanger:Enable()
					end
				end)
			end
		end
		
		Zoom = Other:CreateModule({
			Name = 'Zoom',
			Tooltip = 'Zooms in your camera when pressing your binded key',
			Function = function(Enabled)
				if Enabled then
					OldFov = camera.FieldOfView
					OldSensitivity = InputService.MouseDeltaSensitivity
		
					ActionName = HttpService:GenerateGUID(false)
		
					Zoom:Clean(InputService:GetPropertyChangedSignal('MouseDeltaSensitivity'):Connect(function()
						if db2 then return end
						OldSensitivity = InputService.MouseDeltaSensitivity
					end))
		
					Zoom:Clean(camera:GetPropertyChangedSignal('FieldOfView'):Connect(function()
						if db then return end
						db = true
						OldFov = camera.FieldOfView
		
						if Zoomed then
							Modules.FovChanger:Disable()
							camera.FieldOfView = OldFov * (1 / ZoomFactor.Value)
							InputService.MouseDeltaSensitivity = math.min((camera.FieldOfView / OldFov) * SensitivityFactor.Value, OldSensitivity)
							Modules.FovChanger:Enable()
						end
		
						db = false
					end))
					
					Zoom:Clean(InputService.InputBegan:Connect(function(Input)
						if InputService:GetFocusedTextBox() or (IgnoreThirdPerson.Enabled and IsThirdPerson()) then return end
						if Keybind:Check(Input) then
							if Con then
								Con:Disconnect()
							end
		
							local Alpha = 0
		
							db, db2 = true, true
							Modules.FovChanger:Disable()
		
							Con = RunService.PreRender:Connect(function(Delta)
								Alpha = math.min(Alpha + (Delta * ZoomSpeed.Value), 1)
								local Value = TweenService:GetValue(Alpha, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
								camera.FieldOfView = math.lerp(OldFov, OldFov * (1 / ZoomFactor.Value), Value)
								InputService.MouseDeltaSensitivity = math.min((camera.FieldOfView / OldFov) * SensitivityFactor.Value, OldSensitivity)
		
								if Value >= 1 then
									Con:Disconnect()
									Con = nil
									Zoomed = true
									ContextActionService:BindActionAtPriority(`ZoomScroll_{ActionName}`, ScrollFunction, false, 69420, Enum.UserInputType.MouseWheel)
									task.wait()
									db, db2 = false, false
									Modules.FovChanger:Enable()
								end
							end)
						end
					end))
		
					Zoom:Clean(InputService.InputEnded:Connect(function(Input)
						if Keybind:Check(Input) and (Con or Zoomed) then
							if Con then
								Con:Disconnect()
							end
							
							Zoomed = false
							ContextActionService:UnbindAction(`ZoomScroll_{ActionName}`)
		
							local Start = camera.FieldOfView
							local Alpha = 0
		
							db, db2 = true, true
							Modules.FovChanger:Disable()
							
							Con = RunService.PreRender:Connect(function(Delta)
								Alpha = math.min(Alpha + (Delta * ZoomSpeed.Value), 1)
								local Value = TweenService:GetValue(Alpha, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
								camera.FieldOfView = math.lerp(Start, OldFov, Value)
								InputService.MouseDeltaSensitivity = math.min((camera.FieldOfView / OldFov) * SensitivityFactor.Value, OldSensitivity)
		
								if Value >= 1 then
									db, db2 = false, false
									Modules.FovChanger:Enable()
									Con:Disconnect()
									Con = nil
								end
							end)
						end
					end))
				else
					if Con then
						Con:Disconnect()
						Con = nil
					end
					Modules.FovChanger:Disable()
					camera.FieldOfView = OldFov
					InputService.MouseDeltaSensitivity = OldSensitivity
					ContextActionService:UnbindAction(`ZoomScroll_{ActionName}`)
					Modules.FovChanger:Enable()
				end
			end
		})
		
		ZoomSpeed = Zoom:CreateSlider({
			Name = 'Zoom Speed',
			Default = 2.5,
			Min = 1,
			Max = 5,
			Decimal = 10
		})
		
		ZoomFactor = Zoom:CreateSlider({
			Name = 'Zoom Factor',
			Default = 2,
			Min = 1,
			Max = 5,
			Decimal = 10
		})
		
		AllowScrolling = Zoom:CreateToggle({
			Name = 'Allow Scrolling',
			Tooltip = 'Allows you to scroll to change the zoom factor',
			Default = true
		})
		
		ScrollSpeed = AllowScrolling:CreateSlider({
			Name = 'Scroll Speed',
			Default = 2,
			Min = 1,
			Max = 5
		})
		
		SensitivityFactor = Zoom:CreateSlider({
			Name = 'Sensitivity Factor',
			Default = 1,
			Min = 0.5,
			Max = 2,
			Decimal = 10
		})
		
		IgnoreThirdPerson = Zoom:CreateToggle({
			Name = 'Ignore Third Person',
			Default = true
		})
		
		Keybind = Zoom:CreateKeybind({
			Name = 'Zoom',
			Keybind = 'C'
		})
	end)
end)

run(function() -- Animations
	run(function() -- AnimationSpeed
		local AnimationSpeed, Speed, UseMulti, Multi
		
		local tracks = {}
		local cooldowns = {}
		
		local function calculateSpeed(track: AnimationTrack)
			return UseMulti.Enabled and (tracks[track] * Multi.Value) or Speed.Value
		end
		
		local function animationPlayed(track: AnimationTrack)
			if not tracks[track] then
				tracks[track] = track.Speed
			end
		
			local speed = calculateSpeed(track)
			track:AdjustSpeed(speed)
		end
		
		local function localRemoved()
			table.clear(tracks)
			table.clear(cooldowns)
			AnimationSpeed:CleanUp()
		end
		
		local function localAdded()
			AnimationSpeed:Clean(EntityLib.Humanoid.AnimationPlayed:Connect(animationPlayed))
			for _, track in EntityLib.Humanoid:GetPlayingAnimationTracks() do
				animationPlayed(track)
			end
		end
		
		AnimationSpeed = Animations:CreateModule({
			Name = 'AnimationSpeed',
			Tooltip = 'Sets the speed of all your currently playing animations',
			Function = function(enabled)
				if enabled then
					AnimationSpeed:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					AnimationSpeed:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
					AnimationSpeed:Clean(RunService.PreAnimation:Connect(function()
						for track in tracks do
							local speed = calculateSpeed(track)
							track:AdjustSpeed(speed)
						end
					end))
					
					if EntityLib.Alive then
						localAdded()
					end
				else
					for track, oldSpeed in tracks do
						track:AdjustSpeed(oldSpeed)
					end
					table.clear(tracks)
					table.clear(cooldowns)
				end
			end,
		})
		
		Speed = AnimationSpeed:CreateSlider({
			Name = 'Speed',
			Default = 1,
			Min = 0,
			Max = 3,
			Decimal = 10,
			Function = function()
				if AnimationSpeed.Enabled and not UseMulti.Enabled then
					for track in tracks do
						cooldowns[track] = true
						local speed = calculateSpeed(track)
						track:AdjustSpeed(speed)
						cooldowns[track] = nil
					end
				end
			end
		})
		
		UseMulti = AnimationSpeed:CreateToggle({
			Name = 'Use Multi',
			Tooltip = 'Multiplies the speed of all your animations rather than just setting it to an absolute value.',
		})
		
		Multi = UseMulti:CreateSlider({
			Name = 'Multi',
			Default = 1,
			Min = 0,
			Max = 3,
			Decimal = 10,
			Function = function()
				if AnimationSpeed.Enabled and UseMulti.Enabled then
					for track in tracks do
						cooldowns[track] = true
						local Speed = calculateSpeed(track)
						track:AdjustSpeed(Speed)
						cooldowns[track] = nil
					end
				end
			end
		})
	end)

	run(function() -- Bang
		local Bang, Target, Speed
		
		const OFFSET_CFRAME = CFrame.new(0, 0, 1.1)
		const animation = Instance.new('Animation')
		
		local track
		
		local function localAdded()
			if EntityLib.Animator then
				animation.AnimationId = EntityLib.Humanoid.RigType == Enum.HumanoidRigType.R15 and 'rbxassetid://5918726674' or 'rbxassetid://148840371'
				track = EntityLib.Animator:LoadAnimation(animation)
				track.Looped = true
				track.Priority = Enum.AnimationPriority.Action4
				track:Play(0, 1, Speed.Value * 3)
			else
				notifyAnimatorNotFound('Bang')
			end
		end
		
		local function localRemoved()
			if track then
				track:Stop()
				track:Destroy()
				track = nil
			end
		end
		
		local function updateCharacters()
			if EntityLib.Alive and Target.Entity then
				EntityLib.Root.CFrame = Target.Entity.Root.CFrame * OFFSET_CFRAME
				EntityLib.Root.AssemblyLinearVelocity = vector.zero
			end
		end
		
		Bang, Target = Animations:CreatePlayerModule({
			Name = 'Bang',
			Tooltip = 'Bangs the specified player.',
			Function = function(enabled)
				if enabled then
					Bang:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					Bang:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
					Bang:Clean(RunService.PreSimulation:Connect(updateCharacters))
					Bang:Clean(RunService.PostSimulation:Connect(updateCharacters))
		
					if EntityLib.Alive then
						localAdded()
					end
				else
					localRemoved()
				end
			end
		})
		
		Speed = Bang:CreateSlider({
			Name = 'Speed',
			Default = 1,
			Min = 0,
			Max = 3,
			Decimal = 100,
			Function = function(val)
				if track then
					track:AdjustSpeed(val * 3)
				end
			end
		})
	end)

	run(function() -- BendOver
		local BendOver, Target
		
		local Offset = CFrame.new(0.4, 0, -2.1) * CFrame.Angles(0, math.rad(14), 0)
		
		local Animation = Instance.new('Animation')
		Animation.AnimationId = 'rbxassetid://10214311282'
		
		local Track
		
		local function LocalAdded()
			if EntityLib.Animator then
				if EntityLib.RigType == Enum.HumanoidRigType.R15 then
					Track = EntityLib.Animator:LoadAnimation(Animation)
					Track.Priority = Enum.AnimationPriority.Action4
					Track:Play(0.1, 1, 1)
					Track.TimePosition = 4
					Track:AdjustSpeed(0)
				else
					notifyIncompatibleRigType('BendOver', 'R15')
			
					BendOver:Toggle(true)
				end
			else
				notifyAnimatorNotFound('BendOver')
			end
		end
		
		local function LocalRemoved()
			if Track then
				Track:Stop()
				Track:Destroy()
				Track = nil
			end
		end
		
		local function UpdateCharacter()
			if EntityLib.Alive and Target.Entity then
				EntityLib.Root.AssemblyLinearVelocity = vector.zero
				EntityLib.Root.CFrame = Target.Entity.Root.CFrame * Offset
			end
		end
		
		BendOver, Target = Animations:CreatePlayerModule({
			Name = 'BendOver',
			Tooltip = 'Makes you bend over in front of the specified player.',
			Function = function(Enabled)
				if Enabled then
					BendOver:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					BendOver:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
					BendOver:Clean(RunService.PreSimulation:Connect(UpdateCharacter))
					BendOver:Clean(RunService.PostSimulation:Connect(UpdateCharacter))
		
					if EntityLib.Alive then
						LocalAdded()
					end
				else
					LocalRemoved()
				end
			end
		})
	end)

	run(function() -- Carpet
		local Carpet, Target
		
		local animation = Instance.new('Animation')
		animation.AnimationId = 'rbxassetid://282574440'
		
		const ANGLE_OFFSET = CFrame.Angles(math.rad(-90), 0, 0)
		
		local track
		
		local function localRemoved()
			if track then
				track:Stop()
				track:Destroy()
				track = nil
			end
		end
		
		local function localAdded()
			if EntityLib.Animator then
				if EntityLib.RigType == Enum.HumanoidRigType.R6 then
					track = EntityLib.Animator:LoadAnimation(animation)
					track.Priority = Enum.AnimationPriority.Action4
					track.Looped = true
					track:Play(0, 1, 1)
				end
			else
				notifyAnimatorNotFound('Carpet')
			end
		end
		
		local function updateCharacter()
			if EntityLib.Alive and Target.Entity then
				EntityLib.Root.AssemblyLinearVelocity = vector.zero
				if EntityLib.RigType == Enum.HumanoidRigType.R15 then
					EntityLib.Root.CFrame = Target.Entity.Root.CFrame:ToWorldSpace(ANGLE_OFFSET + vector.create(0, -EntityLib.HipHeight, 0))
					EntityLib.Root.AssemblyAngularVelocity = vector.zero
				else
					EntityLib.Root.CFrame = Target.Entity.Root.CFrame
				end
			end
		end
		
		Carpet, Target = Animations:CreatePlayerModule({
			Name = 'Carpet',
			Tooltip = 'You become the specified player\'s carpet.',
			Function = function(Enabled)
				if Enabled then
					Carpet:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					Carpet:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
					Carpet:Clean(RunService.PreSimulation:Connect(updateCharacter))
					Carpet:Clean(RunService.PostSimulation:Connect(updateCharacter))
		
					if EntityLib.Alive then
						localAdded()
					end
				else
					localRemoved()
				end
			end
		})
	end)

	run(function() -- Dance
		local Dance, Track, R15Dance, R6Dance
				
		local R6Dances = {
			['Dance'] = 'rbxassetid://27789359',
			['Moonwalk'] = 'rbxassetid://30196114',
			['Dance Like There\'s no Tomorrow'] = 'rbxassetid://248263260',
			['Disco'] = 'rbxassetid://45834924',
			['Party'] = 'rbxassetid://33796059',
			['Goal'] = 'rbxassetid://28488254',
			['Flute Dance'] = 'rbxassetid://52155728'
		}
		
		local R15Dances = {
			['River Dance'] = 'rbxassetid://3333432454',
			['Keeping Time'] = 'rbxassetid://4555808220',
			['Line Dance'] = 'rbxassetid://4049037604',
			['Air Dance'] = 'rbxassetid://4555782893',
			['Break Dance'] = 'rbxassetid://10214311282',
			['Reflex'] = 'rbxassetid://10714010337',
			['Around Town'] = 'rbxassetid://10713981723',
			['Idol Face'] = 'rbxassetid://10714372526',
			['Fancy Feet'] = 'rbxassetid://10714076981',
			['Robot'] = 'rbxassetid://10714392151',
			['Still Standing'] = 'rbxassetid://11444443576'
		}
		
		local Animation = Instance.new('Animation')
		
		local function localAdded()
			if EntityLib.Animator then
				Animation.AnimationId = EntityLib.RigType == Enum.HumanoidRigType.R15 and R15Dances[R15Dance.Value] or R6Dances[R6Dance.Value]
		
				Track = EntityLib.Animator:LoadAnimation(Animation)
				Track.Priority = Enum.AnimationPriority.Action4
				Track.Looped = true
				Track:Play(0, 1, 1)
			else
				notifyAnimatorNotFound('Dance')
			end
		end
		
		local function localRemoved()
			if Track then
				Track:Stop()
				Track:Destroy()
				Track = nil
			end
		end
		
		Dance = Animations:CreateModule({
			Name = 'Dance',
			Tooltip = 'It makes you dance',
			Function = function(Enabled)
				if Enabled then
					Dance:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					Dance:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
					if EntityLib.Alive then
						localAdded()
					end
				else
					localRemoved()
				end
			end,
		})
		
		local R6List = {}
		for name in R6Dances do
			table.insert(R6List, name)
		end
		
		R6Dance = Dance:CreateDropdown({
			Name = 'R6 Dance',
			List = R6List,
			Function = function(val)
				if Dance.Enabled and EntityLib.Alive and EntityLib.Humanoid.RigType == Enum.HumanoidRigType.R6 then
					localRemoved()
					Animation.AnimationId = R6Dances[val]
					localAdded()
				end
			end
		})
		
		local R15List = {}
		for name in R15Dances do
			table.insert(R15List, name)
		end
		
		R15Dance = Dance:CreateDropdown({
			Name = 'R15 Dance',
			List = R15List,
			Function = function(val)
				if Dance.Enabled and EntityLib.Alive and EntityLib.Humanoid.RigType == Enum.HumanoidRigType.R15 then
					localRemoved()
					Animation.AnimationId = R15Dances[val]
					localAdded()
				end
			end
		})
	end)

	run(function() -- HeadSit
		local HeadSit, Target
				
		const HEAD_OFFSET = CFrame.new(0, 1.6, 0.4)
		
		local function localRemoved()
			HeadSit:CleanUp()
		end
		
		local function localAdded()
			EntityLib.Humanoid.Sit = true
			HeadSit:Clean(EntityLib.Humanoid:GetPropertyChangedSignal('Sit'):Once(function()
				HeadSit:Disable(true)
			end))
		end
		
		local function updateCharacter()
			if EntityLib.Alive and Target.Entity then
				EntityLib.Root.CFrame = Target.Entity.Root.CFrame:ToWorldSpace(HEAD_OFFSET)
				EntityLib.Root.AssemblyLinearVelocity = vector.zero
			end
		end
		
		HeadSit, Target = Animations:CreatePlayerModule({
			Name = 'HeadSit',
			Tooltip = 'Sits on the specified player\'s head.',
			Function = function(Enabled)
				if Enabled then
					HeadSit:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					HeadSit:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
					HeadSit:Clean(RunService.PreSimulation:Connect(updateCharacter))
					HeadSit:Clean(RunService.PostSimulation:Connect(updateCharacter))
		
					if EntityLib.Alive then
						localAdded()
					end
				end
			end
		})
	end)

	run(function() -- HeadThrow
		local HeadThrow, Speed
				
		local animation = Instance.new('Animation')
		animation.AnimationId = 'rbxassetid://35154961'
		
		local track
		
		local function localRemoved()
			if track then
				track:Stop()
				track:Destroy()
				track = nil
			end
		end
		
		local function localAdded()
			if EntityLib.Animator then
				if EntityLib.Humanoid.RigType == Enum.HumanoidRigType.R6 then
					track = EntityLib.Animator:LoadAnimation(animation)
					track.Priority = Enum.AnimationPriority.Action4
					track.Looped = true
					track:Play(0, 1, Speed.Value)
				else
					notifyIncompatibleRigType('HeadThrow', 'R6')
					HeadThrow:Toggle(true)
				end
			else
				notifyAnimatorNotFound('HeadThrow')
			end
		end
		
		HeadThrow = Animations:CreateModule({
			Name = 'HeadThrow',
			Function = function(enabled)
				if enabled then
					HeadThrow:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					HeadThrow:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
		
					if EntityLib.Alive then
						localAdded()
					end
				else
					localRemoved()
				end
			end,
		})
		
		Speed = HeadThrow:CreateSlider({
			Name = 'Speed',
			Default = 1,
			Min = 0,
			Max = 10,
			Function = function(val)
				if track then
					track:AdjustSpeed(val)
				end
			end
		})
	end)

	run(function() -- Jerk
		local Jerk, Speed, Track
				
		local Animation = Instance.new('Animation')
		
		local function LocalRemoved()
			if Track then
				Track:Stop()
				Track:Destroy()
				Track = nil
			end
		end
		
		local function LocalAdded()
			if EntityLib.Animator then
				Animation.AnimationId = EntityLib.RigType == Enum.HumanoidRigType.R15 and 'rbxassetid://698251653' or 'rbxassetid://72042024'
		
				Track = EntityLib.Animator:LoadAnimation(Animation)
				Track.Priority = Enum.AnimationPriority.Action4
				Track:Play(0, 1, Speed.Value * 0.7)
				Track.TimePosition = 0.6
			else
				notifyAnimatorNotFound('Jerk')
			end
		end
		
		Jerk = Animations:CreateModule({
			Name = 'Jerk',
			Tooltip = 'Makes you absolutely jork it',
			Function = function(Enabled)
				if Enabled then
					Jerk:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					Jerk:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
					Jerk:Clean(RunService.PreRender:Connect(function()
						if EntityLib.Alive and Track and Track.TimePosition >= 0.7 then
							Track.TimePosition = 0.6
						end
					end))
					
					if EntityLib.Alive then
						LocalAdded()
					end
				else
					LocalRemoved()
				end
			end,
		})
		
		Speed = Jerk:CreateSlider({
			Name = 'Speed',
			Default = 1,
			Min = 0,
			Max = 10,
			Decimal = 10,
			Function = function(Val)
				if Track then
					Track:AdjustSpeed(Val * 0.7)
				end
			end
		})
	end)

	run(function() -- Orbit
		local Orbit, Target, Speed, Distance
		
		local Rotation = 0
		
		local function UpdateRotation()
			if EntityLib.Alive and Target.Entity then
				local cf = CFrame.new(Target.Entity.Root.Position) * CFrame.Angles(0, math.rad(Rotation), 0) * CFrame.new(0, 0, Distance.Value)
				EntityLib.Root.AssemblyLinearVelocity = vector.zero
				EntityLib.Root.CFrame = cf
			end
		end
		
		local function StepRotation(Delta)
			if EntityLib.Alive and Target.Entity then
				Rotation += Speed.Value * Delta
				UpdateRotation()
			end
		end
		
		Orbit, Target = Animations:CreatePlayerModule({
			Name = 'Orbit',
			Tooltip = 'Orbits around the specified player.',
			Function = function(Enabled)
				if Enabled then
					Rotation = 0
		
					Orbit:Clean(RunService.PreSimulation:Connect(StepRotation))
					Orbit:Clean(RunService.PostSimulation:Connect(UpdateRotation))
				end
			end
		})
		
		Speed = Orbit:CreateSlider({
			Name = 'Speed',
			Default = 45,
			Min = 0,
			Max = 360,
		})
		
		Distance = Orbit:CreateSlider({
			Name = 'Distance',
			Default = 5,
			Min = 0,
			Max = 20,
			Decimal = 10
		})
	end)

	run(function() -- Spasm
		local Spasm
				
		local Animation = Instance.new('Animation')
		Animation.AnimationId = 'rbxassetid://33796059'
		
		local Track
		
		local function LocalRemoved()
			if Track then
				Track:Stop()
				Track:Destroy()
				Track = nil
			end
		end
		
		local function LocalAdded()
			if EntityLib.Animator then
				if EntityLib.RigType == Enum.HumanoidRigType.R6 then
					Track = EntityLib.Animator:LoadAnimation(Animation)
					Track.Priority = Enum.AnimationPriority.Action4
					Track.Looped = true
					Track:Play(0, 1, 100)
				else
					notifyIncompatibleRigType('Spasm', 'R6')
					Spasm:Toggle(true)
				end
			else
				notifyAnimatorNotFound('Spasm')
			end
		end
		
		Spasm = Animations:CreateModule({
			Name = 'Spasm',
			Function = function(Enabled)
				if Enabled then
					Spasm:Clean(EntityLib.Events.LocalAdded:Connect(LocalAdded))
					Spasm:Clean(EntityLib.Events.LocalRemoved:Connect(LocalRemoved))
		
					if EntityLib.Alive then
						LocalAdded()
					end
				else
					LocalRemoved()
				end
			end,
		})
	end)

	run(function() -- Stare
		local Stare, Target
		
		local function UpdateLookDirection()
			if EntityLib.Alive and Target.Entity then
				local LocalPosition = EntityLib.Root.Position
				local Position = Target.Entity.Root.Position
				local At = vector.create(Position.X, LocalPosition.Y, Position.Z)
				EntityLib.Root.CFrame = CFrame.lookAt(LocalPosition, At)
			end
		end
		
		Stare, Target = Animations:CreatePlayerModule({
			Name = 'Stare',
			Tooltip = 'Stares at the specified player.',
			Function = function(Enabled)
				if Enabled then
					Stare:Clean(RunService.PreRender:Connect(UpdateLookDirection))
				end
			end
		})
	end)
end)

run(function() -- Hud
	run(function() -- FPS
		--[[
			Grabbing an accurate count of the current framerate
			Source: https://devforum.roblox.com/t/get-client-FPS-trough-a-script/282631
		]]
		
		local FPS, UpdateInterval
		
		FPS = Hud:CreateLabel({
			Name = 'FPS',
			Text = '0 FPS',
			Enabled = function()
				local Frames = {}
				local Start = os.clock()
				local UpdateClock = Start
		
				FPS:Clean(RunService.PostSimulation:Connect(function()
					local Clock = os.clock()
					for i = #Frames, 1, -1 do
						Frames[i + 1] = Frames[i] >= Clock - 1 and Frames[i] or nil
					end
		
					Frames[1] = Clock
					if UpdateClock < Clock then
						UpdateClock = Clock + UpdateInterval.Value
						FPS.Label.Text = `{math.floor(Clock - Start >= 1 and #Frames or #Frames / (Clock - Start))} FPS`
					end
				end))
			end
		})
		
		UpdateInterval = FPS:CreateSlider({
			Name = 'Update Interval',
			Default = 0.1,
			Min = 0.05,
			Max = 1,
			Decimal = 100,
			Clamp = {0, 1}
		})
	end)

	run(function() -- Ping
		local Ping, UpdateInterval
						
		Ping = Hud:CreateLabel({
			Name = 'Ping',
			Text = '0 ms',
			Enabled = function()
				repeat
					Ping.Label.Text = `Ping: {math.floor(Stats.PerformanceStats.Ping:GetValue())}`
					task.wait(UpdateInterval.Value)
				until not Ping.Enabled
			end
		})
		
		UpdateInterval = Ping:CreateSlider({
			Name = 'Update Interval',
			Default = 0.5,
			Min = 0.25,
			Max = 1,
			Decimal = 100,
			Clamp = {0, 1}
		})
	end)

	run(function() -- SpeedMeter
		local SpeedMeter, UpdateInterval, Decimal, Mode
				
		SpeedMeter = Hud:CreateLabel({
			Name = 'SpeedMeter',
			Text = '0 sps',
			Enabled = function()
				repeat
					if EntityLib.Alive then
						if Mode.Value == 'Velocity' then
							local Magnitude = vector.magnitude(EntityLib.Root.AssemblyLinearVelocity * vector.hort)
							SpeedMeter.Label.Text = `{math.floor(Magnitude * Decimal.Value) / Decimal.Value} sps`
							task.wait(UpdateInterval.Value)
						else
							local LastPosition = EntityLib.Root.Position * vector.hort
							local Delta = task.wait(UpdateInterval.Value)
							if not EntityLib.Alive then continue end
							local CurrentPosition = EntityLib.Root.Position * vector.hort
							local Diff = (LastPosition - CurrentPosition) * (1 / Delta)
							local Magnitude = vector.magnitude(Diff)
							SpeedMeter.Label.Text = `{math.floor(Magnitude * Decimal.Value) / Decimal.Value} sps`
						end
					else
						task.wait(UpdateInterval.Value)
					end
				until not SpeedMeter.Enabled
			end
		})
		
		UpdateInterval = SpeedMeter:CreateSlider({
			Name = 'Update Interval',
			Default = 0.1,
			Min = 0.05,
			Max = 1,
			Decimal = 100,
			Clamp = {0, 1}
		})
		
		Decimal = SpeedMeter:CreateSlider({
			Name = 'Decimal',
			Default = 1,
			Min = 1,
			Max = 100,
			Clamp = {1, 100000}
		})
		
		Mode = SpeedMeter:CreateDropdown({
			Name = 'Mode',
			List = {'Magnitude', 'Velocity'},
			Tooltip = 'Magnitude - Calculates the distance you traveled\nVelocity - Shows your current velocity',
			Restart = true
		})
	end)
end)