#!/usr/bin/env perl
# Reads "<location>\t<text>" lines on stdin and reports text that looks like
# organisation-identifying or secret material. Exit 1 when anything matches.
#
#   LEAK_DENYLIST_PATTERNS  newline-separated extended regexes (case-insensitive),
#                           the private denylist. Blank lines and # comments ignored.
#   LEAK_ALLOW_FILE         file of regexes for allowed text. Matches are removed
#                           from each line before any check runs.
use strict;
use warnings;

sub patterns {
    my ($text) = @_;
    return grep { length } map { s/^\s+|\s+$//gr } grep { !/^\s*(#|$)/ } split /\n/, $text // '';
}

my @deny = patterns($ENV{LEAK_DENYLIST_PATTERNS});
my @allow;
if (my $f = $ENV{LEAK_ALLOW_FILE}) {
    if (open my $fh, '<', $f) { local $/; @allow = patterns(<$fh>); }
}
my @deny_re  = map { qr/$_/i } @deny;
my @allow_re = map { qr/$_/i } @allow;

my %doc_ip = map { $_ => 1 } qw(192.0.2 198.51.100 203.0.113);
my $hits = 0;

sub report {
    my ($loc, $rule, $snippet) = @_;
    $hits++;
    printf "%s: %s: %s\n", $loc, $rule, substr($snippet, 0, 160);
}

while (my $line = <STDIN>) {
    chomp $line;
    my ($loc, $text) = split /\t/, $line, 2;
    next unless defined $text;
    $text =~ s/$_//g for @allow_re;

    report($loc, 'denylist', $text) if grep { $text =~ $_ } @deny_re;

    report($loc, 'private key', $text) if $text =~ /-----BEGIN [A-Z ]*PRIVATE KEY-----/;

    while ($text =~ /\b([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})\b/gi) {
        report($loc, 'GUID (tenant/app/subscription ID?)', $1);
    }

    while ($text =~ /(?<![\w.])(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})(?![\w]|\.\d)/g) {
        my @o = ($1, $2, $3, $4);
        next if grep { $_ > 255 } @o;
        next if $doc_ip{"$o[0].$o[1].$o[2]"};
        next if $o[0] == 127 || "@o" eq '0 0 0 0';
        report($loc, 'IPv4 address (use 192.0.2.x / 198.51.100.x / 203.0.113.x)', join '.', @o);
    }

    while ($text =~ /\b([A-Z0-9._%+-]+@([A-Z0-9-]+\.)+[A-Z]{2,})\b/gi) {
        my $addr = $1;
        next if $addr =~ /\@(([\w-]+\.)*example\.(com|org|net)|users\.noreply\.github\.com)$/i;
        report($loc, 'email address (use example.com)', $addr);
    }

    while ($text =~ /(?<![\w.-])(\d{12})(?![\w.-])/g) {
        report($loc, '12-digit number (AWS account ID?)', $1);
    }

    while ($text =~ /\b((?:[a-z0-9-]+\.)+(?:internal|corp|lan|intranet|local))\b/gi) {
        report($loc, 'internal hostname', $1);
    }
}

exit($hits ? 1 : 0);
