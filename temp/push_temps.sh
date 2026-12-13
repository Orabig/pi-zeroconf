#!/bin/sh

BASE=/sys/bus/w1/devices
# Metrics server (StatsD over UDP or TCP), configured in /etc/default/pi-zeroconf
# The first argument, if given, overrides METRICS_HOST
METRICS_HOST=${1:-$METRICS_HOST}
METRICS_PORT=${METRICS_PORT:-8125}
METRICS_PROTO=${METRICS_PROTO:-udp}   # udp or tcp

# Stop the fan when no probe could be read for FAN_FAILSAFE loops (~9 s each)
FAN_FAILSAFE=${FAN_FAILSAFE:-6}
FAILS=0

send() {
  [ -n "$METRICS_HOST" ] || return
  if [ "$METRICS_PROTO" = tcp ]; then
    printf '%s\n' "$1" | nc -w 1 "$METRICS_HOST" "$METRICS_PORT"
  else
    printf '%s' "$1" | nc -w 1 -u "$METRICS_HOST" "$METRICS_PORT"
  fi
}

while true; do
  # Core temp
  TEMP=$(vcgencmd measure_temp | perl -ne 'print $1 if /temp=([\d\.]+)/')
  echo "core:" $TEMP'°'
  send "home.temp.core.$(hostname):$TEMP|g"

  # 1-Wire probes (DS18B20)
  MAX=""
  for file in $BASE/28-*
  do
    if [ ! -e "$file" ]; then
      echo "No 1-Wire probe found"
      break
    fi
    probe=${file##*/28-}
    echo -n "Read probe 28-$probe : "
    if grep -E 'crc.* YES' $file/w1_slave > /dev/null
    then
      TEMP=$(perl -ne 'print $1/1000.0 if /t=(-?\d+)/' $file/w1_slave)
      echo $TEMP'°'
      send "home.temp.$probe:$TEMP|g"
      # The fan follows the hottest probe
      MAX=$(echo "$TEMP ${MAX:-$TEMP}" | awk '{print ($1 > $2) ? $1 : $2}')
    else
      echo "crc not ok"
    fi
  done

  # Fan control
  if [ -n "$MAX" ]; then
    FAILS=0
    do_temp.pl "$MAX"
  else
    FAILS=$((FAILS + 1))
    [ "$FAILS" -eq "$FAN_FAILSAFE" ] && do_temp.pl off
  fi
  # Fan state (1 = on) for the dashboard
  if do_temp.pl status | grep -q '"state":"on"'; then FAN=1; else FAN=0; fi
  send "home.fan.$(hostname):$FAN|g"

  sleep 5
done
