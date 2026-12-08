#!/bin/sh
# Theme from skwd-wall's scheme: renders casquinha's matugen templates from
# the palette skwd-wall wrote (any of its engines: Iris, Matugen, Colour
# studio, a pinned or edited palette).
#
# skwd-wall's scheme has the Material roles only; the extra hues the
# terminal template uses (red, green, ... in matugen/config.toml) are made
# here by matugen from the scheme's source color, as `matugen image` would.
# Casquinha is dark only: the dark variant is used whatever mode skwd-wall
# picked (its Light/Auto modes).
#
# Usage: skwd-theme.sh <scheme.json> <matugen config> [matugen args...]

scheme="$1"
config="$2"
shift 2
[ -s "$scheme" ] || exit 1

source=$(jq -r '.colors.source_color.default.color // empty' "$scheme") || exit 1
[ -n "$source" ] || exit 1

tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT

matugen color hex "$source" -c "$config" --dry-run -j hex "$@" >"$tmp/extra.json" || exit 1
# The scheme's roles (their dark variant) win; the extra hues fill in what
# it doesn't have
jq -s '.[0].colors = (.[1].colors + (.[0].colors | map_values(.default = .dark))) | .[0].mode = "dark" | .[0].is_dark_mode = true | .[0]' \
    "$scheme" "$tmp/extra.json" >"$tmp/scheme.json" || exit 1
exec matugen json "$tmp/scheme.json" -c "$config" "$@"
