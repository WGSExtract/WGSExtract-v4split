#!/usr/bin/env bash
# WGS Extract v4 in-place common scipt startup (all platforms)
# Copyright (C) 2021-2022 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.
#
if [[ $# -ne 1 ]] ; then
  printf "Usage: source %s dummy\n" "$0"
  printf "  dummy is anything; required to avoid user click running directly.\n"
  printf "This should only be called from WGSE Installer internal scripts.\n"
  return
fi

export curlx="curl -kLZC - --retry 5"

# ------------------------------------------------------------------------------------------------
# PATH not fully set (yet); override builtin (ancient) BASH on path for many OSs
case $OSTYPE in
  msys* | cygwin*)
    bashx="/bin/bash.exe"
    if [[ ":$PATH:" != *":/usr/local/bin:"* ]]; then
      PATH="/usr/local/bin:/bin:${PATH}"
    fi   ;;
  darwin*)
    bashx="/opt/local/bin/bash"
    if [[ ":$PATH:" != *":/opt/local/bin:"* ]]; then
      PATH="/opt/local/bin:/opt/local/sbin:${PATH}"
    fi   ;;
  linux*)
    bashx="/usr/bin/env bash"  ;;
    # All tools installed in system release directories already on path by apt or our local installer
esac
export bashx
export PATH

# ------------------------------------------------------------------------------------------------
# Get users home directory; if in Windows, their true user home and not cygwin BASH one
case $OSTYPE in
  msys* | cygwin*)
    home=$(cygpath.exe -u %USERPROFILE%) ;;     # Below is cmd.exe BAT version
    # %CYGBIN%\cygpath.exe -u %USERPROFILE% > temp.txt  &  set /p home=<temp.txt  &  del temp.txt
  darwin* | linux*)
    home=~  ;;                                  # Autoexpands to the full path when assigned
  *)  printf "*** Error: unknown OSTYPE of %s\n" "$OSTYPE" &&  return 1  ;;
esac
export home

# ------------------------------------------------------------------------------------------------
# Make sure we are in the installation directory (and leave the variable there to find it again) ...
# very helpful tutorial: https://www.geeksforgeeks.org/bash-scripting-how-to-check-if-variable-is-set/
if [[ -z ${WGSEFIN+set} ]]; then      # We have to set before call in MacOS and Ubuntu; fails if relative path in $0
  WGSEDIR=$(dirname "$0")             # Get the script location to determine install directory
  WGSEABS=$(cd "$WGSEDIR"; pwd)       # By cd'ing to it, resolve any aliases and symlinks
  if [ "$(basename "${WGSEABS}")" == "scripts" ]; then
    WGSEABS=$(dirname "${WGSEABS}")   # In case in scripts/ subdirectory
  fi
  WGSEFIN=${WGSEABS/ /\\}/            # Escape any embedded spaces; add trailing slash
elif [ "$(basename "${WGSEFIN}")" == "scripts" ]; then    # We ignored scipts check in simplified, early uses
  WGSEABS=$(dirname "${WGSEABS}")
  WGSEFIN=${WGSEABS/ /\\}/
fi
cd "${WGSEFIN}"
export WGSEFIN

