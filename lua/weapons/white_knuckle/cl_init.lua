include("shared.lua")
include("sh_inventory.lua")


CreateClientConVar("whiteknuckle_skin", "0", true, false, "Selected skin: 0 = Standard, 1 = Paws, 2 = Miku, 3 = DDMA, 4 = Stock Hands, 5 = Winter, 6 = Slugcat, 7 = Smol Bean, 8 = Text")
CreateClientConVar("whiteknuckle_debug", "0", true, false, "Show debug info for White Knuckle")
CreateClientConVar("whiteknuckle_hud_sway_amount", "2", true, true, "Amount of HUD hand sway", 0, 10)
CreateClientConVar("whiteknuckle_hud_sway_speed", "2", true, true, "Speed of HUD hand sway", 0.1, 5)
CreateClientConVar("whiteknuckle_jump_hand_height", "50", true, true, "Max hand raise height during jump", 10, 200)
CreateClientConVar("whiteknuckle_jump_duration", "0.3", true, true, "Jump animation duration", 0.1, 1.0)
CreateClientConVar("whiteknuckle_door_distance", "150", true, true, "Distance for door detection", 50, 500)
CreateClientConVar("whiteknuckle_door_check_interval", "0.1", true, true, "Door check interval in seconds", 0.01, 0.5)
CreateClientConVar("whiteknuckle_run_arc_horizontal", "60", true, true, "Horizontal arc movement amount", 10, 200)
CreateClientConVar("whiteknuckle_run_arc_vertical", "40", true, true, "Vertical arc movement amount", 10, 200)
CreateClientConVar("whiteknuckle_run_speed", "4.0", true, true, "Running animation speed", 1, 30)


CreateClientConVar("whiteknuckle_timer_enabled", "0", true, false, "Enable the Knuckle Timer")
CreateClientConVar("whiteknuckle_challenge_coin_enabled", "1", true, false, "Enable Challenge Coin display")
CreateClientConVar("whiteknuckle_challenge_coin_broken", "0", true, false, "Time for Broken Coin (seconds)")
CreateClientConVar("whiteknuckle_challenge_coin_bronze", "0", true, false, "Time for Bronze Coin (seconds)")
CreateClientConVar("whiteknuckle_challenge_coin_gold", "0", true, false, "Time for Gold Coin (seconds)")
CreateClientConVar("whiteknuckle_challenge_coin_platinum", "0", true, false, "Time for Platinum Coin (seconds)")
CreateClientConVar("whiteknuckle_challenge_coin_silver", "0", true, false, "Time for Silver Coin (seconds)")


local WK_MaterialCache = {}
local aimSprite = Material("whiteknuckle/aim.png")


SWEP.LastDoorCheck = 0
SWEP.IsLookingAtDoor = false
SWEP.LookingAtDoorEntity = NULL
SWEP.DoorCheckInterval = 0.1
SWEP.DoorDistance = 150

SWEP.DoorEntityClasses = {
    ["prop_door_rotating"] = true,
    ["func_door"] = true,
    ["func_door_rotating"] = true,
}

SWEP.LastGroundTime = CurTime()
SWEP.LandedTime = CurTime()
SWEP.WasGrounded = true
SWEP.JumpStartTime = 0
SWEP.JumpDuration = 0.3
SWEP.JumpHandOffset = 0

SWEP.LastRunCheck = 0
SWEP.LastRunState = false
SWEP.HudSwayTime = 0
SWEP.HudSwayAmount = 2
SWEP.HudSwaySpeed = 2


function GetWKSkinMaterial(fileName)
    local skinID = GetConVar("whiteknuckle_skin"):GetInt()
    local pathPrefix = "whiteknuckle/"
    
    if skinID == 1 then
        pathPrefix = "whiteknuckle/SKINS_paws/"
    elseif skinID == 2 then
        pathPrefix = "whiteknuckle/SKINS_miku/"
    elseif skinID == 3 then
        pathPrefix = "whiteknuckle/SKINS_DDMA/"
    elseif skinID == 4 then
        pathPrefix = "whiteknuckle/SKINS_StockHands/"
    elseif skinID == 5 then
        pathPrefix = "whiteknuckle/SKINS_Winter/"
    elseif skinID == 6 then
        pathPrefix = "whiteknuckle/SKINS_Slugcat/"
    elseif skinID == 7 then
        pathPrefix = "whiteknuckle/SKINS_SmolBean/"
    elseif skinID == 8 then
        pathPrefix = "whiteknuckle/SKINS_text/"
    end
    
    local fullPath = pathPrefix .. fileName
    if not WK_MaterialCache[fullPath] then
        WK_MaterialCache[fullPath] = Material(fullPath, "noclamp nocull")
    end
    
    return WK_MaterialCache[fullPath]
end

function SWEP:HandOffset(stamina)
    if stamina >= self.StaminaShakeThreshold then
        return Vector(0, 0, 0)
    end

    local intensity = 1 - (stamina / self.StaminaShakeThreshold)
    local maxMagnitude = 4
    local shakeMagnitude = maxMagnitude * intensity

    local shakeDirection = Vector(math.Rand(-1, 1), math.Rand(-1, 1), math.Rand(-1, 1))
    shakeDirection:Normalize()
    local final = shakeDirection * shakeMagnitude
    return final
end

function SWEP:IsRunning()
    local ply = self:GetOwner()
    if not IsValid(ply) then return false end
    
    local isOnGround = self:IsGrounded()
    if not isOnGround then return false end
    
    local vel = ply:GetVelocity()
    local horizontalSpeed = Vector(vel.x, vel.y, 0):Length()
    
    local runSpeedThreshold = 270
    
    local isMoving = ply:KeyDown(IN_FORWARD) or ply:KeyDown(IN_BACK) or 
                     ply:KeyDown(IN_MOVELEFT) or ply:KeyDown(IN_MOVERIGHT)
    
    local isSprinting = ply:KeyDown(IN_SPEED)
    
    return horizontalSpeed > runSpeedThreshold and (isMoving or isSprinting)
