#!/usr/bin/perl
# Fan relay control (called by push_temps.sh)
#
# Usage : do_temp.pl <temperature>   start the fan above FAN_ON, stop it below FAN_OFF
#         do_temp.pl off             stop the fan (no valid temperature)
#
# The relay module is active low: GPIO as output driven low = fan on,
# GPIO as input (pulled up by the module) = fan off.
# Settings (optional) in /etc/default/pi-zeroconf : FAN_GPIO, FAN_ON, FAN_OFF

use strict;
use warnings;

$\ = $/;

my $GPIO = $ENV{FAN_GPIO} || 14;
my $ON   = $ENV{FAN_ON}   // 25;
my $OFF  = $ENV{FAN_OFF}  // 24;

my $temp = shift // 'off';

if ($temp !~ /^-?\d+(?:\.\d+)?$/) {
	print "$0 $temp : stop fan (no valid temperature)";
	fan_off();
	exit 0;
}

print "$0 $temp";
if ($temp > $ON) {
	print "  : start fan";
	fan_on();
} elsif ($temp < $OFF) {
	print "  : stop fan";
	fan_off();
}

# Force the output level low ("dl"): "op" alone keeps the last latched level
sub fan_on  { qx!raspi-gpio set $GPIO op dl! }
sub fan_off { qx!raspi-gpio set $GPIO ip! }
