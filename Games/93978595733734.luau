local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
	return cloneref(game:GetService(Service))
end

local Players: Players = GetService('Players')
local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')
local InputService: UserInputService = GetService('UserInputService')
local HttpService: HttpService = GetService('HttpService')
local RunService: RunService = GetService('RunService')

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Util = Libraries.Util
local Color3 = Libraries.Color3
local vector = Libraries.vector
local table = Libraries.table

local Combat = Categories.Combat
local Movement = Categories.Movement
local World = Categories.World
local Visuals = Categories.Visuals
local PlayerCategory = Categories.Player
local Other = Categories.Other
local Animations = Categories.Animations

local safeRef = Util.SafeRef
local restorefunction = Util.restorefunction
local filtergc = Util.filtergc
local run = Util.Run

local function notify(Properties)
	TidalWave:Notify(Properties)
end

TidalWave:RemoveModules({
	'Killaura', 'Reach', 'HitboxExpander', 'Viewmodel', 'SilentAim', 'Swim',
	'AutoClicker', 'TriggerBot', 'DropTools', 'VehiclePhase', 'Aimbot'
})

local vd = {}
local addCheckConditionsHook, removeCheckConditionHook
local map
local remotes = ReplicatedStorage.Remotes

do
	local modules = ReplicatedStorage.Modules
	local survivorModules = modules.Survivors
	local killerModules = modules.Killers

	local success = TidalWave:WaitForInit(function()
		map = workspace:FindFirstChild('Map')
		return map
	end)
	if not success then return end

	vd = {
		Survivor = {
			Actions = require(survivorModules.SurvivorActions),
			AnimationsController = require(survivorModules.SurvivorAnimationsController),
			Config = require(survivorModules.SurvivorConfig),
			Vault = require(survivorModules.SurvivorVault)
		},
		Killer = {
			Config = require(killerModules.KillerConfig)
		}
	}

	local checkConditionHooks = {}
	local oldCheckCondition

	local mainCheckConditionHook = function(self)
		local queuedPostFunctions = {}
		for _, tbl in checkConditionHooks do
			if tbl.Function then
				tbl.Function(self)
			end

			if tbl.PostFunction then
				table.insert(queuedPostFunctions, tbl.PostFunction)
			end
		end

		local result = oldCheckCondition(self)

		for _, fn in queuedPostFunctions do
			fn(self)
		end

		return result
	end

	local function sortHooks()
		table.sort(checkConditionHooks, function(aHook, bHook)
			return aHook.Priority < bHook.Priority
		end)
	end

	addCheckConditionsHook = function(args)
		if not oldCheckCondition then
			oldCheckCondition = vd.Survivor.AnimationsController._checkConditions
			vd.Survivor.AnimationsController._checkConditions = mainCheckConditionHook
		end

		local fn = args.Function
		local postFunction = args.PostFunction
		local priority = args.Priority or 1

		table.insert(checkConditionHooks, {
			Function = fn,
			PostFunction = postFunction,
			Priority = priority
		})

		sortHooks()
	end

	removeCheckConditionHook = function(fn)
		for i, hook in checkConditionHooks do
			if hook.Function == fn then
				table.remove(checkConditionHooks, i)
				break
			end
		end

		if #checkConditionHooks == 0 then
			vd.Survivor.AnimationsController._checkConditions = oldCheckCondition
			oldCheckCondition = nil
		else
			sortHooks()
		end
	end
end

