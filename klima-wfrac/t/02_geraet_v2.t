# WFRAC gegen ein nachgebautes Geraet mit Firmware 033/222 (https, V2)
use strict; use warnings; use Test::More; use Time::HiRes;
use lib "t"; use WfracGeraet;
my $log = "log/anfragen";
my $pid = WfracGeraet::start(fw => ["033", "222"], ssl => 1, log => $log);
is(CommandDefine(undef, "k WFRAC 127.0.0.1"), undef, "define");
like(CommandDefine(undef, "x WFRAC 127.0.0.1 10"), qr/ab 30/, "zu kurzes Intervall wird abgelehnt");
my $r = sub { ReadingsVal("k", $_[0], "") };
my $setzen = sub { grep { $_->{command} eq "setAirconStat" } WfracGeraet::anfragen($log) };
WfracGeraet::ablauf($pid,
  ["Status gelesen", sub { fhem("set k statusRequest") }, sub { $r->("presence") eq "present" }, sub {
    is($r->("state"), "off", "aus");
    is($r->("firmware"), "033/222", "Firmware");
    is($r->("temperature"), "21.0", "Innentemperatur");
    is($r->("outdoorTemp"), "0.0", "Aussentemperatur");
    is($defs{k}{PROTOCOL}, "https", "https erkannt");
    is($defs{k}{ACCOUNT}, "V2", "Verfahren V2 erkannt");
  }],
  ["drei Befehle direkt hintereinander (wie der Wandtaster)",
    sub { fhem("set k mode cool"); fhem("set k desired-temp 18"); fhem("set k on"); },
    sub { $r->("state") eq "cool" && $r->("desired-temp") eq "18.0" }, sub {
    my @s = $setzen->();
    is(scalar(@s), 1, "werden zu einem Befehl zusammengefasst");
    is($s[0]{apiVer}, "2.0", "apiVer 2.0");
    is($s[0]{operatorId}, "001122aabbcc", "operatorId = MAC");
  }],
  ["aus", sub { fhem("set k off") }, sub { $r->("state") eq "off" }],
  ["readonly sperrt", sub { fhem("attr k readonly 1"); }, sub { fhem("set k on", 1) =~ m/readonly/ }, sub {
    is(scalar($setzen->()), 2, "nichts mehr gesendet");
  }],
);
1;
