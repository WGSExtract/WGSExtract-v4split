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
# Also see https://stackoverflow.com/revisions/16753536/7
if [[ -z ${WGSEFIN:+set} ]]; then     # We have to set before call in MacOS and Ubuntu; fails if relative path in $0
  WGSEDIR=$(dirname "$0")             # Get the script location to determine install directory
  WGSEABS=$(cd "$WGSEDIR"; pwd)       # By cd'ing to it, resolve any aliases and symlinks
  if [[ $(basename "${WGSEABS}") == "scripts" ]]; then
    WGSEFIN=$(dirname "${WGSEABS}")   # In case in scripts/ subdirectory then move up a level
  else
    WGSEFIN="${WGSEABS}"              # REMOVED Escape any embedded spaces; add trailing slash ${WGSEABS/ /\\ }/
  fi
elif [[ $(basename "${WGSEFIN}") == "scripts" ]]; then    # We ignored scipts check in simplified, early uses
  WGSEFIN=$(dirname "${WGSEFIN}")     # Get directory next level up
fi
cd "${WGSEFIN}"                       # cd will accept "sp ace", sp\ ace, but not "sp\ ace"; which we had at first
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
# Need to check wgse settings in case the user moved the reference library; relies on other settings in this file
# Needed in uninstall_windows.bat before deleting jq there so replicated this code in cmd.exe style there also
declare reflibdir
find_reflibdir () {
  # In case called before jq installed (during WGSE installation; by Library command before full install, etc)
  if ! command -v jq &> /dev/null ; then      # Should have been installed already ...
    echo 'JQ is needed by this script and not found.  See https://github.com/stedolan/jq/ for more information.'
    export reflibdir=""
    return
  fi

  # Could be one liners but this seems cleaner; could be if-then-else as well.
  newreflib="null"                        # If command below fails; then returns 0/"null"
  if [[ -e "${home}/.wgsextract" ]]; then
    newreflib=$(jq -r '."reflib.FP"' "${home}/.wgsextract" )   # Return string from settings (else 0/"null")
  fi

  reflibdir="${WGSEFIN}/reference/"          # Default location in installation directory
  if [[ "$newreflib" != "null" ]]; then
    echo "Installation Reference Library was ${reflibdir} but now using Reference Library at ${newreflib}"
    reflibdir="${newreflib}"                 # From settings file -- reference library was moved
  fi

  export reflibdir
# echo "find_reflibdir: $reflibdir"
}

# ------------------------------------------------------------------------------------------------
# Version check system
#  Similar function needed in install_windows.bat so replicated in cmd.exe form there

