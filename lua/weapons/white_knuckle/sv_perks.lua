-- White Knuckle perk system :3
WhiteKnuckle = WhiteKnuckle or {}
WhiteKnuckle.Perks = WhiteKnuckle.Perks or {}

WhiteKnuckle.Perks.List = {
    "Armored Plating", "Back Strengtheners", "Anomalous Bonds", "Metabolic Stasis",
    "Tissue Restoratives", "Velocity Augments", "Rabbit DNA", "Employee Retention",
    "Employee Motivator", "Martial Patch", "Metabolic Overdrive", "Only Climbing",
    "Regular Painkillers", "Slow and Steady", "Latissimus Optimization", "Ligament Restructure",
    "Somatic Painkillers", "Regenerative Pads", "System Reorganization", "Steadied Stance",
    "Peripheral Binding", "Elastic Limbs"
}

WhiteKnuckle.Perks.Descriptions = {
    ["Armored Plating"] = "Reduces incoming damage by 50%",
    ["Back Strengtheners"] = "Functionality in development",
    ["Anomalous Bonds"] = "Functionality in development",
    ["Metabolic Stasis"] = "Functionality in development",
    ["Tissue Restoratives"] = "Increases stamina regeneration by 25%",
    ["Velocity Augments"] = "Increases walk/run speed by 25%\nIncreases climbing speed by 15%",
    ["Rabbit DNA"] = "Grants long jump while crouching",
    ["Employee Retention"] = "Reduces fall damage by 45%\nDecreases climbing speed by 20%",
    ["Employee Motivator"] = "Increases climbing speed by 75%",
    ["Martial Patch"] = "Functionality in development",
    ["Metabolic Overdrive"] = "Increases jump height & climbing speed by 30%\nLasts 8 minutes",
    ["Only Climbing"] = "Increases climbing speed by 200%\nDecreases movement speed by 75%",
    ["Regular Painkillers"] = "Doubles stamina capacity\nLasts 10 minutes",
    ["Slow and Steady"] = "Increases stamina by 200%\nDecreases speed by 25% (movement/climbing)",
    ["Latissimus Optimization"] = "Increases climbing speed by 30%",
    ["Ligament Restructure"] = "Increases jump height by 30%",
    ["Somatic Painkillers"] = "Increases maximum stamina by 30%",
    ["Regenerative Pads"] = "Stamina regeneration increased by 75% while grounded",
    ["System Reorganization"] = "Increases movement speed, climbing speed, jump height\nand stamina regeneration by 15%",
    ["Steadied Stance"] = "Reduces push force\nReduces incoming damage by 25%",
    ["Peripheral Binding"] = "Reduces player gravity by 50%\nDecreases stamina by 70%\nIncreases damage taken by 50%",
    ["Elastic Limbs"] = "Functionality in development"
}

WhiteKnuckle.Perks.IconPaths = {
    ["Armored Plating"] = "whiteknuckle/Perks/PERKSIcons/IconArmoredPlating.png",
    ["Back Strengtheners"] = "whiteknuckle/Perks/PERKSIcons/IconBackStrengtheners.png",
    ["Anomalous Bonds"] = "whiteknuckle/Perks/PERKSIcons/IconAnomalousBonds.png",
    ["Metabolic Stasis"] = "whiteknuckle/Perks/PERKSIcons/IconMetabolicStasis.png",
    ["Tissue Restoratives"] = "whiteknuckle/Perks/PERKSIcons/IconTissueRestoratives.png",
    ["Velocity Augments"] = "whiteknuckle/Perks/PERKSIcons/IconVelocityAugments.png",
    ["Rabbit DNA"] = "whiteknuckle/Perks/PERKSIcons/IconRabbitDNA.png",
    ["Employee Retention"] = "whiteknuckle/Perks/PERKSIcons/IconEmployeeRetention.png",
    ["Employee Motivator"] = "whiteknuckle/Perks/PERKSIcons/IconEmployeeMotivator.png",
    ["Martial Patch"] = "whiteknuckle/Perks/PERKSIcons/IconMartialPatch.png",
    ["Metabolic Overdrive"] = "whiteknuckle/Perks/PERKSIcons/IconMetabolicOverdrive.png",
    ["Only Climbing"] = "whiteknuckle/Perks/PERKSIcons/IconOnlyClimbing.png",
    ["Regular Painkillers"] = "whiteknuckle/Perks/PERKSIcons/IconRegularPainkillers.png",
    ["Slow and Steady"] = "whiteknuckle/Perks/PERKSIcons/IconSlowandSteady.png",
    ["Latissimus Optimization"] = "whiteknuckle/Perks/PERKSIcons/IconLatissimusOptimization.png",
    ["Ligament Restructure"] = "whiteknuckle/Perks/PERKSIcons/IconLigamentRestructure.png",
    ["Somatic Painkillers"] = "whiteknuckle/Perks/PERKSIcons/IconSomaticPainkillers.png",
    ["Regenerative Pads"] = "whiteknuckle/Perks/PERKSIcons/IconRegenerativePads.png",
    ["System Reorganization"] = "whiteknuckle/Perks/PERKSIcons/IconSystemReorganization.png",
    ["Steadied Stance"] = "whiteknuckle/Perks/PERKSIcons/IconSteadiedStance.png",
    ["Peripheral Binding"] = "whiteknuckle/Perks/PERKSIcons/IconPeripheralBinding.png",
    ["Elastic Limbs"] = "whiteknuckle/Perks/PERKSIcons/IconElasticLimbs.png"
}


