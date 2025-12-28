-- Twine.lua (Max Performance Edition)
local Twine = {}
Twine.__index = Twine

-------------------------------------------------
-- PERFORMANCE LOCALIZATION
-------------------------------------------------
local math_min  = math.min
local math_cos  = math.cos
local math_sin  = math.sin
local math_pi   = math.pi
local math_sqrt = math.sqrt
local type      = type
local ipairs    = ipairs
local pairs     = pairs
local setmetatable = setmetatable
local getmetatable = getmetatable
local table_insert = table.insert
local table_remove = table.remove

-------------------------------------------------
-- FAST EASING LIBRARY
-------------------------------------------------
-- Localizing functions makes them eligible for LuaJIT's fastest compilation path
local function Linear(t) return t end
local function QuadIn(t) return t * t end
local function QuadOut(t) return t * (2 - t) end
local function QuadInOut(t)
    return t < 0.5 and 2 * t * t or -1 + (4 - 2 * t) * t
end
local function CubicIn(t) return t * t * t end
local function CubicOut(t) return 1 + (t - 1)^3 end
local function CubicInOut(t)
    return t < 0.5 and 4 * t * t * t or (t - 1) * (2 * t - 2)^2 + 1
end
local function SineIn(t) return 1 - math_cos(t * (math_pi * 0.5)) end
local function SineOut(t) return math_sin(t * (math_pi * 0.5)) end
local function BackIn(t)
    local s = 1.70158
    return t * t * ((s + 1) * t - s)
end
local function BackOut(t)
    local s = 1.70158
    t = t - 1
    return t * t * ((s + 1) * t + s) + 1
end
local function ElasticOut(t)
    if t == 0 or t == 1 then return t end
    local p = 0.3
    local s = p / 4
    return (2 ^ (-10 * t) * math_sin((t - s) * (2 * math_pi) / p) + 1)
end

local Easings = {
    Linear = Linear, QuadIn = QuadIn, QuadOut = QuadOut, QuadInOut = QuadInOut,
    CubicIn = CubicIn, CubicOut = CubicOut, CubicInOut = CubicInOut,
    SineIn = SineIn, SineOut = SineOut, BackIn = BackIn, BackOut = BackOut,
    ElasticOut = ElasticOut
}

-------------------------------------------------
-- SIGNAL SYSTEM (Optimized)
-------------------------------------------------
local function newSignal()
    local signal = { _connections = {}, _hasLifetime = false }

    function signal:Connect(fn)
        local connection = {
            fn = fn, signal = self, disconnected = false,
            lifetime = nil, elapsed = 0
        }
        function connection:Disconnect()
            if self.disconnected then return end
            self.disconnected = true
            for i, c in ipairs(self.signal._connections) do
                if c == self then
                    table_remove(self.signal._connections, i)
                    break
                end
            end
        end
        table_insert(self._connections, connection)
        return connection
    end

    function signal:Once(fn)
        local c
        c = self:Connect(function(...)
            fn(...)
            c:Disconnect()
        end)
        return c
    end

    function signal:Fire(...)
        local conns = self._connections
        for i = 1, #conns do
            local c = conns[i]
            if not c.disconnected then c.fn(...) end
        end
    end

    function signal:_update(dt)
        if not self._hasLifetime then return end
        local conns = self._connections
        for i = #conns, 1, -1 do
            local c = conns[i]
            if c.lifetime then
                c.elapsed = c.elapsed + dt
                if c.elapsed >= c.lifetime then c:Disconnect() end
            end
        end
    end

    function signal:DisconnectAll()
        local conns = self._connections
        for i = #conns, 1, -1 do conns[i]:Disconnect() end
        self._hasLifetime = false
    end

    return signal
end

-------------------------------------------------
-- INTERPOLATION HELPERS
-------------------------------------------------
local function snapshotValues(obj, target, out)
    for k, v in pairs(target) do
        if type(v) == "table" then
            out[k] = {}
            snapshotValues(obj[k], v, out[k])
        else
            out[k] = obj[k]
        end
    end