end

function SWEP:IsRunningCached()
    if CurTime() - self.LastRunCheck < 0.1 then
        return self.LastRunState
    end
    
    self.LastRunCheck = CurTime()
    self.LastRunState = self:IsRunning()
    return self.LastRunState
end

function SWEP:IsPlayerSitting()
    local ply = self:GetOwner()
    if not IsValid(ply) then return false end
    
    if ply.GetPose then
        local pose = ply:GetPose()
        return pose == "sitting" or pose == "sit"
    end
    
    if ply:Crouching() then
        return true
    end
    
    local vehicle = ply:GetVehicle()
    if IsValid(vehicle) then
        return true
    end
    
    return false
end

function SWEP:CheckLookingAtDoor()
    if CurTime() - self.LastDoorCheck < self.DoorCheckInterval then
        return
    end
    
    self.LastDoorCheck = CurTime()
    
    self.IsLookingAtDoor = false
    self.LookingAtDoorEntity = NULL
    
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    
    local eyePos = ply:EyePos()
    local eyeAng = ply:EyeAngles()
    local forward = eyeAng:Forward()
    
    local trace = util.TraceLine({
        start = eyePos,
        endpos = eyePos + forward * self.DoorDistance,
        filter = ply,
        mask = MASK_SOLID
    })
    
    if trace.Hit and IsValid(trace.Entity) then
        local ent = trace.Entity
        local class = ent:GetClass()
        
        if self.DoorEntityClasses[class] then
            self.IsLookingAtDoor = true
            self.LookingAtDoorEntity = ent
        else
            local parent = ent:GetParent()
            if IsValid(parent) then
                local parentClass = parent:GetClass()
                if self.DoorEntityClasses[parentClass] then
                    self.IsLookingAtDoor = true
                    self.LookingAtDoorEntity = parent
                end
            end
        end
    end
end

function SWEP:Think()
    local ply = self:GetOwner()
    if not IsValid(ply) then return end
    
    local isGrounded = self:IsGrounded()
    if isGrounded then
        if not self.WasGrounded then
            self.LandedTime = CurTime()
        end
        self.LastGroundTime = CurTime()
    end

    self.WasGrounded = isGrounded
    
    self.HudSwayTime = self.HudSwayTime + FrameTime() * self.HudSwaySpeed
    self:CheckLookingAtDoor()
    
    if self.JumpStartTime > 0 then
        local timeSinceJump = CurTime() - self.JumpStartTime
        
        if timeSinceJump < self.JumpDuration then
            local progress = timeSinceJump / self.JumpDuration
            self.JumpHandOffset = math.sin(progress * math.pi) * 50
        else
            self.JumpStartTime = 0
            self.JumpHandOffset = 0
        end
    end
    
    if ply:KeyPressed(IN_JUMP) and isGrounded then
        self.JumpStartTime = CurTime()
        self.JumpHandOffset = 0
    end
    
    if self.JumpStartTime > 0 and isGrounded and (CurTime() - self.JumpStartTime) > 0.1 then
        local timeSinceJump = CurTime() - self.JumpStartTime
        if timeSinceJump < self.JumpDuration then
            self.JumpDuration = timeSinceJump + 0.1
        end
    end

    local isRunning = self:IsRunningCached()
    if isRunning then
        local deltaTime = FrameTime()
        local runSpeedCvar = GetConVar("whiteknuckle_run_speed")
        local runSpeed = runSpeedCvar and runSpeedCvar:GetFloat() or 4.0
        
        self.RunAnimationTime = (self.RunAnimationTime or 0) + deltaTime * (runSpeed * 0.5)
        
        local leftPhase = self.RunAnimationTime % (2 * math.pi)
        local rightPhase = (self.RunAnimationTime + math.pi) % (2 * math.pi)
        
        local ampXCvar = GetConVar("whiteknuckle_run_arc_horizontal")
        local ampYCvar = GetConVar("whiteknuckle_run_arc_vertical")
        local ampX = ampXCvar and ampXCvar:GetFloat() or 80
        local ampY = (ampYCvar and ampYCvar:GetFloat() or 40) + 120
        
        local leftCycle = (math.sin(leftPhase) + 1) / 2
        local rightCycle = (math.sin(rightPhase) + 1) / 2
        
        self.RunArcOffsetLeftX = leftCycle * ampX
        self.RunArcOffsetLeftY = leftCycle * ampY
        
        self.RunArcOffsetRightX = -rightCycle * ampX
        self.RunArcOffsetRightY = rightCycle * ampY
        
        self.RunVerticalOffsetLeft = 0
        self.RunVerticalOffsetRight = 0
        self.RunHorizontalOffsetLeft = 0
        self.RunHorizontalOffsetRight = 0
        
        self.RunRotationLeft = leftCycle * 15
        self.RunRotationRight = -rightCycle * 15
        
    else
        if self.RunAnimationTime then
            self.RunAnimationTime = math.Approach(self.RunAnimationTime, 0, FrameTime() * 15)
            self.RunVerticalOffsetLeft = math.Approach(self.RunVerticalOffsetLeft or 0, 0, FrameTime() * 80)
            self.RunVerticalOffsetRight = math.Approach(self.RunVerticalOffsetRight or 0, 0, FrameTime() * 80)
            self.RunArcOffsetLeftX = math.Approach(self.RunArcOffsetLeftX or 0, 0, FrameTime() * 80)
            self.RunArcOffsetLeftY = math.Approach(self.RunArcOffsetLeftY or 0, 0, FrameTime() * 80)
            self.RunArcOffsetRightX = math.Approach(self.RunArcOffsetRightX or 0, 0, FrameTime() * 80)
            self.RunArcOffsetRightY = math.Approach(self.RunArcOffsetRightY or 0, 0, FrameTime() * 80)
            self.RunHorizontalOffsetLeft = math.Approach(self.RunHorizontalOffsetLeft or 0, 0, FrameTime() * 80)
            self.RunHorizontalOffsetRight = math.Approach(self.RunHorizontalOffsetRight or 0, 0, FrameTime() * 80)
            
            self.RunRotationLeft = math.Approach(self.RunRotationLeft or 0, 0, FrameTime() * 80)
            self.RunRotationRight = math.Approach(self.RunRotationRight or 0, 0, FrameTime() * 80)
        end
    end
