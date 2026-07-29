local inventory_bg = Material("whiteknuckle/item/inventory/Inventory_Background_01.png")
SWEP.InventoryPanelPos = nil
SWEP.InventoryPanelAng = nil
SWEP.InventoryPanelOffset = nil

SWEP.LeftHandItem = {}
SWEP.RightHandItem = {}
SWEP.Inventory = {}

-- Кэш для иконок перков
local PerkIconCache = {}

function GetPerkIcon(perkName)
    if PerkIconCache[perkName] then return PerkIconCache[perkName] end

    local path = (WhiteKnuckle.Perks and WhiteKnuckle.Perks.IconPaths and WhiteKnuckle.Perks.IconPaths[perkName])
        or "whiteknuckle/Perks/PERKSIcons/IconArmoredPlating.png"
    PerkIconCache[perkName] = Material(path, "noclamp smooth")
    return PerkIconCache[perkName]
end


local keyLeftItem = KEY_Q
local keyRightItem = KEY_E

if CLIENT then
    function SWEP:HandleInventoryDraw()
        if not self.GetInventoryOpened or not self:GetInventoryOpened() then return end
        surface.SetDrawColor(0, 0, 0, 225)
        surface.DrawRect(0, 0, ScrW(), ScrH())
    end

    local function DrawInventoryKey(key, x, y)
        local text = string.upper(input.GetKeyName(key))
        surface.SetFont("DermaDefault")
        surface.SetTextColor(255, 255, 255, 255)
        surface.SetTextPos(x, y)
        surface.DrawText(text)
    end

    surface.CreateFont("WK_HelperText", {
        font = "Roboto",
        size = 16,
        weight = 500,
        antialias = true,
    })

    surface.CreateFont("WK_PerkName", {
        font = "Roboto",
        size = 12,
        weight = 500,
        antialias = true,
    })

    surface.CreateFont("WK_PerkDesc", {
        font = "Roboto",
        size = 10,
        weight = 400,
        antialias = true,
    })

    local function DrawHelperText(x, y, text, align)
        draw.DrawText(text, "WK_HelperText", x, y, Color(255, 255, 255, 255), align or TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    
    function SWEP:AddInventoryItem(item)
        if not item or not item.name or not item.model or not item.item then return end
        table.insert(self.Inventory, {
            name = item.name,
            model = item.model,
            item = item.item or "default_item",
            x = item.x or 0,
            y = item.y or 0,
            angle = item.angle or Angle(0, 0, 0),
            scale = item.scale or 1,
        })
    end

    local function RenderInventoryModel(tbl, ent)
        local inent = ent

        if ( ent == nil ) then
            ent = ClientsideModel( tbl.model or "error.mdl", RENDERGROUP_OTHER )
        end

        if ( !IsValid( ent ) ) then return end

        ent:SetModel( tbl.model or "error.mdl" )
        ent:SetNoDraw( true )
        ent:SetPos( tbl.pos or vector_origin )
        ent:SetAngles( tbl.angle or angle_zero )
        ent:SetModelScale( tbl.scale or 1, 0 )
        render.SuppressEngineLighting(true)
        ent:DrawModel()
        render.SuppressEngineLighting(false)

        if ( inent != ent ) then
            ent:Remove()
        end
    end

    function SWEP:DrawInventoryItem(item, panel_ang, panel_pos, scale)
        item = item.item or item
        if not item.Model or not item.Name then return end

        -- Panel size
        local panel_w, panel_h = 512, 512

        -- Centered coordinates: (256,256) is the center, so offset from center
        local offset_x = (item.x or 256) - panel_w / 2
        local offset_y = (item.y or 256) - panel_h / 2

        -- Convert to world position
        local item_pos = panel_pos + panel_ang:Forward() * offset_x * scale
        item_pos = item_pos + panel_ang:Right() * offset_y * scale

        local item_ang = Angle(panel_ang)
        item_ang:RotateAroundAxis(item_ang:Forward(), -90)

        local modelToDraw = {
            model = item.Model,
            pos = item_pos,
            angle = item_ang,
            scale = item.Scale or 1,
        }

        RenderInventoryModel(modelToDraw)
    end

    local function AngleMod(a)
        a = a % 360
        if a < 0 then a = a + 360 end
        return a
    end

    function SWEP:HandleInventory()
        if not self.GetInventoryOpened or not self:GetInventoryOpened() then
            self.InventoryPanelPos = nil
            self.InventoryPanelAng = nil
            self.InventoryPanelOffset = nil
            self.InventoryPanelYaw = nil
            return
        end

        local ply = LocalPlayer()
        if not IsValid(ply) then return end
        local eye_pos = ply:EyePos()
        local eye_ang = ply:EyeAngles()
        local forward = eye_ang:Forward()
        
        
        if not self.InventoryPanelAng or not self.InventoryPanelOffset or not self.InventoryPanelYaw or not self.InventoryPanelPitch then
            self.InventoryPanelOffset = forward * 290
            self.InventoryPanelAng = Angle(eye_ang)
            self.InventoryPanelAng:RotateAroundAxis(self.InventoryPanelAng:Right(), 90)
            self.InventoryPanelAng:RotateAroundAxis(self.InventoryPanelAng:Up(), -90)
            self.InventoryPanelYaw = AngleMod(eye_ang.y)
            self.InventoryPanelPitch = AngleMod(eye_ang.p)
        end

        
        local currentYaw = AngleMod(eye_ang.y)
        local currentPitch = AngleMod(eye_ang.p)
        local deltaYaw = math.abs(math.AngleDifference(currentYaw, self.InventoryPanelYaw))
        local deltaPitch = math.abs(math.AngleDifference(currentPitch, self.InventoryPanelPitch))
        if deltaYaw > 90 or deltaPitch > 90 then
            self:SetInventoryOpened(false)
            net.Start("WhiteKnuckle_CloseInventory")
            net.SendToServer()
            return
        end

        
        self.InventoryPanelPos = eye_pos + self.InventoryPanelOffset

        local panel_w, panel_h = 512, 512
        local scale = 1 -- 3D2D scale

        cam.Start3D2D(self.InventoryPanelPos, self.InventoryPanelAng, scale)
            cam.IgnoreZ(true)
            surface.SetDrawColor(255, 255, 255, 255)
            surface.SetMaterial(inventory_bg)
            surface.DrawTexturedRect(-panel_w/2, -panel_h/2, panel_w, panel_h)

            -- Hand buttons
            DrawInventoryKey(keyLeftItem, -panel_w/2 + 102, -panel_h/2 + 248)
            DrawInventoryKey(keyRightItem, panel_w/2 - 110, -panel_h/2 + 249)

            -- Helper text
            local leftButton = input.LookupBinding("+attack")
            local rightButton = input.LookupBinding("+attack2")
            local spaceBetween = 25
            DrawHelperText(0, -panel_h / 2.8, ":", TEXT_ALIGN_CENTER)
            DrawHelperText(0 -  spaceBetween, -panel_h / 2.8, leftButton.." - Left Hand", TEXT_ALIGN_RIGHT)
            DrawHelperText(0 + spaceBetween, -panel_h / 2.8, "Right Hand - "..rightButton, TEXT_ALIGN_LEFT)
            
            
            local activePerks = self:GetActivePerksList()
            if #activePerks > 0 then
                local perkIconSize = 32
                local perkSpacing = 12
                local maxPerRow = 6
                local totalRows = math.ceil(#activePerks / maxPerRow)
                
                
                local bottomOffset = -219
                
                
                local hoveredPerkIndex = nil
                local hoveredPerkName = nil
                
                local eye_dir = ply:EyeAngles():Forward()
                local panel_pos = self.InventoryPanelPos
                local panel_ang = self.InventoryPanelAng
                local panel_normal = panel_ang:Up()
                local denom = panel_normal:Dot(eye_dir)
                
                if math.abs(denom) > 0.0001 then
                    local t = panel_normal:Dot(panel_pos - eye_pos) / denom
                    if t > 0 then
                        local hit_pos = eye_pos + eye_dir * t
                        local local_pos = WorldToLocal(hit_pos, Angle(0,0,0), panel_pos, panel_ang)
                        local mouseX = (local_pos.x / scale) + panel_w / 2
                        local mouseY = (-local_pos.y / scale) + panel_h / 2
                        
                        for i, perkName in ipairs(activePerks) do
                            local row = math.floor((i - 1) / maxPerRow)
                            local col = (i - 1) % maxPerRow
                            
                            local itemsInRow = math.min(maxPerRow, #activePerks - row * maxPerRow)
                            local rowWidth = itemsInRow * (perkIconSize + perkSpacing) - perkSpacing
                            local startX = -rowWidth / 2
                            
                            local x = startX + col * (perkIconSize + perkSpacing) + panel_w / 2
                            
                            local y = bottomOffset - row * (perkIconSize + perkSpacing) + panel_h / 2
                            
                            if mouseX >= x and mouseX <= x + perkIconSize and
                               mouseY >= y and mouseY <= y + perkIconSize then
                                hoveredPerkIndex = i
                                hoveredPerkName = perkName
                            end
                        end
                    end
                end
                
                
                for i, perkName in ipairs(activePerks) do
                    local row = math.floor((i - 1) / maxPerRow)
                    local col = (i - 1) % maxPerRow
                    
                    local itemsInRow = math.min(maxPerRow, #activePerks - row * maxPerRow)
                    local rowWidth = itemsInRow * (perkIconSize + perkSpacing) - perkSpacing
                    local startX = -rowWidth / 2
                    
                    local x = startX + col * (perkIconSize + perkSpacing)
                    
                    local y = bottomOffset - row * (perkIconSize + perkSpacing)
                    
                    local isHovered = (hoveredPerkIndex == i)
                    local alpha = isHovered and 255 or 180
                    
                    surface.SetDrawColor(255, 255, 255, alpha)
                    surface.SetMaterial(GetPerkIcon(perkName))
                    surface.DrawTexturedRect(x, y, perkIconSize, perkIconSize)
                end
                
                
                if hoveredPerkName then
                    local perkDesc = self:GetPerkDescription(hoveredPerkName) or "No description available"
                    
                    local descLines = {}
                    for line in perkDesc:gmatch("[^\n]+") do
                        table.insert(descLines, line)
                    end
                    
                    surface.SetFont("WK_PerkName")
                    local nameW, nameH = surface.GetTextSize(hoveredPerkName)
                    
                    surface.SetFont("WK_PerkDesc")
                    local maxDescW = 0
                    local descTotalH = 0
                    local descLineHeights = {}
                    for _, line in ipairs(descLines) do
                        local w, h = surface.GetTextSize(line)
                        if w > maxDescW then maxDescW = w end
                        table.insert(descLineHeights, h)
                        descTotalH = descTotalH + h + 2
                    end
                    descTotalH = descTotalH - 2
                    
                    
                    local textY = -panel_h / 2 + -20
                    
                    if totalRows == 2 then
                        textY = -panel_h / 2 + -70
                    elseif totalRows == 3 then
                        textY = -panel_h / 2 + -120
                    elseif totalRows == 4 then
                        textY = -panel_h / 2 + -170
                    end
                    
                    
                    draw.DrawText(hoveredPerkName, "WK_PerkName", 0, textY, Color(255, 255, 255, 255), TEXT_ALIGN_CENTER)
                    
                    local descY = textY + nameH + 6
                    for idx, line in ipairs(descLines) do
                        draw.DrawText(line, "WK_PerkDesc", 0, descY, Color(255, 255, 255, 200), TEXT_ALIGN_CENTER)
                        descY = descY + descLineHeights[idx] + 2
                    end
                end
            end
            
            
            for _, item in pairs(self.Inventory) do
                self:DrawInventoryItem(item, self.InventoryPanelAng, self.InventoryPanelPos, scale)
            end

            cam.IgnoreZ(false)
        cam.End3D2D()
    end

    function SWEP:InventoryItemAtLook()
        local ply = LocalPlayer()
        if not IsValid(ply) then return nil end
        if not self.InventoryPanelPos or not self.InventoryPanelAng then return nil end

        local panel_w, panel_h = 512, 512
        local scale = 1

        local eye_pos = ply:EyePos()
        local eye_dir = ply:EyeAngles():Forward()

        local panel_pos = self.InventoryPanelPos
        local panel_ang = self.InventoryPanelAng
        local panel_normal = panel_ang:Up()
        local denom = panel_normal:Dot(eye_dir)
        if math.abs(denom) < 0.0001 then return nil end

        local t = panel_normal:Dot(panel_pos - eye_pos) / denom
        if t < 0 then return nil end

        local hit_pos = eye_pos + eye_dir * t

        local local_pos = WorldToLocal(hit_pos, Angle(0,0,0), panel_pos, panel_ang)
        local x = (local_pos.x / scale) + panel_w / 2
        local y = (-local_pos.y / scale) + panel_h / 2

        local closest, closest_dist = nil, 32
        for idx, item in pairs(self.Inventory) do
            item = item.item or item
            local dist = math.sqrt((x - item.x)^2 + (y - item.y)^2)
            if dist < closest_dist then
                closest = idx
                closest_dist = dist
            end
        end

        return closest
    end

    function SWEP:TryPickupInventoryItem(hand)
        if not self:GetInventoryOpened() then return end
        if hand == "left" then
            if not self:IsLeftHandEmpty() then return end
        end

        if hand == "right" then
            if not self:IsRightHandEmpty() then return end
        end

        local idx = self:InventoryItemAtLook()
        if idx then
            net.Start("WhiteKnuckle_PickupFromInventory")
                net.WriteBool(hand == "left")
                net.WriteInt(idx, 32)
            net.SendToServer()

            local item = self.Inventory[idx]
            if not item or table.IsEmpty(item) then return end
            if item then
                self:PickupFromInventory(item, hand)
            end
        end
    end
end

function SWEP:GetLeftHandItem()
    return self.LeftHandItem
end

function SWEP:IsLeftHandEmpty()
    return not self.LeftHandItem or table.IsEmpty(self.LeftHandItem)
end

function SWEP:IsRightHandEmpty()
    return not self.RightHandItem or table.IsEmpty(self.RightHandItem)
end

function SWEP:GetRightHandItem()
    return self.RightHandItem
end

SWEP.AnimFuncLeft = nil
SWEP.AnimFuncRight = nil

function SWEP:PickupItem(ent, hand)
    if not ent or not IsValid(ent) then return end
    if not hand then return end
    ent:OnPickup(self:GetOwner(), hand)

    if hand == "left" then
        self.LeftHandItem = ent:GetItemData()
    elseif hand == "right" then
        self.RightHandItem = ent:GetItemData()
    end

    if SERVER then
        ent:Remove()
    end
end

function SWEP:PickupFromInventory(item, hand)
    if not hand then return end
    local index = item.id
    if not index then return end
    item = item.item or item
    if not item or table.IsEmpty(item) then return end
    
    item:OnPickup(self:GetOwner(), hand)

    if hand == "left" then
        self.LeftHandItem = item
    elseif hand == "right" then
        self.RightHandItem = item
    end

    self.Inventory[index] = nil
end

function SWEP:UseItem(hand)
    if not hand then return end
    if self.GetInventoryOpened and self:GetInventoryOpened() then return end
    
    local leftItem
    local rightItem

    if hand == "left" and not self:IsLeftHandEmpty() then
        leftItem = self:GetLeftHandItem()
    elseif hand == "right" and not self:IsRightHandEmpty() then
        rightItem = self:GetRightHandItem()
    end

    if leftItem and not leftItem.MultiUse then
        if (leftItem and leftItem.Used) or (rightItem and rightItem.Used) then
            return
        end
    end

    if leftItem and leftItem.OnItemUse then
        leftItem.OnItemUse(nil, self, hand)
    elseif rightItem and rightItem.OnItemUse then
        rightItem.OnItemUse(nil, self, hand)
    end

    if not self:IsLeftHandEmpty() and leftItem then
        self.LeftHandItem.Used = true
    end
end

function SWEP:RemoveItem(hand)
    if hand == "left" then
        self.LeftHandItem = {}
    elseif hand == "right" then
        self.RightHandItem = {}
    end
end

function SWEP:PlaceInInventory(hand)
    if not hand then return end
    if not self.GetInventoryOpened or not self:GetInventoryOpened() then return end

    local item
    if hand == "left" then
        item = self.LeftHandItem
    elseif hand == "right" then
        item = self.RightHandItem
    end

    if not item or not item.Name or not item.Model then return end

    local ply = self:GetOwner()
    if not IsValid(ply) then return end

    if CLIENT then
        local panel_pos = self.InventoryPanelPos
        local panel_ang = self.InventoryPanelAng
        local panel_w, panel_h = 512, 512
        local scale = 1

        local eye_pos = ply:EyePos()
        local eye_dir = ply:EyeAngles():Forward()

        local panel_normal = panel_ang:Up()
        local denom = panel_normal:Dot(eye_dir)
        if math.abs(denom) < 0.0001 then return end

        local t = panel_normal:Dot(panel_pos - eye_pos) / denom
        if t < 0 then return end

        local hit_pos = eye_pos + eye_dir * t

        local local_pos = WorldToLocal(hit_pos, Angle(0,0,0), panel_pos, panel_ang)
        local x = (local_pos.x / scale) + panel_w / 2
        local y = (-local_pos.y / scale) + panel_h / 2

        x = math.Clamp(x, 0, panel_w)
        y = math.Clamp(y, 0, panel_h)

        item.x = x
        item.y = y
        item.scale = scale

        table.insert(self.Inventory, {
            item = item.Item or item,
            angle = item.Angle or Angle(0, 0, 0),
            id = #self.Inventory + 1,
        })
    else
        table.insert(self.Inventory, {
            item = item.Item or item,
            id = #self.Inventory + 1,
        })
    end

    self:RemoveItem(hand)
end

function SWEP:GetItemFromInventory(id)
    if not id or not self.Inventory[id] then return nil end
    local item = self.Inventory[id]
    return item
end

if SERVER then
    util.AddNetworkString("WhiteKnuckle_CloseInventory")
    net.Receive("WhiteKnuckle_CloseInventory", function(len, ply)
        local wep = ply:GetActiveWeapon()
        if IsValid(wep) and wep.GetClass and wep:GetClass() == "white_knuckle" then
            wep:SetInventoryOpened(false)
        end
    end)

    util.AddNetworkString("WhiteKnuckle_PickupFromInventory")
    net.Receive("WhiteKnuckle_PickupFromInventory", function(len, ply)
        local wep = ply:GetActiveWeapon()
        if not IsValid(wep) or wep.GetClass and wep:GetClass() ~= "white_knuckle" then return end
        if not wep.GetInventoryOpened or not wep:GetInventoryOpened() then return end
        local hand = net.ReadBool() and "left" or "right"
        if hand ~= "left" and hand ~= "right" then return end

        local idx = net.ReadInt(32)
        local item = wep:GetItemFromInventory(idx)
        if not item then return end

        wep:PickupFromInventory(item, hand)
    end)
end