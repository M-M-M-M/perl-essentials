#!/usr/bin/env perl
use strict ;
use warnings ;
use JSON::PP ;
use Getopt::Long qw(GetOptions) ;
use Time::Local  qw(timegm) ;
my ( $register, $render, $report, $digest, $platform, $today ) = ('security/risk-register.json') ;
GetOptions( 'register=s' => \$register, 'render' => \$render, 'report=s' => \$report, 'digest=s' => \$digest, 'platform=s' => \$platform, 'date=s' => \$today ) or die "Invalid risk command options\n" ;

sub read_json {
  my ($path) = @_ ;
  open my $fh, '<:encoding(UTF-8)', $path or die "Cannot read $path: $!\n" ;
  my $text = do { local $/ ; <$fh>  } ; close $fh or die "Cannot close $path: $!\n" ;
  return JSON::PP->new->decode($text) ;
}

sub day {
  my ($date) = @_ ;
  $date =~ /\A(\d{4})-(\d{2})-(\d{2})\z/ or die "Invalid review date: $date\n" ;
  return timegm( 0, 0, 0, $3, $2 - 1, $1 ) ;
}
my $data = read_json($register) ;
die "Unsupported risk register\n" unless $data->{schema_version} == 1 && ref( $data->{decisions} ) eq 'ARRAY' && @{ $data->{decisions} } ;
for my $decision ( @{ $data->{decisions} } ) {
  for my $field (qw(id decision owner review_by reason evidence)) { die "Missing risk field: $field\n" unless $decision->{$field} ; }
  die "Unsupported risk decision\n" unless $decision->{decision} eq 'accepted_risk' ;
  day( $decision->{review_by} ) ;
  die "Empty risk scope\n" unless ref( $decision->{scope} ) eq 'ARRAY' && @{ $decision->{scope} } ;
  for my $scope ( @{ $decision->{scope} } ) {
    die "Invalid image scope\n" unless $scope->{variant} && $scope->{platform} =~ m{\Alinux/(?:amd64|arm64)\z} && $scope->{image_digest} =~ /\Asha256:[0-9a-f]{64}\z/ ;
  }
}
if ($render) {
  print "# Security risk register\n\nGenerated from [risk-register.json](risk-register.json); edit the JSON and regenerate.\n\nAccepted risks do not suppress findings. New digests, reported corrections and review deadlines require maintainer review.\n" ;
  for my $decision ( @{ $data->{decisions} } ) {
    print "\n## $decision->{id}\n\nDecision: $decision->{decision}  \nOwner: $decision->{owner}  \nReview by: $decision->{review_by}\n\n$decision->{reason}\n\nEvidence: [SECURITY.md]($decision->{evidence})\n\n<!-- markdownlint-disable MD013 -->\n\n| Variant | Platform | Exact image manifest digest |\n| --- | --- | --- |\n" ;
    for my $scope ( @{ $decision->{scope} } ) { print "| $scope->{variant} | $scope->{platform} | `$scope->{image_digest}` |\n" ; }
  }
  exit 0 ;
}
$today ||= sprintf '%04d-%02d-%02d', (gmtime)[5] + 1900, (gmtime)[4] + 1, (gmtime)[3] ;
my @warnings ;
for my $decision ( @{ $data->{decisions} } ) {
  my $days = ( day( $decision->{review_by} ) - day($today) ) / 86400 ;
  push @warnings, "$decision->{id}: review due $decision->{review_by}" if $days <= 7 ;
}
my ( $findings, $fixed ) = ( 0, 0 ) ;
if ($report) {
  die "Report requires digest and platform\n" unless $digest && $platform ;
  my $scan = read_json($report) ;
  die "Invalid or empty Trivy report\n" unless $scan->{SchemaVersion} == 2 && ref( $scan->{Results} ) eq 'ARRAY' && @{ $scan->{Results} } ;
  my $covered = grep { my $d = $_ ; grep { $_->{image_digest} eq $digest && $_->{platform} eq $platform } @{ $d->{scope} } } @{ $data->{decisions} } ;
  push @warnings, "Image digest requires a new risk review: $digest ($platform)" unless $covered ;
  for my $result ( @{ $scan->{Results} } ) {
    for my $finding ( @{ $result->{Vulnerabilities} || [] } ) { ++$findings ; ++$fixed if $finding->{FixedVersion} ; }
  }
  push @warnings, "$fixed findings have a reported corrective version; verify repository availability and remediate" if $fixed ;
}
print JSON::PP->new->canonical->pretty->encode( { date => $today, findings => $findings, with_reported_fix => $fixed, review_required => \@warnings } ) ;
exit( @warnings ? 1 : 0 ) ;
