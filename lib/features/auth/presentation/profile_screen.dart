import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/currency_rest_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/luma_card.dart';
import '../../../core/widgets/section_header.dart';
import '../domain/user_model.dart';
import 'auth_notifier.dart';

/// User profile, account editing, live REST currency rates, and logout screen.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final authState = ref.watch(authStateProvider);
    final ratesAsync = ref.watch(exchangeRatesProvider);
    final user = authState.user;

    ref.listen<AuthState>(authStateProvider, (previous, next) {
      final msg = next.successMessage ?? next.errorMessage;
      final prevMsg = previous?.successMessage ?? previous?.errorMessage;
      if (msg != null && msg != prevMsg) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
        ref.read(authStateProvider.notifier).clearMessages();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Profil & Pengaturan',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          _ProfileHeaderCard(
            user: user,
            onEditTap: user == null
                ? null
                : () => _showEditProfileDialog(context, user),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            title: 'Kurs Mata Uang (IDR)',
            actionText: 'Segarkan',
            onActionTap: () => ref.invalidate(exchangeRatesProvider),
          ),
          _ExchangeRateCard(
            ratesAsync: ratesAsync,
            onRetry: () => ref.invalidate(exchangeRatesProvider),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: authState.isSubmitting
                  ? null
                  : () => _showLogoutDialog(context, ref),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.errorRed,
                side: const BorderSide(color: AppColors.errorRed),
                shape: const StadiumBorder(),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text(
                'Keluar dari Akun',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Future<void> _showEditProfileDialog(BuildContext context, UserModel user) {
    return showDialog<void>(
      context: context,
      builder: (_) => _EditProfileDialog(user: user),
    );
  }

  Future<void> _showLogoutDialog(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: AppColors.errorSoftBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.errorRed,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Keluar dari Akun?',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Text(
            'Apakah kamu yakin ingin keluar dari aplikasi LUMA? '
            'Kamu perlu masuk kembali untuk mengakses akunmu.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                ref.read(authStateProvider.notifier).logout();
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.errorRedDark,
              ),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({required this.user, required this.onEditTap});

  final UserModel? user;
  final VoidCallback? onEditTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayName = user?.displayName ?? 'Pengguna LUMA';
    final email = user?.email ?? '-';
    final initial = user?.initial ?? 'L';

    return LumaCard(
      borderRadius: 20,
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: theme.colorScheme.primary,
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onEditTap,
            tooltip: 'Edit Profil',
            icon: Icon(Icons.edit_outlined, color: theme.colorScheme.primary),
          ),
        ],
      ),
    );
  }
}

class _ExchangeRateCard extends StatelessWidget {
  const _ExchangeRateCard({required this.ratesAsync, required this.onRetry});

  final AsyncValue<ExchangeRateResult> ratesAsync;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return LumaCard(
      child: ratesAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Column(
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 36,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text(
              error.toString().replaceFirst('Exception: ', ''),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
        data: (result) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    result.date.isNotEmpty
                        ? 'Referensi: ${result.date}'
                        : 'Nilai Tukar Terbaru',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: result.isFromCache
                          ? AppColors.warning.withValues(alpha: 0.15)
                          : AppColors.secondary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      result.isFromCache ? 'Cache Offline' : 'Live REST API',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: result.isFromCache
                            ? AppColors.warning
                            : AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final code in CurrencyRestService.targetCurrencies) ...[
                _CurrencyRateRow(
                  code: code,
                  idrPerUnit: result.idrPerUnit(code),
                  rawRate: result.rates[code],
                ),
                if (code != CurrencyRestService.targetCurrencies.last)
                  const Divider(height: 16),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _CurrencyRateRow extends StatelessWidget {
  const _CurrencyRateRow({
    required this.code,
    required this.idrPerUnit,
    required this.rawRate,
  });

  final String code;
  final double? idrPerUnit;
  final double? rawRate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = switch (code) {
      'USD' => 'Dolar AS (USD)',
      'SGD' => 'Dolar Singapura (SGD)',
      'EUR' => 'Euro (EUR)',
      _ => code,
    };

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '1 $code',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              idrPerUnit != null ? LumaFormatters.formatIdr(idrPerUnit!) : '-',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            if (rawRate != null)
              Text(
                '1 IDR = ${rawRate!.toStringAsFixed(6)} $code',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _EditProfileDialog extends ConsumerStatefulWidget {
  const _EditProfileDialog({required this.user});

  final UserModel user;

  @override
  ConsumerState<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends ConsumerState<_EditProfileDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.fullName ?? '');
    _emailController = TextEditingController(text: widget.user.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSubmitting = ref.watch(
      authStateProvider.select((s) => s.isSubmitting),
    );

    return AlertDialog(
      title: const Text('Edit Profil'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Nama Lengkap'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final ok = await ref
                          .read(authStateProvider.notifier)
                          .updateFullName(_nameController.text);
                      if (ok && context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
              child: const Text('Simpan Nama'),
            ),
            const Divider(height: 24),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Baru'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final ok = await ref
                          .read(authStateProvider.notifier)
                          .updateEmail(_emailController.text);
                      if (ok && context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
              child: const Text('Simpan Email'),
            ),
            const Divider(height: 24),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Kata Sandi Baru'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _confirmPasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Konfirmasi Kata Sandi',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final ok = await ref
                          .read(authStateProvider.notifier)
                          .updatePassword(
                            newPassword: _passwordController.text,
                            confirmPassword: _confirmPasswordController.text,
                          );
                      if (ok && context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
              child: const Text('Ubah Kata Sandi'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('Tutup'),
        ),
      ],
    );
  }
}
