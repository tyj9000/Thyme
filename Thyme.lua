local Thyme = {}

local scheduled = {}
local timers = {}

-- Wait and trigger after delay
function Thyme.wait(sec, callback)
    table.insert(timers, {t = 0, delay = sec, cb = callback})
end

-- Format seconds to h, m, s
function Thyme.formatTime(sec)
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = math.floor(sec % 60)
    return h, m, s
end

-- Format seconds as HH:MM:SS
function Thyme.formatClock(sec)
    local h, m, s = Thyme.formatTime(sec)
    return string.format("%02d:%02d:%02d", h, m, s)
end

-- Returns OS time in seconds
function Thyme.osTime()
    return os.time()
end

-- Returns day, month, year
function Thyme.date()
    local t = os.date("*t")
    return t.day, t.month, t.year
end

-- Returns ISO timestamp
function Thyme.timeStamp()
    return os.date("%Y-%m-%d %H:%M:%S")
end

-- Frame clock — delta per frame
function Thyme.frameClock(fps)
    return 1 / fps
end

-- Function profiler
function Thyme.profile(fn)
    local start = os.clock()
    fn()
    local finish = os.clock()
    return finish - start
end

-- Format "time ago"
function Thyme.formatDelta(sec)
    if sec < 60 then return string.format("%ds ago", sec)
    elseif sec < 3600 then return string.format("%dm ago", math.floor(sec / 60))
    elseif sec < 86400 then return string.format("%dh ago", math.floor(sec / 3600))
    else return string.format("%dd ago", math.floor(sec / 86400)) end
end

-- Timeout closure
function Thyme.timeout(sec)
    local t = 0
    return function(dt)
        t = t + dt
        if t >= sec then return true end
        return false
    end
end

-- Timeline system (with safe naming)
function Thyme.timeline()
    local tline = {
        events = {},
        originalEvents = {},
        time = 0,
        looped = false,
        paused = false
    }

    function tline:wait(sec)
        local e = {type="wait", delay=sec}
        table.insert(self.events, e)
        table.insert(self.originalEvents, e)
        return self
    end

    function tline:after(cb)
        local e = {type="call", cb=cb}
        table.insert(self.events, e)
        table.insert(self.originalEvents, e)
        return self
    end

    function tline:loop()
        self.looped = true
        return self
    end

    function tline:pause()
        self.paused = true
        return self
    end

    function tline:resume()
        self.paused = false
        return self
    end

    function tline:update(dt)
        if self.paused then return end
        self.time = self.time + dt
        while #self.events > 0 do
            local e = self.events[1]
            if e.type == "wait" then
                if self.time >= e.delay then
                    self.time = self.time - e.delay
                    table.remove(self.events, 1)
                else
                    break
                end
            elseif e.type == "call" then
                local ok, err = pcall(e.cb)
                if not ok then print("Timeline error:", err) end
                table.remove(self.events, 1)
            end
        end
        if self.looped and #self.events == 0 then
            self.time = 0
            for _, e in ipairs(self.originalEvents) do
                table.insert(self.events, e)
            end
        end
    end

    return tline
end


-- Returns delta time (call from love.update)
function Thyme.update(dt)
    -- Wait timers
    for i = #timers, 1, -1 do
        local timer = timers[i]
        timer.t = timer.t + dt
        if timer.t >= timer.delay then
            local ok, err = pcall(timer.cb)
            if not ok then print("Timer error:", err) end
            table.remove(timers, i)
        end
    end

    -- Scheduled loops
    for i = #scheduled, 1, -1 do
        local task = scheduled[i]
        if not task.active then
            table.remove(scheduled, i)
        else
            task.elapsed = task.elapsed + dt
            if task.elapsed >= task.every then
                local ok, err = pcall(task.cb, task.elapsed)
                if not ok then print("Schedule error:", err) end
                task.elapsed = 0
            end
        end
    end
end

-- Repeated calls every interval
function Thyme.schedule(every, callback)
    local task = {every = every, cb = callback, elapsed = 0, active = true}
    table.insert(scheduled, task)
    return {
        cancel = function()
            task.active = false
        end
    }
end

-- Seconds since timestamp
function Thyme.since(t)
    return os.difftime(os.time(), t)
end

-- Timer manager (experimental)
function Thyme.timerTable()
    return {
        timers = {},
        add = function(self, sec, cb)
            table.insert(self.timers, {t = 0, delay = sec, cb = cb})
        end,
        update = function(self, dt)
            for i = #self.timers, 1, -1 do
                local t = self.timers[i]
                t.t = t.t + dt
                if t.t >= t.delay then
                    local ok, err = pcall(t.cb)
                    if not ok then print("TimerTable error:", err) end
                    table.remove(self.timers, i)
                end
            end
        end
    }
end

-- Yield wrapper to run a coroutine block
function Thyme.yield(fn)
    coroutine.wrap(fn)()
end

-- Sleep within coroutine context
function Thyme.yieldSleep(secs)
    local co = coroutine.running()
    if not co then error("Thyme.yieldSleep must be called inside a coroutine") end
    Thyme.wait(secs, function()
        coroutine.resume(co)
    end)
    coroutine.yield()
end

-- Alias for yieldSleep
Thyme.sleep = Thyme.yieldSleep

-- Countdown timer (returns a stateful function)
function Thyme.countdown(sec)
    local timeLeft = sec
    return function(dt)
        timeLeft = math.max(0, timeLeft - dt)
        return timeLeft
    end
end

-- One-frame coroutine delay
function Thyme.tick()
    Thyme.sleep(0)
end

-- Version
function Thyme.getVersion()
    return "Thyme v1.0.1"
end

Thyme._VERSION = "1.0.1"

return Thyme
