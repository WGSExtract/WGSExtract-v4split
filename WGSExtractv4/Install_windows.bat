@echo off
REM WGS Extract v4 release
REM Copyright (c) 2021-23 Randy Harr
REM
REM Windows 10/11 native installer (initial, stage 1)
REM
REM Install CygWin64 environment (instead of previous bootstrap only).  Cannot install from CygWin64 installer
REM  as version will not match pre-compiled bioinformatic binaries. So we comment out that approach until
REM  we can resolve that issue. Leave most installs till we start BASH environment (stage 2 and beyond). Easier
REM  there and some in-common with other platforms.
REM

set "jqURL=https://github.com/stedolan/jq/releases/download/jq-1.6/jq-win64.exe"

REM Todo Cygwin has Python and Java. Maybe an easier way to install, maintain and use (Unix PATH variable).
TITLE WGSE Installer

REM  Need to be in the installation as CWD could be anywhere
set "wgse_FP=%~dp0%"
cd /d "%wgse_FP%"

set "zipdir=cygwin64"                &  REM Directory name stored in the toplevel of the ZIP file
set "reldir=cygwin64"                &  REM Directory name to put the Cygwin64 release into on the local machine
REM Make sure to change in jqx command below where %reldir% cannot be used

echo ================================================================================
echo WGS Extract v4 Installer for Microsoft Windows Systems
echo(
echo   Installing WGS Extract support programs (Python, Java, cygwin64, yLeaf, etc)
echo     in %wgse_FP%
echo   The Bioinformatic tools will be available (for personal use also)
echo     in %wgse_FP%%reldir%\usr\local\bin
echo(

REM DEFAULT settings from a release.json local file if the file does not exist
set "track=Beta"
REM set "common_url=https://get.wgse.io/"
set "cygwin64version_url=https://get.wgse.io/latest-release-%track%.json"

setlocal enabledelayedexpansion
set "curlx=%windir%\SysWOW64\curl.exe -k#LC -"  &  REM Use local windows curl (fairly up to date) -fkL?

set "latestZIP=%zipdir%.zip"          &  REM Name to give local ZIP file after the download via cURL

set "cyg_FP=%wgse_FP%%reldir%\"       &  REM Full path to the cygwin release directory (trailing slash)
set "cygbin=%cyg_FP%bin"              &  REM Full path to CygWin64 bin; once installed (no trailing slash)
set "bashx=%cygbin%\bash.exe"         &  REM Full path to cygwin64 bash

REM Cygwin64 Installer and Repository Mirror (albeit repository stored in .zip file)
set "cygsetup=setup-x86_64.exe"
set "cygsetupURL=https://www.cygwin.com/%cygsetup%"
set "mirror=https://cygwin.mirror.constant.com/"    & REM Removed reliance on online mirror; use dir mirror now
set "mirenc=https%%3a%%2f%%2fcygwin.mirror.constant.com%%2f"  & REM Rename to _mirror_ after extracting from ZIP

REM Set local PATH path variable for immediate use; registry and PATH not re-read; cannot use variable in PATH
if ";%PATH:cygbin=%;" == ";%PATH%;" ( set "PATH=%cygbin%;%PATH%" )
REM Possible PATH variable additions: python, python\scripts, jre\bin, cygwin64\usr\local\bin

REM See https://stackoverflow.com/questions/16042339/os-name-variable
:: for /f "usebackq tokens=1,2 delims==|" %%I in (`wmic os get os_name /format:list`) do 2>NUL set "%%I=%%J"
REM was a parameter passed to zinstall_common.sh; now calculated inside zinstall_stage2windows.sh to pass from there

REM Getting jq.exe now before we get it more permanently with Cygwin later (shipped with module so should exist)
set "jqx=jq.exe"
if not exist %jqx% (
  echo *** Downloading JQ for Windows from %jqURL%"
  %curlx% -o %jqx% %jqURL%
)
if not exist %jqx% (set "errmesg=JSON processor JQ is required and does not exist" & goto onError)
%jqx% --help >nul
if not %ERRORLEVEL% == 0 (set "errmesg=JSON processor JQ is corrupted" & goto onError)

if exist release-override.json (
  if exist release.json ( move /y release.json release-overridden.json >nul )
  move /y release-override.json release.json >nul
)
if exist release.json (
  %jqx% -r .^"release^".^"track^"      release.json > temp.txt & set /p            track=<temp.txt  & del temp.txt
  %jqx% -r .^"release^".^"!track!URL^" release.json > temp.txt & set /p latestreleaseURL=<temp.txt  & del temp.txt
) else (
  set "track=Beta"
  set "latestreleaseURL=https://get.wgse.io/latest-release-Dev.json"
)
if not defined latestreleaseURL (set "errmesg=local release.json file is corrupt" & goto onError)

REM Get latest release info to compare against and use URL to download new release; if needed
if exist latest.json (del /q latest.json)     & REM because if exists, curl tries to restart and append if larger
echo(
echo *** Downloading the !track! track latest release JSON file
%curlx% -o latest.json !latestreleaseURL!
if not exist latest.json (set "errmesg=cannot download the latest release JSON file from !latestreleaseURL!" & goto onError)
findstr "URL" latest.json >nul
if not %ERRORLEVEL% == 0 (set "errmesg=corrupted release JSON file downlaoded from !latestreleaseURL!" & goto onError)

REM Cannot use variable in jq command line parameter (%reldir% for cygwin64)
echo(
%jqx% -r .^"cygwin64^".^"version^" latest.json > temp.txt  &  set /p  latestVer=<temp.txt & del temp.txt
%jqx% -r .^"cygwin64^".^"date^"    latest.json > temp.txt  &  set /p latestDate=<temp.txt & del temp.txt
%jqx% -r .^"cygwin64^".^"URL^"     latest.json > temp.txt  &  set /p  latestURL=<temp.txt & del temp.txt
if not defined latestURL (set "errmesg=latest release JSON file is corrupt" & goto onError)
echo *** Cygwin64 package latest release is version !latestVer!, date !latestDate!,
echo           URL !latestURL!

REM leave latest.json around for stage2 and common install scripts later on

REM Check if we need to load the/new CYGWIN64 base package in Windows to bootstrap the rest of the install in BASH
set currentVer=1

if exist %reldir%\ (

  if exist %reldir%\cygwin64.json (
    %jqx% -r .^"cygwin64^".^"version^" %reldir%\cygwin64.json > temp.txt & set /p  currentVer=<temp.txt & del temp.txt
    %jqx% -r .^"cygwin64^".^"date^"    %reldir%\cygwin64.json > temp.txt & set /p currentDate=<temp.txt & del temp.txt
    %jqx% -r .^"cygwin64^".^"URL^"     %reldir%\cygwin64.json > temp.txt & set /p  currentURL=<temp.txt & del temp.txt
    if not defined currentURL (set "errmesg=current Cygwin64 JSON version file corrupted" & goto onError)
    if exist "%bashx%" (
      echo(
      echo *** Cygwin64 package v!currentVer!, date !currentDate! installed
    )

REM if !currentVer! GEQ %latestVer% (
REM  Now allowing multi=part versions like 4.44p3 (major, minor, patch) so need a more complicated compare operation
    call :verComp !currentVer! %latestVer%
    if not %ERRORLEVEL% == -1 (
      if exist "%bashx%" (
        echo(
        echo *** Cygwin64 package v%latestVer% is up to date ...
        goto postinstall
      )
    )
  )

  set "begin_mesg=Replacing the Cygwin64 package environment ..."
  set "end_mesg=WGSE Cygwin64 package v%latestVer% installed"
  rmdir /s /q %reldir%

) else (

  set "begin_mesg=Installing a new CygWin64 package v%latestVer% environment ..."
  set "end_mesg=WGSE Cygwin64 v%latestVer% base newly installed"

)
echo(

REM Cygwin64 Install / Upgrade routine (just fall into; not called; label is not needed)
:install
echo ================================================================================
echo %begin_mesg%

REM note: Package often fails on first download attempt. But is immediately successful on restart. curlx does 5 retries
REM       internally.  We retry the curlx itself three times before giving up; using a slight delay between each retry

echo(
echo *** Downloading the Cygwin64 installer %cygsetup%
if exist "%cygsetup%" (del /q "%cygsetup%")
%curlx% -o "%cygsetup%" "%cygsetupURL%"
if not exist "%cygsetup%" (set "errmesg=failed to download the %cygsetup% executable" & goto onError)

REM Exclamation in MS Onedrive URL causes issue if delayedexpansion in on; cannot escape exclamation
echo(
echo *** Downloading the Cygwin64 v%latestVer% Install Package (WGS Extract specific)
set "firsttime=y"
set "secondtime=y"

:tryagain

REM Try to read the cygwin64 package ; un-escapable exclamation in MS Onedrive URL is issue if DelayedExpansion on
setlocal DisableDelayedExpansion
for /F "tokens=*" %%g IN ('%curlx% -w "%%{http_code}" -o "%latestZIP%" "%latestURL%"') do (set response=%%g)
setlocal EnableDelayedExpansion

REM Check HTML response code for failure; retry (twice) if failed
if !response! GEQ 300 (
  if defined secondtime (
    echo(

    if !response! == 503 (
      if defined firsttime (
        echo *** Waiting a little longer for the server to spin up; then retrying ...

      ) else (
        echo *** Waiting a little longer for the virus check to complete; then retrying ...

      )
    ) else (
      echo *** Unknown HTML response code !reponse! ; retrying after delay ...

    )

    del "%latestZIP%"       & REM let's not try to restart with the partial file as likely incorrect

    if defined firstime (
      set "firsttime="      & REM clear firsttime
      timeout /t 10         & REM Wait 10 seconds the first time

    ) else (
      set "secondtime="     & REM clear secondtime
      timeout /t 10         & REM Wait 10 seconds the second time

    )
    goto tryagain

  ) else (
    if exist "%latestZIP%" (
      FOR /F "usebackq" %%A IN ('%latestZIP%') DO set size=%%~zA

      if !size! LSS 10000 (
        move /y "%latestZIP" "%zipdir%.html" >nul
        echo(
        echo *** The detailed response to the %zipdir% cURL request is in %zipdir%.html

      ) else (
        del %latestZIP%     & REM remove partial latestZIP file after it failed to download on the second try

      )
    )

    echo "*** 2nd round failed. Upon restarting the installer, it will usually succeed."
    set "errmesg=bad HTML response code !response! during cURL on 2nd try"  &  goto onError

  )
)

if not exist "%latestZIP%" (set "errmesg=failed to download the %latestZIP% archive" & goto onError)
FOR /F "usebackq" %%A IN ('%latestZIP%') DO set size=%%~zA
if !size! LSS 25000000 (set "errmesg=incomplete download of the %latestZIP% archive" & goto onError)

REM del "%cygsetup%"   # when problem with latest setup use original by deleting new before expanding archive with orig
powershell Expand-Archive -LiteralPath "%latestZIP%" -DestinationPath "." -force -WarningVariable w -ErrorAction Stop
if not exist "%zipdir%"\ (set "errmesg=failed to expand the %latestZIP% archive into %zipdir%" & goto onError)
del "%latestZIP%"

REM The ZIP hard codes %zipdir% inside itself.  Need to rename if %reldir% is different
if not "%zipdir%" == "%reldir%" (
  if exist "%reldir%" (rmdir /q /s "%reldir%")
  rename "%zipdir%" "%reldir%"
)
REM We want to take the http coded mirror directory and simply change it to "mirror"; so no online source checked
if exist "%mirenc%\" (rename "%mirenc%" mirror)

echo(
echo *** Starting the Cygwin64 Base Setup -- takes 10 minutes -- see cygwin64\setup.log for a detailed log
set "wgse_FP_noslash=%wgse_FP:~0,-1%" & REM problem in this particular case
"%cygsetup%" --root "%reldir%" --site mirror --only-site --quiet-mode --no-shortcuts ^
  --no-admin --local-package-dir "%wgse_FP_noslash%" --local-install --categories base ^
  --packages jq,p7zip,unzip,zip,libbz2-devel,libzip-devel,liblzma-devel,libdeflate-devel,zlib-devel,^
libncurses-devel,libcurl-devel,libssl-devel > "%reldir%\setup.log
if not exist "%cygbin%\cygstart.exe" (set "errmesg=failed to run Cygsetup" & goto onError)

del /q "%cygsetup%"
rmdir mirror\ /s/q              & REM Remove the pre-install packages

"%cygbin%\cygstart.exe" /bin/ln.exe -s /cygdrive /mnt
type %reldir%\etc.skel.bashrc >> %reldir%\etc\skel\.bashrc

rmdir "%reldir%\usr\local" /s/q   & REM Empty directories there; should be missing for bioinfo version check later

echo(
echo *** %end_mesg%
REM  ================================================================================

:postinstall
REM jq.exe is installed with the cygwin64 base package so delete our temporary, local copy as no longer needed
if exist %jqx% (del /q %jqx%)
REM echo(

if not exist "%cygbin%" (set "errmesg=Cygwin64 package failed to install" & goto onError)

REM Special v44p3 patch to cygwin64 for ACL issues (to avoid new cygwin64 release but fix an issue)
cygwin64\bin\sed.exe s/inary,posi/inary,noacl,posi/ cygwin64\etc\fstab > cygwin64\etc\fstab.new
mv cygwin64\etc\fstab.new cygwin64\etc\fstab

REM Now that we have a working BASH, we install the bioinformatic tools, python, etc in the Stage2 BASH script.
REM We need to make sure we use our newly availableBASH and not the Win10 supplied one
echo(
echo ================================================================================
echo Starting Stage 2 Windows install using the new Cygwin64 BASH environment
echo(
"%bashx%" "%wgse_FP%\scripts\zinstall_stage2windows.sh" "%wgse_FP%"

echo(
if %ERRORLEVEL% == 0 (
  echo ================================================================================
  echo(
  echo Congratulations!  You finished installing WGS Extract v5 on MS Windows!
  echo Start WGS Extract by clicking the WGSExtract.bat file. Make a softlink,
  echo rename it, and place it on your desktop to start the program there.
  echo(

) else ( if %ERRORLEVEL% == 10 (
  REM Restarted the install script due to an upgrade; so exiting silently from this one
  goto :EOF

) else (
  echo ================================================================================
  echo(
  echo Appears there was one or more ERRORS during the WGS Extract install on Windows.
  echo  Please scroll back through the command log and look for any errors.
  echo(

) )

:end
pause
exit /b

:onError errmesg
:: Error handler (pseudo function call except using goto; parameter passed in variable errmesg)
echo(
echo *** ERROR^: !errmesg!
echo *** FATAL^: Installer terminating
echo(
echo Please scroll back through the command log and look for any other earlier errors.
goto end

REM Multi-level version comparison -- see https://stackoverflow.com/a/15809139 for original idea
:verComp  version1  version2
::
:: Compares two version numbers of type 1.2.3 and returns the result in the ERRORLEVEL
:: note: similar function in scripts/zcommon.sh and program/utilities.py
::
:: Returns 1 if version1 > version2
::         0 if version1 = version2
::        -1 if version1 < version2
::
:: Allows any number of levels. Each level is separated by a . (period) or p (letter). Level==Node==Token
:: A 'p' is a patch specifier and changed to a period delimiter (and cannot be used as a value)
:: A single alphabetic letter (sans p) is treated as a next level down specifier. 4a == 4.a
:: The shorter length version specifier is padded with trailing .0's to equalize the longer length (# levels) one.
:: Each level is compared numerically; so multiple digits are treated as a single numeric specifier.
:: This is like a string / character comparison of two version numbers if you padded left with 0's.
:: Leading zero's are stripped so they are not confused as Octal numbers in batch.
:: Each alphabetic letter is upcased and converted to its ASCII numeric value. So "A" and "a" become 65.
:: Best not to mix letters and numbers at the same level.
:: These are true: 0.9.3 > 0.1 , 1p2 == 1.2 , 1g > 1A , 4.44p3 > 4.44.2 , 4.44 > 4.5 , 44aB == 44.A.b , 4.9 < 4a
::
setlocal enableDelayedExpansion
set "v1=%~1"
set "v2=%~2"

REM Convert letters to individual tokens / nodes across the whole version specifier
call :divideLetters v1
call :divideLetters v2

REM Loop through each level / token doing the comparison at each level. Exit _verComp with code -1, 0 or 1
:loop

REM Strip off leading token to prepare for comparison. Remove leading zeros. Convert alpha to numeric string.
call :parseNode "!v1!" n1 v1
call :parseNode "!v2!" n2 v2

REM Actual comparison
if !n1! gtr !n2! exit /b 1
if !n1! lss !n2! exit /b -1

REM Equal at this point
if not defined v1 if not defined v2 exit /b 0  &  REM both equivalent at all levels; no remainder to check

REM Must be equal to and a remainder; so adjust remainder and loop to check it
if not defined v1 if defined v2 set "v1=0"     &  REM exit /b -1  REM push decision off to next level ...
if not defined v2 if defined v1 set "v2=0"     &  REM exit /b 1   REM  ... by padding shorter version with .0's

goto :loop                                     &  REM loop to check next level
::

:parseNode  version  nodeVar  remainderVar
::
:: Split version string into first level/node/token with remainder. Returns first token and remainder in the
:: calling variables.  The remainder is used to update the version specifier before the next level is processed.
::
:: 1* means 1st token and remaining tokens; "for" automatically generates additional variables if more tokens
:: "for" loop automatically removes successive (and leading) delimeters (so .. or pp does not specify a blank node)
::
for /f "tokens=1* delims=.p" %%A in ("%~1") do (
  set "temp=%%A"
  set "%3=%%B"
)

REM In first token, remove leading zero's; resetting to 0 if only 0's.
REM   Windows batch treats a leading zero as an octal base numeric indicator
for /F "tokens=* delims=0" %%I in ("!temp!") do set "temp=%%I"
if not defined temp set "temp=0"

REM Leave alphabetic as is; will compare as string, If alphabetic compared to numeric; alphabetic always greater.

set "%2=!temp!"
exit /b
::

:divideLetters  versionVar
:: Convert each letter (sans p) to a separate token (inserts delimeter before and after; remains a letter)
::  "for" match is case insensitive. So this does both upper and lower case.
for %%C in (a b c d e f g h i j k l m n o q r s t u v w x y z) do set "%1=!%1:%%C=.%%C.!"
exit /b
::
