use strict ;
use warnings ;
use Test::More ;
use File::Temp qw(tempdir) ;
use File::Path qw(make_path) ;
use File::Copy qw(copy) ;
use Cwd        qw(getcwd) ;
my $root = getcwd() ;
my $dir  = tempdir( CLEANUP => 1 ) ;
make_path( "$dir/bin", "$dir/scripts" ) ;
for my $name (qw(publish.sh security-sign.sh)) { copy( "scripts/$name", "$dir/scripts/$name" ) or die $! ; }

sub write_file {
  my ( $path, $text ) = @_ ;
  open my $fh, '>', $path or die $! ;
  print {$fh} $text ;
  close $fh or die $! ;
}
chmod 0755, "$dir/scripts/security-sign.sh" or die $! ;
write_file( "$dir/bin/docker", <<'SH' ) ;
#!/bin/sh
printf 'docker %s\n' "$*" >> "$CALL_LOG"
if [ "$3" = inspect ]; then printf 'Digest: sha256:%064d\n' 0; fi
SH
write_file( "$dir/bin/cosign", <<'SH' ) ;
#!/bin/sh
printf 'cosign %s\n' "$*" >> "$CALL_LOG"
if [ "$1" = verify ] && [ "${REJECT_SIGNATURE:-0}" = 1 ]; then exit 7; fi
printf '{}\n'
SH
write_file( "$dir/bin/sleep", "#!/bin/sh\nexit 0\n" ) ;
chmod 0755, "$dir/bin/docker", "$dir/bin/cosign", "$dir/bin/sleep" or die $! ;
write_file( "$dir/amd64",              'sha256:' . ( 'a' x 64 ) ) ;
write_file( "$dir/arm64",              'sha256:' . ( 'b' x 64 ) ) ;
write_file( "$dir/perl-versions.conf", "5.44.0|stable|fixture\n" ) ;
local $ENV{PATH}                           = "$dir/bin:$ENV{PATH}" ;
local $ENV{CALL_LOG}                       = "$dir/calls" ;
local $ENV{DOCKERHUB_USERNAME}             = 'fixture' ;
local $ENV{PERL_VERSION}                   = '5.44.0' ;
local $ENV{PUBLISH_TIMESTAMP}              = '2026-12-19_120000' ;
local $ENV{RELEASE_TAG}                    = 'v0.14.2' ;
local $ENV{PUBLISH_COSIGN_IDENTITY}        = 'https://github.com/fixture/workflow@refs/tags/v0.14.2' ;
local $ENV{ACTIONS_ID_TOKEN_REQUEST_URL}   = 'fixture' ;
local $ENV{ACTIONS_ID_TOKEN_REQUEST_TOKEN} = 'fixture' ;

sub calls {
  open my $fh, '<', "$dir/calls" or die $! ;
  my $text = do { local $/ ; <$fh>  } ; close $fh or die $! ; return $text ;
}
chdir $dir or die $! ;
is system( 'sh', 'scripts/publish.sh', 'manifest', 'perl', 'amd64', 'arm64' ) >> 8, 0, 'signed index promoted' ;
like calls(), qr/cosign verify[^\n]*\n.*docker buildx imagetools create --tag fixture\/perl-essentials:5\.44\.0-/s, 'verification precedes alias promotion' ;
write_file( "$dir/calls", '' ) ;
local $ENV{REJECT_SIGNATURE} = 1 ;
ok system( 'sh', 'scripts/publish.sh', 'manifest', 'perl', 'amd64', 'arm64' ) != 0, 'bad signature blocks promotion' ;
unlike calls(), qr/--tag fixture\/perl-essentials:5\.44\.0-/, 'moving aliases untouched on failed verification' ;
chdir $root or die $! ;
done_testing ;
