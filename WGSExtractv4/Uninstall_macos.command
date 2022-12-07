#!/usr/bin/env bash
# WGS Extract MacOSX Uninstall Script
# Copyright (C) 2020 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.
#
export TERM=xterm       # Needed when run from Applescript
clear

# Normally, the below is in the zcommon.sh.  But MacOS starts all scripts in the users home area. So cannot even
# find our zcommon.sh script to include without replicating this code here.
WGSEDIR=$(dirname "$0")             # Get the script location to determine install directory
WGSEABS=$(cd "$WGSEDIR"; pwd)       # By cd'ing to it, resolve any aliases and symlinks
WGSEFIN="${WGSEABS}"                # Removed escape any embedded spaces; add trailing slash ${WGSEABS/ /\\ }/
cd "${WGSEFIN}"

# Common environment setup for scripts here; sets some variables used later
source scripts/zcommon.sh dummy

# Check if reference library has been moved out of the installation directory (needs jq; so use before deleted)
declare reflibdir
find_reflibdir

echo '======================================================================================================'
echo 'WGS Extract v4 Uninstaller for Apple MacOS'
echo
# Really hate using all these "sudo rm -rf" in here.  Prone to catastrophic error

echo 'WGS Extract installed Python 3.8, MacPorts, Xcode CLI and openJDK along'
echo 'with associated modules like samtools, htslib, pyliftover and such.'
echo
echo 'The script will require a password to remove them as they were installed in the system area.'
echo 'You will be asked to confirm before uninstalling each tool as it may have been installed before'
echo ' you installedWGS Extract and thus you may want to still keep it.'
echo

echo '======================================================================================================'
echo 'Uninstalling Python 3.8 / 3.9 / 3.11 ... (ignoring native /usr/bin/Python3 in Catalina and later)'
if [ -d /Library/Frameworks/Python.framework/Versions/3.8 ]; then
  read -p 'Do you want to remove Python 3.8 (WGSE v3) [y/N]? ' -n 1 -r ; echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo 'Removing Python 3.8 libraries and modules ...'
    sudo -H rm -rf /Library/Frameworks/Python.framework/Versions/3.8 || true
    echo ' ... and now the Python 3.8 application is being removed'
    sudo -H rm -rf "/Applications/Python 3.8" || true
    sudo -H rm -rf /usr/local/bin/idle* /usr/local/bin/python3* /usr/local/bin/pip3* /usr/local/bin/pydoc3* || true
  else
    echo ' ... Leaving the Python 3.8 Application installed.'
  fi
fi
if [ -d /Library/Frameworks/Python.framework/Versions/3.9 ]; then
  read -p 'Do you want to remove Python 3.9 (WGSE v4) [y/N]? ' -n 1 -r ; echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo 'Removing Python 3.9 libraries and modules ...'
    sudo -H rm -rf /Library/Frameworks/Python.framework/Versions/3.9 || true
    echo ' ... and now the Python 3.9 application is being removed'
    sudo -H rm -rf "/Applications/Python 3.9" || true
    sudo -H rm -rf /usr/local/bin/idle* /usr/local/bin/python3* /usr/local/bin/pip3* /usr/local/bin/pydoc3* || true
  else
    echo ' ... Leaving the Python 3.9 Application installed.'
  fi
fi
if [ -d /Library/Frameworks/Python.framework/Versions/3.10 ]; then
  read -p 'Do you want to remove Python 3.10 (WGSE v4) [y/N]? ' -n 1 -r ; echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo 'Removing Python 3.10 libraries and modules ...'
    sudo -H rm -rf /Library/Frameworks/Python.framework/Versions/3.10 || true
    echo ' ... and now the Python 3.10 application is being removed'
    sudo -H rm -rf "/Applications/Python 3.10" || true
    sudo -H rm -rf /usr/local/bin/idle* /usr/local/bin/python3* /usr/local/bin/pip3* /usr/local/bin/pydoc3* || true
  else
    echo ' ... Leaving the Python 3.10 Application installed.'
  fi
