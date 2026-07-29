AddCSLuaFile()

// BASE NPC ENTITIES
ENT.Type            = "anim"
ENT.Base            = "base_anim"
ENT.PrintName = "White Knuckle Item"
ENT.Author = "Stoneman"
ENT.Category = "Stoneman"
ENT.Spawnable			= false
ENT.AdminSpawnable		= false
ENT.AutomaticFrameAdvance = true
ENT.RenderGroup = RENDERGROUP_BOTH
ENT.Model = "models/props_junk/PopCan01a.mdl"

ENT.IsWhiteKnuckleItem = true
ENT.ItemSprite = Material("whiteknuckle/item/Item_Bean_Sheet.png")

function ENT:Initialize()
	self:SetModel(self.Model)
	self:PhysicsInit(SOLID_VPHYSICS)
	self:SetMoveType(MOVETYPE_VPHYSICS)
	self:SetSolid(SOLID_VPHYSICS)

	local phys = self:GetPhysicsObject()
	if IsValid(phys) then
		phys:Wake()
	end

	self:SetupDataTables()
end

function ENT:SetupDataTables()
	self:BaseDataTBL()
end

function ENT:OnSetupDataTables()
end

function ENT:BaseDataTBL()
	self:AddDT( "Entity", "Enemy")

	if SERVER then
		// idk
	end

	self:OnSetupDataTables()
end

// Based off luna's DTs, pretty nifty, thanks Luna!
function ENT:AddDT( types, name, data )
	if not self.DataTBL then self.DataTBL = {} end

	if self.DataTBL[ types ] then
		self.DataTBL[ types ] = self.DataTBL[ types ] + 1
	else
		self.DataTBL[ types ] = 0
	end

	self:NetworkVar( types, self.DataTBL[ types ], name, data )
end

function ENT:OnPickup(ply, hand)

end

function ENT:GetUniqueData()
	return {}
end

// Sends item data to hands.
function ENT:GetItemData()
	// Global data for all items are sent here.
	local uniqueData = self:GetUniqueData()
	return {
        Name = self.PrintName,
        Sprite = self.ItemSprite,
        Model = self.Model,
        Scale = 7,
        OnItemUse = self.OnItemUse,
        OnPickup = self.OnPickup,
	}
end

function ENT:OnItemUse()
	// Just disappears.
end