local TidalWave = shared.TidalWave
local Libraries = TidalWave.Libraries
local Color3 = Libraries.Color3

return {
	TidalWave = {
		Main = {
			Accent = Color3.fromRGBT(18, 124, 230),
			Icons = Color3.fromRGBT(255, 255, 255),
			EnabledBar = Color3.fromRGBT(8, 120, 209),
			DisabledBar = Color3.fromRGBT(0, 75, 133),
		},
		Text = {
			ModuleEnabled = Color3.fromRGBT(55, 188, 255),
			Primary = Color3.fromRGBT(255, 255, 255),
			Secondary = Color3.fromRGBT(200, 200, 200),
			Placeholder = Color3.fromRGBT(127, 127, 127),
			Shadow = Color3.fromRGBT(0, 0, 0),
			Tooltip = Color3.fromRGBT(255, 255, 255)
		},
		Background = {
			Primary = Color3.fromRGBT(25, 25, 25),
			Secondary = Color3.fromRGBT(18, 18, 18),
			Button = Color3.fromRGBT(20, 20, 20),
			ButtonHover = Color3.fromRGBT(40, 40, 40),
			Tooltip = Color3.fromRGBT(0, 0, 0, 0.3),
			Notification = Color3.fromRGBT(0, 0, 0, 0.2),
			MobileButton = Color3.fromRGBT(0, 0, 0, 0.5)
		},
		Outline = {
			Primary = Color3.fromRGBT(0, 0, 0),
			Tooltip = Color3.fromRGBT(0, 0, 0),
			Notification = Color3.fromRGBT(0, 0, 0),
		},
		Slider = {
			Handle = Color3.fromRGBT(18, 124, 230),
			HandleHover = Color3.fromRGBT(16, 113, 210),
			HandlePress = Color3.fromRGBT(19, 134, 250),
			LeftBar = Color3.fromRGBT(14, 97, 180),
			RightBar = Color3.fromRGBT(40, 40, 40),
		},
		Notification = {
			ProgressBar = Color3.fromRGBT(255, 255, 255),
			Info = Color3.fromRGBT(255, 255, 255),
			Warning = Color3.fromRGBT(255, 100, 0),
			Error = Color3.fromRGBT(255, 50, 50),
			ModuleEnabled = Color3.fromRGBT(75, 255, 75),
			ModuleDisabled = Color3.fromRGBT(255, 75, 75),
		},
	}
}