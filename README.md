# Thyme

Thyme is a lightweight Lua timing and scheduling utility designed for use with [LÖVE](https://love2d.org/) and other Lua environments. It provides simple APIs for timers, countdowns, timelines, coroutines, and more.

## Features

- Wait/delay with callbacks
- Timeline system with chaining, looping, pause/resume
- Scheduled/repeated callbacks
- Coroutine-based sleep/yield
- Countdown timers
- Time formatting utilities

## Usage

Copy `Thyme.lua` into your project and require it:

```lua
local Thyme = require("Thyme")
```

### Basic Timer

```lua
Thyme.wait(2, function()
    print("2 seconds passed!")
end)
```

### Timeline Example

```lua
local timeline = Thyme.timeline()
    :wait(1)
    :after(function() print("1s passed") end)
    :wait(2)
    :after(function() print("3s passed") end)
    :loop()
```

In your update loop:

```lua
function love.update(dt)
    Thyme.update(dt)
    timeline:update(dt)
end
```

### Coroutine Sleep

```lua
Thyme.yield(function()
    print("Sleeping...")
    Thyme.sleep(2)
    print("Awake after 2 seconds!")
end)
```

### Countdown Timer

```lua
local countdown = Thyme.countdown(10)
function love.update(dt)
    local timeLeft = countdown(dt)
    print("Time left:", timeLeft)
end
```

## API

- `Thyme.wait(seconds, callback)`
- `Thyme.timeline()`
- `Thyme.schedule(interval, callback)`
- `Thyme.yield(fn)`
- `Thyme.sleep(seconds)` (coroutine only)
- `Thyme.countdown(seconds)`
- `Thyme.formatClock(seconds)`
- `Thyme.update(dt)`

See [main.lua](main.lua) for a full demo.

## License
MIT LICENSE
