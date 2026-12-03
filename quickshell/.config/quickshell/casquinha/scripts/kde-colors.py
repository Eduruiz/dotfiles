#!/usr/bin/env python3
# Applies a KDE color scheme file (written by ThemeService) to kdeglobals,
# which KDE apps (Dolphin, Ark, Okular...) read their colors from outside
# Plasma. Only the scheme's groups are replaced, plus the scheme name, the
# icon theme and the widget style; the rest of kdeglobals (file dialog
# state and such) is kept.
#
# Usage: kde-colors.py <scheme.colors> <icon theme> <widget style>

import configparser
import os
import sys
import tempfile


def read(path):
    config = configparser.ConfigParser(interpolation=None, strict=False, delimiters=("=",))
    config.optionxform = str  # keys are case-sensitive
    config.read(path, encoding="utf-8")
    return config


scheme_path, icon_theme, widget_style = sys.argv[1:4]
config_home = os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config")
globals_path = os.path.join(config_home, "kdeglobals")

scheme = read(scheme_path)
kdeglobals = read(globals_path)

for section in kdeglobals.sections():
    if section.startswith(("Colors:", "ColorEffects:")):
        kdeglobals.remove_section(section)
for section in scheme.sections():
    if section == "General":
        continue
    kdeglobals[section] = dict(scheme[section])

for section, key, value in (
    ("General", "ColorScheme", scheme.get("General", "Name", fallback="Casquinha")),
    ("Icons", "Theme", icon_theme),
    ("KDE", "widgetStyle", widget_style),
):
    if not kdeglobals.has_section(section):
        kdeglobals.add_section(section)
    kdeglobals[section][key] = value
kdeglobals.remove_option("General", "ColorSchemeHash")

fd, tmp = tempfile.mkstemp(dir=config_home, prefix=".kdeglobals.")
with os.fdopen(fd, "w", encoding="utf-8") as out:
    kdeglobals.write(out, space_around_delimiters=False)
os.chmod(tmp, 0o644)
os.replace(tmp, globals_path)
