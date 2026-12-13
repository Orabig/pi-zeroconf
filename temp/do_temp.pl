#!/usr/bin/perl
# Fan relay control: the only script that drives the relay GPIO.
#
# Usage : do_temp.pl <temperature>   automatic mode: start the fan above FAN_ON, stop it below FAN_OFF
#         do_temp.pl off             failsafe (no valid temperature): stop the fan
#         do_temp.pl mode auto|on|off  set the mode (on/off = forced by the user) and apply it
#         do_temp.pl status          print the state as JSON: {"state":"on","mode":"auto"}
#
# A forced mode (set from the web page) overrides the temperature and the failsafe.
# It is stored in /run, so it goes back to "auto" after a reboot.
#
# The relay module is active low: GPIO as output driven low = fan on,
# GPIO as input (pulled up by the module) = fan off.
# Settings (optional) in /etc/default/pi-zeroconf : FAN_GPIO, FAN_ON, FAN_OFF

use strict;
use warnings;

$\ = $/;

my $GPIO      = $ENV{FAN_GPIO} || 14;
my $ON        = $ENV{FAN_ON}   // 25;
my $OFF       = $ENV{FAN_OFF}  // 24;
my $MODE_FILE = $ENV{FAN_MODE_FILE} || '/run/pi-zeroconf/fan-mode';

my $arg = shift // 'off';

if ($arg eq 'status') {
	printf '{"state":"%s","mode":"%s"}', (fan_is_on() ? 'on' : 'off'), get_mode();
	exit 0;
}

if ($arg eq 'mode') {
	my $mode = shift // '';
	die "Usage: $0 mode auto|on|off\n" unless $mode =~ /^(auto|on|off)$/;
	set_mode($mode);
	print "$0 mode $mode";
	apply_forced($mode);
	exit 0;
}

# Forced by the user: ignore the temperature
my $mode = get_mode();
if ($mode ne 'auto') {
	apply_forced($mode);
	exit 0;
}

if ($arg !~ /^-?\d+(?:\.\d+)?$/) {
	print "$0 $arg : stop fan (no valid temperature)";
	fan_off();
	exit 0;
}

print "$0 $arg";
if ($arg > $ON) {
	print "  : start fan";
	fan_on();
} elsif ($arg < $OFF) {
	print "  : stop fan";
	fan_off();
}

sub apply_forced {
	my ($mode) = @_;
	fan_on()  if $mode eq 'on';
	fan_off() if $mode eq 'off';
}

sub get_mode {
	open my $fh, '<', $MODE_FILE or return 'auto';
	my $mode = <$fh> // '';
	chomp $mode;
	return $mode =~ /^(on|off)$/ ? $mode : 'auto';
}

sub set_mode {
	my ($mode) = @_;
	if ($mode eq 'auto') {
		unlink $MODE_FILE;
		return;
	}
	(my $dir = $MODE_FILE) =~ s{/[^/]+$}{};
	mkdir $dir;
	open my $fh, '>', $MODE_FILE or die "Cannot write $MODE_FILE: $!\n";
	local $\ = "\n";
	print $fh $mode;
	close $fh;
}

sub fan_is_on {
	my $gpio = qx!raspi-gpio get $GPIO!;
	return $gpio =~ /func=OUTPUT/ && $gpio =~ /level=0/;
}

# Force the output level low ("dl"): "op" alone keeps the last latched level
sub fan_on  { qx!raspi-gpio set $GPIO op dl! }
sub fan_off { qx!raspi-gpio set $GPIO ip! }
