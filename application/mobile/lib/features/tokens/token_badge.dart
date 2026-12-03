import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';

/// Badge saldo token — selalu menyertakan ikon + label, bukan warna saja
/// (aksesibilitas: jangan andalkan warna tunggal).
class TokenBadge extends ConsumerWidget {
  const TokenBadge({super.key, this.compact = false, this.onTap});

  final bool compact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billing = ref.watch(billingProvider);

    return billing.when(
      loading: () => _shell(
        background: AppColors.cloudWhite.withValues(alpha: 0.15),
        foreground: AppColors.cloudWhite,
        icon: Icons.sync,
        label: 'Memuat token',
      ),
      error: (_, __) => _shell(
        background: AppColors.cloudWhite.withValues(alpha: 0.15),
        foreground: AppColors.cloudWhite,
        icon: Icons.cloud_off,
        label: 'Token offline',
      ),
      data: (data) {
        final state = BillingState.fromValue(data['billing_state'] as int?);
        final balance = data['token_balance'] ?? 0;
        return _shell(
          background: state.background,
          foreground: state.foreground,
          icon: state.icon,
          label: compact ? '$balance' : '$balance token · ${state.label}',
        );
      },
    );
  }

  Widget _shell({
    required Color background,
    required Color foreground,
    required IconData icon,
    required String label,
  }) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: foreground),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Banner status billing untuk grace/suspended.
class BillingBanner extends ConsumerWidget {
  const BillingBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billing = ref.watch(billingProvider);
    return billing.maybeWhen(
      data: (data) {
        final state = BillingState.fromValue(data['billing_state'] as int?);
        if (state == BillingState.active) return const SizedBox.shrink();

        final debtRemaining = data['debt_remaining'] ?? 0;
        final text = switch (state) {
          BillingState.low => 'Saldo token menipis. Segera top-up agar operasional tidak terhenti.',
          BillingState.grace =>
            'Saldo token habis. Fitur modular dikunci. Utang $debtRemaining dari ${data['token_debt_limit']} token.',
          BillingState.suspended =>
            'Akun disuspend: utang token melewati batas. Order baru diblokir sampai top-up.',
          _ => '',
        };

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: state.background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(state.icon, color: state.foreground, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    color: state.foreground,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}
