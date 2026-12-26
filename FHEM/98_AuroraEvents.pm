##############################################################################
# $Id: 98_AuroraEvents.pm 0.1 2026-12-17 $
#
# 98_AuroraEvents.pm
#
# Ergänzung zu 31_Aurora.pm: hält eine dauerhafte Verbindung zum
# Event-Stream (Server-Sent Events) der Nanoleaf-OpenAPI und meldet
# Änderungen (an/aus, Helligkeit, Farbe, Effekt) sofort als Readings
# und Events – auch wenn per Taste am Gerät oder per App geschaltet wird.
#
# define <name> AuroraEvents <AuroraDevice>
#
# IP und Token werden vom angegebenen Aurora-Device übernommen.
#
##############################################################################

package main;

use strict;
use warnings;

use JSON;
use DevIo;
use HttpUtils;

my $AuroraEvents_port = 16021;

sub
AuroraEvents_Initialize($)
{
  my ($hash) = @_;

  $hash->{DefFn}    = "AuroraEvents_Define";
  $hash->{UndefFn}  = "AuroraEvents_Undefine";
  $hash->{NotifyFn} = "AuroraEvents_Notify";
  $hash->{SetFn}    = "AuroraEvents_Set";
  $hash->{AttrFn}   = "AuroraEvents_Attr";
  $hash->{ReadFn}   = "AuroraEvents_Read";
  $hash->{ReadyFn}  = "AuroraEvents_Ready";

  $hash->{AttrList} = "disable:1,0 "
                    . "startEffect "
                    . "updateDevice:1,0 "
                    . "watchdog "
                    . $readingFnAttributes;
}

##############################################################################
# Define / Undefine / Notify / Attr
##############################################################################

sub
AuroraEvents_Define($$)
{
  my ($hash, $def) = @_;
  my @a = split("[ \t]+", $def);

  return "Usage: define <name> AuroraEvents <AuroraDevice>" if( @a != 3 );

  my $name = $a[0];
  $hash->{AURORA}        = $a[2];
  $hash->{NOTIFYDEV}     = "global";
  $hash->{nextOpenDelay} = 10;   # DevIo: Wiederverbindung nach 10 s
  $hash->{devioLoglevel} = 4;    # "reappeared" nicht mit Level 1 loggen

  AuroraEvents_Disconnect($hash);
  AuroraEvents_Connect($hash) if( $init_done && !IsDisabled($name) );

  return undef;
}

sub
AuroraEvents_Undefine($$)
{
  my ($hash, $arg) = @_;
  AuroraEvents_Disconnect($hash);
  return undef;
}

sub
AuroraEvents_Notify($$)
{
  my ($hash, $dev) = @_;
  return if( $dev->{NAME} ne "global" );
  return if( !grep(m/^INITIALIZED|REREADCFG$/, @{$dev->{CHANGED}}) );

  AuroraEvents_Connect($hash) if( !IsDisabled($hash->{NAME}) );
  return undef;
}

sub
AuroraEvents_Attr($$$$)
{
  my ($cmd, $name, $attrName, $attrVal) = @_;
  my $hash = $defs{$name};

  if( $attrName eq "disable" ) {
    if( $cmd eq "set" && $attrVal ) {
      AuroraEvents_Disconnect($hash);
      readingsSingleUpdate($hash, "state", "disabled", 1);
    } elsif( $init_done ) {
      InternalTimer(gettimeofday()+1, "AuroraEvents_Connect", $hash, 0);
    }
  }
  elsif( $attrName eq "watchdog" && $cmd eq "set" ) {
    return "watchdog must be 0 or a number of seconds >= 30"
      if( $attrVal !~ m/^\d+$/ || ($attrVal != 0 && $attrVal < 30) );
  }

  return undef;
}

