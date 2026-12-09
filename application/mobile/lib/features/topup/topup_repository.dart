import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_exception.dart';
import '../../core/providers.dart';

class TopupPackage {
  const TopupPackage({
    required this.code,
    required this.name,
    required this.tokens,
    required this.price,
    this.priceBefore,
    this.badge,
    this.isPopular = false,
  });

  final String code;
  final String name;
  final int tokens;
  final double price;
  final double? priceBefore;
  final String? badge;
  final bool isPopular;

  double get pricePerToken => tokens == 0 ? 0 : price / tokens;

  factory TopupPackage.fromJson(Map<String, dynamic> json) => TopupPackage(
        code: json['code'] as String,
        name: json['name'] as String,
        tokens: (json['tokens'] as num).toInt(),
        price: (json['price'] as num).toDouble(),
        priceBefore: (json['price_before'] as num?)?.toDouble(),
        badge: json['badge'] as String?,
        // is_popular dikirim backend sebagai bool; toleransi juga 0/1 & "0"/"1"
        // (APK lama / backend lain) — cast langsung `as bool?` melempar
        // "type 'int' is not a subtype of type 'bool?'".
        isPopular: _asBool(json['is_popular']),
      );

  static bool _asBool(Object? value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.trim().toLowerCase();
      return v == '1' || v == 'true';
    }
    return false;
  }
}

class BankAccount {
  const BankAccount({
    required this.code,
    required this.accountNo,
    required this.accountName,
    this.kind = 'bank',
  });

  final String code;
  final String accountNo;
  final String accountName;

  /// `bank` atau `ewallet` (dari backend); default `bank` bila tidak dikirim.
  final String kind;

  bool get isEwallet => kind == 'ewallet';

  /// Nama tampilan: "OVO" untuk e-wallet, "Bank Mandiri" untuk bank.
  String get displayName => isEwallet ? code : 'Bank $code';

  factory BankAccount.fromJson(Map<String, dynamic> json) => BankAccount(
        code: json['code'] as String,
        accountNo: json['account_no'] as String,
        accountName: json['account_name'] as String,
        kind: (json['kind'] as String?) ?? 'bank',
      );
}

class TopupCatalog {
  const TopupCatalog({
    required this.packages,
    required this.banks,
    required this.ttlHours,
    required this.tokenRate,
  });

  final List<TopupPackage> packages;
  final List<BankAccount> banks;
  final int ttlHours;

  /// Harga 1 token dalam rupiah (dari tbl_settings BASE_TOKEN_PER_ORDER).
  final int tokenRate;

  /// Konversi nominal rupiah ke jumlah token.
  int tokensFor(num amount) {
    if (tokenRate <= 0) return 0;
    return (amount / tokenRate).floor();
  }
}

class TopupInvoice {
  const TopupInvoice({
    required this.orderId,
    required this.amountPaid,
    required this.uniqueCode,
    required this.transferTotal,
    required this.tokens,
    required this.status,
    required this.paymentMethod,
    required this.bankAccountNo,
    required this.bankAccountName,
    this.expiresAt,
    this.proofImage,
    this.rejectReason,
  });

  final String orderId;
  final double amountPaid;
  final int uniqueCode;
  final double transferTotal;
  final int tokens;
  final String status;
  final String paymentMethod;
  final String bankAccountNo;
  final String bankAccountName;
  final DateTime? expiresAt;
  final String? proofImage;
  final String? rejectReason;

  bool get isVerified => status == 'verified';
  bool get isRejected => status == 'rejected';
  bool get isWaiting => status == 'waiting_verification';
  bool get isPending => status == 'pending';

  /// True bila invoice dibayar lewat e-wallet (OVO, GoPay, DANA, dst).
  bool get isEwallet => const {'OVO', 'GOPAY', 'DANA', 'SHOPEEPAY', 'LINKAJA'}.contains(paymentMethod.toUpperCase());

