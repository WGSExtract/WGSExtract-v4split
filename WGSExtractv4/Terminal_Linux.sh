#!/usr/bin/env bash
#
# WGS Extract terminal emulator startup script for Linux operating systems
# Copyright (C) 2022 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt
#
# No forced internal call dummy parameter present as this is only used in
# directly called Linux scripts to start a new terminal emulator window.

# Self-aborts if not being run on a 64-bit x86 Linux system, starts a new terminal window otherwise.
# If this script is executed by another, then the remainder of that script will run in a new window.
case ${OSTYPE} in
linux* )
	# Aborts script if script is being run on Linux but *not* on a 64-bit x86 architecture.
	# Customised messages for some other architectures are given.
	if [[ $(uname -m) != "x86_64" ]]; then
		echo "ERROR: This installation script only works with 64-bit x86 architectures at the moment."
		echo ""
		if [[ $(uname -m) == "arm*" ]] || [[ $(uname -m) == "aarch*" ]]; then
			echo "This systems architecture appears to be ARM-based instead."
		elif [[ $(uname -m) == "i386" ]] || [[ $(uname -m) == "i686" ]]; then
			echo "This systems architecture appears to be 32-bit x86 instead."
		elif [[ $(uname -m) == "ppc*" ]]; then
			echo "This systems architecture appears to be PowerPC-based instead."
		elif [[ $(uname -m) == "s390*" ]]; then
			echo "This systems architecture appears to be IBM S/390-based instead."
		elif [[ -z $(uname -m) ]]; then
			echo "This script was unable to determine the architecture of this system."
		else
			echo "This systems architecture appears to be $(uname -m) instead."
		fi
		echo ""
		echo "Aborting now."
		sleep 2
		echo ""
		exit 1
	fi
	# Aborts script if C standard library installed on the current distro is *not* GNU libc.
	#
	# ldd --version for Gentoo glibc says "ldd (Gentoo ...)" instead of ldd (GNU libc), so if
	# statement below takes this into account. ldd for Gentoo musl just says "musl libc", so
	# we should be fine with this change.
	#
	# Solus also made a similar change but they don't have an musl version so that's even better.
	if [[ -z $(ldd --version 2>/dev/stdout | head -1 | grep -Pi 'gnu[ -_]libc|gnulibc|glibc|gentoo|solus') ]]; then
		if [[ -n $(ldd --version 2>/dev/stdout | head -1 | grep 'musl libc') ]]; then
			echo "ERROR: The musl C standard library is not supported by Micromamba."
			echo ""
			echo "For running glibc executables on your system,"
			echo "please consult your distributions documentation."
		else
			echo "ERROR: This installer was unable to determine the C standard library"
			echo "installed on this system."
		fi
		echo ""
		echo "Aborting now."
		sleep 2
		echo ""
		exit 1
	fi
	
	echo "Linux (64-bit x86) detected."
	echo ""
	
	# If not in a Terminal, start one so questions can be answered. Unfortunately Ubuntu window managers
	# do not allow you to set the terminal as the default way to open a shell script.
	# Hints at https://unix.stackexchange.com/questions/233206/ , https://askubuntu.com/questions/72549/ , 
	# https://askubuntu.com/questions/46627/
	if [ ! -t 1 ]; then
		# Determine command needed to initiate installation script from bash PPID.
		# This is similar to the method "neofetch" uses to find the terminal in which it is run.
		term=$(ps -p ${PPID} -o comm=)
		if [[ ${0::1} == "/" ]] ; then cmd="$0" ; else cmd="./$0" ; fi
		# Find the terminal this script is being run in, so we can start a new window with the same terminal.
		case ${term} in
		gnome-terminal- )        # Terminal bundled with GNOME, GNOME Flashback and Cinnamon.
			gnome-terminal -- ${cmd}
			;;
		konsole | yakuake )      # Konsole is bundled with KDE Plasma. Yakuake is a drop-down terminal based on Konsole which is available
			konsole -e ${cmd}    # via KDE Discover. Yakuake cannot execute commands so Konsole runs remainder of script if Yakuake is detected.
			;;
		kitty | st )             # These terminals are usually installed separately, particularly in minimalist desktops using tiling window
			${term} ${cmd}       # managers (i.e. i3, bspwm, dwm) as opposed to full desktop environments (i.e. GNOME, KDE Plasma, Xfce4).
			;;
		sakura )
			${term} -x ${cmd}    # Minimal terminal without many required dependencies. Usually installed seperately.
			;;
		xfce4-terminal | mate-terminal | tilix | qterminal | deepin-terminal | lxterminal | \
		termit | roxterm | guake | alacritty | xterm | rxvt | urxvt | mlterm | terminator )
			${term} -e ${cmd}    # Miscellaneous terminals bundled with other desktop environments tested as well as popular terminals used in minimalist desktops.
	        ;;                   # There are plenty of other terminals out there, but these are the ones I've seen the most. I may add other terminals in the future
			                     # but the selection here (and also the fallback command below) should suffice for almost everyone using this install script.
		* )
			x-terminal-emulator -e ${cmd} # Fallback command for terminals not found above.
			;;
		esac
		exit 0 # Close this script/job as a new terminal window is running.
	fi
	;;
darwin* )
	echo "ERROR: Sorry, but this installation script only works with Linux on 64-bit x86 architectures at the moment."
	echo "       Please try the macOS installer instead."
	echo ""
	echo "Aborting now."
	sleep 2
	echo ""
	exit 1
	;;
msys* | cygwin* )
	echo "ERROR: Sorry, but this installation script only works with Linux on 64-bit x86 architectures at the moment."
	echo "       Please try the Windows installer instead."
	echo ""
	echo "Aborting now."
	sleep 2
	echo ""
	exit 1
	;;
* )
	echo "ERROR: Unknown OSTYPE of ${OSTYPE}."
	sleep 2
	exit 1
	;;
esac

clear # Should now be in new terminal window by the time this command executes.
