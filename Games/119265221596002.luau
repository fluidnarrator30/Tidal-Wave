local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
    return cloneref(game:GetService(Service))
end

local Players: Players = GetService('Players')
local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')
local RunService: RunService = GetService('RunService')
local InputService: UserInputService = GetService('UserInputService')
local TweenService: TweenService = GetService('TweenService')

local localPlayer = Players.LocalPlayer
local camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local Modules = TidalWave.Modules
local Libraries = TidalWave.Libraries
local EntityLib = Libraries.EntityLib
local Util = Libraries.Util
local AuraAnimations = Libraries.AuraAnimations
local vector = Libraries.vector
local Color3 = Libraries.Color3

local Combat = Categories.Combat
local PlayerCategory = Categories.Player
local Movement = Categories.Movement
local Visuals = Categories.Visuals
local World = Categories.World
local Other = Categories.Other

local ViewmodelTool
local ViewmodelMotor

Modules.Speed.Options.Method:SetValue('CFrame')
Modules.Spider.Options.Method:SetValue('CFrame')
Modules.LongJump.Options.Method:SetValue('CFrame')
Modules.HighJump.Options.Method:SetValue('CFrame')

local function run(f)
    f()
end

local function Notify(Properties)
    TidalWave:Notify(Properties)
end

TidalWave:Clean(workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(function()
    camera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildOfClass('Camera') or Instance.new('Camera'))
end))

run(function()
	function EntityLib:CanAttack(Entity)
		return Entity.Health > 0 and Entity.Root.Position.Y < 135
	end
	
    function EntityLib:GetEntityColor(Entity)
        return TidalWave:GetFriendColor(Entity.Player) or Color3.Red
    end
end)

TidalWave:RemoveModules({
	'Reach', 'HitboxExpander'
})

