local cloneref = cloneref or function(Obj)
	return Obj
end

local function GetService(Service)
    return cloneref(game:GetService(Service))
end

local Players: Players = GetService('Players')
local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')
local RunService: RunService = GetService('RunService')
local InputService: UserInputService = GetService('UserInputService')
local TweenService: TweenService = GetService('TweenService')

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Modules = TidalWave.Modules
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Util = Libraries.Util
local AuraAnimations = Libraries.AuraAnimations
local Color3 = Libraries.Color3
local vector = Libraries.vector

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))

local Combat = Categories.Combat
local PlayerCategory = Categories.Player
local Movement = Categories.Movement
local Visuals = Categories.Visuals
local World = Categories.World
local Other = Categories.Other

local safeRef = Util.SafeRef
local rollChance = Util.RollChance

local viewmodelTool
local viewmodelMotor

TidalWave:Clean(workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
    camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
end))

local function run(f)
    f()
end

local function notify(Properties)
    TidalWave:Notify(Properties)
end

local function notifyPoopSploit(Function)
    notify({
        Title = 'Poop Sploit',
        Text = `Your executor doesn't support '{Function}'`,
        Type = 'Error',
        Duration = 5,
    })
end

run(function() -- EntityLib
    function EntityLib:CanAttack(Entity)
        local LocalSafeZone = localPlayer:FindFirstChild('SafeZone')
        local SafeZone = Entity.Player:FindFirstChild('SafeZone')

        return Entity.Health > 0 and (SafeZone and not SafeZone.Value) and (LocalSafeZone and not LocalSafeZone.Value)
    end
end)

local hitEvent = ReplicatedStorage.Remotes.Hit

