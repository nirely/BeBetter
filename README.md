

<h1 align="center">👻 BeBetter UI 👀📸</h1>

### About:

> This is an **open-source** UI library for Roblox. Some cool features include: **key system, config, and notification system**. The main elements are: button, textbox, textlabel, colorpicker, slider, toggle+keybind, and dropdown.
> >  **RightShift → show/hide the window.**

#### How to use?

###### *You can simply use this command:*

```luau
local BeBetter = loadstring(game:HttpGet('https://raw.githubusercontent.com/nirely/BeBetter/refs/heads/main/BeBetter.luau'))()
```

###### *Or this one if you downloaded the library file to modify it (place it in workspace folder):*

```luau
local BeBetter = loadfile("./BeBetter.luau")()
```

#

### UI Preview:

<table>
  <tr>
    <td width="50%"><img src="screenshots/screenshot1.png"></td>
    <td width="50%"><img src="screenshots/screenshot2.png"></td>
  </tr>
  <tr>
    <td width="50%"><img src="screenshots/screenshot3.png"></td>
    <td width="50%"><img src="screenshots/screenshot4.png"></td>
  </tr>
</table>

#

### Documentation:

* Window 
```luau
local Window = BeBetter:CreateWindow("Name")
-- or:
local Window = BeBetter:CreateWindow({
    Name = "My Script",       -- window title (default: "BeBetter")
    ConfigName = "MyScript",  -- config/key file suffix (default: Name)
    KeySystem = false,        -- true | table (table also works as KeySettings)
    KeySettings = { ... }     -- see Key System below
})
```

* Tab
```luau
local Tab = Window:CreateTab("Main")  -- duplicate names get auto-renamed
```

* Button
```luau
local Button = Tab:CreateButton("Click me", function() end)
Button:Set("New text")
```

* Toggle + Keybind
```luau
local Toggle = Tab:CreateToggle("God Mode", function(state) end, Enum.KeyCode.G) -- key is optional
Toggle:Set(true)   Toggle.State
-- Rebind: click key button → press a key. Backspace clears, Esc cancels.
```

* TextBox
```luau
local Box = Tab:CreateTextBox("Amount", "number", function(value) end)
-- or table form: { Name, Type, PlaceholderText, CurrentValue, RemoveTextAfterFocusLost, ConfigId, Callback }
Box:Set("5")   Box:GetText()   Box:GetValue()   Box:GetType()
```

#### TextBox Types

| Type | Accepts | Good for | Callback gets |
|---|---|---|---|
| `string` *(default)* | any text | names, messages, anything | `string` |
| `number` | decimals & negatives — `3.14`, `-25` | speed, multipliers, amounts | `number` |
| `integer` | whole numbers only — `42`, `-7` | counts, levels, IDs | `number` |
| `boolean` | `true` / `false` only | on/off flags | `boolean` |
| `alnum` | letters + digits — `abc123` | codes, usernames, keys | `string` |
| `alpha` | letters only — `hello` | words, tags | `string` |

> `Type` must be a **quoted string** (`"number"`, not `number`).
> Invalid characters are blocked while typing; an invalid value on focus loss reverts to the last valid one.

* Label
```luau
local Label = Tab:CreateLabel("Info text")
Label:Set("New text")  -- auto-resizes by height
```

* Slider
```luau
local Slider = Tab:CreateSlider({
    Name = "Speed", Range = {0, 100}, Increment = 1,
    Suffix = "%", CurrentValue = 50, ConfigId = "speed",
    Callback = function(v) end,
})
Slider:Set(75)   Slider.Value
```

* Colorpicker
```luau
local CP = Tab:CreateColorPicker({
    Name = "Aura", Color = Color3.fromRGB(50, 220, 255),
    ConfigId = "aura", Callback = function(color) end,
})
CP:Set(Color3.fromRGB(255, 0, 0))   CP.Color
```

* Dropdown
```luau
local DD = Tab:CreateDropdown({
    Name = "Mode", Options = {"Fast", "Safe"}, CurrentOption = "Fast",
    ConfigId = "mode", Callback = function(option) end,
})
DD:Set("Safe")   DD:Refresh({"A", "B"})   DD.CurrentOption
```

* Notifications
```luau
BeBetter:Notify("Title", "Content", 4)   -- simple form

BeBetter:Notify({
    Title = "Title", Content = "Content",
    Duration = 4,            -- 0 = sticky (click to close)
    Color = Color3.fromRGB(50, 220, 255),
    Corner = "BottomRight",  -- TopLeft/TopRight/BottomLeft/BottomRight or tl/tr/bl/br
    MaxNotifications = 4,    -- 0 = unlimited
})

local n = BeBetter:Notify("Hi", "There")
n.Dismiss()                  -- close manually
BeBetter:ClearNotifications()
Window:Notify(...)           -- works too
```

* Key System
```luau
KeySystem = true,            -- or pass this whole table as KeySystem
KeySettings = {
    Title = "My Script",
    Subtitle = "Enter the key.",
    Note = "any note",
    FileName = "MyScript",   -- saved-key file suffix
    MaxAttempts = 5,         -- 1..999
    SaveKey = true,          -- remember valid key between sessions
    AllowClose = true,       -- show X button
    KickOnFail = true,       -- kick when attempts run out
    GrabKeyFromSite = false, -- Key = URLs, keys fetched line-by-line
    Key = "SECRET",          -- string | {"K1", "K2"} | function(input) return true end
}
```

#

### About Config:

**Automatic** — no extra code.
Needs writefile / readfile / isfile **(silently disabled otherwise)**.
Saves: toggles + keybinds, textboxes, sliders, colors, dropdowns.
File: BeBetter_<PlaceId>_\<ConfigName\>.json — asks to load on start.

### Good to know:

* Bad argument → warning + safe fallback; invalid call returns a dummy object, script never crashes.
* One window at a time → creating a new one destroys the previous.
* The key and config are saved in the workspace folder on your PC. The key is saved only if this option is enabled: (KeySettings.SaveKey = true)
* The key is stored in encrypted form! 

