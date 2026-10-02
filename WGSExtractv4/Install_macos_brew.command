#!/usr/bin/env bash
# WGS Extract Install Script (Apple MacOS) - Homebrew Edition
# Copyright (C) 2018-20 Marko Bauer
# Copyright (C) 2020-26 Randolph Harr
# Copyright (C) 2026 Mahyar MacDonald
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt
#

export TERM=xterm       # Needed when run from Applescript
clear

#---------------------------------- Setup common environment ------------------------------------------------------
export wgse_FP                                # Shellcheck needs (does not affect if already declared)
_wgsedir=$(dirname "${BASH_SOURCE[0]}")       # Get the (calling) script location to determine the install directory
_wgseabs=$( cd "$_wgsedir" || true ; pwd -P ) # Resolve any aliases and symlinks (readlink not available)
[[ $(basename "$_wgseabs") == "scripts" || $(basename "$_wgseabs") == "installer_scripts" ]] && wgse_FP=$(dirname "$_wgseabs") || wgse_FP="$_wgseabs" # not in scripts/ or installer_scripts/

cd -P "$wgse_FP"  ||  true                    # cdx not yet available

touch .homebrew
export mac_type="homebrew"

declare cpu_arch osver
declare -f print_header
source scripts/zcommon.sh "$wgse_FP"         || { echo "ERROR: Cannot source scripts/zcommon.sh" ; exit 1 ; }
source scripts/zcommon_macos.sh "$wgse_FP"   || { echo "ERROR: Cannot source scripts/zcommon_macos.sh" ; exit 1 ; }

print_header 'WGS Extract Installer for MacOS (Homebrew edition)'
echo "MacOSX Version: ${_vers}+build${_build_vers} on ${cpu_arch}"
echo
echo 'WGS Extract needs Apple Xcode CLI and Homebrew in system directories.'
echo 'System directories are password protected and thus need your password to install there.'
echo

# Install Xcode CLI tools first as some Python PIP tool installs need it
apple_cli_install
echo

# Includes all Unix utilities, Java, Python and Bioinformatic tools
# Todo pbmm2, a PacBio Minimap2 front-end  https://github.com/PacificBiosciences/pbmm2
install_homebrew
echo

set_bashx

print_header 'Common script to install the Python PIP and WGS Extract packages'
"$bashx" "${wgse_FP}/scripts/zinstall_common.sh" "$cpu_arch" "$osver" "-"

case $? in
  0)
    echo
    echo 'Congratulations!  You finished installing WGS Extract on Apple MacOS with Homebrew!'
    echo 'You can start WGS Extract by clicking file WGSExtract.command. Make an alias,'
    echo 'rename it WGSExtract, and place it on your desktop to start the program there.'
    echo   ;;

  10)
    exit   ;;   # exit silently as restarted the Install script due to an upgrade

  *)
    echo
    echo 'Sorry. Appears there was a problem during the WGS Extract install on MacOS.'
    echo 'Please scroll back through the screen log here and look for any errors.'
    echo   ;;

esac

readq 'Press any key to close this window (maybe scroll up to review for errors) ...'