run(function() -- Combat
	run(function() -- Killaura
		local Killaura, Range, WallCheck, MaxAngle, RequireMouseDown, AttackInterval, SwingAnimation
		local BoxColor, BoxTransparency
		local ParticleTexture, ParticleColor1,  ParticleColor2, ParticleSize
		local AnimationEnabled, Animation, AnimationSpeed, UpdateRate
		local Priority, HeatSeeker, HeatSeekerSpeed, HeatSeekerRange, target
		
		local boxes = {}
		local particles = {}
		
		local oldC0, tween, closeTween, track
		local attacking = false
		
		local regularAnimation = Instance.new('Animation')
		regularAnimation.AnimationId = 'rbxassetid://14745200410'
		
		local weakest = function(a, b)
			return a.Character.Health < b.Character.Health
		end
		
		local function mouseCheck()
			if RequireMouseDown.Enabled and not InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				return false
			end
		
			return true
		end
		
		local function startAnimationLoop()
			Killaura:Clean(task.spawn(function()
				local first = true
		
				while Killaura.Enabled do
					if not oldC0 and viewmodelMotor then
						oldC0 = viewmodelMotor.C0
					end
		
					if viewmodelMotor and oldC0 then
						if attacking then
							if closeTween then
								closeTween:Cancel()
								closeTween = nil
							end
		
							for i, keyframe in AuraAnimations[Animation.Value] do
								tween = TweenService:Create(viewmodelMotor, TweenInfo.new(first and 0.1 or keyframe.Duration / AnimationSpeed.Value, Enum.EasingStyle.Linear), {C0 = oldC0 * keyframe.CFrame})
								first = nil
								tween:Play()
								tween.Completed:Wait()
								if not (attacking and viewmodelMotor) then break end
							end
						elseif tween and not attacking then
							first = true
							tween:Cancel()
							tween = nil
		
							closeTween = TweenService:Create(viewmodelMotor, TweenInfo.new(0.3 / AnimationSpeed.Value, Enum.EasingStyle.Exponential), {C0 = oldC0})
							closeTween:Play()
							closeTween.Completed:Once(function(State)
								if State == Enum.PlaybackState.Completed then
									closeTween = nil
								end
							end)
						end
					end
		
					task.wait(1 / UpdateRate.Value)
				end
			end))
		end
		
		local function localAdded()
			track = EntityLib.Animator:LoadAnimation(regularAnimation)
		end
		
		Killaura = Combat:CreateModule({
			Name = 'Killaura',
			Tooltip = 'Automatically attacks the closest player.',
			Function = function(enabled)
				if enabled then
					if HeatSeeker.Enabled then
						Killaura:Clean(RunService.PreSimulation:Connect(function(Delta)
							if EntityLib.Alive and target then
								local Direction = ((target.Root.Position + (target.Humanoid.MoveDirection * 5)) - EntityLib.Root.Position).Unit
								EntityLib.Character:TranslateBy(Direction * EntityLib.Humanoid.WalkSpeed * HeatSeekerSpeed.Value * Delta)
							end
						end))
					end
		
					if EntityLib.Alive then
						localAdded()
					end
		
					Killaura:Clean(EntityLib.Events.LocalAdded:Connect(localAdded))
					Killaura:Clean(EntityLib.Events.LocalRemoved:Connect(function()
						track = nil
					end))
		
					if AnimationEnabled.Enabled then
						startAnimationLoop()
					end
		
					while Killaura.Enabled do
						if not (EntityLib.Alive and mouseCheck()) then
							attacking = false
							target = nil
							return
						end
		
						const entity = EntityLib:GetClosestEntity({
							Range = HeatSeeker.Enabled and HeatSeekerRange.Value or Range.Value,
							WallCheck = WallCheck.Enabled,
							Players = true,
							Sort = Priority.Value == 'Weakest' and weakest or nil,
						})
		
						const maxAngle = math.rad(MaxAngle.Value)
		
						if entity then
							target = entity
		
							const localPosition = EntityLib.Root.Position
							const localDirection = EntityLib.Root.CFrame.LookVector * vector.hort
		
							if HeatSeeker.Enabled and vector.magnitude(localPosition - entity.Root.Position) > Range.Value then
								continue
							end
		
							if MaxAngle.Value < 360 then
								local direction = vector.normalize((entity.Root.Position - localPosition) * vector.hort)
								local angle = vector.angle(localDirection, direction)
								if angle > maxAngle then continue end
							end
		
							attacking = true
		
							if SwingAnimation.Enabled and track then
								track:Play()
							end
		
							hitEvent:FireServer({
								[entity.Player.Name] = {
									Victim = entity.Player,
									Vector = vector.normalize(entity.Root.Position - localPosition)
								}
							})
		
							task.wait(AttackInterval.Value)
						else
							attacking = false
							target = nil
						end
		
						boxes[1].Adornee = if attacking then entity.Root else nil
						particles[1].Position = if attacking then entity.Root.Position else vector.huge
						particles[1].Parent = if attacking then camera else nil
		
						task.wait()
					end
				else
					if track then
						track:Stop()
						track:Destroy()
						track = nil
					end
					target = nil
					attacking = false
				end
			end
		})
		
		WallCheck = Killaura:CreateToggle({
			Name = 'Wall Check',
			Tooltip = 'Ignores players behind walls.',
		})
		
		Range = Killaura:CreateSlider({
			Name = 'Range',
			Default = 7,
			Min = 1,
			Max = 7,
			Decimal = 10
		})
		
		MaxAngle = Killaura:CreateSlider({
			Name = 'Max Angle',
			Default = 360,
			Min = 0,
			Max = 360,
			Clamp = {0, 360}
		})
		
		RequireMouseDown = Killaura:CreateToggle({
			Name = 'Require Mouse Down',
		})
		
		AttackInterval = Killaura:CreateSlider({
			Name = 'Attack Interval',
			Default = 0.15,
			Min = 0,
			Max = 1,
			Decimal = 100,
			Clamp = {0, 1}
		})
		
		SwingAnimation = Killaura:CreateToggle({
			Name = 'Swing Animation',
			Tooltip = 'Plays the sword swing animation',
			Default = true
		})
		
		Priority = Killaura:CreateDropdown({
			Name = 'Priority',
			List = {'Closest', 'Weakest'},
			Tooltip = 'Closest - Targets the closest players\nWeakest - Targets players with the lowest health'
		})
		
		HeatSeeker = Killaura:CreateToggle({
			Name = 'Heat Seeker',
			Tooltip = 'Guides your character towards the current target',
			Restart = true
		})
		
		HeatSeekerSpeed = HeatSeeker:CreateSlider({
			Name = 'Heat Seeker Speed',
			Default = 1,
			Min = 0.5,
			Max = 2,
			Decimal = 100
		})
		
		HeatSeekerRange = HeatSeeker:CreateSlider({
			Name = 'Heat Seeker Range',
			Default = 7,
			Min = 1,
			Max = 14
		})
		
		local ShowTarget = Killaura:CreateToggle({
			Name = 'Show target',
			Tooltip = 'Renders boxes on targets.',
			Function = function(enabled)
				if enabled then
					local folder = Instance.new('Folder')
					folder.Name = 'KillAuraTargets'
					folder.Parent = TidalWave.Gui
					TidalWave:Clean(folder)
					
					for i = 1, 10 do
						local box = Instance.new('BoxHandleAdornment')
						box.Adornee = nil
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
			end
		})
		
		local function updateBoxes()
			for _, box in boxes do
				box.Color3 = BoxColor.Color
				box.Transparency = BoxTransparency.Value
			end
		end
		
		BoxColor = ShowTarget:CreateColorPicker({
			Name = 'Box Color',
			Color = Color3.Red,
			Function = updateBoxes,
		})
		
		BoxTransparency = ShowTarget:CreateTransparencySlider({
			Name = 'Box Transparency',
			Default = 0.5,
			Function = updateBoxes,
		})
		
		local TargetParticles = Killaura:CreateToggle({
			Name = 'Target particles',
			Function = function(enabled)
				if enabled then
					for i = 1, 10 do
						local part = Instance.new('Part')
						part.Size = vector.create(2, 4, 2)
						part.Anchored = true
						part.CanCollide = false
						part.Transparency = 1
						part.CanQuery = false
						part.Parent = Killaura.Enabled and camera or nil
		
						local Particle = Instance.new('ParticleEmitter')
						Particle.Name = 'Emitter'
						Particle.Brightness = 1.5
						Particle.Size = NumberSequence.new(ParticleSize.Value)
						Particle.Shape = Enum.ParticleEmitterShape.Sphere
						Particle.Texture = ParticleTexture.Value
						Particle.Transparency = NumberSequence.new(0)
						Particle.Lifetime = NumberRange.new(0.4)
						Particle.Speed = NumberRange.new(16)
						Particle.Rate = 128
						Particle.Drag = 16
						Particle.ShapePartial = 1
						Particle.Color = ColorSequence.new(ParticleColor1.Color, ParticleColor2.Color)
						Particle.Parent = part
		
						particles[i] = part
					end
				else
					for _, v in particles do
						v:Destroy()
					end
					table.clear(particles)
				end
			end
		})
		
		local function updateParticles()
			for _, particle in particles do
				particle.Emitter.Texture = ParticleTexture.Value
				particle.Emitter.Color = ColorSequence.new(ParticleColor1.Color, ParticleColor2.Color)
				particle.Emitter.Size = NumberSequence.new(ParticleSize.Value)
			end
		end
		
		ParticleTexture = TargetParticles:CreateAssetTextBox({
			Name = 'Texture',
			Default = 'rbxassetid://14736249347',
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
			Tooltip = 'Requires the Viewmodel Module inside Visuals category for this to work',
			Restart = true,
		})
		
		local animationList = {}
		for name in AuraAnimations do
			table.insert(animationList, name)
		end
		
		Animation = AnimationEnabled:CreateDropdown({
			Name = 'Aura Animation',
			List = animationList,
		})
		
		AnimationSpeed = AnimationEnabled:CreateSlider({
			Name = 'Animation Speed',
			Default = 1,
			Min = 0,
			Max = 2,
			Decimal = 100,
		})
		
		UpdateRate = AnimationEnabled:CreateSlider({
			Name = 'Update Rate',
			Default = 60,
			Min = 10,
			Max = 240,
		})
	end)
end)

