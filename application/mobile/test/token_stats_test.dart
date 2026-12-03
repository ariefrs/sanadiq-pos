import 'package:sanadiq_pos/features/tokens/token_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TokenStats', () {
    test('membaca ringkasan, tren harian, dan burn rate', () {
      final stats = TokenStats.fromJson({
        'range': {'key': '30d', 'days': 30},
        'summary': {
          'total_orders': 9,
          'cancelled_orders': 1,
          'failure_rate': 11.1,
          'tokens_used': 45,
          'entries': 11,
        },
        'daily': [
          {'date': '2026-11-18', 'tokens_used': 10, 'tokens_added': 550, 'entries': 3},
          {'date': '2026-11-19', 'tokens_used': 35, 'tokens_added': 200, 'entries': 8},
        ],
        'distribution': [
          {
            'type': 'batch_order_deduction',
            'label': 'Transaksi Kasir POS',
            'module': 'POS',
            'tokens_used': 45,
            'percent': 100,
            'entries': 9,
          },
        ],
        'burn_rate': {
          'tokens_per_day': 1.5,
          'days_remaining': 536,
          'estimated_daily_cost': 675,
        },
        'billing': {'token_balance': 810},
      });

      expect(stats.days, 30);
      expect(stats.totalOrders, 9);
      expect(stats.failureRate, 11.1);
      expect(stats.tokensUsed, 45);
      expect(stats.daily.length, 2);
      expect(stats.daily.first.date, DateTime(2026, 11, 18));
      expect(stats.distribution.single.percent, 100);
      expect(stats.tokensPerDay, 1.5);
      expect(stats.daysRemaining, 536);
      expect(stats.tokenBalance, 810);
    });

    test('tahan terhadap payload kosong', () {
      final stats = TokenStats.fromJson({});
      expect(stats.totalOrders, 0);
      expect(stats.tokensUsed, 0);
      expect(stats.daily, isEmpty);
      expect(stats.distribution, isEmpty);
      expect(stats.daysRemaining, isNull);
    });
  });

  group('TokenLogEntry', () {
    test('menandai kredit vs debit', () {
      final credit = TokenLogEntry.fromJson({
        'id': 1,
        'type': 'topup',
        'label': 'Top-Up Token',
        'module': 'TOPUP',
        'description': 'Top-up 500 token',
        'amount': 500,
        'balance_after': 810,
        'reference_id': 'EZT-KPKN-TOP-261118-9F73',
        'actor_name': 'Super Admin',
        'created_at': '2026-11-18T17:00:00.000Z',
        'hash': 'fastify:sha256_abc123',
      });
      final debit = TokenLogEntry.fromJson({
        'id': 2,
        'type': 'batch_order_deduction',
        'amount': -5,
        'balance_after': 805,
      });

      expect(credit.isCredit, isTrue);
      expect(credit.amount, 500);
      expect(credit.referenceId, 'EZT-KPKN-TOP-261118-9F73');
      expect(credit.hash, startsWith('fastify:sha256_'));

      expect(debit.isCredit, isFalse);
      expect(debit.amount, -5);
      expect(debit.label, 'batch_order_deduction');
    });
  });
}
