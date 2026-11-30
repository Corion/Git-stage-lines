#!perl
use 5.020;
use feature 'signatures'; no warnings 'experimental::signatures';
use Test2::V0 '-no_srand';

# Fixture lines use the format sign:line:pos:text
# sign  - '-' (deleted from the index) or '+' (added in the work tree)
# line  - line number as shown by "git-stage-lines diff" (index line for '-',
#         work tree line for '+')
# pos   - position in the index file: a '-' item occupies [pos,pos],
#         a '+' item is inserted before index line pos
# A "\ No newline at end of file" line marks the preceding item as
# lacking a trailing newline, like in a git diff.
#
# Expected patches match what git itself generates for the staged result
# (git diff-files --unified=0 / git diff --cached --unified=0).

my @tests = (
    { name => 'add lines at end',
      selections => ["-68","188-246"],
      lines => <<'EOL',
-:68:68:sub handle_apply( $file ) {
+:188:189:sub handle_stage( $file, @specs ) {
+:189:189:    my @diff = as_diff( $file );
+:190:189:    my %stage;
+:191:189:
+:192:189:    for my $spec (@specs) {
+:193:189:        # expand ranges
+:194:189:        my @ranges;
+:195:189:        if( $spec =~ /^([+-]?)(\d+)-(\d+)/ ) {
+:196:189:            my $prefix = $1 || '+';
+:197:189:            push @ranges, map { "$prefix$_" } $2...$3;
+:198:189:
+:199:189:        } elsif( $spec =~ /^([+-]?)(\d+)/ ) {
+:200:189:            my $prefix = $1 || '+';
+:201:189:            push @ranges, "$prefix$2";
+:202:189:
+:203:189:        } else {
+:204:189:            die "Cannot decode line specification from '$spec'\n";
+:205:189:        }
+:206:189:
+:207:189:        @stage{ @ranges } = ((1) x @ranges);
+:208:189:    }
+:209:189:
+:210:189:    my @stage;
+:211:189:    my $lineadj = 0;
+:212:189:    for my $item( @diff ) {
+:213:189:        my $spec = $item->[0] . $item->[1];
+:214:189:        if( $stage{ "$spec" }) {
+:215:189:            if( $item->[0] eq '+' ) {
+:216:189:                push @stage, [$item->[0], $item->[1]+$lineadj, $item->[2]];
+:217:189:            } else {
+:218:189:                push @stage, $item;
+:219:189:            }
+:220:189:        } elsif( $item->[0] eq '+' ) {
+:221:189:            $lineadj--
+:222:189:        } else {
+:223:189:            $lineadj++
+:224:189:        };
+:225:189:    }
+:226:189:
+:227:189:    my $patch = join "", map { "$_\n" } as_patch( $file, @stage );
+:228:189:
+:229:189:    if( $dry_run ) {
+:230:189:        say $patch;
+:231:189:    } else {
+:232:189:
+:233:189:        open my $git_check, '|-', git => 'apply','--check', '--cached', '--unidiff-zero', '-'
+:234:189:            or die "$!";
+:235:189:        print $git_check $patch;
+:236:189:        close $git_check or die "$!";
+:237:189:        if( $? ) { exit $? };
+:238:189:
+:239:189:        if( ! $check_only ) {
+:240:189:            open my $git_apply, '|-', git => 'apply','--cached', '--unidiff-zero', '-'
+:241:189:                or die "$!";
+:242:189:            print $git_apply $patch;
+:243:189:            close $git_apply or die "$!";
+:244:189:            if( $? ) { exit $? };
+:245:189:        }
+:246:189:    }
EOL
        expected => <<'PATCH'
diff --git a/add lines at end b/add lines at end
--- a/add lines at end
+++ b/add lines at end
@@ -68 +67,0 @@
-sub handle_apply( $file ) {
@@ -188,0 +188,59 @@
+sub handle_stage( $file, @specs ) {
+    my @diff = as_diff( $file );
+    my %stage;
+
+    for my $spec (@specs) {
+        # expand ranges
+        my @ranges;
+        if( $spec =~ /^([+-]?)(\d+)-(\d+)/ ) {
+            my $prefix = $1 || '+';
+            push @ranges, map { "$prefix$_" } $2...$3;
+
+        } elsif( $spec =~ /^([+-]?)(\d+)/ ) {
+            my $prefix = $1 || '+';
+            push @ranges, "$prefix$2";
+
+        } else {
+            die "Cannot decode line specification from '$spec'\n";
+        }
+
+        @stage{ @ranges } = ((1) x @ranges);
+    }
+
+    my @stage;
+    my $lineadj = 0;
+    for my $item( @diff ) {
+        my $spec = $item->[0] . $item->[1];
+        if( $stage{ "$spec" }) {
+            if( $item->[0] eq '+' ) {
+                push @stage, [$item->[0], $item->[1]+$lineadj, $item->[2]];
+            } else {
+                push @stage, $item;
+            }
+        } elsif( $item->[0] eq '+' ) {
+            $lineadj--
+        } else {
+            $lineadj++
+        };
+    }
+
+    my $patch = join "", map { "$_\n" } as_patch( $file, @stage );
+
+    if( $dry_run ) {
+        say $patch;
+    } else {
+
+        open my $git_check, '|-', git => 'apply','--check', '--cached', '--unidiff-zero', '-'
+            or die "$!";
+        print $git_check $patch;
+        close $git_check or die "$!";
+        if( $? ) { exit $? };
+
+        if( ! $check_only ) {
+            open my $git_apply, '|-', git => 'apply','--cached', '--unidiff-zero', '-'
+                or die "$!";
+            print $git_apply $patch;
+            close $git_apply or die "$!";
+            if( $? ) { exit $? };
+        }
+    }
PATCH
    },
    { name => 'single-line',
      selections => ["4","-4"],
      lines => <<'EOL',
-:4:4:use JSON::Tiny;
+:4:5:use JSON::Tiny 'encode_json';
EOL
        expected => <<'PATCH'
diff --git a/single-line b/single-line
--- a/single-line
+++ b/single-line
@@ -4 +4 @@
-use JSON::Tiny;
+use JSON::Tiny 'encode_json';
PATCH
    },
    { name => 'single-line-apart',
      selections => ["5","-4"],
      lines => <<'EOL',
-:4:4:use JSON::Tiny;
+:4:5:use Some::Other;
+:5:5:use JSON::Tiny 'encode_json';
+:6:5:use Even::Better;
EOL
        expected => <<'PATCH'
diff --git a/single-line-apart b/single-line-apart
--- a/single-line-apart
+++ b/single-line-apart
@@ -4 +4 @@
-use JSON::Tiny;
+use JSON::Tiny 'encode_json';
PATCH
    },
    { name => 'single-line-del-before',
      selections => ["3","-4"],
      lines => <<'EOL',
-:2:2:Line2
-:3:3:Line3
-:4:4:use JSON::Tiny;
+:2:5:use Some::Other;
+:3:5:use JSON::Tiny 'encode_json';
+:4:5:use Even::Better;
EOL
        expected => <<'PATCH'
diff --git a/single-line-del-before b/single-line-del-before
--- a/single-line-del-before
+++ b/single-line-del-before
@@ -4 +4 @@
-use JSON::Tiny;
+use JSON::Tiny 'encode_json';
PATCH
    },
    { name => 'single-line-add-del-before',
      selections => ["6","-4"],
      lines => <<'EOL',
-:2:2:#@
+:3:3:# another comment
-:4:4:use JSON::Tiny;
+:4:5:use feature 'signatures'; no warnings 'experimental::signatures';
+:5:5:use File::Temp 'tempfile';
+:6:5:use JSON::Tiny 'encode_json';
-:49:49:    'json' => \my $output_json,
+:51:50:    'json'      => \my $output_json,
EOL
        expected => <<'PATCH'
diff --git a/single-line-add-del-before b/single-line-add-del-before
--- a/single-line-add-del-before
+++ b/single-line-add-del-before
@@ -4 +4 @@
-use JSON::Tiny;
+use JSON::Tiny 'encode_json';
PATCH
    },
    { name => 'first-hunk',
      selections => ["3","-4"],
      lines => <<'EOL',
-:2:2:Line2
-:3:3:Line3
-:4:4:use JSON::Tiny;
+:2:5:use Some::Other;
+:3:5:use JSON::Tiny 'encode_json';
+:4:5:use Even::Better;
EOL
        expected => <<'PATCH'
diff --git a/first-hunk b/first-hunk
--- a/first-hunk
+++ b/first-hunk
@@ -4 +4 @@
-use JSON::Tiny;
+use JSON::Tiny 'encode_json';
PATCH
    },
    { name => 'add-two-hunks',
      selections => ["5","9"],
      lines => <<'EOL',
+:3:3:Line2.a
+:4:3:Line2.b
+:5:3:Line2.c
+:8:5:Line4.a
+:9:5:Line4.b
+:10:5:Line4.c
EOL
        expected => <<'PATCH'
diff --git a/add-two-hunks b/add-two-hunks
--- a/add-two-hunks
+++ b/add-two-hunks
@@ -2,0 +3 @@
+Line2.c
@@ -4,0 +6 @@
+Line4.b
PATCH
    },
    { name => 'all-changes-staged matches git diff-files',
      selections => ["-2","-4","6","7"],
      lines => <<'EOL',
-:2:2:a2
-:4:4:a4
+:6:8:N1
+:7:8:N2
EOL
        expected => <<'PATCH'
diff --git a/all-changes-staged matches git diff-files b/all-changes-staged matches git diff-files
--- a/all-changes-staged matches git diff-files
+++ b/all-changes-staged matches git diff-files
@@ -2 +1,0 @@
-a2
@@ -4 +2,0 @@
-a4
@@ -7,0 +6,2 @@
+N1
+N2
PATCH
    },
    { name => 'deletions-only staged',
      selections => ["-2","-4"],
      lines => <<'EOL',
-:2:2:a2
-:4:4:a4
+:6:8:N1
+:7:8:N2
EOL
        expected => <<'PATCH'
diff --git a/deletions-only staged b/deletions-only staged
--- a/deletions-only staged
+++ b/deletions-only staged
@@ -2 +1,0 @@
-a2
@@ -4 +2,0 @@
-a4
PATCH
    },
    { name => 'additions-only staged',
      selections => ["6","7"],
      lines => <<'EOL',
-:2:2:a2
-:4:4:a4
+:6:8:N1
+:7:8:N2
EOL
        expected => <<'PATCH'
diff --git a/additions-only staged b/additions-only staged
--- a/additions-only staged
+++ b/additions-only staged
@@ -7,0 +8,2 @@
+N1
+N2
PATCH
    },
    { name => 'deletion-at-start',
      selections => ["-1"],
      lines => <<'EOL',
-:1:1:first line
EOL
        expected => <<'PATCH'
diff --git a/deletion-at-start b/deletion-at-start
--- a/deletion-at-start
+++ b/deletion-at-start
@@ -1 +0,0 @@
-first line
PATCH
    },
    { name => 'insertion-at-start',
      selections => ["1"],
      lines => <<'EOL',
+:1:1:top line
EOL
        expected => <<'PATCH'
diff --git a/insertion-at-start b/insertion-at-start
--- a/insertion-at-start
+++ b/insertion-at-start
@@ -0,0 +1 @@
+top line
PATCH
    },
    { name => 'insert-before-deletion both staged',
      selections => ["2","-2"],
      lines => <<'EOL',
-:2:2:old line two
+:2:3:X
EOL
        expected => <<'PATCH'
diff --git a/insert-before-deletion both staged b/insert-before-deletion both staged
--- a/insert-before-deletion both staged
+++ b/insert-before-deletion both staged
@@ -2 +2 @@
-old line two
+X
PATCH
    },
    { name => 'insert-before-deletion add only',
      selections => ["2"],
      lines => <<'EOL',
-:2:2:old line two
+:2:3:X
EOL
        expected => <<'PATCH'
diff --git a/insert-before-deletion add only b/insert-before-deletion add only
--- a/insert-before-deletion add only
+++ b/insert-before-deletion add only
@@ -2,0 +3 @@
+X
PATCH
    },
    { name => 'insert-before-deletion del only',
      selections => ["-2"],
      lines => <<'EOL',
-:2:2:old line two
+:2:3:X
EOL
        expected => <<'PATCH'
diff --git a/insert-before-deletion del only b/insert-before-deletion del only
--- a/insert-before-deletion del only
+++ b/insert-before-deletion del only
@@ -2 +1,0 @@
-old line two
PATCH
    },
    { name => 'no-newline both sides',
      selections => ["-3","3"],
      lines => <<'EOL',
-:3:3:3
\ No newline at end of file
+:3:4:three
\ No newline at end of file
EOL
        expected => <<'PATCH'
diff --git a/no-newline both sides b/no-newline both sides
--- a/no-newline both sides
+++ b/no-newline both sides
@@ -3 +3 @@
-3
\ No newline at end of file
+three
\ No newline at end of file
PATCH
    },
    { name => 'no-newline delete only',
      selections => ["-3"],
      lines => <<'EOL',
-:3:3:3
\ No newline at end of file
+:3:4:three
\ No newline at end of file
EOL
        expected => <<'PATCH'
diff --git a/no-newline delete only b/no-newline delete only
--- a/no-newline delete only
+++ b/no-newline delete only
@@ -3 +2,0 @@
-3
\ No newline at end of file
PATCH
    },
    { name => 'unstaged add before staged add keeps anchor',
      selections => ["4"],
      lines => <<'EOL',
+:3:3:A1
+:4:3:A2
-:4:4:4
EOL
        expected => <<'PATCH'
diff --git a/unstaged add before staged add keeps anchor b/unstaged add before staged add keeps anchor
--- a/unstaged add before staged add keeps anchor
+++ b/unstaged add before staged add keeps anchor
@@ -2,0 +3 @@
+A2
PATCH
    },
    { name => 'three deletion hunks accumulate delta',
      selections => ["-2","-5","-8"],
      lines => <<'EOL',
-:2:2:two
-:5:5:five
-:8:8:eight
EOL
        expected => <<'PATCH'
diff --git a/three deletion hunks accumulate delta b/three deletion hunks accumulate delta
--- a/three deletion hunks accumulate delta
+++ b/three deletion hunks accumulate delta
@@ -2 +1,0 @@
-two
@@ -5 +3,0 @@
-five
@@ -8 +5,0 @@
-eight
PATCH
    },
    { name => 'interleaved hunks accumulate delta',
      selections => ["3","4","-6","11"],
      lines => <<'EOL',
+:3:3:x
+:4:3:y
-:6:6:six
+:11:10:z
EOL
        expected => <<'PATCH'
diff --git a/interleaved hunks accumulate delta b/interleaved hunks accumulate delta
--- a/interleaved hunks accumulate delta
+++ b/interleaved hunks accumulate delta
@@ -2,0 +3,2 @@
+x
+y
@@ -6 +7,0 @@
-six
@@ -9,0 +11 @@
+z
PATCH
    },
);

require './script/git-stage-lines';

sub patch_ok( $lines, $selections, $expected, $name ) {
    my @diff;
    for my $line ( split /\n/, $lines ) {
        if( $line =~ /^\\ No newline at end of file/ ) {
            die "No preceding diff line for '$line'" unless @diff;
            $diff[-1]->[4] = 1;
        } elsif( $line =~ /^([-+]):(\d+):(\d+):(.*)\z/ ) {
            push @diff, [$1,$2,$3,$4,undef];
        } else {
            die "Malformed test line: '$_'";
        };
    }
    my @stage = main::as_staged( $name, \@diff, $selections->@* );
    my $patch = [main::as_patch( $name, @stage )];
    is $patch, [ split /\n/, $expected ], $name;
}

for my $test (@tests) {
    patch_ok( $test->{lines}, $test->{selections}, $test->{expected}, $test->{name});
}

done_testing;
