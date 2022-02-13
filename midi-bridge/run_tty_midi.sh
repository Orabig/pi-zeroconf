#!/bin/sh

# Todo : Should be 31250 for MIDI, but more RPi firmware seems to accept 38400 only.
# And need the following in /boot/config.txt :
# enable_uart=1
# dtoverlay=pi3-miniuart-bt
# dtoverlay=midi-uart0

BAUD=38400
until ttymidi -s /dev/serial0 -b $BAUD; do
  echo "TTYMIDI crashed with exit code $?. Respawning." >&2
  sleep 1
done