WhiteKnuckle.Perks.WIP = {
    ["Back Strengtheners"] = true,
    ["Anomalous Bonds"] = true,
    ["Metabolic Stasis"] = true,
    ["Martial Patch"] = true,
    ["Elastic Limbs"] = true
}

function WhiteKnuckle.Perks.IsImplemented(perkName)
    return not WhiteKnuckle.Perks.WIP[perkName]
end

function WhiteKnuckle.Perks.GetDescription(perkName)
    return WhiteKnuckle.Perks.Descriptions[perkName] or "No description available"
end

local PerkConflicts = {
    ["Employee Motivator"] = {"Only Climbing", "Metabolic Overdrive", "Latissimus Optimization", "System Reorganization"},
    ["Only Climbing"] = {"Employee Motivator", "Metabolic Overdrive", "Latissimus Optimization", "System Reorganization", "Velocity Augments", "Slow and Steady"},
    ["Metabolic Overdrive"] = {"Employee Motivator", "Only Climbing", "Latissimus Optimization", "System Reorganization", "Ligament Restructure", "Rabbit DNA"},
    ["Latissimus Optimization"] = {"Employee Motivator", "Only Climbing", "Metabolic Overdrive", "System Reorganization"},
    ["System Reorganization"] = {
        "Employee Motivator", "Only Climbing", "Metabolic Overdrive", "Latissimus Optimization",
        "Regular Painkillers", "Slow and Steady", "Somatic Painkillers",
        "Tissue Restoratives", "Regenerative Pads",
        "Velocity Augments", "Ligament Restructure", "Rabbit DNA"
    },
    ["Regular Painkillers"] = {"Slow and Steady", "Somatic Painkillers", "System Reorganization"},
    ["Slow and Steady"] = {"Regular Painkillers", "Somatic Painkillers", "System Reorganization", "Velocity Augments", "Only Climbing"},
    ["Somatic Painkillers"] = {"Regular Painkillers", "Slow and Steady", "System Reorganization"},
    ["Tissue Restoratives"] = {"Regenerative Pads", "System Reorganization"},
    ["Regenerative Pads"] = {"Tissue Restoratives", "System Reorganization"},
    ["Velocity Augments"] = {"Slow and Steady", "Only Climbing", "System Reorganization"},
    ["Ligament Restructure"] = {"Rabbit DNA", "Metabolic Overdrive", "System Reorganization"},
    ["Rabbit DNA"] = {"Ligament Restructure", "Metabolic Overdrive", "System Reorganization"},
    ["Armored Plating"] = {"Steadied Stance"},
    ["Steadied Stance"] = {"Armored Plating"}
}

local function GetConflictingPerks(perkName)
    return PerkConflicts[perkName] or {}
end

function WhiteKnuckle.GetKnuckleWeapon(ply)
    if not IsValid(ply) then return nil end

    local wep = ply:GetActiveWeapon()
    if IsValid(wep) and wep.IsWhiteKnuckle then return wep end

    for _, w in ipairs(ply:GetWeapons()) do
        if w.IsWhiteKnuckle then return w end
    end

    return nil
end

