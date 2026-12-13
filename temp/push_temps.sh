#!/bin/sh

BASE=/sys/bus/w1/devices
GRAPHITE=$1



while true; do
  # Core temp
  TEMP=$(vcgencmd measure_temp | perl -ne 'print $1 if /temp=([\d\.]+)/')
  echo "core:" $TEMP'°'
  echo -n "home.temp.core.$(hostname):$TEMP|g" | nc -w 1 -u $GRAPHITE 8125

  for file in $BASE/28-*
  do
    probe=${file##*/28-}
    echo -n "Read probe 28-$probe : "
    if grep -E 'crc.* YES' $BASE/28-$probe/w1_slave > /dev/null
    then
	    TEMP=$(cat $BASE/28-$probe/w1_slave | perl -ne 'print $1/1000.0 if /t=(\d+)/')
	    echo $TEMP'°'
            do_temp.pl $TEMP
	    echo -n "home.temp.$probe:$TEMP|g" | nc -w 1 -u $GRAPHITE 8125
	else
		echo "crc not ok"
	fi
  done

  sleep 5
done




