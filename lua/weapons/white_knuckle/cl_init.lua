include("shared.lua")

CreateClientConVar("whiteknuckle_voice", "1", true, true, "Enables male / female voice. 0 for Male, 1 for Female")

local handOpenLeft = Material("whiteknuckle/handopen_left.png")
local handOpenRight = Material("whiteknuckle/handopen_right.png")
local handUseLeft = Material("whiteknuckle/handuse_left.png")
local handUseRight = Material("whiteknuckle/handuse_right.png")
local handHudClosedLeft = Material("whiteknuckle/handhud_close_left.png")
local handHudClosedRight = Material("whiteknuckle/handhud_close_right.png")
local handHudOpenLeft = Material("whiteknuckle/handhud_open_left.png")
local handHudOpenRight = Material("whiteknuckle/handhud_open_right.png")
local leftHandSprite = Material("whiteknuckle/handclosed_left.png")
local rightHandSprite = Material("whiteknuckle/handclosed_right.png")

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

SWEP.LastGroundTime = CurTime()
SWEP.LandedTime = CurTime()
SWEP.WasGrounded = true
function SWEP:Think()
    local isGrounded = self:IsGrounded()
    if isGrounded then
        if not self.WasGrounded then
            self.LandedTime = CurTime()
        end
        self.LastGroundTime = CurTime()
    end

    self.WasGrounded = isGrounded
end

