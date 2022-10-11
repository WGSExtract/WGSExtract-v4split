#!/usr/bin/env bash
#
# WGS Extract terminal emulator startup script for Linux operating systems
# Copyright (C) 2022 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt

# Need to find the installation as CWD could be anywhere if this script called from within the GUI (in MacOS)
WGSEDIR=$(dirname "$0") # Get the directory path of this script
WGSEABS=$(
	cd "$WGSEDIR" || echo "ERROR (internal): cd $WGSEABS"
	pwd  # Extra to get through any symlinks, aliases, etc
)
WGSEESC=${WGSEABS/ /\\} # Escape embedded spaces
cd "$WGSEESC" || echo "ERROR (internal): cd $WGSEESC"    # Leave the script in the installation directory now

echo ""
echo "\_/"
echo "/_\\"
echo "|_| WGS Extract - Micromamba Launcher for Linux (64-bit x86)"
echo "\_/"
echo "/ \\"
echo ""

source scripts/Terminal_Linux.sh # Start a new terminal window if not in a terminal to start.

eval "$(${WGSEESC}/bin/micromamba shell hook -s bash --prefix ${WGSEESC}/micromamba)"
micromamba activate --prefix ${WGSEESC}/micromamba

python program/wgsextract.py
