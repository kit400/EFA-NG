# EFA-NG SpamAssassin Plugin: Bridge Trusted Local OpenDKIM Results into DKIM/DMARC
#
# Problem:
#   MailScanner's "Max SpamAssassin Size = 100k continue 150k" truncates large
#   messages before passing them to SpamAssassin (to protect memory and CPU).
#   When SpamAssassin's built-in DKIM plugin re-verifies a truncated body, the
#   SHA-256 body hash (bh=) mismatches and 100% of DKIM-signed messages larger
#   than ~250 KB falsely fail with DKIM_INVALID (losing DKIM_VALID / DKIM_VALID_AU
#   and breaking welcomelist_from_dkim / DMARC alignment).
#
# Solution:
#   OpenDKIM already verified the full, untruncated message in C as a Postfix
#   milter and inserted a local Authentication-Results header (while stripping
#   any incoming forged Authentication-Results headers matching our authserv-id
#   per RFC 8601 / KeepAuthResults=false).
#
#   This plugin parses ONLY trusted local Authentication-Results headers located
#   strictly above the second Received header (the Postfix milter insertion zone)
#   and supplies lightweight signature objects via SpamAssassin's native
#   $pms->{msg}->{suppl_attrib}->{dkim_signatures} API (used by both DKIM.pm and
#   DMARC.pm). If no trusted local OpenDKIM DKIM result is present (or the plugin
#   is disabled), SpamAssassin transparently falls back to its own verifier.

package Mail::SpamAssassin::Plugin::EfaAuthResDKIM;

use strict;
use warnings;

use Sys::Hostname qw(hostname);
use Mail::SpamAssassin::Plugin;
use Mail::SpamAssassin::Logger qw(dbg);

our @ISA = qw(Mail::SpamAssassin::Plugin);

sub new {
  my ($class, $mailsa) = @_;
  $class = ref($class) || $class;
  my $self = $class->SUPER::new($mailsa);
  bless ($self, $class);

  $self->set_config($mailsa->{conf});
  return $self;
}

sub set_config {
  my ($self, $conf) = @_;
  my @cmds;

  push (@cmds, {
    setting => 'efa_authres_dkim_enabled',
    is_admin => 1,
    default => 1,
    type => $Mail::SpamAssassin::Conf::CONF_TYPE_BOOL,
  });

  push (@cmds, {
    setting => 'efa_authres_dkim_authserv',
    is_admin => 1,
    default => {},
    type => $Mail::SpamAssassin::Conf::CONF_TYPE_HASH_KEY_VALUE,
    code => sub {
      my ($self, $key, $value, $line) = @_;
      if (!defined $value || $value =~ /^\s*$/) {
        return $Mail::SpamAssassin::Conf::MISSING_REQUIRED_VALUE;
      }
      foreach my $id (split(/\s+/, $value)) {
        next unless length($id);
        $self->{efa_authres_dkim_authserv}->{lc($id)} = 1;
      }
    },
  });

  $conf->{parser}->register_commands(\@cmds);
}

sub _split_clauses {
  my ($str) = @_;
  my @clauses;
  my $cur = '';
  my $in_quote = 0;
  my $escape = 0;
  my $paren_depth = 0;

  for (my $i = 0; $i < length($str); $i++) {
    my $ch = substr($str, $i, 1);
    if ($escape) {
      $cur .= $ch;
      $escape = 0;
      next;
    }
    if ($in_quote) {
      $escape = 1 if $ch eq '\\';
      $in_quote = 0 if $ch eq '"';
      $cur .= $ch;
      next;
    }
    if ($paren_depth > 0) {
      $escape = 1 if $ch eq '\\';
      $paren_depth++ if $ch eq '(';
      $paren_depth-- if $ch eq ')';
      $cur .= $ch;
      next;
    }
    if ($ch eq '"') {
      $in_quote = 1;
      $cur .= $ch;
    } elsif ($ch eq '(') {
      $paren_depth = 1;
      $cur .= $ch;
    } elsif ($ch eq ';') {
      push @clauses, $cur;
      $cur = '';
    } else {
      $cur .= $ch;
    }
  }
  push @clauses, $cur if length($cur);
  return @clauses;
}

