##############################################
# 72_WFRAC.pm - Mitsubishi Heavy WLAN-Modul WF-RAC (App Smart M-Air)
# Lokale Steuerung per HTTPS, Port 51443, ohne Cloud.
# Protokoll und Temperaturtabellen: pywfrac / Mitsubishi-WF-RAC-Integration
# (MIT License, Copyright (c) 2022 jeatheak, (c) 2026 blues-sechseck)
#
# define <name> WFRAC <IP> [<Intervall in Sekunden, mind. 30>]
# set <name> on|off|mode|desired-temp|fan|swingUD|statusRequest
# attr <name> readonly 1  -> alle Schaltbefehle gesperrt
# attr <name> disable 1   -> keine Abfragen, keine Befehle
##############################################
package main;
use strict;
use warnings;
use HttpUtils;
use JSON;
use MIME::Base64;
use Time::HiRes qw(gettimeofday);

my @WFRAC_out = (
  -50.0,-50.0,-50.0,-50.0,-50.0,-48.9,-46.0,-44.0,-42.0,-41.0,-39.0,-38.0,-37.0,-36.0,-35.0,-34.0,
  -33.0,-32.0,-31.0,-30.0,-29.0,-28.5,-28.0,-27.0,-26.0,-25.5,-25.0,-24.0,-23.5,-23.0,-22.5,-22.0,
  -21.5,-21.0,-20.5,-20.0,-19.5,-19.0,-18.5,-18.0,-17.5,-17.0,-16.5,-16.0,-15.5,-15.0,-14.6,-14.3,
  -14.0,-13.5,-13.0,-12.6,-12.3,-12.0,-11.5,-11.0,-10.6,-10.3,-10.0,-9.6,-9.3,-9.0,-8.6,-8.3,
  -8.0,-7.6,-7.3,-7.0,-6.6,-6.3,-6.0,-5.6,-5.3,-5.0,-4.6,-4.3,-4.0,-3.7,-3.5,-3.2,
  -3.0,-2.6,-2.3,-2.0,-1.7,-1.5,-1.2,-1.0,-0.6,-0.3,0.0,0.2,0.5,0.7,1.0,1.3,
  1.6,2.0,2.2,2.5,2.7,3.0,3.2,3.5,3.7,4.0,4.2,4.5,4.7,5.0,5.2,5.5,
  5.7,6.0,6.2,6.5,6.7,7.0,7.2,7.5,7.7,8.0,8.2,8.5,8.7,9.0,9.2,9.5,
  9.7,10.0,10.2,10.5,10.7,11.0,11.2,11.5,11.7,12.0,12.2,12.5,12.7,13.0,13.2,13.5,
  13.7,14.0,14.2,14.4,14.6,14.8,15.0,15.2,15.5,15.7,16.0,16.2,16.5,16.7,17.0,17.2,
  17.5,17.7,18.0,18.2,18.5,18.7,19.0,19.2,19.4,19.6,19.8,20.0,20.2,20.5,20.7,21.0,
  21.2,21.5,21.7,22.0,22.2,22.5,22.7,23.0,23.2,23.5,23.7,24.0,24.2,24.5,24.7,25.0,
  25.2,25.5,25.7,26.0,26.2,26.5,26.7,27.0,27.2,27.5,27.7,28.0,28.2,28.5,28.7,29.0,
  29.2,29.5,29.7,30.0,30.2,30.5,30.7,31.0,31.3,31.6,32.0,32.2,32.5,32.7,33.0,33.2,
  33.5,33.7,34.0,34.3,34.6,35.0,35.2,35.5,35.7,36.0,36.3,36.6,37.0,37.2,37.5,37.7,
  38.0,38.3,38.6,39.0,39.3,39.6,40.0,40.3,40.6,41.0,41.3,41.6,42.0,42.3,42.6,43.0,
);
my @WFRAC_in = (
  -30.0,-30.0,-30.0,-30.0,-30.0,-30.0,-30.0,-30.0,-30.0,-30.0,-30.0,-30.0,-30.0,-30.0,-30.0,-30.0,
  -29.0,-28.0,-27.0,-26.0,-25.0,-24.0,-23.0,-22.5,-22.0,-21.0,-20.0,-19.5,-19.0,-18.0,-17.5,-17.0,
  -16.5,-16.0,-15.0,-14.5,-14.0,-13.5,-13.0,-12.5,-12.0,-11.5,-11.0,-10.5,-10.0,-9.5,-9.0,-8.6,
  -8.3,-8.0,-7.5,-7.0,-6.5,-6.0,-5.6,-5.3,-5.0,-4.5,-4.0,-3.6,-3.3,-3.0,-2.6,-2.3,
  -2.0,-1.6,-1.3,-1.0,-0.5,0.0,0.3,0.6,1.0,1.3,1.6,2.0,2.3,2.6,3.0,3.2,
  3.5,3.7,4.0,4.3,4.6,5.0,5.3,5.6,6.0,6.3,6.6,7.0,7.2,7.5,7.7,8.0,
  8.3,8.6,9.0,9.2,9.5,9.7,10.0,10.3,10.6,11.0,11.2,11.5,11.7,12.0,12.3,12.6,
  13.0,13.2,13.5,13.7,14.0,14.2,14.5,14.7,15.0,15.3,15.6,16.0,16.2,16.5,16.7,17.0,
  17.2,17.5,17.7,18.0,18.2,18.5,18.7,19.0,19.2,19.5,19.7,20.0,20.2,20.5,20.7,21.0,
  21.2,21.5,21.7,22.0,22.2,22.5,22.7,23.0,23.2,23.5,23.7,24.0,24.2,24.5,24.7,25.0,
  25.2,25.5,25.7,26.0,26.2,26.5,26.7,27.0,27.2,27.5,27.7,28.0,28.2,28.5,28.7,29.0,
  29.2,29.5,29.7,30.0,30.2,30.5,30.7,31.0,31.3,31.6,32.0,32.2,32.5,32.7,33.0,33.2,
  33.5,33.7,34.0,34.2,34.5,34.7,35.0,35.3,35.6,36.0,36.2,36.5,36.7,37.0,37.2,37.5,
  37.7,38.0,38.3,38.6,39.0,39.2,39.5,39.7,40.0,40.3,40.6,41.0,41.2,41.5,41.7,42.0,
  42.3,42.6,43.0,43.2,43.5,43.7,44.0,44.3,44.6,45.0,45.3,45.6,46.0,46.2,46.5,46.7,
  47.0,47.3,47.6,48.0,48.3,48.6,49.0,49.3,49.6,50.0,50.3,50.6,51.0,51.3,51.6,52.0,
);
my %WFRAC_mode = (0x00=>"auto", 0x04=>"dry", 0x08=>"cool", 0x0C=>"fan", 0x10=>"heat");
my %WFRAC_fan  = (7=>"auto", 0=>"1", 1=>"2", 2=>"3", 6=>"4");
my %WFRAC_modeR = reverse %WFRAC_mode;
my %WFRAC_fanR  = reverse %WFRAC_fan;

