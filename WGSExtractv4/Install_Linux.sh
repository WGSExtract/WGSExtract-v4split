#!/usr/bin/env bash
#
# WGS Extract terminal emulator startup script for Linux operating systems
# Copyright (C) 2022 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt

# Need to find the installation as CWD could be anywhere if this script called from within the GUI (in MacOS).
WGSEDIR=$(dirname "$0") # Get the directory path of this script.
WGSEABS=$(
	cd "$WGSEDIR" || echo "ERROR (internal): cd $WGSEABS"
	pwd  # Extra to get through any symlinks, aliases, etc
)
WGSEESC=${WGSEABS/ /\\} # Escape embedded spaces.
cd "$WGSEESC" || echo "ERROR (internal): cd $WGSEESC" # Leave the script in the installation directory.

date_time_now=$(date +%d%m%y_%H%M)

echo "Log of WGS Extract installation script executed on: $(date +%c)" >> ${WGSEESC}/install_micromamba_${date_time_now}.log

# Defining function to print an input string to stdout and a log file.
echo_tee () {
	echo "$1" | tee -a ${WGSEESC}/install_micromamba_${date_time_now}.log
}

echo_tee ""
echo_tee "\_/"
echo_tee "/_\\"
echo_tee "|_| WGS Extract - Micromamba Installer for Linux (64-bit x86)"
echo_tee "\_/"
echo_tee "/ \\"
echo_tee ""

source scripts/Terminal_Linux.sh # Start a new terminal window if not in a terminal to start.

echo_tee "Checking for dependencies required to download and extract Micromamba."
echo_tee ""

if [[ $(whereis curl | sed 's/^.*://' | wc -c) > 1 ]]; then
	curl_installed="1"
else
	curl_installed="0"
fi

if [[ $(whereis tar | sed 's/^.*://' | wc -c) > 1 ]]; then
	tar_installed="1"
else
	tar_installed="0"
fi

if [[ $(whereis bzip2 | sed 's/^.*://' | wc -c) > 1 ]]; then
	bzip2_installed="1"
else
	bzip2_installed="0"
fi

prereq_num=$(echo ${curl_installed}${tar_installed}${bzip2_installed})

if [[ ${prereq_num} == "000" ]]; then
	prereq_to_install="curl tar bzip2"
elif [[ ${prereq_num} == "100" ]]; then
	prereq_to_install="tar bzip2"
elif [[ ${prereq_num} == "010" ]]; then
	prereq_to_install="curl bzip2"
elif [[ ${prereq_num} == "001" ]]; then
	prereq_to_install="curl tar"
elif [[ ${prereq_num} == "110" ]]; then
	prereq_to_install="bzip2"
elif [[ ${prereq_num} == "101" ]]; then
	prereq_to_install="tar"
elif [[ ${prereq_num} == "011" ]]; then
	prereq_to_install="curl"
elif [[ ${prereq_num} == "111" ]]; then
	prereq_to_install="NONE"
else
	echo_tee "ERROR: This script failed to determine whether or not dependencies needed"
	echo_tee "to download and extract Micromamba are installed on this system."
	echo_tee ""
	echo_tee "Aborting now."
	sleep 2
	echo_tee ""
	exit 1
fi

