local cloneref = cloneref or function(Obj) return Obj end

local function GetService(Service)
    return cloneref(game:GetService(Service))
end

local Players: Players = GetService('Players')
local ReplicatedStorage: ReplicatedStorage = GetService('ReplicatedStorage')

local TidalWave = shared.TidalWave
local Categories = TidalWave.Categories
local EntityLib = TidalWave.Libraries.EntityLib
local Util = TidalWave.Libraries.Util

local Combat = Categories.Combat

local findFirstChildOfClassAndName = Util.FindFirstChildOfClassAndName

local localPlayer = Players.LocalPlayer

local function run(f)
    f()
end

local zombiesLocal
local backpack
local gunHit = ReplicatedStorage.Remotes.GunRemotes.GunHit

do
	local initSuccess = TidalWave:WaitForInit(function()
		zombiesLocal = workspace:FindFirstChild('Zombies_Local')
		backpack = localPlayer:FindFirstChildOfClass('Backpack')
		return zombiesLocal and backpack
	end)
	if not initSuccess then return end
end

run(function() -- Combat
	run(function() -- ProjectileAura
		local ProjectileAura, HitCooldown, AutoEquipGun, MaxDistance, Bullets
			
		local Zombies = {}
		local HitZombies = {}
		
		local function GetZombieId(Zombie: Model): number
			return tonumber(Zombie.Name:match('%d+'))
		end
		
		local function GetClosestZombies(): {{Character: Model, Root: Part, Distance: number}}
			local ClosestZombies = {}
			local now = os.clock()
			for Zombie in Zombies do
				local TimeHit = HitZombies[Zombie]
				if TimeHit then
					if now >= TimeHit then
						HitZombies[Zombie] = nil
					else
						continue
					end
				end
		
				local Root = Zombie:FindFirstChild('HumanoidRootPart')
				local Head = Root and findFirstChildOfClassAndName(Zombie, 'Part', 'Head')
				if Head and Head.Transparency == 0 then
					local Distance = vector.magnitude(Root.Position - EntityLib.Root.Position)
					if Distance <= MaxDistance.Value then
						table.insert(ClosestZombies, {
							Character = Zombie,
							Root = Root,
							Distance = Distance
						})
					end
				end
			end
		
			table.sort(ClosestZombies, function(a, b)
				return a.Distance < b.Distance
			end)
		
			return ClosestZombies
		end
		
		local function InitZombies()
			for _, Zombie in zombiesLocal:GetChildren() do
				Zombies[Zombie] = true
			end
		
			ProjectileAura:Clean(zombiesLocal.ChildAdded:Connect(function(Zombie)
				Zombies[Zombie] = true
			end))
		
			ProjectileAura:Clean(zombiesLocal.ChildRemoved:Connect(function(Zombie)
				Zombies[Zombie] = nil
				HitZombies[Zombie] = nil
			end))
		end
		
		local function EquipGun()
			if const Tool = backpack:FindFirstChildOfClass('Tool') then
				EntityLib.Humanoid:EquipTool(Tool)
				task.wait()
			end
		end
		
		ProjectileAura = Combat:CreateModule({
			Name = 'ProjectileAura',
			Function = function(Enabled)
				if Enabled then
					InitZombies()
		
					repeat
						if EntityLib.Alive then
							if AutoEquipGun.Enabled then
								EquipGun()
							end
							
							local Tool = EntityLib.Character:FindFirstChildOfClass('Tool')
							if not Tool then
								task.wait()
								continue
							end
		
							local ClosestZombies = GetClosestZombies()
							if #ClosestZombies == 0 then
								task.wait()
								continue
							end
		
							local now = os.clock()
		
							for i, Zombie in ClosestZombies do
								if i > Bullets.Value then break end
								gunHit:FireServer(Tool.Name, GetZombieId(Zombie.Character), Zombie.Root.Position)
								HitZombies[Zombie.Character] = now + HitCooldown.Value
							end
						end
		
						task.wait()
					until not ProjectileAura.Enabled
				else
					table.clear(Zombies)
					table.clear(HitZombies)
				end
			end
		})
		
		HitCooldown = ProjectileAura:CreateSlider({
			Name = 'Hit Cooldown',
			Default = 0.2,
			Min = 0,
			Max = 1,
			Decimal = 100,
			Clamp = {0, 1},
		})
		
		AutoEquipGun = ProjectileAura:CreateToggle({
			Name = 'Auto Equip Gun',
			Tooltip = 'Automatically equips your gun',
			Default = true
		})
		
		MaxDistance = ProjectileAura:CreateSlider({
			Name = 'Max Distance',
			Default = 130,
			Min = 1,
			Max = 130
		})
		
		Bullets = ProjectileAura:CreateSlider({
			Name = 'Bullets',
			Default = 1,
			Min = 1,
			Max = 7
		})
	end)
end)