/// Shared Hive box names, Supabase table names, and domain constants for Luma 2.
abstract final class AppConstants {
  static const String appName = 'LUMA';
  static const String appTagline = 'Kelola Keuangan dengan Bijak';

  // Hive Box Names
  static const String settingsBox = 'settings';
  static const String transactionsBox = 'transactions';
  static const String debtReceivablesBox = 'debt_receivables';
  static const String paymentsBox = 'payments';
  static const String splitBillsBox = 'split_bills';
  static const String splitBillParticipantsBox = 'split_bill_participants';

  // Settings Box Keys
  static const String currencyRatesCacheKey = 'cached_currency_rates';
  static const String currencyRatesUpdatedAtKey = 'cached_currency_rates_at';
  static const String lastViewedNotificationAtKey =
      'last_viewed_notification_at';

  // Supabase Table Names
  static const String transactionsTable = 'transactions';
  static const String debtReceivablesTable = 'debt_receivables';
  static const String paymentsTable = 'payments';
  static const String splitBillsTable = 'split_bills';
  static const String splitBillParticipantsTable = 'split_bill_participants';

  // External REST API
  static const String exchangeRateBaseUrl = 'https://api.frankfurter.app';
}

/// Fixed transaction categories migrated from Luma v1.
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

/// Fixed wallet/payment method options migrated from Luma v1.
abstract final class TransactionWallets {
  static const List<String> walletOptions = [
    'Tunai / Cash',
    'QRIS',
    'Transfer Bank',
    'E-Wallet (GoPay/OVO/Dana)',
  ];
}
