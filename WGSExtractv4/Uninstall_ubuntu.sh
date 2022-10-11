#!/usr/bin/env bash
#
# WGS Extract Uninstall Script for Ubuntu Linux
# Copyright (C) 2022 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.

# Make sure we are in the installation directory (and leave the variable there to find it again) ...
WGSEDIR=$(dirname "$0")             # Get the script location to determine install directory
WGSEABS=$(cd "$WGSEDIR"; pwd)       # By cd'ing to it, resolve any aliases and symlinks
WGSEFIN="${WGSEABS}"                # Removed escape any embedded spaces; add trailing slash ${WGSEABS/ /\\ }/
cd "${WGSEFIN}"

# Check in Linux and a Terminal for this script; restart in a Terminal if needed; exit if not Linux
source scripts/zxterm_ubuntu.sh

echo '======================================================================================================'
echo 'WGS Extract v4 Uninstaller for Ubuntu LTS'
echo
echo 'WGS Extract used "apt" to install most of the dependent tools. So we do not know whether we installed'
echo 'the tool or whether it was already installed when we looked for it. Therefore, we ask before uninstalling'
echo 'any group of tools so you can decide if you want to keep them still or not.'
echo

# Common environment setup for scripts here; sets some variables used later
declare bashx
declare reflibdir
declare osrelease
source scripts/zcommon.sh dummy

# Check if reference library has been moved out of the installation directory (needs jq; so use before deleted)
find_reflibdir

echo '======================================================================================================'
read -p 'Do you want to remove sed coreutils zip unzip bash grep curl p7zip-full jq [y/N]? ' -n 1 -r ; echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
  sudo apt -y remove sed coreutils zip unzip bash grep curl p7zip-full jq # dos2unix
  sudo apt autoremove
else
  echo ' ... Leaving sed coreutils zip unzip bash grep curl p7zip-full jq installed.'
fi
echo

echo '======================================================================================================'
read -p 'Do you want to remove Python3 [y/N]? ' -n 1 -r ; echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
  sudo apt -y remove python3 python3-pip python3-tk python3-pil python3-pil.imagetk
else
  echo ' ... Leaving Python3 installed.'
fi
echo

echo '======================================================================================================'
read -p 'Do you want to remove OpenJDK Java 17 & 8 JRE and its libraries [y/N]? ' -n 1 -r ; echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
  sudo apt -y remove openjdk-17-jre openjdk-8-jre # picard-tools
else
  echo ' ... Leaving OpenJDK 17 and 8 (Java) installed.'
fi
echo

echo '======================================================================================================'
read -p 'Do you want to remove Bioinformatics packages (htslib, bwa, etc) [y/N]? ' -n 1 -r ; echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
  sudo apt -y remove samtools bcftools tabix bwa bowtie2
  if [[ ${osrelease} =~ ^18* ]]; then
    sudo rm -f /usr/bin/minimap2 /usr/bin/fastp || true
  else
    sudo apt -y remove minimap2 fastp # bwa-mem2 (see below)
  fi
  sudo rm -f /usr/bin/bwa-mem2 || true
else
  echo ' ... Leaving Bioinformatics packages (htslib, bwa, etc) installed.'
fi

# Todo Hisat2: https://cloud.biohpc.swmed.edu/index.php/s/oTtGWbWjaxsQ2Ho/download
# Todo pbmm2: a PacBio Minimap2 front-end  https://github.com/PacificBiosciences/pbmm2
echo

${bashx} "${WGSEFIN}/scripts/zuninstall_common.sh" "$reflibdir"