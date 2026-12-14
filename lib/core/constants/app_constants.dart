abstract final class AppConstants {
  static const String appName = 'LUMA';
  static const String appTagline = 'Kelola Keuangan dengan Bijak';

  static const String settingsBox = 'settings';
  static const String transactionsBox = 'transactions';
  static const String debtReceivablesBox = 'debt_receivables';
  static const String paymentsBox = 'payments';
  static const String splitBillsBox = 'split_bills';
  static const String splitBillParticipantsBox = 'split_bill_participants';

  static const String currencyRatesCacheKey = 'cached_currency_rates';
  static const String currencyRatesUpdatedAtKey = 'cached_currency_rates_at';
  static const String lastViewedNotificationAtKey =
      'last_viewed_notification_at';

  static const String transactionsTable = 'transactions';
  static const String debtReceivablesTable = 'debt_receivables';
  static const String paymentsTable = 'payments';
  static const String splitBillsTable = 'split_bills';
  static const String splitBillParticipantsTable = 'split_bill_participants';

  static const String exchangeRateBaseUrl = 'https://api.frankfurter.app';
}

abstract final class TransactionCategories {
  static const List<String> incomeCategories = [
    'Uang Saku',
    'Gaji',
    'Beasiswa',
    'Bonus',
    'Lainnya',
  ];

  static const List<String> expenseCategories = [
    'Makanan',
    'Transportasi',
    'Pendidikan',
    'Tagihan',
    'Belanja',
    'Hiburan',
    'Kesehatan',
    'Lainnya',
  ];
}

abstract final class TransactionWallets {
  static const List<String> walletOptions = [
    'Tunai / Cash',
    'QRIS',
    'Transfer Bank',
    'E-Wallet (GoPay/OVO/Dana)',
  ];
}
