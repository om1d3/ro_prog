# Romanian (Programmers) Keyboard Layout on CachyOS KDE

A step-by-step guide to adding and persisting a Romanian (Programmers) keyboard layout variant on CachyOS with KDE.

---

## Background

### Why a "Programmers" variant?

The standard Romanian keyboard layout places the Romanian-specific characters — `ă`, `â`, `î`, `ș`, `ț` — on dedicated keys, which means several keys that English-speaking programmers rely on daily are either moved or require awkward combinations. Brackets, backslashes, and various punctuation marks end up in unfamiliar positions, making it frustrating to constantly context-switch between writing Romanian text and writing code.

The Romanian (Programmers) layout solves this by keeping the physical key positions identical to a standard US QWERTY layout. Romanian characters are instead accessed via `AltGr` (the right `Alt` key) as a secondary layer — `AltGr + a` for `ă`, `AltGr + s` for `ș`, and so on. This means you never have to switch layouts at all: programming symbols stay exactly where you expect them, and Romanian characters are always one key combination away.

### Why does it need to be added manually?

While the Romanian (Programmers) layout is a well-established community convention and is available on other platforms, it is not included as an official variant in the `xkeyboard-config` package that most Linux distributions ship. Only two official Romanian variants are bundled: `std` (the standard layout) and `winkeys` (a Windows-compatible variant). As a result, it doesn't appear in KDE's keyboard settings and can't be selected through the normal UI — it has to be defined and registered manually. This guide walks through exactly that process, and also covers how to make those changes stick across system updates.

---

## Repository Contents

| File | Description |
|---|---|
| `README.md` | This guide |
| `restore-ro-prog.sh` | Script to restore all XKB files after a package update |

---

## Prerequisites

You'll be editing files owned by `xkeyboard-config`, so you'll need `sudo` access. The guide also includes a step to protect your changes from being wiped by package updates.

---

## Step 1 — Edit the XKB Symbol File

Add the `prog` variant block to the Romanian symbols file:

```bash
sudo nano /usr/share/X11/xkb/symbols/ro
```

Append the following at the end of the file:

```
// Compatibility mapping
partial alphanumeric_keys
xkb_symbols "prog" {
    include "ro(basic)"
    name[Group1]="Romanian (Programmers)";
};
```

Save and exit (`Ctrl+O`, `Enter`, `Ctrl+X`).

---

## Step 2 — Register the Variant in the XKB Rules Files

You need to register the new variant in four rules files. The process is the same for each.

### evdev.xml and base.xml

For both `/usr/share/X11/xkb/rules/evdev.xml` and `/usr/share/X11/xkb/rules/base.xml`, find the section containing `Romanian (Windows)` and add the new variant entry directly before the closing `</variantList>` tag:

```xml
<variant>
  <configItem>
    <name>prog</name>
    <description>Romanian (Programmers)</description>
  </configItem>
</variant>
```

### evdev.lst and base.lst

For both `/usr/share/X11/xkb/rules/evdev.lst` and `/usr/share/X11/xkb/rules/base.lst`, find the line containing `winkeys` under the Romanian section and add the following line directly below it:

```
  prog            ro: Romanian (Programmers)
```

---

## Step 3 — Apply the Layout

Restart the locale daemon and set the layout:

```bash
sudo systemctl restart systemd-localed
localectl set-x11-keymap ro "" prog
```

Verify it was applied:

```bash
localectl status
```

You should see:

```
X11 Layout: ro
X11 Variant: prog
```

Also confirm the variant is visible:

```bash
localectl list-x11-keymap-variants ro
```

`prog` should appear in the list alongside `std` and `winkeys`.

---

## Step 4 — Test the Layout

Run the following to apply the layout in the current session:

```bash
setxkbmap ro prog
```

> **Note:** The warning `Running setxkbmap against an Xwayland server` is normal on Wayland — you can safely ignore it.

Open a text editor (Kate, Mousepad, etc.) and test these key combinations:

| Key Combo | Expected Character |
|---|---|
| `AltGr + a` | `ă` |
| `AltGr + q` | `â` |
| `AltGr + s` | `ș` |
| `AltGr + t` | `ț` |
| `AltGr + i` | `î` |
| `AltGr + e` | `€` |

---

## Step 5 — Add the Layout in KDE System Settings

Once the keys are working, register the layout in KDE so you can switch to it from the taskbar:

1. Open **System Settings → Input Devices → Keyboard**
2. Click the **Layouts** tab
3. Enable **"Configure layouts"**
4. Click **Add**
5. Search for **Romanian** and select **Romanian (Programmers)**
6. Click **OK** and apply