fi
if [ -d /Library/Frameworks/Python.framework/Versions/3.11 ]; then
  read -p 'Do you want to remove Python 3.11 (WGSE v4+) [y/N]? ' -n 1 -r ; echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo 'Removing Python 3.11 libraries and modules ...'
    sudo -H rm -rf /Library/Frameworks/Python.framework/Versions/3.11 || true
    echo ' ... and now the Python 3.11 application is being removed'
    sudo -H rm -rf "/Applications/Python 3.11" || true
    sudo -H rm -rf /usr/local/bin/idle* /usr/local/bin/python3* /usr/local/bin/pip3* /usr/local/bin/pydoc3* || true
  else
    echo ' ... Leaving the Python 3.11 Application installed.'
  fi
fi
echo

echo '======================================================================================================'
echo 'Removing Java ... '
# WGS Extract Version 3 installed OpenJDK v11
if [ -d /Library/Java/JavaVirtualMachines/adoptopenjdk-11.jre ]; then
  read -p 'Do you want to remove openJDK Java JRE (WGSE v3) [y/N]? ' -n 1 -r ; echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
	  sudo -H rm -rf /Library/Java/JavaVirtualMachines/adoptopenjdk-11.jre
  else
    echo ' ... Leaving the OpenJDK v11 installed.'
  fi
fi
# WGS Extract Version 4 installs Azul JRE v17 AND Azul JRE v8
if [ -d /Library/Java/JavaVirtualMachines/zulu-17.jre ]; then
  read -p 'Do you want to remove Azul Java JRE 17 (WGSE v4) [y/N]? ' -n 1 -r ; echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    sudo -H rm -rf /Library/Java/JavaVirtualMachines/zulu-17.jre
  else
    echo ' ... Leaving the Azul JRE installed.'
  fi
fi
if [ -d /Library/Java/JavaVirtualMachines/zulu-8.jre ]; then
  read -p 'Do you want to remove Azul Java JRE 8 (WGSE v4) [y/N]? ' -n 1 -r ; echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    sudo -H rm -rf /Library/Java/JavaVirtualMachines/zulu-8.jre
  else
    echo ' ... Leaving the Azul JRE installed.'
  fi
fi
echo

echo '======================================================================================================'
# See https://guide.macports.org/chungked/installing_macports_uninstalling.html
echo 'Uninstalling MacPorts ...'
if [ -f /opt/local/bin/port ]; then
  # Find it hard to believe that only MacPorts installs in /opt/local and we should just wipe it out entirely
  read -p 'Do you want to remove Macports and all its programs [y/N]? ' -n 1 -r ; echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo 'MacPorts is deleting packages previously installed ...'
    sudo -H /opt/local/bin/port -fp uninstall installed | grep -v "Cleaning\|Deactivating\|Uninstalling"
    echo ' ... and now deleting the main MacPorts installation.'
    sudo dscl . -delete /Users/macports
    sudo dscl . -delete /Groups/macports
    sudo -H rm -rf /opt/local \
    	/Applications/DarwinPorts \
      /Applications/MacPorts \
	    /Library/LaunchDaemons/org.macports.* \
	    /Library/Receipts/DarwinPorts*.pkg \
	    /Library/Receipts/MacPorts*.pkg \
	    /Library/StartupItems/DarwinPortsStartup \
	    /Library/Tcl/darwinports1.0 \
	    /Library/Tcl/macports1.0 \
	    ~/.macports
  else
    echo ' ... Leaving the MacPorts application installed.'
  fi
fi
echo

echo '======================================================================================================'
# if we wipe out the folder; as instructed by Apple to do, then xcode install script errors when trying to reinstall
echo 'Uninstalling Apple Xcode CLI ...'
if [ -d /Library/Developer/CommandLineTools ]; then
  read -p 'Do you want to remove Apple Xcode CLI [y/N]? ' -n 1 -r ; echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
	  sudo -H rm -rf  /Library/Developer/CommandLineTools
	  echo 'Running mdfind -name "xcode" may help you find more to uninstall'
  else
    echo ' ... Leaving the Apple Xcode CLI tools installed.'
  fi
fi
echo

# Our local MacPorts BASH is no longer available ...
bash "${WGSEFIN}/scripts/zuninstall_common.sh" "$reflibdir"
