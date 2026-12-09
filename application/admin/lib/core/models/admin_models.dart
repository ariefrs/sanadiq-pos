/// Model data panel admin — bentuk respons backend `{ status, message, data }`
/// yang `data`-nya sudah di-unwrap oleh ApiClient.

int _toInt(dynamic v) =>
    v is int ? v : (v is num ? v.toInt() : int.tryParse('$v') ?? 0);

String _toStr(dynamic v) => v == null ? '' : '$v';

double _toDouble(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

bool _toBool(dynamic v) {
  if (v is bool) return v;
  if (v is num) return v != 0;
  return v == '1' || v == 'true' || v == 'yes';
}

/// Titik seri grafik dashboard (orders vs token per hari).
class ChartPoint {
  const ChartPoint({required this.date, required this.orders, required this.tokens});

  final String date;
  final int orders;
  final int tokens;

  factory ChartPoint.fromJson(Map<String, dynamic> j) => ChartPoint(
        date: _toStr(j['date']),
        orders: _toInt(j['orders']),
        tokens: _toInt(j['tokens']),
      );
}

class DashboardData {
  const DashboardData({
    required this.syncedToday,
    required this.syncedOrders14d,
    required this.tokensCirculating,
    required this.topupRevenueMonth,
    required this.merchantsTotal,
    required this.merchantsActive,
    required this.merchantsLow,
    required this.merchantsDepleted,
    required this.chart,
  });

  final int syncedToday;
  final int syncedOrders14d;
  final int tokensCirculating;
  final String topupRevenueMonth;
  final int merchantsTotal;
  final int merchantsActive;
  final int merchantsLow;
  final int merchantsDepleted;
  final List<ChartPoint> chart;

  factory DashboardData.fromJson(Map<String, dynamic> j) => DashboardData(
        syncedToday: _toInt(j['synced_today']),
        syncedOrders14d: _toInt(j['synced_orders_14d']),
        tokensCirculating: _toInt(j['tokens_circulating']),
        topupRevenueMonth: _toStr(j['topup_revenue_month']),
        merchantsTotal: _toInt(j['merchants_total']),
        merchantsActive: _toInt(j['merchants_active']),
        merchantsLow: _toInt(j['merchants_low']),
        merchantsDepleted: _toInt(j['merchants_depleted']),
        chart: [
          for (final p in (j['orders_vs_tokens'] as List? ?? const []))
            ChartPoint.fromJson(Map<String, dynamic>.from(p as Map)),
        ],
      );
}

class Merchant {
  const Merchant({
    required this.id,
    required this.name,
    required this.code,
    required this.outlets,
    required this.tokenBalance,
    required this.billingState,
    required this.billingStateLabel,
    required this.status,
    required this.lastSyncAt,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String code;
  final int outlets;
  final int tokenBalance;
  final int billingState;
  final String billingStateLabel;
  final bool status;
  final String? lastSyncAt;
  final String createdAt;

  bool get isDepleted => tokenBalance <= 0;

  factory Merchant.fromJson(Map<String, dynamic> j) => Merchant(
        id: _toInt(j['id']),
        name: _toStr(j['name']),
        code: _toStr(j['code']),
        outlets: _toInt(j['outlets']),
        tokenBalance: _toInt(j['token_balance']),
        billingState: _toInt(j['billing_state']),
        billingStateLabel: _toStr(j['billing_state_label']),
        status: _toBool(j['status']),
        lastSyncAt: j['last_sync_at'] == null ? null : _toStr(j['last_sync_at']),
        createdAt: _toStr(j['created_at']),
      );
}

/// Baris ledger mutasi token (tbl_logs).
class LogEntry {
  const LogEntry({
    required this.id,
    required this.type,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    required this.referenceId,
    required this.description,
    required this.createdAt,
  });

  final int id;
  final String type;
  final int amount;
  final int balanceBefore;
  final int balanceAfter;
  final String? referenceId;
  final String? description;
  final String createdAt;

  factory LogEntry.fromJson(Map<String, dynamic> j) => LogEntry(
        id: _toInt(j['id']),
        type: _toStr(j['type']),
        amount: _toInt(j['amount']),
        balanceBefore: _toInt(j['balance_before']),
        balanceAfter: _toInt(j['balance_after']),
        referenceId: j['reference_id'] == null ? null : _toStr(j['reference_id']),
        description: j['description'] == null ? null : _toStr(j['description']),
        createdAt: _toStr(j['created_at']),
      );
}

class TopupPackage {
  const TopupPackage({
    required this.id,
    required this.code,
    required this.name,
    required this.tokens,
    required this.priceBefore,
    required this.price,
    required this.discountPct,
    required this.badge,
    required this.isPopular,
    required this.isActive,
    required this.sortOrder,
  });

  final int id;
  final String code;
  final String name;
  final int tokens;
  final String? priceBefore;
  final String price;
  final int discountPct;
  final String? badge;
  final bool isPopular;
  final bool isActive;
  final int sortOrder;

  factory TopupPackage.fromJson(Map<String, dynamic> j) => TopupPackage(
        id: _toInt(j['id']),
        code: _toStr(j['code']),
        name: _toStr(j['name']),
        tokens: _toInt(j['tokens']),
        priceBefore: j['price_before'] == null ? null : _toStr(j['price_before']),
        price: _toStr(j['price']),
        discountPct: _toInt(j['discount_pct']),
        badge: j['badge'] == null ? null : _toStr(j['badge']),
        isPopular: _toBool(j['is_popular']),
        isActive: _toBool(j['is_active']),
        sortOrder: _toInt(j['sort_order']),
      );
}

class TopupInvoice {
  const TopupInvoice({
    required this.id,
    required this.orderId,
    required this.merchantName,
    required this.merchantCode,
    required this.amountPaid,
    required this.transferTotal,
    required this.tokensRewarded,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.verifiedAt,
    required this.createdAt,
    this.senderName,
    this.proofImage,
    this.paidAt,
    this.accountNo,
    this.accountName,
  });

  final int id;
  final String orderId;
  final String merchantName;
  final String merchantCode;
  final String amountPaid;
  final String transferTotal;
  final int tokensRewarded;
  final String paymentStatus;
  final String? paymentMethod;

  /// Nama pemilik rekening pengirim (opsional, dari mobile).
  final String? senderName;

  /// Path bukti transfer, relatif terhadap host API (mis. `/uploads/topup/x.jpg`).
  final String? proofImage;

  /// Waktu pemilik mengunggah bukti transfer (`uploaded_at`) = saat dibayar.
  final String? paidAt;

  /// Nomor rekening / e-wallet tujuan pembayaran (null bila invoice lama).
  final String? accountNo;

  /// Nama pemilik rekening / e-wallet tujuan.
  final String? accountName;
  final String? verifiedAt;
  final String createdAt;

  /// Label metode: "OVO" untuk e-wallet, "Bank Mandiri" untuk transfer bank.
  String get methodLabel {
    final code = paymentMethod ?? '';
    if (code.isEmpty) return '—';

    const ewallets = {'OVO', 'GOPAY', 'DANA', 'SHOPEEPAY', 'LINKAJA'};

    return ewallets.contains(code.toUpperCase()) ? code : 'Bank $code';
  }

  /// Lengkapi field opsional agar baris lama tanpa kolom tersebut tetap terbaca.
  factory TopupInvoice.fromJson(Map<String, dynamic> j) => TopupInvoice(
        id: _toInt(j['id']),
        orderId: _toStr(j['order_id']),
        merchantName: _toStr(j['merchant_name']),
        merchantCode: _toStr(j['merchant_code']),
        amountPaid: _toStr(j['amount_paid']),
        transferTotal: _toStr(j['transfer_total']),
        tokensRewarded: _toInt(j['tokens_rewarded']),
        paymentStatus: _toStr(j['payment_status']),
        paymentMethod: j['payment_method'] == null ? null : _toStr(j['payment_method']),
        senderName: (j['sender_name'] == null || j['sender_name'] == '')
            ? null
            : _toStr(j['sender_name']),
        proofImage: (j['proof_image'] == null || j['proof_image'] == '')
            ? null
            : _toStr(j['proof_image']),
        paidAt: j['uploaded_at'] == null ? null : _toStr(j['uploaded_at']),
        accountNo: (j['bank_account_no'] == null || j['bank_account_no'] == '')
            ? null
            : _toStr(j['bank_account_no']),
        accountName: (j['bank_account_name'] == null || j['bank_account_name'] == '')
            ? null
            : _toStr(j['bank_account_name']),
        verifiedAt: j['verified_at'] == null ? null : _toStr(j['verified_at']),
        createdAt: _toStr(j['created_at']),
      );
}

class SyncLog {
  const SyncLog({
    required this.orderId,
    required this.clientUuid,
    required this.merchantName,
    required this.deviceCode,
    required this.total,
    required this.orderStatus,
    required this.syncStatus,
    required this.tokenDeducted,
    required this.offlineAt,
  });

  final int orderId;
  final String clientUuid;
  final String merchantName;
  final String? deviceCode;
  final double total;
  final int orderStatus;
  final int syncStatus;
  final int tokenDeducted;
  final String? offlineAt;

  factory SyncLog.fromJson(Map<String, dynamic> j) => SyncLog(
        orderId: _toInt(j['order_id']),
        clientUuid: _toStr(j['client_uuid']),
        merchantName: _toStr(j['merchant_name']),
        deviceCode: j['device_code'] == null ? null : _toStr(j['device_code']),
        total: _toDouble(j['total']),
        orderStatus: _toInt(j['order_status']),
        syncStatus: _toInt(j['sync_status']),
        tokenDeducted: _toInt(j['token_deducted']),
        offlineAt: j['offline_at'] == null ? null : _toStr(j['offline_at']),
      );
}

class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.status,
    required this.recipientName,
    required this.sentAt,
  });

  final int id;
  final String type;
  final String title;
  final int status;
  final String? recipientName;
  final String sentAt;

  bool get isUnread => status == 0;

  factory NotificationItem.fromJson(Map<String, dynamic> j) => NotificationItem(
        id: _toInt(j['id']),
        type: j['notification_type'] == null ? '' : _toStr(j['notification_type']),
        title: _toStr(j['title']),
        status: _toInt(j['status']),
        recipientName: j['recipient'] == null ? null : _toStr(j['recipient']),
        sentAt: _toStr(j['sent_at']),
      );
}