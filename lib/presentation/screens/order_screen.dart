import 'package:flutter/material.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/hitl_approval.dart';
import '../../data/models/order_record.dart';
import '../../state/app_controller.dart';
import '../widgets/app_chrome.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/payment_widgets.dart';
import '../widgets/tab_entrance.dart';

class OrderScreen extends StatefulWidget {
  const OrderScreen({
    super.key,
    required this.controller,
    this.onNotificationTap,
  });

  final AppController controller;
  final VoidCallback? onNotificationTap;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  String _filter = 'semua';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final orders = widget.controller.activeOrders;
    final dikemasCount =
        orders.where((o) => o.normalizedStatus == 'Dikemas').length;
    final siapCount =
        orders.where((o) => o.normalizedStatus == 'Siap Kirim').length;
    final selesaiCount =
        orders.where((o) => o.normalizedStatus == 'Selesai').length;

    final filtered = orders.where((o) {
      return switch (_filter) {
        'dikemas' => o.normalizedStatus == 'Dikemas',
        'siap' => o.normalizedStatus == 'Siap Kirim',
        'selesai' => o.normalizedStatus == 'Selesai',
        _ => true,
      };
    }).toList();

    return RefreshIndicator(
      onRefresh: widget.controller.refresh,
      child: ListView(
        padding: tabInsets(context),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageMargin,
              AppSpacing.xl,
              AppSpacing.pageMargin,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StaggerItem(
                  index: 1,
                  child: Text(
                    'Rekap Pesanan',
                    style: AppText.headlineMd(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Ringkasan Order
                StaggerItem(
                  index: 2,
                  child: SurfaceCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Pendapatan',
                                style: AppText.labelMd(context),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  formatRupiah(widget.controller.totalRevenue),
                                  style: AppText.monoMd(
                                    context,
                                    color: Colors.black,
                                    size: 18,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          margin: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          color: palette.outlineVariant.withValues(alpha: 0.7),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    palette.primary.withValues(alpha: 0.20),
                                    palette.primary.withValues(alpha: 0.07),
                                  ],
                                ),
                                border: Border.all(
                                  color:
                                      palette.primary.withValues(alpha: 0.24),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        palette.primary.withValues(alpha: 0.14),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Text(
                                '${orders.length}',
                                style: AppText.headlineMd(
                                  context,
                                  color: palette.primary,
                                ).copyWith(fontSize: 22, height: 1.0),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Pesanan Masuk',
                              style: AppText.labelSm(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                StaggerItem(
                  index: 3,
                  child: LiquidFilterRow(
                    child: Row(
                      children: [
                        LiquidChip(
                          label: 'Semua',
                          count: orders.length,
                          selected: _filter == 'semua',
                          onTap: () => setState(() => _filter = 'semua'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        LiquidChip(
                          label: 'Dikemas',
                          count: dikemasCount,
                          selected: _filter == 'dikemas',
                          onTap: () => setState(() => _filter = 'dikemas'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        LiquidChip(
                          label: 'Siap Kirim',
                          count: siapCount,
                          selected: _filter == 'siap',
                          onTap: () => setState(() => _filter = 'siap'),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        LiquidChip(
                          label: 'Selesai',
                          count: selesaiCount,
                          selected: _filter == 'selesai',
                          onTap: () => setState(() => _filter = 'selesai'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                if (filtered.isEmpty)
                  const StaggerItem(
                    index: 4,
                    child: EmptyStateCard(
                      icon: Icons.receipt_long_outlined,
                      title: 'Belum ada pesanan',
                      subtitle:
                          'Pesanan yang masuk dari bot WhatsApp akan tampil otomatis di sini.',
                    ),
                  )
                else
                  for (var i = 0; i < filtered.length; i++) ...[
                    Builder(
                      builder: (context) {
                        final card = _OrderCard(
                          order: filtered[i],
                          pendingApproval: widget.controller
                              .pendingApprovalForOrder(filtered[i].id),
                          latestApproval: widget.controller
                              .latestApprovalForOrder(filtered[i].id),
                          controller: widget.controller,
                        );
                        return i < 2
                            ? StaggerItem(index: 4 + i, child: card)
                            : card;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.pendingApproval,
    required this.latestApproval,
    required this.controller,
  });

  final OrderRecord order;
  final HitlApproval? pendingApproval;
  final HitlApproval? latestApproval;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final status = order.normalizedStatus;
    final (icon, tone) = switch (status) {
      'Siap Kirim' => (Icons.check_circle_outline, BadgeTone.success),
      'Selesai' => (Icons.done_all, BadgeTone.info),
      _ => (Icons.schedule, BadgeTone.warning),
    };
    final displayApproval = pendingApproval ?? latestApproval;

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${order.customerName} (WA)',
                      style: AppText.titleMd(context),
                    ),
                    Text(
                      '${order.orderCode} • ${order.paymentStatus}',
                      style: AppText.labelSm(
                        context,
                        color: order.isPaid
                            ? palette.success
                            : (order.isCashOnDelivery
                                ? palette.warning
                                : palette.secondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusPill(label: status, icon: icon, tone: tone),
                  const SizedBox(height: AppSpacing.xs),
                  PaymentMethodPill(
                    method: order.paymentMethod,
                    isCod: order.isCashOnDelivery,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DeliveryTypePill(order: order),
              if (order.isDeliveryOrder &&
                  status != 'Selesai' &&
                  order.scheduledDateTime != null)
                DeliveryCountdownBadge(
                  targetTime: order.scheduledDateTime!,
                  timeLabel: order.formattedScheduledTime,
                )
              else if (order.isDeliveryOrder &&
                  order.formattedScheduledTime.isNotEmpty)
                StatusPill(
                  label: 'Target ${order.formattedScheduledTime}',
                  icon: Icons.schedule_rounded,
                  tone: BadgeTone.info,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(order.itemsSummary, style: AppText.bodyMd(context)),
          if (displayApproval != null &&
              displayApproval.aiNotes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            NominalStatusBadge(
              text: displayApproval.aiNotes,
              isMatch: displayApproval.isExactMatchFor(order.totalAmount),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Text(
                'Masuk ${formatTime(order.createdAt)}',
                style: AppText.monoMd(context),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatRupiah(order.totalAmount),
                    style: AppText.monoMd(
                      context,
                      color: Colors.black,
                      weight: FontWeight.w700,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (status != 'Selesai') ...[
            const SizedBox(height: AppSpacing.md),
            Builder(
              builder: (context) {
                final hasProof =
                    displayApproval?.proofImageUrl != null &&
                    displayApproval!.proofImageUrl!.isNotEmpty;
                final primaryAction = status == 'Dikemas'
                    ? _buildDikemasAction(context)
                    : FilledButton.icon(
                        onPressed: () async {
                          final err = await controller.advanceOrderStatus(
                            order.id,
                            'Selesai',
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                err ?? 'Pesanan ${order.orderCode} selesai.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.done_all, size: 18),
                        label: Text(
                          order.isCash
                              ? 'Tandai Selesai (uang diterima)'
                              : 'Tandai Selesai',
                        ),
                      );
                final rejectButton = OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.error,
                    side: BorderSide(
                      color: palette.error.withValues(alpha: 0.45),
                    ),
                  ),
                  onPressed: () =>
                      _showRejectDialog(context, displayApproval),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Tolak'),
                );

                if (hasProof) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      primaryAction,
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(child: rejectButton),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _showProofDialog(
                                context,
                                displayApproval.proofImageUrl!,
                              ),
                              icon: const Icon(Icons.receipt_outlined, size: 18),
                              label: const Text('Bukti'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: primaryAction),
                    const SizedBox(width: AppSpacing.sm),
                    rejectButton,
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showRejectDialog(
    BuildContext context,
    HitlApproval? approval,
  ) async {
    final initialReason =
        approval?.rejectReasonOrSuggestedFor(order.totalAmount) ?? '';
    final reasonCtrl = TextEditingController(text: initialReason);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tolak Pesanan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pesanan ${order.orderCode} akan dibatalkan, stok produk akan '
              'dikembalikan otomatis, dan pesanan dihapus dari daftar Pesanan '
              'serta Jadwal.',
              style: AppText.bodyMd(ctx),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Alasan penolakan (opsional)',
                hintText: 'Contoh: Nominal kurang / stok habis',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: ctx.palette.error,
              foregroundColor: ctx.palette.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tolak'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      final err = await controller.rejectOrder(
        order,
        reason: reasonCtrl.text,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              err ??
                  'Pesanan ${order.orderCode} ditolak dan stok dikembalikan.',
            ),
          ),
        );
      }
    }
    reasonCtrl.dispose();
  }

  Widget _buildDikemasAction(BuildContext context) {
    if (order.isCash || order.isPaid) {
      return FilledButton.icon(
        onPressed: () async {
          final err = await controller.approveOrder(order);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                err ?? 'Pesanan ${order.orderCode} ditandai siap kirim.',
              ),
            ),
          );
        },
        icon: const Icon(Icons.check_circle_outline, size: 18),
        label: const Text('Tandai Siap Kirim'),
      );
    }

    final pending = pendingApproval;
    if (pending != null && pending.isExactMatchFor(order.totalAmount)) {
      return FilledButton.icon(
        onPressed: () async {
          final err = await controller.approveOrder(order);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                err ?? 'Pesanan ${order.orderCode} disetujui & siap kirim.',
              ),
            ),
          );
        },
        icon: const Icon(Icons.check_circle_outline, size: 18),
        label: const Text('Setujui'),
      );
    }

    final latest = latestApproval;
    final String label;
    final String reason;
    if (latest == null) {
      label = 'Menunggu bukti transfer';
      reason = 'Belum ada bukti transfer dari pembeli.';
    } else if (latest.detectedAmount > 0 &&
        latest.detectedAmount < order.totalAmount) {
      label = 'Nominal kurang';
      reason = latest.rejectReasonOrSuggestedFor(order.totalAmount);
    } else {
      label = 'Nominal sesuai belum cocok';
      final raw = latest.rejectReasonOrSuggestedFor(order.totalAmount);
      reason = raw.isEmpty ? 'Nominal bukti transfer belum cocok.' : raw;
    }

    return DisabledTapButton(
      label: label,
      onTap: () {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(reason)));
      },
    );
  }

  void _showProofDialog(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.md),
              ),
              child: Image.network(
                url,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  );
                },
                errorBuilder: (errCtx, __, ___) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Gagal memuat foto bukti transfer.',
                    style: AppText.bodyMd(errCtx),
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }
}
