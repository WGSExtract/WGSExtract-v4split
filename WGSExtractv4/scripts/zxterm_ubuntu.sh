#!/usr/bin/env bash
#
# WGS Extract for Ubuntu Linux (Xterm startup script)
# Copyright (C) 2022 Randolph Harr
#
# License: GNU General Public License v3 or later
# A copy of GNU GPL v3 should have been included in this software package in LICENSE.txt.

# No forced internal call dummy parameter as this is only used in directly called Ubuntu scripts to start xterm

# Check in Linux and a Terminal for this script; restart in a Terminal if needed; exit if not Linux
case $OSTYPE in
  linux*)
    # If not in a Terminal, start one so questions can be answered.
    # Ubunutu window managers do not allow you to open a shell script in a terminal by default.
    # Hints at https://unix.stackexchange.com/questions/233206/ , https://askubuntu.com/questions/72549/ ,
    #  https://askubuntu.com/questions/46627/
    if [ ! -t 1 ]; then     # Only for when not in a Terminal
      # Determine how to start a terminal based on the Window Manager
      if [ "$XDG_CURRENT_DESKTOP" = '' ]
      then
        # shellcheck disable=SC2001
        desktop=$(echo "$XDG_DATA_DIRS" | sed 's/.*\(xfce\|kde\|gnome\).*/\1/')
      else
        desktop=$XDG_CURRENT_DESKTOP
      fi
      desktop=${desktop,,}  # convert to lower case
      if [[ ${0::1} == "/" ]] ; then cmd="$0" ; else cmd="./$0" ; fi
      # Open a terminal depending on the desktop type
      case $desktop in
        ubuntu*|gnome*)  gnome-terminal -- "$cmd" ;;
        xfce*)           xfce4-terminal -e "$cmd" ;;
        kde*)            konsole "$cmd" ;;
        *)               x-terminal-emulator -e "$cmd" ;;
      esac
      exit 0        # Close this script / job as the terminal is forked and running
    fi  ;;
  msys* | cygwin* | darwin*)   echo '*** ERROR: This is the installer for Ubuntu Linux only.'  ;  exit 1  ;;
  *)   echo "*** Error: unknown OSTYPE of $OSTYPE"  ;  exit 1  ;;
esac

# Should be in Xterm (command window) if here
clear