local luft = require "./tests/packages/luft"

local function noop()
end

local function classStub()
    return setmetatable({}, {
        __index = function(_, key)
            if key == "RackSalvoFiringState" then
                return { Main = noop }
            end
            return noop
        end,
    })
end

local moduleStub = setmetatable({}, {
    __index = function()
        return classStub()
    end,
})

import = function(path)
    if path == "/lua/sim/units/SpeedMultiplier.lua" then
        dofile("./lua/sim/units/SpeedMultiplier.lua")
        return { AdjustSpeedMultiplier = AdjustSpeedMultiplier }
    end

    local module = moduleStub
    if path == "/lua/sim/units/amphibiouslandunit.lua" then
        module.AmphibiousLandUnit = setmetatable({ OnLayerChange = noop }, { __call = noop })
    elseif path == "/lua/sim/units/hoverlandunit.lua" then
        module.HoverLandUnit = setmetatable({ OnLayerChange = noop }, { __call = noop })
    end

    return module
end

ClassUnit = function()
    return function(unit)
        return unit
    end
end

ClassWeapon = function()
    return function(weapon)
        return weapon
    end
end

State = ClassWeapon
ForkThread = function()
    return {}
end
CreateAttachedEmitter = function()
    return {}
end

local trash = {
    Add = function(_, item)
        return item
    end,
    Destroy = noop,
}

local function unit(physics)
    return {
        Blueprint = { Physics = physics },
        Trash = trash,
        TrashSniperFx = trash,
        SetSpeedMult = function(self, multiplier)
            self.speedMultiplier = multiplier or 1
            if self.speedMultiplier > 0 and self.speedMultiplier < 1 then
                self.speedMultiplier = self.speedMultiplier * self.speedMultiplier
            end
        end,
        DisableUnitIntel = noop,
        EnableUnitIntel = noop,
        SetWeaponEnabledByLabel = noop,
    }
end

local function expectSpeedMultiplier(description, actual, expected)
    luft.test(description, function()
        if expected == nil then
            luft.expect(actual).to.be.equal(nil)
        else
            luft.expect(actual).to.be.close.to(expected)
        end
    end)
end

dofile("./units/URS0201/URS0201_script.lua")
dofile("./units/XSB3202/XSB3202_script.lua")
dofile("./units/XSS0201/XSS0201_script.lua")
dofile("./units/XSL0305/XSL0305_script.lua")
dofile("./units/XRL0403/XRL0403_script.lua")
dofile("./lua/sim/units/SlowAmphibiousLandUnit.lua")
dofile("./lua/sim/units/SlowHoverLandUnit.lua")

local destroyer = unit({ LandSpeedMultiplier = 0.25 })
URS0201.LayerChangeTrigger(destroyer, "Land", "Water")
expectSpeedMultiplier("Destroyer land multiplier", destroyer.speedMultiplier, 0.25)

local hover = unit({ WaterSpeedMultiplier = 0.25 })
SlowHoverLandUnit.OnLayerChange(hover, "Water", "Land")
expectSpeedMultiplier("Hover water multiplier", hover.speedMultiplier, 0.25)
SlowHoverLandUnit.OnLayerChange(hover, "Land", "Water")
expectSpeedMultiplier("Hover land speed reset", hover.speedMultiplier, 1)

local amphibious = unit({ WaterSpeedMultiplier = 0.25 })
SlowAmphibiousLandUnit.OnLayerChange(amphibious, "Seabed", "Water")
expectSpeedMultiplier("Amphibious water multiplier", amphibious.speedMultiplier, 0.25)
SlowAmphibiousLandUnit.OnLayerChange(amphibious, "Land", "Seabed")
expectSpeedMultiplier("Amphibious land speed reset", amphibious.speedMultiplier, 1)

local submarine = unit({ SubSpeedMultiplier = 0.36 })
XSB3202.OnMotionVertEventChange(submarine, "Down", "Top")
expectSpeedMultiplier("Submarine dive multiplier", submarine.speedMultiplier, 0.36)
XSB3202.OnMotionVertEventChange(submarine, "Top", "Down")
expectSpeedMultiplier("Submarine surface speed reset", submarine.speedMultiplier, 1)

local destroyerSub = unit({ SubSpeedMultiplier = 0.36 })
XSS0201.OnMotionVertEventChange(destroyerSub, "Down", "Top")
expectSpeedMultiplier("Destroyer submarine multiplier", destroyerSub.speedMultiplier, 0.36)
XSS0201.OnStopBeingBuilt(destroyerSub, nil, nil)
expectSpeedMultiplier("Built destroyer submarine multiplier", destroyerSub.speedMultiplier, 0.36)

local sniper = unit({ LandSpeedMultiplier = 0.5, SniperModeSpeedMultiplier = 0.879 })
XSL0305.SwitchMoveMode(sniper, true)
expectSpeedMultiplier("Sniper mode combined multiplier", sniper.speedMultiplier, 0.5 * 0.879)
XSL0305.SwitchMoveMode(sniper, false)
expectSpeedMultiplier("Sniper mode movement reset", sniper.speedMultiplier, 0.5)

local fastSniper = unit({ LandSpeedMultiplier = 1.1, SniperModeSpeedMultiplier = 0.9 })
XSL0305.SwitchMoveMode(fastSniper, true)
expectSpeedMultiplier("Sniper mode multiplier above one", fastSniper.speedMultiplier, 0.99)
XSL0305.SwitchMoveMode(fastSniper, false)
expectSpeedMultiplier("Sniper mode fast speed reset", fastSniper.speedMultiplier, 1.1)

local defaultSniper = unit({ LandSpeedMultiplier = 1 })
XSL0305.SwitchMoveMode(defaultSniper, true)
expectSpeedMultiplier("Default sniper multiplier", defaultSniper.speedMultiplier, 0.75)
XSL0305.SwitchMoveMode(defaultSniper, false)
expectSpeedMultiplier("Default sniper speed reset", defaultSniper.speedMultiplier, 1)

local amphibiousHover = unit({ WaterSpeedMultiplier = 1.25 })
XRL0403.OnLayerChange(amphibiousHover, "Seabed", "Land")
expectSpeedMultiplier("Water multiplier above one", amphibiousHover.speedMultiplier, 1.25)
XRL0403.OnLayerChange(amphibiousHover, "Land", "Seabed")
expectSpeedMultiplier("Water movement reset", amphibiousHover.speedMultiplier, 1)

local normalSpeed = unit({ WaterSpeedMultiplier = 1 })
SlowHoverLandUnit.OnLayerChange(normalSpeed, "Water", "Land")
expectSpeedMultiplier("Multiplier of one unchanged", normalSpeed.speedMultiplier, 1)

local emptyMultiplier = unit({})
SlowHoverLandUnit.OnLayerChange(emptyMultiplier, "Water", "Land")
expectSpeedMultiplier("Missing multiplier unchanged", emptyMultiplier.speedMultiplier, 1)

luft.finish()
