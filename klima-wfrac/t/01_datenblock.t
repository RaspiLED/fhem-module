# WFRAC: Datenblock lesen und schreiben, ohne Geraet
use strict; use warnings; use Test::More;
use MIME::Base64;

is(CommandReload(undef, "72_WFRAC"), undef, "Modul laedt");

is_deeply([WFRAC_Crc(unpack("C*", "123456789"))], [0xB1, 0x29], "CRC-16/CCITT, bekannter Pruefwert 29B1");

# Zustand -> Antwortblock des Geraets
sub block {
  my ($s, @werte) = @_;
  return encode_base64(pack("C*", (0) x 21, @$s, scalar(@werte), (map { @$_ } @werte), 0, 0), "");
}
my @s = (0) x 18; $s[2] = 0x09; $s[3] = 0x17; $s[4] = 44; $s[11] = 2; $s[9] = 2;
my $st = WFRAC_Decode(block(\@s, [0x80,0x10,90,0], [0x80,0x20,143,0], [0x94,0x10,4,1]));
is($st->{power}, 1, "an");
is($st->{mode}, "cool", "Kuehlen");
is($st->{temp}, 22, "Solltemperatur");
is($st->{fan}, "auto", "Luefter");
is($st->{ud}, 2, "Lamelle oben/unten");
is($st->{lr}, 3, "Lamelle links/rechts");
is($st->{compressor}, 1, "Kompressor");
is($st->{outtemp}, 0, "Aussentemperatur");
is($st->{intemp}, 21, "Innentemperatur");
is($st->{energy}, 65, "Energie");
is($st->{error}, "00", "kein Fehler");
is(WFRAC_Decode($_), undef, "unbrauchbare Daten") for(undef, "", "AAAA", {});

# Jede Kombination muss unveraendert zurueckkommen
my $fehler = 0; my $n = 0;
for my $mode (qw(auto cool heat dry fan)) { for my $fan (qw(auto 1 2 3 4)) { for my $ud (qw(on 1 2 3 4)) {
  for my $lr (0 .. 7) { for my $e (0, 1) { for my $model (0, 1, 2) {
    my %w = (power => $n % 2, mode => $mode, fan => $fan, ud => $ud, lr => $lr, entrust => $e, temp => 18 + ($n % 25) / 2);
    my @b = unpack("C*", decode_base64(WFRAC_Encode({ %$st, model => $model }, \%w)));
    my $z = WFRAC_Decode(block([@b[25 .. 42]]));
    my $ok = @b == 50;
    $ok &&= $z->{$_} eq $w{$_} for(keys %w);
    my @c = WFRAC_Crc(@b[0 .. 22]); my @r = WFRAC_Crc(@b[25 .. 47]);
    $ok &&= "@c" eq "@b[23,24]" && "@r" eq "@b[48,49]";
    $fehler++ if(!$ok); $n++;
  } } }
} } }
is($fehler, 0, "$n Kombinationen: schreiben und lesen ergibt dasselbe");

is(WFRAC_Account(0, "033", "222"), "V2", "033/222 = V2");
is(WFRAC_Account(0, "010", "131"), "V1", "010/131 = V1");
is(WFRAC_Account(3, "40", "131"), "V2", "ZT-Reihe ab WLAN-Firmware 40 = V2");
is(WFRAC_Account(0, undef, undef), "V1", "Firmware unbekannt = V1");
done_testing; exit(0);
1;
