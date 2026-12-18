import '../../../core/money/money_formatter.dart';
import '../../../data/database/daos/ledger_dao.dart';
import '../../../data/database/daos/transactions_dao.dart';

/// RFC-4180 compliant CSV generator with UTF-8 BOM (`\uFEFF`) so Excel &
/// Google Sheets render commas, quotes, newlines, and Bangla notes cleanly.
abstract final class CsvExporter {
  static const String utf8Bom = '\uFEFF';

  static String exportTransactions({
    required String bookName,
    required String currencyCode,
    required int decimalDigits,
    required List<TransactionDetail> items,
  }) {
    final buf = StringBuffer(utf8Bom);
    buf.writeln(
      _row([
        'Date',
        'Book',
        'Type',
        'Category / Person',
        'Wallet',
        'To Wallet',
        'Amount ($currencyCode)',
        'Fee ($currencyCode)',
        'Note',
      ]),
    );

    for (final d in items) {
      final tx = d.tx;
      final label = d.categoryName ?? d.obligationPersonName ?? '';
      buf.writeln(
        _row([
          tx.txDate,
          bookName,
          tx.type,
          label,
          d.accountName ?? (tx.isOpening ? 'Opening' : 'Non-cash'),
          d.toAccountName ?? '',
          MoneyFormatter.formatPlain(
            tx.amountMinor,
            decimalDigits: decimalDigits,
          ),
          tx.feeMinor > 0
              ? MoneyFormatter.formatPlain(
                  tx.feeMinor,
                  decimalDigits: decimalDigits,
                )
              : '0.00',
          tx.note ?? '',
        ]),
      );
    }
    return buf.toString();
  }

  static String exportObligationsSummary({
    required String bookName,
    required String currencyCode,
    required int decimalDigits,
    required List<ObligationSummary> items,
  }) {
    final buf = StringBuffer(utf8Bom);
    buf.writeln(
      _row([
        'Book',
        'Person',
        'Type',
        'Status',
        'Active Principal ($currencyCode)',
        'Total Deployed / Received ($currencyCode)',
        'Total Returned ($currencyCode)',
        'Lifetime Profit ($currencyCode)',
        'Phone',
        'Note',
      ]),
    );

    for (final s in items) {
      final ob = s.obligation;
      buf.writeln(
        _row([
          bookName,
          ob.personName,
          ob.kind,
          ob.status,
          MoneyFormatter.formatPlain(
            s.activePrincipalMinor,
            decimalDigits: decimalDigits,
          ),
          MoneyFormatter.formatPlain(
            s.totalDeployedOrReceivedMinor,
            decimalDigits: decimalDigits,
          ),
          MoneyFormatter.formatPlain(
            s.totalReturnedMinor,
            decimalDigits: decimalDigits,
          ),
          MoneyFormatter.formatPlain(
            s.lifetimeProfitMinor,
            decimalDigits: decimalDigits,
          ),
          ob.phone ?? '',
          ob.note ?? '',
        ]),
      );
    }
    return buf.toString();
  }

  static String _row(List<String> fields) =>
      fields.map(_escapeField).join(',');

  static String _escapeField(String value) {
    final needsQuoting = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuoting) return value;
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
