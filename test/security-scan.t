use strict ;
use warnings ;
use Test::More ;
use File::Temp qw(tempdir) ;
use Cwd        qw(abs_path) ;
my $dir    = tempdir( CLEANUP => 1 ) ;
my $script = abs_path('scripts/security-scan.sh') ;
for my $tool (qw(docker trivy)) {
  open my $fh, '>', "$dir/$tool" or die $! ;
  print {$fh} $tool eq 'docker' ? "#!/bin/sh\nprintf '{}\\n'\n" : <<'SH';
#!/bin/sh
if [ "$1" = --version ]; then echo test-version; exit 0; fi
if [ "${SCAN_FAIL:-0}" = 1 ]; then exit 7; fi
while [ "$#" -gt 0 ]; do
    if [ "$1" = --output ]; then shift; output=$1; fi
    shift
done
printf '%s' "${SCAN_REPORT}" > "$output"
SH
  close $fh or die $! ;
  chmod 0755, "$dir/$tool" or die $! ;
}
local $ENV{PATH}        = "$dir:$ENV{PATH}" ;
local $ENV{SCAN_REPORT} = '{"SchemaVersion":2,"Results":[{"Type":"debian","Vulnerabilities":[{"Severity":"CRITICAL"}]}]}' ;
is system( 'sh', $script ) >> 8, 2, 'missing image rejected' ;
is system( 'sh', $script, 'fixture', "$dir/report" ) >> 8, 0, 'findings remain informational' ;
ok -s "$dir/report/raw.json", 'raw report retained' ;
$ENV{SCAN_REPORT} = '{"SchemaVersion":2,"Results":[]}' ;
ok system( 'sh', $script, 'fixture', "$dir/empty" ) != 0, 'empty scan rejected' ;
$ENV{SCAN_FAIL} = 1 ;
is system( 'sh', $script, 'fixture', "$dir/failed" ) >> 8, 7, 'scanner failure propagated' ;
done_testing ;
