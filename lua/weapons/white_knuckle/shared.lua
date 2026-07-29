WhiteKnuckle = WhiteKnuckle or {}
SWEP.PrintName                  = "White Knuckle"
SWEP.Author                     = "Stoneman, Sanych"
SWEP.Contact                    = "@Stoneman on Discord"
SWEP.Purpose                    = "Climb and swing with your hands. Watch your stamina! You can only hold on edges."
SWEP.Instructions               = "Credits to Dark Machine Games for the original game that inspired this."
SWEP.IconOverride               = "entities/white_knuckle.png"
SWEP.Category                   = "White Knuckle"
SWEP.Weight = 5
SWEP.AutoSwitchTo    = false
SWEP.AutoSwitchFrom    = false
SWEP.Spawnable                  = true
SWEP.AdminSpawnable             = false
SWEP.Slot             = 0
SWEP.SlotPos         = 4
SWEP.DrawAmmo         = false
SWEP.DrawCrosshair     = false
SWEP.ViewModel                  = "models/weapons/v_pistol.mdl"
SWEP.HoldType                   = "fist"
SWEP.WorldModel                 = ""

SWEP.Primary.ClipSize           = -1
SWEP.Primary.DefaultClip        = -1
SWEP.Primary.Automatic          = true
SWEP.Primary.Ammo               = "none"

SWEP.Secondary.ClipSize         = -1
SWEP.Secondary.DefaultClip      = -1
SWEP.Secondary.Automatic        = true
SWEP.Secondary.Ammo             = "none"