function SWEP:HasPerk(name)
    if not self:GetNW2Bool("Perk_" .. name, false) then return false end

    local expire = self:GetNW2Float("PerkExpire_" .. name, 0)
    if expire > 0 and CurTime() > expire then return false end

    return true
end

function SWEP:GetMaxStamina()
    local base = GetConVar("whiteknuckle_max_stamina"):GetFloat()
    local mult = 1
    if self:HasPerk("Regular Painkillers") then mult = mult + 1.0 end
    if self:HasPerk("Slow and Steady") then mult = mult + 2.0 end
    if self:HasPerk("Somatic Painkillers") then mult = mult + 0.3 end
    if self:HasPerk("Peripheral Binding") then mult = mult - 0.7 end
    return math.max(base * mult, 1)
end

function SWEP:GetStaminaRegen()
    local base = GetConVar("whiteknuckle_stamina_regen"):GetFloat()
    local mult = 1
    if self:HasPerk("Tissue Restoratives") then mult = mult + 0.25 end
    if self:HasPerk("System Reorganization") then mult = mult + 0.15 end
    if self:HasPerk("Regenerative Pads") and self:IsGrounded() then mult = mult + 0.75 end
    return base * mult
end

function SWEP:GetStaminaDrain()
    local base = GetConVar("whiteknuckle_stamina_drain"):GetFloat()
    if self:HasPerk("Metabolic Stasis") then return base * 0.5 end
    return base
end

function SWEP:GetJumpStaminaCost()
    local base = GetConVar("whiteknuckle_jump_stamina_cost"):GetFloat()
    if self:HasPerk("Martial Patch") then return base * 0.5 end
    return base
end

function SWEP:GetSwingAccel()
    local base = GetConVar("whiteknuckle_swing_acceleration"):GetFloat()
    local mult = 1
    if self:HasPerk("Velocity Augments") then mult = mult + 0.15 end
    if self:HasPerk("Employee Retention") then mult = mult - 0.20 end
    if self:HasPerk("Employee Motivator") then mult = mult + 0.75 end
    if self:HasPerk("Metabolic Overdrive") then mult = mult + 0.30 end
    if self:HasPerk("Only Climbing") then mult = mult + 2.00 end
    if self:HasPerk("Slow and Steady") then mult = mult - 0.25 end
    if self:HasPerk("Latissimus Optimization") then mult = mult + 0.30 end
    if self:HasPerk("System Reorganization") then mult = mult + 0.15 end
    return base * mult
end

function SWEP:GetJumpForceVal()
    local base = GetConVar("whiteknuckle_jump_force"):GetFloat()
    local mult = 1
    if self:HasPerk("Metabolic Overdrive") then mult = mult + 0.30 end
    if self:HasPerk("Ligament Restructure") then mult = mult + 0.30 end
    if self:HasPerk("System Reorganization") then mult = mult + 0.15 end
    return base * mult
end

function SWEP:GetPropPullForce()
    local base = GetConVar("whiteknuckle_prop_pull_force"):GetFloat()
    if self:HasPerk("Back Strengtheners") then return base * 2.0 end
    return base
end

function SWEP:GetGrabDistance()
    local base = GetConVar("whiteknuckle_grab_distance"):GetFloat()
    if self:HasPerk("Anomalous Bonds") then return base * 1.5 end
    return base
end

function SWEP:GetHangDistance()
    local base = GetConVar("whiteknuckle_hang_distance"):GetFloat()
    if self:HasPerk("Elastic Limbs") then return base * 2.0 end
    return base
end

function SWEP:GetPerkDescription(perkName)
    return WhiteKnuckle.Perks.GetDescription(perkName)
end

function SWEP:GetActivePerksList()
    local activePerks = {}
    for _, name in ipairs(WhiteKnuckle.Perks.List) do
        if self:HasPerk(name) then
            table.insert(activePerks, name)
        end
    end
    return activePerks
end

local function GetPerkSpeedMult(wep)
    local speedMult = 1
    if wep:HasPerk("Velocity Augments") then speedMult = speedMult + 0.25 end
    if wep:HasPerk("Only Climbing") then speedMult = speedMult - 0.75 end
    if wep:HasPerk("Slow and Steady") then speedMult = speedMult - 0.25 end
    if wep:HasPerk("System Reorganization") then speedMult = speedMult + 0.15 end
    return math.max(speedMult, 0.1)
end

