#!/usr/bin/perl

use strict;
use warnings;

$\=$/;

my $arg = $ARGV[0] // '';
if ($arg=~/^--?h/) {
	print "Usage : $0 [-d] [-h]";
	print "  -d, --debug : Debug mode (check presence of /tmp/ping file, reduce 60s period to 4s)";
	print "  -h, --help  : This message";
	exit 0;
}

my $IP = '8.8.8.8';

my $debug = $arg=~/^--?d/;

my $period = $debug ? 2 : 60;

my $restart_network_at = 3; # If network is down 3 times, then try to restart

my $reboot_at = 5; # After 5 times, reboot

my $count = 0;

my $wifi = '';

# Metrics server (StatsD over UDP), configured in /etc/default/pi-zeroconf
my $METRICS_HOST = $ENV{METRICS_HOST} // '';
my $METRICS_PORT = $ENV{METRICS_PORT} || 8125;
my $METRICS_PROTO = $ENV{METRICS_PROTO} || 'udp'; # udp or tcp

while(1) {
	
	sleep $period;
	
	if ( network_ok() ) {
		print "Network ok";
		
		# Get wifi card interface
		$wifi = detect_wifi() unless $wifi;
		
		# Send uptime
		my $hostname = qx!hostname!; chomp $hostname;
		my $uptime = uptime();
		my $data = "home.uptime.$hostname:$uptime|g";
		if ($METRICS_HOST) {
			print "Sending '$data' to $METRICS_PROTO://$METRICS_HOST:$METRICS_PORT";
			if ($METRICS_PROTO eq 'tcp') {
				qx!printf '%s\\n' "$data" | nc -w 1 $METRICS_HOST $METRICS_PORT!;
			} else {
				qx!printf '%s' "$data" | nc -w 1 -u $METRICS_HOST $METRICS_PORT!;
			}
		}
		$count=0;
		next;
	}
	
	$count++;
	print "Network ko : count=$count";
	
	if ($count==$restart_network_at) {
		print "restart_network";
		restart_network($wifi);
	}

	if ($count==$reboot_at) {
		print "reboot";
		reboot();
	}	
}

sub detect_wifi {
	$_ = qx!ifconfig!;
	return '' unless /^(\w+): flags=.*\W+inet 192.168/m;
	print "Wifi card detected : $1";
	return $1;
}

sub network_ok {
	if ($debug) {
		return -f '/tmp/ping';
	}
	$_ = qx!ping $IP -c 1!;
	return m/ 1 received/;
}

sub restart_network {
	return if $debug;
	qx!ifdown $wifi!;
	sleep 5;
	qx!ifup $wifi!;
	sleep 5;
}

sub reboot {
	return if $debug;
	qx!reboot!;
}

sub uptime {
	$_=qx!uptime -p!;
	my $sec = 0;
	$sec += $1 if /(\d+) m/;
	$sec += 60 * $1 if /(\d+) h/;
	return $sec;
}
