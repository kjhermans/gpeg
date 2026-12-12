#!/usr/bin/perl

use strict;

my $file = shift @ARGV;
my $chunksize = shift @ARGV || '1';
my $ident = shift @ARGV || 'array';
my $offset = shift @ARGV || 0;

my $blob = absorb_binary($file);

my $i = $offset;
for (; $i < length($blob) + $offset; $i += $chunksize) {
  my @arr;
  for (my $j=0; $j < $chunksize; $j++) {
    push @arr, ord(substr($blob, ($i - $offset) + $j, 1));
  }
  my $fmtstr = ( '%.2x' x $chunksize );
  print "  $ident(" . ($i / $chunksize) . ') <= X"' .
        sprintf($fmtstr, @arr) . '";' . "\n";
}
print "  $ident" . '_len <= X"' . sprintf("%.8x", (($i - $offset) / $chunksize)) . "\";\n";

exit 0;

sub absorb_binary
{
  my $path = shift; die "$path not found" if (! -f $path);
  my $result = '';
  die "Error $@ opening $path" if (!open(FILE, '<', $path));
  binmode FILE;
  my $buf;
  while (1) {
    my $n = sysread(FILE, $buf, 1024);
    if (!$n) {
      close FILE;
      return $result;
    }
    $result .= $buf;
  }
}

1;
