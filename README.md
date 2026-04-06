# Three Keyboard Layout

A custom French keyboard layout with a simple installer for Linux (XKB-based systems).

## ✨ What is this?

**Three** is a lightweight AZERTY-based keyboard layout designed to:

* Keep standard French typing habits
* Provide fast access to accented characters
* Improve symbol access for development and terminal use
* Avoid complex dead key sequences

Unlike alternative layouts (e.g. Bépo), this one is **incremental**:
you don’t need to relearn how to type.

---

## 🚀 Features

* ✅ AZERTY-compatible (no relearning)
* ✅ Direct accents via `AltGr` (no dead key dependency)
* ✅ Improved number row (`@ # $ % ...`)
* ✅ Programmer-friendly symbols
* ✅ Minimal and predictable behavior
* ✅ Clean XKB integration

---

## 📦 Installation

### Quick install

```bash
git clone https://github.com/<your-username>/three-keyboard.git
cd three-keyboard
sudo ./install.sh
```

---

## ⚙️ What the installer does

The installer:

* Copies the layout to:

  ```
  /usr/share/X11/xkb/symbols/<layout>
  ```
* Registers the layout in:

  * `evdev.xml`
  * `evdev.lst`
* Creates backups (`.bak`) of modified files
* Avoids duplicate entries (idempotent)
* Clears the user cache to ensure KDE/Wayland picks it up

👉 You can safely re-run it.

---

## 🖥️ Enabling the layout

After installation:

1. Open your desktop environment settings (e.g. KDE)
2. Go to **Keyboard → Layouts**
3. Select:

```
Layout:  three_layout
Variant: basic
```

4. Log out and log back in

---

## 🧪 Example mappings

### Accents (AltGr)

| Key | Output |
| --- | ------ |
| A   | â      |
| Z   | é      |
| E   | ê      |
| U   | û      |
| I   | î      |
| O   | ô      |
| C   | ç      |

---

### Number row

Direct access to:

```
! @ # $ % ^ & * ( )
```

Euro symbol:

```
AltGr + 4 → €
```

---

## 🧠 Design philosophy

This layout is intentionally:

* **Simple** → no multi-layer complexity
* **Practical** → optimized for daily use
* **Familiar** → based on AZERTY
* **Fast** → no dead key overhead

It’s meant as a **quality-of-life upgrade**, not a radical redesign.

---

## ⚠️ Requirements

* Linux with XKB (tested on KDE Plasma / Wayland)
* Root access (installer modifies system XKB files)

---

## 🔧 Files

```
install.sh           → installer script
three-layout.xkb     → layout definition
three-layout.conf    → configuration (name, variant, metadata)
```

---

## 📌 Notes

* Changes affect system XKB configuration
* Backups are automatically created (`.bak`)
* A logout is required after installation

---

## 🛠️ Uninstall (manual)

Restore backups if needed:

```bash
sudo mv /usr/share/X11/xkb/symbols/<layout>.bak /usr/share/X11/xkb/symbols/<layout>
```

And revert changes in:

```
/usr/share/X11/xkb/rules/evdev.xml
/usr/share/X11/xkb/rules/evdev.lst
```
