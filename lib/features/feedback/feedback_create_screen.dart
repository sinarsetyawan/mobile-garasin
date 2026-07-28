import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/gradient_button.dart';
import '../../core/widgets/gradient_scaffold.dart';
import '../../data/repositories/repositories.dart';
import '../../providers/app_providers.dart';

/// Form feedback pasca-transaksi: pelanggan menilai keempat aspek layanan
/// (rating bintang 1–5) + komentar opsional untuk sebuah transaksi selesai.
class FeedbackCreateScreen extends ConsumerStatefulWidget {
  const FeedbackCreateScreen({super.key, required this.transaksiId});

  final String transaksiId;

  @override
  ConsumerState<FeedbackCreateScreen> createState() =>
      _FeedbackCreateScreenState();
}

class _FeedbackCreateScreenState extends ConsumerState<FeedbackCreateScreen> {
  final Map<String, int> _ratings = {
    for (final k in feedbackKategori.keys) k: 0,
  };
  final _komentarCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _komentarCtrl.dispose();
    super.dispose();
  }

  bool get _allRated => _ratings.values.every((v) => v >= 1);

  Future<void> _submit() async {
    if (!_allRated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Beri rating untuk seluruh aspek dulu ya')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref.read(feedbackRepositoryProvider).submit(
            transaksiId: widget.transaksiId,
            ratings: _ratings,
            komentar: _komentarCtrl.text.trim(),
          );
      if (!mounted) return;
      // Segarkan cache detail lalu pindah ke halaman hasil (read-only).
      ref.invalidate(feedbackDetailProvider(widget.transaksiId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Terima kasih atas feedback Anda!')),
      );
      context.pushReplacement(Routes.feedbackDetail, extra: widget.transaksiId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      title: 'Beri Feedback',
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Bagaimana pengalaman servis Anda? Nilai tiap aspek berikut.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              children: [
                for (final entry in feedbackKategori.entries) ...[
                  _RatingRow(
                    label: entry.value,
                    value: _ratings[entry.key]!,
                    onChanged: (v) =>
                        setState(() => _ratings[entry.key] = v),
                  ),
                  if (entry.key != feedbackKategori.keys.last)
                    const Divider(height: 20),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Komentar (opsional)',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: _komentarCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText: 'Ceritakan pengalaman Anda...',
                    filled: true,
                    fillColor: AppColors.surfaceMuted,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          GradientButton(
            label: 'Kirim Feedback',
            icon: Icons.send_rounded,
            loading: _submitting,
            onPressed: _submitting ? null : _submit,
          ),
        ],
      ),
    );
  }
}

/// Satu baris aspek + bintang 1–5 yang bisa ditekan.
class _RatingRow extends StatelessWidget {
  const _RatingRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 1; i <= 5; i++)
              GestureDetector(
                onTap: () => onChanged(i),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    i <= value ? Icons.star_rounded : Icons.star_border_rounded,
                    color: i <= value ? AppColors.secondary : AppColors.textMuted,
                    size: 34,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
