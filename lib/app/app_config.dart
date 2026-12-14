/// Central branding and product configuration.
///
/// Rename the product by editing this file. Screens read these values
/// instead of hard-coding the name.
class AppConfig {
  const AppConfig._();

  static const String name = 'Kumusha Pay';
  static const String shortName = 'Kumusha';
  static const String tagline = 'Your money. Your freedom.';
  static const String category = 'Digital banking and mobile payments';
  static const String currencyCode = 'USD';
  static const String currencySymbol = r'$';
  static const String languageCode = 'en';
  static const String version = '1.0.0';
  static const String demoAccountLabel = 'Demonstration mode';

  static const String financialDisclaimer =
      'Sample balances and transactions are fictional. No real money is held or moved.';

  static const String walletDisclaimer =
      'This is a simulated wallet provisioning process. No card is added to Apple Wallet or Google Wallet, no payment credentials are created, and no transaction can take place.';

  static const String identityDisclaimer =
      'Identity decisions in this demo are simulated. The camera demonstration does not create a biometric profile, match a face to a document, or perform regulated identity verification.';

  static const String privacySummary =
      'Financial information is fictional. Verification decisions are simulated. Camera frames are processed on this device and discarded. No biometric profile is created. No real payment card is provisioned.';
}