sub
AuroraEvents_Set($@)
{
  my ($hash, $name, $cmd, @args) = @_;

  if( $cmd eq "reconnect" ) {
    AuroraEvents_Disconnect($hash);
    AuroraEvents_Connect($hash);
    return undef;
  }
  if( $cmd eq "effect" ) {
    return "usage: set $name effect <name>" if( !@args );
    AuroraEvents_SelectEffect($hash, join(" ", @args));
    return undef;
  }

  return "Unknown argument $cmd, choose one of reconnect:noArg effect";
}

##############################################################################
# Verbindung
##############################################################################

sub
AuroraEvents_Target($)
{
  my ($hash) = @_;
  my $adev = $defs{$hash->{AURORA}};
  return (undef, undef, "Aurora device $hash->{AURORA} not found") if( !$adev );
  my $ip    = $adev->{IP};
  my $token = AttrVal($hash->{AURORA}, "token", undef);
  return (undef, undef, "no IP in $hash->{AURORA}")        if( !$ip );
  return (undef, undef, "no token in $hash->{AURORA}")     if( !$token );
  return ($ip, $token, undef);
}

sub
AuroraEvents_Connect($)
{
  my ($hash) = @_;
  my $name = $hash->{NAME};
  return undef if( IsDisabled($name) );

  my ($ip, $token, $err) = AuroraEvents_Target($hash);
  if( $err ) {
    Log3 $name, 2, "$name: $err";
    readingsSingleUpdate($hash, "state", "error: $err", 1);
    return undef;
  }

  DevIo_CloseDev($hash) if( $hash->{FD} );
  $hash->{DeviceName} = "$ip:$AuroraEvents_port";
  DevIo_OpenDev($hash, 0, "AuroraEvents_Init", "AuroraEvents_ConnectCb");

  AuroraEvents_StartWatchdog($hash);
  return undef;
}

sub
AuroraEvents_ConnectCb($$)
{
  my ($hash, $err) = @_;
  Log3 $hash->{NAME}, 3, "$hash->{NAME}: connect failed: $err" if( $err );
  return undef;
}

sub
AuroraEvents_Disconnect($)
{
  my ($hash) = @_;
  RemoveInternalTimer($hash);
  DevIo_CloseDev($hash) if( $hash->{DeviceName} );
  delete $hash->{helper}{buf};
  delete $hash->{helper}{headerDone};
  delete $hash->{helper}{chunked};
  delete $hash->{helper}{chunkbuf};
  return undef;
}

# wird von DevIo nach erfolgreichem TCP-Connect aufgerufen
sub
AuroraEvents_Init($)
{
  my ($hash) = @_;
  my ($ip, $token, $err) = AuroraEvents_Target($hash);
  return $err if( $err );

  $hash->{helper}{buf}        = "";
  $hash->{helper}{chunkbuf}   = "";
  $hash->{helper}{headerDone} = 0;
  $hash->{helper}{chunked}    = 0;

  my $req = "GET /api/v1/$token/events?id=1,2,3 HTTP/1.1\r\n"
          . "Host: $ip:$AuroraEvents_port\r\n"
          . "Accept: text/event-stream\r\n"
          . "Connection: keep-alive\r\n\r\n";
  DevIo_SimpleWrite($hash, $req, 2);

  readingsSingleUpdate($hash, "state", "connected", 1);
  Log3 $hash->{NAME}, 4, "$hash->{NAME}: event stream requested";

  # Zustand einmal abgleichen: Änderungen während einer Unterbrechung nachholen
  RemoveInternalTimer($hash, "AuroraEvents_Sync");
  InternalTimer(gettimeofday() + 1, "AuroraEvents_Sync", $hash, 0);
  return undef;
}

# DevIo ruft das auf, solange die Verbindung getrennt ist
sub
AuroraEvents_Ready($)
{
  my ($hash) = @_;
  return undef if( IsDisabled($hash->{NAME}) );
  return DevIo_OpenDev($hash, 1, "AuroraEvents_Init", "AuroraEvents_ConnectCb")
    if( ReadingsVal($hash->{NAME}, "state", "") eq "disconnected" );
  return undef;
}

