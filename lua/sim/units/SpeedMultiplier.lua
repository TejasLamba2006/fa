--- Adjusts a requested speed multiplier for the engine's nonlinear slowdown
---@param multiplier number?
---@return number?
function AdjustSpeedMultiplier(multiplier)
    if multiplier and multiplier > 0 and multiplier < 1 then
        return math.sqrt(multiplier)
    end

    return multiplier
end
