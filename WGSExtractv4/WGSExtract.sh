#!/usr/bin/env bash
# WGS Extract Program Start Script for Ubuntu LTS 18, 20, or 22
# Copyright (C) 2020-2022 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.

WGSEDIR=$(dirname "${BASH_SOURCE[0]}")             # Get the script location to determine install directory
WGSEABS=$(cd "$WGSEDIR"; pwd)                     # By cd'ing to it, resolve any aliases and symlinks
WGSEFIN="${WGSEABS}"                # Removed: escape any embedded spaces; add trailing slash ${WGSEABS/ /\\ }/
cd "${WGSEFIN}"

source scripts/zxterm_ubuntu.sh                    # Start an xterm if not in a Terminal to start

echo 'Starting WGSExtract...'

python3 "${WGSEFIN}/program/wgsextract.py"
read -n1 -r -p 'Press any key to close this window (first scroll up to review if desired) ...'
