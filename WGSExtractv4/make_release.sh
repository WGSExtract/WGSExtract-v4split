#!/usr/bin/env bash
# WGS Extract script to make release ZIPs
# Copyright (C) 2021-22 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.
#
WGSEDIR=$(dirname "$0")             # Get the script location to determine install directory
WGSEABS=$(cd "$WGSEDIR"; pwd)       # By cd'ing to it, resolve any aliases and symlinks
WGSEFIN=${WGSEABS/ /\\}/            # Escape any embedded spaces; add trailing slash
cd "${WGSEFIN}"

declare currentVer
source scripts/zcommon.sh dummy

clear

#--------------------------------------------
# Program and Reflib (only) ZIPs have their own version.json files that should be edited BEFORE running this script
set -x
release=WGSExtractv4			                # Release directory inside .zip (historically includes major release #)
set +x
# version="WGSExtract-Dev4n_15Jul2022"		  # Version in file name for release -- now created from program/version.json
# Set version in program/version.json

# Specifically to be run on MacOS to get permissions setup correctly when unzip'ed on Unix platforms
case $OSTYPE in
  darwin*) ;;     # Ignore / OK if MacOS
  *) echo '*** Error: Must be run from MacOS to get permissions and filetype in .zip set correctly' ; exit 1  ;;
esac

# Need to make sure WGSExtractv4 directory does not exist; will not delete in case important
if [ -f ../$release ]; then
  echo "$release directory already exists and may not be empty. Please delete first."
  exit 1
fi

