#!/usr/bin/env bash
# WGS Extract script to make release ZIPs
# Copyright (C) 2021-22 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.
#

declare -f read_current_release_info
declare currentVer
declare currentDate
declare zipdir
source zcommon.sh dummy       # Leaves us in the main install / developer directory (not scripts/)
cd "${WGSEFIN}"

#---------------------------------------------------------------------------------------------------------------
# IMPORTANT: The below URL pointers are generic to WGSExtract-<track>_latest_installer.zip files. We update
# the scripts/install.json file with the below when called with alltracks.  Otherwise, whatever is in the
# install.json file will be retained and use to make the latest-release-Track.json file.
declare URL=""
update_installer_json() {   # $1 is the release track being worked on, $2 the json file to update
  case $1 in
    Beta)  URL='https://api.onedrive.com/v1.0/shares/s!AgorjTSMFYpjgVqeoqNh1CaEBFTP/root/content'  ;;
    Alpha) URL='https://api.onedrive.com/v1.0/shares/s!AgorjTSMFYpjgV6ikgKNxHey5rlV/root/content'  ;;
    Dev)   URL='https://api.onedrive.com/v1.0/shares/s!AgorjTSMFYpjgV3LAoROT5vUw5tR/root/content'  ;;
  esac
  if [ -e "$2" ]; then
    tmpfile=$(mktemp)
    jq --arg URL "$URL" '."installer"."URL" |= $URL' "$2" > "$tmpfile"
    cp "$tmpfile" "$2"  &&  rm "$tmpfile"    # mv on a mktemp file does not work in all OSs
  fi
}

#---------------------------------------------------------------------------------------------------------------
# Release.json is generated from scratch and stored in each installer ZIP archive.
# The baseURL is only used if the old Development directory of individual jsons is used.  Otherwise, complete
# URLs for each track enable a local developer to set individual tracks to different test locations.
# Developers can override a URL in the release.json file with entries pointing to a local file. For example,
# file:////randy-pc2/wgse/dev/latest-release-Dev.json ,
# file:///c:/wgse/dev/latest-release-Dev.json or
# file:///wgse/dev/latest-release-Dev.json .
# smb://randy-oc/ and cifs://randy-pc/ are supposed to work also but is turned off or blocked in MacOS.
make_release_json() {     # parameter $1 is release track
  printf '{ \n'
  printf '  "release": { \n'
  printf '    "track": "%s", \n' "$1"
  printf '    "__comment0": "WGS Extract Installer release track control", \n'
  printf '    "__comment1": "Set release.track to choose the URL below to find the latest version json.", \n'
  printf '    "__comment2": "Stored in the installation root folder. Edit to change the track before (re)running the installer.", \n'
  printf '    "baseURL":"https://raw.githubusercontent.com/WGSExtract/WGSExtract-Dev/master/", \n'
  printf '    "DevURL": "https://raw.githubusercontent.com/WGSExtract/WGSExtract-Dev/master/latest-release-Dev.json", \n'
  printf '    "AlphaURL": "https://raw.githubusercontent.com/WGSExtract/WGSExtract-Dev/master/latest-release-Alpha.json", \n'
  printf '    "BetaURL": "https://raw.githubusercontent.com/WGSExtract/WGSExtract-Dev/master/latest-release-Beta.json", \n'
  printf '    "__comment3": "Developers, you can replace URLs above with file:///path to test before release." \n'
  printf '   } \n'
  printf '} \n'
}

print_usage() {
  echo "Usage: $0 [ allpacks | installer | program | reflib | tools ] [ alltracks | Dev | Alpha | Beta ]"
  echo "  Specify one of the packages to make. Or allpacks to make all.  If allpacks or installer"
  echo "  is specified, then also specify the release track to make. Or alltracks to make all."
}

#------------------------------------------------------------------------------------------------------------------

# Specifically to be run on MacOS to get permissions setup correctly when unzip'ed on Unix platforms
case $OSTYPE in
  darwin*) ;;     # Ignore / OK if MacOS
  *) echo '*** Error: Must be run from MacOS to get permissions and filetype in .zip set correctly' ; exit 1  ;;
esac

# Need to make sure $zipdir directory does not exist; will not delete in case important
if [ -f ../$zipdir ]; then
  echo "$zipdir directory already exists and may not be empty. Please delete first."
  exit 1
fi

