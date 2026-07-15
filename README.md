

# presence

**Keep your Windows PC awake — only when you're away.**

Native PowerShell · Zero dependencies · One command to run

  


[Windows](https://www.microsoft.com/windows)
[PowerShell](https://learn.microsoft.com/powershell/)
[License](https://creativecommons.org/publicdomain/zero/1.0/)

  


[Quick Start](#-quick-start) ·
[Options](#-options) ·
[Examples](#-examples) ·
[Startup](#-run-at-startup) ·
[How It Works](#-how-it-works)



---



## ✨ What is this?

**presence** is a lightweight Windows utility that simulates mouse or keyboard activity when you've been idle — so your PC stays awake on Teams, Slack, remote desktop, or anywhere that tracks activity.

It does **nothing** while you're actively using your computer. When you step away, it kicks in automatically.

> Inspired by the excellent [keep-presence](https://github.com/carrot69/keep-presence) project — rebuilt from the ground up for Windows with native APIs.

---



## 🚀 Why presence?


|                      | [keep-presence](https://github.com/carrot69/keep-presence) | **presence**                          |
| -------------------- | ---------------------------------------------------------- | ------------------------------------- |
| **Platform**         | Linux (Python)                                             | Windows (PowerShell)                  |
| **Dependencies**     | Python + pynput                                            | None — built into Windows             |
| **Idle detection**   | Mouse position only                                        | `GetLastInputInfo` (mouse + keyboard) |
| **Sleep prevention** | ❌                                                          | ✅ `SetThreadExecutionState`           |
| **Install**          | `pip install`                                              | Clone & run                           |
| **Run at startup**   | Manual setup                                               | `.\startup.ps1`                       |


---



## ⚡ Quick Start

**1.** Clone the repo

```powershell
git clone https://github.com/1NF1N172/pressence.git
cd pressence
```

**2.** Run it

```powershell
.\presence.ps1
```

Or double-click `presence.bat`.

**3.** Stop anytime with `Ctrl+C`

That's it. No install, no config required.

---



## 🎛 Options


| Flag | Description                                    | Default |
| ---- | ---------------------------------------------- | ------- |
| `-s` | Seconds of idle time before acting             | `300`   |
| `-p` | Pixels to move the mouse                       | `1`     |
| `-c` | Move mouse in a circle                         | off     |
| `-m` | Mode: `mouse` · `keyboard` · `both` · `scroll` | `mouse` |
| `-r` | Random interval, e.g. `-r 3,10`                | off     |
| `-a` | Block Windows from sleeping                    | **on**  |
| `-t` | Auto-stop after N seconds                      | off     |


---



## 📖 Examples

**Default** — subtle 1px mouse move every 5 minutes when idle:

```powershell
.\presence.ps1
```

**Circular movement** every 3 minutes:

```powershell
.\presence.ps1 -s 180 -c
```

**Mouse + keyboard** with random 3–10 second intervals:

```powershell
.\presence.ps1 -m both -r 3,10
```

**Scroll only**, check every 2 minutes:

```powershell
.\presence.ps1 -m scroll -s 120
```

**Run for 1 hour** then stop automatically:

```powershell
.\presence.ps1 -t 3600
```

**Disable sleep blocking** (input simulation only):

```powershell
.\presence.ps1 -a:$false
```

---



## 🔄 Run at startup

Add presence to your Windows login — runs hidden in the background:

```powershell
.\startup.ps1
```

With custom options:

```powershell
.\startup.ps1 -Args '-s 180 -c'
```

Remove from startup:

```powershell
.\startup.ps1 -Remove
```

---



## ⚙️ How it works

```mermaid
flowchart LR
    A[Loop] --> B{Idle ≥ N sec?}
    B -->|No| C[Wait]
    C --> A
    B -->|Yes| D[Simulate input]
    D --> E[Mouse / Key / Scroll]
    E --> A
```



1. **Polls** Windows `GetLastInputInfo` to measure real idle time (mouse *and* keyboard).
2. **Waits** until you've been away for `-s` seconds.
3. **Acts** — moves the mouse, presses Shift, or scrolls (based on `-m`).
4. **Blocks sleep** via `SetThreadExecutionState` when `-a` is enabled (default).
5. **Repeats** until you stop it or `-t` timeout is reached.

---



## 📁 Project structure

```
pressence/
├── presence.ps1    # Main script
├── presence.bat    # Double-click launcher
├── startup.ps1     # Windows startup helper
└── README.md
```

---



## 📋 Requirements

- Windows 10 or 11
- PowerShell 5.1+ *(pre-installed on Windows)*

---

## 📄 License

[CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/) — use freely, no attribution required.

---



**presence** · stay active, stay present