end

function SWEP:DrawHUD()
    if LocalPlayer():ShouldDrawLocalPlayer() then return end
    local scrW, scrH = ScrW(), ScrH()
    
    local leftHandPos = scrW * 0.30
    local rightHandPos = scrW * 0.70
    local baseHandY = scrH
    
    local baseHandYOffset = 0
    local isRunning = self:IsRunningCached()
    local isSitting = self:IsPlayerSitting()
    
    if isRunning then
        baseHandYOffset = 150
    end
    
    local leftHandY = baseHandY + baseHandYOffset - self.JumpHandOffset
    local rightHandY = baseHandY + baseHandYOffset - self.JumpHandOffset
    
    local leftHandX = leftHandPos
    local rightHandX = rightHandPos
    
    if isRunning then
        if self.RunArcOffsetLeftX then
            leftHandX = leftHandPos + (self.RunArcOffsetLeftX or 0)
            leftHandY = leftHandY + (self.RunArcOffsetLeftY or 0) + (self.RunVerticalOffsetLeft or 0)
            
            rightHandX = rightHandPos + (self.RunArcOffsetRightX or 0)
            rightHandY = rightHandY + (self.RunArcOffsetRightY or 0) + (self.RunVerticalOffsetRight or 0)
        end
    end
    
    local handSize = 512

    local staminaLeft = self:GetStaminaLeft()
    local staminaRight = self:GetStaminaRight()
    local maxStamina = self.GetMaxStamina and self:GetMaxStamina() or 100
    local leftColor = Color(255, 255 * (staminaLeft / maxStamina), 255 * (staminaLeft / maxStamina))
    local rightColor = Color(255, 255 * (staminaRight / maxStamina), 255 * (staminaRight / maxStamina))

    local leftShake = self:HandOffset(staminaLeft)
    local rightShake = self:HandOffset(staminaRight)

    local ply = LocalPlayer()
    local vel = ply:GetVelocity()
    local speed = Vector(vel.x, vel.y, 0):Length()
    local swayIntensity = math.min(speed / 320, 1)

    local swayX, swayY = 0, 0
    if swayIntensity > 0.1 then
        local swaySpeedCvar = GetConVar("whiteknuckle_sway_speed")
        local swayAmountCvar = GetConVar("whiteknuckle_sway_amount")
        local time = CurTime() * (swaySpeedCvar and swaySpeedCvar:GetFloat() or 5)
        swayX = math.sin(time) * (swayAmountCvar and swayAmountCvar:GetFloat() or 25) * swayIntensity
        swayY = math.abs(math.cos(time)) * (swayAmountCvar and swayAmountCvar:GetFloat() or 25) * swayIntensity
    end

    local airSwayY = 0
    local airSwayX = 0

    if not self:IsGrounded() then
        local timeInAir = CurTime() - self.LastGroundTime
        local swayAmount = 10
        local swaySpeed = 15
        airSwayY = math.sin(timeInAir * swaySpeed) * swayAmount
        airSwayX = math.cos(timeInAir * swaySpeed) * swayAmount * 0.5
    end

    leftHandX = leftHandX + leftShake.x + swayX + airSwayX
    rightHandX = rightHandX + rightShake.x - swayX - airSwayX
    leftHandY = leftHandY + leftShake.y - swayY - airSwayY
    rightHandY = rightHandY + rightShake.y - swayY - airSwayY

    local microSwayAmount = 2
    leftHandX = leftHandX + math.sin(CurTime() * 2) * microSwayAmount
    rightHandX = rightHandX + math.cos(CurTime() * 2) * microSwayAmount
    leftHandY = leftHandY + math.sin(CurTime() * 2) * microSwayAmount
    rightHandY = rightHandY + math.cos(CurTime() * 2) * microSwayAmount
    
    local rotationLeft = 0
    local rotationRight = 0
    if isRunning then
        if self.RunHorizontalOffsetLeft then
            leftHandX = leftHandX + (self.RunHorizontalOffsetLeft or 0)
            rightHandX = rightHandX + (self.RunHorizontalOffsetRight or 0)
            rotationLeft = (self.RunRotationLeft or 0)
            rotationRight = (self.RunRotationRight or 0)
        end
        
        leftHandX = leftHandX - 70 * 0.7
        rightHandX = rightHandX - 70
    end

    
    if not self:GetLeftGrip() then
        if not self:IsLeftHandEmpty() then
            surface.SetMaterial(self:GetLeftHandItem().Sprite or GetWKSkinMaterial("handopen_left.png"))
        else
            if LocalPlayer():KeyDown(IN_ATTACK) then
                surface.SetMaterial(GetWKSkinMaterial("handuse_left.png"))
            elseif isRunning then
                surface.SetMaterial(GetWKSkinMaterial("handrun_left.png"))
            elseif isSitting then
                surface.SetMaterial(GetWKSkinMaterial("handsit_left.png"))
            else
                surface.SetMaterial(GetWKSkinMaterial("handopen_left.png"))
            end
        end

        surface.SetDrawColor(leftColor)
        
        if isRunning and rotationLeft ~= 0 then
            surface.DrawTexturedRectRotated(leftHandX, leftHandY - handSize * 0.4, handSize, handSize, rotationLeft)
        else
            surface.DrawTexturedRect(leftHandX - handSize / 2, leftHandY - handSize * 0.8, handSize, handSize)
        end
    else
        cam.Start3D()
            cam.IgnoreZ(true)
            render.SetMaterial(GetWKSkinMaterial("handclosed_left.png"))
            render.DrawSprite(self:GetLeftGripPosition() + (leftShake * 0.5), 28, 28, leftColor)
        cam.End3D()
    end

    
    if not self:GetRightGrip() then
        if not self:IsRightHandEmpty() then
            surface.SetMaterial(self:GetRightHandItem().Sprite or GetWKSkinMaterial("handopen_right.png"))
        else
            if LocalPlayer():KeyDown(IN_ATTACK2) then
                surface.SetMaterial(GetWKSkinMaterial("handuse_right.png"))
            elseif isRunning then
                surface.SetMaterial(GetWKSkinMaterial("handrun_right.png"))
            elseif isSitting then
                surface.SetMaterial(GetWKSkinMaterial("handsit_right.png"))
            else
                surface.SetMaterial(GetWKSkinMaterial("handopen_right.png"))
            end
        end

        surface.SetDrawColor(rightColor)
        
        if isRunning and rotationRight ~= 0 then
            surface.DrawTexturedRectRotated(rightHandX, rightHandY - handSize * 0.4, handSize, handSize, rotationRight)
        else
            surface.DrawTexturedRect(rightHandX - handSize / 2, rightHandY - handSize * 0.8, handSize, handSize)
        end
    else
        cam.Start3D()
            cam.IgnoreZ(true)
            render.SetMaterial(GetWKSkinMaterial("handclosed_right.png"))
            render.DrawSprite(self:GetRightGripPosition() + (rightShake * 0.5), 28, 28, rightColor)
        cam.End3D()
    end

    self:DrawHandCrosshair()