sub WFRAC_Initialize {
  my ($hash) = @_;
  $hash->{DefFn}    = "WFRAC_Define";
  $hash->{UndefFn}  = "WFRAC_Undef";
  $hash->{SetFn}    = "WFRAC_Set";
  $hash->{AttrFn}   = "WFRAC_Attr";
  $hash->{NotifyFn} = "WFRAC_Notify";
  $hash->{AttrList} = "disable:0,1 readonly:0,1 $readingFnAttributes";
}

sub WFRAC_Define {
  my ($hash, $def) = @_;
  my @a = split(/\s+/, $def);
  return "Usage: define <name> WFRAC <IP> [Intervall]" if(@a < 3 || @a > 4);
  return "Ungueltige Adresse" if($a[2] !~ m/^[\w.\-]+$/);
  my $iv = $a[3] // 120;
  return "Intervall muss eine Zahl ab 30 sein" if($iv !~ m/^\d+$/ || $iv < 30);
  $hash->{HOST} = $a[2];
  $hash->{INTERVAL} = $iv;
  $hash->{NOTIFYDEV} = "global";
  $hash->{helper}{queue} = [];
  $hash->{helper}{fails} = 0;
  RemoveInternalTimer($hash);
  # versetzter Start, damit mehrere Geraete nicht gleichzeitig fragen
  InternalTimer(gettimeofday() + 3 + rand(10), "WFRAC_Poll", $hash);
  return undef;
}

sub WFRAC_Undef {
  my ($hash) = @_;
  RemoveInternalTimer($hash);
  HttpUtils_Close($hash->{helper}{http}) if($hash->{helper}{http});
  return undef;
}