if [[ ${prereq_to_install} != "NONE" ]]; then

	echo_tee "WARNING: Not all prerequisites required for Micromamba extraction appear to be"
	echo_tee "installed on your system."
	echo_tee ""
	echo_tee "The missing packages that need to be installed are: ${prereq_to_install/ /, }"
	echo_tee ""
	echo_tee "Would you like this script to update your system then install the required packages via your"
	read -p "distributions primary package manager? Type \"y\" or \"Y\" to proceed or anything else to exit: " proceed_yes_or_no
	echo_tee ""

	if [[ ${proceed_yes_or_no} != ["y","Y"] ]]; then	
		echo_tee "Aborting now."
		sleep 2
		echo_tee ""
		exit 1
	fi

	if [[ $(whereis sudo | sed 's/^.*://' | wc -c) != 1 ]]; then
		echo_tee "sudo command detected."
		echo_tee ""
		su_esc="sudo"
	elif [[ $(whereis doas | sed 's/^.*://' | wc -c) != 1 ]]; then
		echo_tee "doas command detected."
		echo_tee ""
		su_esc="doas"
	else
		echo_tee "ERROR: No application for privilege escalation detected and running this script as root is NOT supported."
		echo_tee ""
		echo_tee "Please install sudo or doas then restart this script."
		echo_tee ""
		echo_tee "Aborting now."
		sleep 2
		echo_tee ""
		exit 1
	fi

	if [[ -n $(grep -Pi 'mandriva' /etc/os-release) ]]; then
		if [[ -n $(grep -Pi 'pclinuxos|pclos' /etc/os-release) ]] && [[ -n $(find /etc/ -name 'apt.conf*' 2>/dev/null) ]]; then
			echo_tee "PCLinuxOS-based distribution detected. Using apt-get to update system and install required packages."
			echo_tee ""
			${su_esc} apt-get update -y
			${su_esc} apt-get dist-upgrade -y
			${su_esc} apt-get install -y ${prereq_to_install}

		elif [[ -n $(grep -Pi 'mageia' /etc/os-release) ]] && [[ -n $(find /etc/ -name 'dnf.conf' 2>/dev/null) ]]; then
			echo_tee "Mageia-based distribution detected. Using dnf to update system and install required packages."
			echo_tee ""
			${su_esc} dnf update -y
			${su_esc} dnf install -y ${prereq_to_install}

		elif [[ -n $(grep -Pi 'openmandriva' /etc/os-release) ]] && [[ -n $(find /etc/ -name 'dnf.conf' 2>/dev/null) ]]; then
			if [[ -n $(grep -Pi 'rome|rolling' /etc/os-release) ]]; then
				echo_tee "OpenMandriva Rolling-based distribution detected. Using dnf to update system and install required packages."
				echo_tee ""
				${su_esc} dnf distro-sync --allowerasing -y
			else
				echo_tee "OpenMandriva Rock-based distribution detected. Using dnf to update system and install required packages."
				echo_tee ""
				${su_esc} dnf upgrade -y
			fi
			${su_esc} dnf install -y ${prereq_to_install}
		else
			echo_tee "ERROR: This script detected a Mandriva-based distribution but was unable to determine which one exactly."
			echo_tee "You will need to install the packages required to download and extract Micromamba manually."
			echo_tee ""
			echo_tee "The missing packages that need to be installed are: ${prereq_to_install/ /, }"
			echo_tee ""
			echo_tee "Please install the packages specified above then launch this script again."
			echo_tee ""
			echo_tee "Aborting now."
			sleep 2
			echo_tee ""
			exit 1
		fi
	
	elif [[ -n $(grep -Pi 'debian|ubuntu|deepin' /etc/os-release) ]] && [[ -n $(find /etc/ -name 'nala.conf' 2>/dev/null) ]]; then
		echo_tee "Debian/Ubuntu-based distribution detected. Using nala to update system and install required packages."
		echo_tee ""
		${su_esc} nala upgrade --no-full -y
		${su_esc} nala install -y ${prereq_to_install}

	elif [[ -n $(grep -Pi 'debian|ubuntu|deepin' /etc/os-release) ]] && [[ -n $(find /etc/ -name 'apt.conf*' 2>/dev/null) ]]; then
		echo_tee "Debian/Ubuntu-based distribution detected. Using apt to update system and install required packages."
		echo_tee ""
		${su_esc} apt update -y
		${su_esc} apt upgrade -y
		${su_esc} apt autoremove -y
		${su_esc} apt install -y ${prereq_to_install}

	elif [[ -n $(grep -Pi 'fedora|rhel|centos' /etc/os-release) ]] && [[ -n $(find /etc/ -name 'dnf.conf' 2>/dev/null) ]]; then
		echo_tee "Fedora/RHEL-based distribution detected. Using dnf to update system and install required packages."
		echo_tee ""
		${su_esc} dnf update -y
		${su_esc} dnf install -y ${prereq_to_install}

	elif [[ -n $(grep -Pi 'fedora|rhel|centos' /etc/os-release) ]] && [[ -n $(find /etc/ -name 'yum.conf' 2>/dev/null) ]]; then
		echo_tee "Fedora/RHEL-based distribution detected. Using yum to update system and install required packages."
		echo_tee ""
		${su_esc} yum update -y
		${su_esc} yum install -y ${prereq_to_install}

	elif [[ -n $(grep -Pi 'suse' /etc/os-release) ]] && [[ -n $(find /etc/ -name 'zypper.conf' 2>/dev/null) ]]; then
		echo_tee "SUSE-based distribution detected. Using zypper to update system and install required packages."
		echo_tee ""
		${su_esc} zypper refresh
		${su_esc} zypper update -y
		${su_esc} zypper install -y ${prereq_to_install}

	elif [[ -n $(grep -Pi 'arch' /etc/os-release) ]] && [[ -n $(find /etc/ -name 'pacman.conf' 2>/dev/null) ]]; then
		echo_tee "Arch-based distribution detected. Using pacman to update system and install required packages."
		echo_tee ""