function SWEP:DrawHUD()
    if LocalPlayer():ShouldDrawLocalPlayer() then return end
    local scrW, scrH = ScrW(), ScrH()
    local leftHandPos = scrW * 0.35
    local rightHandPos = scrW * 0.65
    local leftHandY = scrH
    local rightHandY = scrH
    local handSize = 512

    local staminaLeft = self:GetStaminaLeft()
    local staminaRight = self:GetStaminaRight()
    local leftColor = Color(255, 255 * (staminaLeft / GetConVar("whiteknuckle_max_stamina"):GetFloat()), 255 * (staminaLeft / GetConVar("whiteknuckle_max_stamina"):GetFloat()))
    local rightColor = Color(255, 255 * (staminaRight / GetConVar("whiteknuckle_max_stamina"):GetFloat()), 255 * (staminaRight / GetConVar("whiteknuckle_max_stamina"):GetFloat()))

    local leftShake = self:HandOffset(staminaLeft)
    local rightShake = self:HandOffset(staminaRight)

    local ply = LocalPlayer()
    local vel = ply:GetVelocity()
    local speed = Vector(vel.x, vel.y, 0):Length()
    local swayIntensity = math.min(speed / 320, 1)

    local swayX, swayY = 0, 0
    if swayIntensity > 0.1 then
        local time = CurTime() * GetConVar("whiteknuckle_sway_speed"):GetFloat()
        swayX = math.sin(time) * GetConVar("whiteknuckle_sway_amount"):GetFloat() * swayIntensity
        swayY = math.abs(math.cos(time)) * GetConVar("whiteknuckle_sway_amount"):GetFloat() * swayIntensity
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

    leftHandX = leftHandPos + leftShake.x + swayX + airSwayX
    rightHandX = rightHandPos + rightShake.x - swayX - airSwayX
    leftHandY = leftHandY + leftShake.y - swayY - airSwayY
    rightHandY = rightHandY + rightShake.y - swayY - airSwayY

    local swayAmount = 2
    leftHandX = leftHandX + math.sin(CurTime() * 2) * swayAmount
    rightHandX = rightHandX + math.cos(CurTime() * 2) * swayAmount
    leftHandY = leftHandY + math.sin(CurTime() * 2) * swayAmount
    rightHandY = rightHandY + math.cos(CurTime() * 2) * swayAmount

    if not self:GetLeftGrip() then
        if LocalPlayer():KeyDown(IN_ATTACK) then
            surface.SetMaterial(handUseLeft)
        else
            surface.SetMaterial(handOpenLeft)
        end

        surface.SetDrawColor(leftColor)
        surface.DrawTexturedRect(leftHandX - handSize / 2, leftHandY - handSize * 0.8, handSize, handSize)
    else
        cam.Start3D()
            cam.IgnoreZ(true)
            render.SetMaterial(leftHandSprite)
            render.DrawSprite(self:GetLeftGripPosition() + (leftShake * 0.5), 28, 28, leftColor)
        cam.End3D()
    end

    if not self:GetRightGrip() then
        if LocalPlayer():KeyDown(IN_ATTACK2) then
            surface.SetMaterial(handUseRight)
        else
            surface.SetMaterial(handOpenRight)
        end

        surface.SetDrawColor(rightColor)
        surface.DrawTexturedRect(rightHandX - handSize / 2, rightHandY - handSize * 0.8, handSize, handSize)
    else
        cam.Start3D()
            cam.IgnoreZ(true)
            render.SetMaterial(rightHandSprite)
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

    surface.SetDrawColor(0, 0, 0, 255)
    surface.DrawRect(ScrW() * 0.5, ScrH() * 0.5, 4, 4)

    local grabbable, hitPos, hitEntity = self:FindGrabbable()

    local staminaLeft = self:GetStaminaLeft()
    local staminaRight = self:GetStaminaRight()
    local leftColor = Color(255, 255 * (staminaLeft / GetConVar("whiteknuckle_max_stamina"):GetFloat()), 255 * (staminaLeft / GetConVar("whiteknuckle_max_stamina"):GetFloat()))
    local rightColor = Color(255, 255 * (staminaRight / GetConVar("whiteknuckle_max_stamina"):GetFloat()), 255 * (staminaRight / GetConVar("whiteknuckle_max_stamina"):GetFloat()))

    local handDrawnLeft = false
    local handDrawnRight = false

    // See what hands are holding. If it is, hold!
    if self:GetLeftGrip() then
        surface.SetMaterial(handHudClosedLeft)
        surface.SetDrawColor(leftColor)
        surface.DrawTexturedRect(leftHandPos - handSize / 2, scrH - handSize * 0.8, handSize, handSize)
        handDrawnLeft = true
    end

    if self:GetRightGrip() then
        surface.SetMaterial(handHudClosedRight)
        surface.SetDrawColor(rightColor)
        surface.DrawTexturedRect(rightHandPos - handSize / 2, scrH - handSize * 0.8, handSize, handSize)
        handDrawnRight = true
    end

    -- // If hands are available to grab and not holding anything, draw the open hands
    if not handDrawnLeft and not self:GetLeftGrip() and grabbable then
        surface.SetMaterial(handHudOpenLeft)
        surface.SetDrawColor(leftColor)
        surface.DrawTexturedRect(leftHandPos - handSize / 2, scrH - handSize * 0.8, handSize, handSize)
    end

    if not handDrawnRight and not self:GetRightGrip() and grabbable then
        surface.SetMaterial(handHudOpenRight)
        surface.SetDrawColor(rightColor)
        surface.DrawTexturedRect(rightHandPos - handSize / 2, scrH - handSize * 0.8, handSize, handSize)
    end
end

hook.Add("PopulateToolMenu", "WhiteKnuckle_AddToolMenu", function()
    spawnmenu.AddToolMenuOption("Options", "White Knuckle", "WhiteKnuckleOptionsPanel", "Server Settings", "", "", function(panel)
        panel:Clear()

        -- Table containing all the default convar values for the reset button.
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

    spawnmenu.AddToolMenuOption("Options", "White Knuckle", "WhiteKnuckleVoicePanel", "Client Settings", "", "", function(panel)
        panel:Clear()

        panel:Help("Visuals")
        panel:NumSlider("View Sway Amount", "whiteknuckle_sway_amount", 0, 100, 0)
        panel:NumSlider("View Sway Speed", "whiteknuckle_sway_speed", 0, 20, 1)
    end)
end)