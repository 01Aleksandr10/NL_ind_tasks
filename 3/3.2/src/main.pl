use strict;
use warnings;
use utf8;
use File::Path qw(make_path);
use File::Spec;
use Fcntl qw(O_WRONLY O_CREAT O_EXCL);
binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';

sub extract_blocks {
    my ($input, $directory, @requested) = @_;
    die "Specify at least one requested block\n" unless @requested;
    my %wanted = map { $_ => 1 } @requested;
    for (@requested) { die "Invalid requested name: $_\n" unless /\A[A-Za-z0-9_-]{1,64}\z/; }
    make_path($directory);
    open my $in, '<:raw', $input or die "Cannot read input: $!\n";
    my (%seen, %found); my ($active, $output, $temporary, $final, $count);
    my $number = 0;
    eval {
        while (my $line = <$in>) {
            ++$number;
            if ($line =~ /\A\@\@(BEGIN|END) ([A-Za-z0-9_-]{1,64})(?:\r?\n)?\z/) {
                my ($type, $name) = ($1, $2);
                if ($type eq 'BEGIN') {
                    die "Line $number: nested block\n" if defined $active;
                    die "Line $number: duplicate block $name\n" if $seen{$name}++;
                    $active=$name; $count=0;
                    if ($wanted{$name}) {
                        $final=File::Spec->catfile($directory, "$name.txt");
                        die "Output already exists: $final\n" if -e $final;
                        $temporary=File::Spec->catfile($directory, "$name.incomplete");
                        sysopen $output, $temporary, O_WRONLY|O_CREAT|O_EXCL or die "Cannot create temporary file: $!\n";
                        binmode $output, ':raw';
                    }
                } else {
                    die "Line $number: unmatched end $name\n" unless defined $active && $active eq $name;
                    if ($wanted{$name}) {
                        close $output or die "Cannot finish output: $!\n"; undef $output;
                        die "Output already exists: $final\n" if -e $final;
                        rename $temporary, $final or die "Cannot rename output: $!\n";
                        $found{$name}=$count; undef $temporary;
                    }
                    undef $active;
                }
            } elsif ($line =~ /\A\@\@(BEGIN|END)\b/) {
                die "Line $number: malformed marker\n";
            } elsif (defined $active) {
                ++$count;
                print {$output} $line or die "Write failed: $!\n" if defined $output;
            }
        }
        die "Unclosed block $active\n" if defined $active;
        1;
    } or do { my $error=$@; close $output if defined $output; close $in; die $error; };
    close $in;
    for my $name (sort keys %wanted) {
        print exists $found{$name} ? "$name\t$found{$name} lines\n" : "$name\tNOT FOUND\n";
    }
}
eval {
    die "Usage: main.pl INPUT.txt OUTPUT_DIRECTORY NAME...\n" unless @ARGV>=3;
    extract_blocks(@ARGV); 1;
} or do { print STDERR "ERROR: $@"; exit 1; };
