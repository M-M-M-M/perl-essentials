use strict ;
use warnings ;
use Test::More ;
use File::Temp qw(tempdir) ;
use JSON::PP ;
my $dir = tempdir( CLEANUP => 1 ) ;

sub read_json {
  my ($path) = @_ ;
  open my $fh, '<', $path or die $! ;
  my $value = decode_json( do { local $/ ; <$fh>  } ) ; close $fh or die $! ; return $value ;
}
my $register = read_json('security/risk-register.json') ;
my $scope    = $register->{decisions}[0]{scope}[0] ;
my $render   = qx{perl scripts/security-risk.pl --render} ;
is $? >> 8, 0, 'human register generated' ;
for my $target ( @{ $register->{decisions}[0]{scope} } ) { like $render, qr/\Q$target->{image_digest}\E/, 'approved image listed in readable view' ; }
open my $view, '<', 'security/risk-register.md' or die $! ;
my $markdown = do { local $/ ; <$view>  } ; close $view or die $! ;

for my $field (qw(id owner review_by)) {
  like $markdown, qr/\Q$register->{decisions}[0]{$field}\E/, "Markdown displays current $field" ;
}
my @view_digests = sort $markdown =~ /sha256:[0-9a-f]{64}/g ;
my @json_digests = sort map { $_->{image_digest} } @{ $register->{decisions}[0]{scope} } ;
is_deeply \@view_digests, \@json_digests, 'Markdown and JSON agree on exact risk scope' ;

sub check {
  my ( $scan, $digest, $date ) = @_ ;
  open my $fh, '>', "$dir/report.json" or die $! ;
  print {$fh} encode_json($scan) ; close $fh or die $! ;
  my @cmd = ( 'perl', 'scripts/security-risk.pl', '--report', "$dir/report.json", '--digest', $digest, '--platform', $scope->{platform}, '--date', $date ) ;
  open my $saved, '>&', \*STDOUT           or die $! ;
  open STDOUT,    '>',  "$dir/output.json" or die $! ;
  my $status = system(@cmd) >> 8 ;
  open STDOUT, '>&', $saved or die $! ; close $saved or die $! ;
  return $status ;
}
my $scan = { SchemaVersion => 2, Results => [ { Type => 'debian', Vulnerabilities => [ { Severity => 'CRITICAL', VulnerabilityID => 'CVE-FIXTURE', Title => "Unicode \x{263a}" } ] } ] } ;
is check( $scan, $scope->{image_digest}, '2026-12-19' ), 0, 'accepted unfixed finding stays visible without review warning' ;
is read_json("$dir/output.json")->{findings},            1, 'accepted finding still counted' ;
$scan->{Results}[0]{Vulnerabilities}[0]{FixedVersion} = '7.8.9' ;
is check( $scan, $scope->{image_digest}, '2026-12-19' ), 1, 'reported corrective version requires review' ;
delete $scan->{Results}[0]{Vulnerabilities}[0]{FixedVersion} ;
is check( $scan, 'sha256:' . ( 'f' x 64 ), '2026-12-19' ), 1, 'new digest is not automatically accepted' ;
is check( $scan, $scope->{image_digest},   '2027-01-05' ), 1, 'review due within seven days flagged' ;
is check( $scan, $scope->{image_digest},   '2027-01-12' ), 1, 'expired decision flagged' ;
ok check( { SchemaVersion => 2, Results => [] }, $scope->{image_digest}, '2026-12-19' ) != 0, 'empty report rejected' ;
done_testing ;
