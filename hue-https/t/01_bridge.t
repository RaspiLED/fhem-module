# HUEBridge: Auswahl http/https, und Verbinden mit einer nachgebauten Bridge ueber https
use strict; use warnings; use Test::More; use Time::HiRes;
use IO::Socket::INET; use IO::Socket::SSL; use IO::Socket::SSL::Utils;
my ($cert, $key) = CERT_create(subject => { commonName => "bridge" });
my $srv = IO::Socket::INET->new(LocalAddr => "127.0.0.1", LocalPort => 8443, Listen => 20, ReuseAddr => 1) or die $!;
my $log = "log/anfragen";
my $pid = fork();
if(!$pid) {
  $SIG{CHLD} = "IGNORE";
  while(1) {
    my $c = $srv->accept or next;
    next if(fork());   # je Verbindung ein Prozess, das Modul oeffnet mehrere gleichzeitig
    IO::Socket::SSL->start_SSL($c, SSL_server => 1, SSL_cert => $cert, SSL_key => $key) or exit(0);
    my $z = <$c> // ""; while(my $h = <$c>) { last if($h =~ m/^\r?\n$/); }
    open(my $l, ">>", $log); print $l $z; close($l);
    my $cfg = '{"name":"Test","modelid":"BSB002","apiversion":"1.60.0","swversion":"1960000000","mac":"00:11:22:33:44:55","linkbutton":false,"UTC":"2027-01-01T11:00:00","localtime":"2027-01-01T12:00:00"}';
    my $a = $z =~ m{/description.xml} ? "<modelName>Test</modelName><manufacturer>Test</manufacturer>"
          : $z =~ m{/config } ? $cfg
          : $z =~ m{/api/testschluessel(/)? } ? qq({"lights":{},"groups":{},"scenes":{},"config":$cfg}) : "{}";
    print $c "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: ".length($a)."\r\nConnection: close\r\n\r\n$a";
    close($c); exit(0);
  }
}
close($srv);
is(CommandReload(undef, "30_HUEBridge"), undef, "Modul laedt");
my %h = (NAME => "ohne", host => "bridge");
is(HUEBridge_baseUrl(\%h), "http://bridge", "unbekannte Bridge: http");
is(HUEBridge_baseUrl({ %h, has_v2_api => 1 }), "https://bridge", "Bridge mit v2-API: https");
is(HUEBridge_baseUrl({ %h, helper => { https => 1 } }), "https://bridge", "keine Antwort auf http: https");
$attr{ohne}{https} = 0;
is(HUEBridge_baseUrl({ %h, has_v2_api => 1 }), "http://bridge", "Attribut https 0 geht vor");
delete $attr{ohne};
$attr{b}{key} = "testschluessel"; $attr{b}{https} = 1;
is(CommandDefine(undef, "b HUEBridge 127.0.0.1:8443"), undef, "define");
my $ende = Time::HiRes::time() + 12; my $t;
$t = sub {
  if(ReadingsVal("b", "state", "") ne "connected" && Time::HiRes::time() < $ende) { InternalTimer(Time::HiRes::time() + 0.2, $t, 0); return; }
  is(ReadingsVal("b", "state", ""), "connected", "ueber https verbunden");
  is($defs{b}{modelid}, "BSB002", "Bridge-Daten gelesen");
  open(my $l, "<", $log); my $x = join("", <$l>);
  like($x, qr{GET /api/testschluessel/config}, "Abfrage mit Schluessel kam an");
  unlike($x, qr{^POST}m, "keine Kopplung versucht");
  kill("KILL", $pid); done_testing; exit(0);
};
$t->();
1;
