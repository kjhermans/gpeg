#!/usr/bin/perl

use strict;

my $logfile = shift @ARGV;
my $log = `cat $logfile`;

if ($log =~ /([0-9]+): instr=1 opcode=0.*inpoff=([0-9]+).*\@([0-9]+)ns:.*TEST1 PASSED/s) {
  my ($ninstr, $inputlen, $time) = ($1, $2, $3);
  my $clockticks = $time / 8;
  if ($inputlen == 0) {
    while ($log =~ s/inpoff=([0-9]+)//) {
      if ($1 > $inputlen) { $inputlen = $1; }
    }
  }
  print "#instr $ninstr, inputlen $inputlen, time $time ns, ticks $clockticks\n";
  my $rate_instr_per_byte = ($ninstr / $inputlen);
  my $rate_msgs_per_second = (1000000000 / $time);
  my $rate_ticks_per_instr = ($clockticks / $ninstr);
  print "#instr per input byte: $rate_instr_per_byte\n";
  print "#messages per second: $rate_msgs_per_second\n";
  print "#clockticks per instr: $rate_ticks_per_instr\n";
  print "#clockticks per input byte: " . ($rate_instr_per_byte * $rate_ticks_per_instr) . "\n";
}

1;