run(function() -- Movement
	run(function() -- Velocity
		local Velocity, Horizontal, Vertical, Chance
				        
		local Connection, old
		
		local function scriptAdded()
			repeat
				Connection = getconnections(ReplicatedStorage.Remotes.ApplyImpulse.OnClientEvent)[1]
				task.wait()
			until (Connection and Connection.Function) or not Velocity.Enabled
		
			if Velocity.Enabled and Connection and Connection.Function then
				local db
		
				old = hookfunction(Connection.Function, function(vel, attacker)
					if not rollChance(Chance.Value) then
						return old(vel, attacker)
					end
		
					local humanoid = EntityLib.Humanoid
					local hort = Horizontal.Value / 100
					local vert = Vertical.Value / 100
					local oldJumpHeight = humanoid.JumpHeight
		
					humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		
					local result = old(vel * vector.hort * hort, attacker)
		
					humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		
					if humanoid.FloorMaterial ~= Enum.Material.Air and not db then
						db = true
						
						humanoid.JumpHeight = 2 * vert
						humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
						
						task.wait(0.15)
		
						db = false
						humanoid.JumpHeight = oldJumpHeight
					end
		
					return result
				end)
			end
		end
		
		Velocity = Movement:CreateModule({
			Name = 'Velocity',
			Tooltip = 'Modifies your knockback velocity.',
			Enabled = function()
				if getconnections and hookfunction then
					Velocity:Clean(localPlayer.PlayerGui.ChildAdded:Connect(function(Child)
						if Child.Name == 'MobileButtons' then
							local New
							local LocalInputHandling
							local TimeOut = os.clock() + 5
							repeat
								New = Child:FindFirstChild('New')
								LocalInputHandling = New and New:FindFirstChild('LocalInputHandling')
							until LocalInputHandling or not Velocity.Enabled or os.clock() >= TimeOut
							
							if Velocity.Enabled and LocalInputHandling then
								task.wait(0.2)
								scriptAdded()
							end
						end
					end))
					
					local LocalInputHandling = safeRef(localPlayer.PlayerGui, {'MobileButtons', 'New', 'LocalInputHandling'})
					if LocalInputHandling then
						scriptAdded()
					end
		
					Velocity:Clean(function()
						if Connection and Connection.Function then
							if restorefunction then
								restorefunction(Connection.Function)
							elseif old then
								hookfunction(Connection.Function, old)
								old = nil
							end
						end
					end)
				else
					local RealRemote = ReplicatedStorage.Remotes.ApplyImpulse
					RealRemote.Name = 'OldApplyImpulse'
		
					local FakeRemote = Instance.new('RemoteEvent')
					FakeRemote.Name = 'ApplyImpulse'
					FakeRemote.Parent = ReplicatedStorage.Remotes
		
					local db = false
					Velocity:Clean(RealRemote.OnClientEvent:Connect(function(vel, attacker)
						if db then return end
						db = true
		
						if rollChance(Chance.Value) then
							local hort = Horizontal.Value / 100
							vel = vel * vector.hort * hort
						end
		
						local multi = 35
						if localPlayer.Effects:FindFirstChild('HydraFrenzy') and localPlayer.GameStats.Kit.Value == 'Hydra' then
							multi = 50
						elseif attacker then
							if attacker.GameStats.Kit.Value == 'Scout' then
								multi = 50
							elseif attacker.GameStats.Kit.Value == 'Champion' then
								multi = 40
							end
						end
		
						local x = math.clamp(math.floor(vel.X + 0.5), -1, 1)
						local z = math.clamp(math.floor(vel.Z + 0.5), -1, 1)
		
						EntityLib.Root:ApplyImpulse(vector.create(x, 0, z) * multi * EntityLib.Root.AssemblyMass)
		
						local vert = Vertical.Value / 100
						if vert ~= 0 and EntityLib.Humanoid.FloorMaterial ~= Enum.Material.Air then
							local oldJumpHeight = EntityLib.Humanoid.JumpHeight
							EntityLib.Humanoid.JumpHeight = 2 * vert
							EntityLib.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
							
							task.wait(0.15)
							
							EntityLib.Humanoid.JumpHeight = oldJumpHeight
						end
		
						db = false
					end))
				end
			end,
		})
		
		Horizontal = Velocity:CreateSlider({
			Name = 'Horizontal',
			Default = 0,
			Min = 0,
			Max = 100,
			Suffix = '%'
		})
		
		Vertical = Velocity:CreateSlider({
			Name = 'Vertical',
			Default = 0,
			Min = 0,
			Max = 100,
			Suffix = '%'
		})
		
		Chance = Velocity:CreateSlider({
			Name = 'Chance',
			Default = 100,
			Min = 0,
			Max = 100,
			Suffix = '%'
		})
	end)
end)

