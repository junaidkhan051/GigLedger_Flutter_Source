class AppConstants {
  static const String appName = 'GigLedger';
  static const String defaultCurrency = 'USD';
  static const String defaultDateFormat = 'dd MMM yyyy';
  static const String defaultInvoicePrefix = 'INV';
  static const int defaultPaymentTermsDays = 14;

  static const List<String> supportedCurrencies = [
    'USD',
    'PKR',
    'EUR',
    'GBP',
    'SAR',
    'AED',
    'CAD',
    'AUD',
  ];

  static const Map<String, String> currencyNames = {
    'USD': 'US Dollar',
    'PKR': 'Pakistani Rupee',
    'EUR': 'Euro',
    'GBP': 'British Pound',
    'SAR': 'Saudi Riyal',
    'AED': 'UAE Dirham',
    'CAD': 'Canadian Dollar',
    'AUD': 'Australian Dollar',
  };

  static const List<String> projectStatuses = [
    'Planned',
    'In Progress',
    'On Hold',
    'Completed',
    'Cancelled',
  ];

  static const List<String> invoiceStatuses = [
    'Draft',
    'Sent',
    'Partially Paid',
    'Paid',
    'Overdue',
  ];

  static const List<String> dateFormats = [
    'dd MMM yyyy',
    'MM/dd/yyyy',
    'dd/MM/yyyy',
    'yyyy-MM-dd',
  ];

  static const List<int> paymentTermsOptions = [7, 14, 30, 45, 60];
}

