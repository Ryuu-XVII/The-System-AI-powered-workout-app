# The System - Solo Leveling Physical Conditioning HUD

A highly gamified calisthenics conditioning and physical progression dashboard modeled directly after **"The System"** from the *Solo Leveling* manhwa. This cross-platform application tracks real-world workouts, awards level-ups, distributes stat points, manages weapons/armor, and triggers warnings and survival penalties when daily quests are neglected.

---

## 🌌 Lore & Inspiration

In *Solo Leveling*, Sung Jinwoo is a weak E-Rank hunter who is granted a second chance at life inside a double dungeon. He awakens to a floating, cybernetic HUD called **"The System"** that coordinates his daily growth. 

This application translates Jinwoo's exact growth journey into a premium, real-world physical training tracker:
1. **The Status HUD:** A glowing neon glassmorphic terminal showing your Level, Stats, HP, MP, and Fatigue. It addresses you directly as **Player Adnaan** in cybernetic system announcements.
2. **The Daily Preparation Quest:** Daily physical quests to push your body.
3. **The Penalty Zone:** If a daily split is neglected before midnight strikes, the system goes into critical lockdown, teleporting you to a desolate desert survival trial populated by massive Sand Centipedes. You must log high-intensity survival logs to escape the penalty zone.

---

## ⚡ Core Progression Mechanics

### I. Base Attributes & Calculations
Just like Jinwoo, completing daily quests awards distributable **Stat Points** that you can allocate to five primary attributes:
*   **Strength (STR):** Drives physical output and weapon damage capacity.
*   **Agility (AGI):** Boosts speed, reflexes, and coordination.
*   **Vitality (VIT):** Directly increases muscular endurance, fatigue resilience, and health pools.
*   **Intelligence (INT):** Amplifies mental focus and magical mana limits.
*   **Sensory (SEN):** Sharpens awareness and reflexes.

#### Dynamic Formulas
Your player status is governed by standard game formulas:
$$\text{Max HP} = (\text{Vitality} \times 15) + (\text{Level} \times 50)$$
$$\text{Max MP} = (\text{Intelligence} \times 12) + (\text{Level} \times 30)$$
$$\text{Total Attribute} = \text{Base Attribute} + \text{Title Boost} + \text{Equipped Gear Boost} + \text{Set Bonus}$$

---

### II. Item Armory & Set Bonuses
Complete quests, discover keys, and earn gold to spend in the **Holographic Shop** to purchase iconic weapons and armor from the manhwa:
*   **Weapons:** *Kasaka's Venom Fang* (+15 STR), *Knight Killer* (+25 STR), and *Kamish's Wrath* (+100 STR).
*   **Armor & Accessories:** *High Knight's Chestplate* (+20 VIT), *Red Knight's Helmet (Igris's)* (+30 VIT, +20 AGI), and *Demon Monarch's Ring* (+15 INT, +15 SEN).
*   **Set Bonus (Demon Monarch Set):** Equipping both the *Demon Monarch's Ring* and *Demon Monarch's Necklace* activates the complete set, granting a massive passive boost of **+30 to all Attributes**!
*   **Kasaka's Venom Gland:** Drink to gain a permanent damage reduction barrier but -10 STR—unless you possess *Kandiaru's Blessing*, which renders you immune to all poisons!

---

### III. Legendary Equippable Titles
Achieving consistency, completing high-tier challenges, or surviving penalties unlocks unique administrative titles that confer dynamic passive buffs:
*   🏆 **Wolf Slayer:** Complete consecutive conditioning sessions. *Effect: +10 Strength.*
*   🏆 **One Who Overcame Adversity:** Surviving the high-intensity Penalty Zone desert trials. *Effect: +15 Vitality.*
*   🏆 **Demon Slayer:** Unlocked through long-term physical goals. *Effect: +15 Intelligence.*
*   🏆 **Shadow Monarch:** Reaching Level 40 and completing class advancement. *Effect: +20 to All Attributes.*

---

## 🧠 AI Integration & Rate-Limit Caching

To make the application dynamic while fully protecting the developer's Gemini API free tier from exhaustion, the app leverages a **Smart Caching Layer**:
*   **Dual Generative Engines:** Utilizes highly responsive `gemini-2.5-flash` models.
*   **AI Welcome Announcements:** Generates short administrative welcome messages addressing **Player Adnaan**. The text reacts dynamically to your equipped title, level, and fatigue.
*   **Database Caching:** The AI greeting is only updated in Firestore when major events occur (Level Ups, Title changes, or a Daily Reset). The client reads the cached message from Firestore instantly upon startup and screen transitions with **zero** real-time API latency or cost.

---

## 🔔 Safe Cross-Platform Notifications & Reminders

Compiled to support Web, PC, and Mobile without platform compilation issues:
*   **Conditional Imports:** Uses Dart's conditional compiling (`dart.library.html`) to dynamically bundle web HTML5 notifications on browsers while serving a safe, non-blocking stub on PC and Mobile.
*   **In-App Holographic Banners:** Pushes sliding glassmorphic warning banners from the top of the HUD during sudden quest discoveries, alerts, or reminders.
*   **Background Reminders:** Includes a 3-hour local scheduler notifying the player at 9:00 AM and 6:00 PM to log their daily conditioning logs before midnight strikes.

---

## 🚀 Installation & Local Launch

### Prerequisites
*   [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart 3.x)
*   An active Google Chrome browser, Desktop emulator, or connected physical device.

### Setup API Secrets
For security, all API keys have been removed from the trackable source files. You must create the untracked configuration file before compilation:

1. Create a new file at `lib/config/secrets.dart` with the following content:
```dart
class SystemSecrets {
  static const String firebaseApiKey = "YOUR_FIREBASE_API_KEY";
  static const String geminiApiKey = "YOUR_GEMINI_DEVELOPER_KEY";
}
```
2. Save the file. (It is already pre-configured inside `.gitignore` to prevent leaks).

### Compiling and Running
To boot the system locally, open your terminal in the workspace directory and execute:
```bash
flutter run -d chrome
```
*Tip: Select Chrome, Windows Desktop, or your connected mobile target from the prompt list.*
