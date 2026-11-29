# ⚽ OBS Football / Match Timer v2.0

A Lua script for OBS Studio that displays a real-time match clock on screen during live football broadcasts.

---

## 📋 Features

- ⏱ Count-up timer in **MM:SS** format
- 🔄 **Auto-stop** system aligned with football's two-half structure
- ⚙️ **Configurable half end times** (defaults: 45:00 / 90:00)
- 🔁 Smart button system for half-time and full-time states
- ⌨️ OBS **Hotkey** support
- 🎨 Black / white text color and transparent background
- ✏️ **Jump to any time** instantly (SET TIME)

---

## 🖥️ System Requirements

| Requirement | Details |
|---|---|
| OBS Studio | 27.0 or later |
| Operating System | Windows / macOS / Linux |
| Additional Libraries | None (pure Lua) |

---

## 📦 Installation

### 1. Download the Script
Save `obs-match-timer-EN.lua` to your computer.  
Example location: `C:\OBS-Scripts\` or `~/OBS-Scripts/`

### 2. Add Script to OBS
```
Tools → Scripts → + → obs-match-timer-EN.lua → Open
```

### 3. Create a Text Source in OBS
```
Sources panel → + → Text (GDI+) → Name: Timer_Text → OK
```

### 4. Select the Source in the Script Panel
In the OBS Scripts panel, select `Timer_Text` from the **Text Source** dropdown.

---

## 🎮 Usage

### State Flow

```
[START]
   │
   ▼
1st Half counts up (00:00 → 45:00*)
   │
   └─► Auto-stops at 45:00* → Half-Time
                                    │
                               [RESUME]
                                    │
                                    ▼
                           2nd Half counts up (45:00* → 90:00*)
                                    │
                                    └─► Auto-stops at 90:00* → Full Time
                                                                     │
                                                                 [START]
                                                                     │
                                                                     ▼
                                                             New Match from 00:00
```
> *Default times. Customizable in the settings panel.

---

### ⚙️ Settings Panel

| Field | Description |
|---|---|
| **Text Source** | Select your OBS text source |
| **1st Half End Time** | Leave blank for default 45:00 |
| **2nd Half End Time** | Leave blank for default 90:00 |
| **✅ Apply Half Times** | Activates the entered times |

### 🕹️ Buttons

| Button | Description |
|---|---|
| **START** | Starts the timer (1st Half or new match) |
| **PAUSE** | Pauses the timer (time is preserved) |
| **RESUME** | Starts the 2nd Half from half-time |
| **⏹ RESET** | Resets to 00:00 and stops |
| **⏱ SET** | Jumps to the entered time (e.g. 42:00) and starts from there |

### ⌨️ Hotkeys

To assign hotkeys:
```
OBS → Settings → Hotkeys
```
You can assign hotkeys to these 3 actions:
- `[Match Timer] START / PAUSE / RESUME`
- `[Match Timer] RESET (00:00)`
- `[Match Timer] Apply SET TIME`

---

## 🎨 Text Color Customization

Open the script file in a text editor and find this line:

```lua
text_color_mode = "black"   -- "black", "white", "custom"
```

| Value | Result |
|---|---|
| `"black"` | Black text |
| `"white"` | White text |
| `"custom"` | Uses the color set in OBS source settings |

---

## 🏟️ Usage Scenarios

**Standard Football Match (45/90)**
- Leave fields blank; default values are used automatically.

**Youth / Amateur Match (35/70)**
- Set 1st Half to `35:00` → 2nd Half to `70:00` → click **Apply**.

**Tournament / Custom Format (40/80)**
- Set 1st Half to `40:00` → 2nd Half to `80:00` → click **Apply**.

**Starting from Mid-Match**
- Type `42:00` in the SET TIME field and press **SET**.

---

## ❓ Frequently Asked Questions

**Q: My source doesn't appear in the text source dropdown?**  
A: Make sure the source type is `Text (GDI+)` or `Text (FreeType 2)`. After creating it, close and reopen the OBS Scripts window.

**Q: Does the timer drift when I pause and resume?**  
A: No. The script uses nanosecond precision; no time is lost during pause/resume.

**Q: Can I use the same script for multiple matches?**  
A: Yes. Just press **RESET** before each new match.

---

## 📄 License

MIT License — Free to use, modify, and share.

---

## 🤝 Contributing & Contact

For bug reports or feature suggestions, please open an issue on GitHub.
