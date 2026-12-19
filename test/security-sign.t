use strict ;
use warnings ;
use Test::More ;
ok -x 'scripts/security-sign.sh', 'signing entrypoint exists' ;
is system('sh scripts/security-sign.sh >/dev/null 2>&1') >> 8, 2, 'missing digest rejected' ;
use File::Temp qw(tempdir) ;
use Cwd        qw(abs_path) ;
my $dir    = tempdir( CLEANUP => 1 ) ;
my $script = abs_path('scripts/security-sign.sh') ;
open my $fake, '>', "$dir/cosign" or die $! ;
print {$fake} <<'SH';
#!/bin/sh
printf '%s\n' "$*" >> "$SIGN_LOG"
if [ "$1" = "${FAIL_COMMAND:-none}" ]; then exit "${FAIL_STATUS:-7}"; fi
if [ "$1" = verify ] && [ "${TRANSIENT:-0}" = 1 ] && [ ! -f "$SIGN_LOG.ready" ]; then
    touch "$SIGN_LOG.ready"
    exit "${TRANSIENT_STATUS:-10}"
fi
printf '{}\n'
SH
close $fake or die $! ;
chmod 0755, "$dir/cosign" or die $! ;
local $ENV{PATH}                           = "$dir:$ENV{PATH}" ;
local $ENV{SIGN_LOG}                       = "$dir/log" ;
local $ENV{ACTIONS_ID_TOKEN_REQUEST_URL}   = 'https://fixture.invalid' ;
local $ENV{ACTIONS_ID_TOKEN_REQUEST_TOKEN} = 'fixture' ;
my $image = 'registry/image@sha256:' . ( 'a' x 64 ) ;

for my $file ( [ 'sbom-image.txt', "$image\n" ], [ 'sbom.json', '{"bomFormat":"CycloneDX","components":[{"name":"fixture"}]}' ] ) {
  open my $fh, '>', "$dir/$file->[0]" or die $! ;
  print {$fh} $file->[1] ; close $fh or die $! ;
}
is system( 'sh', $script, $image, $dir, 'https://github.com/fixture/workflow@refs/heads/main' ) >> 8, 0, 'sign and attest verified' ;
{
  open my $sleep, '>', "$dir/sleep" or die $! ;
  print {$sleep} "#!/bin/sh\nexit 0\n" ;
  close $sleep or die $! ;
  chmod 0755, "$dir/sleep" or die $! ;
  local $ENV{TRANSIENT} = 1 ;
  is system( 'sh', $script, $image, $dir, 'fixture' ) >> 8, 0, 'signature discovery retried after temporary absence' ;
}
{
  local $ENV{TRANSIENT}        = 1 ;
  local $ENV{TRANSIENT_STATUS} = 1 ;
  local $ENV{SIGN_LOG}         = "$dir/identity-log" ;
  is system( 'sh', $script, $image, $dir, 'fixture' ) >> 8, 0, 'old visible identity retried until new signature appears' ;
}
local $ENV{FAIL_COMMAND} = 'verify' ;
is system( 'sh', $script, $image, $dir, 'fixture' ) >> 8, 7, 'verification failure propagated' ;
{
  local $ENV{FAIL_STATUS} = 10 ;
  is system( 'sh', $script, $image, $dir, 'fixture' ) >> 8, 10, 'persistent absence fails after bounded retries' ;
}
is system( 'sh', $script, 'registry/image:latest', $dir, 'fixture' ) >> 8, 2, 'mutable tag rejected' ;
my $other = 'registry/image@sha256:' . ( 'b' x 64 ) ;
ok system( 'sh', $script, $other, $dir, 'fixture' ) != 0, 'mismatched SBOM rejected before signing' ;
open my $log, '<', "$dir/log" or die $! ;
my $calls = do { local $/ ; <$log>  } ; close $log or die $! ;
like $calls, qr/--certificate-identity https:\/\/github.com\/fixture\/workflow/,          'exact workflow identity required' ;
like $calls, qr/--certificate-oidc-issuer https:\/\/token.actions.githubusercontent.com/, 'GitHub issuer required' ;
{
  local $ENV{FAIL_COMMAND} = 'none' ;
  local $ENV{SIGN_LOG}     = "$dir/index-log" ;
  is system( 'sh', $script, $image, "$dir/index", 'fixture', '--image-only' ) >> 8, 0, 'index signature does not require an architecture SBOM' ;
  if ( open my $index_log, '<', "$dir/index-log" ) {
    my $index_calls = do { local $/ ; <$index_log>  } ;
    close $index_log or die $! ;
    unlike $index_calls, qr/^attest /m, 'index does not attest a single-architecture SBOM' ;
  }
}
done_testing ;
