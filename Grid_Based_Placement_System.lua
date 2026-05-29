-- SERVICES --
local RST = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local FieldsData = require(ServerScriptService:WaitForChild("Modules"):FindFirstChild("FieldsData"))
local GuiHandlerModel = require(RST.Modules["Gui Handler"])
local NumbersFormaterModule = require(RST.Modules.FormatNumber.Simple)
local CratesFollowingSystem = require(RST:FindFirstChild("Modules"):WaitForChild("CratesFollowSystem"))
local Debris = game:GetService("Debris")

local Field = {}

--// Events //--
local FieldPlacedEvent = RST:WaitForChild("Events"):FindFirstChild("PlaceFieldEvent")
--// FUNCTIONS //--

function Field:PlaceField(Player,Field,Position,Rotation)	
	local PlayerGui = Player:WaitForChild("PlayerGui")
	local FieldConnection
	-- CHECKS IF THE PLAYER HAS ENOUGH FUNDS TO PLACE THE FIELD --
	local PlayersCash = Player:WaitForChild("leaderstats"):WaitForChild("💰 Bucks")
	local PlayerCropsProductionByTheSecond = Player:WaitForChild("leaderstats"):WaitForChild("🌾 Production")
	if PlayersCash.Value < FieldsData[Field].PlaceMentPrice then
		warn("Not Enough Funds (Broke Boy)")
		return
	end
	-- PLACEMENT SYSTEM (IGNORE) --
	local FieldToPlace = RST:WaitForChild("Fields"):FindFirstChild(Field):Clone()
	local FieldToPlacePlantingGround = FieldToPlace:FindFirstChild("PlantingGround")
	local PlacementVFX = FieldToPlacePlantingGround:FindFirstChild("Placement Effect")
	local FieldUpgradeVFX = FieldToPlacePlantingGround:FindFirstChild("UpgradeEffect")
	local PlayerID = Player.UserId
	local GridPlot = workspace:FindFirstChild("Plots"):WaitForChild(Player.Name.."_Plot"):FindFirstChild("GridPart")
	-- Pixel Perfect Bounding Box Checker --
	local function isOutsideGrid(object, gridPart)
		local gridCF = gridPart.CFrame
		local gridHalf = gridPart.Size * 0.5

		local objCF = object.CFrame
		local objHalf = object.Size * 0.5

		-- bottom 4 corners of the object in grid space
		local corners = {
			Vector3.new( objHalf.X, 0,  objHalf.Z),
			Vector3.new(-objHalf.X, 0,  objHalf.Z),
			Vector3.new( objHalf.X, 0, -objHalf.Z),
			Vector3.new(-objHalf.X, 0, -objHalf.Z),
		}

		for _, offset in ipairs(corners) do
			-- object local → world → grid local
			local cornerWorld = objCF:PointToWorldSpace(offset)
			local cornerGrid = gridCF:PointToObjectSpace(cornerWorld)

			if math.abs(cornerGrid.X) > gridHalf.X
				or math.abs(cornerGrid.Z) > gridHalf.Z then
				return true
			end
		end

		return false
	end

	FieldToPlace.Parent = workspace.Players:FindFirstChild(PlayerID)
	FieldToPlace.PrimaryPart = FieldToPlace:FindFirstChild("PlantingGround")
	FieldToPlace.Name = "Field_"..PlayerID.."_"..tick()
	FieldToPlace:PivotTo(Rotation)
	FieldToPlace:MoveTo(Vector3.new(Position.X,Position.Y,Position.Z))

	-- Detects If Field Is Out Of The Player Plot
	if isOutsideGrid(FieldToPlace.PrimaryPart,GridPlot) == true then
		Debris:AddItem(FieldToPlace,0)
		warn("Field Out Of Grid Detected")
		error("Field Out Of Grid Detected")
		return
	end
	FieldToPlace:FindFirstChild("ClickDetector").MaxActivationDistance = 30
	local PlantingIndicator = FieldToPlace:FindFirstChild("PlantingIndicator")
	for _, parts in pairs(FieldToPlace:GetChildren()) do
		if parts:IsA("Part") then
			parts.Anchored = true
			parts.CanCollide = true
			parts.CanQuery = true
		end
	end
	PlantingIndicator.CanCollide = false
	PlantingIndicator.Transparency = 1
	PlantingIndicator.CanTouch = false
	PlantingIndicator.CanQuery = true
	local Border = PlantingIndicator:Clone()
	Border.Parent = FieldToPlace
	Border.Position = PlantingIndicator.Position
	Border.Color = Color3.fromRGB(255, 8, 0)
	Border.Transparency = 1
	Border.CanCollide = false
	Border.Name = "Border"
	Border.Size = Vector3.new(PlantingIndicator.Size.X * 1.03,PlantingIndicator.Size.Y * 1.03,PlantingIndicator.Size.Z * 1.03)
	FieldToPlace:FindFirstChild("BillboardGui").Enabled = true
	local CamPoint = FieldToPlace:WaitForChild("CamPart")
	FieldPlacedEvent:FireClient(Player,FieldToPlace)
	-- VARIABLES --
	local	PDCP = Instance.new("NumberValue",FieldToPlace)
	PDCP.Name = "ProductionCap"
	local	CPSF = Instance.new("NumberValue",FieldToPlace)
	CPSF.Name = "CropProductionSoFar"
	local CapReached = Instance.new("BoolValue",FieldToPlace)
	CapReached.Name = "CapReached"
	local ShowFieldStatsGuiBindableEvent = Instance.new("BindableEvent",RST.Events)
	ShowFieldStatsGuiBindableEvent.Name = FieldToPlace.Name.."ShowFieldStatsGui"
	local UpgradeFieldEvent = Instance.new("RemoteEvent",RST.Events)
	UpgradeFieldEvent.Name = FieldToPlace.Name.."UpgradeField"
	local CollectCropsEvent = Instance.new("RemoteEvent",RST.Events)
	CollectCropsEvent.Name = FieldToPlace.Name.."CollectCrops"
	if not PlayerGui:FindFirstChild(FieldToPlace.Name) then
		local GuiClone = RST:WaitForChild("FieldStatsGui"):Clone()
		GuiClone.Name = FieldToPlace.Name
		GuiClone.Parent = PlayerGui
		GuiClone:SetAttribute("FieldId",FieldToPlace.Name)
	end	
	-- PLACEMENT SYSTEM (IGNORE) --
	task.spawn(function()
		task.spawn(function()
				task.wait(0.02)
				for _, Emitter in pairs(PlacementVFX:GetChildren()) do
					if Emitter:IsA("ParticleEmitter") then
						Emitter:Emit(Emitter:GetAttribute("EmitCount"))
					end
				end
			Debris:AddItem(PlacementVFX,1)
		end)
		-- DATA(IGNORE) --
		local Data = FieldsData[Field]
		-- VALUE SPAWNERS --
		local OwnerId = FieldToPlace:SetAttribute("OwnerId",PlayerID)
		local FullCycleTimer = Instance.new("NumberValue",FieldToPlace)
		local Productionquantity = Instance.new("NumberValue",FieldToPlace)
		local ProductionQuantityByTheSecond = Instance.new("NumberValue",FieldToPlace)
		local CropValuePerCycle = Instance.new("NumberValue",FieldToPlace)
		local CropValuePerSecond = Instance.new("NumberValue",FieldToPlace)
		local UpgradePrice = Instance.new("NumberValue",FieldToPlace)
		local Maxupgrades = Instance.new("NumberValue",FieldToPlace)
		local Upgrades = Instance.new("NumberValue",FieldToPlace)
		local CoolDownIncreament = Instance.new("NumberValue",FieldToPlace)
		local CoolDownReset = Instance.new("NumberValue",FieldToPlace)
		-- VALUE NAME SETTERS --
		FullCycleTimer.Name = "FullCycleTimer"
		Productionquantity.Name = "Productionquantity"
		ProductionQuantityByTheSecond.Name = "ProductionQuantityByTheSecond"
		CropValuePerCycle.Name = "CropValuePerCycle"
		CropValuePerSecond.Name = "CropValuePerSecond"
		UpgradePrice.Name = "UpgradePrice"
		Maxupgrades.Name = "MaxUpgrades"
		Upgrades.Name = "Upgrades"
		CoolDownIncreament.Name = "CoolDownIncreament"
		CoolDownReset.Name = "CoolDownReset"
		-- VALUE SETTERS --
		FullCycleTimer.Value = Data.Level0FullCycle
		Productionquantity.Value = Data.CropsProductionLevel0
		ProductionQuantityByTheSecond.Value = Data.CropsProductionByTheSecondLevel0
		CropValuePerCycle.Value = Data.Level0CropValuePerCycle
		CropValuePerSecond.Value = Data.Level0CropValuePerSecond
		UpgradePrice.Value = Data.Upgrade1Costs
		Maxupgrades.Value = Data.MaxNumberOfUpgrades
		Upgrades.Value = 0
		CoolDownIncreament.Value = Data.Level0CoolDownIncreament
		CoolDownReset.Value = Data.Level0CoolDownReset
		-- UPGRADES  PRICE  CHECKER / SETS NEW UPGRADED STATS --
		local UpgradeCoolDown = false
		UpgradeFieldEvent.OnServerEvent:Connect(function(Player,Field)
			local CurrentField = workspace:FindFirstChild("Players"):WaitForChild(PlayerID):FindFirstChild(Field)
			local CurrentUpgradePrice = CurrentField:FindFirstChild("UpgradePrice")
			local CurrentUpgradeLevel = CurrentField:FindFirstChild("Upgrades")		
			if not UpgradeCoolDown then
				UpgradeCoolDown = true
				if PlayersCash.Value < CurrentUpgradePrice.Value  then
					warn("You Dont Have Enough Cash To Upgrade")
					return end
				if CurrentUpgradeLevel.Value == 0 then
					print("Level1")
					PlayersCash.Value -= CurrentUpgradePrice.Value
					CurrentField:FindFirstChild("FullCycleTimer").Value = Data.Level1FullCycle
					CurrentField:FindFirstChild("Productionquantity").Value = Data.CropsProductionLevel1
					CurrentField:FindFirstChild("ProductionQuantityByTheSecond").Value = Data.CropsProductionByTheSecondLevel1
					CurrentField:FindFirstChild("CropValuePerCycle").Value = Data.Level1CropValuePerCycle
					CurrentField:FindFirstChild("CropValuePerSecond").Value = Data.Level1CropValuePerSecond
					CurrentField:FindFirstChild("UpgradePrice").Value = Data.Upgrade2Costs
					--CurrentField:FindFirstChild("Upgrades").Value = 0
					CurrentField:FindFirstChild("ProductionCap").Value = Data.MaxCropsProductionLevel1
					CurrentField:FindFirstChild("CoolDownIncreament").Value = Data.Level1CoolDownIncreament
					CurrentField:FindFirstChild("CoolDownReset").Value = Data.Level1CoolDownReset				
					CurrentUpgradeLevel.Value = 1
					-- ADDS THE PRODUCTION AMOUNT BEING MADE EVERY SECOND AFTER UPGRADE --
					PlayerCropsProductionByTheSecond.Value = NumbersFormaterModule.FormatCompact(CurrentField:FindFirstChild("ProductionQuantityByTheSecond").Value + PlayerCropsProductionByTheSecond.Value)
					-- SENDS MESSAGE BACK TO THE CLIENT TO UPDATE THE GUI LOCALY --
					UpgradeFieldEvent:FireClient(Player,tick())
					-- REMOVES THE PRODUCTION CAP --
					CurrentField:FindFirstChild("CapReached").Value = false
					-- RESTARTS THE PROGRESS BAR --
					local StartTime = CurrentField:FindFirstChild("startTime")
					StartTime.Value = tick()
					task.spawn(function()
						for _, Emiiter in pairs(FieldUpgradeVFX:GetChildren()) do
							if Emiiter:IsA("ParticleEmitter") then
								Emiiter:Emit(Emiiter:GetAttribute("EmitCount"))
							end
						end
					end)
				elseif CurrentUpgradeLevel.Value == 1 then
					print("Level2")
					PlayersCash.Value -= CurrentUpgradePrice.Value
					CurrentField:FindFirstChild("FullCycleTimer").Value = Data.Level2FullCycle
					CurrentField:FindFirstChild("Productionquantity").Value = Data.CropsProductionLevel2
					CurrentField:FindFirstChild("ProductionQuantityByTheSecond").Value = Data.CropsProductionByTheSeconLevel2
					CurrentField:FindFirstChild("CropValuePerCycle").Value = Data.Level2CropValuePerCycle
					CurrentField:FindFirstChild("CropValuePerSecond").Value = Data.Level2CropValuePerSecond
					CurrentField:FindFirstChild("UpgradePrice").Value = Data.Upgrade3Costs
					--CurrentField:FindFirstChild("Upgrades").Value = 0
					CurrentField:FindFirstChild("ProductionCap").Value = Data.MaxCropsProductionLevel2
					CurrentField:FindFirstChild("CoolDownIncreament").Value = Data.Level2CoolDownIncreament
					CurrentField:FindFirstChild("CoolDownReset").Value = Data.Level2CoolDownReset
					CurrentUpgradeLevel.Value = 2
					-- ADDS THE PRODUCTION AMOUNT BEING MADE EVERY SECOND AFTER UPGRADE --
					PlayerCropsProductionByTheSecond.Value = NumbersFormaterModule.FormatCompact(CurrentField:FindFirstChild("ProductionQuantityByTheSecond").Value  + PlayerCropsProductionByTheSecond.Value)
					-- SENDS MESSAGE BACK TO THE CLIENT TO UPDATE THE GUI LOCALY --
					UpgradeFieldEvent:FireClient(Player,tick())
					-- REMOVES THE PRODUCTION CAP --
					CurrentField:FindFirstChild("CapReached").Value = false
					-- RESTARTS THE PROGRESS BAR --
					local StartTime = CurrentField:FindFirstChild("startTime")
					StartTime.Value = tick()
					task.spawn(function()
						for _, Emiiter in pairs(FieldUpgradeVFX:GetChildren()) do
							if Emiiter:IsA("ParticleEmitter") then
								Emiiter:Emit(Emiiter:GetAttribute("EmitCount"))
							end
						end
					end)
				elseif CurrentUpgradeLevel.Value == 2 then
					print("Level3")
					PlayersCash.Value -= CurrentUpgradePrice.Value
					CurrentField:FindFirstChild("FullCycleTimer").Value = Data.Level3FullCycle
					CurrentField:FindFirstChild("Productionquantity").Value = Data.CropsProductionLevel3
					CurrentField:FindFirstChild("ProductionQuantityByTheSecond").Value = Data.CropsProductionByTheSecondLevel3
					CurrentField:FindFirstChild("CropValuePerCycle").Value = Data.Level3CropValuePerCycle
					CurrentField:FindFirstChild("CropValuePerSecond").Value = Data.Level3CropValuePerSecond
					CurrentField:FindFirstChild("UpgradePrice").Value = Data.Upgrade4Costs
					--CurrentField:FindFirstChild("Upgrades").Value = 0
					CurrentField:FindFirstChild("ProductionCap").Value = Data.MaxCropsProductionLevel3
					CurrentField:FindFirstChild("CoolDownIncreament").Value = Data.Level3CoolDownIncreament
					CurrentField:FindFirstChild("CoolDownReset").Value = Data.Level3CoolDownReset
					CurrentUpgradeLevel.Value = 3
					-- ADDS THE PRODUCTION AMOUNT BEING MADE EVERY SECOND AFTER UPGRADE --
					PlayerCropsProductionByTheSecond.Value = NumbersFormaterModule.FormatCompact(CurrentField:FindFirstChild("ProductionQuantityByTheSecond").Value  + PlayerCropsProductionByTheSecond.Value)
					-- SENDS MESSAGE BACK TO THE CLIENT TO UPDATE THE GUI LOCALY --
					UpgradeFieldEvent:FireClient(Player,tick())
					-- REMOVES THE PRODUCTION CAP --
					CurrentField:FindFirstChild("CapReached").Value = false
					-- RESTARTS THE PROGRESS BAR --
					local StartTime = CurrentField:FindFirstChild("startTime")
					StartTime.Value = tick()
					task.spawn(function()
						for _, Emiiter in pairs(FieldUpgradeVFX:GetChildren()) do
							if Emiiter:IsA("ParticleEmitter") then
								Emiiter:Emit(Emiiter:GetAttribute("EmitCount"))
							end
						end
					end)
				elseif CurrentUpgradeLevel.Value == 3 then
					print("Level4")
					PlayersCash.Value -= CurrentUpgradePrice.Value
					CurrentField:FindFirstChild("FullCycleTimer").Value = Data.Level4FullCycle
					CurrentField:FindFirstChild("Productionquantity").Value = Data.CropsProductionLevel4
					CurrentField:FindFirstChild("ProductionQuantityByTheSecond").Value = Data.CropsProductionByTheSecondLevel4
					CurrentField:FindFirstChild("CropValuePerCycle").Value = Data.Level4CropValuePerCycle
					CurrentField:FindFirstChild("CropValuePerSecond").Value = Data.Level4CropValuePerSecond
					CurrentField:FindFirstChild("UpgradePrice").Value = Data.Upgrade5Costs
					--CurrentField:FindFirstChild("Upgrades").Value = 0
					CurrentField:FindFirstChild("ProductionCap").Value = Data.MaxCropsProductionLevel4
					CurrentField:FindFirstChild("CoolDownIncreament").Value = Data.Level4CoolDownIncreament
					CurrentField:FindFirstChild("CoolDownReset").Value = Data.Level4CoolDownReset
					CurrentUpgradeLevel.Value = 4
					-- ADDS THE PRODUCTION AMOUNT BEING MADE EVERY SECOND AFTER UPGRADE --
					PlayerCropsProductionByTheSecond.Value = NumbersFormaterModule.FormatCompact(CurrentField:FindFirstChild("ProductionQuantityByTheSecond").Value  + PlayerCropsProductionByTheSecond.Value)
					-- SENDS MESSAGE BACK TO THE CLIENT TO UPDATE THE GUI LOCALY --
					UpgradeFieldEvent:FireClient(Player,tick())
					-- REMOVES THE PRODUCTION CAP --
					CurrentField:FindFirstChild("CapReached").Value = false
					-- RESTARTS THE PROGRESS BAR --
					local StartTime = CurrentField:FindFirstChild("startTime")
					StartTime.Value = tick()
					task.spawn(function()
						for _, Emiiter in pairs(FieldUpgradeVFX:GetChildren()) do
							if Emiiter:IsA("ParticleEmitter") then
								Emiiter:Emit(Emiiter:GetAttribute("EmitCount"))
							end
						end
					end)
				elseif CurrentUpgradeLevel.Value == 4 then
					print("Level5")
					PlayersCash.Value -= CurrentUpgradePrice.Value
					CurrentField:FindFirstChild("FullCycleTimer").Value = Data.Level5FullCycle
					CurrentField:FindFirstChild("Productionquantity").Value = Data.CropsProductionLevel5
					CurrentField:FindFirstChild("ProductionQuantityByTheSecond").Value = Data.CropsProductionByTheSecondLevel5
					CurrentField:FindFirstChild("CropValuePerCycle").Value = Data.Level5CropValuePerCycle
					CurrentField:FindFirstChild("CropValuePerSecond").Value = Data.Level5CropValuePerSecond
					--CurrentField:FindFirstChild("Upgrades").Value = 0
					CurrentField:FindFirstChild("ProductionCap").Value = Data.MaxCropsProductionLevel5
					CurrentField:FindFirstChild("CoolDownIncreament").Value = Data.Level5CoolDownIncreament
					CurrentField:FindFirstChild("CoolDownReset").Value = Data.Level5CoolDownReset
					CurrentUpgradeLevel.Value = 5
					-- ADDS THE PRODUCTION AMOUNT BEING MADE EVERY SECOND AFTER UPGRADE --
					PlayerCropsProductionByTheSecond.Value = NumbersFormaterModule.FormatCompact(CurrentField:FindFirstChild("ProductionQuantityByTheSecond").Value  + PlayerCropsProductionByTheSecond.Value)
					-- SENDS MESSAGE BACK TO THE CLIENT TO UPDATE THE GUI LOCALY --
					UpgradeFieldEvent:FireClient(Player,tick())
					-- REMOVES THE PRODUCTION CAP --
					CurrentField:FindFirstChild("CapReached").Value = false
					-- RESTARTS THE PROGRESS BAR --
					local StartTime = CurrentField:FindFirstChild("startTime")
					StartTime.Value = tick()
					task.spawn(function()
						for _, Emiiter in pairs(FieldUpgradeVFX:GetChildren()) do
							if Emiiter:IsA("ParticleEmitter") then
								Emiiter:Emit(Emiiter:GetAttribute("EmitCount"))
							end
						end
					end)
				end	
				task.delay(0.5,function()
					UpgradeCoolDown = false
				end)
			end
		end)

		-- ADDS THE PRODUCTION AMOUNT BEING MADE EVERY SECOND --
		PlayerCropsProductionByTheSecond.Value = NumbersFormaterModule.FormatCompact(PlayerCropsProductionByTheSecond.Value + Data.CropsProductionByTheSecondLevel0)
		-- REMOVES THE CASH REQUIRED TO PLACE THE FIELD FROM THE PLAYERS CASH --
		PlayersCash.Value -= NumbersFormaterModule.FormatCompact(math.floor(Data.PlaceMentPrice))

		local Last = 0
		PDCP.Value = Data.MaxCropsProductionLevel0
		CapReached.Value = false
		if Data  then
			-- Progress Bar Handler --
			local Progress = FieldToPlace.BillboardGui:WaitForChild("Progress")
			local percentage = Progress:FindFirstChild("Percentage") or Instance.new("NumberValue")
			percentage.Name = "Percentage"
			percentage.Parent = Progress
			percentage.Value = 0
			-- Track elapsed time --
			local startTime = Instance.new("NumberValue",FieldToPlace)
			startTime.Name = "startTime"
			startTime.Value = tick()
			-- TRACKING TIME PASSED FOR THE PROGRESS BAR IN THE FIELD STATS GUIHANDLER --
			local TimePassed = FieldToPlace:FindFirstChild("TimePassed") or Instance.new("NumberValue",FieldToPlace)
			TimePassed.Name = "TimePassed"

			percentage:GetPropertyChangedSignal('Value'):Connect(function()
				-- CAP REACHED PROGRESS BAR PROPERTIES --
				if  CapReached.Value == true then
					Progress.Right.Frame.UIGradient.Rotation = 180
					Progress.Left.Frame.UIGradient.Rotation = 360
					Progress.Right.Frame.UIGradient.Color = ColorSequence.new(Color3.new(1, 0, 0.0156863), Color3.new(1, 0, 0.0156863))
					Progress.Left.Frame.UIGradient.Color = ColorSequence.new(Color3.new(1, 0, 0.0156863), Color3.new(1, 0, 0.0156863))
					return end
				-- NORMAL PROGRESS BAR PROPERTIES --
				local rotation = math.floor(math.clamp(percentage.Value * 3.6, 0, 360))
				Progress.Right.Frame.UIGradient.Rotation = math.clamp(rotation, 0, 180)
				Progress.Left.Frame.UIGradient.Rotation = math.clamp(rotation, 180, 360)
				Progress.Right.Frame.UIGradient.Color = ColorSequence.new(Color3.new(0.14902, 1, 0), Color3.new(0.14902, 1, 0))
				Progress.Left.Frame.UIGradient.Color = ColorSequence.new(Color3.new(0.14902, 1, 0), Color3.new(0.14902, 1, 0))
			end)
			-- COLLECT CROPS EVENT --
			local EventFired = false
			CollectCropsEvent.OnServerEvent:Connect(function(Player,Field,FieldName)
				if EventFired then
					task.delay(0.1,function()
						EventFired = false
					end)
					return
				end
				local CurrentField = workspace:FindFirstChild("Players"):WaitForChild(PlayerID):FindFirstChild(Field)
				local ProductionSoFar = CurrentField:FindFirstChild("CropProductionSoFar")
				local CropsQuality = CurrentField:FindFirstChild("Upgrades")
				local FieldCap = CurrentField:FindFirstChild("CapReached")
				CratesFollowingSystem.AddCrate(Player,Player,FieldName,ProductionSoFar.Value,CropsQuality.Value)
				ProductionSoFar.Value = 0
				if FieldCap.Value == true then
					FieldCap.Value = false
				end
				EventFired = true
			end)
			-- Field Production Function --
			local function FieldProduction()
				local elapsed = tick() - startTime.Value
				FieldToPlace:SetAttribute("ElapsedTime",elapsed)
				-- Track elapsed time --
				percentage.Value = math.clamp(elapsed / FieldToPlace:FindFirstChild("FullCycleTimer").Value * 100, 0, 100) -- 0-100%
				TimePassed.Value = math.clamp(math.floor(elapsed) + 1,1,FieldToPlace:FindFirstChild("FullCycleTimer").Value)
				-- Reset And give Crops when cooldown finishes --
				if elapsed >= FieldToPlace:FindFirstChild("FullCycleTimer").Value then
					startTime.Value = tick()
					percentage.Value = 0
					if CapReached.Value == false then
						CPSF.Value += FieldToPlace:FindFirstChild("Productionquantity").Value
						print("Production Added: ",CPSF.Value)
						if CPSF.Value >= PDCP.Value then
							CPSF.Value = PDCP.Value
							print("Max Reached")
							TimePassed.Value = 0
							CapReached.Value = true
						end
					end					
				end
			end
			-- Runs The Field Production Function --
			local function RunFieldProduction()
				if FieldConnection then return end
				FieldConnection = RunService.Heartbeat:Connect(FieldProduction)
			end
			-- Stops The Field Production Function --
			local function StopFieldProduction()
				if FieldConnection then
					FieldConnection:Disconnect()
					FieldConnection = nil
				end
			end
			-- Runs The Field Production Function At The Start Of The Placement Of The Field --
			RunFieldProduction()
			-- Checks For Changes In The CapReached Value --
			FieldToPlace:FindFirstChild("CapReached").Changed:Connect(function()
				if FieldToPlace:FindFirstChild("CapReached").Value == true then
					StopFieldProduction()
				elseif FieldToPlace:FindFirstChild("CapReached").Value == false then
					RunFieldProduction()
					startTime.Value = tick()
				end
			end)
		end
	end)
end

return Field
