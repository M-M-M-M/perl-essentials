use strict ;
use warnings ;
use Test::More ;
use File::Temp qw(tempdir) ;
use Cwd        qw(abs_path) ;
my $dir    = tempdir( CLEANUP => 1 ) ;
my $script = abs_path('scripts/security-sbom.sh') ;
ok -f 'scripts/security-sbom.sh', 'SBOM command exists' ;
is system( 'sh', $script ) >> 8, 2, 'missing image rejected' ;

for my $tool (qw(docker trivy)) {
  open my $fh, '>', "$dir/$tool" or die $! ;
  print {$fh} $tool eq 'docker' ? "#!/bin/sh\necho sha256:fixture\n" : <<'SH';
#!/bin/sh
printf '%s\n' "$*" >> "$SBOM_CALLS"
if [ "$1" = --version ]; then echo fixture; exit 0; fi
if [ "${SBOM_FAIL:-0}" = 1 ]; then exit 7; fi
while [ "$#" -gt 0 ]; do
    if [ "$1" = --output ]; then shift; output=$1; fi
    shift
done
printf '%s' "$SBOM_REPORT" > "$output"
SH
  close $fh or die $! ;
  chmod 0755, "$dir/$tool" or die $! ;
}
local $ENV{SBOM_CALLS}  = "$dir/calls" ;
local $ENV{PATH}        = "$dir:$ENV{PATH}" ;
local $ENV{SBOM_REPORT} = '{"bomFormat":"CycloneDX","specVersion":"1.6","metadata":{"component":{"name":"fixture"}},"components":[{"name":"libxml2"}]}' ;
is system( 'sh', $script, 'fixture', "$dir/local" ) >> 8, 0, 'local image SBOM generated' ;
my $digest = 'registry/image@sha256:' . ( 'a' x 64 ) ;
is system( 'sh', $script, $digest, "$dir/remote", 'remote' ) >> 8, 0, 'published digest supported' ;
is system( 'sh', $script, $digest, "$dir/arm64", 'remote', 'linux/arm64' ) >> 8, 0, 'ARM64 remote index supported' ;
open my $calls_file, '<', "$dir/calls" or die $! ;
my $calls = do { local $/ ; <$calls_file>  } ; close $calls_file or die $! ;
like $calls, qr/--platform linux\/arm64/, 'Trivy receives target platform explicitly' ;
open my $ref, '<', "$dir/remote/sbom-image.txt" or die $! ;
chomp( my $identity = <$ref> ) ;
close $ref or die $! ;
is $identity,                                                                       $digest, 'published digest retained alongside SBOM' ;
is system( 'sh', $script, 'registry/image:latest', "$dir/mutable", 'remote' ) >> 8, 2,       'mutable remote tag rejected' ;
$ENV{SBOM_REPORT} = '{"bomFormat":"CycloneDX","specVersion":"1.6","components":[]}' ;
ok system( 'sh', $script, 'fixture', "$dir/empty" ) != 0, 'empty inventory rejected' ;
$ENV{SBOM_FAIL} = 1 ;
is system( 'sh', $script, 'fixture', "$dir/failed" ) >> 8, 7, 'Trivy failure propagated' ;
done_testing ;