#		${su_esc} pacman-key --refresh-keys
		${su_esc} pacman -Syy --needed --noconfirm $(pacman -Qsq '\-keyring')
		${su_esc} pacman -Syu --noconfirm
		${su_esc} pacman -S --noconfirm ${prereq_to_install}

	elif [[ -n $(grep -Pi 'void' /etc/os-release) ]] && [[ -n $(find /{etc,usr,share}/ -name 'xbps.conf' 2>/dev/null) ]]; then
		echo_tee "Void-based distribution detected. Using xbps to update system and install required packages."
		echo_tee ""
		${su_esc} xbps-install -Syu
		${su_esc} xbps-install -y ${prereq_to_install}

	elif [[ -n $(grep -Pi 'gentoo' /etc/os-release) ]] && [[ -n $(find /etc/ -name 'make.conf' 2>/dev/null) ]]; then
		echo_tee "Gentoo-based distribution detected. Using emerge to update system and install required packages."
		echo_tee ""
		${su_esc} emaint --auto sync
		${su_esc} emerge --oneshot sys-apps/portage # Make sure portage is up to date before updating the rest of the system.
		${su_esc} emerge --update --deep --newuse @world
		prereq_to_install_gentoo=$(echo ${prereq_to_install} | sed 's/curl/net-misc\/curl/;s/tar/app-arch\/tar/;s/bzip2/app-arch\/bzip2/')
		${su_esc} emerge ${prereq_to_install_gentoo}
#		${su_esc} emerge --depclean

	elif [[ -n $(grep -Pi 'solus' /etc/os-release) ]] && [[ -n $(find /{etc,usr}/ -name 'eopkg.conf' 2>/dev/null) ]]; then
		echo_tee "Solus-based distribution detected. Using eopkg to update system and install required packages."
		echo_tee ""
		${su_esc} eopkg upgrade -y
		${su_esc} eopkg install -y ${prereq_to_install}
	
	elif [[ -n $(find /etc/ -name 'slackpkg.conf' 2>/dev/null) ]]; then
		echo_tee "ERROR: Slackware-based distribution detected."
		echo_tee ""
		echo_tee "Due to package management within this family of distributions requiring manual"
		echo_tee "dependency resolution as well as bootloader configuration following kernel updates,"
		echo_tee "the administrator of this system will need to install the missing packages required"
		echo_tee "to download and extract Micromamba manually."
		echo_tee ""
		echo_tee "The missing packages that need to be installed are: ${prereq_to_install/ /, }"
		echo_tee ""
		echo_tee "Please install the packages specified above then launch this script again."
		echo_tee ""
		echo_tee "Aborting now."
		sleep 2
		echo_tee ""
		exit 1

	elif [[ -n $(find /etc/nixos/ -name 'configuration.nix' 2>/dev/null) ]]; then
		echo_tee "ERROR: NixOS-based distribution detected."
		echo_tee ""
		echo_tee "Due to package management within this family of distributions being either"
		echo_tee "declarative or ad-hoc, the administrator of this system will need to decide"
		echo_tee "on which style of package management to use for installing the missing packages."
		echo_tee "required to download and extract Micromamba manually."
		echo_tee ""
		echo_tee "The missing packages that need to be installed are: ${prereq_to_install/ /, }"
		echo_tee ""
		echo_tee "Please install the packages specified above then launch this script again."
		echo_tee ""
		echo_tee "Aborting now."
		sleep 2
		echo_tee ""
		exit 1

	else
		echo_tee "ERROR: This doesn't appear to be a supported distribution family. Please install"
		echo_tee "the required packages to your system manually then restart this script."
		echo_tee ""
		echo_tee "The missing packages that need to be installed are: ${prereq_to_install/ /, }"
		echo_tee ""
		echo_tee "Aborting now."
		sleep 2
		echo_tee ""
		exit 1
	fi
else
	echo_tee "All required packages for installing Micromamba appear to already be present."
	echo_tee ""
fi

if [[ -n $(ls ${WGSEESC}/{bin/,micromamba/} 2>/dev/null) ]]; then
	echo_tee "WARNING: Files and folders from a previous execution of this script have been detected. Would you like to"
	read -p "delete them to make room for a fresh installation? Type \"y\" or \"Y\" to delete or anything else to exit: " delete_yes_or_no
	echo_tee ""
	
	if [[ ${delete_yes_or_no} == ["y","Y"] ]]; then
		echo_tee "Deleting old files and folders."
		rm -rf ${WGSEESC}/bin/
		rm -rf ${WGSEESC}/micromamba/
	else
		echo_tee "Keeping old files and folders."
	fi
	
	echo_tee ""
fi

echo_tee "Downloading portable instance of Micromamba package manager to WGS Extract directory"
echo_tee "and initialising shell environment for running WGS Extract."
echo_tee ""

curl -Ls https://micro.mamba.pm/api/micromamba/linux-64/latest | tar -xj bin/micromamba