run(function() -- Combat
	run(function() -- Killaura
		local Killaura, Range, WallCheck, AngleCheck, MaxTargets, RequireMouseDown, AttackInterval, SwingAnimation
		local BoxColor, BoxTransparency, ParticleTexture, ParticleColor1,  ParticleColor2, ParticleSize, AnimationEnabled, Animation, AnimationSpeed, UpdateRate
		local Priority, HeatSeeker, HeatSeekerHort, HeatSeekerVert, HeatSeekerSpeed, HeatSeekerRange, Target
		
		local Boxes = {}
		local Particles = {}
		
		local OldC0, Tween, StopTween, Attacking, Track
		local First = true
		
		local RegularAnimation = Instance.new('Animation')
		RegularAnimation.AnimationId = 'rbxassetid://84237912099957'
		
		local weakest = function(a, b)
			return a.Entity.Health < b.Entity.Health
		end
		
		local function MouseCheck()
			if RequireMouseDown.Enabled and not InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
				return false
			end
		
			return true
		end
		
		local function EndAnimation()
			if Tween then
				First = true
				Tween:Cancel()
				Tween = nil
		
				StopTween = TweenService:Create(ViewmodelMotor, TweenInfo.new(0.3 / AnimationSpeed.Value, Enum.EasingStyle.Exponential), {C0 = OldC0})
				StopTween:Play()
				StopTween.Completed:Once(function(State)
					if State == Enum.PlaybackState.Completed then
						StopTween = nil
					end
				end)
			end
		end
		
		Killaura = Combat:CreateModule({
			Name = 'Killaura',
			Tooltip = 'Automatically attacks the closest player.',
			Function = function(Enabled)
				if Enabled then
					if HeatSeeker.Enabled then
						Killaura:Clean(RunService.PreSimulation:Connect(function(Delta)
							if EntityLib.Alive and Target then
								local LocalVel = EntityLib.Root.AssemblyLinearVelocity
								local TargetVel = Target.Root.AssemblyLinearVelocity
								local Multi = HeatSeekerSpeed.Value
		
								if HeatSeekerHort.Enabled then
									local Vel = vector.create(TargetVel.X * Multi, LocalVel.Y, TargetVel.Z * Multi)
									EntityLib.Root.AssemblyLinearVelocity = Vel
								end
								if HeatSeekerVert.Enabled then
									local Vel = vector.create(LocalVel.X, TargetVel.Y * Multi, LocalVel.Z)
									EntityLib.Root.AssemblyLinearVelocity = Vel
								end
							end
						end))
					end
		
					if EntityLib.Alive then
						Track = EntityLib.Animator:LoadAnimation(RegularAnimation)
					end
		
					Killaura:Clean(EntityLib.Events.LocalAdded:Connect(function()
						Track = EntityLib.Animator:LoadAnimation(RegularAnimation)
					end))
		
					Killaura:Clean(EntityLib.Events.LocalRemoved:Connect(function()
						Track = nil
					end))
		
					if AnimationEnabled.Enabled then
						Killaura:Clean(task.spawn(function()
							while Killaura.Enabled do
								if not OldC0 and ViewmodelMotor then
									OldC0 = ViewmodelMotor.C0
								end
		
								if ViewmodelMotor and OldC0 then
									if Attacking then
										if StopTween then
											StopTween:Cancel()
											StopTween = nil
										end
		
										for i, Keyframe in AuraAnimations[Animation.Value] do
											Tween = TweenService:Create(ViewmodelMotor, TweenInfo.new(First and 0.1 or Keyframe.Duration / AnimationSpeed.Value, Enum.EasingStyle.Linear), {C0 = OldC0 * Keyframe.CFrame})
											First = false
											Tween:Play()
											Tween.Completed:Wait()
											if not (Attacking and ViewmodelMotor) then break end
										end
									elseif Tween and not Attacking then
										EndAnimation()
									end
								end
		
								task.wait(1 / UpdateRate.Value)
							end
						end))
					end
		
					local Attack = ReplicatedStorage.Remotes.Attack
		
					while Killaura.Enabled do
						local Attacked = {}
						if EntityLib.Alive and MouseCheck() then
							local Entities = EntityLib:GetClosestEntities({
								Range = HeatSeeker.Enabled and HeatSeekerRange.Value or Range.Value,
								WallCheck = WallCheck.Enabled,
								Players = true,
								Sort = Priority.Value == 'Weakest' and weakest or nil,
								Limit = MaxTargets.Value,
							})
		
							if #Entities > 0 then
								Target = Entities[1]
		
								local LookVector = EntityLib.Root.CFrame.LookVector * vector.hort
								local MaxAngle = math.rad(AngleCheck.Value) / 2
		
								for _, Entity in Entities do
									if HeatSeeker.Enabled and vector.magnitude(EntityLib.Root.Position - Entity.Root.Position) > Range.Value then continue end
									
									if AngleCheck.Value < 360 then
										local Direction = (Entity.Root.Position - EntityLib.Root.Position)
										local Unit = vector.normalize(Direction * vector.hort)
										local Dot = vector.dot(LookVector, Unit)
										local Angle = math.acos(Dot)
										if Angle > MaxAngle then continue end
									end
		
									table.insert(Attacked, Entity)
		
									Attacking = true
		
									if SwingAnimation.Enabled and Track then
										Track:Play()
									end
		
									local cf = CFrame.lookAt(EntityLib.Root.Position, Entity.Root.Position)
									local Hitbox = Entity.Character:FindFirstChild('Hitbox')
									Attack:FireServer(vector.create(cf.LookVector.X, 0, cf.LookVector.Z), Hitbox)
								end
		
								task.wait(AttackInterval.Value * #Entities)
							else
								if Tween then
									EndAnimation()
								end
								Attacking = false
								Target = nil
							end
						end
		
						for i, Box in Boxes do
							local Entity = Attacked[i]
							Box.Adornee = Entity and Entity.Root or nil
							if Entity then
								Box.Color3 = BoxColor.Color
								Box.Transparency = BoxTransparency.Value
							end
						end
		
						for i, Particle in Particles do
							local Entity = Attacked[i]
							Particle.Position = Entity and Entity.Root.Position or vector.huge
							Particle.Parent = Entity and camera or nil
						end
		
						task.wait()
					end
				else
					if Tween then
						EndAnimation()
					end
					if Track then
						Track:Stop()
						Track:Destroy()
						Track = nil
					end
					Target = nil
					Attacking = nil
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
		
		AngleCheck = Killaura:CreateSlider({
			Name = 'Max Angle',
			Default = 360,
			Min = 1,
			Max = 360,
		})
		
		MaxTargets = Killaura:CreateSlider({
			Name = 'Max Targets',
			Default = 10,
			Min = 1,
			Max = 10
		})
		
		RequireMouseDown = Killaura:CreateToggle({
			Name = 'Require Mouse Down'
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
			Function = function()
				Killaura:Restart()
			end
		})
		
		HeatSeekerHort = HeatSeeker:CreateToggle({
			Name = 'Horizontal Movement',
			Default = true
		})
		
		HeatSeekerVert = HeatSeeker:CreateToggle({
			Name = 'Vertical Movement',
			Default = true
		})
		
		HeatSeekerSpeed = HeatSeeker:CreateSlider({
			Name = 'Heat Seeker Speed',
			Default = 1,
			Min = 0,
			Max = 1,
			Decimal = 10
		})
		
		HeatSeekerRange = HeatSeeker:CreateSlider({
			Name = 'Heat Seeker Range',
			Default = 7,
			Min = 1,
			Max = 14
		})
		
		local ShowTarget = Killaura:CreateToggle({
			Name = 'Show target',
			Function = function(Enabled)
				if Enabled then
					local KillAuraTargets = Instance.new('Folder')
					KillAuraTargets.Name = 'KillAuraTargets'
					KillAuraTargets.Parent = TidalWave.Gui
					TidalWave:Clean(KillAuraTargets)
					
					for i = 1, 10 do
						local Box = Instance.new('BoxHandleAdornment')
						Box.Adornee = nil
						Box.AlwaysOnTop = true
						Box.Size = vector.create(3, 5, 3)
						Box.CFrame = CFrame.new(0, -0.5, 0)
						Box.ZIndex = 0
						Box.Parent = KillAuraTargets
		
						Boxes[i] = Box
					end
				else
					table.clear(Boxes)
				end
			end
		})
		
		BoxColor = ShowTarget:CreateColorPicker({
			Name = 'Box Color',
			Default = Color3.Red
		})
		
		BoxTransparency = ShowTarget:CreateTransparencySlider({
			Name = 'Box Transparency',
			Default = 0.5
		})
		
		local TargetParticles = Killaura:CreateToggle({
			Name = 'Target Particles',
			Function = function(Enabled)
				if Enabled then
					for i = 1, 10 do
						local Part = Instance.new('Part')
						Part.Size = vector.create(2, 4, 2)
						Part.Anchored = true
						Part.CanCollide = false
						Part.Transparency = 1
						Part.CanQuery = false
						Part.Parent = Killaura.Enabled and camera or nil
		
						local Particle = Instance.new('ParticleEmitter')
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
						Particle.Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, ParticleColor1.Color),
							ColorSequenceKeypoint.new(1, ParticleColor2.Color)
						})
		
						Particle.Parent = Part
						Particles[i] = Part
					end
				else
					for _, v in Particles do
						v:Destroy()
					end
					table.clear(Particles)
				end
			end
		})
		
		ParticleTexture = TargetParticles:CreateAssetTextBox({
			Name = 'Texture',
			Default = 'rbxassetid://14736249347',
			Function = function(Asset)
				for _, Particle in Particles do
					Particle.ParticleEmitter.Texture = Asset
				end
			end,
		})
		
		ParticleColor1 = TargetParticles:CreateColorPicker({
			Name = 'Color Begin',
			Function = function(Color)
				for _, Particle in Particles do
					Particle.ParticleEmitter.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color),
						ColorSequenceKeypoint.new(1, ParticleColor2.Color)
					})
				end
			end,
		})
		
		ParticleColor2 = TargetParticles:CreateColorPicker({
			Name = 'Color End',
			Function = function(Color)
				for _, Particle in Particles do
					Particle.ParticleEmitter.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, ParticleColor1),
						ColorSequenceKeypoint.new(1, Color)
					})
				end
			end,
		})
		
		ParticleSize = TargetParticles:CreateSlider({
			Name = 'Size',
			Min = 0,
			Max = 1,
			Default = 0.2,
			Decimal = 100,
			Function = function(Val)
				for _, Particle in Particles do
					Particle.ParticleEmitter.Size = NumberSequence.new(Val)
				end
			end,
		})
		
		AnimationEnabled = Killaura:CreateToggle({
			Name = 'Custom Animation',
			Tooltip = 'Requires the Viewmodel Module inside Visuals category for this to work',
			Function = function()
				if not Modules.Viewmodel.Enabled then
					Modules.Viewmodel:Toggle(true)
				end
				Killaura:Restart()
			end
		})
		
		local List = {}
		
		for Name in AuraAnimations do
			table.insert(List, Name)
		end
		
		Animation = AnimationEnabled:CreateDropdown({
			Name = 'Aura Animation',
			List = List
		})
		
		AnimationSpeed = AnimationEnabled:CreateSlider({
			Name = 'Animation Speed',
			Default = 1,
			Min = 0,
			Max = 3,
			Decimal = 10
		})
		
		UpdateRate = AnimationEnabled:CreateSlider({
			Name = 'Update Rate',
			Default = 60,
			Min = 10,
			Max = 240
		})
	end)