##############################################################################
# Daten lesen: HTTP-Header, optional chunked, dann Server-Sent Events
##############################################################################

sub
AuroraEvents_Read($)
{
  my ($hash) = @_;
  my $name = $hash->{NAME};

  my $data = DevIo_SimpleRead($hash);
  return if( !defined($data) );   # DevIo hat bei Verbindungsende bereits disconnected

  $hash->{helper}{lastRead} = gettimeofday();

  if( !$hash->{helper}{headerDone} ) {
    $hash->{helper}{chunkbuf} .= $data;
    my $pos = index($hash->{helper}{chunkbuf}, "\r\n\r\n");
    return if( $pos < 0 );
    my $head = substr($hash->{helper}{chunkbuf}, 0, $pos);
    $data    = substr($hash->{helper}{chunkbuf}, $pos + 4);
    $hash->{helper}{chunkbuf} = "";

    my ($status) = $head =~ m/^HTTP\/\d\.\d\s+(\d+)/;
    if( !$status || $status != 200 ) {
      $status //= "?";
      Log3 $name, 2, "$name: event stream refused (HTTP $status)";
      readingsSingleUpdate($hash, "state", "error: HTTP $status", 1);
      DevIo_Disconnected($hash);
      return;
    }
    $hash->{helper}{chunked}    = ($head =~ m/Transfer-Encoding:\s*chunked/i) ? 1 : 0;
    $hash->{helper}{headerDone} = 1;
    Log3 $name, 4, "$name: event stream open (chunked=$hash->{helper}{chunked})";
  }

  if( $hash->{helper}{chunked} ) {
    $hash->{helper}{chunkbuf} .= $data;
    $data = "";
    while( $hash->{helper}{chunkbuf} =~ m/^([0-9a-fA-F]+)[^\r\n]*\r\n/ ) {
      my $len  = hex($1);
      my $hlen = length($&);
      last if( length($hash->{helper}{chunkbuf}) < $hlen + $len + 2 );
      $data .= substr($hash->{helper}{chunkbuf}, $hlen, $len);
      substr($hash->{helper}{chunkbuf}, 0, $hlen + $len + 2) = "";
      if( $len == 0 ) {                     # Server beendet den Stream
        DevIo_Disconnected($hash);
        return;
      }
    }
  }

  $hash->{helper}{buf} .= $data;
  $hash->{helper}{buf} =~ s/\r\n/\n/g;

  while( $hash->{helper}{buf} =~ s/^(.*?)\n\n//s ) {
    my $block = $1;
    my ($id, $payload);
    foreach my $line ( split("\n", $block) ) {
      $id       = $1 if( $line =~ m/^id:\s*(\d+)/ );
      $payload .= $1 if( $line =~ m/^data:\s?(.*)$/ );
    }
    AuroraEvents_Dispatch($hash, $id, $payload) if( defined($id) && defined($payload) );
  }
  return undef;
}

