#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF_FILE="$DIR/three-layout.conf"
LAYOUT_SOURCE_FILE="$DIR/three-layout.xkb"

if [[ ! -f "$CONF_FILE" ]]; then
  echo "Config file not found: $CONF_FILE" >&2
  exit 1
fi

if [[ ! -f "$LAYOUT_SOURCE_FILE" ]]; then
  echo "Layout source file not found: $LAYOUT_SOURCE_FILE" >&2
  exit 1
fi

# shellcheck disable=SC1090
source "$CONF_FILE"

XKB_DIR="/usr/share/X11/xkb"
SYMBOLS_FILE="$XKB_DIR/symbols/$LAYOUT_NAME"
EVDEV_XML="$XKB_DIR/rules/evdev.xml"
EVDEV_LST="$XKB_DIR/rules/evdev.lst"

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  echo "Run this script with sudo." >&2
  exit 1
fi

TARGET_USER="${SUDO_USER:-}"
if [[ -z "$TARGET_USER" || "$TARGET_USER" == "root" ]]; then
  TARGET_USER="$(logname 2>/dev/null || true)"
fi

if [[ -z "$TARGET_USER" ]]; then
  echo "Could not determine desktop user." >&2
  exit 1
fi

TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
if [[ -z "$TARGET_HOME" || ! -d "$TARGET_HOME" ]]; then
  echo "Could not determine home directory for user: $TARGET_USER" >&2
  exit 1
fi

backup_file() {
  local f="$1"
  if [[ -f "$f" && ! -f "${f}.bak" ]]; then
    cp -a "$f" "${f}.bak"
  fi
}

backup_file "$SYMBOLS_FILE"
backup_file "$EVDEV_XML"
backup_file "$EVDEV_LST"

symbols_changed=0

echo "==> symbols"
if [[ -f "$SYMBOLS_FILE" ]] && cmp -s "$LAYOUT_SOURCE_FILE" "$SYMBOLS_FILE"; then
  echo "    already up to date"
else
  install -m 0644 "$LAYOUT_SOURCE_FILE" "$SYMBOLS_FILE"
  echo "    installed/updated"
  symbols_changed=1
fi

echo "==> evdev.lst"
lst_status="$(
python3 - "$EVDEV_LST" "$LAYOUT_NAME" "$DESCRIPTION" "$VARIANT_NAME" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
layout_name = sys.argv[2]
description = sys.argv[3]
variant_name = sys.argv[4]

text = path.read_text(encoding="utf-8")

layout_line = f"{layout_name}    {description}\n"
variant_line = f"{variant_name}           {layout_name}: {description}\n"

changed = False

if layout_line not in text:
    marker = "! layout\n"
    idx = text.find(marker)
    if idx == -1:
        raise SystemExit("Could not find '! layout' section in evdev.lst")
    insert_at = idx + len(marker)
    text = text[:insert_at] + layout_line + text[insert_at:]
    changed = True

if variant_line not in text:
    marker = "! variant\n"
    idx = text.find(marker)
    if idx == -1:
        raise SystemExit("Could not find '! variant' section in evdev.lst")
    insert_at = idx + len(marker)
    text = text[:insert_at] + variant_line + text[insert_at:]
    changed = True

if changed:
    path.write_text(text, encoding="utf-8")
    print("installed")
else:
    print("already")
PY
)"
if [[ "$lst_status" == "installed" ]]; then
  echo "    installed"
else
  echo "    already present"
fi

echo "==> evdev.xml"
xml_status="$(
python3 - "$EVDEV_XML" "$LAYOUT_NAME" "$SHORT_DESCRIPTION" "$DESCRIPTION" "$ISO639_ID" "$VARIANT_NAME" <<'PY'
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

path = Path(sys.argv[1])
layout_name = sys.argv[2]
short_description = sys.argv[3]
description = sys.argv[4]
iso639_id = sys.argv[5]
variant_name = sys.argv[6]

tree = ET.parse(path)
root = tree.getroot()

def indent(elem, level=0):
    i = "\n" + level * "  "
    if len(elem):
        if not elem.text or not elem.text.strip():
            elem.text = i + "  "
        for child in elem:
            indent(child, level + 1)
        if not elem.tail or not elem.tail.strip():
            elem.tail = i
    else:
        if level and (not elem.tail or not elem.tail.strip()):
            elem.tail = i

layout_list = root.find(".//layoutList")
if layout_list is None:
    raise SystemExit("Could not find <layoutList> in evdev.xml")

for layout in layout_list.findall("layout"):
    name = layout.findtext("./configItem/name")
    if name == layout_name:
        print("already")
        raise SystemExit(0)

layout = ET.Element("layout")

config_item = ET.SubElement(layout, "configItem")
ET.SubElement(config_item, "name").text = layout_name
ET.SubElement(config_item, "shortDescription").text = short_description
ET.SubElement(config_item, "description").text = description
language_list = ET.SubElement(config_item, "languageList")
ET.SubElement(language_list, "iso639Id").text = iso639_id

variant_list = ET.SubElement(layout, "variantList")
variant = ET.SubElement(variant_list, "variant")
variant_config = ET.SubElement(variant, "configItem")
ET.SubElement(variant_config, "name").text = variant_name
ET.SubElement(variant_config, "description").text = description

layout_list.append(layout)
indent(root)
tree.write(path, encoding="utf-8", xml_declaration=False)
print("installed")
PY
)"
if [[ "$xml_status" == "installed" ]]; then
  echo "    installed"
else
  echo "    already present"
fi

echo "==> cache"
rm -rf "$TARGET_HOME/.cache/"*
echo "    cleared for $TARGET_USER"

echo
echo "Done."
echo
echo "Layout name : $LAYOUT_NAME"
echo "Variant     : $VARIANT_NAME"
echo

if [[ "$symbols_changed" -eq 0 && "$lst_status" == "already" && "$xml_status" == "already" ]]; then
  echo "Status: already installed"
else
  echo "Status: installed/updated"
fi

echo
echo "Next:"
echo "  - log out / log back in"
echo "  - or reboot"