---

## Troubleshooting

### KDE doesn't show "Romanian (Programmers)" in the layout list

KDE may be using a cached layout list. Force a refresh:

```bash
rm -f ~/.config/kxkbrc
kquitapp5 kxkb 2>/dev/null; kstart5 kxkb 2>/dev/null
```

Or configure it directly:

```bash
kwriteconfig5 --file kxkbrc --group Layout --key LayoutList "ro(prog)"
kwriteconfig5 --file kxkbrc --group Layout --key Use "true"
qdbus org.kde.keyboard /Layouts setLayout ro
```

### Keys still produce wrong characters on KDE Wayland

The Wayland compositor manages the keyboard layout natively. Edit your KDE keyboard config directly:

```bash
nano ~/.config/kxkbrc
```

Make sure it contains:

```ini
[Layout]
DisplayNames=
LayoutList=ro(prog)
Use=true
```

Then log out and back in.

---

## Step 6 — Protect Changes from Package Updates

The files edited above are owned by `xkeyboard-config` and **will be overwritten** when that package updates. To prevent this, set up a pacman hook.

### Create the hook

```bash
sudo mkdir -p /etc/pacman.d/hooks
sudo nano /etc/pacman.d/hooks/restore-ro-prog.hook
```

Paste the following:

```ini
[Trigger]
Operation = Upgrade
Type = Package
Target = xkeyboard-config

[Action]
Description = Restoring Romanian (Programmers) keyboard layout...
When = PostTransaction
Exec = /usr/local/bin/restore-ro-prog.sh
```

### Create the restore script

```bash
sudo nano /usr/local/bin/restore-ro-prog.sh
```

Paste the following:

```bash
#!/bin/bash

# Restore prog block to symbols/ro
cat >> /usr/share/X11/xkb/symbols/ro << 'EOF'

// Compatibility mapping
partial alphanumeric_keys
xkb_symbols "prog" {
    include "ro(basic)"
    name[Group1]="Romanian (Programmers)";
};
EOF

# Restore evdev.xml entry
python3 -c "
with open('/usr/share/X11/xkb/rules/evdev.xml', 'r') as f:
    content = f.read()
marker = '<description>Romanian (Windows)</description>'
pos = content.find(marker)
if pos != -1 and 'Romanian (Programmers)' not in content:
    end = content.find('</variantList>', pos)
    insert = ('        <variant>\n'
              '          <configItem>\n'
              '            <name>prog</name>\n'
              '            <description>Romanian (Programmers)</description>\n'
              '          </configItem>\n'
              '        </variant>\n'
              '      ')
    content = content[:end] + insert + content[end:]
    with open('/usr/share/X11/xkb/rules/evdev.xml', 'w') as f:
        f.write(content)
"

# Restore base.xml entry
python3 -c "
with open('/usr/share/X11/xkb/rules/base.xml', 'r') as f:
    content = f.read()
marker = '<description>Romanian (Windows)</description>'
pos = content.find(marker)
if pos != -1 and 'Romanian (Programmers)' not in content:
    end = content.find('</variantList>', pos)
    insert = ('        <variant>\n'
              '          <configItem>\n'
              '            <name>prog</name>\n'
              '            <description>Romanian (Programmers)</description>\n'
              '          </configItem>\n'
              '        </variant>\n'
              '      ')
    content = content[:end] + insert + content[end:]
    with open('/usr/share/X11/xkb/rules/base.xml', 'w') as f:
        f.write(content)
"

# Restore evdev.lst and base.lst entries
for f in /usr/share/X11/xkb/rules/evdev.lst /usr/share/X11/xkb/rules/base.lst; do
    grep -q "prog.*ro:" "$f" || \
    sed -i '/winkeys.*ro: Romanian (Windows)/a\  prog            ro: Romanian (Programmers)' "$f"
done

systemctl restart systemd-localed
```

Make the script executable:

```bash
sudo chmod +x /usr/local/bin/restore-ro-prog.sh
```

Now your changes will automatically be re-applied every time `xkeyboard-config` is upgraded.

---

## Quick Reference

```bash
# Check current layout
localectl status

# List available Romanian variants
localectl list-x11-keymap-variants ro

# Apply layout in current session
setxkbmap ro prog

# Apply layout permanently
localectl set-x11-keymap ro "" prog

# Revert to US layout temporarily
setxkbmap us

# Restart locale daemon
sudo systemctl restart systemd-localed

# Restore symbols file from backup (if needed)
sudo cp /usr/share/X11/xkb/symbols/ro.bak /usr/share/X11/xkb/symbols/ro
```
