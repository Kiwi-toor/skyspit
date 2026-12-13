#!/bin/sh
set -e
ADDONS="${WOW_ADDONS:-/Applications/World of Warcraft/_forever_/Interface/AddOns}"
[ -d "$ADDONS" ] || { echo "AddOns folder not found: $ADDONS (set WOW_ADDONS)"; exit 1; }
cd "$(dirname "$0")"
mkdir -p "$ADDONS/SkySpit"
cp SkySpit/SkySpit.toc SkySpit/SkySpit.lua "$ADDONS/SkySpit/"
echo "Installed to $ADDONS/SkySpit. /reload in game."
