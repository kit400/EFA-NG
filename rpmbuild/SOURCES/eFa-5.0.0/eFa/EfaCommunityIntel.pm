# EFA-NG Community Threat Intelligence SpamAssassin Plugin
# Copyright (C) 2026 EFA-NG Project (https://efa-ng.space.ua)
# License: GNU GPL v3+
#
# Performs O(1) local read-only SQLite lookups against the Ed25519-verified
# community reputation feed (/var/lib/efa-threatintel/intel.sqlite).
# Zero network I/O during message scanning; fails open safely if DB is absent.

package Mail::SpamAssassin::Plugin::EfaCommunityIntel;

use strict;
use warnings;
use Mail::SpamAssassin::Plugin;
use Mail::SpamAssassin::Logger;

our @ISA = qw(Mail::SpamAssassin::Plugin);

my $DB_PATH = '/var/lib/efa-threatintel/intel.sqlite';

sub new {
    my ($class, $mailsa) = @_;
    $class = ref($class) || $class;
    my $self = $class->SUPER::new($mailsa);
    bless($self, $class);

    $self->{efa_ti_dbh}   = undef;
    $self->{efa_ti_ino}   = 0;
    $self->{efa_ti_mtime} = 0;

    $self->register_eval_rule('check_efa_community_tier');
    return $self;
}

sub _get_dbh {
    my ($self) = @_;
    my @st = stat($DB_PATH);
    if (!@st) {
        if ($self->{efa_ti_dbh}) {
            eval { $self->{efa_ti_dbh}->disconnect(); };
            $self->{efa_ti_dbh} = undef;
        }
        return undef;
    }

    my ($ino, $mtime) = ($st[1], $st[9]);
    if ($self->{efa_ti_dbh} && $self->{efa_ti_ino} == $ino && $self->{efa_ti_mtime} == $mtime) {
        return $self->{efa_ti_dbh};
    }

    if ($self->{efa_ti_dbh}) {
        eval { $self->{efa_ti_dbh}->disconnect(); };
        $self->{efa_ti_dbh} = undef;
    }

    my $dbh;
    eval {
        require DBI;
        $dbh = DBI->connect(
            "dbi:SQLite:dbname=$DB_PATH",
            '',
            '',
            {
                ReadOnly         => 1,
                RaiseError       => 0,
                PrintError       => 0,
                AutoCommit       => 1,
                sqlite_see_if_its_a_number => 1,
            }
        );
    };
    if ($@ || !$dbh) {
        dbg("efa_community_intel: unable to open $DB_PATH: " . ($@ || DBI->errstr || 'unknown'));
        return undef;
    }

    $self->{efa_ti_dbh}   = $dbh;
    $self->{efa_ti_ino}   = $ino;
    $self->{efa_ti_mtime} = $mtime;
    return $dbh;
}

sub _lookup_message_tier {
    my ($self, $pms) = @_;

    # Cache result per message across the 3 tier eval rules
    if (exists $pms->{efa_comm_tier_cached}) {
        return $pms->{efa_comm_tier_cached};
    }

    $pms->{efa_comm_tier_cached} = 0;

    my $relays = $pms->{relays_untrusted};
    return 0 unless ($relays && ref($relays) eq 'ARRAY' && @$relays > 0);

    my $dbh = $self->_get_dbh();
    return 0 unless $dbh;

    my $now = time();
    my $max_tier = 0;
    my $hit_ip   = '';

    eval {
        my $sth = $dbh->prepare_cached(
            'SELECT tier FROM reputation WHERE ip = ? AND expires_at > ? LIMIT 1'
        );
        return unless $sth;

        # Inspect first 2 external untrusted relays (sender MTA + immediate hop)
        my $checked = 0;
        foreach my $r (@$relays) {
            last if $checked >= 2;
            my $ip = $r->{ip};
            next unless defined $ip && $ip ne '';
            next if $ip =~ /^(?:127\.|10\.|192\.168\.|172\.(?:1[6-9]|2\d|3[01])\.|100\.(?:6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.|169\.254\.|::1$|fe80:|fc|fd)/i;
            $checked++;

            $sth->execute($ip, $now);
            my ($tier) = $sth->fetchrow_array();
            $sth->finish();

            if (defined $tier && $tier > $max_tier) {
                $max_tier = int($tier);
                $hit_ip   = $ip;
            }
        }
    };

    if ($max_tier > 0) {
        dbg("efa_community_intel: matched $hit_ip -> tier $max_tier");
    }

    $pms->{efa_comm_tier_cached} = $max_tier;
    return $max_tier;
}

sub check_efa_community_tier {
    my ($self, $pms, $want_tier) = @_;
    $want_tier = int($want_tier || 1);
    my $tier = $self->_lookup_message_tier($pms);
    return ($tier == $want_tier) ? 1 : 0;
}

sub finish {
    my ($self) = @_;
    if ($self->{efa_ti_dbh}) {
        eval { $self->{efa_ti_dbh}->disconnect(); };
        $self->{efa_ti_dbh} = undef;
    }
}

1;