  /// Label metode: "OVO" atau "Bank Mandiri".
  String get methodLabel => isEwallet ? paymentMethod : 'Bank $paymentMethod';

  /// Respons invoice tunggal: field di level atas body. Toleransi juga bentuk
  /// terbungkus `{data: {...}}` dari backend lama.
  factory TopupInvoice.fromJson(Map<String, dynamic> json) {
    final inner = json['data'];
    final j = inner is Map<String, dynamic> ? inner : json;

    return TopupInvoice(
      orderId: j['order_id'] as String,
      amountPaid: (j['amount_paid'] as num).toDouble(),
      uniqueCode: (j['unique_code'] as num?)?.toInt() ?? 0,
      transferTotal: (j['transfer_total'] as num?)?.toDouble() ??
          (j['amount_paid'] as num).toDouble(),
      tokens: (j['tokens_rewarded'] as num).toInt(),
      status: (j['payment_status'] as String?) ?? 'pending',
      paymentMethod: (j['payment_method'] as String?) ?? '',
      bankAccountNo: (j['bank_account_no'] as String?) ?? '',
      bankAccountName: (j['bank_account_name'] as String?) ?? '',
      expiresAt: j['expires_at'] == null
          ? null
          : DateTime.tryParse(j['expires_at'].toString()),
      proofImage: j['proof_image'] as String?,
      rejectReason: j['reject_reason'] as String?,
    );
  }
}

class TopupRepository {
  TopupRepository(this._ref);

  final Ref _ref;

  Future<TopupCatalog> catalog() async {
    final api = _ref.read(apiClientProvider);
    final res = await api.get('/topup/packages');
    return TopupCatalog(
      packages: (res['data'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(TopupPackage.fromJson)
          .toList(),
      banks: (res['banks'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(BankAccount.fromJson)
          .toList(),
      ttlHours: (res['invoice_ttl_hours'] as num?)?.toInt() ?? 24,
      tokenRate: (res['token_rate'] as num?)?.toInt() ?? 500,
    );
  }

  Future<TopupInvoice> request({
    String? packageCode,
    int? tokens,
    num? amountPaid,
    required String paymentMethod,
  }) async {
    final api = _ref.read(apiClientProvider);
    final res = await api.post('/topup/request', data: {
      if (packageCode != null) 'package_code': packageCode,
      if (tokens != null) 'tokens': tokens,
      if (amountPaid != null) 'amount_paid': amountPaid,
      'payment_method': paymentMethod,
    });
    return TopupInvoice.fromJson(res);
  }

  Future<TopupInvoice> detail(String orderId) async {
    final api = _ref.read(apiClientProvider);
    final res = await api.get('/topup/invoices/$orderId');
    return TopupInvoice.fromJson(res);
  }

  Future<List<TopupInvoice>> history() async {
    final api = _ref.read(apiClientProvider);
    final res = await api.get('/topup/invoices');
    return (res['data'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(TopupInvoice.fromJson)
        .toList();
  }

  /// Unggah bukti transfer (multipart).
  Future<Map<String, dynamic>> uploadProof({
    required String orderId,
    required File file,
    String? senderName,
  }) async {
    final api = _ref.read(apiClientProvider);
    final form = FormData.fromMap({
      'proof': await MultipartFile.fromFile(file.path, filename: file.uri.pathSegments.last),
      if (senderName != null && senderName.isNotEmpty) 'sender_name': senderName,
    });

    try {
      final res = await api.raw.post<Map<String, dynamic>>(
        '/topup/invoices/$orderId/proof',
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      );
      return res.data ?? <String, dynamic>{};
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

final topupRepositoryProvider = Provider<TopupRepository>((ref) => TopupRepository(ref));

final topupCatalogProvider = FutureProvider.autoDispose<TopupCatalog>((ref) async {
  return ref.watch(topupRepositoryProvider).catalog();
});

final topupHistoryProvider = FutureProvider.autoDispose<List<TopupInvoice>>((ref) async {
  return ref.watch(topupRepositoryProvider).history();
});
