#!/usr/bin/perl

srand(time());

my $msg =
  "{JREAP|{AH|TTR:a,APV:b,SND:ohci,TA:a,DVT" .
  ":jmijhoe},{X1|STN:licd,MSN:impk,REL:a,AC" .
  "K:b,AGE:fipb,{J3_2|{J3_2I|XI:b,PTI:b,FTI" .
  ":a,EI:a,SPI:b,SI:b,TNR:dfeib,STR:d,AS:b," .
  "ALT:nbca,IDI:b,TQ:d,X:g,IDA:d,SII:a},{J3" .
  "_2E0|LAM:mjcdia,X:b,LON:dnemid,X_0:a,COR" .
  ":ppb,SPD:agc},{J3_2C1|AST:b,MIC:cb,MC2:d" .
  "lm,MC3:dkk,MC4:d,PPL:b,APT:ggaa,M5I:d,MI" .
  "N:bb,HR:ja},{J3_2C2|VX:oa,VY:ee,VZ:pk,VX" .
  "0:apb,VX1:jkb,VY0:bfb},{J3_2C3|DA:ei,SEC" .
  ":ba,HND:ce}}}}";

my @bytes;
for (my $i=0; $i < 8; $i++) {
  push @bytes, ( 0xaa, 0x55, 0xaf );
  my $len = pack('n', length($msg));
  for (my $j=0; $j < length($len); $j++) {
    push @bytes, ord(substr($len, $j, 1));
  }
  for (my $j=0; $j < length($msg); $j++) {
    push @bytes, ord(substr($msg, $j, 1));
  }
  push @bytes, ( 0xff );
  my $gap = int(rand(8));
  for (my $j=0; $j < $gap; $j++) {
    push @bytes, ( 0x00 );
  }
}

for (my $i=0; $i < scalar(@bytes); $i++) {
  print sprintf "  s_input($i) <= x\"%.2x\";\n", $bytes[ $i ];
}
print "  s_input_len <= " . scalar(@bytes) . ";\n";

1;
