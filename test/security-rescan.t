use strict ;
use warnings ;
use Test::More ;
use File::Temp qw(tempdir) ;
use File::Copy qw(copy) ;
use File::Path qw(make_path) ;
use Cwd        qw(getcwd) ;
my $dir = tempdir( CLEANUP => 1 ) ;
my $cwd = getcwd() ;
make_path( "$dir/bin", "$dir/scripts", "$dir/security" ) ;
for my $name (qw(security-risk.pl security-rescan.sh)) { copy( "scripts/$name", "$dir/scripts/$name" ) or die $! ; }
copy( 'security/risk-register.json', "$dir/security/risk-register.json" ) or die $! ;

for my $tool (qw(docker trivy)) {
  open my $fh, '>', "$dir/bin/$tool" or die $! ;
  print {$fh} $tool eq 'docker' ? <<'DOCKER' : <<'TRIVY';
#!/bin/sh
printf '{"manifests":[{"digest":"sha256:ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff","platform":{"os":"linux","architecture":"arm64"}}]}'
DOCKER
#!/bin/sh
if [ "$1" = --version ]; then echo fixture; exit 0; fi
printf '%s\n' "$*" > "$RESCAN_LOG"
if [ "${FAIL_SCAN:-0}" = 1 ]; then exit 7; fi
while [ "$#" -gt 0 ]; do
    if [ "$1" = --output ]; then shift; output=$1; fi
    shift
done
printf '{"SchemaVersion":2,"Results":[{"Type":"debian"}]}' > "$output"
TRIVY
  close $fh or die $! ; chmod 0755, "$dir/bin/$tool" or die $! ;
}
local $ENV{PATH}       = "$dir/bin:$ENV{PATH}" ;
local $ENV{RESCAN_LOG} = "$dir/calls" ;
chdir $dir or die $! ;
is system( 'sh', 'scripts/security-rescan.sh', '5.44.0', 'linux/arm64', 'out' ) >> 8, 1, 'unapproved published digest triggers review' ;
open my $fh, '<', "$dir/calls" or die $! ;
my $call = do { local $/ ; <$fh>  } ; close $fh or die $! ;
like $call, qr/--platform linux\/arm64/,                       'published target platform explicit' ;
like $call, qr/--ignorefile/,                                  'raw report does not apply ignore list' ;
like $call, qr/perlessentials\/perl-essentials\@sha256:f{64}/, 'scan uses resolved immutable digest' ;
local $ENV{FAIL_SCAN} = 1 ;
is system( 'sh', 'scripts/security-rescan.sh', '5.44.0', 'linux/arm64', 'failed' ) >> 8, 7, 'technical scanner error propagated' ;
chdir $cwd or die $! ;
open my $workflow_file, '<', '.github/workflows/security-rescan.yml' or die $! ;
my $workflow = do { local $/ ; <$workflow_file>  } ; close $workflow_file or die $! ;
open my $versions, '<', 'perl-versions.conf' or die $! ;

while ( my $line = <$versions> ) {
  next if $line =~ /^#/ || $line !~ /\S/ ;
  my ($version) = split /\|/, $line ;
  like $workflow, qr/\Q$version\E/, "weekly matrix covers Perl $version" ;
}
close $versions or die $! ;
like $workflow, qr/retention-days: 7/, 'weekly diagnostics retained seven days' ;
done_testing ;
