#!/bin/sh

#
# This script should be added in crontab (@reboot rule)
#

# Changement 02/2022
# Branchement d'un AKAI MPK vers une sortie MIDI sur serial

DIR="$(cd "$(dirname "$0")" && pwd)"
GITBASE="$(cd "$(dirname "$0")/.." && pwd)"
git -C $GITBASE pull &
$DIR/run_tty_midi.sh &
$DIR/run_connect.sh &
