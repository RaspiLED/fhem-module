# Nachgebautes WF-RAC-Geraet auf 127.0.0.1:51443, nur fuer Tests
package WfracGeraet;
use strict; use warnings;
use IO::Socket::INET; use Socket qw(MSG_PEEK); use JSON; use MIME::Base64;

# start(fw => [wlan, mcu], ssl => 0|1, log => Datei), liefert die PID
sub start {
  my (%o) = @_;
  my $srv;
  if($o{ssl}) {
    require IO::Socket::SSL; require IO::Socket::SSL::Utils;
    my ($cert, $key) = IO::Socket::SSL::Utils::CERT_create(subject => { commonName => "test" });
    $srv = IO::Socket::SSL->new(LocalAddr => "127.0.0.1", LocalPort => 51443, Listen => 5, ReuseAddr => 1,
      SSL_cert => $cert, SSL_key => $key, SSL_startHandshake => 1);
  } else {
    $srv = IO::Socket::INET->new(LocalAddr => "127.0.0.1", LocalPort => 51443, Listen => 5, ReuseAddr => 1);
  }
  die "Testgeraet startet nicht: $!" if(!$srv);
  my $pid = fork();
  return $pid if($pid);
  my @s = (0) x 18; $s[2] = 0x08; $s[3] = 0x07; $s[4] = 44; $s[11] = 2;
  my @konten;
  while(1) {
    my $c = $srv->accept or next;
    if(!$o{ssl}) {   # TLS-Versuch an einem http-Geraet: sofort schliessen
      my $b = ""; recv($c, $b, 1, MSG_PEEK);
      if($b eq "" || ord($b) == 0x16) { close($c); next; }
    }
    my ($len, $buf) = (0, "");
    while(my $z = <$c>) { $len = $1 if($z =~ m/^Content-Length:\s*(\d+)/i); last if($z =~ m/^\r?\n$/); }
    read($c, $buf, $len) if($len);
    my $q = eval { decode_json($buf) };
    if($q) {
      open(my $l, ">>", $o{log}); print $l encode_json($q)."\n"; close($l);
      my $res = 0; my $k = $q->{contents};
      if($q->{command} eq "setAirconStat") {
        my $ok = $q->{apiVer} eq "2.0" ? $q->{operatorId} eq "001122aabbcc" : grep { $_ eq $q->{operatorId} } @konten;
        if($ok) { @s = (unpack("C*", decode_base64($k->{airconStat})))[25 .. 42]; } else { $res = 2; }
      } elsif($q->{command} eq "updateAccountInfo") {
        if(@konten >= 4) { $res = 2; } else { push @konten, $k->{accountId}; }
      } elsif($q->{command} eq "deleteAccountInfo") { @konten = grep { $_ ne $k->{accountId} } @konten; }
      my $a = encode_json({ result => $res, contents => { airconId => "001122aabbcc",
        remoteList => ["001122aabbcc"], wireless => { firmVer => $o{fw}[0] }, mcu => { firmVer => $o{fw}[1] },
        airconStat => encode_base64(pack("C*", (0) x 21, @s, 2, 0x80,0x10,90,0, 0x80,0x20,143,0, 0, 0), "") } });
      print $c "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: ".length($a)."\r\nConnection: close\r\n\r\n$a";
    }
    close($c);
  }
}

sub anfragen { my ($log) = @_; open(my $l, "<", $log) or return (); return map { decode_json($_) } <$l>; }

# Schritte nacheinander: [Name, Aktion, Bedingung]. Wartet hoechstens 12 s je Schritt.
sub ablauf {
  my ($pid, @schritte) = @_;
  my ($i, $ende) = (0, 0);
  my $t; $t = sub {
    my $s = $schritte[$i];
    if(!$s) { kill("KILL", $pid); waitpid($pid, 0); Test::More::done_testing(); exit(0); }
    if(!$ende) { $s->[1]->(); $ende = Time::HiRes::time() + 12; }
    my $ok = $s->[2]->();
    if($ok || Time::HiRes::time() > $ende) {
      Test::More::ok($ok, $s->[0]); $s->[3]->() if($s->[3]); $i++; $ende = 0;
    }
    main::InternalTimer(Time::HiRes::time() + 0.2, $t, 0);
  };
  $SIG{__DIE__} = undef;
  $t->();
}
1;
