-- Shared gold palette for the liberation survey arrows and action prompt.
local P={period=1.2,idle={r=235,g=185,b=35},low={r=250,g=210,b=45},high={r=255,g=245,b=140},color_mode=0}
function P.pulse(phase)
    return .5+.5*math.cos(phase*2*math.pi/P.period)
end
function P.channel(channel,active,pulse)
    if not active then return P.idle[channel] end
    local low,high=P.low[channel],P.high[channel]
    return math.min(high,math.floor((low+(high-low)*pulse)/5+.5)*5)
end
return P