end

function SWEP:DrawHandCrosshair()
    local scrW = ScrW()
    local scrH = ScrH() * 0.52
    local handSize = 64
    local leftHandPos = ScrW() * 0.5 - (handSize * 0.6)
    local rightHandPos = ScrW() * 0.5 + (handSize * 0.6)
    
    local swayOffset = math.sin(self.HudSwayTime) * self.HudSwayAmount
    local swayOffset2 = math.cos(self.HudSwayTime * 1.3) * (self.HudSwayAmount * 0.7)

    surface.SetDrawColor(255, 255, 255, 255)
    surface.SetMaterial(aimSprite)
    local aimSize = 6
    surface.DrawTexturedRect(ScrW() * 0.5 - aimSize/2, ScrH() * 0.5 - aimSize/2, aimSize, aimSize)

    local staminaLeft = self:GetStaminaLeft()
    local staminaRight = self:GetStaminaRight()
    local maxStamina = self.GetMaxStamina and self:GetMaxStamina() or 100
    local leftColor = Color(255, 255 * (staminaLeft / maxStamina), 255 * (staminaLeft / maxStamina))
    local rightColor = Color(255, 255 * (staminaRight / maxStamina), 255 * (staminaRight / maxStamina))

    local handDrawnLeft = false
    local handDrawnRight = false

    local grabbable = self:FindGrabbable()
    local baseHudY = scrH - handSize * 0.8
    
    if self:GetLeftGrip() then
        surface.SetMaterial(GetWKSkinMaterial("handhud_close_left.png"))
        surface.SetDrawColor(leftColor)
        surface.DrawTexturedRect(leftHandPos - handSize / 2 + swayOffset, baseHudY + swayOffset2, handSize, handSize)
        handDrawnLeft = true
    end

    if self:GetRightGrip() then
        surface.SetMaterial(GetWKSkinMaterial("handhud_close_right.png"))
        surface.SetDrawColor(rightColor)
        surface.DrawTexturedRect(rightHandPos - handSize / 2 - swayOffset, baseHudY - swayOffset2, handSize, handSize)
        handDrawnRight = true
    end

    if not handDrawnLeft and not self:GetLeftGrip() and grabbable then
        local leftHandMaterial = GetWKSkinMaterial("handhud_open_left.png")
        if self.IsLookingAtDoor and not self:GetInventoryOpened() then
            leftHandMaterial = GetWKSkinMaterial("handhud_use_left.png")
        end
        
        surface.SetMaterial(leftHandMaterial)
        surface.SetDrawColor(leftColor)
        surface.DrawTexturedRect(leftHandPos - handSize / 2 + swayOffset * 0.7, baseHudY + swayOffset2 * 0.7, handSize, handSize)
    end

    if not handDrawnRight and not self:GetRightGrip() and grabbable then
        local rightHandMaterial = GetWKSkinMaterial("handhud_open_right.png")
        if self.IsLookingAtDoor and not self:GetInventoryOpened() then
            rightHandMaterial = GetWKSkinMaterial("handhud_use_right.png")
        end
        
        surface.SetMaterial(rightHandMaterial)
        surface.SetDrawColor(rightColor)
        surface.DrawTexturedRect(rightHandPos - handSize / 2 - swayOffset * 0.7, baseHudY - swayOffset2 * 0.7, handSize, handSize)
    end
end

