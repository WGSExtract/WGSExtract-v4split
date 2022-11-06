#!/usr/bin/env bash
# WGS Extract Library Start Script for Ubuntu Linux
# Copyright (C) 2022 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.

# Make sure we are in the installation directory (and leave the variable there to find it again) ...
WGSEDIR=$(dirname "$0")             # Get the script location to determine install directory
WGSEABS=$(cd "$WGSEDIR"; pwd)       # By cd'ing to it, resolve any aliases and symlinks
WGSEFIN="${WGSEABS}"                # Removed escape any embedded spaces; add trailing slash ${WGSEABS/ /\\ }/
cd "${WGSEFIN}"

source "${WGSEFIN}/scripts/zxterm_ubuntu.sh"                    # Start an xterm if not in a Terminal to start

/usr/bin/env bash "${WGSEFIN}/scripts/zlibrary_common.sh" dummy