run(function() -- Player
	run(function() -- FastVaultModifier
		local FastVaultModifier, AnyAngle, AnySpeed, AntiBlock, FinesseVault
		
		local function localAdded()
			EntityLib.Character:SetAttribute('Flowstate', true)
		
			local db = false
			FastVaultModifier:Clean(EntityLib.Character:GetAttributeChangedSignal('Flowstate'):Connect(function()
				if db then return end
				db = true
				EntityLib.Character:SetAttribute('Flowstate', true)
				db = false
			end))
		end
		
		local function checkRun(Samples, Index, WindowLookVector, AllowedSpeed, MaxDistance)
			local Distance = 0
			local ClosestSample = Samples[Index]
		
			for i = Index - 1, 1, -1 do
				local CurrentSample = Samples[i]
				local SecondSample = Samples[i + 1]
				local TimeDiff = SecondSample.t - CurrentSample.t
				local Magnitude = vector.magnitude((SecondSample.pos - CurrentSample.pos) * vector.hort)
		
				if TimeDiff <= 0 or TimeDiff > 0.15 or AllowedSpeed * TimeDiff + 0.1 < Magnitude then
					return false, 'stale', Distance
				end
		
				local IsFacingFirst = false
		
				if CurrentSample.facing then
					local LookDirection = vector.normalize(CurrentSample.facing * vector.hort)
					IsFacingFirst = vector.dot(LookDirection, WindowLookVector) + 0.0001 >= vd.Survivor.Vault.DOT
				end
		
				if IsFacingFirst then
					local LookDirection = vector.normalize(SecondSample.facing * vector.hort)
					local IsFacingSecond = vector.dot(LookDirection, WindowLookVector) + 0.0001 >= vd.Survivor.Vault.DOT
					if not IsFacingSecond then
						return false, 'facing', Distance
					end
				end
				
				local Diff = (ClosestSample.pos - CurrentSample.pos) * vector.hort
				TimeDiff = ClosestSample.t - CurrentSample.t
				local DiffMagnitude = vector.magnitude(Diff)
		
				if TimeDiff >= 0.075 or MaxDistance <= DiffMagnitude then
					if vector.magnitude(Diff) / TimeDiff < vd.Survivor.Vault.MIN_SPEED then
						return false, 'pace', Distance
					end
		
					if MaxDistance <= DiffMagnitude then
						return true, 'ready', DiffMagnitude
					end
		
					Distance = DiffMagnitude
					ClosestSample = CurrentSample
				end
			end
		
			return false, 'distance', Distance
		end
		
		FastVaultModifier = PlayerCategory:CreateModule({
			Name = 'FastVaultModifier',
			Tooltip = 'Modifies the behavior of fast vaults',
			Enabled = function()
				local oldEvaluate = vd.Survivor.Vault.evaluate
				vd.Survivor.Vault.evaluate = function(Samples, Args)
					if Args.blocked and not AntiBlock.Enabled then
						return false, 'locked'
					end
		
					if not Args.sprinting then
						return false, 'walking'
					end
		
					if not AnySpeed.Enabled then
						if Args.allowedSpeed < 15.3 then
							return false, 'slowed'
						elseif vector.magnitude(Args.intent * vector.hort) < 0.05 then
							return false, 'input'
						end
					end
		
					if AnyAngle.Enabled then
						return true, 'arrival', 0
					end
				
					local WindowLookVector = vector.normalize(Args.axis * vector.hort)
					local LocalDirection = vector.normalize(Args.facing * vector.hort)
				
					if not vector.dot(LocalDirection, WindowLookVector) + 0.0001 >= vd.Survivor.Vault.DOT then
						return false, 'facing'
					end
				
					local Len = #Samples
					if Len < 2 then
						return false, 'samples'
					end
				
					if Args.now - Samples[Len].t > 0.15 then
						return false, 'stale'
					end
				
					local SamplesClone = table.clone(Samples)
					if Args.now > SamplesClone[Len].t then
						SamplesClone[Len + 1] = {
							t = Args.now,
							pos = Args.position,
							facing = Args.facing
						}
					end
				
					local AllowedSpeed = math.max(Args.allowedSpeed, 17) * 1.75
					local REPEAT_DISTANCE = Args.repeatingWindow == true and vd.Survivor.Vault.REPEAT_DISTANCE or vd.Survivor.Vault.DISTANCE
					local Facing, Reason, Distance = checkRun(SamplesClone, #SamplesClone, WindowLookVector, AllowedSpeed, REPEAT_DISTANCE)
				
					if Facing then
						return Facing, Reason, Distance
					end
				
					if Reason ~= 'stale' then
						local HortVel = Args.velocity * vector.hort
				
						if vector.magnitude((Args.position - Args.entryPosition) * vector.hort) <= 4 and vector.magnitude(HortVel) < vd.Survivor.Vault.MIN_SPEED and Reason ~= 'facing' then
							for i = #SamplesClone - 1, 2, -1 do
								if Args.now - SamplesClone[i].t > vd.Survivor.Vault.ARRIVE_GRACE then
									break
								end
				
								Facing, _, Distance = checkRun(SamplesClone, i, WindowLookVector, AllowedSpeed, REPEAT_DISTANCE)
				
								if Facing then
									return true, 'arrival', Distance
								end
							end
						end
					end
				
					return false, Reason, Distance
				end
		
				FastVaultModifier:Clean(function()
					vd.Survivor.Vault.evaluate = oldEvaluate
					oldEvaluate = nil
				end)
		
				if FinesseVault.Enabled then
					FastVaultModifier:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
		
					if EntityLib.Alive then
						localAdded()
					end
				end
			end
		})
		
		AnyAngle = FastVaultModifier:CreateToggle({
			Name = 'Any Angle',
			Tooltip = 'Allows you to get fast vaults from any angle.',
			Default = true,
			Restart = true
		})
		
		AnySpeed = FastVaultModifier:CreateToggle({
			Name = 'Any Speed',
			Tooltip = 'Allows you to get fast vaults at any speed, even while standing still.',
			Default = true,
			Restart = true
		})
		
		AntiBlock = FastVaultModifier:CreateToggle({
			Name = 'AntiBlock',
			Tooltip = 'Prevents windows from getting blocked',
			Default = true,
			Restart = true
		})
		
		FinesseVault = FastVaultModifier:CreateToggle({
			Name = 'Finesse Vault',
			Tooltip = 'Plays a faster vault animation',
			Restart = true
		})
	end)

	run(function() -- GeneratorBreakSpeed
		local GeneratorBreakSpeed, duration
		
		GeneratorBreakSpeed = PlayerCategory:CreateModule({
			Name = 'GeneratorBreakSpeed',
			Tooltip = 'Modifies how fast you break generators.',
			Function = function(enabled)
				vd.Killer.Config.GEN_BREAK_DURATION = enabled and duration.Value or 1.9
			end
		})
		
		duration = GeneratorBreakSpeed:CreateSlider({
			Name = 'Duration',
			Default = 1.9,
			Min = 0.01,
			Max = 5,
			Decimal = 100,
			Clamp = {0.01, 10},
			Function = function(val)
				if GeneratorBreakSpeed.Enabled then
					vd.Killer.Config.GEN_BREAK_DURATION = val
				end
			end
		})
	end)

	run(function() -- KillerVaultSpeed
		local KillerVaultSpeed, duration
		
		KillerVaultSpeed = PlayerCategory:CreateModule({
			Name = 'KillerVaultSpeed',
			Tooltip = 'Modifies how fast you vault windows as killer.',
			Function = function(enabled)
				vd.Killer.Config.VAULT_DURATION = enabled and duration.Value or 1.525
			end
		})
		
		duration = KillerVaultSpeed:CreateSlider({
			Name = 'Duration',
			Default = 1.525,
			Min = 0.01,
			Max = 5,
			Decimal = 100,
			Clamp = {0.01, 10},
			Function = function(Val)
				if KillerVaultSpeed.Enabled then
					vd.Killer.Config.VAULT_DURATION = Val
				end
			end
		})
	end)

	run(function() -- PalletBreakSpeed
		local PalletBreakSpeed, duration
		
		PalletBreakSpeed = PlayerCategory:CreateModule({
			Name = 'PalletBreakSpeed',
			Tooltip = 'Modifies how fast you break pallets',
			Function = function(enabled)
				vd.Killer.Config.PALLET_BREAK_DURATION = enabled and duration.Value or 2.16
			end
		})
		
		duration = PalletBreakSpeed:CreateSlider({
			Name = 'Duration',
			Default = 2.16,
			Min = 0.01,
			Max = 5,
			Decimal = 100,
			Clamp = {0.01, 10},
			Function = function(Val)
				if PalletBreakSpeed.Enabled then
					vd.Killer.Config.PALLET_BREAK_DURATION = Val
				end
			end
		})
	end)
end)

run(function() -- Movement
	run(function() -- NoSlowdown
		local NoSlowdown, SpeedModifiers, Fall, PalletDrop, Turn
		
		local oldSpeedBoost
		local oldPalletDrop
		local slowConnection
		local serverSlowConnection
		
		local function waitForFirstConnection(signal)
			local connection = getconnections(signal)[1]
		
			if not (connection and connection.Function) then
				repeat
					task.wait()
					if not NoSlowdown.Enabled then return end
					connection = getconnections(signal)[1]
				until connection and connection.Function
			end
		
			return connection
		end
		
		local function scriptAdded(Script)
			if Script.Name == 'Animations-new' then
				slowConnection = waitForFirstConnection(remotes.Mechanics.Slow.Event)
				serverSlowConnection = waitForFirstConnection(remotes.Mechanics.Slowserver.OnClientEvent)
		
				if slowConnection and serverSlowConnection then
					slowConnection:Disable()
					serverSlowConnection:Disable()
				end
			end
		end
		
		local function localAdded()
			NoSlowdown:Clean(EntityLib.Character.ChildAdded:Connect(scriptAdded))
			if const Script = EntityLib.Character:FindFirstChild('Animations-new') then
				scriptAdded(Script)
			end
		end
		
		local conditionHook = function(self)
			self.isSlowedFromFall = false
			self.currentTurnSlowFactor = 1
		end
		
		NoSlowdown = Movement:CreateModule({
			Name = 'NoSlowdown',
			Tooltip = 'Prevents you from getting slowed down',
			Function = function(enabled)
				if enabled then
					if Fall.Enabled or Turn.Enabled then
						addCheckConditionsHook({
							Function = conditionHook,
							Priority = 1
						})
					end
		
					if PalletDrop.Enabled then
						oldPalletDrop = vd.Survivor.AnimationsController._onPalletDrop
						vd.Survivor.AnimationsController._onPalletDrop = function(self, ...)
							local old = self._setWalkSpeedInstant
							self._setWalkSpeedInstant = function() end
							local result = oldPalletDrop(self, ...)
							self._setWalkSpeedInstant = old
							return result
						end
					end
		
					if SpeedModifiers.Enabled then
						oldSpeedBoost = vd.Survivor.AnimationsController._getSpeedBoost
						vd.Survivor.AnimationsController._getSpeedBoost = function(self)
							return math.max(EntityLib.Character:GetAttribute('speedboost') or 1, 1)
						end
		
						NoSlowdown:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
		
						if EntityLib.Alive then
							localAdded()
						end
					end
				else
					removeCheckConditionHook(conditionHook)
		
					if oldSpeedBoost then
						vd.Survivor.AnimationsController._getSpeedBoost = oldSpeedBoost
						oldSpeedBoost = nil
					end
					if oldPalletDrop then
						vd.Survivor.AnimationsController._onPalletDrop = oldPalletDrop
						oldPalletDrop = nil
					end
					if slowConnection then
						slowConnection:Enable()
						slowConnection = nil
					end
					if serverSlowConnection then
						serverSlowConnection:Enable()
						serverSlowConnection = nil
					end
				end
			end
		})
		
		SpeedModifiers = NoSlowdown:CreateToggle({
			Name = 'Speed Modifiers',
			Tooltip = 'Removes speed modifiers that lower speed.',
			Default = true,
			Restart = true,
		})
		
		Fall = NoSlowdown:CreateToggle({
			Name = 'Fall',
			Tooltip = 'Removes slowdown from falling.',
			Default = true,
			Restart = true,
		})
		
		PalletDrop = NoSlowdown:CreateToggle({
			Name = 'Pallet Drop',
			Tooltip = 'Prevents your character from stopping while dropping a pallet.',
			Restart = true,
		})
		
		Turn = NoSlowdown:CreateToggle({
			Name = 'Turn',
			Tooltip = 'Removes slowdown from turning your character.',
			Restart = true,
		})
	end)

	run(function() -- NoSprintDelay
		local NoSprintDelay
				
		local oldSetWalkSpeed = false
		
		local setWalkSpeedHook = function(self, speed)
			speed = (self:_shouldHardLockSpeed() and 0) or speed
			self.targetBaseWalkSpeed = speed
			self.smoothedBaseWalkSpeed = speed
			self.humanoid.WalkSpeed = speed * self.currentTurnSlowFactor
		
			return speed
		end
		
		local conditionHook = function(self)
			if not self.isSlowedFromFall and EntityLib.Humanoid.WalkSpeed ~= 0 and EntityLib.Health > 70 and not self.isCtrlHeld and self.isShiftHeld and not self.cantupdatespeed and not EntityLib.Character:GetAttribute('Aiming') and not EntityLib.Character:GetAttribute('MovementLocked') then
				oldSetWalkSpeed = self._setWalkSpeedSmooth
				self._setWalkSpeedSmooth = setWalkSpeedHook
			end
		end
		
		local postConditionHook = function(self)
			if oldSetWalkSpeed then
				self._setWalkSpeedSmooth = oldSetWalkSpeed
			end
		end
		
		NoSprintDelay = Movement:CreateModule({
			Name = 'NoSprintDelay',
			Tooltip = 'Removes the time taken to accelerate to max speed when you begin sprinting',
			Function = function(Enabled)
				if Enabled then
					addCheckConditionsHook({
						Function = conditionHook,
						PostFunction = postConditionHook,
						Priority = 2
					})
				else
					removeCheckConditionHook(conditionHook)
				end
			end
		})
	end)
end)

run(function() -- Visuals
	run(function() -- GeneratorESP
		local GeneratorESP, OutlineColor, FillColor, OutlineTransparency, FillTransparency
		local CompletedOutlineColor, CompletedFillColor, CompletedOutlineTransparency, CompletedFillTransparency
		
		local espHolder
		local highlights = {}
		
		const FOLDER_NAMES = {
			['Generators'] = true,
			['Generator'] = true,
			['Gens'] = true
		}
		
		local function updateHighlight(highlight, generator)
			local isCompleted = generator:GetAttribute('Completed')
			Highlight.OutlineColor = isCompleted and CompletedOutlineColor.Color or OutlineColor.Color
			Highlight.FillColor = isCompleted and CompletedFillColor.Color or FillColor.Color
			Highlight.OutlineTransparency = isCompleted and CompletedOutlineTransparency.Value or OutlineTransparency.Value
			Highlight.FillTransparency = isCompleted and CompletedFillTransparency.Value or FillTransparency.Value
		end
		
		local function updateHighlights()
			for generator, highlight in highlights do
				updateHighlight(highlight, generator)
			end
		end
		
		local function espGenerator(generator)
			local highlight = Instance.new('Highlight')
			updateHighlight(highlight, generator)
			highlight.Adornee = generator
			highlight.Parent = espHolder
		
			GeneratorESP:Clean(generator:GetAttributeChangedSignal('Completed'):Connect(updateHighlights))
		
			highlights[generator] = highlight
		end
		
		local function generatorAdded(Obj)
			if Obj:IsA('Folder') and FOLDER_NAMES[Obj.Name] then
				GeneratorESP:Clean(Obj.ChildAdded:Connect(espGenerator))
		
				for _, generator in Obj:GetChildren() do
					espGenerator(generator)
				end
			end
		end
		
		local function generatorRemoved(Obj)
			if Obj:IsA('Folder') and FOLDER_NAMES[Obj.Name] then
				espHolder:ClearAllChildren()
				table.clear(highlights)
			end
		end
		
		local function getGeneratorsFolder()
			for _, name in FOLDER_NAMES do
				if const espHolder = map:FindFirstChild(name) then
					return espHolder
				end
			end
		end
		
		GeneratorESP = Visuals:CreateModule({
			Name = 'GeneratorESP',
			Tooltip = 'Renders generators through walls.',
			Function = function(enabled)
				if enabled then
					espHolder = Instance.new('Folder')
					espHolder.Name = 'Generator_ESP'
					espHolder.Parent = TidalWave.Gui
		
					GeneratorESP:Clean(map.ChildAdded:Connect(generatorAdded))
					GeneratorESP:Clean(map.ChildRemoved:Connect(generatorRemoved))
		
					if const folder = getGeneratorsFolder() then
						generatorAdded(folder)
					end
				else
					if espHolder then
						espHolder:Destroy()
						espHolder = nil
					end
					table.clear(highlights)
				end
			end
		})
		
		OutlineColor = GeneratorESP:CreateColorPicker({
			Name = 'Outline Color',
			Default = Color3.Red,
			Function = updateHighlights
		})
		
		FillColor = GeneratorESP:CreateColorPicker({
			Name = 'Fill Color',
			Default = Color3.Red,
			Function = updateHighlights
		})
		
		OutlineTransparency = GeneratorESP:CreateTransparencySlider({
			Name = 'Outline Transparency',
			Default = 0,
			Function = updateHighlights
		})
		
		FillTransparency = GeneratorESP:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 0.5,
			Function = updateHighlights
		})
		
		CompletedOutlineColor = GeneratorESP:CreateColorPicker({
			Name = 'Completed Outline Color',
			Default = Color3.Green,
			Function = updateHighlights
		})
		
		CompletedFillColor = GeneratorESP:CreateColorPicker({
			Name = 'Completed Fill Color',
			Default = Color3.Green,
			Function = updateHighlights
		})
		
		CompletedOutlineTransparency = GeneratorESP:CreateTransparencySlider({
			Name = 'Completed Outline Transparency',
			Default = 0,
			Function = updateHighlights
		})
		
		CompletedFillTransparency = GeneratorESP:CreateTransparencySlider({
			Name = 'Completed Fill Transparency',
			Default = 0.5,
			Function = updateHighlights
		})
	end)

	run(function() -- PalletESP
		local PalletESP, OutlineColor, FillColor, OutlineTransparency, FillTransparency
		
		local espHolder
		local highlights = {}
		
		local function updateHighlight(highlight)
			highlight.OutlineColor = OutlineColor.Color
			highlight.FillColor = FillColor.Color
			highlight.OutlineTransparency = OutlineTransparency.Value
			highlight.FillTransparency = FillTransparency.Value
		end
		
		local function espPallet(Pallet)
			local highlight = Instance.new('Highlight')
			updateHighlight(highlight)
			highlight.Adornee = Pallet
			highlight.Parent = espHolder
			table.insert(highlights, highlight)
		end
		
		local function updateHighlights()
			for _, highlight in highlights do
				updateHighlight(highlight)
			end
		end
		
		local function palletAdded(Obj)
			if Obj:IsA('Model') and Obj.Name == 'Palletwrong' then
				espPallet(Obj)
			end
		end
		
		local function palletRemoved(obj)
			if obj:IsA('Model') and obj.Name == 'Palletwrong' then
				for i, highlight in highlights do
					if highlight.Adornee == obj then
						highlight:Destroy()
						table.remove(highlights, i)
						break
					end
				end
			end
		end
		
		PalletESP = Visuals:CreateModule({
			Name = 'PalletESP',
			Tooltip = 'Renders pallets through walls.',
			Function = function(enabled)
				if enabled then
					espHolder = Instance.new('Folder')
					espHolder.Name = 'Pallet_ESP'
					espHolder.Parent = TidalWave.Gui
		
					PalletESP:Clean(map.DescendantAdded:Connect(palletAdded))
					PalletESP:Clean(map.DescendantRemoving:Connect(palletRemoved))
		
					for _, pallet in map:QueryDescendants('Model #Palletwrong') do
						espPallet(pallet)
					end
				else
					if espHolder then
						espHolder:Destroy()
						espHolder = nil
					end
					table.clear(highlights)
				end
			end
		})
		
		OutlineColor = PalletESP:CreateColorPicker({
			Name = 'Outline Color',
			Default = Color3.Yellow,
			Function = updateHighlights
		})
		
		FillColor = PalletESP:CreateColorPicker({
			Name = 'Fill Color',
			Default = Color3.Yellow,
			Function = updateHighlights
		})
		
		OutlineTransparency = PalletESP:CreateTransparencySlider({
			Name = 'Outline Transparency',
			Default = 0,
			Function = updateHighlights
		})
		
		FillTransparency = PalletESP:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 0.5,
			Function = updateHighlights
		})
	end)

	run(function() -- WindowESP
		local WindowESP, OutlineColor, FillColor, OutlineTransparency, FillTransparency
		
		local espHolder
		local highlights = {}
		local modified = {}
		
		local function updateHighlight(highlight)
			highlight.OutlineColor = OutlineColor.Color
			highlight.FillColor = FillColor.Color
			highlight.OutlineTransparency = OutlineTransparency.Value
			highlight.FillTransparency = FillTransparency.Value
		end
		
		local function espWindow(window)
			if const bottom = window:FindFirstChild('Bottom') then
				modified[bottom] = bottom.Transparency
				bottom.Transparency = 0
			end
		
			local highlight = Instance.new('Highlight')
			updateHighlight(highlight)
			highlight.Adornee = window
			highlight.Parent = espHolder
			table.insert(highlights, highlight)
		end
		
		local function windowAdded(obj)
			if obj:IsA('Model') and obj.Name == 'Window' then
				espWindow(obj)
			end
		end
		
		local function windowRemoved(obj)
			if obj:IsA('Model') and obj.Name == 'Window' then
				for i, highlight in highlights do
					if highlight.Adornee == obj then
						highlight:Destroy()
						table.remove(highlights, i)
						break
					end
				end
			end
		end
		
		local function updateHighlights()
			for _, highlight in highlights do
				updateHighlight(highlight)
			end
		end
		
		WindowESP = Visuals:CreateModule({
			Name = 'WindowESP',
			Tooltip = 'Renders windows through walls.',
			Function = function(enabled)
				if enabled then
					espHolder = Instance.new('Folder')
					espHolder.Name = 'Window_ESP'
					espHolder.Parent = TidalWave.Gui
		
					WindowESP:Clean(map.DescendantAdded:Connect(windowAdded))
					WindowESP:Clean(map.DescendantRemoving:Connect(windowRemoved))
					for _, window in map:QueryDescendants('Model #Window') do
						espWindow(window)
					end
				else
					if espHolder then
						espHolder:Destroy()
						espHolder = nil
					end
		
					for part, oldTransparency in modified do
						part.Transparency = oldTransparency
					end
					
					table.clear(highlights)
					table.clear(modified)
				end
			end
		})
		
		OutlineColor = WindowESP:CreateColorPicker({
			Name = 'Outline Color',
			Default = Color3.Yellow,
			Function = updateHighlights
		})
		
		FillColor = WindowESP:CreateColorPicker({
			Name = 'Fill Color',
			Default = Color3.Yellow,
			Function = updateHighlights
		})
		
		OutlineTransparency = WindowESP:CreateTransparencySlider({
			Name = 'Outline Transparency',
			Default = 0,
			Function = updateHighlights
		})
		
		FillTransparency = WindowESP:CreateTransparencySlider({
			Name = 'Fill Transparency',
			Default = 0.5,
			Function = updateHighlights
		})
	end)