# Process parameters to script (see Usage after)
bad_params=false
make_program=false  ;  make_reflib=false  ;  make_tools=false
make_Dev=false  ;  make_Alpha=false  ;  make_Beta=false
if [ -n "$1" ]; then
  case $1 in
    all)
      make_program=true
      make_reflib=true
      make_tools=true ;;
    program)  make_program=true ;;
    reflib)   make_reflib=true ;;
    tools)    make_tools=true ;;
    *)        bad_params=true;;
  esac
  if [[ "$1" == "all" || "$1" == "program" ]]; then
    if (( $# == 2 )) ; then
      case $2 in
        all)
          make_Dev=true
          make_Alpha=true
          make_Beta=true  ;;
        Dev)    make_Dev=true  ;;
        Alpha)  make_Alpha=true  ;;
        Beta)   make_Beta=true  ;;
        *)      bad_params=true;;
      esac
    else
      echo "ERROR: Missing release track type when all or program package specified"
      bad_params=true
    fi
  elif (( $# == 2 )) ; then
    echo "ERROR: Extra parameter -- $2"
    bad_params=true
  fi
fi

if (( $# < 1 )) || (( $# > 2 )) || "$bad_params"; then
  echo "Usage: $0 [ all | program | reflib | tools ] [ all | Dev | Alpha | Beta ]"
  echo "  Specify one of the packages to make. Or all to make all."
  echo "  The installer ZIPs are made with the program package. If all or program is specified, "
  echo "  then also specify the release track installer to make; default is all if not specified."
  exit
fi

# We create three main package .zip files and three Installer scipts. One Installer script for each release track type.
# The three package scripts are: Reference Library, Local Tools, and everything else (Program).
# The reference library package is a large, binary blob and always was most of the release byte content.  The Library
# does not update often.  So this allows for separate versioning and quick, reliable upgrade of just the Program
# independent of the more static reference library elements.  The microarray templates are now in the reference library.
# yleaf with its templates are kept together. And redistributed with Haplogrep in jartools/ along with FastQC; the three
# as the tools package. The Program package is mainly the program/ and scripts/ folders as well as the user-
# initiated scripts at the top level (sans Library* that are in the Reference Library package). Program wholly
# encompasses the installer package sans its installer.json file that is unique to each one.  Some scripts/ files are
# common and duplicated between these otherwise mutually exclusive ZIP archives.  Mainly to allow the Reference
# Library and Installer to be standalone.  The Program, Reference Library and Tools ZIP archives, when merged, create
# the old Full ZIP archive of the fully installed program (sans cygwin64 on Windows machines).

# Assure correct permissions for key files
chmod 0755 ./*.bat ./*.command ./*.sh scripts/*.sh
chmod 0644 ./*.txt

# Use BOM tools to create lists of files we want.  We first create a list of everything in the development directory.
# Then remove what we know we do not want.  Must be careful as could snare unintended temporary or not-ready-for-release
# files.  Therefore must use a clean development directory or exceptions must be explicitely listed here.
# grep -v gets rid of files and directories equally well.  -s Dev gives IO error if a mounted volume in vmware

echo
echo '================================================================================================='
echo 'Making Full listing of development directory as a BOM'
echo '  (Note: this takes longer as all the Python cache directories and Windows tools get picked up)'
mkbom -s . dev.bom

echo
echo 'Making full release from the trimmed development BOM (remove items we know we do not want)'
lsbom dev.bom | grep -v "\./jre\|\./python\|\./cygwin64\|\./IGV\|WGSExtract-\|\./temp/\|\./Releases" \
  | grep -v "\./jartools/gatk-package-4\|\./jartools/picard\|\./jartools/GenomeAnalysisTK\.jar"\
  | grep -v "\./reference/genomes/Homo_sapiens\|\./reference/genomes/WGSE\|\./reference/genomes/hg38_CP086569" \
  | grep -v "\./reference/genomes/hg\|\./reference/genomes/hs\|\./reference/genomes/human_g1k" \
  | grep -v "\./reference/genomes/chm13\|\./reference/genomes/CHM13\|\./reference/genomes/hg002" \
  | grep -v "\.bom\|\.idea\|__pycache__\|DS_Store\|samtools\.exe\.stackdump\|\./reference/genomes/HTS.tmp" > dev_full.lst
# Strip out content of temp/ but leave temp/
# Strip out reference genomes and their processed files but leave scripts and upper level library
#  (should we run zprocess_refgenomes.sh clean_all first to make sure all clean?)

mkbom -s -i dev_full.lst dev_full.bom
rm dev_full.lst
# We use this Full BOM to make subsets from for the actual ZIP files we distribute

if "$make_program"; then
  echo
  echo 'Making Installer BOM by trimming Full Release to only installer scripts, readme, release notes'
  lsbom dev_full.bom | grep -v "./jartools\|./yleaf\|./FastQC\|./temp" \
    | grep -v "./open_source_licenses\|make_release\|./program\|./reference" \
    | grep -v "Library\|Uninstall\|WGSExtract\.\|^./scripts/bwa-kit\|refgenomes.sh\|^./scripts/zuninstall" > dev_installer.lst

  mkbom -s -i dev_installer.lst dev_installer.bom
  rm dev_installer.lst
fi

if "$make_program"; then
  echo
  echo 'Making Program BOM from Full release less reference/ library and scripts (leave all install).'
  lsbom dev_full.bom | grep -v "^./reference\|Library\|^./scripts/bwa-kit\|refgenomes.sh\|^./scripts/installer.json" \
    | grep -v "./jartools\|./yleaf\|./FastQC" > dev_program.lst
  # We leave the full Installer scripts in so an upgrade loads the new Installer; but remove installer.json

  mkbom -s -i dev_program.lst dev_program.bom
  rm dev_program.lst
fi

if "$make_reflib"; then
  echo
  echo 'Making Reference Library BOM using only the reference library subdirectory and Library scripts.'
  lsbom dev_full.bom | grep "^./reference\|Library\|^./scripts\|Release_Notes\|^.$" \
    | grep -v "zinstall\|zuninstall\|installer.json" > dev_reflib.lst
  # We include the Library scripts ONLY here for better error tracking with users and to make it a standalone subsystem
  # Note that we have to separate where they all go if the reference library is moved when we do the install.

  mkbom -s -i dev_reflib.lst dev_reflib.bom
  rm dev_reflib.lst
fi

if "$make_tools"; then
  echo
  echo 'Making Local Tools BOM using only the yLeaf, FastQC and jartools folders.'
  lsbom dev_full.bom | grep "^./jartools\|^./yleaf\|^./FastQC\|^.$" > dev_tools.lst
  # We are putting yLeaf, jartools/haplogrep.jar and fastqc in a special tools release; versioned separately.
  # yLeaf has major bug fixes by us.  Haplogroup is simply easier to grab and distribute this way.
  # FastQC is unreliable to retrieve from the BAbraham servers.
  # https://www.bioinformatics.babraham.ac.uk/projects/fastqc/fastqc_v0.11.9.zip
  # https://downloads.sourceforge.net/project/fastqc.mirror/v0.11.9/v0.11.9.zip

  mkbom -s -i dev_tools.lst dev_tools.bom
  rm dev_tools.lst
fi

rm dev.bom

# Now that we have the BOMs, we can create the ZIPs from them.
echo
echo '================================================================================================='''
echo ' Making ZIP files from BOM lists'

vdate=$(date +"%d%b%Y")
ver=0

make_installer_json() {
  # parameter $1 is installer track type
  printf '{ \n'
  printf '  "__comment0": "WGS Extract Installer releast track control", \n'
  printf '  "__comment1": "Set the desired release track.type to select where to find the latest-version available.", \n'
  printf '  "__comment2": "Only supplied with the _installer.zip file but can be edited before rerunning the installer.", \n'
  printf '  "track.type": "%s", \n' "$1"
  printf '  "track.baseURL": { \n'
  printf '    "Dev": "https://raw.githubusercontent.com/WGSExtract/WGSExtract-Dev/master", \n'
  printf '    "Alpha": "https://raw.githubusercontent.com/WGSExtract/WGSExtract-Dev/master/Alpha", \n'
  printf '    "Beta": "https://raw.githubusercontent.com/WGSExtract/WGSExtract-Dev/master/Beta" \n'
  printf '   } \n'
  printf '} \n'
}

get_package_version() {   # $1 is package name
  case $1 in
    program|full|installer) packjson="program/version.json"     ; pack="program"  ;;
    reflib)                 packjson="reference/version.json"   ; pack="$1"       ;;
    tools)                  packjson="jartools/version.json"    ; pack="$1"       ;;
    *) echo "INTERNAL ERROR -- illegal package name $1" && exit
  esac
  read_current_release_info "$pack" "$packjson"
  export ver="$currentVer"
}

make_zip () {
  # parameter $1 is the package name; $2 the release track for the installer
  if [ "$1" == "installer" ]; then
    echo "*** Making WGS Extract $2 installer ZIP ***"
    vtrack="$2v"
    [ "$2" == "Dev" ] && vtrack="$2"
    get_package_version "$1"
    archive="WGSExtract-${vtrack}${ver}_${vdate}_$1.zip"
  else
    echo "*** Making WGS Extract package $1 ZIP ***"
    get_package_version "$1"
    archive="WGSExtract-v${ver}_${vdate}_$1.zip"
  fi

  ditto -c -k --bom "dev_$1.bom" . "temp_$1.zip"   		# Create .zip from our release bom from inside dev
  ditto -x -k "temp_$1.zip" $release                	# Unzip into WGSExtractv4 directory
  if [ "$1" == "installer" ]; then
    make_installer_json "$2" > installer.json         # (only thing) Unique to each release track
    mv installer.json $release/scripts/installer.json
  fi
  ditto -c -k --keepParent --norsrc $release "${archive}"  # Create new zip from WGSExtractv4

  rm -rf $release "temp_$1.zip" || true
  [ "$1" != "installer" ] && rm -f "dev_$1.bom"       # Have to leave dev_installer.bom; multiple calls

  md5 "${archive}"
  shasum -a 256 "${archive}"
  du -s "${archive}"
}

# scripts/installer.json + Program + RefLib + Tools == Full. Installer is contained within Program sans installer.json
#  Some scripts/ files in multiple ZIP archives. Version # will be different for each version package. Installer is
#  not versioned; simply always use the latest available. Only copy the ZIPs that are new versions to online access.
rm dev_full.bom # echo ''  ;  make_zip full               # For internal use only (deprecated)
if "$make_program"; then
  "$make_Dev"   && echo '' && make_zip installer Dev
  "$make_Alpha" && echo '' && make_zip installer Alpha
  "$make_Beta"  && echo '' && make_zip installer Beta
                   echo '' && make_zip program
  rm -f dev_installer.bom   # Had to leave it earlier because of possible multiple calls
fi
"$make_reflib" && echo '' && make_zip reflib
"$make_tools"  && echo '' && make_zip tools

echo
echo '================================================================================================='
echo "${release} 3xInstaller, Program, Reference Library, and Local Tools ZIP files created (if selected)."
echo 'Do not forget to run:'
echo '  cygwin64-port/make_cygwin64.sh and make_bioinfo.sh to get Windows release blobs.'
echo '  regression/run_tests.sh to run regression tests and verify the program itself.'
echo