-- Physics
CreateConVar("whiteknuckle_enable_prop_grab", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Enable picking up props.", 0, 1)

-- Grip and Range
CreateConVar("whiteknuckle_grab_distance", "125", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "How far you can reach to grab a ledge.", 50, 500)
CreateConVar("whiteknuckle_center_distance", "80", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "The distance from a grip point where you will hang freely without being pulled in.", 10, 200)
CreateConVar("whiteknuckle_grab_hull_size", "8", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "How forgiving the aim is when grabbing. (Size of the trace hull).", 1, 32)

-- Swinging Physics
CreateConVar("whiteknuckle_hang_distance", "125", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "The maximum length of your 'arm' when hanging from a ledge.", 50, 500)
CreateConVar("whiteknuckle_swing_acceleration", "175", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "How quickly you gain momentum when swinging.", 50, 1000)
CreateConVar("whiteknuckle_pull_force", "1.5", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "The strength of the 'rope' pulling you back when you swing too far.", 0.1, 10)
CreateConVar("whiteknuckle_center_pull_force", "1000", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "How strongly you are pulled towards the center when idle.", 100, 5000)
CreateConVar("whiteknuckle_swing_drag", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "How much friction/drag is applied when swinging without input.", 0, 5)
CreateConVar("whiteknuckle_vertical_swing_mult", "7", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Multiplier for up/down swinging force.", 0.1, 20)
CreateConVar("whiteknuckle_horizontal_swing_mult", "1.5", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Multiplier for left/right swinging force.", 0.1, 20)
CreateConVar("whiteknuckle_jump_force", "325", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "The force of your jump when letting go of a ledge.", 50, 1000)
CreateConVar("whiteknuckle_prop_pull_force", "500", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "How much force you can exert on a physics prop you are holding.", 100, 5000)
CreateConVar("whiteknuckle_max_swing_speed", "400", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "The maximum speed you can swing at.", 100, 5000)

-- Stamina
CreateConVar("whiteknuckle_max_stamina", "100", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Maximum stamina for each hand.", 10, 1000)
CreateConVar("whiteknuckle_stamina_regen", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Amount of stamina regenerated per tick.", 0, 50)
CreateConVar("whiteknuckle_jump_stamina_cost", "10", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "How much stamina it costs to jump from a ledge.", 0, 100)
CreateConVar("whiteknuckle_stamina_drain", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Amount of stamina drained per tick while hanging.", 0, 50)

-- Visuals (Client-Side)
CreateClientConVar("whiteknuckle_sway_amount", "25", true, true, "How much the hands sway when hanging.", 0, 100)
CreateClientConVar("whiteknuckle_sway_speed", "5", true, true, "How quickly the hands sway when hanging.", 0.1, 20)

-- Audio
CreateConVar("whiteknuckle_jump_sound_enabled", "1", {FCVAR_ARCHIVE, FCVAR_REPLICATED}, "Enable jump sounds.", 0, 1)

SWEP.StaminaShakeThreshold = 50
SWEP.StaminaLeftSound = nil
SWEP.StaminaRightSound = nil

SWEP.UseStamina = true
SWEP.ClimbEdge = true

SWEP.IsWhiteKnuckle = true

local WORLD_GRAVITY = cvars.Number("sv_gravity") or 600

function SWEP:SetupDataTables()
    self:NetworkVar("Bool", 0, "LeftGrip")
    self:NetworkVar("Bool", 1, "RightGrip")
    self:NetworkVar("Bool", 2, "LeftHeld")
    self:NetworkVar("Bool", 3, "RightHeld")
    self:NetworkVar("Bool", 4, "InventoryOpened")
    self:NetworkVar("Vector", 0, "LeftGripPosition")
    self:NetworkVar("Vector", 1, "RightGripPosition")
    self:NetworkVar("Vector", 2, "LeftGripEntityOffset")
    self:NetworkVar("Vector", 3, "RightGripEntityOffset")
    self:NetworkVar("Entity", 0, "LeftGripEntity")
    self:NetworkVar("Entity", 1, "RightGripEntity")
    self:NetworkVar("Float", 0, "StaminaLeft")
    self:NetworkVar("Float", 1, "StaminaRight")
end

function SWEP:GetCenterDistance() return GetConVar("whiteknuckle_center_distance"):GetFloat() end
function SWEP:GetPullForce() return GetConVar("whiteknuckle_pull_force"):GetFloat() end
function SWEP:GetCenterPullForce() return GetConVar("whiteknuckle_center_pull_force"):GetFloat() end
function SWEP:GetSwingDrag() return GetConVar("whiteknuckle_swing_drag"):GetFloat() end
function SWEP:GetMaxSwingSpeed() return GetConVar("whiteknuckle_max_swing_speed"):GetFloat() end

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
    self:SetLeftGrip(false)
    self:SetRightGrip(false)
    self:SetLeftGripPosition(Vector(0, 0, 0))
    self:SetRightGripPosition(Vector(0, 0, 0))
    self:SetLeftGripEntity(self:GetOwner())
    self:SetRightGripEntity(self:GetOwner())
    self:SetLeftGripEntityOffset(Vector(0, 0, 0))
    self:SetRightGripEntityOffset(Vector(0, 0, 0))
    self:SetStaminaLeft(self:GetMaxStamina())
    self:SetStaminaRight(self:GetMaxStamina())
    return true
end

function SWEP:Deploy()
    self:GetOwner():DrawViewModel(false)
end

local jump_sounds_male = {
    "whiteknuckle/jump1_new.ogg",
    "whiteknuckle/jump2_new.ogg",
    "whiteknuckle/jump3_new.ogg",
}

local jump_sounds_female = {
    "whiteknuckle/player_fem_Jump1.ogg",
    "whiteknuckle/player_fem_Jump2.ogg",
    "whiteknuckle/player_fem_Jump3.ogg",
}

function SWEP:PlayJumpSound()
    if not IsValid(self:GetOwner()) then return end
    local voice = self:GetOwner():GetInfoNum("white_knuckle_voice", 1)

    if not GetConVar("whiteknuckle_jump_sound_enabled"):GetBool() then return end

    if voice == 0 then
        self:GetOwner():EmitSound(table.Random(jump_sounds_male), 45, 100, 0.5)
    else
        self:GetOwner():EmitSound(table.Random(jump_sounds_female), 45, 100, 0.5)
    end
end

local physics_type_whitelist = {
    ["prop_physics"] = true,
    ["prop_physics_multiplayer"] = true,
    ["prop_ragdoll"] = true,
    ["gmod_sent_ball"] = true,
    ["gmod_sent_rocket"] = true,
    ["gmod_sent_balloon"] = true,
    ["gmod_sent_slam"] = true,
}

hook.Add("FinishMove", "WhiteKnuckleFinishMove", function(ply, mv)
    if not IsValid(ply) or not ply:Alive() then return end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) or wep.IsWhiteKnuckle ~= true then return end

    if ply:KeyPressed(IN_JUMP) and (wep:GetLeftGrip() or wep:GetRightGrip()) then
        local currentVelocity = mv:GetVelocity()

        if SERVER then
            if wep.UseStamina then
                if wep:GetLeftGrip() then
                    wep:SetStaminaLeft(math.max(wep:GetStaminaLeft() - wep:GetJumpStaminaCost(), 0))
                end
                if wep:GetRightGrip() then
                    wep:SetStaminaRight(math.max(wep:GetStaminaRight() - wep:GetJumpStaminaCost(), 0))
                end
            end
            if ply:KeyPressed(IN_JUMP) then wep:PlayJumpSound() end
        end

        wep:ReleaseGrip("left")
        wep:ReleaseGrip("right")

        local jumpForce = Vector(0, 0, wep:GetJumpForceVal())
        ply:SetVelocity(Vector(0, 0, jumpForce.z - currentVelocity.z))
        return
    end
end)

function SWEP:HandleHandGrabs(ply, mv, cmd)
    if not IsValid(ply) or not ply:Alive() then return end
    
    if self:GetLeftHeld() then self:AttemptGrab("left") end
    if self:GetRightHeld() then self:AttemptGrab("right") end

    if ply:KeyReleased(IN_ATTACK) then
        if self:GetLeftGrip() then self:ReleaseGrip("left") end
        self:SetLeftHeld(false)
    end

    if ply:KeyReleased(IN_ATTACK2) then
        if self:GetRightGrip() then self:ReleaseGrip("right") end
        self:SetRightHeld(false)
    end

    if ply:KeyPressed(IN_ATTACK) then
        if self:GetInventoryOpened() then
            if not self:IsLeftHandEmpty() then
                self:PlaceInInventory("left")
            else
                if CLIENT then self:TryPickupInventoryItem("left") end
            end
        else
            if not self:IsLeftHandEmpty() then self:UseItem("left") end
        end
    end

    if ply:KeyPressed(IN_ATTACK2) then
        if self:GetInventoryOpened() then
            if not self:IsRightHandEmpty() then
                self:PlaceInInventory("right")
            else
                if CLIENT then self:TryPickupInventoryItem("right") end
            end
        else
            if not self:IsRightHandEmpty() then self:UseItem("right") end
        end
    end

    if ply:KeyPressed(IN_SCORE) then self:SetInventoryOpened(true) end
    if ply:KeyReleased(IN_SCORE) then self:SetInventoryOpened(false) end
end

hook.Add("SetupMove", "WhiteKnuckleClimb", function(ply, mv, cmd)
    if not IsValid(ply) or not ply:Alive() then return end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) or wep.IsWhiteKnuckle ~= true then return end

    wep:HandleHandGrabs(ply, mv, cmd)

    local gripPos = nil
    if wep.GetLeftGrip and wep.GetRightGrip and wep:GetLeftGrip() and wep:GetRightGrip() then
        gripPos = (wep:GetLeftGripPosition() + wep:GetRightGripPosition()) / 2
    elseif wep.GetLeftGrip and wep:GetLeftGrip() then
        gripPos = wep:GetLeftGripPosition()
    elseif wep.GetRightGrip and wep:GetRightGrip() then
        gripPos = wep:GetRightGripPosition()
    end

    if SERVER then
        if ply:KeyPressed(IN_JUMP) and ply:OnGround() then wep:PlayJumpSound() end
    end

    if gripPos then
        local center_dist_sqr = wep:GetCenterDistance() ^ 2
        local hang_dist = wep:GetHangDistance()
        local hang_dist_sqr = hang_dist ^ 2
        local swing_accel = wep:GetSwingAccel()
        local horiz_mult = GetConVar("whiteknuckle_horizontal_swing_mult"):GetFloat()
        local vert_mult = GetConVar("whiteknuckle_vertical_swing_mult"):GetFloat()
        local pull_force = wep:GetPullForce()
        local center_pull_force = wep:GetCenterPullForce()
        local swing_drag = wep:GetSwingDrag()
        local max_swing_speed = wep:GetMaxSwingSpeed()
        
        local currentVelocity = mv:GetVelocity()
        local origin = mv:GetOrigin()
        local vecFromGrip = origin - gripPos
        local vecToGrip = gripPos - origin
        local distSqr = vecFromGrip:LengthSqr()

        ply:SetGroundEntity(NULL)

        if distSqr > (hang_dist * 5) * (hang_dist * 5) then
            wep:ReleaseGrip("left")
            wep:ReleaseGrip("right")
            return
        end

        local newVelocity = currentVelocity

        local viewAngles = cmd:GetViewAngles()
        local forward, right = viewAngles:Forward(), viewAngles:Right()
        local swingAcceleration = (forward * cmd:GetForwardMove()) + (right * cmd:GetSideMove())
        swingAcceleration:Normalize()

        local horizontalForce = Vector(swingAcceleration.x, swingAcceleration.y, 0) * swing_accel * horiz_mult
        local verticalForce = Vector(0, 0, swingAcceleration.z) * swing_accel * vert_mult

        swingAcceleration = swingAcceleration + horizontalForce + verticalForce
        local precalc_newvel = currentVelocity + swingAcceleration * FrameTime()
        if precalc_newvel:Length() > max_swing_speed then
            precalc_newvel = precalc_newvel:GetNormalized() * max_swing_speed
        end
        newVelocity = precalc_newvel

        if cmd:GetForwardMove() == 0 and cmd:GetSideMove() == 0 then
            if distSqr > center_dist_sqr then
                local centerDirection = (gripPos - origin):GetNormalized()
                local centerForce = centerDirection * center_pull_force * FrameTime()
                newVelocity = newVelocity + centerForce
            end
        end

        newVelocity.z = newVelocity.z - (WORLD_GRAVITY * FrameTime() * 0.5)

        if distSqr > hang_dist_sqr then
            local pullDirection = vecToGrip:GetNormalized()
            local ropeDirection = vecFromGrip:GetNormalized()
            local velocityAlongRope = newVelocity:Dot(ropeDirection)

            if velocityAlongRope > 0 then
                newVelocity = newVelocity - ropeDirection * velocityAlongRope * pull_force
            end

            if distSqr > (hang_dist * 2) * (hang_dist * 2) then
                local excessDistance = math.sqrt(distSqr) - hang_dist
                local pullForce = excessDistance * (pull_force * 6) * FrameTime()
                newVelocity = newVelocity + (pullDirection * pullForce)
            end
        end

        if cmd:GetForwardMove() == 0 and cmd:GetSideMove() == 0 then
            local speed = newVelocity:Length()
            if speed > 0 then
                local drag = speed * swing_drag * FrameTime()
                newVelocity = newVelocity - (newVelocity:GetNormalized() * drag)
            end
        end

        mv:SetVelocity(newVelocity)
    end
end)

function SWEP:Think()
    if CLIENT then return end
    local ply = self:GetOwner()
    if not IsValid(ply) or not ply:Alive() then return end

    if self:GetLeftGrip() and not IsValid(self:GetLeftGripEntity()) and not self:GetLeftGripEntity():IsWorld() then
        self:ReleaseGrip("left")
    end

    if self:GetRightGrip() and not IsValid(self:GetRightGripEntity()) and not self:GetRightGripEntity():IsWorld() then
        self:ReleaseGrip("right")
    end

    if self:GetLeftGrip() and IsValid(self:GetLeftGripEntity()) and self:GetLeftGripEntity() ~= ply then
        local entity = self:GetLeftGripEntity()
        local offset = self:GetLeftGripEntityOffset()
        self:SetLeftGripPosition(entity:LocalToWorld(entity:OBBCenter()) + offset)
    end

    if self:GetRightGrip() and IsValid(self:GetRightGripEntity()) and self:GetRightGripEntity() ~= ply then
        local entity = self:GetRightGripEntity()
        local offset = self:GetRightGripEntityOffset()
        self:SetRightGripPosition(entity:LocalToWorld(entity:OBBCenter()) + offset)
    end

    self:StaminaThink()
    self:GrabPhysicsThink()
end

function SWEP:GrabPhysicsThink()
    if CLIENT then return end
    if not GetConVar("whiteknuckle_enable_prop_grab"):GetBool() then return end
    local ply = self:GetOwner()
    if not IsValid(ply) or not ply:Alive() then return end

    if self:GetLeftGrip() and IsValid(self:GetLeftGripEntity()) and self:GetLeftGripEntity() ~= ply then
        local entity = self:GetLeftGripEntity()
        if entity:IsValid() and entity:GetPhysicsObject():IsValid() and physics_type_whitelist[entity:GetClass()] then
            if entity:GetPhysicsObject():IsMoveable() then
                local aimPos = ply:GetShootPos() + ply:GetAimVector() * (self:GetGrabDistance() * 0.4)
                local force = (aimPos - self:GetLeftGripPosition()) * self:GetPropPullForce() * FrameTime()
                entity:GetPhysicsObject():ApplyForceCenter(force)
            end
        end
    end

    if self:GetRightGrip() and IsValid(self:GetRightGripEntity()) and self:GetRightGripEntity() ~= ply then
        local entity = self:GetRightGripEntity()
        if entity:IsValid() and entity:GetPhysicsObject():IsValid() and physics_type_whitelist[entity:GetClass()] then
            if entity:GetPhysicsObject():IsMoveable() then
                local aimPos = ply:GetShootPos() + ply:GetAimVector() * (self:GetGrabDistance() * 0.4)
                local force = (aimPos - self:GetRightGripPosition()) * self:GetPropPullForce() * FrameTime()
                entity:GetPhysicsObject():ApplyForceCenter(force)
            end
        end
    end
end

SWEP.LastDrainThink = CurTime()
SWEP.NextStaminaRegenLeft = CurTime()
SWEP.NextStaminaRegenRight = CurTime()
function SWEP:StaminaThink()
    local ply = self:GetOwner()
    if not IsValid(ply) or not ply:Alive() then return end
    if CurTime() - self.LastDrainThink < 0.1 then return end
    self.LastDrainThink = CurTime()

    if self.UseStamina == false then return end
    
    local staminaDrain = self:GetStaminaDrain()
    local stamina_regen = self:GetStaminaRegen()
    local max_stamina = self:GetMaxStamina()

    local isLeftGripping = self:GetLeftGrip()
    local isRightGripping = self:GetRightGrip()
    local isGrounded = self:IsGrounded()

    if isLeftGripping and isRightGripping then
        staminaDrain = staminaDrain * 0.5
    end

    if isLeftGripping and not isGrounded then
        local staminaLeft = self:GetStaminaLeft() - staminaDrain
        self:SetStaminaLeft(math.max(staminaLeft, 0))
        self.LastClimbThink = CurTime()
    else
        if self.NextStaminaRegenLeft < CurTime() then
            local staminaLeft = self:GetStaminaLeft() + stamina_regen
            self:SetStaminaLeft(math.min(staminaLeft, max_stamina))
        end
    end

    if isRightGripping and not isGrounded then
        local staminaRight = self:GetStaminaRight() - staminaDrain
        self:SetStaminaRight(math.max(staminaRight, 0))
        self.LastClimbThink = CurTime()
    else
        if self.NextStaminaRegenRight < CurTime() then
            local staminaRight = self:GetStaminaRight() + stamina_regen
            self:SetStaminaRight(math.min(staminaRight, max_stamina))
        end
    end

    if self:GetStaminaLeft() <= 0 then
        if isLeftGripping then self:ReleaseGrip("left") end
        self:SetNextPrimaryFire(CurTime() + 1)
    end

    if self:GetStaminaRight() <= 0 then
        if isRightGripping then self:ReleaseGrip("right") end
        self:SetNextSecondaryFire(CurTime() + 1)
    end
end

function SWEP:PrimaryAttack()
    if CLIENT then return end
    self:SetLeftHeld(true)
end

function SWEP:SecondaryAttack()
    if CLIENT then return end
    self:SetRightHeld(true)
end

local climbnoise = {
    "whiteknuckle/climb1.ogg",
    "whiteknuckle/climb2.ogg",
    "whiteknuckle/climb3.ogg",
    "whiteknuckle/climb4.ogg",
}

function SWEP:AttemptGrab(hand)
    if not IsValid(self:GetOwner()) or not self:GetOwner():Alive() then return false end
    if hand == "left" and self:GetNextPrimaryFire() > CurTime() then return false end
    if hand == "right" and self:GetNextSecondaryFire() > CurTime() then return false end

    if self:GetLeftGrip() and hand == "left" then return false end
    if self:GetRightGrip() and hand == "right" then return false end
    local ply = self:GetOwner()

    local grabbable, hitPos, hitEntity = self:FindGrabbable(hand, true)
    if not IsValid(ply) or not ply:Alive() then return false end

    if grabbable then
        if hand == "left" then
            self:SetLeftGrip(true)
            self:SetLeftGripPosition(hitPos)
            self:SetLeftGripEntity(hitEntity)
            if not hitEntity:IsWorld() and hitEntity:IsValid() then
                self:SetLeftGripEntityOffset(hitPos - hitEntity:LocalToWorld(hitEntity:OBBCenter()))
            end
        else
            self:SetRightGrip(true)
            self:SetRightGripPosition(hitPos)
            self:SetRightGripEntity(hitEntity)
            if not hitEntity:IsWorld() and hitEntity:IsValid() then
                self:SetRightGripEntityOffset(hitPos - hitEntity:LocalToWorld(hitEntity:OBBCenter()))
            end
        end

        if SERVER then
            ply:EmitSound(table.Random(climbnoise), 40, math.random(90, 110))
        end
    end

    return false
end

local letgo_sounds = {
    "whiteknuckle/letgo1.ogg",
    "whiteknuckle/letgo2.ogg",
    "whiteknuckle/letgo3.ogg",
}

function SWEP:ReleaseGrip(hand)
    local ply = self:GetOwner()
    if not IsValid(ply) or not ply:Alive() then return false end

    if hand == "left" then
        self:SetNextPrimaryFire(CurTime() + 0.25)
        self:SetLeftGrip(false)
        self:SetLeftGripPosition(Vector(0, 0, 0))
        self:SetLeftGripEntity(ply)
        self:SetLeftGripEntityOffset(Vector(0, 0, 0))

        if self:GetStaminaLeft() <= 0 then self:StaminaDrop("left") end
    else
        self:SetNextSecondaryFire(CurTime() + 0.25)
        self:SetRightGrip(false)
        self:SetRightGripPosition(Vector(0, 0, 0))
        self:SetRightGripEntity(ply)
        self:SetRightGripEntityOffset(Vector(0, 0, 0))

        if self:GetStaminaRight() <= 0 then self:StaminaDrop("right") end
    end

    self:EmitSound(table.Random(letgo_sounds), 40, math.random(90, 110))
    return true
end

function SWEP:StaminaDrop(hand)
    if hand == "left" then
        self.NextStaminaRegenLeft = CurTime() + 1
    elseif hand == "right" then
        self.NextStaminaRegenRight = CurTime() + 1
    end
end

function SWEP:IsGrounded()
    local ply = self:GetOwner()
    if not IsValid(ply) or not ply:Alive() then return false end

    local plyhull = ply:OBBMaxs() - ply:OBBMins() * 0.9
    local start = ply:GetPos()
    local endpos = start + Vector(0, 0, -5)
    local tr = util.TraceHull({
        start = start,
        endpos = endpos,
        filter = ply,
        mins = Vector(-plyhull.x / 2, -plyhull.y / 2, 0),
        maxs = Vector(plyhull.x / 2, plyhull.y / 2, plyhull.z)
    })

    return tr.Hit and not tr.HitSky
end

local function GetClosestPointOnLine(p1, p2, point)
    local A = point - p1
    local B = p2 - p1
    local b_len_sqr = B:LengthSqr()
    if b_len_sqr == 0 then return p1 end
    local t = A:Dot(B) / b_len_sqr
    t = math.Clamp(t, 0, 1)
    return p1 + B * t
end

function SWEP:FindGrabbable(hand, grab)
    if grab == nil then grab = false end
    
    local ply = self:GetOwner()
    if not IsValid(ply) or not ply:Alive() then return false end
    if self:GetInventoryOpened() then return false end

    local grab_dist = self:GetGrabDistance()
    local hull_size = GetConVar("whiteknuckle_grab_hull_size"):GetFloat()
    local hull_vec = Vector(hull_size, hull_size, hull_size)

    local start = ply:GetShootPos()
    local aim_vec = ply:GetAimVector()
    local endpos = start + aim_vec * grab_dist

    local aim_tr = util.TraceHull({
        start = start,
        endpos = endpos,
        filter = ply,
        mins = -hull_vec,
        maxs = hull_vec
    })

    if not aim_tr.Hit or aim_tr.HitSky or aim_tr.HitNoDraw then return false end

    if aim_tr.Entity and IsValid(aim_tr.Entity) and aim_tr.Entity.IsWhiteKnuckleItem then
        self:PickupItem(aim_tr.Entity, hand)
        return false
    end

    if self.ClimbEdge == false then
        return true, aim_tr.HitPos, aim_tr.Entity, aim_tr.HitNormal
    else
        if WhiteKnuckle and WhiteKnuckle.MapLedgeGrid then
            local nearby_ledges = {}
            local checked_ledges = {}
            local cell_x = math.floor(aim_tr.HitPos.x / WhiteKnuckle.GRID_CELL_SIZE)
            local cell_y = math.floor(aim_tr.HitPos.y / WhiteKnuckle.GRID_CELL_SIZE)
            local cell_z = math.floor(aim_tr.HitPos.z / WhiteKnuckle.GRID_CELL_SIZE)

            for dx = -1, 1 do
                for dy = -1, 1 do
                    for dz = -1, 1 do
                        local cx, cy, cz = cell_x + dx, cell_y + dy, cell_z + dz
                        if WhiteKnuckle.MapLedgeGrid[cx] and WhiteKnuckle.MapLedgeGrid[cx][cy] and WhiteKnuckle.MapLedgeGrid[cx][cy][cz] then
                            for _, ledge in ipairs(WhiteKnuckle.MapLedgeGrid[cx][cy][cz]) do
                                if not checked_ledges[ledge] then
                                    table.insert(nearby_ledges, ledge)
                                    checked_ledges[ledge] = true
                                end
                            end
                        end
                    end
                end
            end

            if #nearby_ledges > 0 then
                local best_ledge_pos = nil
                local best_ledge_normal = nil
                local snap_distance_sqr = 24 * 24

                for _, ledge in ipairs(nearby_ledges) do
                    local point_on_ledge = GetClosestPointOnLine(ledge.start, ledge.finish, aim_tr.HitPos)
                    local dist_sqr = point_on_ledge:DistToSqr(aim_tr.HitPos)

                    if dist_sqr < snap_distance_sqr then
                        snap_distance_sqr = dist_sqr
                        best_ledge_pos = point_on_ledge
                        best_ledge_normal = ledge.normal
                    end
                end

                if best_ledge_pos then
                    return true, best_ledge_pos, game.GetWorld(), best_ledge_normal
                end
            end

            local tr = util.TraceLine({
                start = start,
                endpos = endpos,
                filter = ply,
                mask = MASK_SOLID
            })

            if tr.Hit and not tr.HitSky and not tr.HitNoDraw then
                if not tr.HitWorld then
                    return true, tr.HitPos, tr.Entity, tr.HitNormal
                end
            end
        end
    end

    return false
end

hook.Add("HUDPaint", "WhiteKnuckleHUDPaint", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) or wep:GetClass() ~= "white_knuckle" then return end
    wep:HandleInventoryDraw()
end)

hook.Add("ScoreboardShow", "WhiteKnuckleInventory", function()
    local ply = LocalPlayer()
    if not IsValid(ply) then return end
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) or wep:GetClass() ~= "white_knuckle" then return end
    return true
end)

if CLIENT then
    hook.Add("PostDrawOpaqueRenderables", "WhiteKnuckleInventoryPanel", function()
        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local wep = ply:GetActiveWeapon()
        if not IsValid(wep) or wep:GetClass() ~= "white_knuckle" then return end
        if wep.HandleInventory then wep:HandleInventory() end
    end)
end

if SERVER then
    util.AddNetworkString("WhiteKnuckle_UseEntity")
    
    net.Receive("WhiteKnuckle_UseEntity", function(len, ply)
        if not IsValid(ply) or not ply:Alive() then return end
        local wep = ply:GetActiveWeapon()
        if not IsValid(wep) or wep:GetClass() ~= "white_knuckle" then return end
        
        local ent = net.ReadEntity()
        local hand = net.ReadString()
        if not IsValid(ent) then return end
        
        local dist = ply:GetPos():Distance(ent:GetPos())
        if dist > GetConVar("whiteknuckle_use_distance"):GetFloat() + 50 then return end
        
        local class = ent:GetClass()
        if class:find("door") or class:find("button") or class:find("keypad") then
            ent:Use(ply, wep, USE_ON, 0)
            if GetConVar("whiteknuckle_jump_sound_enabled"):GetBool() then
                ply:EmitSound("buttons/button9.wav", 50, 100)
            end
        elseif class:find("vehicle") then
            if ply:InVehicle() then ply:ExitVehicle() else ply:EnterVehicle(ent) end
        elseif class:find("prop_physics") then
            local phys = ent:GetPhysicsObject()
            if IsValid(phys) then
                local dir = (ent:GetPos() - ply:GetPos()):GetNormalized()
                local force = dir * 5000 * phys:GetMass()
                phys:ApplyForceCenter(force)
                if GetConVar("whiteknuckle_jump_sound_enabled"):GetBool() then
                    ply:EmitSound("physics/metal/metal_box_impact_bullet" .. math.random(1, 3) .. ".wav", 75, 100)
                end
            end
        end
        
        net.Start("WhiteKnuckle_UseEntity")
            net.WriteBool(true)
        net.Send(ply)
    end)
end

include("sv_perks.lua")