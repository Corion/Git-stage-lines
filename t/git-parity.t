#!perl
use 5.020;
use feature 'signatures'; no warnings 'experimental::signatures';
use Test2::V0 '-no_srand';
use File::Temp 'tempdir';
use Cwd 'cwd';

# End-to-end parity checks: for each scenario we stage a selection of
# changed lines with script/git-stage-lines in a fresh repository and
# compare
#   - the patch printed by --dry-run with the patch git itself
#     generates for the staged result (git diff --cached --unified=0)
#   - the index content with the expected staged content
#   - when staging everything, additionally with git diff-files
#     --unified=0 (the tool's own input)
#
# git's extra "index <sha>.." line and the function context after the
# second "@@" of a hunk header are stripped before comparing; the tool
# does not emit either.

my $tool = cwd() . '/script/git-stage-lines';
$tool =~ s!^\./!!;

my $git = (split /\n/, `git --version`)[0];

sub run( @cmd ) {
    open my $fh, '-|', @cmd or die "Cannot run @cmd: $!";
    my $out = do { local $/; <$fh> } // '';
    close $fh;
    return( $? >> 8, $out );
}

sub normalize( @lines ) {
    @lines = grep { !/^index / } @lines;
    @lines = map { /^(\@\@ [^\@]*\@\@)/ ? $1 : $_ } @lines;
    return @lines;
}

sub write_file( $path, $content ) {
    open my $fh, '>', $path or die "Can't create $path: $!";
    binmode $fh;
    print $fh $content;
    close $fh or die $!;
}

sub scenario_ok( $name, $old, $new, $spec, $expected_index ) {
    my $dir = tempdir( 'git-stage-lines-XXXXXX', CLEANUP => 1, TMPDIR => 1 );
    my $file = 'f.txt';
    my $home = cwd();
    chdir $dir or die $!;

    for my $cmd ( ['init','-q'], ['config','user.name','Test'], ['config','user.email','test@example.invalid'] ) {
        run( 'git', $cmd->@* );
    }
    write_file( $file, $old );
    run( 'git', 'add', $file );
    run( 'git', 'commit', '-q', '-m', 'initial' );
    write_file( $file, $new );

    my( $rc, $reference ) = run( 'git', 'diff-files', '--unified=0', '--no-color', '--no-ext-diff' );
    is $rc, 0, "$name: git diff-files" or return;

    my( undef, $refs ) = run( 'perl', $tool, 'diff', $file );
    my @refs = grep { /^[+-]:\d+:/ } split /\n/, $refs;
    ok scalar(@refs) > 0, "$name: tool finds changed lines" or return;

    my $spec_str = $spec;
    if( ! defined $spec_str ) {
        $spec_str = join ',', map { /^([+-]):(\d+):/ ? ($1 eq '-' ? "-$2" : $2) : die "Bad ref line: '$_'" } @refs;
    }

    my( $dry_rc, $dry ) = run( 'perl', $tool, '--dry-run', "$file:$spec_str" );
    is $dry_rc, 0, "$name: --dry-run exits cleanly" or return;

    my( $apply_rc, undef ) = run( 'perl', $tool, "$file:$spec_str" );
    is $apply_rc, 0, "$name: staging applies cleanly" or return;

    my( $show_rc, $staged ) = run( 'git', 'diff', '--cached', '--unified=0', '--no-color', '--', $file );
    is $show_rc, 0, "$name: git diff --cached" or return;

    my( $index_rc, $index ) = run( 'git', 'show', ":$file" );
    is $index_rc, 0, "$name: git show index version" or return;

    chdir $home or die $!;

    is [ split /\n/, $dry ], [ normalize( split /\n/, $staged ) ],
       "$name: tool patch matches git diff --cached";

    if( defined $expected_index ) {
        is $index, $expected_index, "$name: index content";
    }

    if( ! defined $spec ) {
        is [ split /\n/, $dry ], [ normalize( split /\n/, $reference ) ],
           "$name: tool patch matches git diff-files";
        is $index, $new, "$name: staging everything stages the whole worktree file";
    }
}

my @lines10 = map { "a$_\n" } 1 .. 10;
my $ten = join '', @lines10;

