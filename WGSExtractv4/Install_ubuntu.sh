#!/usr/bin/env bash
#
# WGS Extract Install Script for Ubuntu Linux
# Copyright (C) 2020-22 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.

# Make sure we are in the installation directory (and leave the variable there to find it again) ...
WGSEDIR=$(dirname "$0")             # Get the script location to determine install directory
WGSEABS=$(cd "$WGSEDIR"; pwd)       # By cd'ing to it, resolve any aliases and symlinks
WGSEFIN="${WGSEABS}"                # Removed escape any embedded spaces; add trailing slash ${WGSEABS/ /\\ }/
cd "${WGSEFIN}"
# echo '******** WGSEFIN:' "${WGSEFIN}"

source scripts/zxterm_ubuntu.sh     # Restart in Terminal if not in one

# Note: Although we bring the URLs to the header here, there are versioned directory names below - edit both places
minimap2URL=https://github.com/lh3/minimap2/releases/download/v2.17/minimap2-2.17_x64-linux.tar.bz2
bwamem2URL=https://github.com/bwa-mem2/bwa-mem2/releases/download/v2.2.1/bwa-mem2-2.2.1_x64-linux.tar.bz2
fastpURL=http://opengene.org/fastp/fastp

clear
echo '======================================================================================================'
echo 'WGS Extract v4 Installer for Ubuntu LTS'
echo
echo 'This installer has only been tested on Ubuntu LTS 18, 20 and 22. If you are using a different Ubuntu'
echo '  or Linux distribution, then you likely have to adapt this script and others it calls. For a detailed'
echo '  log, see the file temp/install.log'
echo

# Common environment setup for scripts here; sets some variables used later
declare curlx     # Set in zcommon but not picked up by shellcheck, so declare
declare cpu_arch
declare osrelease
source scripts/zcommon.sh dummy

if [ ! -e temp ]; then
  mkdir temp
fi

echo '======================================================================================================'
echo '*** Get latest Ubuntu software library tables.'
# shellcheck disable=SC2024
sudo apt -y update &> temp/install.log

# Check if already installed WGS Extract v4; plan on upgrade instead of install then
aptcmd="install"  ;  message="Installing"
if [ -d program/version.json ]; then  # Just doing an upgrade and not install; this folder was introduced in v4
    aptcmd="upgrade"  ;  message="Upgrading"
fi
echo

echo '======================================================================================================'
echo "${message} basic Unix utilities we will need."
# shellcheck disable=SC2024
sudo apt -y $aptcmd sed coreutils zip unzip bash grep curl p7zip-full jq &>> temp/install.log # dos2unix
sudo apt autoremove
echo

echo '======================================================================================================'
echo "${message} Python3 and its support libraries."
# shellcheck disable=SC2024
sudo apt -y $aptcmd python3 python3-pip python3-tk python3-pil python3-pil.imagetk &>> temp/install.log
echo

echo '======================================================================================================'
echo "${message} Java 17 JRE and its libraries."
# shellcheck disable=SC2024
sudo apt -y $aptcmd openjdk-17-jre openjdk-8-jre &>> temp/install.log # picard-tools
echo

echo '======================================================================================================'
echo "${message} needed bioinformatics packages (htslib, bwa, etc)."
# shellcheck disable=SC2024
sudo apt -y $aptcmd samtools bcftools tabix bwa bowtie2 &>> temp/install.log

# These programs are not in the apt release; must direct install from other sources
if [[ ${osrelease} =~ ^18* ]]; then
  if [[ ! -f /usr/bin/minimap2 ]]; then
    # Simply take version that is in UB 20.04; we know there is a later version but that is OK
    ${curlx} -o minimap2.tar.bz2 "${minimap2URL}"
    if [ -e minimap2.tar.bz2  ]; then
      tar -xf minimap2.tar.bz2
      sudo mv -f minimap2-2.17_x64-linux/minimap2 /usr/bin
      rm -rf minimap2.tar.bz2 minimap2-2.17_x64-linux
    else
      echo "ERROR - failed to download minimap2!"
    fi
  fi
  if [[ ! -f /usr/bin/fastp ]]; then
    ${curlx} -o fastp "${fastpURL}"
    if [ -e fastp  ]; then
      chmod a+x fastp
      sudo mv -f fastp /usr/bin
    else
      echo "ERROR - failed to download fastp!"
    fi
  fi
else
  # shellcheck disable=SC2024
  sudo apt -y $aptcmd minimap2 fastp &>> temp/install.log  # bwa-mem2 (see below)
fi

if [[ ! -f /usr/bin/bwa-mem2 ]]; then
  ${curlx} -o bwa-mem2.tar.bz2 "${bwamem2URL}"
  if [ -e bwa-mem2.tar.bz2 ]; then
    tar -xf bwa-mem2.tar.bz2
    sudo mv -f bwa-mem2-2.2.1_x64-linux/bwa-mem2* /usr/bin
    rm -rf bwa-mem2.tar.bz2 bwa-mem2-2.2.1_x64-linux || true
  else
    echo "ERROR - failed to download bwa-mem2!"
  fi
fi

# Todo Hisat2: https://cloud.biohpc.swmed.edu/index.php/s/oTtGWbWjaxsQ2Ho/download
# Todo pbmm2: a PacBio Minimap2 front-end  https://github.com/PacificBiosciences/pbmm2
echo

echo '======================================================================================================'
# Handling WGS Extract program, Python Library and Java programs via the Common script
echo 'Calling Common script to finish WGS Extract install ...'
/usr/bin/env bash "${WGSEFIN}/scripts/zinstall_common.sh" "${cpu_arch}" "${osrelease}"
status=$?

if [[ $status -eq 0 ]]; then
  echo
  echo 'Congratulations!  You finished installing WGS Extract v4 on Ubuntu Linux!'
  echo ' You can start WGS Extract v4 by clicking the WGSExtract.sh file. Make a softlink, rename it to '
  echo ' WGSExtract, and place it on your desktop for ease in starting the program.'
  echo
elif [[ $status -eq 10 ]]; then
  exit  # exit silently as restarted the Install script due to an upgrade
else
  echo
  echo 'Sorry. Appears there was an error during the WGS Extract v4 install on Ubuntu Linux.'
  echo ' Please scroll back through the command log and look for any errors.'
  echo
fi
read -n1 -r -p 'Press any key to close this window (first scroll up to review if desired) ...'