sub WFRAC_Notify { return undef; }

sub WFRAC_Attr {
  my ($cmd, $name, $attr, $val) = @_;
  my $hash = $defs{$name};
  if($attr eq "disable") {
    RemoveInternalTimer($hash, "WFRAC_Poll");
    if($cmd eq "set" && $val) {
      $hash->{helper}{queue} = [];
      readingsSingleUpdate($hash, "state", "disabled", 1);
    } else {
      InternalTimer(gettimeofday() + 2, "WFRAC_Poll", $hash);
    }
  }
  return undef;
}

sub WFRAC_Poll {
  my ($hash) = @_;
  RemoveInternalTimer($hash, "WFRAC_Poll");
  return if(IsDisabled($hash->{NAME}));
  InternalTimer(gettimeofday() + $hash->{INTERVAL}, "WFRAC_Poll", $hash);
  WFRAC_Enqueue($hash, { cmd => "getAirconStat" })
    if(!grep { $_->{cmd} eq "getAirconStat" } @{$hash->{helper}{queue}});
}

sub WFRAC_Set {
  my ($hash, $name, $cmd, @a) = @_;
  my $list = "statusRequest:noArg";
  $list = "on:noArg off:noArg mode:auto,cool,heat,dry,fan "
        . "desired-temp:slider,18,0.5,30,1 fan:auto,1,2,3,4 swingUD:on,1,2,3,4 $list"
    if(!AttrVal($name, "readonly", 0));
  return "Unknown argument, choose one of $list" if(!defined($cmd) || $cmd eq "?");
  return undef if(IsDisabled($name));

  if($cmd eq "statusRequest") { WFRAC_Poll($hash); return undef; }
  return "Unknown argument $cmd, choose one of $list" if($cmd !~ m/^(on|off|mode|desired-temp|fan|swingUD)$/);
  return "$name steht auf readonly" if(AttrVal($name, "readonly", 0));

  my %w;
  if($cmd eq "on")     { $w{power} = 1; }
  elsif($cmd eq "off") { $w{power} = 0; }
  else {
    my $v = $a[0] // "";
    if($cmd eq "mode") {
      return "mode: auto, cool, heat, dry, fan" if(!defined($WFRAC_modeR{$v}));
      $w{mode} = $v;
    } elsif($cmd eq "desired-temp") {
      return "desired-temp: 18 bis 30" if($v !~ m/^\d+(\.\d+)?$/ || $v < 18 || $v > 30);
      $w{temp} = int($v * 2 + 0.5) / 2;
    } elsif($cmd eq "fan") {
      return "fan: auto, 1, 2, 3, 4" if(!defined($WFRAC_fanR{$v}));
      $w{fan} = $v;
    } else {
      return "swingUD: on, 1, 2, 3, 4" if($v !~ m/^(on|[1-4])$/);
      $w{ud} = $v;
    }
  }
  # Mehrere Befehle kurz hintereinander werden zu einem zusammengefasst
  %{$hash->{helper}{want}} = (%{$hash->{helper}{want} // {}}, %w);
  RemoveInternalTimer($hash, "WFRAC_StartWrite");
  InternalTimer(gettimeofday() + 1.3, "WFRAC_StartWrite", $hash);
  return undef;
}

# Schreiben heisst immer: frisch lesen, Wunsch einsetzen, ganzen Block senden
sub WFRAC_StartWrite {
  my ($hash) = @_;
  my $want = delete $hash->{helper}{want};
  return if(!$want || !%$want);
  WFRAC_Enqueue($hash, { cmd => "getAirconStat", want => $want, try => 1 }, 1);
}

sub WFRAC_Enqueue {
  my ($hash, $job, $front) = @_;
  if($front) { unshift @{$hash->{helper}{queue}}, $job; }
  else       { push    @{$hash->{helper}{queue}}, $job; }
  WFRAC_Next($hash);
}

# Das Modul vertraegt nur eine Verbindung gleichzeitig, dazwischen >= 1 s
sub WFRAC_Next {
  my ($hash) = @_;
  RemoveInternalTimer($hash, "WFRAC_Next");
  return if($hash->{helper}{busy} || !@{$hash->{helper}{queue}});
  my $wait = ($hash->{helper}{last} // 0) + 1.5 - gettimeofday();
  if($wait > 0) {
    InternalTimer(gettimeofday() + $wait, "WFRAC_Next", $hash);
    return;
  }
  my $job = shift @{$hash->{helper}{queue}};
  my $mac = $hash->{MAC} // "";
  my %body = (
    apiVer     => "1.0",
    command    => $job->{cmd},
    deviceId   => "fhem",
    operatorId => "fhem",
    timestamp  => int(time()),
    contents   => { airconId => ($mac || "x") },
  );
  if($job->{cmd} eq "setAirconStat") {
    # Schreibformat ab Firmware 033/222: Konto = MAC des Geraets
    $body{apiVer}     = "2.0";
    $body{operatorId} = $mac;
    $body{opemode}    = 0;
    $body{contents}{airconStat} = $job->{blob};
  }
  $hash->{helper}{busy} = 1;
  my $param = {
    url      => "https://$hash->{HOST}:51443/beaver/command/$job->{cmd}",
    timeout  => 20,
    method   => "POST",
    header   => "Content-Type: application/json",
    data     => encode_json(\%body),
    sslargs  => { SSL_verify_mode => 0 },
    loglevel => 5,
    hash     => $hash,
    job      => $job,
    callback => \&WFRAC_Answer,
  };
  $hash->{helper}{http} = $param;
  HttpUtils_NonblockingGet($param);
}

sub WFRAC_Answer {
  my ($param, $err, $data) = @_;
  my $hash = $param->{hash};
  my $name = $hash->{NAME};
  my $job  = $param->{job};
  return if(!$name || !$defs{$name} || $defs{$name} != $hash);
  $hash->{helper}{busy} = 0;
  $hash->{helper}{last} = gettimeofday();
  delete $hash->{helper}{http};

  my $r = $err ? undef : eval { decode_json($data // "") };
  my $c = ref($r) eq "HASH" && ref($r->{contents}) eq "HASH" ? $r->{contents} : undef;
  my $code = ref($r) eq "HASH" && defined($r->{result}) ? $r->{result} : "?";
  my $st = $c ? WFRAC_Decode($c->{airconStat}) : undef;

  if($job->{cmd} eq "setAirconStat" && (!$st || $code ne "0")) {
    Log3 $name, 3, "WFRAC $name: Befehl nicht angenommen (result $code) ".($err // "");
    readingsSingleUpdate($hash, "lastError", "Befehl abgelehnt, result $code", 1)
      if(!WFRAC_Retry($hash, $job));
    WFRAC_Next($hash);
    return;
  }

  if(!$st) {
    my $n = ++$hash->{helper}{fails};
    Log3 $name, 4, "WFRAC $name: keine Antwort ($n) ".($err || "result $code");
    readingsSingleUpdate($hash, "lastError", "Befehl nicht gesendet, keine Antwort", 1)
      if($job->{want} && !WFRAC_Retry($hash, $job));
    # Das Modul startet stuendlich kurz neu, erst drei Ausfaelle zaehlen
    if($n == 3) {
      readingsBeginUpdate($hash);
      readingsBulkUpdate($hash, "presence", "absent");
      readingsBulkUpdate($hash, "state", "absent");
      readingsEndUpdate($hash, 1);
    }
    WFRAC_Next($hash);
    return;
  }

  $hash->{helper}{fails} = 0;
  WFRAC_Update($hash, $c, $st);

  if($job->{want}) {
    if($job->{cmd} eq "getAirconStat") {
      if(!$hash->{MAC}) {
        readingsSingleUpdate($hash, "lastError", "MAC unbekannt, Befehl nicht gesendet", 1);
      } elsif(!IsDisabled($name) && !AttrVal($name, "readonly", 0)) {
        my $blob = WFRAC_Encode($st, $job->{want});
        unshift @{$hash->{helper}{queue}},
          { cmd => "setAirconStat", blob => $blob, want => $job->{want}, try => $job->{try} };
      }
    } else {
      Log3 $name, 4, "WFRAC $name: Befehl angenommen";
      readingsSingleUpdate($hash, "lastError", "none", 1) if(ReadingsVal($name, "lastError", "none") ne "none");
      RemoveInternalTimer($hash, "WFRAC_Poll");
      InternalTimer(gettimeofday() + 5, "WFRAC_Poll", $hash);
    }
  }
  WFRAC_Next($hash);
}

# Befehl bis zu dreimal versuchen. Ein neuerer Wunsch hat Vorrang und
# uebernimmt nur die Werte, die er nicht selbst setzt.
sub WFRAC_Retry {
  my ($hash, $job) = @_;
  return 0 if(IsDisabled($hash->{NAME}) || $job->{try} >= 3);
  my ($later) = grep { $_->{want} } @{$hash->{helper}{queue}};
  if($later) {
    $later->{want} = { %{$job->{want}}, %{$later->{want}} };
  } elsif($hash->{helper}{want}) {
    $hash->{helper}{want} = { %{$job->{want}}, %{$hash->{helper}{want}} };
  } else {
    unshift @{$hash->{helper}{queue}},
      { cmd => "getAirconStat", want => $job->{want}, try => $job->{try} + 1 };
  }
  return 1;
}

sub WFRAC_Update {
  my ($hash, $c, $st) = @_;
  # remoteList enthaelt ab 033/222 die MAC des Geraets
  if(ref($c->{remoteList}) eq "ARRAY") {
    for my $m (@{$c->{remoteList}}) {
      if(defined($m) && $m =~ m/^[0-9a-f]{12}$/) { $hash->{MAC} = $m; last; }
    }
  }
  my %r = (
    power => $st->{power} ? "on" : "off",
    mode  => $st->{mode},
    "desired-temp" => sprintf("%.1f", $st->{temp}),
    fan   => $st->{fan},
    swingUD => $st->{ud},
    compressor => $st->{compressor} ? "on" : "off",
    defrost => $st->{defrost} ? "on" : "off",
    error => $st->{error},
    presence => "present",
    firmware => join("/", $c->{wireless}{firmVer} // "?", ref($c->{mcu}) ? $c->{mcu}{firmVer} // "?" : "?"),
  );
  $r{temperature}   = sprintf("%.1f", $st->{intemp})  if(defined $st->{intemp});
  $r{outdoorTemp}   = sprintf("%.1f", $st->{outtemp}) if(defined $st->{outtemp});
  $r{energyRun}     = $st->{energy} if(defined $st->{energy});
  $r{state} = $st->{power} ? $st->{mode} : "off";
  # Fuer Homebridge: was das Geraet gerade wirklich tut
  $r{hvacAction} = !$st->{power} ? "off"
    : !$st->{compressor} || $st->{defrost} || $st->{mode} eq "fan" ? "idle"
    : $st->{mode} eq "heat" ? "heating"
    : $st->{mode} eq "auto" && defined($st->{intemp}) && $st->{intemp} < $st->{temp} ? "heating"
    : "cooling";
  readingsBeginUpdate($hash);
  readingsBulkUpdateIfChanged($hash, $_, $r{$_}) for(sort keys %r);
  readingsEndUpdate($hash, 1);
  $hash->{LAST_OK} = TimeNow();
}

sub WFRAC_Decode {
  my ($b64) = @_;
  return undef if(!defined($b64) || ref($b64));
  my @d = unpack("C*", decode_base64($b64));
  return undef if(@d < 42);
  my $o = $d[18] * 4 + 21;
  return undef if(@d < $o + 21);
  my @s = @d[$o .. $o + 17];
  my $n = $d[$o + 18];
  return undef if(@d < $o + 19 + $n * 4 + 2);
  my %st = (raw => \@s,
    power => ($s[2] & 3) == 1 ? 1 : 0,
    mode  => $WFRAC_mode{$s[2] & 0x3C} // "unknown",
    fan   => $WFRAC_fan{$s[3] & 0x0F} // "unknown",
    ud    => ($s[2] & 0xC0) == 0x40 ? "on" : (($s[3] & 0xF0) >> 4) + 1,
    lr    => ($s[12] & 3) == 1 ? 0 : ($s[11] & 31) + 1,
    entrust => ($s[12] & 12) == 4 ? 1 : 0,
    judge => ($s[8] & 8) ? 0 : 1,
    temp  => $s[4] / 2,
    compressor => ($s[9] & 2) ? 1 : 0,
    defrost    => ($s[9] & 1) ? 1 : 0,
    model => $s[0] & 127,
    vacant => $s[10] & 1,
    clean  => $s[15] & 1,
  );
  my $e = $s[6] & 127;
  $st{error} = ($s[6] & 128) ? sprintf("M%02d", $e) : $e ? "E$e" : "00";
  for my $i (0 .. $n - 1) {
    my ($t, $a, $b, $c) = @d[$o + 19 + $i * 4 .. $o + 22 + $i * 4];
    if($t == 0x80 && $a == 0x10)    { $st{outtemp} = $WFRAC_out[$b]; }
    elsif($t == 0x80 && $a == 0x20) { $st{intemp}  = $WFRAC_in[$b]; }
    elsif($t == 0x94 && $a == 0x10) { $st{energy}  = ($c * 256 + $b) * 0.25; }
  }
  return \%st;
}

sub WFRAC_Crc {
  my $crc = 0xFFFF;
  for my $b (@_) {
    $crc ^= $b << 8;
    for(1 .. 8) { $crc = $crc & 0x8000 ? (($crc << 1) ^ 0x1021) & 0xFFFF : ($crc << 1) & 0xFFFF; }
  }
  return ($crc & 255, $crc >> 8);
}

# Baut den Befehl wie die Hersteller-App: voller Zustand, nur Wunsch geaendert
sub WFRAC_Encode {
  my ($st, $w) = @_;
  my %n = (%$st, %$w);
  $n{fan}  = "auto" if(!defined($WFRAC_fanR{$n{fan}}));
  $n{mode} = "auto" if(!defined($WFRAC_modeR{$n{mode}}));
  $n{ud}   = 1      if($n{ud} !~ m/^(on|[1-4])$/);
  $n{lr}   = 0      if($n{lr} > 7);
  my $grp = $n{model} == 1 ? 1 : ($n{model} =~ m/^(2|3|4|6)$/) ? 2 : 0;
  my $m = $WFRAC_modeR{$n{mode}};
  my $f = $WFRAC_fanR{$n{fan}};
  my $t = int($n{temp} * 2);

  my @c = (0) x 18; my @r = (0) x 18;
  $c[5] = $r[5] = 255;
  $c[2] = ($n{power} ? 3 : 2) | 0x20 | $m;
  $r[2] = ($n{power} ? 1 : 0) | $m;
  $c[3] = 8 | $f;
  $r[3] = $f;
  if($n{ud} eq "on") { $c[2] |= 0xC0; $c[3] |= 0x80; $r[2] |= 0x40; }
  else { $c[2] |= 0x80; $c[3] |= 0x80 | (($n{ud} - 1) << 4); $r[3] |= ($n{ud} - 1) << 4; }
  $c[4] = $t | 0x80; $r[4] = $t;
  if($n{lr} == 0) { $c[12] |= 3; $c[11] |= 16; $r[12] |= 1; }
  else { $c[12] |= 2; $c[11] |= 16 + $n{lr} - 1; $r[11] |= $n{lr} - 1; }
  $c[12] |= $n{entrust} ? 12 : 8;
  $r[12] |= 4 if($n{entrust});
  if(!$n{judge}) { $c[8] |= 8; $r[8] |= 8; }
  $r[0] = $n{model};
  if($grp == 1) { $c[10] |= $n{vacant}; $r[10] |= $n{vacant}; }
  if($grp) { my $sc = $n{clean} ? 144 : 128; $c[12] |= $sc; $r[12] |= $sc; }

  my @tail = (1, 255, 255, 255, 255);
  @c = (@c, @tail); push @c, WFRAC_Crc(@c);
  @r = (@r, @tail); push @r, WFRAC_Crc(@r);
  return encode_base64(pack("C*", @c, @r), "");
}

1;

=pod
=item device
=item summary Mitsubishi Heavy air conditioners with WF-RAC module (local)
=item summary_DE Mitsubishi-Heavy-Klimageraete mit WF-RAC-Modul (lokal)
=begin html

<a id="WFRAC"></a><h3>WFRAC</h3>
<ul>Local control of Mitsubishi Heavy air conditioners with WF-RAC module.<br>
<code>define &lt;name&gt; WFRAC &lt;IP&gt; [&lt;interval&gt;]</code></ul>

=end html
=begin html_DE

<a id="WFRAC"></a><h3>WFRAC</h3>
<ul>Lokale Steuerung von Mitsubishi-Heavy-Klimager&auml;ten mit WF-RAC-Modul (Firmware 033/222).<br>
<code>define &lt;name&gt; WFRAC &lt;IP&gt; [&lt;Intervall&gt;]</code><br>
Attribut <code>readonly</code> sperrt alle Schaltbefehle.</ul>

=end html_DE
=cut