end

local function interpolateTable(dst, target, start, alpha)
    for k, v in pairs(target) do
        local sv = start[k]
        if type(v) == "table" then
            interpolateTable(dst[k], v, sv, alpha)
        else
            dst[k] = sv + (v - sv) * alpha
        end
    end
end

-------------------------------------------------
-- TWINE CORE
-------------------------------------------------
Twine.ActiveTweens = setmetatable({}, { __mode = "v" })
Twine._pool = {}

-- Pre-warm pool (Adjust size based on your game's complexity)
for i = 1, 64 do
    table_insert(Twine._pool, setmetatable({}, Twine))
end

function Twine.newTween(object, duration, easing, target, autoReset, resetValues)
    local self = table_remove(Twine._pool) or setmetatable({}, Twine)

    self.Object = object
    self.Duration = duration
    self.Target = target
    self.AutoReset = autoReset or false
    self.ResetValues = resetValues
    
    -- Performance: Store the function itself, not the string name
    self._easingFunc = Easings[easing] or Linear

    self.Elapsed = 0
    self.Playing = false
    self.Paused = false
    self.Reversed = false
    self.Looping = false
    self.StartValues = nil

    self.Started = self.Started or newSignal()
    self.Completed = self.Completed or newSignal()

    return self
end

local function valid(self)
    return getmetatable(self) == Twine
end

function Twine:Play()
    if not valid(self) or self.Playing then return end
    if not self.StartValues then
        self.StartValues = {}
        snapshotValues(self.Object, self.Target, self.StartValues)
    end
    self.Elapsed, self.Playing, self.Paused, self.Reversed = 0, true, false, false
    table_insert(Twine.ActiveTweens, self)
    self.Started:Fire()
end

function Twine:ReversePlay()
    if not valid(self) or self.Playing then return end
    if not self.StartValues then
        self.StartValues = {}
        snapshotValues(self.Object, self.Target, self.StartValues)
    end
    self.Elapsed, self.Playing, self.Paused, self.Reversed = 0, true, false, true
    table_insert(Twine.ActiveTweens, self)
    self.Started:Fire()
end

function Twine:Stop()
    if not valid(self) or not self.Playing then return end
    self.Playing = false
    self.Completed:Fire()
    if self.AutoReset and self.ResetValues then
        for k, v in pairs(self.ResetValues) do self.Object[k] = v end
    end
end

function Twine:DisconnectAll()
    if not valid(self) then return end
    self.Playing, self.Paused, self.Looping = false, false, false
    if self.Started then self.Started:DisconnectAll() end
    if self.Completed then self.Completed:DisconnectAll() end
    self.Object, self.Target, self.StartValues, self.ResetValues = nil, nil, nil, nil
    setmetatable(self, nil)
    table_insert(Twine._pool, self)
end

-------------------------------------------------
-- UPDATE LOOP (Critical Path)
-------------------------------------------------
function Twine:update(dt)
    if not self.Playing or self.Paused then return end

    self.Elapsed = self.Elapsed + dt
    local alpha = math_min(self.Elapsed / self.Duration, 1)
    
    -- CALLING LOCALIZED FUNCTION REFERENCE (Fastest)
    local eased = self._easingFunc(alpha)

    if self.Reversed then
        interpolateTable(self.Object, self.StartValues, self.Target, 1 - eased)
    else
        interpolateTable(self.Object, self.Target, self.StartValues, eased)
    end

    if alpha >= 1 then
        if self.Looping then
            self.Elapsed = 0
            self.Started:Fire()
        else
            self:Stop()
        end
    end
end

function Twine.updateAll(dt)
    local active = Twine.ActiveTweens
    for i = #active, 1, -1 do
        local t = active[i]
        if t then
            t:update(dt)
            t.Started:_update(dt)
            t.Completed:_update(dt)
        else
            table_remove(active, i)
        end
    end
end

return Twine
