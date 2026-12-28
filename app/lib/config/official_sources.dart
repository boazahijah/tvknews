/// Official Indian government portals linked from the app so readers can
/// verify any government-related information shown in news stories.
///
/// Required by Google Play's Misleading Claims policy ("Missing Source Link
/// for Government Information"): apps that present government information must
/// link to the original official sources and state clearly that they do not
/// represent a government entity.
class OfficialSource {
  const OfficialSource({required this.label, required this.url, required this.domain});

  /// Short Tamil label shown on the link chip.
  final String label;

  /// Full official URL opened in the device browser.
  final String url;

  /// Visible domain so the link reads as a real, verifiable source.
  final String domain;
}

class OfficialSources {
  const OfficialSources._();

  static const OfficialSource governmentOfIndia = OfficialSource(
    label: 'இந்திய அரசு',
    url: 'https://www.india.gov.in/',
    domain: 'www.india.gov.in',
  );

  static const OfficialSource pib = OfficialSource(
    label: 'PIB',
    url: 'https://pib.gov.in/',
    domain: 'pib.gov.in',
  );

  static const OfficialSource electionCommission = OfficialSource(
    label: 'தேர்தல் ஆணையம்',
    url: 'https://www.eci.gov.in/',
    domain: 'www.eci.gov.in',
  );

  static const OfficialSource myGov = OfficialSource(
    label: 'MyGov',
    url: 'https://www.mygov.in/',
    domain: 'www.mygov.in',
  );

  static const OfficialSource meity = OfficialSource(
    label: 'MeitY',
    url: 'https://www.meity.gov.in/',
    domain: 'www.meity.gov.in',
  );

  /// Only portals verified reachable over HTTPS; every domain is an official
  /// Indian government (`gov.in`) site.
  static const List<OfficialSource> all = [
    governmentOfIndia,
    pib,
    electionCommission,
    myGov,
    meity,
  ];
}
