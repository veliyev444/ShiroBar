# ShiroBar

<p align="center">
  <img src="public/logo.png" width="110" alt="ShiroBar Logo" />
</p>

An open-source, lightweight macOS menu bar app that puts **Shiro** — a cute chibi anime catgirl — directly on your **MacBook Pro Touch Bar**.

**Download:** https://shirobar-app.web.app  
**Source:** https://github.com/veliyev444/ShiroBar  
**License:** MIT (`veliyev444`)

---

## Features (EN)

- **Smooth 60fps Retina Chibi Art** rendered natively with Core Graphics for the 60px OLED Touch Bar.
- **Expressive Touch Bar Interactions**:
  - **Tap / Stroke Shiro**: Headpats — she blushes, smiles (`^ ^`), and floats hearts.
  - **Poke 3x quickly or wake her from sleep**: She gets grumpy (`💢`), pouts, and sulks (`...`) until you gently headpat her or give her a snack.
  - **Tap the Sofa / Bench**: Calls Shiro over to lounge, kick her feet, play her mini handheld console, or nap (`z Z`).
  - **Tap Empty Floor**: Drops Japanese snacks (**Taiyaki**, **Hanami Dango**, **Strawberry Milk**) that she runs to eat.
  - **Slide Finger**: She chases a glowing pink firefly along your Touch Bar.
  - **Toss Yarn Ball**: Available from the Menu Bar or Preview window.
- **4 Dark OLED Themes**: Cozy Room (Sofa), Sakura Night (Japan), Rainy Tokyo (Lo-fi), Pure Black (Minimal OLED).
- **Bilingual UI**: Switch between **English** and **Azərbaycanca** anytime from Settings or Preview.
- **Universal Binary**: Runs natively on both Intel and Apple Silicon (M1/M2) Touch Bar MacBook Pros (macOS 13+).

### First Launch (macOS Gatekeeper)

Because ShiroBar is free & open-source without a paid Apple Developer ID, drag `ShiroBar.app` to `/Applications` and run this once if macOS blocks the first launch:

```bash
xattr -cr /Applications/ShiroBar.app
```

---

## Qısa Məlumat (AZ)

**ShiroBar** — MacBook Pro-nun Touch Bar hissəsində gəzən, divanda uzanan, oyun oynayan, sevinən və əsəbləşən şirin chibi anime pişik-qız tətbiqidir.

- **Yükləmə linki**: https://shirobar-app.web.app
- **4 OLED Tema**: Rahat Otaq (Divan), Sakura Gecəsi, Yağışlı Tokio, Saf Qara.
- **Dil**: Tətbiqin içindən istənilən vaxt **English / Azərbaycanca** seçmək olur.

---

## Build from Source

```bash
# Run unit tests
swift test --disable-sandbox

# Build Universal .app + .dmg
./scripts/build_dmg.sh
```