end)

run(function() -- World
	run(function() -- PromptRange
		local PromptRange, range
		
		PromptRange = World:CreateModule({
			Name = 'PromptRange',
			Tooltip = 'Modifies the range you can interact with prompts at.',
			Function = function(enabled)
				vd.Survivor.Config.DETECTION_RADIUS = enabled and range.Value or 4
			end
		})
		
		range = PromptRange:CreateSlider({
			Name = 'Range',
			Default = 4,
			Min = 0,
			Max = 12,
			Function = function(val)
				if PromptRange.Enabled then
					vd.Survivor.Config.DETECTION_RADIUS = val
				end
			end
		})
	end)
end)

run(function() -- Other
	run(function() -- AutoSkillCheck
		local AutoSkillCheck
		
		local genEvent, oldGen
		local healEvent, oldHeal
		local handleGenSkillCheck, handlePlayerSkillCheck
		
		local function checkResult(tbl): boolean
			if tbl.n == 0 then
				return false
			end
			
			for i = 1, tbl.n do
				if not tbl[i] then
					return false
				end
			end
		
			return true
		end
		
		local function repeatUntilSuccess(fn: () -> (...any)): (...any)
			if not EntityLib.Alive then return end
		
			local result = table.pack(fn())
			if not checkResult(result) then
				local success
				repeat
					task.wait()
					result = table.pack(fn())
					success = checkResult(result)
				until success or not EntityLib.Alive or not AutoSkillCheck.Enabled
				if not (success and EntityLib.Alive and AutoSkillCheck.Enabled) then return end
			end
		
			return table.unpack(result, 1, result.n)
		end
		
		local function localRemoved()
			genEvent, healEvent = nil, nil
			oldGen, oldHeal = nil, nil
			handleGenSkillCheck, handlePlayerSkillCheck = nil, nil
		end
		
		local function localAdded()
			localRemoved()
			local result = repeatUntilSuccess(function()
				return EntityLib.Character:FindFirstChild('Skillcheck-gen') and EntityLib.Character:FindFirstChild('Skillcheck-player')
			end)
			if not result then return end
		
			genEvent, healEvent = repeatUntilSuccess(function()
				local getConnection = getconnections(remotes.Generator.SkillCheckEvent.OnClientEvent)[1]
				local healConnection = getconnections(remotes.Healing.SkillCheckEvent.OnClientEvent)[1]
				if getConnection and getConnection.Function and healConnection and healConnection.Function then
					return getConnection, healConnection
				end
			end)
			if not (genEvent and healEvent) then return end
		
			handleGenSkillCheck, handlePlayerSkillCheck = repeatUntilSuccess(function()
				local gen, player
				for _, fn in filtergc('function', {Name = 'handleSkillCheck'}) do
					local source = debug.info(fn, 's')
					if source:find('Skillcheck%-gen') then
						gen = fn
					elseif source:find('Skillcheck%-player') then
						player = fn
					end
				end
		
				return gen, player
			end)
			if not (handleGenSkillCheck and handlePlayerSkillCheck) then return end
		
			local Line, Goal = repeatUntilSuccess(function()
				local Gui = safeRef(localPlayer, {'PlayerGui', 'SkillCheckPromptGui', 'Check'})
				return Gui and safeRef(Gui, {'Line'}) or nil, Gui and safeRef(Gui, {'Goal'}) or nil
			end)
			
			if not (Line and Goal) then return end
			if not (genEvent and genEvent.Function and healEvent and healEvent.Function) then return end
			if isfunctionhooked(genEvent.Function) or isfunctionhooked(healEvent.Function) then
				return -- i don't even know why the function can possibly be hooked here but apparently it can
			end
		
			oldGen = hookfunction(genEvent.Function, function(...)
				oldGen(...)
		
				task.wait(0.5)
		
				local skillCheckSpeed = EntityLib.Alive and EntityLib.Character:GetAttribute('skillcheckspeed') or 1
				local timeOut = os.clock() + math.max(1.3 * skillCheckSpeed, 0.4)
		
				repeat
					task.wait()
				until Line.Rotation >= Goal.Rotation + 105 or os.clock() >= timeOut
				if os.clock() >= timeOut then return end
		
				handleGenSkillCheck('success')
			end)
		
			oldHeal = hookfunction(healEvent.Function, function(player, ...)
				oldHeal(player, ...)
		
				task.wait(0.5)
		
				local skillCheckDuration = EntityLib.Character:GetAttribute('ambitiousmedic') and player:GetAttribute('ambitiousmedic') and 1.68 or 1.2
				local timeOut = os.clock() + skillCheckDuration
				
				repeat
					task.wait()
				until Line.Rotation >= Goal.Rotation + 105 or os.clock() >= timeOut
				if os.clock() >= timeOut then return end
		
				handlePlayerSkillCheck('success')
			end)
		end
		
		AutoSkillCheck = Other:CreateModule({
			Name = 'AutoSkillCheck',
			Tooltip = 'Automatically hits skill checks for you',
			Function = function(enabled)
				if enabled then
					AutoSkillCheck:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					AutoSkillCheck:Clean(EntityLib.Events.LocalRemoved:Connect(localRemoved))
					if EntityLib.Alive then
						localAdded()
					end
				else
					restorefunction(genEvent and genEvent.Function or nil, oldGen)
					restorefunction(healEvent and healEvent.Function or nil, oldHeal)
					localRemoved()
				end
			end,
		})
	end)
end)