# ------------------------------------------------------------------------------------------------
# Get OS Release version info (1-3 parts usually; in array)
case $OSTYPE in
  msys* | cygwin*)
    # In Cygwin, the main cygwin DLL is the Unix kernel version.  base-cygwin is more a cygwin release version.
    # Presume we do not want a windows version which is pretty useless anyway; builds are more useful there.
    osrelease=$(cygcheck -c base-cygwin| grep base-cygwin | tr -s "[:space:]" | cut -d" " -f2)
    osrelease=${osrelease//-/.} ;;
  darwin*)
    # Pre BigSur, versions were 10.maj.min.  Since BigSur, version are maj.min with BigSur starting at 11.
    osrelease=$(sw_vers -productVersion)  ;;
  linux*)
    # This only works for Ubuntu that has the lsb-release file
    [ -e /etc/lsb-release ] && IFS='=' read -ra elements <<<$(grep "ION=\"Ubuntu [12]" /etc/lsb-release)
    [ ${#elements[@]} -eq 2 ] && IFS=' ' read -ra parts <<<"${elements[1]}"
    [ ${#parts[@]} -gt 1 ] && osrelease=${parts[1]}
    case ${osrelease} in
      18*|20*|22*)  ;;
      *)  echo '***Warning: We only handle Ubuntu LTS releases: 18, 20, 22; setting to 18'
          osrelease="18.04.0"
    esac  ;;
esac
cpu_arch=$(uname -m)    # Generally, always x86_64. But may be aarm64 for Apple M1/M2's
export osrelease
export cpu_arch


# ------------------------------------------------------------------------------------------------
# Version check system / URLs
#  Similar function needed in install_windows.bat so replicated in cmd.exe form there

export base_url=""
get_base_url() {    # No parameters; sets base_url from scripts/installer.json file (default if not there)

  installer_json="${WGSEFIN}/scripts/installer.json"

  if ! ( command -v jq &> /dev/null && [ -e "$installer_json" ] ); then      # if cannot process; use defaults
    export release_track="Alpha"
    export base_url="https://raw.githubusercontent.com/WGSExtract/WGSExtract-Dev/master/Alpha"
  else
    release_track=$(jq -r .\"track.type\" "$installer_json")  ;  export release_track
    base_url=$(jq -r .\"track.baseURL."${release_track}"\" "$installer_json")  ;  export base_url
  fi
}

export latest_package_url=""
get_latest_package_url() {     # $1 is package; uses and maybe gets $base_url
  [ -z "$base_url" ] && get_base_url
  case $1 in
    program)  latest_package_url="${base_url}/program/version.json"            ;;
    reflib)   latest_package_url="${base_url}/reference/version.json"          ;;
    tools)    latest_package_url="${base_url}/jartools/version.json"           ;;
    bioinfo)  latest_package_url="${base_url}/cygwin64/usr/local/version.json" ;;
    cygwin64) latest_package_url="${base_url}/cygwin64/version.json"           ;;  # see Install_windows.bat
    *)        latest_package_url="${base_url}/program/version.json"
      echo "ERROR - Unknown release package type $1; using program instead"  ;;
  esac
}

