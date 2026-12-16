# ShiroBar

<p align="center">
  <img src="public/logo.png" width="96" alt="ShiroBar Logo" />
</p>

<p align="center">
  <strong>Open-source chibi anime companion living on your MacBook Pro Touch Bar.</strong>
</p>

<p align="center">
  <a href="https://shirobar-app.web.app">Website &amp; Download</a> ·
  <a href="https://github.com/veliyev444/ShiroBar/releases/latest">Latest Release (.dmg)</a> ·
  <a href="LICENSE">MIT License</a>
</p>

<p align="center">
  <img src="public/screenshot.png" width="100%" alt="ShiroBar Touch Bar Showcase" />
</p>

---

## Features

- **Smooth 60fps Retina Chibi Art** rendered natively with Core Graphics for the 60px OLED MacBook Pro Touch Bar.
- **Expressive Touch Bar Interactions:**
  - **Tap / Stroke Shiro:** Headpats — she blushes, smiles (`^ ^`), and floats hearts.
  - **Poke 3x quickly or wake her from sleep:** She gets grumpy (`💢`), pouts, and sulks (`...`) until you headpat her or drop a snack.
  - **Tap the Sofa / Bench:** Calls Shiro over to lounge, kick her feet, play her mini handheld console, or nap (`z Z`).
  - **Tap Empty Floor:** Drops Japanese snacks (**Taiyaki**, **Hanami Dango**, **Strawberry Milk**) that she sprints to eat.
  - **Slide Finger:** She chases a glowing pink firefly across your Touch Bar.
  - **Toss Yarn Ball:** Available from the Menu Bar or Preview window.
- **4 Dark OLED Themes:** Cozy Room (Sofa), Sakura Night, Rainy Tokyo (Lo-fi), and Pure Black (Minimal OLED).
- **Bilingual UI:** Switch between **English** and **Azərbaycanca** anytime.
- **Universal Binary:** Native Intel (`x86_64`) and Apple Silicon (`arm64`) build for macOS 13+.
- **Lightweight:** Pauses redraws automatically when hidden (`0% CPU`).

## Installation

1. Download **`ShiroBar-v1.0.0.dmg`** from [shirobar-app.web.app](https://shirobar-app.web.app) or [GitHub Releases](https://github.com/veliyev444/ShiroBar/releases/latest).
2. Drag **`ShiroBar.app`** into **`/Applications`**.
3. Since ShiroBar is free open-source software without a paid Apple Developer certificate, if macOS Gatekeeper blocks the first launch, run:

```bash
xattr -cr /Applications/ShiroBar.app
```

## Build from Source

Requires macOS 13+ with Xcode Command Line Tools (`swift`).

```bash
# Run unit tests
swift test --disable-sandbox

# Build Universal .app + .dmg
./scripts/build_dmg.sh
```

## License

MIT License — Copyright (c) 2026 [veliyev444](https://github.com/veliyev444).