hook.Add("HUDPaint", "WhiteKnuckleDebug", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end

    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) or wep:GetClass() ~= "white_knuckle" then return end

    if GetConVar("whiteknuckle_debug"):GetBool() then
        if wep.IsRunning and wep:IsRunning() then
            draw.DrawText("RUNNING: YES", "DebugFixed", 10, 10, Color(0, 255, 0), TEXT_ALIGN_LEFT)
        else
            draw.DrawText("RUNNING: NO", "DebugFixed", 10, 10, Color(255, 0, 0), TEXT_ALIGN_LEFT)
        end
        
        if wep.IsPlayerSitting and wep:IsPlayerSitting() then
            draw.DrawText("SITTING: YES", "DebugFixed", 10, 30, Color(0, 200, 255), TEXT_ALIGN_LEFT)
        else
            draw.DrawText("SITTING: NO", "DebugFixed", 10, 30, Color(255, 100, 0), TEXT_ALIGN_LEFT)
        end
        
        draw.DrawText("Speed: " .. math.Round(ply:GetVelocity():Length()), "DebugFixed", 10, 50, Color(255, 255, 0), TEXT_ALIGN_LEFT)
        draw.DrawText("HudSwayTime: " .. string.format("%.2f", wep.HudSwayTime or 0), "DebugFixed", 10, 70, Color(200, 200, 255), TEXT_ALIGN_LEFT)
    end
end)

surface.CreateFont("DebugFixed", {
    font = "Consolas",
    size = 16,
    weight = 500,
    antialias = true,
})


