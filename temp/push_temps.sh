#!/bin/sh

BASE=/sys/bus/w1/devices
# Metrics server (StatsD over UDP), configured in /etc/default/pi-zeroconf
# The first argument, if given, overrides METRICS_HOST
METRICS_HOST=${1:-$METRICS_HOST}
METRICS_PORT=${METRICS_PORT:-8125}
METRICS_PROTO=${METRICS_PROTO:-udp}   # udp or tcp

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

  for file in $BASE/28-*
  do
    probe=${file##*/28-}
    echo -n "Read probe 28-$probe : "
    if grep -E 'crc.* YES' $BASE/28-$probe/w1_slave > /dev/null
    then
	    TEMP=$(cat $BASE/28-$probe/w1_slave | perl -ne 'print $1/1000.0 if /t=(\d+)/')
	    echo $TEMP'°'
            do_temp.pl $TEMP
	    send "home.temp.$probe:$TEMP|g"
	else
		echo "crc not ok"
	fi
  done

  sleep 5
done