sub _strip_comments {
  my ($str) = @_;
  my $out = '';
  my $in_quote = 0;
  my $escape = 0;
  my $paren_depth = 0;

  for (my $i = 0; $i < length($str); $i++) {
    my $ch = substr($str, $i, 1);
    if ($escape) {
      $out .= $ch if $paren_depth == 0;
      $escape = 0;
      next;
    }
    if ($in_quote) {
      $escape = 1 if $ch eq '\\';
      $in_quote = 0 if $ch eq '"';
      $out .= $ch;
      next;
    }
    if ($paren_depth > 0) {
      $escape = 1 if $ch eq '\\';
      $paren_depth++ if $ch eq '(';
      $paren_depth-- if $ch eq ')';
      $out .= ' ' if $paren_depth == 0;
      next;
    }
    if ($ch eq '"') {
      $in_quote = 1;
      $out .= $ch;
    } elsif ($ch eq '(') {
      $paren_depth = 1;
    } else {
      $out .= $ch;
    }
  }
  return $out;
}

sub _unquote {
  my ($val) = @_;
  return undef unless defined $val;
  if ($val =~ /^"(.*)"$/s) {
    $val = $1;
    $val =~ s/\\(.)/$1/gs;
  }
  return $val;
}

sub parsed_metadata {
  my ($self, $opts) = @_;
  my $pms = $opts->{permsgstatus};
  my $conf = $pms->{conf};

  return unless $conf->{efa_authres_dkim_enabled};

  # Do not override if caller already supplied dkim_signatures
  if (defined $pms->{msg}->{suppl_attrib} &&
      exists $pms->{msg}->{suppl_attrib}->{dkim_signatures}) {
    return;
  }

  # Build set of trusted local authserv-ids
  my %trusted;
  if (ref($conf->{efa_authres_dkim_authserv}) eq 'HASH' &&
      %{$conf->{efa_authres_dkim_authserv}}) {
    %trusted = %{$conf->{efa_authres_dkim_authserv}};
  } elsif (ref($conf->{authres_trusted_authserv}) eq 'HASH' &&
           %{$conf->{authres_trusted_authserv}}) {
    %trusted = %{$conf->{authres_trusted_authserv}};
  } else {
    my $host = lc(hostname() || '');
    $trusted{$host} = 1 if length($host);
  }
  return unless %trusted;

  my $raw_hdrs = $pms->{msg}->get_pristine_header();
  return unless defined $raw_hdrs && length($raw_hdrs);

  my @headers = split(/\r?\n(?![ \t])/, $raw_hdrs);
  my $received_count = 0;
  my @sigs;

  foreach my $hdr (@headers) {
    if ($hdr =~ /^Received\s*:/i) {
      $received_count++;
      # Stop once we reach the 2nd Received header (prior/external hop).
      # Postfix milters (OpenDKIM/OpenDMARC) always insert their
      # Authentication-Results headers above the 2nd Received header.
      last if $received_count >= 2;
      next;
    }

    next unless $hdr =~ /^Authentication-Results\s*:\s*(.+)$/is;
    my $val = $1;
    $val =~ s/\r?\n[ \t]+/ /g;
    $val =~ s/^\s+|\s+$//g;

    # Strip optional leading comments before authserv-id
    my $scan = $val;
    while ($scan =~ s/^\([^)]*\)\s*//) {}

    next unless $scan =~ /^([A-Za-z0-9._-]+)(?:\s+\d+)?(?:\s*\([^)]*\))*\s*;(.*)$/s;
    my ($authserv, $rest) = (lc($1), $2);
    next unless $trusted{$authserv};

    foreach my $clause (_split_clauses($rest)) {
      $clause =~ s/^\s+|\s+$//g;
      next unless length($clause);
      next unless $clause =~ /^dkim(?:\s*\/\s*\d+)?\s*=\s*([a-z]+)\b(.*)$/is;

      my ($result, $tail) = (lc($1), $2);
      next if $result eq 'none';

      # Extract RSA/EC key bit size from OpenDKIM comment if present: "(2048-bit key, ...)"
      my ($key_bits) = ($tail =~ /\((\d+)-bit\s+key\b/i);

      my $clean = _strip_comments($tail);

      my $reason = '';
      if ($clean =~ /\breason\s*=\s*("(?:\\.|[^"\\])*"|[^\s;]+)/i) {
        $reason = _unquote($1) // '';
      }

      my ($domain, $identity, $selector, $algorithm);
      if ($clean =~ /\bheader\.d\s*=\s*("(?:\\.|[^"\\])*"|[^\s;]+)/i) {
        $domain = lc(_unquote($1) // '');
        $domain =~ s/\.$//;
      }
      if ($clean =~ /\bheader\.i\s*=\s*("(?:\\.|[^"\\])*"|[^\s;]+)/i) {
        $identity = _unquote($1);
      }
      if ($clean =~ /\bheader\.s\s*=\s*("(?:\\.|[^"\\])*"|[^\s;]+)/i) {
        $selector = _unquote($1);
      }
      if ($clean =~ /\bheader\.a\s*=\s*("(?:\\.|[^"\\])*"|[^\s;]+)/i) {
        $algorithm = lc(_unquote($1) // '');
      }

      # DKIM.pm requires a non-empty selector and domain
      next unless defined $domain && length($domain) &&
                  defined $selector && length($selector);

      if (!defined $identity || $identity !~ /\@\S+/) {
        $identity = '@' . $domain;
      }
      $algorithm ||= 'rsa-sha256';

      # Ed25519 keys are 256-bit (equivalent to ~3072-bit RSA); avoid tripping
      # SA's RSA-oriented dkim_minimum_key_bits (1024) threshold.
      if ($algorithm =~ /^ed25519/i) {
        $key_bits = 2048;
      } elsif (!$key_bits && $result eq 'pass') {
        # OpenDKIM already enforced MinimumKeyBits; default to 2048 if omitted
        $key_bits = 2048;
      }

      push @sigs, Mail::SpamAssassin::Plugin::EfaAuthResDKIM::Signature->new(
        domain           => $domain,
        identity         => $identity,
        selector         => $selector,
        algorithm        => $algorithm,
        canonicalization => 'relaxed/relaxed',
        result           => $result,
        result_detail    => length($reason) ? "$result ($reason)" : $result,
        key_bits         => $key_bits || 0,
      );
    }
  }

  return unless @sigs;

  $pms->{msg}->{suppl_attrib} ||= {};
  $pms->{msg}->{suppl_attrib}->{dkim_signatures} = \@sigs;

  # Work around upstream SpamAssassin 4.0.1 DKIM.pm bug:
  # _check_dkim_signature() skips _dkim_load_modules() when caller supplies
  # dkim_signatures, leaving $dkim_plugin->{service_available} undef on the
  # first message processed by a worker, which would skip _check_valid_signature().
  if ($self->{main} && $self->{main}->{plugins}) {
    for my $plugin ($self->{main}->{plugins}->get_loaded_plugins_list()) {
      if ($plugin->isa('Mail::SpamAssassin::Plugin::DKIM')) {
        $plugin->{service_available} = 1 unless $plugin->{service_available};
        last;
      }
    }
  }

  dbg("efa-authres-dkim: supplied %d OpenDKIM signature(s) to SA DKIM/DMARC: %s",
      scalar(@sigs),
      join(', ', map { $_->domain . '/' . $_->selector . '=' . $_->result } @sigs));
}

package Mail::SpamAssassin::Plugin::EfaAuthResDKIM::Signature;

use strict;
use warnings;

sub new {
  my ($class, %args) = @_;
  return bless \%args, $class;
}

sub domain           { return $_[0]->{domain}; }
sub identity         { return $_[0]->{identity}; }
sub selector         { return $_[0]->{selector}; }
sub algorithm        { return $_[0]->{algorithm}; }
sub canonicalization { return $_[0]->{canonicalization}; }
sub result           { return $_[0]->{result}; }
sub result_detail    { return $_[0]->{result_detail}; }
sub check_expiration { return 1; }

sub get_public_key {
  my ($self) = @_;
  return undef unless $self->{key_bits} && $self->{key_bits} > 0;
  return Mail::SpamAssassin::Plugin::EfaAuthResDKIM::PublicKey->new(
    size => int($self->{key_bits} / 8),
  );
}

package Mail::SpamAssassin::Plugin::EfaAuthResDKIM::PublicKey;

use strict;
use warnings;

sub new  { my ($class, %args) = @_; return bless \%args, $class; }
sub cork { return $_[0]; }
sub size { return $_[0]->{size}; }

1;
