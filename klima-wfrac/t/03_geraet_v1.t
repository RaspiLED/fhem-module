# WFRAC gegen ein nachgebautes aelteres Geraet, Firmware 010/131 (http, V1)
use strict; use warnings; use Test::More; use Time::HiRes;
use lib "t"; use WfracGeraet;
my $log = "log/anfragen";
my $pid = WfracGeraet::start(fw => ["010", "131"], log => $log);
CommandDefine(undef, "k WFRAC 127.0.0.1");
my $r = sub { ReadingsVal("k", $_[0], "") };
my $zahl = sub { my $c = shift; scalar(grep { $_->{command} eq $c } WfracGeraet::anfragen($log)) };
WfracGeraet::ablauf($pid,
  ["Status gelesen, http selbst gefunden", sub { fhem("set k statusRequest") }, sub { $r->("presence") eq "present" }, sub {
    is($defs{k}{PROTOCOL}, "http", "Protokoll http");
    is($defs{k}{ACCOUNT}, "V1", "Verfahren V1");
  }],
  ["ohne Anmeldung kein Befehl", sub { fhem("set k on") }, sub { $r->("lastError") =~ m/operatorId fehlt/ }, sub {
    is($zahl->("setAirconStat"), 0, "nichts gesendet");
    is($zahl->("updateAccountInfo"), 0, "keine heimliche Anmeldung");
  }],
  ["register", sub { fhem("set k register") }, sub { $r->("account") eq "registered" }],
  ["danach schaltet es", sub { fhem("set k on") }, sub { $r->("power") eq "on" }, sub {
    my ($s) = grep { $_->{command} eq "setAirconStat" } WfracGeraet::anfragen($log);
    is($s->{apiVer}, "1.0", "apiVer 1.0");
    cmp_ok(length($s->{operatorId}), "<=", 36, "operatorId passt ins Geraet");
  }],
  ["unregister", sub { fhem("set k unregister") }, sub { $r->("account") eq "unregistered" }],
);
1;