hook.Add("EntityTakeDamage", "WhiteKnuckle_PerkDamage", function(target, dmg)
    if not IsValid(target) or not target:IsPlayer() then return end

    local wep = WhiteKnuckle.GetKnuckleWeapon(target)
    if not IsValid(wep) then return end

    if wep:HasPerk("Armored Plating") then dmg:ScaleDamage(0.5) end
    if wep:HasPerk("Steadied Stance") then dmg:ScaleDamage(0.75) end
    if wep:HasPerk("Peripheral Binding") then dmg:ScaleDamage(1.5) end
    if dmg:IsFallDamage() and wep:HasPerk("Employee Retention") then dmg:ScaleDamage(0.55) end
end)

hook.Add("GetEntityPush", "WhiteKnuckle_PerkPush", function(ply, ent, push)
    if not IsValid(ply) or not ply:IsPlayer() then return end

    local wep = WhiteKnuckle.GetKnuckleWeapon(ply)
    if IsValid(wep) and wep:HasPerk("Steadied Stance") then
        return push * 0.5
    end
end)

hook.Add("SetupMove", "WhiteKnuckle_PerksMove", function(ply, mv, cmd)
    local wep = ply:GetActiveWeapon()
    if not IsValid(wep) or not wep.IsWhiteKnuckle then return end

    local speedMult = GetPerkSpeedMult(wep)
    if speedMult ~= 1 then
        local baseSpeed = ply:KeyDown(IN_SPEED) and ply:GetRunSpeed() or ply:GetWalkSpeed()
        mv:SetMaxSpeed(baseSpeed * speedMult)
        mv:SetMaxClientSpeed(baseSpeed * speedMult)
    end

    if wep:HasPerk("Rabbit DNA") and ply:Crouching() and ply:KeyPressed(IN_JUMP) and ply:OnGround() then
        local jumpForce = wep:GetJumpForceVal() * 1.5
        local vel = mv:GetVelocity()
        local forward = ply:GetAimVector()
        forward.z = 0
        forward:Normalize()
        mv:SetVelocity(vel + forward * jumpForce + Vector(0, 0, jumpForce * 0.5))
        if SERVER then wep:PlayJumpSound() end
    end
end)