get_latest_release_info () {        # $1 is the package name (key in json)
  echo "Retrieving the latest available version info for package $1 in WGS Extract" > /dev/tty  # Use $(tty) if ever an issue
  get_latest_package_url "$1"

  ${curlx} -o latest.json "$latest_package_url"

  if [ -e latest.json ]; then
    latestVer=$(jq -r .\""${1}".version\" latest.json)   ; export latestVer
    latestDate=$(jq -r .\""${1}".date\" latest.json)     ; export latestDate
    latestURL=$(jq -r .\""${1}".URL\" latest.json)       ; export latestURL
    echo "Found package $1 latest available version ${latestVer}, date ${latestDate}" > /dev/tty
    rm latest.json || true
  else
    latestVer=0
    latestDate="unk"
    latestURL=""
    echo "*** ERROR: Could not find latest version file for package $1" > /dev/tty
  fi
}

read_current_release_info () {      # $1 is the package name (key in json), $2 is the json file
  echo "Retrieving the current installed version info for package $1 in WGS Extract" > /dev/tty  # Use $(tty) if ever an issue
  if [ -e "$2" ]; then
    currentVer=$(jq -r .\""${1}".version\" "$2")   ; export currentVer
    currentDate=$(jq -r .\""${1}".date\" "$2")     ; export currentDate
    currentURL=$(jq -r .\""${1}".URL\" "$2")       ; export currentURL
    echo "Found package $1 current installed version ${currentVer}, date ${currentDate}" > /dev/tty
  else
    export currentVer=0
    export currentDate="unk"
    export currentURL=""
    echo "*** ERROR: Could not find latest version for package $1 in local file $2" > /dev/tty
  fi
}

# ------------------------------------------------------------------------------------------------
# Need to check settings in case the user moved the reference library; relies on other settings in this file
# Needed in uninstall_windows.bat before deleting jq there so replicated this code in cmd.exe style there
find_reflibdir () {
  # In case called before jq installed (during WGSE installation; by Library command without main install, etc)
  if ! command -v jq &> /dev/null ; then      # Should have been installed already ...
    echo 'JQ is needed by this script and not found.  See https://github.com/stedolan/jq/ for more information.'
    export reflibdir=
    return
  fi

  # Could be one liners but this seems cleaner; could be if-then-else as well.
  newreflib="null"                        # If command below fails; then returns 0/"null"
  if [[ -e "${home}/.wgsextract" ]]; then
    newreflib=$(jq -r '."reflib.FP"' "${home}/.wgsextract" )   # Return string from settings (else 0/"null")
  fi
  reflibdir="${WGSEFIN}reference/"          # Default location in installation directory
  if [[ "$newreflib" != "null" ]]; then
    echo "Installation Reference Library was ${reflibdir} but now using Reference Library at ${newreflib}" > /dev/tty
    reflibdir="${newreflib}"                 # From settings file -- reference library was moved
  fi
  export reflibdir
}

install_or_upgrade() {    # $1 is package
  zipfile="$1.zip"          # Temporary zip file name after download amd before extract
  zipdir="WGSExtractv4"     # Directory stored in zip files
  destpath="."              # Where to put the archive content
  case $1 in
    program)
      longname="Program"
      verdir=program/   ;;
    reflib)
      longname="Reference Library"
      find_reflibdir
      verdir="${reflibdir}" ;;
    tools)
      longname="Local Tools"
      verdir=jartools/   ;;
    bioinfo)    # Windows only
      longname="Local Bioinformatic Tools"
      verdir=/usr/local/
      zipdir="local"
      destpath=$(cygpath -u /usr) ;;
    cygwin64)   # Windows only
      longname="Cygwin64 "
      verdir=cygwin64/ ;;
    *)
      echo "ERROR -- unknown package type $1"
      return ;;
  esac

  # Get latest available version info
  get_latest_release_info "$1"

  # Compare current to latest release info; decide what needs to be done.
  export replace=true
  export upgrade=false
  if [[ -d "$verdir" && -e "${verdir}version.json" ]]; then

    read_current_release_info "$1" "${verdir}version.json"

    if (( latestVer <= currentVer )); then
      echo "*** WGS Extract ${longname} v${currentVer} is already installed and up-to-date."
      replace=false
    else
      start_mesg="*** UPGRADING the WGS Extract ${longname} from v${currentVer} ..."
      end_mesg="... finished installing the WGS Extract ${longname} v${latestVer}."
      upgrade=true
    fi
  else
    # We assume that if no version.json file then currently running installer is the latest. So no "upgrade"
    start_mesg="*** INSTALLING the WGS Extract ${longname} v${latestVer} ..."
    end_mesg="... finished installing the WGS Extract ${longname} v${latestVer}."
  fi

  # If local tools need to be updated; do it now.
  if "$replace"; then
    echo "$start_mesg"

    ${curlx} -o "$zipfile" "$latestURL"     # Get the package from the internet to a local .zip

    if [[ -e $zipfile ]]; then              # With downloaded package ...

      case $OSTYPE in                       # OS specific uncompress
        msys* | cygwin*)
          powershell Expand-Archive -LiteralPath "$zipfile" -DestinationPath "$destpath" -Force && rm -f "$zipfile"  ;;
        darwin*)    7zz x -tzip -y "$zipfile" >/dev/null && rm -f "$zipfile"  ;;
        linux*)     7z  x -tzip -y "$zipfile" >/dev/null && rm -f "$zipfile"  ;;
      esac

      case $1 in    # Handle package specific installation steps from unzipped files
        program)
          \cp -rf ${zipdir}/* .
          chmod a+x ./*.bat ./*.sh ./*.command scripts/*.sh  ;;
        reflib)
          \cp  -f ${zipdir}/Library.* . && chmod a+x Library* || true
          \cp -rf ${zipdir}/scripts .   && chmod a+x scripts/*.sh || true
          [ ! -d ${reflibdir} ] && mkdir "${reflibdir}"
          \cp -rf ${zipdir}/reference/* "${reflibdir}"  ;;
        tools)
          \cp -rf ${zipdir}/* .     # Simple copy everything; allows easy additions as needed
          chmod a+x FastQC/*.bat FastQC/fastqc  ;;
        bioinfo)    # Expands zip file right into /usr/local so nothing to do
          ;;
        cygwin64)   # This is handled in the Install_windows.bat file as it brings in the BASH environment
          ;;
        *)
      esac
      rm -rf ${zipdir} || true

      echo "$end_mesg"
    else
      echo "*** FAILURE in trying to download the package ${longname} v${latestVer}"
    fi
  fi
  # globals $replace and $upgrade will be used outside this function
}