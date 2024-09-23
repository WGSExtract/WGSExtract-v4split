#!/usr/bin/env bash
# WGS Extract v4 in-place common scipt startup (MacOS specific)
# Copyright (C) 2021-2023 Randolph Harr
#
# Mainly used for install_macos.command and uninstall_macos.command. Adds functions in common such as macports
# install and uninstall, python uninstall, etc.
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.
#

if (( $# != 1 )) || ! (return 0 2>/dev/null) || [[ ! -d "$wgse_FP" ]]; then
  printf "Usage: source %s { install_dir } \n" "${BASH_SOURCE[0]##*/}"   # basename may not be available
  printf "  This script should only be sourced from internal scripts after zcommon.sh.\n"
  (return 0 2>/dev/null) && return 1 || exit 1
fi

#------------------------------------ MacOS MacPorts (un)Install  --------------------------------------------
#  Needed here as Installer may have to uninstall and then do a fresh install

#VERS=`defaults read loginwindow SystemVersionStampAsString`

_build_vers=$(sw_vers -buildVersion)
IFS="." read -ra _os_vers <<< "$osver"
if (( _os_vers[0] > 10 )) ; then
  _vers="${_os_vers[0]}.${_os_vers[1]}"       # New major.minor
elif (( _os_vers[0] = 10 )) ; then
  _vers="10.${_os_vers[1]}.${_os_vers[2]}"    # Old 10.najor.minor
else
  _vers="unknown"
fi
echo "MacOSX Version: ${_vers}+build${_build_vers} on ${cpu_arch}"
echo
export _os_vers     # Normally local as only used in routine below but treated like global in case not sourced

declare -rx _localport="/opt/local/bin/port"

_macports_wrong_OS() {
  # If _localport is for the wrong OS; exit code is true (0)
  "$_localport" info samtools 2>&1 >/dev/null | head -1 | grep -q "Error: Current platform"
}

macports_uninstall() {
  if [ ! -f "$_localport" ] ; then
    return 1
  fi

  # See https://guide.macports.org/chunked/installing.macports.uninstalling.html
  if ! _macports_wrong_OS ; then
    echo "   Deleting Macports installed packages ..."
    sudox "$_localport" -fp uninstall installed | grep -v "Cleaning\|Deactivating\|Uninstalling"
  # else echo "   Attempting to uninstall Macports from an earlier MacOS version ..."
  fi

  echo "   Deleting MacPorts login credentials ..."
  sudox dscl . -delete /Users/macports 2> /dev/null
  sudox dscl . -delete /Groups/macports 2> /dev/null

  # NOTE: Cannot use our rmrx on /opt/local. So use /opt/local/* with hope MacPorts is the only installation there
  # MacPorts just has too many common directories to give an explicit list (bin, lib, etc).
  echo "   Deleting MacPorts installation folders ..."
  sudo_rmrx /opt/local/* \
    /Applications/DarwinPorts \
    /Applications/MacPorts \
    /Library/LaunchDaemons/org.macports.* \
    /Library/Receipts/DarwinPorts*.pkg \
    /Library/Receipts/MacPorts*.pkg \
    /Library/StartupItems/DarwinPortsStartup \
    /Library/Tcl/darwinports1.0 \
    /Library/Tcl/macports1.0 \
    ~/.macports
}
export -f macports_uninstall

macports_install() {
  # todo Macports requires a specific version number and OS name for each MacOS version.  Not known ahead of release.
  #      Need to install the latest release for a given / latest OS version. Read a config file from the server?
  local ver="$1"   # MacPorts version (latest at time of release; e.g. 2.10.1)
  local _macportSP="https://github.com/macports/macports-base/releases/download"
  # _macportSP="https://distfiles.macports.org/MacPorts/${_macportSF}"  # requires _macportSF
  local _macportSF
  local strip

  echo "Installing MacPorts v${ver} on MacOS version ${_os_vers[0]}.${_os_vers[1]} in /opt/local."

  case ${_os_vers[0]} in
    10)   # Original MacOSX on x86_64 platform
      case ${_os_vers[1]} in
        15) _macportSF="MacPorts-${ver}-10.15-Catalina.pkg"     ;;
        14) _macportSF="MacPorts-${ver}-10.14-Mojave.pkg"       ;;
        13) _macportSF="MacPorts-${ver}-10.13-HighSierra.pkg"   ;;
        12) _macportSF="MacPorts-${ver}-10.12-Sierra.pkg"       ;;
         *) Echo "***ERROR: MacPorts cannot support older MacOS version 10.${_os_vers[1]}"
            exit 1   ;;
      esac   ;;

    # New MacOS versioning (requires name as well like before)
    11) _macportSF="MacPorts-${ver}-11-BigSur.pkg"     ;;
    12) _macportSF="MacPorts-${ver}-12-Monterey.pkg"   ;;
    13) _macportSF="MacPorts-${ver}-13-Ventura.pkg"    ;;
    14) _macportSF="MacPorts-${ver}-14-Sonoma.pkg"     ;;
    15) _macportSF="MacPorts-${ver}-15-Sequoia.pkg"    ;;
    *)  Echo "***ERROR: MacPorts support for MacOS Version: ${_os_vers[0]}.${_os_vers[1]} not yet available in WGS Extract"
        exit 1   ;;
  esac

  curlx -O "${_macportSP}/v${ver}/${_macportSF}"  # MacOS has issues with MacPorts SSL; so curl -k.
  # See https://github.com/WGSExtract/WGSExtract.github.io/discussions/9#discussioncomment-2923858

  strip='^--->  Computing\|^--->  Attempting\|^--->  Fetching\|^--->  Verifying\|^--->  Extracting\|^--->  Applying\|'
  strip+='\|^--->  Configuring\|^--->  Building\|^--->  Staging\|^--->  Cleaning\|^--->  Deactivating\|^--->  Activating'
  # Automatically puts it in _localport area which is /usr/local
  sudox installer -package "$_macportSF" -target /  |  grep -v "$strip"
  rmx "$_macportSF"
}
export -f macports_install

_python_rmdeflinks() {
  # Removes default links for python3 installation. $1 true means to force delete whether target exists or not
  local file fp

  for file in idle3 pip3 pydoc3 python3 python3-config python3-intel64 ; do
    fp="/usr/local/bin/$file"
    [[ -h "$fp" ]] && [[ $1 || ! -e "$fp" ]] && sudo_rmx "$fp"
  done
}

python_install() {
  local newver=$1   # e.g. 3.11.7
  local arrver=()  strver=""  curver="0.0.0"
  declare -i minver=0 majver=0
  local _pythonf _pythonp

  # Check if current version is older than newver; if so, unlink default version to force install of the newer version
  # shellcheck disable=SC2154
  if [ -f /usr/local/bin/python3 ]; then

    # We presume the alias for python3 will be to the latest version installed
    strver=$(/usr/local/bin/python3 --version)                                                    # python 3.11.7

    IFS=" " read -ra arrver -d '' <<<"$strver"  ;  curver=${arrver[1]//[$'\r\n']/}                # 3.11.7
    IFS='.' read -ra majmin -d '' <<<"$curver"  ;  majver=${majmin[0]}  ;  minver=${majmin[1]}    # 3 , 11

    if _verComp "$curver" "<" "$newver" ; then
      echo "Default Python v$curver is out of date."
      echo "  Resetting the default from v$curver to v$newver."
      _python_rmdeflinks true

      echo "  We can remove the old v$curver before installing the new one."
      python_uninstall "${majver}.${minver}"    # Todo Could just remove default links and leave it at that

    else
      echo "Python v$curver already installed and up-to-date."
    fi
  fi

  # Install when either python is not installed at all or the default installation is older than what we want.
  if [ ! -f /usr/local/bin/python3 ]; then
    echo "Installing Python $newver" '(ignoring labotomized Python in MacOS).'
    case "$cpu_arch" in
    x86_64*) _pythonf=python-${newver}-macos11.pkg ;;    # No longer separate arch installs needed
    arm*)    _pythonf=python-${newver}-macos11.pkg ;;    # Universal installer with native code per arch
    *)       echo "*** Error: Unknown MacOS Architecture ${cpu_arch}"
             exit 1 ;;
    esac
    _pythonp="https://www.python.org/ftp/python/${newver}/${_pythonf}"
    curlx -o "$_pythonf" "$_pythonp"
    sudox installer -package "$_pythonf" -target /
    rmx "$_pythonf"
  fi
}
export python_install

python_uninstall() {
  # Allows for one or more versions of python3 to be uninstalled. parameter is majmin like 3.8

  if [ -d "/Library/Frameworks/Python.framework/Versions/$1" ]; then
    readq "Do you want to remove Python v$1 [y/N]?"
    if [[ $REPLY =~ ^[Yy]$ ]]; then
      echo " ... removing Python v$1 libraries and modules ..."
      sudo_rmrx "/Library/Frameworks/Python.framework/Versions/$1"
      echo " ... removing Python v$1 application"
      sudo_rmrx "/Applications/Python $1"

      # Remove version specific symlinks
      # shellcheck disable=SC2086
      sudo_rmrx /usr/local/bin/{idle$1,python$1*,pip$1,pydoc$1}

      # Remove default symlinks if no longer valid (target is removed)
      _python_rmdeflinks false

    else
      echo " ... Leaving the Python $1 Application installed."

    fi
  fi
}
export python_uninstall

java_install() {
  # Parameters: dir name, text name, x86 name, arm name
  local _javaf _javap

  if ! (ls "/Library/Java/JavaVirtualMachines/$1" >/dev/null 2>&1 ); then
    echo "Installing Java JRE $2 ..."
    case "$cpu_arch" in
      x86_64*)  _javaf="$3"  ;;
      arm*)     _javaf="$4"  ;;
      *) echo "*** Error: Unknown MacOS Architecture ${cpu_arch}" ; exit 1 ;;
    esac
    _javap="https://cdn.azul.com/zulu/bin/${_javaf}.tar.gz"
    curlx -o "$1.tgz" "$_javap"
    #/opt/local/bin/7z x -tzip -y $1.tgz >/dev/null && rmx $1.tgz
    tar xf "$1.tgz"
    # shellcheck disable=SC2086
    sudo_mvx "${_javaf}/$1" /Library/Java/JavaVirtualMachines
    rmrx "$_javaf" "$1.tgz"
    echo " ... finished Java JRE $2 install."

  else
    echo "Java JRE $2 already installed."

  fi
}
export java_install

java_uninstall() {
  # Parameters: dir name, text name
  if [ -d "/Library/Java/JavaVirtualMachines/$1" ]; then
    readq "Do you want to remove Java JRE $2 [y/N]?"
    if [[ $REPLY =~ ^[Yy]$ ]]; then
      echo " ... removing Java JRE $2 ."
      sudo_rmrx "/Library/Java/JavaVirtualMachines/$1"

    else
      echo " ... Leaving Java JRE $2 installed."

    fi
  fi
}
export java_uninstall
