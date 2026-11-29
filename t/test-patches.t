#!perl
use 5.020;
use feature 'signatures'; no warnings 'experimental::signatures';
use Test2::V0 '-no_srand';

my @tests = (
    { name => 'add lines at end',
      selections => ["-68","188-246"],
      lines => <<'EOL',
-:68:sub handle_apply( $file ) {
+:188:sub handle_stage( $file, @specs ) {
+:189:    my @diff = as_diff( $file );
+:190:    my %stage;
+:191:
+:192:    for my $spec (@specs) {
+:193:        # expand ranges
+:194:        my @ranges;
+:195:        if( $spec =~ /^([+-]?)(\d+)-(\d+)/ ) {
+:196:            my $prefix = $1 || '+';
+:197:            push @ranges, map { "$prefix$_" } $2...$3;
+:198:
+:199:        } elsif( $spec =~ /^([+-]?)(\d+)/ ) {
+:200:            my $prefix = $1 || '+';
+:201:            push @ranges, "$prefix$2";
+:202:
+:203:        } else {
+:204:            die "Cannot decode line specification from '$spec'\n";
+:205:        }
+:206:
+:207:        @stage{ @ranges } = ((1) x @ranges);
+:208:    }
+:209:
+:210:    my @stage;
+:211:    my $lineadj = 0;
+:212:    for my $item( @diff ) {
+:213:        my $spec = $item->[0] . $item->[1];
+:214:        if( $stage{ "$spec" }) {
+:215:            if( $item->[0] eq '+' ) {
+:216:                push @stage, [$item->[0], $item->[1]+$lineadj, $item->[2]];
+:217:            } else {
+:218:                push @stage, $item;
+:219:            }
+:220:        } elsif( $item->[0] eq '+' ) {
+:221:            $lineadj--
+:222:        } else {
+:223:            $lineadj++
+:224:        };
+:225:    }
+:226:
+:227:    my $patch = join "", map { "$_\n" } as_patch( $file, @stage );
+:228:
+:229:    if( $dry_run ) {
+:230:        say $patch;
+:231:    } else {
+:232:
+:233:        open my $git_check, '|-', git => 'apply','--check', '--cached', '--unidiff-zero', '-'
+:234:            or die "$!";
+:235:        print $git_check $patch;
+:236:        close $git_check or die "$!";
+:237:        if( $? ) { exit $? };
+:238:
+:239:        if( ! $check_only ) {
+:240:            open my $git_apply, '|-', git => 'apply','--cached', '--unidiff-zero', '-'
+:241:                or die "$!";
+:242:            print $git_apply $patch;
+:243:            close $git_apply or die "$!";
+:244:            if( $? ) { exit $? };
+:245:        }
+:246:    }
EOL
        expected => <<'PATCH'
diff --git a/add lines at end b/add lines at end
--- a/add lines at end
+++ b/add lines at end
@@ -68 +188,59 @@
-sub handle_apply( $file ) {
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
-:4:use JSON::Tiny;
+:4:use JSON::Tiny 'encode_json';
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
-:4:use JSON::Tiny;
+:4:use Some::Other;
+:5:use JSON::Tiny 'encode_json';
+:6:use Even::Better;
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
-:2:Line2
-:3:Line3
-:4:use JSON::Tiny;
+:2:use Some::Other;
+:3:use JSON::Tiny 'encode_json';
+:4:use Even::Better;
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
-:2:#@
+:3:# another comment
-:4:use JSON::Tiny;
+:4:use feature 'signatures'; no warnings 'experimental::signatures';
+:5:use File::Temp 'tempfile';
+:6:use JSON::Tiny 'encode_json';
-:49:    'json' => \my $output_json,
+:51:    'json'      => \my $output_json,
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
-:2:Line2
-:3:Line3
-:4:use JSON::Tiny;
+:2:use Some::Other;
+:3:use JSON::Tiny 'encode_json';
+:4:use Even::Better;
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
+:3:Line2.a
+:4:Line2.b
+:5:Line2.c
+:8:Line4.a
+:9:Line4.b
+:10:Line4.c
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
);

require './script/git-stage-lines';

sub patch_ok( $lines, $selections, $expected, $name ) {
    my @diff = map {
        /^([-+]):(\d+):(.*)\z/ or die "Malformed test line: '$_'";
        [$1,$2,$3]
    } split /\n/, $lines;
    my @stage = main::as_staged( $name, \@diff, $selections->@* );
    my $patch = [main::as_patch( $name, @stage )];
    is $patch, [ split /\n/, $expected ], $name;
}

for my $test (@tests) {
    patch_ok( $test->{lines}, $test->{selections}, $test->{expected}, $test->{name});
}

done_testing;