my @scenarios = (
    { name    => 'stage everything: deletions and distant additions',
      old     => $ten,
      new     => "a1\na3\na5\na6\na7\nN1\nN2\na8\na9\na10\n",
      spec    => undef,
      index   => undef,
    },
    { name    => 'stage deletions only',
      old     => $ten,
      new     => "a1\na3\na5\na6\na7\nN1\nN2\na8\na9\na10\n",
      spec    => '-2,-4',
      index   => "a1\na3\na5\na6\na7\na8\na9\na10\n",
    },
    { name    => 'stage additions only',
      old     => $ten,
      new     => "a1\na3\na5\na6\na7\nN1\nN2\na8\na9\na10\n",
      spec    => '6,7',
      index   => "a1\na2\na3\na4\na5\na6\na7\nN1\nN2\na8\na9\na10\n",
    },
    { name    => 'deletion at file start',
      old     => "1\n2\n3\n4\n5\n",
      new     => "2\n3\n4\n5\n",
      spec    => '-1',
      index   => "2\n3\n4\n5\n",
    },
    { name    => 'stage everything: deletion at file start',
      old     => "1\n2\n3\n4\n5\n",
      new     => "2\n3\n4\n5\n",
      spec    => undef,
      index   => undef,
    },
    { name    => 'insertion at file start',
      old     => "1\n2\n3\n",
      new     => "top\n1\n2\n3\n",
      spec    => '1',
      index   => "top\n1\n2\n3\n",
    },
    { name    => 'stage everything: deletion and additions at end',
      old     => join( '', map { "L$_\n" } 1 .. 12 ),
      new     => "L1\nL2\nL3\nL4\nL6\nL7\nL8\nL9\nL10\nL11\nL12\nN1\nN2\nN3\n",
      spec    => undef,
      index   => undef,
    },
    { name    => 'additions at end only',
      old     => join( '', map { "L$_\n" } 1 .. 12 ),
      new     => "L1\nL2\nL3\nL4\nL6\nL7\nL8\nL9\nL10\nL11\nL12\nN1\nN2\nN3\n",
      spec    => '12-14',
      index   => join( '', map { "L$_\n" } 1 .. 12 ) . "N1\nN2\nN3\n",
    },
    { name    => 'replacement staged fully',
      old     => "1\n2\n3\n",
      new     => "1\ntwo\n3\n",
      spec    => '-2,2',
      index   => "1\ntwo\n3\n",
    },
    { name    => 'replacement: addition only',
      old     => "1\n2\n3\n",
      new     => "1\ntwo\n3\n",
      spec    => '2',
      index   => "1\n2\ntwo\n3\n",
    },
    { name    => 'stage everything: two insertions around one unchanged line',
      old     => "1\n2\n3\n4\n",
      new     => "1\n2\nX\n3\nY\n4\n",
      spec    => undef,
      index   => undef,
    },
    { name    => 'no newline: replace last line',
      old     => "1\n2\n3",
      new     => "1\n2\nthree",
      spec    => undef,
      index   => undef,
    },
    { name    => 'no newline: delete last line',
      old     => "1\n2\n3",
      new     => "1\n2\n",
      spec    => '-3',
      index   => "1\n2\n",
    },
    { name    => 'no newline: append after last line',
      old     => "1\n2",
      new     => "1\n2\nx",
      spec    => undef,
      index   => undef,
    },
    { name    => 'staged addition keeps its anchor despite unstaged neighbour',
      old     => "1\n2\n3\n4\n5\n6\n7\n8\n9\n10\n",
      new     => "1\n2\nA1\nA2\n3\n5\n6\n7\n8\n9\n10\n",
      spec    => '4',
      index   => "1\n2\nA2\n3\n4\n5\n6\n7\n8\n9\n10\n",
    },
    { name    => 'two replacements in separate hunks',
      old     => join( '', map { "L$_\n" } 1 .. 20 ),
      new     => join( '', map { $_ == 4 ? "L4 new\n" : $_ == 6 ? "L6 new\n" : $_ == 10 ? () : $_ == 15 ? "L15 new\n" : "L$_\n" } 1 .. 20 ),
      spec    => '-4,4,-6,6',
      index   => join( '', map { $_ == 4 ? "L4 new\n" : $_ == 6 ? "L6 new\n" : "L$_\n" } 1 .. 20 ),
    },
);

for my $scenario ( @scenarios ) {
    scenario_ok( $scenario->{name}, $scenario->{old}, $scenario->{new}, $scenario->{spec}, $scenario->{index} );
}

diag $git;
done_testing;
