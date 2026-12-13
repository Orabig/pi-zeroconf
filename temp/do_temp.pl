#!/usr/bin/perl
$\=$/;
my $temp=shift;
print "$0 $temp";
if ($temp>25) {
print "  : start fan";
qx!raspi-gpio set 14 op!;
}

if ($temp<24) {
print "  : stop fan";
qx!raspi-gpio set 14 ip!;
}