hook.Add("PopulateToolMenu", "WhiteKnuckle_AddToolMenu", function()
    
    spawnmenu.AddToolMenuOption("Options", "White Knuckle", "WhiteKnuckleSkins", "Skins", "", "", function(panel)
        panel:ClearControls()
        
        
        local logo = vgui.Create("DImage", panel)
        logo:SetMaterial(Material("whiteknuckle/logo_skins1.png", "noclamp smooth"))
        logo:Dock(TOP)
        logo:DockMargin(0, 0, 0, 10)
        logo:SetTall(145)
        
        panel:Help("Available skins: You can suggest your own skins in the mod discussions!")

        local skins = {
            { name = "Standard Skin", id = 0, img = "whiteknuckle/handopen_left.png" },
            { name = "Paws Skin",     id = 1, img = "whiteknuckle/SKINS_paws/handopen_left.png" },
            { name = "Miku Skin",     id = 2, img = "whiteknuckle/SKINS_miku/handopen_left.png" },
            { name = "DDMA Skin",     id = 3, img = "whiteknuckle/SKINS_DDMA/handopen_left.png" },
            { name = "Stock Hands",   id = 4, img = "whiteknuckle/SKINS_StockHands/handopen_left.png" },
            { name = "Winter Skin",   id = 5, img = "whiteknuckle/SKINS_Winter/handopen_left.png" },
            { name = "Slugcat Skin",  id = 6, img = "whiteknuckle/SKINS_Slugcat/handopen_left.png" },
            { name = "Smol Bean Skin",id = 7, img = "whiteknuckle/SKINS_SmolBean/handopen_left.png" },
            { name = "Text Skin",     id = 8, img = "whiteknuckle/SKINS_text/handopen_left.png" }
        }

        for _, skinData in ipairs(skins) do
            local bg = vgui.Create("DPanel", panel)
            bg:Dock(TOP)
            bg:DockMargin(5, 5, 5, 5)
            bg:SetTall(64)
            bg.Paint = function(self, w, h)
                draw.RoundedBox(4, 0, 0, w, h, Color(12, 12, 12, 255))
            end

            local img = vgui.Create("DImage", bg)
            img:Dock(LEFT)
            img:DockMargin(5, 5, 5, 5)
            img:SetWide(54)
            local mat = Material(skinData.img, "noclamp smooth")
            img:SetMaterial(mat)

            local cb = vgui.Create("DCheckBox", bg)
            cb:Dock(RIGHT)
            cb:DockMargin(0, 24, 15, 24)
            
            cb.Think = function(self)
                local isChecked = (GetConVar("whiteknuckle_skin"):GetInt() == skinData.id)
                if self:GetChecked() ~= isChecked then
                    self:SetValue(isChecked)
                end
            end
            
            cb.OnChange = function(self, bVal)
                if bVal then
                    RunConsoleCommand("whiteknuckle_skin", tostring(skinData.id))
                elseif GetConVar("whiteknuckle_skin"):GetInt() == skinData.id then
                    RunConsoleCommand("whiteknuckle_skin", "0")
                end
            end

            local lbl = vgui.Create("DLabel", bg)
            lbl:Dock(FILL)
            lbl:DockMargin(15, 0, 0, 0)
            lbl:SetText(skinData.name)
            lbl:SetFont("DermaDefaultBold")
            lbl:SetTextColor(Color(255, 255, 255))
            lbl:SetContentAlignment(4)
        end
    end)

    
    spawnmenu.AddToolMenuOption("Options", "White Knuckle", "WhiteKnuckleOptionsPanel", "Server Settings", "", "", function(panel)
        panel:Clear()

        local logo = vgui.Create("DImage", panel)
        logo:SetMaterial(Material("whiteknuckle/logo_settings1.png", "noclamp smooth"))
        logo:Dock(TOP)
        logo:DockMargin(0, 0, 0, 10)
        logo:SetTall(145)

        local defaultConvars = {
            ["whiteknuckle_enable_prop_grab"] = 1,
            ["whiteknuckle_grab_distance"] = 125,
            ["whiteknuckle_grab_hull_size"] = 8,
            ["whiteknuckle_center_distance"] = 80,
            ["whiteknuckle_hang_distance"] = 125,
            ["whiteknuckle_swing_acceleration"] = 175,
            ["whiteknuckle_pull_force"] = 1.5,
            ["whiteknuckle_center_pull_force"] = 1000,
            ["whiteknuckle_swing_drag"] = 1,
            ["whiteknuckle_vertical_swing_mult"] = 7,
            ["whiteknuckle_horizontal_swing_mult"] = 1.5,
            ["whiteknuckle_jump_force"] = 325,
            ["whiteknuckle_prop_pull_force"] = 500,
            ["whiteknuckle_max_swing_speed"] = 400,
            ["whiteknuckle_max_stamina"] = 100,
            ["whiteknuckle_stamina_regen"] = 1,
            ["whiteknuckle_jump_stamina_cost"] = 10,
            ["whiteknuckle_stamina_drain"] = 1,
            ["whiteknuckle_sway_amount"] = 25,
            ["whiteknuckle_sway_speed"] = 5,
            ["whiteknuckle_jump_sound_enabled"] = 1,
        }

        panel:Help("Presets")
        local resetButton = panel:Button("Reset to Default")
        resetButton.DoClick = function()
            for convar, value in pairs(defaultConvars) do
                RunConsoleCommand(convar, tostring(value))
            end
            surface.PlaySound("ui/buttonrollover.wav")
        end

        panel:Help("Components")
        panel:CheckBox("Enable Prop Pulling", "whiteknuckle_enable_prop_grab")

        panel:Help("Grip & Range")
        panel:NumSlider("Grab Distance", "whiteknuckle_grab_distance", 50, 500, 0)
        panel:NumSlider("Grab Aim Forgiveness", "whiteknuckle_grab_hull_size", 1, 32, 0)
        panel:NumSlider("Idle Hang Distance", "whiteknuckle_center_distance", 10, 200, 0)

        panel:Help("Swinging Physics")
        panel:NumSlider("Max Arm Length", "whiteknuckle_hang_distance", 50, 500, 0)
        panel:NumSlider("Swing Acceleration", "whiteknuckle_swing_acceleration", 50, 1000, 0)
        panel:NumSlider("Rope Pull Force", "whiteknuckle_pull_force", 0.1, 10, 1)
        panel:NumSlider("Idle Center Pull Force", "whiteknuckle_center_pull_force", 100, 5000, 0)
        panel:NumSlider("Swing Drag", "whiteknuckle_swing_drag", 0, 5, 1)
        panel:NumSlider("Vertical Swing Multiplier", "whiteknuckle_vertical_swing_mult", 0.1, 20, 1)
        panel:NumSlider("Horizontal Swing Multiplier", "whiteknuckle_horizontal_swing_mult", 0.1, 20, 1)
        panel:NumSlider("Jump Force", "whiteknuckle_jump_force", 50, 1000, 0)
        panel:NumSlider("Prop Pull Force", "whiteknuckle_prop_pull_force", 100, 5000, 0)
        panel:NumSlider("Max Swing Speed", "whiteknuckle_max_swing_speed", 0, 1000, 0)

        panel:Help("Stamina")
        panel:NumSlider("Max Stamina", "whiteknuckle_max_stamina", 10, 1000, 0)
        panel:NumSlider("Stamina Regen", "whiteknuckle_stamina_regen", 0, 50, 1)
        panel:NumSlider("Jump Stamina Cost", "whiteknuckle_jump_stamina_cost", 0, 100, 0)
        panel:NumSlider("Stamina Drain", "whiteknuckle_stamina_drain", 0, 50, 1)

        panel:Help("Sounds")
        panel:CheckBox("Enable Jump Sounds", "whiteknuckle_jump_sound_enabled")
    end)
    
    
    spawnmenu.AddToolMenuOption("Options", "White Knuckle", "WhiteKnucklePerksPanel", "Perk Selection", "", "", function(panel)
        panel:Clear()

        local logo = vgui.Create("DImage", panel)
        logo:SetMaterial(Material("whiteknuckle/logo_perks1.png", "noclamp smooth"))
        logo:Dock(TOP)
        logo:DockMargin(0, 0, 0, 10)
        logo:SetTall(145)

        panel:Help("Perk Selection")
        panel:Help("Activate perks by checking the boxes. Conflicting perks cannot be active at the same time.")

        for _, perkName in ipairs(WhiteKnuckle.Perks.List) do
            local perkContainer = vgui.Create("DPanel", panel)
            perkContainer:Dock(TOP)
            perkContainer:DockMargin(0, 0, 0, 8)
            perkContainer:SetTall(110)
            perkContainer.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Color(0, 0, 0, 255)) end

            local namePanel = vgui.Create("DPanel", perkContainer)
            namePanel:Dock(TOP)
            namePanel:SetTall(34)
            namePanel:DockMargin(0, 0, 0, 2)
            namePanel.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Color(30, 30, 30, 255)) end

            local checkbox = vgui.Create("DCheckBox", namePanel)
            checkbox:SetPos(10, 9)
            checkbox:SetChecked(WhiteKnuckle.Perks.GetLocalState(perkName))

            local nameLabel = vgui.Create("DLabel", namePanel)
            nameLabel:SetPos(35, 9)
            nameLabel:SetText(perkName)
            nameLabel:SetTextColor(Color(255, 255, 255))
            nameLabel:SizeToContents()

            local iconPath = WhiteKnuckle.Perks.IconPaths[perkName]
            local iconSize = 32
            local iconPanel = vgui.Create("DImage", namePanel)
            iconPanel:SetSize(iconSize, iconSize)
            if iconPath then
                iconPanel:SetMaterial(Material(iconPath, "noclamp smooth"))
            end

            namePanel.OnSizeChanged = function(self, w, h)
                iconPanel:SetPos(w - iconSize - 10, 1)
            end

            local descPanel = vgui.Create("DPanel", perkContainer)
            descPanel:Dock(FILL)
            descPanel.Paint = function(self, w, h) draw.RoundedBox(0, 0, 0, w, h, Color(20, 20, 20, 255)) end

            local englishDescLabel = vgui.Create("DLabel", descPanel)
            englishDescLabel:Dock(FILL)
            englishDescLabel:DockMargin(10, 8, 10, 8)
            englishDescLabel:SetText(WhiteKnuckle.Perks.GetDescription(perkName))
            englishDescLabel:SetTextColor(Color(255, 255, 255))
            englishDescLabel:SetWrap(true)

            if WhiteKnuckle.Perks.IsImplemented(perkName) then
                checkbox.Think = function(self)
                    local state = WhiteKnuckle.Perks.GetLocalState(perkName)
                    if self:GetChecked() ~= state then
                        self:SetValue(state)
                    end
                end

                checkbox.OnChange = function(self, val)
                    WhiteKnuckle.Perks.RequestToggle(perkName, val)
                end
            else
                checkbox:SetEnabled(false)
            end

            panel:AddItem(perkContainer)
        end
    end)

    
    spawnmenu.AddToolMenuOption("Options", "White Knuckle", "WhiteKnuckleTimerPanel", "Knuckle Timer", "", "", function(panel)
        panel:Clear()

        local logo = vgui.Create("DImage", panel)
        logo:SetMaterial(Material("whiteknuckle/logo_Timer1.png", "noclamp smooth"))
        logo:Dock(TOP)
        logo:DockMargin(0, 0, 0, 10)
        logo:SetTall(145)

        panel:Help("Timer Settings")
        panel:CheckBox("Enable Timer", "whiteknuckle_timer_enabled")
        panel:CheckBox("Enable Challenge Coin", "whiteknuckle_challenge_coin_enabled")

        panel:Help("Challenge Coin Times")
        panel:Help("Set the time in seconds for each coin. The coin will be shown until its time is reached.")

              local function CreateCoinRow(parent, coinName, convarName, imagePath)
            local row = vgui.Create("DPanel", parent)
            row:Dock(TOP)
            row:DockMargin(5, 5, 5, 5)
            row:SetTall(48)
            row.Paint = function(self, w, h)
                draw.RoundedBox(4, 0, 0, w, h, Color(20, 20, 20, 255))
            end

            local img = vgui.Create("DImage", row)
            img:Dock(LEFT)
            img:DockMargin(8, 4, 8, 4)
            img:SetWide(40)
            local mat = Material(imagePath, "noclamp smooth")
            if mat then
                img:SetMaterial(mat)
            end

            local label = vgui.Create("DLabel", row)
            label:Dock(LEFT)
            label:DockMargin(8, 0, 0, 0)
            label:SetText(coinName)
            label:SetFont("DermaDefaultBold")
            label:SetTextColor(Color(255, 255, 255))
            label:SetContentAlignment(4)
            
            label:SetWide(70)

            local timeLabel = vgui.Create("DLabel", row)
            timeLabel:Dock(RIGHT)
            timeLabel:DockMargin(0, 0, 8, 0)
            timeLabel:SetWide(60)
            timeLabel:SetFont("DermaDefault")
            timeLabel:SetTextColor(Color(200, 200, 200))
            timeLabel:SetContentAlignment(4)
            
            local slider = vgui.Create("DNumSlider", row)
            slider:Dock(RIGHT)
            slider:DockMargin(0, 4, 8, 4)
            slider:SetWide(180)  
            slider:SetMin(0)
            slider:SetMax(3600)
            slider:SetDecimals(0)
            slider:SetText("")
            slider:SetConVar(convarName)
            
            slider.Think = function(self)
                local val = GetConVar(convarName):GetInt()
                local minutes = math.floor(val / 60)
                local seconds = val % 60
                timeLabel:SetText(string.format("%d:%02d", minutes, seconds))
            end
        end

        local coinConfigs = {
            {name = "Broken", convar = "whiteknuckle_challenge_coin_broken", image = "Timer/Challenge_Coin_Broken.png"},
            {name = "Bronze", convar = "whiteknuckle_challenge_coin_bronze", image = "Timer/Challenge_Coin_Bronze.png"},
            {name = "Silver", convar = "whiteknuckle_challenge_coin_silver", image = "Timer/Challenge_Coin_Silver.png"},
            {name = "Gold", convar = "whiteknuckle_challenge_coin_gold", image = "Timer/Challenge_Coin_Gold.png"},
            {name = "Platinum", convar = "whiteknuckle_challenge_coin_platinum", image = "Timer/Challenge_Coin_Platinum.png"},
        }

        for _, config in ipairs(coinConfigs) do
            CreateCoinRow(panel, config.name, config.convar, config.image)
        end

        panel:Help("")
        panel:Help("Timer starts automatically when you spawn.")
        panel:Help("Coin order: Broken → Bronze → Silver → Gold → Platinum")
        panel:Help("The coin with the highest time requirement is shown first.")
    end)
