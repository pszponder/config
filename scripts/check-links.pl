#!/usr/bin/env perl
# Check inline local links and GitHub-style ATX heading anchors.
use strict;
use warnings;
use File::Basename qw(dirname);
use Cwd qw(abs_path);

my (%anchors, @links);
open my $files, '-|', qw(git ls-files --cached --others --exclude-standard -z --), '*.md' or die $!;
while (my $file = do { local $/ = "\0"; <$files> }) {
    chop $file;
    next unless -f $file;
    open my $fh, '<', $file or die "$file: $!";
    my $code = 0;
    while (<$fh>) {
        if (/^\s*```/) { $code = !$code; next }
        next if $code;
        if (/^#+\s+(.+)/) {
            my $slug = lc $1;
            $slug =~ s/[^a-z0-9 _-]//g;
            $slug =~ tr/ /-/;
            my $id = $slug;
            my $i = 0;
            $id = "$slug-" . ++$i while $anchors{abs_path($file)}{$id};
            $anchors{abs_path($file)}{$id} = 1;
        }
        while (/\]\(([^)\s]+)\)/g) {
            push @links, [$file, $., $1] unless $1 =~ m{^(?:\w+:|//)};
        }
    }
    close $fh;
}
close $files or die "git ls-files failed";
my $errors = 0;
for (@links) {
    my ($file, $line, $url) = @$_;
    my ($path, $id) = split /#/, $url, 2;
    $path =~ s/%20/ /g;
    my $target = $path ? dirname($file) . "/$path" : $file;
    next if -e $target && (!$id || $anchors{abs_path($target)}{$id});
    warn "$file:$line: broken link $url\n";
    ++$errors;
}
exit !!$errors;
