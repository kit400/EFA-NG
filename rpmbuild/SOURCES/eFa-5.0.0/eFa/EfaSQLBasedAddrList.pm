# -----------------------------------------------------------------------------#
# Mail::SpamAssassin::EfaSQLBasedAddrList
# -----------------------------------------------------------------------------#
# Copyright (C) 2026 EFA-NG Project (https://efa-ng.space.ua)
# License: Apache-2.0 / GPL-3.0+
#
# Drop-in subclass of Mail::SpamAssassin::SQLBasedAddrList fixing two upstream
# SpamAssassin 4.0.1 TxRep SQL bugs that cause runaway TXREP scores (+1,200+):
#
#   1. get_addr_entry(): Upstream checked `return $entry if $rc;` after querying
#      ip='WELCOMELIST_OUT'. In Perl DBI, execute() returns '0E0' (truthy) even
#      when 0 rows match, returning msgcount=0/totscore=0 for every @ email.
#      Fixed to return early ONLY when `$cnt > 0`.
#
#   2. add_score(): Upstream executed `ON DUPLICATE KEY UPDATE msgcount = ?,
#      totscore = totscore + ?`, overwriting msgcount back to 1 whenever
#      get_addr_entry() returned 0 (or under multi-worker races) while
#      accumulating totscore indefinitely.
#      Fixed to use atomic `msgcount = msgcount + 1` and clamp outlier scores.
# -----------------------------------------------------------------------------#

package Mail::SpamAssassin::EfaSQLBasedAddrList;

use strict;
use warnings;
use parent 'Mail::SpamAssassin::SQLBasedAddrList';

use Mail::SpamAssassin::Logger;

my $MAX_PER_MSG_SCORE = 50.0;
my $MAX_AVG_ABS_SCORE = 50.0;

sub get_addr_entry {
  my ($self, $addr, $signedby) = @_;

  my $entry = {
    addr     => $addr,
    exists_p => 0,
    msgcount => 0,
    totscore => 0,
    signedby => $signedby,
  };

  my ($email, $ip) = $self->_unpack_addr($addr);
  return $entry unless $email ne '' && (defined $ip || defined $signedby);

  my ($sql, $sth, $rc);

  # 1. Outbound welcomelist check: return early ONLY if a matching row exists ($cnt > 0)
  if ($self->{main}->{conf}->{txrep_welcomelist_out} && ($email =~ /(?:[^\s\@]+)\@(?:[^\s\@]+)/)) {
    $sql = "SELECT msgcount, totscore FROM $self->{tablename} " .
           "WHERE username = ? AND email = ? AND ip = 'WELCOMELIST_OUT'";
    $sth = $self->{dbh}->prepare($sql);
    if (defined($sth)) {
      $rc = $sth->execute($self->{_username}, $email);
      my $cnt = 0;
      if ($rc) {
        while (defined(my $aryref = $sth->fetchrow_arrayref())) {
          if (defined $aryref->[0] && defined $aryref->[1]) {
            $entry->{msgcount} = $aryref->[0];
            $entry->{totscore} = $aryref->[1];
            $entry->{exists_p} = 1;
            $cnt++;
          }
        }
      }
      $sth->finish();
      return $self->_sanitize_entry($entry) if $cnt > 0;
    } else {
      info("auto-welcomelist: efa-sql get_addr_entry %s: SQL prepare error: %s",
           "$self->{_username}|$email", $self->{dbh}->errstr);
    }
  }

  # 2. Standard reputation lookup
  $sql = "SELECT msgcount, totscore FROM $self->{tablename} " .
         "WHERE username = ? AND email = ?";
  my @args = ($email);
  if (!$self->{_with_awl_signer}) {
    $sql .= " AND ip = ?";
    push(@args, $ip);
  } else {
    my @signedby = !defined $signedby ? () : split(' ', lc $signedby);
    if (!@signedby) {
      $sql .= " AND signedby = '' AND ip = ?";
      push(@args, $ip);
    } elsif (@signedby == 1) {
      $sql .= " AND signedby = ?";
    } elsif (@signedby > 1) {
      $sql .= " AND signedby IN (" . join(',', ('?') x @signedby) . ")";
    }
    push(@args, @signedby);
  }
  $sql .= " ORDER BY last_hit";

  $sth = $self->{dbh}->prepare($sql);
  unless (defined($sth)) {
    info("auto-welcomelist: efa-sql get_addr_entry %s: SQL prepare error: %s",
         join('|', @args), $self->{dbh}->errstr);
    return $entry;
  }

  $rc = $sth->execute($self->{_username}, @args);
  if (!$rc) {
    info("auto-welcomelist: efa-sql get_addr_entry %s: SQL error: %s",
         join('|', @args), $sth->errstr);
    $entry->{msgcount} = 0;
    $entry->{totscore} = 0;
  } else {
    my $cnt = 0;
    while (defined(my $aryref = $sth->fetchrow_arrayref())) {
      if (defined $aryref->[0] && defined $aryref->[1]) {
        $entry->{msgcount} = $aryref->[0];
        $entry->{totscore} = $aryref->[1];
      }
      $entry->{exists_p} = 1;
      $cnt++;
    }
    dbg("auto-welcomelist: efa-sql get_addr_entry: %s for %s",
        $cnt ? "found $cnt entries" : 'no entries found',
        join('|', @args));
  }
  $sth->finish();

  $entry = $self->_sanitize_entry($entry);
  dbg("auto-welcomelist: efa-sql %s scores %.1f, msgcount %s",
      join('|', @args), $entry->{totscore}, $entry->{msgcount});

  return $entry;
}