end)

hook.Add("Think", "WhiteKnuckleUpdateAnimationSettings", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) or wep:GetClass() ~= "white_knuckle" then return end
    
    wep.HudSwayAmount = GetConVar("whiteknuckle_hud_sway_amount"):GetFloat()
    wep.HudSwaySpeed = GetConVar("whiteknuckle_hud_sway_speed"):GetFloat()
    wep.JumpDuration = GetConVar("whiteknuckle_jump_duration"):GetFloat()
    wep.DoorCheckInterval = GetConVar("whiteknuckle_door_check_interval"):GetFloat()
    wep.DoorDistance = GetConVar("whiteknuckle_door_distance"):GetFloat()
end)

hook.Add("FinishMove", "WhiteKnuckleDetectSwingJump", function(ply, mv)
    if not IsValid(ply) or not ply:Alive() then return end
    local wep = ply:GetActiveWeapon()
    if not wep.IsWhiteKnuckle or wep.IsWhiteKnuckle ~= true then return end

    if ply:KeyPressed(IN_JUMP) and (wep:GetLeftGrip() or wep:GetRightGrip()) then
        wep.JumpStartTime = CurTime()
        wep.JumpHandOffset = 0
    end
end)

if CLIENT then
    local WepIcon = Material("whiteknuckle/roach-item.png", "mips smooth")
    
    function SWEP:DrawWeaponSelection(x, y, wide, tall, alpha)
        surface.SetDrawColor(255, 255, 255, alpha)
        surface.SetMaterial(WepIcon)
        
        local size = math.min(wide, tall) * 0.75
        surface.DrawTexturedRect(x + (wide - size) / 2, y + (tall - size) / 2, size, size)
    end