run(function() -- Visuals
	run(function() -- Viewmodel
		local Viewmodel
		
		local oldTool, handle, enchantment
		
		local function childAdded(child)
			oldTool = child
			local TimeOut = os.clock() + 5
			repeat
				for _, obj in oldTool:GetChildren() do
					if obj ~= oldTool.PrimaryPart and obj.Name ~= 'Enchantment' then
						handle = obj
						break
					end
				end
				task.wait()
			until handle or not Viewmodel.Enabled or os.clock() >= TimeOut
		
			if not (Viewmodel.Enabled and handle) then return end
		
			enchantment = oldTool:FindFirstChild('Enchantment')
			if enchantment then
				enchantment.LocalTransparencyModifier = 1
			end
			
			viewmodelTool = Instance.fromExisting(handle)
			viewmodelTool.CanCollide = false
			viewmodelTool.Massless = true
			viewmodelTool.Anchored = true
			viewmodelTool.Parent = camera
			viewmodelTool.LocalTransparencyModifier = 0
			handle.LocalTransparencyModifier = 1
		end
		
		Viewmodel = Visuals:CreateModule({
			Name = 'Viewmodel',
			Tooltip = 'Replaces the default viewmodel',
			Function = function(Enabled)
				if Enabled then
					viewmodelMotor = Instance.new('Motor6D')
		
					Viewmodel:Clean(workspace.ChildAdded:Connect(function(obj)
						if obj.Name:match(`{localPlayer.Name}%u%w+%u%w+`) then
							childAdded(obj)
						end
					end))
		
					Viewmodel:Clean(workspace.ChildRemoved:Connect(function(obj)
						if obj == oldTool then
							if viewmodelTool then
								viewmodelTool:Destroy()
								viewmodelTool = nil
							end
							oldTool = nil
							handle = nil
						end
					end))
		
					for _, obj in workspace:GetChildren() do
						if obj.Name:match(`{localPlayer.Name}%u%w+%u%w+`) then
							childAdded(obj)
						end
					end
		
					Viewmodel:Clean(RunService.PreRender:Connect(function()
						if viewmodelTool then
							viewmodelTool.CFrame = (camera.CFrame * CFrame.new(2.66, -1, -4) * CFrame.Angles(math.rad(90), 0, 0)) * viewmodelMotor.C0
							local ThirdPerson = vector.magnitude(camera.CFrame.Position - camera.Focus.Position) > 0.6
							viewmodelTool.LocalTransparencyModifier = ThirdPerson and 1 or 0
							handle.LocalTransparencyModifier = ThirdPerson and 0 or 1
						end
					end))
				else
					if handle then
						handle.LocalTransparencyModifier = 0
						handle = nil
					end
					if enchantment then
						enchantment.LocalTransparencyModifier = 0
						enchantment = nil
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
	end)
end)

run(function() -- World
	run(function() -- AntiCactus
		local AntiCactus
				
		AntiCactus = World:CreateModule({
			Name = 'AntiCactus',
			Tooltip = 'Prevents cacti from damaging you',
			Function = function(Enabled)
				for _, Part in workspace.WorldInteractives:GetChildren() do
					Part.CanTouch = not Enabled
				end
			end
		})
	end)

	run(function() -- AntiFall
		local AntiFall, Method, Material, Color, Transparency
		
		local part
		
		local function updatePart()
			if part then
				part.Color = Color.Color
				part.Transparency = Transparency.Value
				part.Material = Enum.Material[Material.Value]
				part.CanCollide = Method.Value == 'Collide'
			end
		end
		
		AntiFall = World:CreateModule({
			Name = 'AntiFall',
			Tooltip = 'Prevents you from falling into the water.',
			Function = function(enabled)
				if enabled then
					part = Instance.new('Part')
					part.Size = vector.create(2048, 1, 2048)
					updatePart()
					part.Anchored = true
					part.CanQuery = false
					part.Parent = workspace
		
					local touchCooldown = os.clock()
					AntiFall:Clean(part.Touched:Connect(function(touched)
						if touched.Parent == EntityLib.Character and EntityLib.Alive and touchCooldown < os.clock() then
							touchCooldown = os.clock() + 0.1
							if Method.Value == 'Velocity' then
								EntityLib.Root.AssemblyLinearVelocity = vector.modY(EntityLib.Root.AssemblyLinearVelocity, 30)
							end
						end
					end))
		
					AntiFall:Clean(task.spawn(function()
						repeat
							if EntityLib.Alive then
								part.Position = vector.create(EntityLib.Root.Position.X, 15, 8)
							end
			
							task.wait(0.4)
						until not AntiFall.Enabled
					end))
				else
					part:Destroy()
					part = nil
				end
			end
		})
		
		Method = AntiFall:CreateDropdown({
			Name = 'Method',
			List = {'Velocity', 'Collide'},
			Tooltip = 'Velocity - Launches you upward after touching\nCollide - Allows you to walk on the part',
			updatePart,
		})
		
		local materialsList = {'ForceField'}
		for _, v in Enum.Material:GetEnumItems() do
			if v.Name ~= 'ForceField' then
				table.insert(materialsList, v.Name)
			end
		end
		
		Material = AntiFall:CreateDropdown({
			Name = 'Material',
			List = materialsList,
			Function = updatePart
		})
		
		Color = AntiFall:CreateColorPicker({
			Name = 'Color',
			Default = Color3.fromRGB(255, 255, 255),
			Function = updatePart
		})
		
		Transparency = AntiFall:CreateTransparencySlider({
			Name = 'Transparency',
			Default = 0.5,
			Function = updatePart
		})
	end)

	run(function() -- AntiLava
		local AntiLava
				
		AntiLava = World:CreateModule({
			Name = 'AntiLava',
			Tooltip = 'Prevents lava from killing you.',
			Function = function(Enabled)
				workspace.Interactives['Water4.5'].CanTouch = not Enabled
			end
		})
	end)
end)