#------------------------------------------------------------------------------------------------------------------
# Process parameters so we know whether to display usage or not
bad_params=false  ;  all_tracks=false
make_installer=false  ;  make_program=false  ;  make_reflib=false  ;  make_tools=false  ;  make_release=false
make_Dev=false  ;  make_Alpha=false  ;  make_Beta=false
if [ -n "$1" ]; then
  case $1 in
    # No longer generate the full ZIP; but still use its bom to subset to create the below packages
    allpacks)
      make_installer=true
      make_program=true
      make_reflib=true
      make_tools=true ;;
    installer) make_installer=true ;;
    program)   make_program=true ;;
    reflib)    make_reflib=true ;;
    tools)     make_tools=true ;;
    release)   make_release=true ;;
    *)         bad_params=true
      echo "ERROR: Bad package designator $1" ;;
  esac
  if [[ "$1" == "allpacks" || "$1" == "installer" || "$1" == "release" ]]; then
    if (( $# == 2 )) ; then
      case $2 in
        alltracks)
          all_tracks=true
          make_Dev=true
          make_Alpha=true
          make_Beta=true  ;;
        Dev)    make_Dev=true  ;;
        Alpha)  make_Alpha=true  ;;
        Beta)   make_Beta=true  ;;
        *)      bad_params=true
          echo "ERROR: Bad track designator $1" ;;
      esac
    else
      echo "ERROR: Missing release track type when allpacks or installer package specified"
      bad_params=true
    fi
  elif (( $# == 2 )) ; then
    echo "ERROR: Extra parameter -- $2"
    bad_params=true
  fi
fi

if (( $# < 1 )) || (( $# > 2 )) || "$bad_params"; then
  print_usage >/dev/tty
  exit
fi

#   See https://github.com/stedolan/jq/ for more information but does not have arm64 version
if $make_installer && ! command -v jq &> /dev/null ; then   # Part of Macports with the WGSExtract installation
  echo 'JQ is not found and needed by this script to make an installer.'
  exit
fi


#------------------------------------------------------------------------------------------------------------------
# We create three package and three Installer .zip files. One Installer .zip for each release track type.
# The three package scripts are: Reference Library, Local Tools, and everything else (Program).
# The reference library package is a large, binary blob and always been most of the release size.  The Library
# does not update often.  So this allows for separate versioning and quick, reliable upgrade of just the Program
# independent of the more static reference library elements.  The microarray templates are now in the reference library.
# yleaf with its templates are kept together. And redistributed with jartools/Haplogrep and FastQC; the three
# as the tools package. The Program package is mainly the program/ folder as well as the user-
# initiated WGSExtract start script and Library script at the top level. Some scripts/ files are common but included
# in the installer package solely. They are mutually exclusive content ZIP archives.  The Installer, Program,
# Reference Library and Tools ZIP archives, when merged, create the old Full ZIP archive (sans cygwin64 and bioinfo
# on Windows machines). The make_release preps by creating the correct latest.json file (and checking in on github)
# and copying the installer zip file over the "latest" installer file name.
#
# We use the bom's with ditto to create the archives.  Apple MacOS only trusts ZIPs made this way. Others do not care.

# Assure correct permissions for key files
chmod 0755 ./*.bat ./*.command ./*.sh scripts/*.sh
chmod 0644 ./*.txt

# Use BOM tools to create lists of files we want.  We first create a list of everything in the development directory.
# Then remove what we know we do not want.  Must be careful as could snare unintended temporary or not-ready-for-release
# files.  Therefore must use a clean development directory or exceptions must be explicitely listed here.
# grep -v gets rid of files and directories equally well.  -s Dev gives IO error if a mounted volume in vmware

echo
echo '================================================================================================='
if ! [[ -e dev.bom && dev.bom -nt scripts && dev.bom -nt program && dev.bom -nt reference && dev.bom -nt jartools ]]; then
  echo 'Making Full listing of development directory as a BOM'
  echo '  (Note: this takes longer as the Python cache directories, Windows tools, etc get picked up)'
  rm -f dev.bom
  mkbom -s . dev.bom
else
  echo 'Found latest development directoy full listing BOM already exists'
fi

echo
echo 'Making full release BOM from the trimmed development BOM (remove items we know we do not want)'
lsbom dev.bom | grep -v "^./yleaf_3\|^./jre\|^./python\|^./cygwin64\|^./IGV\|^./WGSExtract-\|./latest\|.bom" \
  | grep -v "^./reference/genomes/\|^./temp/\|.idea\|__pycache__\|DS_Store\|samtools.exe.stackdump" > dev_full.lst
  # Strip out content of temp/ but leave temp/; ditto for reference/genomes/
# added the below into the v3 (Java) Tools Release so removed from strip script:
#  | grep -v "^./jartools/gatk-package-4\|^./jartools/picard\|^./jartools/GenomeAnalysisTK.jar\|^./jartools/DISCVRSeq.jar"\

mkbom -s -i dev_full.lst dev_full.bom
rm dev_full.lst  # dev.bom  leave around as dev.bom is longest running step; so multiple make_release runs can be made

if "$make_installer"; then
  echo
  echo 'Making Installer BOM with only installer & uninstaller scripts, readme, scripts folder, temp folder'
  lsbom dev_full.bom | grep "^./Install_\|^./Uninstall_\|^./00README\|Terminal__Linux.sh\|^./scripts\|^.$" \
    | grep -v "refgenome\|bwa-kit" > dev_installer.lst   # Things to remove from scripts/: Ref Lib scripts

  mkbom -s -i dev_installer.lst dev_installer.bom
  rm dev_installer.lst
fi

if "$make_program"; then
  echo
  echo 'Making Program BOM with program and open_source* folders; WGSExtract.* start scripts'
  lsbom dev_full.bom | grep "^./program\|^./open_source_licenses\|^./Betav4_Rel\|^./WGSExtract\.\|^.$" > dev_program.lst
  lsbom dev_full.bom | grep "^./Library\.\|^./Library_\|^./scripts\|^./WGSExtract_Linux.sh" \
    | grep -v "installer.json\|00README\|make_release\|^./scripts/z" >> dev_program.lst   # Formerly in reflib

  mkbom -s -i dev_program.lst dev_program.bom
  rm dev_program.lst
fi

if "$make_reflib"; then
  echo
  echo 'Making Reference Library BOM using only the reference library subdirectory and Library scripts.'
  lsbom dev_full.bom | grep "^./reference\|^.$" > dev_reflib.lst    # Removed genomes/* when making dev_full.bom
  # Moved Library* and scripts/*refgenome scripts to program package; leaving reflib to be just the reference/ blob

  mkbom -s -i dev_reflib.lst dev_reflib.bom
  rm dev_reflib.lst
fi

if "$make_tools"; then
  echo
  echo 'Making Local Tools BOM using only the yLeaf, FastQC and jartools folders.'
  lsbom dev_full.bom | grep "^./jartools\|^./yleaf\|^./FastQC\|^.$" > dev_tools.lst
  # yLeaf has major bug fixes by us.  Haplogroup is easier to distribute and use this way.
  # FastQC is unreliable to retrieve from the BAbraham servers. So we simply distribute here.
  # https://www.bioinformatics.babraham.ac.uk/projects/fastqc/fastqc_v0.11.9.zip
  # https://downloads.sourceforge.net/project/fastqc.mirror/v0.11.9/v0.11.9.zip

  mkbom -s -i dev_tools.lst dev_tools.bom
  rm dev_tools.lst
fi

# Now that we have the BOMs, we can create the ZIPs from them.
echo
echo '================================================================================================='''
echo ' Making ZIP files from BOM lists'

get_package_version() {   # $1 is package name

  case $1 in
    full)       packjson="program/program.json" ; pack="program"  ;;    # Not made anymore
    installer)  packjson="scripts/$1.json"      ; pack="$1"  ;;
    program)    packjson="program/$1.json"      ; pack="$1"  ;;
    reflib)     packjson="reference/$1.json"    ; pack="$1"  ;;
    tools)      packjson="jartools/$1.json"     ; pack="$1"  ;;
    # Remember, Cygwin64 and bioinfo packages are handled in special, separate Windows release scripts for each
    *) echo "INTERNAL ERROR -- illegal package name $1" && exit
  esac

  # cver=0  ;  cdate=$(date +"%d%b%Y")                  # defaults
  read_current_release_info "$pack" "$packjson"         # from scripts/zcommon; sets currentVer and currentDate

  export cver="$currentVer"
  export cdate="$currentDate"
}

make_latest_release_json() {    # $1 is the release track to make, $2 the updated installer.json file
  # We simply merge all the individual JSON files into one big one to create the latest-release.json file
  jq -s '.[0] + .[1] + .[2] + .[3] + .[4] + .[5]' \
    "$2" program/program.json reference/reflib.json jartools/tools.json \
    cygwin64/cygwin64.json cygwin64/usr/local/bioinfo.json > "latest-release-$1.json"
}

make_zip () {     # parameter $1 is the package name; $2 the release track for the installer package only

  # Setup $archive name with track, version, and date info
  if [ "$1" == "installer" ]; then
    echo "*** Making WGS Extract $2 installer ZIP ***"
    [ "$2" == "Dev" ] && ctrack="$2" || ctrack="$2v"      # duplicated v looks odd
    track="$2"
  else                                                    # all packages other than the installer
    echo "*** Making WGS Extract package $1 ZIP ***"
    ctrack="v"                                            # Packages other than installer are not track dependent
    track="Dev"                                           # Set track to Dev for all packages other than installer
  fi

  get_package_version "$1"                            # Sets $cver and $cdate

  archive="WGSExtract-${ctrack}${cver}_${cdate}_$1.zip"

  ditto -c -k --bom "dev_$1.bom" . "temp_$1.zip"   		# Create .zip from our release bom from inside dev
  ditto -x -k "temp_$1.zip" "$zipdir"               	# Unzip into $zipdir directory

  if [ "$1" == "installer" ]; then                    # Need a unique release.json and installer.json for each track

    make_release_json "$2" > "$zipdir/release.json"  # Track set is only thing unique in release.json
    # Note: the default behavior is to ignore this release.json file when installing; unless a change-of track or
    #  non-existing. To force the release.json in upgrades, include a copy as release-override.json
    # cp "$zipdir/release.json" "$zipdir/releas-override.json"

    if "$all_tracks" ; then                           # URL is reset to one needed for this track
      update_installer_json "$2" "$zipdir/scripts/installer.json"    # Note, created in zipdir directory (not Dev)
    fi

    make_latest_release_json "$2" "$zipdir/scripts/installer.json"   # The combined json file for a track
  fi

  # Create the actual, final archive
  ditto -c -k --keepParent --norsrc "$zipdir" "${archive}"  # Create new zip from $zipdir directory

  # Print stats of the created archive
  md5 "${archive}"
  shasum -a 256 "${archive}"
  du -s "${archive}"

  # final cleanup of temporary files
  rm -rf $zipdir "temp_$1.zip" || true
  [ "$1" != "installer" ] && rm -f "dev_$1.bom"       # Have to leave dev_installer.bom; multiple calls

  size=$(stat -f %z "${archive}")
  nowsec=$(date -j +%s)                               # find now in seconds
  packsec=$(date -j -f "%d%b%Y" "$cdate" +%s)         # adds the current hh:mm:ss to retrieved date seconds
  if (( 25000 < size  && nowsec <= packsec )); then   # If release date today or later, then copy ; if large enough
    \cp "${archive}" "/Volumes/OneDrive/${track}"
    if [[ "$1" == "installer" ]]; then
      echo "Copying package $1 files (track $track) to MS Onedrive"
      \cp latest-release-${track}.json "/Volumes/OneDrive/${track}"
      # \cp "${archive}" "/Volumes/OneDrive/${track}/WGSExtract-${track}_latest_installer.zip"  (do manually once ready)
    else
      echo "Copying package $1 files to MS Onedrive"
    fi
  fi
}

# NOTE: The latest-release-track.json file is only made with the respective installer as it needs the custom
#       installer URL set. So you will have to make the installer package anytime you update any other package
#       (including cygwin64 ones).  Even if you do not plan to update with the new installer package.

rm dev_full.bom # make_zip full               # no longer created
if "$make_installer"; then
  "$make_Dev"   && echo '' && make_zip installer Dev
  "$make_Alpha" && echo '' && make_zip installer Alpha
  "$make_Beta"  && echo '' && make_zip installer Beta
  rm -f dev_installer.bom   # Had to leave it alone because of multiple calls
fi
"$make_program" && echo '' && make_zip program
"$make_reflib"  && echo '' && make_zip reflib
"$make_tools"   && echo '' && make_zip tools

echo
echo '================================================================================================='
echo "${zipdir} 3xInstaller, Program, Reference Library, and Local Tools ZIP files created (if selected)."
echo 'Do not forget to run:'
echo '  cygwin64-port/make_cygwin64.sh and make_bioinfo.sh to get Windows release blobs.'
echo '  regression/run_tests.sh to run regression tests and verify the program itself.'
echo '  cp OneDrive/WGSExtract-track_latest_installer.zip to GoogleDrive for universal bitly links'
echo '  cp latest-release*json to https://github.com/WGSExtract/WGSExtract-Dev to truly make available'
echo
