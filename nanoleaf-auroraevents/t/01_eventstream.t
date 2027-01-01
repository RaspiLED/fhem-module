# AuroraEvents gegen ein nachgebautes Nanoleaf (127.0.0.1:16021)
use strict; use warnings; use Test::More; use Time::HiRes; use IO::Socket::INET;
my $srv = IO::Socket::INET->new(LocalAddr => "127.0.0.1", LocalPort => 16021, Listen => 5, ReuseAddr => 1) or die $!;
my $pid = fork();
if(!$pid) {
  $SIG{CHLD} = "IGNORE";
  while(my $c = $srv->accept) {
    next if(fork());
    my $z = <$c> // ""; while(my $h = <$c>) { last if($h =~ m/^\r?\n$/); }
    if($z =~ m{^GET /api/v1/testtoken/events}) {
      my $ev = sub { my $t = shift; printf $c "%x\r\n%s\r\n", length($t), $t; $c->flush; };
      print $c "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nTransfer-Encoding: chunked\r\n\r\n";
      sleep 2;
      $ev->(qq(id: 1\ndata: {"events":[{"attr":2,"value":42}]}\n\n));
      # ein Ereignis ueber zwei Pakete verteilt
      $ev->(qq(id: 3\ndata: {"events":[{"attr":1,"va)); select(undef, undef, undef, 0.3);
      $ev->(qq(lue":"Nordlicht"}]}\n\n));
      sleep 30;
    } else {
      my $a = $z =~ m{/testtoken/ } ? '{"state":{"on":{"value":true}},"effects":{"select":"Wald"}}' : '{}';
      print $c "HTTP/1.1 200 OK\r\nContent-Length: ".length($a)."\r\nConnection: close\r\n\r\n$a";
    }
    exit(0);
  }
  exit(0);
}
close($srv);
CommandDefine(undef, "a dummy"); $defs{a}{IP} = "127.0.0.1";   # 31_Aurora ist hier nicht Gegenstand
addToDevAttrList("a", "token"); CommandAttr(undef, "a token testtoken");
is(CommandDefine(undef, "e AuroraEvents a"), undef, "define");
CommandAttr(undef, "e updateDevice 0");
like(CommandAttr(undef, "e watchdog 5"), qr/watchdog/, "zu kurzer Watchdog wird abgelehnt");
my $ende = Time::HiRes::time() + 12; my $t;
$t = sub {
  if(ReadingsVal("e", "effect", "") ne "Nordlicht" && Time::HiRes::time() < $ende) { InternalTimer(Time::HiRes::time() + 0.2, $t, 0); return; }
  is(ReadingsVal("e", "state", ""), "connected", "verbunden");
  is(ReadingsVal("e", "power", ""), "on", "Abgleich nach dem Verbinden: an");
  ok(FhemTestUtils_gotEvent("e:effect: Wald"), "Abgleich nach dem Verbinden: Effekt");
  is(ReadingsVal("e", "brightness", ""), 42, "Helligkeit sofort gemeldet");
  is(ReadingsVal("e", "effect", ""), "Nordlicht", "Ereignis aus zwei Paketen zusammengesetzt");
  kill("KILL", $pid); done_testing; exit(0);
};
$t->();
1;
