#!/usr/bin/env bash
# Run one of the tools/wsl scripts detached from the caller, logging to ~/ds3w/run_<name>.log, so a long
# build outlives the session that started it. Started from Windows as its own hidden process (that
# wsl.exe client also keeps the WSL instance alive until the script ends). The log is
# ~/ds3w/run_<name>.log: the prefix keeps it apart from logs the scripts write themselves. Arguments after the
# script's name are passed to it.
#   Start-Process wsl.exe -WindowStyle Hidden -ArgumentList '-d','Ubuntu-24.04','--','bash','/mnt/c/ds3/tools/wsl/run_detached.sh','build_rebuild_tool.sh'
# The path goes through the C:\ds3 junction because Start-Process does not quote arguments with spaces.
# Builds take the one-build lock ~/ds3w/.build.lock themselves (tools/wsl/build_lock.sh): a second build exits 3.
set -u
name=$(basename "$1" .sh)
mkdir -p "$HOME/ds3w"
{
  echo "started $(date '+%F %T')"
  bash "$(dirname "$0")/$1" "${@:2}"
  echo "exit $? at $(date '+%F %T')"
} > "$HOME/ds3w/run_$name.log" 2>&1