export release_track=""
export latest_package_url=""
get_latest_json() {     # $1 is package; uses and maybe gets $base_url

  saved_package_url="$latest_package_url"
  if [[ -z "$release_track" && -z "$latest_package_url" ]]; then
    release_json="${WGSEFIN}/release.json"

    if command -v jq &> /dev/null && [ -e "$release_json" ] ; then
      release_track=$(jq -r .\"release\".\"track\" "$release_json")
#      base_url=$(jq -r .\"release\".\"baseURL\" "$release_json")
      latest_package_url=$(jq -r .\"release\".\""${release_track}"URL\" "$release_json")
    else    # defaults for old releases without version files and release.json
      release_track="Alpha"
      latest_package_url="https://raw.githubusercontent.com/WGSExtract/WGSExtract-Dev/master/latest-release-Alpha.json"
    fi
  fi

#  if [ "$release_track" == "Dev" ]; then     # Override for Dev track to get individual files from installed structure
#    case $1 in
#      installer)  latest_package_url="${base_url}/scripts/installer.json"          ;;
#      program)    latest_package_url="${base_url}/program/program.json"            ;;
#      reflib)     latest_package_url="${base_url}/reference/reflib.json"           ;;
#      tools)      latest_package_url="${base_url}/jartools/tools.json"             ;;
#      bioinfo)    latest_package_url="${base_url}/cygwin64/usr/local/bioinfo.json" ;;
#      cygwin64)   latest_package_url="${base_url}/cygwin64/cygwin64.json"          ;;
#    esac
#  fi

  if ! [[ -e latest.json && "$latest_package_url" == "$saved_package_url" ]]; then
    echo "Retrieving the WGS Extract latest available release info (track ${release_track}, package $1)."
    ${curlx} -o latest.json "$latest_package_url"
  fi

  export release_track
  export latest_package_url     # Provides source definition for latest.json file
}

get_latest_release_info () {      # $1 is the package name (key in json)
  get_latest_json "$1"     # Returns release_track, latest_package_url and latest.json file for a given package

  if [ -e latest.json ]; then
    latestVer=$(jq -r .\""$1"\".\"version\" latest.json)
    latestDate=$(jq -r .\""$1"\".\"date\" latest.json)
    latestURL=$(jq -r .\""$1"\".\"URL\" latest.json)
    echo "Found package $1 latest available version ${latestVer}, date ${latestDate}"
  else
    latestVer=0
    latestDate="unk"
    latestURL=""
    echo "*** ERROR: Could not find latest version file for package $1"
  fi

  export latestVer
  export latestDate
  export latestURL
#  echo "get_latest_release: ver $latestVer, date $latestDate, URL $latestURL"
}

read_current_release_info () {      # $1 is the package name (key in json), $2 is the json file
  # echo "Retrieving the WGS Extract package $1 current installed release info."  # Use > $(tty) or /dev/tty if an issue

  if [ -e "$2" ]; then
    currentVer=$(jq -r .\""$1"\".\"version\" "$2")
    currentDate=$(jq -r .\""$1"\".\"date\" "$2")
    currentURL=$(jq -r .\""$1"\".\"URL\" "$2")
    echo "Found package $1 current installed version ${currentVer}, date ${currentDate}"
  else
    currentVer=0
    currentDate="unk"
    currentURL=""
    echo "*** ERROR: Could not find latest version for package $1 in local file $2"
  fi

  export currentVer
  export currentDate
  export currentURL
#  echo "get_current_release: ver $currentVer, date $currentDate, URL $currentURL"
}

export newTrack=true
check_release_track() { # $1 is the new release.json file, existing is found in ./release.json
  newTrack=true     # Default is to force a new release.json file to be installed
  if [ -e release.json ] && [ -e "$1" ]; then
    currentTrack=$(jq -r .\"release\".\"track\" release.json)
    newTrack=$(jq -r .\"release\".\"track\" $1)
    if [ "$currentTrack" == "$newTrack" ]; then
      newTrack=false
    fi
  fi
  export newTrack
}

install_or_upgrade() {    # $1 is package
  zipfile="$1.zip"        # Temporary zip file name after download amd before extract
  zipdir="WGSExtractv4"   # Directory stored in zip files (set in make_release.sh)
  destpath="."            # Where to put the archive content

  # Get latest available version info
  get_latest_release_info "$1"    # Sets three latest* variables

  case $1 in
    installer)
      verdir=scripts/      ;  longname="Installer"  ;;
    program)
      verdir=program/      ;  longname="Program"   ;;
    reflib)
      find_reflibdir
      verdir="${reflibdir}";  longname="Reference Library" ;;
    tools)
      verdir=jartools/     ;  longname="Local Tools"  ;;
    bioinfo)    # Windows stage2 installer only; path local to the cygwin environment
      zipdir="local"       ;  destpath=$(cygpath -u /usr)       # Override defaults
      verdir=/usr/local/   ;  longname="Bioinformatic Tools"  ;;
    cygwin64)   # Windows only (not really handled here; See install_windows.bat)
      verdir=cygwin64/     ;  longname="Cygwin64"  ;;
    *)
      echo "ERROR -- unknown package type $1"
      return ;;
  esac
  current_json="${verdir}$1.json"     # Originally named version.json, now $package.json

  # Compare current to latest release info; decide what needs to be done.
  replace=true  ;  upgrade=false
  if [[ -d "$verdir" && -e "$current_json" ]]; then
    read_current_release_info "$1" "$current_json"      # Sets three current* variables

    if (( latestVer <= currentVer )); then
      echo "*** WGS Extract ${longname} v${currentVer} is already installed and up-to-date."
      replace=false
    else
      start_mesg="*** UPGRADING the WGS Extract ${longname} from v${currentVer} ..."
      end_mesg="... finished installing the WGS Extract ${longname} v${latestVer}."
      upgrade=true
    fi
  else
    # We assume that if no json file then no "upgrade"; only new / "replace"
    start_mesg="*** INSTALLING the WGS Extract ${longname} v${latestVer} ..."
    end_mesg="... finished installing the WGS Extract ${longname} v${latestVer}."
  fi

  # If local package needs to be replaced, do it now.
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
        installer)
          # We generally will only replace the local release.json file if we change tracks (or it does not exist yet)
          check_release_track "$zipdir/release.json"    # Sets global $newTrack if changing release track
          if [[ ! -e release.json || $newTrack ]]; then
            mv "${zipdir}/release.json" .  # Preserve old file in case developer forced there own URLs
          fi

          # To force update release.json when in the same track, will have to store release-override.json in the archive
          if [ -e "${zipdir}/release-override.json" ]; then
            mv "${zipdir}/release-override.json" release.json
          fi

          { # *** Critical code area ; this script will change with download. So force a pre-read of critical section
          \cp -rf ${zipdir}/* .

          rm -rf ${zipdir} || true
          echo "$end_mesg"

          # Need to restart installation as installer script changed; when rerunning, will not upgrade again
          echo
          echo '****************************************************************************************************'
          echo '*** Need to restart the WGS Extract v4 installer with the upgraded installer scripts.'
          echo '****************************************************************************************************'
          echo
          read -r -p 'Press enter / return to restart the WGSE installer ...'
          case $OSTYPE in
            msys* | cygwin*)  $(cygpath "$COMSPEC") /c Install_windows.bat  ;;
            darwin*)          ${bashx} Install_macos.command  ;;
            linux*)           ${bashx} Install_ubuntu.sh  ;;
          esac
          exit 10     # Exit this script with status 10 as we already restarted the new one
          } ;;   # *** End of critical code area

        program)
          \cp -rf ${zipdir}/* .
          chmod a+x ./*.bat ./*.sh ./*.command scripts/*.sh  ;;

        reflib)
          \cp  -f ${zipdir}/Library.* . && chmod a+x Library* || true
          \cp -rf ${zipdir}/scripts .   && chmod a+x scripts/*.sh || true
          [ ! -d "${reflibdir}" ] && mkdir "${reflibdir}"
          \cp -rf ${zipdir}/reference/* "${reflibdir}"  ;;

        tools)
          \cp -rf ${zipdir}/* .     # Simple copy everything; allows easy additions as needed
          chmod a+x FastQC/*.bat FastQC/fastqc  ;;

        bioinfo)
          ;;        # Expands zip file right into /usr/local so nothing to do

        cygwin64|*)
          echo "*** ERROR - Unexpected package type $1 during Install or Upgrade"  ;;
          # This is handled in the Install_windows.bat file as it brings in the BASH environment
      esac

      rm -rf ${zipdir} || true
      echo "$end_mesg"
    else
      echo "*** FAILURE in trying to download the package ${longname} v${latestVer}"
    fi

  fi
  export replace
  export upgrade
#  echo "install or upgrade $1 $2: replace $replace, upgrade $upgrade"
}