sub _sanitize_entry {
  my ($self, $entry) = @_;
  my $mc = $entry->{msgcount} || 0;
  my $ts = $entry->{totscore} || 0;
  if ($mc < 0 || $mc != $mc || $ts != $ts) {
    $entry->{msgcount} = 0;
    $entry->{totscore} = 0;
    return $entry;
  }
  if ($mc > 0) {
    my $avg = $ts / $mc;
    if ($avg > $MAX_AVG_ABS_SCORE) {
      dbg("auto-welcomelist: efa-sql clamping runaway positive avg %.2f (mc=%d)", $avg, $mc);
      $entry->{totscore} = $MAX_AVG_ABS_SCORE * $mc;
    } elsif ($avg < -$MAX_AVG_ABS_SCORE) {
      dbg("auto-welcomelist: efa-sql clamping runaway negative avg %.2f (mc=%d)", $avg, $mc);
      $entry->{totscore} = -$MAX_AVG_ABS_SCORE * $mc;
    }
  }
  return $entry;
}

sub add_score {
  my ($self, $entry, $score) = @_;

  return if (!$entry->{addr});
  my ($email, $ip) = $self->_unpack_addr($entry->{addr});
  my $signedby = $entry->{signedby};
  return $entry unless $email ne '' && (defined $ip || defined $signedby);

  # Clamp per-message score delta to prevent outlier poisoning
  if (!defined $score || $score != $score) {
    $score = 0;
  } elsif ($score > $MAX_PER_MSG_SCORE) {
    $score = $MAX_PER_MSG_SCORE;
  } elsif ($score < -$MAX_PER_MSG_SCORE) {
    $score = -$MAX_PER_MSG_SCORE;
  }

  $entry->{msgcount} = ($entry->{msgcount} || 0) + 1;
  $entry->{totscore} = ($entry->{totscore} || 0) + $score;

  my $inserted = 0;
  {
    my @fields = qw(username email ip msgcount totscore);
    my @signedby;
    my $use_signedby = ($self->{_with_awl_signer} || (defined $signedby && $signedby =~ /^spf\-/)) ? 1 : 0;
    if ($use_signedby) {
      push(@fields, 'signedby');
      @signedby = !defined $signedby ? () : split(' ', lc $signedby);
      @signedby = ('') if !@signedby;
    }

    my @args = ($self->{_username}, $email, $ip, 1, $score);
    my $sql = sprintf("INSERT INTO %s (%s) VALUES (%s)",
                      $self->{tablename},
                      join(',', @fields),
                      join(',', ('?') x @fields));

    my $is_upsert = 0;
    if ($self->{dsn} =~ /^DBI:(?:pg|SQLite)/i) {
      $sql .= " ON CONFLICT (username, email, signedby, ip) DO UPDATE SET " .
              "msgcount = $self->{tablename}.msgcount + 1, " .
              "totscore = $self->{tablename}.totscore + ?";
      $is_upsert = 1;
    } elsif ($self->{dsn} =~ /^DBI:(?:mysql|MariaDB)/i) {
      $sql .= " ON DUPLICATE KEY UPDATE msgcount = msgcount + 1, totscore = totscore + ?";
      $is_upsert = 1;
    }

    my $sth = $self->{dbh}->prepare($sql);
    unless (defined($sth)) {
      info("auto-welcomelist: efa-sql add_score/insert %s: SQL prepare error: %s",
           join('|', @args), $self->{dbh}->errstr);
      return $entry;
    }

    if (!$use_signedby) {
      my $rc = $is_upsert ? $sth->execute(@args, $score) : $sth->execute(@args);
      if (!$rc) {
        dbg("auto-welcomelist: efa-sql add_score/insert %s: SQL error: %s",
            join('|', @args), $sth->errstr);
      } else {
        $inserted = 1;
        $entry->{exists_p} = 1;
      }
    } else {
      for my $s (@signedby) {
        my $rc = $is_upsert ? $sth->execute(@args, $s, $score) : $sth->execute(@args, $s);
        if (!$rc) {
          dbg("auto-welcomelist: efa-sql add_score/insert %s: SQL error: %s",
              join('|', @args, $s), $sth->errstr);
        } else {
          $inserted = 1;
          $entry->{exists_p} = 1;
        }
      }
    }
  }

  if (!$inserted && $self->{dsn} !~ /^DBI:(?:pg|SQLite|mysql|MariaDB)/i) {
    my $sql = "UPDATE $self->{tablename} " .
              "SET msgcount = msgcount + 1, totscore = totscore + ? " .
              "WHERE username = ? AND email = ?";
    my @args = ($score, $self->{_username}, $email);
    if ($self->{_with_awl_signer}) {
      my @signedby = !defined $signedby ? () : split(' ', lc $signedby);
      if (!@signedby) {
        $sql .= " AND signedby = ''";
      } elsif (@signedby == 1) {
        $sql .= " AND signedby = ?";
      } elsif (@signedby > 1) {
        $sql .= " AND signedby IN (" . join(',', ('?') x @signedby) . ")";
      }
      push(@args, @signedby);
    }
    $sql .= " AND ip = ?";
    push(@args, $ip);

    my $sth = $self->{dbh}->prepare($sql);
    if (defined($sth)) {
      $sth->execute(@args);
    }
  }

  return $entry;
}

1;
