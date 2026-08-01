/// Metadata for a supported currency.
class CurrencyInfo {
  const CurrencyInfo(this.code, this.name, this.symbol);

  /// ISO 4217 code, e.g. "EGP".
  final String code;

  /// English display name.
  final String name;

  /// Short symbol used when formatting money.
  final String symbol;
}

/// The currency catalogue shown in the Settings screen and used for
/// formatting amounts.
class Currencies {
  Currencies._();

  static const List<CurrencyInfo> all = [
    CurrencyInfo('EGP', 'Egyptian Pound', 'E£'),
    CurrencyInfo('USD', 'US Dollar', '\$'),
    CurrencyInfo('EUR', 'Euro', '€'),
    CurrencyInfo('GBP', 'British Pound', '£'),
    CurrencyInfo('SAR', 'Saudi Riyal', 'SAR'),
    CurrencyInfo('AED', 'UAE Dirham', 'AED'),
    CurrencyInfo('KWD', 'Kuwaiti Dinar', 'KD'),
    CurrencyInfo('QAR', 'Qatari Riyal', 'QAR'),
    CurrencyInfo('OMR', 'Omani Rial', 'OMR'),
    CurrencyInfo('BHD', 'Bahraini Dinar', 'BD'),
    CurrencyInfo('JOD', 'Jordanian Dinar', 'JD'),
    CurrencyInfo('TRY', 'Turkish Lira', '₺'),
    CurrencyInfo('INR', 'Indian Rupee', '₹'),
    CurrencyInfo('CNY', 'Chinese Yuan', '¥'),
    CurrencyInfo('JPY', 'Japanese Yen', '¥'),
    CurrencyInfo('CAD', 'Canadian Dollar', 'C\$'),
    CurrencyInfo('AUD', 'Australian Dollar', 'A\$'),
    CurrencyInfo('CHF', 'Swiss Franc', 'CHF'),
    CurrencyInfo('SEK', 'Swedish Krona', 'kr'),
    CurrencyInfo('NOK', 'Norwegian Krone', 'kr'),
    CurrencyInfo('DKK', 'Danish Krone', 'kr'),
    CurrencyInfo('PLN', 'Polish Zloty', 'zł'),
    CurrencyInfo('PKR', 'Pakistani Rupee', 'Rs'),
    CurrencyInfo('BDT', 'Bangladeshi Taka', '৳'),
    CurrencyInfo('LKR', 'Sri Lankan Rupee', 'Rs'),
    CurrencyInfo('NPR', 'Nepalese Rupee', 'Rs'),
    CurrencyInfo('IDR', 'Indonesian Rupiah', 'Rp'),
    CurrencyInfo('MYR', 'Malaysian Ringgit', 'RM'),
    CurrencyInfo('THB', 'Thai Baht', '฿'),
    CurrencyInfo('VND', 'Vietnamese Dong', '₫'),
    CurrencyInfo('PHP', 'Philippine Peso', '₱'),
    CurrencyInfo('NGN', 'Nigerian Naira', '₦'),
    CurrencyInfo('ZAR', 'South African Rand', 'R'),
    CurrencyInfo('KES', 'Kenyan Shilling', 'KSh'),
    CurrencyInfo('MAD', 'Moroccan Dirham', 'DH'),
    CurrencyInfo('DZD', 'Algerian Dinar', 'DA'),
    CurrencyInfo('TND', 'Tunisian Dinar', 'DT'),
    CurrencyInfo('IQD', 'Iraqi Dinar', 'IQD'),
  ];

  /// Looks up currency info by code, case insensitive.
  static CurrencyInfo? byCode(String? code) {
    if (code == null) return null;
    for (final currency in all) {
      if (currency.code.toLowerCase() == code.trim().toLowerCase()) {
        return currency;
      }
    }
    return null;
  }

  /// The symbol for a code, falling back to the code itself.
  static String symbolFor(String code) => byCode(code)?.symbol ?? code;
}
