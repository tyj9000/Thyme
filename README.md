# Thyme

A lightweight Lua time utility for timers, scheduling, timelines, and coroutines. Works great with **LÖVE (love2d)** but can also be used standalone.

---

## Installation

```lua
local Thyme = require("thyme")
```

---

## API Overview

### Timers & Scheduling

* **`Thyme.wait(sec, callback)`** → Run callback after `sec` seconds.
* **`Thyme.schedule(every, callback)`** → Run repeatedly every `every` seconds. Returns a handle with `cancel()`.
* **`Thyme.update(dt)`** → Must be called each frame (e.g. in `love.update`).

**Example:**

```lua
Thyme.wait(2, function() print("2 seconds later!") end)
local task = Thyme.schedule(1, function() print("every 1s") end)
```

### Timelines

Build sequences of waits and actions.

```lua
local t = Thyme.timeline()
    :wait(1)
    :after(function() print("step 1") end)
    :wait(2)
    :after(function() print("step 2") end)
    :loop()

-- in love.update
function love.update(dt)
    Thyme.update(dt)
    t:update(dt)
end
```

Methods: `wait(sec)`, `after(cb)`, `loop()`, `pause()`, `resume()`

### Coroutines

* **`Thyme.yield(fn)`** → Run coroutine-wrapped function.
* **`Thyme.sleep(sec)`** → Sleep inside coroutine.
* **`Thyme.tick()`** → Sleep for one frame.

**Example:**

```lua
Thyme.yield(function()
    print("Start")
    Thyme.sleep(1)
    print("1s later")
end)
```

### Helpers

* **`Thyme.formatTime(sec)`** → `(h, m, s)`
* **`Thyme.formatClock(sec)`** → `"HH:MM:SS"`
* **`Thyme.osTime()`** → Current epoch seconds.
* **`Thyme.date()`** → `(day, month, year)`
* **`Thyme.timeStamp()`** → ISO timestamp.
* **`Thyme.frameClock(fps)`** → Frame delta.
* **`Thyme.profile(fn)`** → Run and return execution time.
* **`Thyme.formatDelta(sec)`** → Human-readable `"time ago"` string.
* **`Thyme.timeout(sec)`** → Returns closure that becomes `true` after `sec`.
* **`Thyme.countdown(sec)`** → Stateful countdown function.
* **`Thyme.since(timestamp)`** → Seconds since timestamp.

**Example:**

```lua
print(Thyme.formatClock(3661)) -- 01:01:01
print(Thyme.formatDelta(90))   -- 1m ago
```

### Timer Table (Independent Manager)

```lua
local manager = Thyme.timerTable()
manager:add(2, function() print("done") end)
manager:update(dt)
```

---

## Version

* `Thyme.getVersion()` → Returns string version.
* `Thyme._VERSION` → Version constant.

---

## License

MIT License
