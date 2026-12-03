import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';

class TokenDaily {
  const TokenDaily({
    required this.date,
    required this.tokensUsed,
    required this.tokensAdded,
    required this.entries,
  });

  final DateTime date;
  final int tokensUsed;
  final int tokensAdded;
  final int entries;

  factory TokenDaily.fromJson(Map<String, dynamic> json) => TokenDaily(
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
        tokensUsed: (json['tokens_used'] as num?)?.toInt() ?? 0,
        tokensAdded: (json['tokens_added'] as num?)?.toInt() ?? 0,
        entries: (json['entries'] as num?)?.toInt() ?? 0,
      );
}

class TokenDistribution {
  const TokenDistribution({
    required this.type,
    required this.label,
    required this.module,
    required this.tokensUsed,
    required this.percent,
    required this.entries,
  });

  final String type;
  final String label;
  final String module;
  final int tokensUsed;
  final int percent;
  final int entries;

  factory TokenDistribution.fromJson(Map<String, dynamic> json) => TokenDistribution(
        type: json['type'] as String,
        label: json['label'] as String,
        module: (json['module'] as String?) ?? 'OTHER',
        tokensUsed: (json['tokens_used'] as num?)?.toInt() ?? 0,
        percent: (json['percent'] as num?)?.toInt() ?? 0,
        entries: (json['entries'] as num?)?.toInt() ?? 0,
      );
}

class TokenStats {
  const TokenStats({
    required this.days,
    required this.totalOrders,
    required this.cancelledOrders,
    required this.failureRate,
    required this.tokensUsed,
    required this.entries,
    required this.daily,
    required this.distribution,
    required this.tokensPerDay,
    required this.daysRemaining,
    required this.estimatedDailyCost,
    required this.tokenBalance,
  });

  final int days;
  final int totalOrders;
  final int cancelledOrders;
  final double failureRate;
  final int tokensUsed;
  final int entries;
  final List<TokenDaily> daily;
  final List<TokenDistribution> distribution;
  final double tokensPerDay;
  final int? daysRemaining;
  final int estimatedDailyCost;
  final int tokenBalance;

  factory TokenStats.fromJson(Map<String, dynamic> json) {
    final range = (json['range'] as Map<String, dynamic>?) ?? const {};
    final summary = (json['summary'] as Map<String, dynamic>?) ?? const {};
    final burn = (json['burn_rate'] as Map<String, dynamic>?) ?? const {};
    final billing = (json['billing'] as Map<String, dynamic>?) ?? const {};

    return TokenStats(
      days: (range['days'] as num?)?.toInt() ?? 30,
      totalOrders: (summary['total_orders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (summary['cancelled_orders'] as num?)?.toInt() ?? 0,
      failureRate: (summary['failure_rate'] as num?)?.toDouble() ?? 0,
      tokensUsed: (summary['tokens_used'] as num?)?.toInt() ?? 0,
      entries: (summary['entries'] as num?)?.toInt() ?? 0,
      daily: (json['daily'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(TokenDaily.fromJson)
          .toList(),
      distribution: (json['distribution'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(TokenDistribution.fromJson)
          .toList(),
      tokensPerDay: (burn['tokens_per_day'] as num?)?.toDouble() ?? 0,
      daysRemaining: (burn['days_remaining'] as num?)?.toInt(),
      estimatedDailyCost: (burn['estimated_daily_cost'] as num?)?.toInt() ?? 0,
      tokenBalance: (billing['token_balance'] as num?)?.toInt() ?? 0,
    );
  }
}

class TokenLogEntry {
  const TokenLogEntry({
    required this.id,
    required this.type,
    required this.label,
    required this.module,
    required this.description,
    required this.amount,
    required this.balanceAfter,
    required this.referenceId,
    required this.actorName,
    required this.createdAt,
    required this.hash,
  });

  final int id;
  final String type;
  final String label;
  final String module;
  final String description;
  final int amount;
  final int balanceAfter;
  final String? referenceId;
  final String? actorName;
  final DateTime createdAt;
  final String hash;

  bool get isCredit => amount >= 0;

  factory TokenLogEntry.fromJson(Map<String, dynamic> json) => TokenLogEntry(
        id: (json['id'] as num).toInt(),
        type: json['type'] as String,
        label: (json['label'] as String?) ?? json['type'] as String,
        module: (json['module'] as String?) ?? 'OTHER',
        description: (json['description'] as String?) ?? '',
        amount: (json['amount'] as num?)?.toInt() ?? 0,
        balanceAfter: (json['balance_after'] as num?)?.toInt() ?? 0,
        referenceId: json['reference_id'] as String?,
        actorName: json['actor_name'] as String?,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ??
            DateTime.now(),
        hash: (json['hash'] as String?) ?? '',
      );
}

class TokenLogPage {
  const TokenLogPage({required this.entries, required this.total});

  final List<TokenLogEntry> entries;
  final int total;
}

class TokenRepository {
  TokenRepository(this._ref);

  final Ref _ref;

  Future<TokenStats> stats({required String range, String? from, String? to}) async {
    final api = _ref.read(apiClientProvider);
    final res = await api.get('/tokens/stats', query: {
      'range': range,
      if (from != null) 'from': from,
      if (to != null) 'to': to,
    });
    return TokenStats.fromJson(res);
  }

  Future<TokenLogPage> logs({
    String? type,
    String? q,
    int page = 1,
    int limit = 20,
  }) async {
    final api = _ref.read(apiClientProvider);
    final res = await api.get('/tokens/logs', query: {
      if (type != null && type != 'all') 'type': type,
      if (q != null && q.isNotEmpty) 'q': q,
      'page': page,
      'limit': limit,
    });

    final meta = (res['meta'] as Map<String, dynamic>?) ?? const {};
    return TokenLogPage(
      entries: (res['data'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>()
          .map(TokenLogEntry.fromJson)
          .toList(),
      total: (meta['total'] as num?)?.toInt() ?? 0,
    );
  }
}

final tokenRepositoryProvider = Provider<TokenRepository>((ref) => TokenRepository(ref));

final tokenStatsProvider =
    FutureProvider.autoDispose.family<TokenStats, String>((ref, range) async {
  return ref.watch(tokenRepositoryProvider).stats(range: range);
});

final tokenLogsProvider = FutureProvider.autoDispose.family<TokenLogPage, String>((ref, type) async {
  return ref.watch(tokenRepositoryProvider).logs(type: type, limit: 30);
});