if SERVER then
    util.AddNetworkString("WhiteKnuckle_TogglePerk")
    util.AddNetworkString("WhiteKnuckle_PerkToggleResult")
    util.AddNetworkString("WhiteKnuckle_SyncPerks")

    function WhiteKnuckle.SetPerk(wep, perkName, state, ply)
        wep:SetNW2Bool("Perk_" .. perkName, state)

        if state then
            if perkName == "Metabolic Overdrive" then
                wep:SetNW2Float("PerkExpire_" .. perkName, CurTime() + 480)
            elseif perkName == "Regular Painkillers" then
                wep:SetNW2Float("PerkExpire_" .. perkName, CurTime() + 600)
            else
                wep:SetNW2Float("PerkExpire_" .. perkName, 0)
            end
        else
            wep:SetNW2Float("PerkExpire_" .. perkName, 0)
            if perkName == "Peripheral Binding" and IsValid(ply) then
                ply:SetGravity(1)
            end
        end

        local maxStamina = wep:GetMaxStamina()
        wep:SetStaminaLeft(math.min(wep:GetStaminaLeft(), maxStamina))
        wep:SetStaminaRight(math.min(wep:GetStaminaRight(), maxStamina))
    end

    function WhiteKnuckle.SyncPerksToClient(ply, wep)
        if not IsValid(ply) or not IsValid(wep) then return end

        for _, perkName in ipairs(WhiteKnuckle.Perks.List) do
            net.Start("WhiteKnuckle_SyncPerks")
                net.WriteString(perkName)
                net.WriteBool(wep:HasPerk(perkName))
            net.Send(ply)
        end
    end

    local function SendPerkToggleResult(ply, perkName, state, success)
        net.Start("WhiteKnuckle_PerkToggleResult")
            net.WriteString(perkName)
            net.WriteBool(state)
            net.WriteBool(success)
        net.Send(ply)
    end

    hook.Add("Think", "WhiteKnuckle_PerkMaintenance", function()
        for _, ply in ipairs(player.GetAll()) do
            if not ply:Alive() then continue end

            local wep = WhiteKnuckle.GetKnuckleWeapon(ply)
            if not IsValid(wep) then continue end

            local desiredGrav = wep:HasPerk("Peripheral Binding") and 0.5 or 1
            if ply:GetGravity() ~= desiredGrav and not (ply:GetGravity() == 0 and desiredGrav == 1) then
                ply:SetGravity(desiredGrav)
            end

            for _, perkName in ipairs(WhiteKnuckle.Perks.List) do
                if not wep:GetNW2Bool("Perk_" .. perkName, false) then continue end

                local expire = wep:GetNW2Float("PerkExpire_" .. perkName, 0)
                if expire > 0 and CurTime() > expire then
                    WhiteKnuckle.SetPerk(wep, perkName, false, ply)
                    SendPerkToggleResult(ply, perkName, false, true)
                end
            end
        end
    end)

    hook.Add("PlayerSpawn", "WhiteKnuckle_SyncPerksOnSpawn", function(ply)
        timer.Simple(0.5, function()
            if not IsValid(ply) then return end
            local wep = WhiteKnuckle.GetKnuckleWeapon(ply)
            if not IsValid(wep) then return end
            WhiteKnuckle.SyncPerksToClient(ply, wep)
        end)
    end)

    hook.Add("PlayerDisconnected", "WhiteKnuckle_ClearPerks", function(ply)
        local wep = WhiteKnuckle.GetKnuckleWeapon(ply)
        if not IsValid(wep) then return end

        for _, perkName in ipairs(WhiteKnuckle.Perks.List) do
            wep:SetNW2Bool("Perk_" .. perkName, false)
            wep:SetNW2Float("PerkExpire_" .. perkName, 0)
        end
    end)

    net.Receive("WhiteKnuckle_TogglePerk", function(len, ply)
        if not IsValid(ply) then return end

        local perkName = net.ReadString()
        local state = net.ReadBool()

        if not WhiteKnuckle.Perks.IsImplemented(perkName) then return end

        local wep = WhiteKnuckle.GetKnuckleWeapon(ply)
        if not IsValid(wep) then
            SendPerkToggleResult(ply, perkName, false, false)
            return
        end

        if state then
            for _, conflict in ipairs(GetConflictingPerks(perkName)) do
                if wep:HasPerk(conflict) then
                    SendPerkToggleResult(ply, perkName, wep:HasPerk(perkName), false)
                    return
                end
            end
        end

        WhiteKnuckle.SetPerk(wep, perkName, state, ply)
        SendPerkToggleResult(ply, perkName, state, true)
    end)
end

if CLIENT then
    WhiteKnuckle.Perks.UIState = WhiteKnuckle.Perks.UIState or {}
    WhiteKnuckle.Perks.Pending = WhiteKnuckle.Perks.Pending or {}

    function WhiteKnuckle.Perks.RequestToggle(perkName, state)
        if not WhiteKnuckle.Perks.IsImplemented(perkName) then return end

        WhiteKnuckle.Perks.Pending[perkName] = state

        net.Start("WhiteKnuckle_TogglePerk")
            net.WriteString(perkName)
            net.WriteBool(state)
        net.SendToServer()
    end

    function WhiteKnuckle.Perks.GetLocalState(perkName)
        if WhiteKnuckle.Perks.Pending[perkName] ~= nil then
            return WhiteKnuckle.Perks.Pending[perkName]
        end

        local ply = LocalPlayer()
        if not IsValid(ply) then return WhiteKnuckle.Perks.UIState[perkName] or false end

        local wep = WhiteKnuckle.GetKnuckleWeapon(ply)
        if not IsValid(wep) then return WhiteKnuckle.Perks.UIState[perkName] or false end

        return wep:HasPerk(perkName)
    end

    net.Receive("WhiteKnuckle_SyncPerks", function()
        local perkName = net.ReadString()
        local state = net.ReadBool()
        WhiteKnuckle.Perks.Pending[perkName] = nil
        WhiteKnuckle.Perks.UIState[perkName] = state
    end)

    net.Receive("WhiteKnuckle_PerkToggleResult", function()
        local perkName = net.ReadString()
        local state = net.ReadBool()
        local success = net.ReadBool()

        WhiteKnuckle.Perks.Pending[perkName] = nil

        if success then
            WhiteKnuckle.Perks.UIState[perkName] = state
        else
            WhiteKnuckle.Perks.UIState[perkName] = WhiteKnuckle.Perks.GetLocalState(perkName)
        end
    end)
end