end


local timerStartTime = 0
local timerRunning = false
local timerDisplay = "00:00:00"
local timerMilliseconds = "00"

local CoinMaterialCache = {}

function GetCoinMaterial(coinType)
    local path = "Timer/Challenge_Coin_" .. coinType .. ".png"
    if not CoinMaterialCache[path] then
        CoinMaterialCache[path] = Material(path, "noclamp smooth")
    end
    return CoinMaterialCache[path]
end

function GetCoinTimes()
    return {
        Broken = GetConVar("whiteknuckle_challenge_coin_broken"):GetInt(),
        Bronze = GetConVar("whiteknuckle_challenge_coin_bronze"):GetInt(),
        Silver = GetConVar("whiteknuckle_challenge_coin_silver"):GetInt(),
        Gold = GetConVar("whiteknuckle_challenge_coin_gold"):GetInt(),
        Platinum = GetConVar("whiteknuckle_challenge_coin_platinum"):GetInt(),
    }
end

function GetCurrentCoin(elapsedSeconds)
    if not GetConVar("whiteknuckle_challenge_coin_enabled"):GetBool() then
        return nil
    end
    
    local times = GetCoinTimes()
    
    
    local sortedCoins = {}
    for name, time in pairs(times) do
        if time > 0 then
            table.insert(sortedCoins, {name = name, time = time})
        end
    end
    
    table.sort(sortedCoins, function(a, b) return a.time < b.time end)
    
    
    for _, coin in ipairs(sortedCoins) do
        if elapsedSeconds < coin.time then
            return coin.name
        end
    end
    
    
    if #sortedCoins > 0 then
        return sortedCoins[#sortedCoins].name
    end
    
    return nil
end

function StartTimer()
    timerStartTime = CurTime()
    timerRunning = true
end

function StopTimer()
    timerRunning = false
end

function ResetTimer()
    timerStartTime = 0
    timerRunning = false
    timerDisplay = "00:00:00"
    timerMilliseconds = "00"
end

function UpdateTimer()
    
    if not GetConVar("whiteknuckle_timer_enabled"):GetBool() then
        if timerRunning then
            ResetTimer()
        end
        return
    end
    
    
    if not timerRunning then
        StartTimer()
        return
    end
    
    
    if timerRunning then
        local elapsed = CurTime() - timerStartTime
        local hours = math.floor(elapsed / 3600)
        local minutes = math.floor((elapsed % 3600) / 60)
        local seconds = math.floor(elapsed % 60)
        local milliseconds = math.floor((elapsed % 1) * 100)
        
        if hours > 0 then
            timerDisplay = string.format("%02d:%02d:%02d", hours, minutes, seconds)
        else
            timerDisplay = string.format("%02d:%02d", minutes, seconds)
        end
        timerMilliseconds = string.format("%02d", milliseconds)
    end
end

hook.Add("HUDPaint", "WhiteKnuckleTimerPaint", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    
    if not GetConVar("whiteknuckle_timer_enabled"):GetBool() then return end
    
    UpdateTimer()
    
    local x = 40
    local y = 40
    local alpha = 178
    
    surface.SetFont("WKTimerFont")
    local text = timerDisplay .. ":" .. timerMilliseconds
    local textW, textH = surface.GetTextSize(text)
    
    draw.DrawText(text, "WKTimerFont", x, y, Color(195, 195, 195, alpha), TEXT_ALIGN_LEFT)
    
    local currentCoin = GetCurrentCoin(CurTime() - timerStartTime)
    if currentCoin then
        local coinMaterial = GetCoinMaterial(currentCoin)
        if coinMaterial then
            local coinSize = 101
            local coinX = x + (textW - coinSize) / 2
            local coinY = y + textH + 8
            
            surface.SetDrawColor(255, 255, 255, alpha)
            surface.SetMaterial(coinMaterial)
            surface.DrawTexturedRect(coinX, coinY, coinSize, coinSize)
        end
    end
end)


surface.CreateFont("WKTimerFont", {
    font = "Arial",
    size = 32,
    weight = 700,
    antialias = true,
})

hook.Add("PlayerSpawn", "WhiteKnuckleTimerReset", function(ply)
    if ply == LocalPlayer() then
        ResetTimer()
    end
end)

hook.Add("InitPostEntity", "WhiteKnuckleTimerInit", function()
    ResetTimer()
end)

WhiteKnuckle = WhiteKnuckle or {}
WhiteKnuckle.Timer = WhiteKnuckle.Timer or {}
WhiteKnuckle.Timer.GetCurrentTime = function()
    if not timerRunning then return "00:00:00:00" end
    return timerDisplay .. ":" .. timerMilliseconds
end
WhiteKnuckle.Timer.GetElapsedSeconds = function()
    if not timerRunning then return 0 end
    return CurTime() - timerStartTime
end
WhiteKnuckle.Timer.GetCurrentCoin = function()
    if not timerRunning then return nil end
    return GetCurrentCoin(CurTime() - timerStartTime)
end
WhiteKnuckle.Timer.Reset = ResetTimer
WhiteKnuckle.Timer.IsRunning = function()
    return timerRunning
end