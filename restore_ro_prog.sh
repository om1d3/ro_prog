#!/bin/bash
# restore-ro-prog.sh
# Restores the Romanian (Programmers) XKB keyboard layout variant
# after it has been overwritten by an xkeyboard-config package update.
#
# Usage:
#   sudo bash restore-ro-prog.sh
#
# This script is also used automatically by the pacman hook at:
#   /etc/pacman.d/hooks/restore-ro-prog.hook

set -euo pipefail

SYMBOLS_FILE="/usr/share/X11/xkb/symbols/ro"
EVDEV_XML="/usr/share/X11/xkb/rules/evdev.xml"
BASE_XML="/usr/share/X11/xkb/rules/base.xml"
EVDEV_LST="/usr/share/X11/xkb/rules/evdev.lst"
BASE_LST="/usr/share/X11/xkb/rules/base.lst"

echo "==> Restoring Romanian (Programmers) keyboard layout..."

# ---------------------------------------------------------------
# 1. symbols/ro — append the prog variant block if not present
# ---------------------------------------------------------------
if ! grep -q 'xkb_symbols "prog"' "$SYMBOLS_FILE"; then
    cat >> "$SYMBOLS_FILE" << 'EOF'

// Compatibility mapping
partial alphanumeric_keys
xkb_symbols "prog" {
    include "ro(basic)"
    name[Group1]="Romanian (Programmers)";
};
EOF
    echo "    [OK] symbols/ro updated"
else
    echo "    [--] symbols/ro already contains prog variant, skipping"
fi

# ---------------------------------------------------------------
# 2. evdev.xml and base.xml — insert variant entry if not present
# ---------------------------------------------------------------
for XML_FILE in "$EVDEV_XML" "$BASE_XML"; do
    if ! grep -q "Romanian (Programmers)" "$XML_FILE"; then
        python3 - "$XML_FILE" << 'PYEOF'
import sys

path = sys.argv[1]
with open(path, "r") as f:
    content = f.read()

marker = "<description>Romanian (Windows)</description>"
pos = content.find(marker)

if pos == -1:
    print(f"    [!!] Could not find insertion point in {path}, skipping")
    sys.exit(0)

end = content.find("</variantList>", pos)
insert = (
    "        <variant>\n"
    "          <configItem>\n"
    "            <name>prog</name>\n"
    "            <description>Romanian (Programmers)</description>\n"
    "          </configItem>\n"
    "        </variant>\n"
    "      "
)
content = content[:end] + insert + content[end:]

with open(path, "w") as f:
    f.write(content)
PYEOF
        echo "    [OK] $(basename "$XML_FILE") updated"
    else
        echo "    [--] $(basename "$XML_FILE") already contains prog variant, skipping"
    fi
done

# ---------------------------------------------------------------
# 3. evdev.lst and base.lst — insert variant line if not present
# ---------------------------------------------------------------
for LST_FILE in "$EVDEV_LST" "$BASE_LST"; do
    if ! grep -q "prog.*ro:" "$LST_FILE"; then
        sed -i '/winkeys.*ro: Romanian (Windows)/a\  prog            ro: Romanian (Programmers)' "$LST_FILE"
        echo "    [OK] $(basename "$LST_FILE") updated"
    else
        echo "    [--] $(basename "$LST_FILE") already contains prog variant, skipping"
    fi
done

# ---------------------------------------------------------------
# 4. Restart locale daemon to pick up changes
# ---------------------------------------------------------------
echo "==> Restarting systemd-localed..."
systemctl restart systemd-localed

echo "==> Done. Romanian (Programmers) layout restored successfully."
echo "    Run 'localectl list-x11-keymap-variants ro' to verify."