mkdir ${WGSEESC}/micromamba
eval "$(${WGSEESC}/bin/micromamba shell hook -s bash --prefix ${WGSEESC}/micromamba)"
micromamba activate --prefix ${WGSEESC}/micromamba

# This script installs specific versions of each package (except pip, explained below) for the sake
# of ensuring compatibility between them, although this may be a bit excessive on my part.

echo_tee "Initialisation complete. Within the WGS Extract runtime environment,"
echo_tee "we will install packages required by WGS Extract."
echo_tee ""

# Defining function which aborts script if error during generation of WGS Extract runtime environment occurs.
micromamba_abort () {
	if [[ -n $(grep -P 'numpy\/[core,typing]\/tests' ${WGSEESC}/install_micromamba_${date_time_now}.log | grep -P 'error|critical|problem|aborting') ]]; then
		echo_tee ""
		echo_tee "ERROR: Problem occured with installation of packages within WGS Extract runtime environment."
		echo_tee ""
		echo_tee "Deleting files and folders (except log file) from failed installation attempt and aborting now."
		micromamba deactivate
		rm -rf ${WGSEESC}/bin/
		rm -rf ${WGSEESC}/micromamba/
		sleep 2
		echo_tee ""
		exit 1
	fi
}

echo_tee "[1/4] Installing basic Unix utilities."
echo_tee ""

micromamba install -y -r ${WGSEESC}/micromamba -c conda-forge \
sed=4.8 coreutils=9.1 zip=3.0 unzip=6.0 p7zip=16.02 dos2unix=7.4.1 bash=5.1.16 jq=1.6 oniguruma=6.9.8 | \
tee -a ${WGSEESC}/install_micromamba_${date_time_now}.log

micromamba_abort

micromamba install -y -r ${WGSEESC}/micromamba -c bioconda \
grep=2.14 | \
tee -a ${WGSEESC}/install_micromamba_${date_time_now}.log

micromamba_abort

echo_tee ""
echo_tee "[2/4] Installing Python base and Python libraries required by WGS Extract."
echo_tee ""

micromamba install -y -r ${WGSEESC}/micromamba -c conda-forge \
python=3.10.6 pip tk=8.6.12 | \
tee -a ${WGSEESC}/install_micromamba_${date_time_now}.log # pip version doesn't matter if we're running "pip upgrade" afterwards.

micromamba_abort

pip3 install --upgrade pip # Remove if this script is incorporated into WGS Extracts alpha releases.
pip3 install pillow pyliftover pyscreenshot openpyxl pandas psutil multiqc wakepy # Remove if this script is incorporated into WGS Extracts alpha releases.

# Not redirecting stderr/stdout of pip installations to logfile as this installation is part of the zinstall_common.sh
# script and would be removed from this script if incorporated into WGS Extracts alpha releases.

echo_tee ""
echo_tee "[3/4] Installing OpenJDK and Picard Tools."
echo_tee ""

micromamba install -y -r ${WGSEESC}/micromamba -c conda-forge \
openjdk=17.0.3 \
2>/dev/stdout | tee -a ${WGSEESC}/install_micromamba_${date_time_now}.log

micromamba_abort

micromamba install -y -r ${WGSEESC}/micromamba -c bioconda \
picard=2.20.4 \
2>/dev/stdout | tee -a ${WGSEESC}/install_micromamba_${date_time_now}.log

micromamba_abort

echo_tee ""
echo_tee "[4/4] Installing other bioinformatics tools utilised by WGS Extract."
echo_tee ""

micromamba install -y -r ${WGSEESC}/micromamba -c conda-forge \
libcurl=7.83.1 libdeflate=1.10 openssl=1.1.1q perl=5.32.1 gsl=2.7 boost=1.74.0 \
2>/dev/stdout | tee -a ${WGSEESC}/install_micromamba_${date_time_now}.log

micromamba_abort

micromamba install -y -r ${WGSEESC}/micromamba -c bioconda \
bwa=0.7.17 samtools=1.15.1 bcftools=1.15.1 htslib=1.15.1 minimap2=2.24 fastp=0.22.0 bwa-meme=1.0.4 hisat2=2.2.1 pbmm2=1.9.0 dragmap=1.3.0 samblaster=0.1.26 \
2>/dev/stdout | tee -a ${WGSEESC}/install_micromamba_${date_time_now}.log

micromamba_abort

echo_tee ""
echo_tee "Installation complete. If you updated your system using this script, then"
echo_tee "it is recommended that you reboot your computer immediately if possible."
echo_tee ""
echo_tee "Afterwards, you can run WGS Extract via the 'run_micromamba.sh' script."
echo_tee ""

# TODO: Integrate this script with zinstall_common.sh.