sub
AuroraEvents_Dispatch($$$)
{
  my ($hash, $id, $payload) = @_;
  my $name = $hash->{NAME};

  my $json = eval { JSON->new->utf8(0)->decode($payload) };
  if( $@ || ref($json) ne "HASH" ) {
    Log3 $name, 3, "$name: invalid event data: $payload";
    return;
  }
  Log3 $name, 5, "$name: event id=$id $payload";

  my $switchedOn = 0;

  readingsBeginUpdate($hash);
  foreach my $ev ( @{$json->{events} // []} ) {
    my $attr = $ev->{attr} // -1;
    my $val  = $ev->{value};

    if( $id == 1 ) {                                         # state
      if( $attr == 1 ) {
        my $on = ($val && $val ne "false") ? "on" : "off";
        $switchedOn = 1 if( $on eq "on" && ReadingsVal($name, "power", "") ne "on" );
        readingsBulkUpdate($hash, "power", $on);
      }
      elsif( $attr == 2 ) { readingsBulkUpdate($hash, "brightness", $val); }
      elsif( $attr == 3 ) { readingsBulkUpdate($hash, "hue",        $val); }
      elsif( $attr == 4 ) { readingsBulkUpdate($hash, "sat",        $val); }
      elsif( $attr == 5 ) { readingsBulkUpdate($hash, "ct",         $val); }
      elsif( $attr == 6 ) { readingsBulkUpdate($hash, "colorMode",  $val); }
    }
    elsif( $id == 2 ) {                                      # layout
      readingsBulkUpdate($hash, "orientation", $val) if( $attr == 2 );
      readingsBulkUpdate($hash, "layoutChanged", 1)  if( $attr == 1 );
    }
    elsif( $id == 3 ) {                                      # effects
      readingsBulkUpdate($hash, "effect", $val) if( $attr == 1 );
    }
  }
  readingsEndUpdate($hash, 1);

  if( $switchedOn ) {
    my $eff = AttrVal($name, "startEffect", "");
    AuroraEvents_SelectEffect($hash, $eff) if( $eff ne "" );
  }

  # Aurora-Device sofort aktualisieren (statt bis zur nächsten Abfrage zu warten)
  if( AttrVal($name, "updateDevice", 1) && $defs{$hash->{AURORA}} ) {
    RemoveInternalTimer("$name:update");
    InternalTimer(gettimeofday() + 0.7, "AuroraEvents_UpdateDevice", "$name:update", 0);
  }
  return undef;
}

sub
AuroraEvents_UpdateDevice($)
{
  my ($arg) = @_;
  my ($name) = split(":", $arg);
  my $hash = $defs{$name};
  return if( !$hash || !$defs{$hash->{AURORA}} );
  CommandSet(undef, "$hash->{AURORA} statusRequest");
}

##############################################################################
# Effekt wählen
##############################################################################

sub
AuroraEvents_SelectEffect($$)
{
  my ($hash, $effect) = @_;
  my $name = $hash->{NAME};
  my ($ip, $token, $err) = AuroraEvents_Target($hash);
  return Log3($name, 2, "$name: $err") if( $err );

  Log3 $name, 4, "$name: selecting effect '$effect'";
  HttpUtils_NonblockingGet({
    url      => "http://$ip:$AuroraEvents_port/api/v1/$token/effects",
    method   => "PUT",
    data     => JSON->new->utf8(1)->encode({ select => $effect }),
    header   => "Content-Type: application/json",
    timeout  => 5,
    hash     => $hash,
    effect   => $effect,
    callback => sub {
      my ($param, $err, $data) = @_;
      my $code = $param->{code} // 0;
      if( $err || ($code != 200 && $code != 204) ) {
        Log3 $name, 2, "$name: select effect '$param->{effect}' failed: "
                     . ($err || "HTTP $code");
      } else {
        Log3 $name, 4, "$name: effect '$param->{effect}' selected";
      }
    },
  });
  return undef;
}

##############################################################################
# Watchdog: prüft regelmäßig per HTTP, ob der Aurora erreichbar ist, und
# baut die Event-Verbindung neu auf, falls sie unbemerkt abgerissen ist.
##############################################################################

sub
AuroraEvents_StartWatchdog($)
{
  my ($hash) = @_;
  my $iv = AttrVal($hash->{NAME}, "watchdog", 300);
  RemoveInternalTimer($hash, "AuroraEvents_Watchdog");
  InternalTimer(gettimeofday() + $iv, "AuroraEvents_Watchdog", $hash, 0) if( $iv );
}

sub
AuroraEvents_Watchdog($)
{
  my ($hash) = @_;
  return if( IsDisabled($hash->{NAME}) );
  AuroraEvents_StartWatchdog($hash);
  AuroraEvents_CheckState($hash, 1);
}

sub
AuroraEvents_Sync($)
{
  my ($hash) = @_;
  AuroraEvents_CheckState($hash, 0);
}

# fragt an/aus und Effekt per HTTP ab; $watchdog=1: bei Problemen neu verbinden
sub
AuroraEvents_CheckState($$)
{
  my ($hash, $watchdog) = @_;
  my $name = $hash->{NAME};
  my ($ip, $token, $err) = AuroraEvents_Target($hash);
  return if( $err );

  HttpUtils_NonblockingGet({
    url      => "http://$ip:$AuroraEvents_port/api/v1/$token/",
    timeout  => 5,
    hash     => $hash,
    callback => sub {
      my ($param, $err, $data) = @_;
      my $code  = $param->{code} // 0;
      my $state = ReadingsVal($name, "state", "");
      if( $err || $code != 200 ) {
        Log3 $name, 3, "$name: Aurora not reachable (" . ($err || "HTTP $code") . ")";
        DevIo_Disconnected($hash) if( $watchdog && $state eq "connected" );
        return;
      }
      if( $watchdog && $state ne "connected" ) {
        Log3 $name, 3, "$name: watchdog: reconnecting event stream";
        AuroraEvents_Connect($hash);
        return;
      }
      my $info = eval { JSON->new->decode($data) };
      return if( ref($info) ne "HASH" );

      my $on = $info->{state}{on}{value};
      if( defined($on) && ReadingsVal($name, "power", "") ne ($on ? "on" : "off") ) {
        Log3 $name, 3, "$name: power out of sync, now " . ($on ? "on" : "off");
        AuroraEvents_Dispatch($hash, 1, JSON->new->encode(
          { events => [ { attr => 1, value => ($on ? JSON::true : JSON::false) } ] }));
      }
      my $eff = $info->{effects}{select};
      if( defined($eff) && ReadingsVal($name, "effect", "") ne $eff ) {
        AuroraEvents_Dispatch($hash, 3, JSON->new->encode(
          { events => [ { attr => 1, value => $eff } ] }));
      }
    },
  });
}

1;

=pod
=item helper
=item summary    instant Nanoleaf Aurora events (on/off, effect) via the OpenAPI event stream
=item summary_DE Nanoleaf-Aurora-Events (an/aus, Effekt) sofort über den Event-Stream der OpenAPI
=begin html

<a name="AuroraEvents"></a>
<h3>AuroraEvents</h3>
<ul>
  Keeps a permanent connection to the server-sent event stream of a Nanoleaf
  Aurora (OpenAPI) and updates readings immediately when the device is switched,
  dimmed or changes its effect &ndash; also when this happens via the button on
  the controller or via the Nanoleaf app. IP and token are taken from an
  existing <a href="#Aurora">Aurora</a> device.<br><br>

  <a name="AuroraEvents_define"></a>
  <b>Define</b>
  <ul>
    <code>define &lt;name&gt; AuroraEvents &lt;AuroraDevice&gt;</code><br>
    Example: <code>define nanoEvents AuroraEvents nano</code>
  </ul><br>

  <a name="AuroraEvents_set"></a>
  <b>Set</b>
  <ul>
    <li>reconnect &ndash; close and reopen the event stream</li>
    <li>effect &lt;name&gt; &ndash; select an effect</li>
  </ul><br>

  <a name="AuroraEvents_readings"></a>
  <b>Readings</b>
  <ul>
    <li>state &ndash; connected / disconnected / error</li>
    <li>power &ndash; on / off</li>
    <li>brightness, hue, sat, ct, colorMode</li>
    <li>effect &ndash; name of the selected effect</li>
    <li>orientation, layoutChanged</li>
  </ul><br>

  <a name="AuroraEvents_attr"></a>
  <b>Attributes</b>
  <ul>
    <li>startEffect &ndash; effect that is selected immediately whenever the
        Aurora is switched on</li>
    <li>updateDevice 1|0 &ndash; trigger <code>statusRequest</code> on the
        Aurora device after every event (default 1)</li>
    <li>watchdog &lt;seconds&gt; &ndash; check reachability periodically and
        reconnect if necessary (default 300, 0 = off)</li>
    <li>disable 1|0</li>
  </ul>
</ul>

=end html
=cut