end)

run(function() -- Movement
	run(function() -- Fly
		local Fly, HorizontalSpeed, VerticalSpeed, AlignMethod, MoveMethod, Percentage, UsePercentage, UpKeybind, DownKeybind
				
		local W, A, S, D, E, Q
		
		local function GetMoveDirection()
			if MoveMethod.Value == 'MoveDirection' then
				return EntityLib.Humanoid.MoveDirection * (UsePercentage.Enabled and (EntityLib.Humanoid.WalkSpeed * (Percentage.Value / 100)) or HorizontalSpeed.Value)
			else
				return ((camera.CFrame.LookVector * (W - S)) + (camera.CFrame.RightVector * (D - A))) * HorizontalSpeed.Value
			end
		end
		
		local function GetVerticalDirection()
			if MoveMethod.Value == 'MoveDirection' then
				return vector.create(0, (E - Q) * VerticalSpeed.Value, 0)
			else
				return (camera.CFrame.UpVector * (E - Q)) * VerticalSpeed.Value
			end
		end
		
		local function GetDirection()
			return GetMoveDirection() + GetVerticalDirection()
		end
		
		local AlignMethods = {
			AlignOrientation = {
				Init = function()
					local Attachment = Fly:CreateInstance('Attachment', 'Attachment', {
						Name = 'RootAttachment',
						WorldPosition = EntityLib.Root.AssemblyCenterOfMass,
						Parent = EntityLib.Root
					})
		
					Fly:CreateInstance('AlignOrientation', 'AlignOrientation', {
						Mode = Enum.OrientationAlignmentMode.OneAttachment,
						Attachment0 = Attachment,
						RigidityEnabled = true,
						CFrame = camera.CFrame,
						Parent = workspace
					})
				end,
				Function = function()
					local AlignOrientation = Fly:GetInstance('AlignOrientation')
					local Attachment = Fly:GetInstance('Attachment')
					if Attachment and AlignOrientation then
						Attachment.WorldPosition = EntityLib.Root.AssemblyCenterOfMass
						AlignOrientation.CFrame = camera.CFrame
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
			Fly:CleanUp()
			Fly:ClearInstances()
		end
		
		local function LocalAdded()
			LocalRemoved()
			if AlignMethods[AlignMethod.Value].Init then
				AlignMethods[AlignMethod.Value].Init()
			end
		end
		
		Fly = Movement:CreateModule({
			Name = 'Fly',
			Tooltip = 'Allows you to fly through the air with extra detected methods',
			ExtraText = 'SwordFightingPit',
			Function = function(Enabled)
				if Enabled then
					if Modules.Speed.Enabled then
						Modules.Speed:DisableMovers()
					end
					
					W = InputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0
					A = InputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0
					S = InputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0
					D = InputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0
					E = InputService:IsKeyDown(Enum.KeyCode.E) and 1 or 0
					Q = InputService:IsKeyDown(Enum.KeyCode.Q) and 1 or 0
		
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
						if EntityLib.Alive then
							EntityLib.Root.AssemblyLinearVelocity = vector.create(0, 10, 0)
							EntityLib.Character:TranslateBy((GetDirection() + vector.create(0, -11, 0)) * Delta)
						end
					end))
					
					for i = 1, 0, -1 do
						local Signal = i == 1 and InputService.InputBegan or InputService.InputEnded
						Fly:Clean(Signal:Connect(function(Input)
							if i == 1 and InputService:GetFocusedTextBox() then return end
							if Input.KeyCode == Enum.KeyCode.W then
								W = i
							elseif Input.KeyCode == Enum.KeyCode.A then
								A = i
							elseif Input.KeyCode == Enum.KeyCode.S then
								S = i
							elseif Input.KeyCode == Enum.KeyCode.D then
								D = i
							elseif UpKeybind:Check(Input) then
								E = i
							elseif DownKeybind:Check(Input) then
								Q = i
							end
						end))
					end
				else
					Modules.Speed:EnableMovers()
					W, A, S, D, E, Q = nil, nil, nil, nil, nil, nil
				end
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
		
		HorizontalSpeed = Fly:CreateSlider({
			Name = 'Horizontal Speed',
			Default = 50,
			Min = 0,
			Max = 500,
		})
		
		VerticalSpeed = Fly:CreateSlider({
			Name = 'Vertical Speed',
			Default = 50,
			Min = 0,
			Max = 500,
		})
		
		AlignMethod = Fly:CreateDropdown({
			Name = 'Align Method',
			List = {'AlignOrientation', 'CFrame', 'None'},
			Tooltip = 'AlignOrientation - Smoothly adjusts your character\'s orientation.\nCFrame - Directly adjusts the CFrame of your character.\nNone - Doesn\'t align your character at all.',
			Function = function(Val)
				if Fly.Enabled then
					if Val ~= 'AlignOrientation' then
						Fly:RemoveInstance('AlignOrientation')
						Fly:RemoveInstance('Attachment2')
					end
				end
			end
		})
		
		MoveMethod = Fly:CreateDropdown({
			Name = 'Move Method',
			List = {'Camera', 'MoveDirection'},
		})
		
		UsePercentage = Fly:CreateToggle({
			Name = 'Use Percentage',
			Tooltip = 'Uses speed based off a percentage of your humanoid\'s walk speed.',
		})
		
		Percentage = UsePercentage:CreateSlider({
			Name = 'Percentage',
			Default = 110,
			Min = 0,
			Max = 200,
			Suffix = '%'
		})
	end)

	run(function() -- Velocity
		local Velocity, Horizontal, Vertical, Chance
				
		local Rand = Random.new()
		
		local function CreateVelocity(Parent, Vel)
			local LinearVelocity = Instance.fromExisting(ReplicatedStorage.KnockbackVelocity)
			LinearVelocity.VectorVelocity = Vel
			LinearVelocity.Attachment0 = Parent
			LinearVelocity.Parent = Parent
		
			task.wait(0.1)
		
			LinearVelocity:Destroy()
		end
		
		Velocity = Movement:CreateModule({
			Name = 'Velocity',
			Tooltip = 'Modifies your knockback velocity.',
			Enabled = function()
				if getconnections and hookfunction then
					local Connection = getconnections(ReplicatedStorage.Remotes.Knockback.OnClientEvent)[1]
					if not (Connection and Connection.Function) then
						repeat
							task.wait()
							Connection = getconnections(ReplicatedStorage.Remotes.Knockback.OnClientEvent)[1]
						until (Connection and Connection.Function) or not Velocity.Enabled
						
						if not Velocity.Enabled then return end
					end
		
					local Old; Old = hookfunction(Connection.Function, function(Parent, Vel)
						if Rand:NextInteger(1, 100) <= Chance.Value then
							local Hort = Horizontal.Value / 100
							local Vert = Vertical.Value / 100
							if Hort == 0 and Vert == 0 then return end
			
							return Old(Parent, vector.create(Vel.X * Hort, Vel.Y * Vert, Vel.Z * Hort))
						end
						
						return Old(Parent, Vel)
					end)
		
					Velocity:Clean(function()
						if restorefunction then
							restorefunction(Connection.Function)
						else
							hookfunction(Connection.Function, Old)
						end
						Old = nil
					end)
				else
					localPlayer.PlayerScripts.Knockback.Enabled = false
					Velocity:Clean(ReplicatedStorage.Remotes.Knockback.OnClientEvent:Connect(function(Parent, Vel)
						if Rand:NextInteger(1, 100) <= Chance.Value then
							local Hort = Horizontal.Value / 100
							local Vert = Vertical.Value / 100
							if Hort == 0 and Vert == 0 then return end
			
							CreateVelocity(Parent, vector.create(Vel.X * Hort, Vel.Y * Vert, Vel.Z * Hort))
						end
							
						return CreateVelocity(Parent, Vel)
					end))
		
					Velocity:Clean(function()
						localPlayer.PlayerScripts.Knockback.Enabled = true
					end)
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
				
		local OldTool, Handle, Mesh
		
		local Offset = CFrame.new(2.6, -1, -4)
		local Rotation = CFrame.Angles(math.rad(90), 0, 0)
		
		local SWORD_ROTATION = CFrame.Angles(math.rad(90), math.rad(-90), 0)
		local AXE_ROTATION = CFrame.Angles(math.rad(-90), math.rad(-90), 0)
		
		local function ChildAdded(Obj)
			OldTool = Obj
			local TimeOut = os.clock() + 5
			repeat
				Handle = Obj:FindFirstChild('HandlePart')
				task.wait()
			until Handle or not Viewmodel.Enabled or os.clock() >= TimeOut
		
			if not (Viewmodel.Enabled and Handle) then return end
		
			ViewmodelTool = Instance.new('Part')
			ViewmodelTool.CanCollide = false
			ViewmodelTool.Massless = true
			ViewmodelTool.Anchored = true
			ViewmodelTool.Size = vector.one
			ViewmodelTool.Transparency = 1
			ViewmodelTool.Parent = camera
			
			Mesh = Instance.fromExisting(Handle)
			Mesh.CanCollide = false
			Mesh.Massless = true
			Mesh.Anchored = true
			Mesh.Parent = ViewmodelTool
			Mesh.LocalTransparencyModifier = 0
			Handle.LocalTransparencyModifier = 1
		end
		
		local function ChildRemoved(Obj)
			if Obj == OldTool then
				if ViewmodelTool then
					ViewmodelTool:Destroy()
					ViewmodelTool = nil
				end
				OldTool = nil
				Handle = nil
			end
		end
		
		Viewmodel = Visuals:CreateModule({
			Name = 'Viewmodel',
			Tooltip = 'Replaces the default viewmodel',
			Function = function(Enabled)
				if Enabled then
					ViewmodelMotor = Instance.new('Motor6D')
		
					Viewmodel:Clean(workspace.WeaponsContainer[localPlayer.UserId].ChildAdded:Connect(ChildAdded))
					Viewmodel:Clean(workspace.WeaponsContainer[localPlayer.UserId].ChildRemoved:Connect(ChildRemoved))
					
					local Child = workspace.WeaponsContainer[localPlayer.UserId]:GetChildren()[1]
					if Child then
						ChildAdded(Child)
					end
		
					Viewmodel:Clean(RunService.PreRender:Connect(function()
						if ViewmodelTool then
							ViewmodelTool.CFrame = (camera.CFrame * Offset * Rotation) * ViewmodelMotor.C0
							Mesh.CFrame = ViewmodelTool.CFrame * (OldTool.Name == 'Sword' and SWORD_ROTATION or AXE_ROTATION)
							local ThirdPerson = vector.magnitude(camera.CFrame.Position - camera.Focus.Position) > 0.6
							Mesh.LocalTransparencyModifier = ThirdPerson and 1 or 0
							Handle.LocalTransparencyModifier = ThirdPerson and 0 or 1
						end
					end))
				else
					if Handle then
						Handle.LocalTransparencyModifier = 0
						Handle = nil
					end
					
					OldTool = nil
					Mesh = nil
					
					if ViewmodelTool then 
						ViewmodelTool:Destroy()
						ViewmodelTool = nil
					end
		
					ViewmodelMotor:Destroy()
					ViewmodelMotor =  nil
				end
			end,
		})
	end)
end)

run(function() -- World
	run(function() -- AntiFall
		local AntiFall, Method, Material, Color, Transparency
		
		local part
		
		local function updatePart()
			part.Color = Color.Color
			part.Transparency = Transparency.Value
			part.Material = Enum.Material[Material.Value]
			part.CanCollide = Method.Value == 'Collide'
		end
		
		AntiFall = World:CreateModule({
			Name = 'AntiFall',
			Tooltip = 'Prevents you from falling into the water.',
			Function = function(enabled)
				if enabled then
					part = Instance.new('Part')
					updatePart()
					part.Size = vector.create(2048, 1, 2048)
					part.Position = vector.create(0, -8, 0)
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
			Function = updatePart,
		})
		
		local Materials = {'ForceField'}
		for _, v in Enum.Material:GetEnumItems() do
			if v.Name ~= 'ForceField' then
				table.insert(Materials, v.Name)
			end
		end
		
		Material = AntiFall:CreateDropdown({
			Name = 'Material',
			List = Materials,
			Function = updatePart
		})
		
		Color = AntiFall:CreateColorPicker({
			Name = 'Color',
			Default = Color3.White,
			Function = updatePart
		})
		
		Transparency = AntiFall:CreateTransparencySlider({
			Name = 'Transparency',
			Default = 0.5
		})
	end)

	run(function() -- AntiLava
		local AntiLava
				
		AntiLava = World:CreateModule({
			Name = 'AntiLava',
			Tooltip = 'Prevents you from dying to lava.',
			Function = function(Enabled)
				workspace.Map.Lava.CanTouch = not Enabled
			end
		})
	end)
end)