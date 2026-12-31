import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_palette.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/order_record.dart';
import '../../data/models/restock_alert.dart';
import '../../state/app_controller.dart';
import '../widgets/app_chrome.dart';
import '../widgets/centered_dialog.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/payment_widgets.dart';
import '../widgets/tab_entrance.dart';

class JadwalScreen extends StatefulWidget {
  const JadwalScreen({
    super.key,
    required this.controller,
    this.onNotificationTap,
    this.openRestockSignal,
    this.openKirimSignal,
  });

  final AppController controller;
  final VoidCallback? onNotificationTap;
  final ValueNotifier<int>? openRestockSignal;
  final ValueNotifier<int>? openKirimSignal;

  @override
  State<JadwalScreen> createState() => _JadwalScreenState();
}

class _JadwalScreenState extends State<JadwalScreen> {
  bool _showKirim = true;

  @override
  void initState() {
    super.initState();
    widget.openRestockSignal?.addListener(_onOpenRestockSignal);
    widget.openKirimSignal?.addListener(_onOpenKirimSignal);
  }

  @override
  void didUpdateWidget(covariant JadwalScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.openRestockSignal != widget.openRestockSignal) {
      oldWidget.openRestockSignal?.removeListener(_onOpenRestockSignal);
      widget.openRestockSignal?.addListener(_onOpenRestockSignal);
    }
    if (oldWidget.openKirimSignal != widget.openKirimSignal) {
      oldWidget.openKirimSignal?.removeListener(_onOpenKirimSignal);
      widget.openKirimSignal?.addListener(_onOpenKirimSignal);
    }
  }

  @override
  void dispose() {
    widget.openRestockSignal?.removeListener(_onOpenRestockSignal);
    widget.openKirimSignal?.removeListener(_onOpenKirimSignal);
    super.dispose();
  }

  void _onOpenRestockSignal() {
    if (!mounted) return;
    setState(() => _showKirim = false);
  }

  void _onOpenKirimSignal() {
    if (!mounted) return;
    setState(() => _showKirim = true);
  }

  void _selectMode(bool showKirim) {
    if (_showKirim == showKirim) return;
    setState(() => _showKirim = showKirim);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final switchDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 280);
    final scheduledOrders = widget.controller.scheduledDeliveries;
    final restocks = widget.controller.syncedRestockAlerts;

    return RefreshIndicator(
      onRefresh: widget.controller.refresh,
      child: ListView(
        padding: tabInsets(context),
        children: [
          StaggerItem(
            index: 0,
            child: FrostHeader(storeName: widget.controller.settings.storeName),
          ),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jadwal Kirim & Isi Ulang',
                        style: AppText.headlineMd(context),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Atur pengiriman pelanggan dan belanja stok',
                        style: AppText.bodyMd(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Segmented Switch dengan indikator geser halus
                StaggerItem(
                  index: 2,
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: palette.surfaceContainer,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: _showKirim ? 0 : 1),
                              duration: disableAnimations
                                  ? Duration.zero
                                  : const Duration(milliseconds: 410),
                              curve: const Cubic(0.32, 0, 0.22, 1),
                              builder: (context, progress, child) {
                                // Kedua tepi menempuh lintasan berbeda. Saat
                                // arah dibalik, bentuk tetap mengikuti posisi.
                                final t = progress;
                                final left = t * t * (1.28 - 0.28 * t);
                                final u = 1 - t;
                                final right = 1 - u * u * (1.28 - 0.28 * u);
                                final stretch = right - left;
                                return FractionalTranslation(
                                  translation: Offset(left / 2, 0),
                                  child: Transform.scale(
                                    alignment: Alignment.centerLeft,
                                    scaleX: 1 + stretch,
                                    scaleY: 1 - 0.22 * stretch,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        child!,
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: FractionallySizedBox(
                                            widthFactor: 0.5,
                                            heightFactor: 1,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(AppRadius.sm),
                                                gradient: LinearGradient(
                                                  begin: Alignment(2 * t - 1.6, -1),
                                                  end: Alignment(2 * t - 0.4, 1),
                                                  colors: [
                                                    Colors.transparent,
                                                    Colors.white.withValues(alpha: stretch * 0.52),
                                                    Colors.transparent,
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: FractionallySizedBox(
                                  widthFactor: 0.5,
                                  heightFactor: 1,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: palette.surfaceLowest,
                                      borderRadius: BorderRadius.circular(AppRadius.sm),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.24),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: palette.onSurface.withValues(alpha: 0.09),
                                          blurRadius: 5,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _SegmentButton(
                                label: 'Jadwal Kirim',
                                count: scheduledOrders.length,
                                selected: _showKirim,
                                duration: switchDuration,
                                onTap: () => _selectMode(true),
                              ),
                            ),
                            Expanded(
                              child: _SegmentButton(
                                label: 'Jadwal Isi Ulang',
                                count: restocks.length,
                                selected: !_showKirim,
                                duration: switchDuration,
                                onTap: () => _selectMode(false),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragEnd: (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    if (velocity < -250 && _showKirim) {
                      _selectMode(false);
                    } else if (velocity > 250 && !_showKirim) {
                      _selectMode(true);
                    }
                  },
                  child: AnimatedSwitcher(
                    duration: switchDuration,
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        ...previousChildren,
                        if (currentChild != null) currentChild,
                      ],
                    ),
                    transitionBuilder: (child, animation) {
                      final isKirimChild =
                          child.key == const ValueKey('jadwal_kirim');
                      final beginOffset = isKirimChild
                          ? const Offset(-0.12, 0)
                          : const Offset(0.12, 0);
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: beginOffset,
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: _showKirim
                        ? Column(
                            key: const ValueKey('jadwal_kirim'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (scheduledOrders.isEmpty)
                                const EmptyStateCard(
                                  icon: Icons.calendar_today_outlined,
                                  title: 'Tidak ada jadwal kirim aktif',
                                  subtitle:
                                      'Semua pesanan terjadwal sudah selesai dikirim.',
                                )
                              else
                                for (
                                  var i = 0;
                                  i < scheduledOrders.length;
                                  i++
                                ) ...[
                                  _DeliveryCard(
                                    order: scheduledOrders[i],
                                    controller: widget.controller,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                            ],
                          )
                        : Column(
                            key: const ValueKey('jadwal_restock'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (restocks.isEmpty)
                                const EmptyStateCard(
                                  icon: Icons.inventory_2_outlined,
                                  title: 'Belum ada saran isi ulang',
                                  subtitle:
                                      'AI akan otomatis mencatat produk saat stok menyentuh batas minimum.',
                                )
                              else
                                for (var i = 0; i < restocks.length; i++) ...[
                                  Builder(
                                    builder: (context) {
                                      final alert = restocks[i];
                                      final isOut = alert.currentAvailable <= 0;
                                      return SurfaceCard(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  width: 40,
                                                  height: 40,
                                                  decoration: BoxDecoration(
                                                    color: palette.surfaceContainer,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          AppRadius.md,
                                                        ),
                                                  ),
                                                  child: Icon(
                                                    isOut
                                                        ? Icons
                                                              .remove_shopping_cart_outlined
                                                        : Icons
                                                              .inventory_outlined,
                                                    color: palette.onSurfaceVariant,
                                                  ),
                                                ),
                                                const SizedBox(
                                                  width: AppSpacing.md,
                                                ),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        alert.productName,
                                                        style: AppText.titleMd(
                                                          context,
                                                        ),
                                                      ),
                                                      Text(
                                                        'Sisa ${alert.currentAvailable} • Rekomendasi +${alert.recommendedRestockQty}',
                                                        style: AppText.monoMd(
                                                          context,
                                                          color: isOut
                                                              ? palette.error
                                                              : palette.primary,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                StatusPill(
                                                  label: isOut
                                                      ? 'Habis'
                                                      : 'Menipis',
                                                  icon: isOut
                                                      ? Icons.error_outline
                                                      : Icons
                                                            .warning_amber_rounded,
                                                  tone: isOut
                                                      ? BadgeTone.error
                                                      : BadgeTone.warning,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.sm,
                                            ),
                                            Text(
                                              alert.aiReason,
                                              style: AppText.bodyMd(context),
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.md,
                                            ),
                                            SizedBox(
                                              width: double.infinity,
                                              child: _RestockButton(
                                                key: ValueKey(alert.id),
                                                controller: widget.controller,
                                                alert: alert,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatefulWidget {
  const _SegmentButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  State<_SegmentButton> createState() => _SegmentButtonState();
}

class _SegmentButtonState extends State<_SegmentButton> {
  bool _highlighted = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final showCount = widget.count > 0;
    final countText = widget.count > 99 ? '99+' : '${widget.count}';
    final hlDuration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 140);

    return SnowstormPressable(
      onTap: widget.onTap,
      variant: widget.selected
          ? SnowstormVariant.tonal
          : SnowstormVariant.text,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onHighlightChanged: (v) {
        if (_highlighted != v) setState(() => _highlighted = v);
      },
      child: AnimatedScale(
          scale: _highlighted && !disableAnimations ? 0.96 : 1.0,
          duration: hlDuration,
          curve: Curves.easeOutCubic,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: AnimatedDefaultTextStyle(
                    duration: widget.duration,
                    curve: Curves.easeOutCubic,
                    style: AppText.labelLg(
                      context,
                      color: widget.selected || _highlighted
                          ? palette.primary
                          : palette.onSurfaceVariant,
                    ),
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (showCount) ...[
                  const SizedBox(width: 6),
                  AnimatedScale(
                    scale: _highlighted && !disableAnimations ? 1.12 : 1.0,
                    duration: hlDuration,
                    curve: Curves.easeOutBack,
                    child: AnimatedContainer(
                      duration: widget.duration,
                      curve: Curves.easeOutCubic,
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.selected
                            ? palette.primary
                            : (_highlighted
                                  ? palette.primary.withValues(alpha: 0.22)
                                  : palette.outlineVariant.withValues(
                                      alpha: 0.85,
                                    )),
                        boxShadow: widget.selected
                            ? [
                                BoxShadow(
                                  color: palette.primary.withValues(
                                    alpha: _highlighted ? 0.35 : 0.18,
                                  ),
                                  blurRadius: _highlighted ? 8 : 4,
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Text(
                            countText,
                            style: AppText.monoMd(
                              context,
                              color: widget.selected
                                  ? palette.onPrimary
                                  : palette.onSurfaceVariant,
                              size: 10.5,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
    );
  }
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard({required this.order, required this.controller});

  final OrderRecord order;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isReady = order.normalizedStatus == 'Siap Kirim';
    final dayLabel = relativeDayLabel(order.scheduledDate);
    final timeLabel = order.formattedScheduledTime;
    final targetDateTime = order.scheduledDateTime;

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
                      timeLabel.isEmpty ? dayLabel : '$dayLabel • $timeLabel',
                      style: AppText.monoMd(
                        context,
                        color: palette.primary,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.customerName} (WA)',
                      style: AppText.titleMd(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusPill(
                    label: order.normalizedStatus,
                    icon: isReady ? Icons.check_circle_outline : Icons.schedule,
                    tone: isReady ? BadgeTone.success : BadgeTone.warning,
                  ),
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
              if (order.isDeliveryOrder && targetDateTime != null)
                DeliveryCountdownBadge(
                  targetTime: targetDateTime,
                  timeLabel: timeLabel,
                )
              else if (order.isDeliveryOrder && timeLabel.isNotEmpty)
                StatusPill(
                  label: 'Target $timeLabel',
                  icon: Icons.schedule_rounded,
                  tone: BadgeTone.info,
                ),
            ],
          ),
          if (order.deliveryNotes.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: palette.surfaceContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: palette.outlineVariant.withValues(alpha: 0.8),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: palette.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      order.deliveryNotes.trim(),
                      style: AppText.bodyMd(
                        context,
                        color: palette.onSurface,
                      ).copyWith(fontWeight: FontWeight.w500, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            order.itemsSummary,
            style: AppText.bodyMd(context, color: palette.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: isReady
                ? FilledButton(
                    onPressed: () async {
                      final err = await controller.advanceOrderStatus(
                        order.id,
                        'Selesai',
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            err ??
                                'Pesanan ${order.orderCode} ditandai terkirim.',
                          ),
                        ),
                      );
                    },
                    child: Text(
                      order.isCash
                          ? 'Tandai Selesai (uang diterima)'
                          : 'Tandai Terkirim',
                    ),
                  )
                : FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.secondaryContainer,
                      foregroundColor: palette.onSecondaryContainer,
                    ),
                    onPressed: () async {
                      final err = await controller.approveOrder(order);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            err ??
                                'Pesanan ${order.orderCode} ditandai siap kirim.',
                          ),
                        ),
                      );
                    },
                    child: const Text('Tandai Siap Kirim'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RestockButton extends StatefulWidget {
  const _RestockButton({super.key, required this.controller, required this.alert});
  final AppController controller;
  final RestockAlert alert;

  @override
  State<_RestockButton> createState() => _RestockButtonState();
}

class _RestockButtonState extends State<_RestockButton> {
  bool _saved = false;

  Future<void> _openDialog() async {
    if (_saved) return;
    final qty = await showCenteredScaleDialog<int>(
      context: context,
      builder: (ctx) => _RestockQuantityDialog(
        controller: widget.controller,
        alert: widget.alert,
      ),
    );
    if (qty == null || !mounted) return;
    setState(() => _saved = true);
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('Stok ${widget.alert.productName} ditambah +$qty.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: _saved ? null : _openDialog,
    icon: Icon(_saved ? Icons.check : Icons.add_circle_outline, size: 18),
    label: Text(_saved ? 'Tersimpan' : 'Isi Ulang'),
  );
}

class _RestockQuantityDialog extends StatefulWidget {
  const _RestockQuantityDialog({
    required this.controller,
    required this.alert,
  });

  final AppController controller;
  final RestockAlert alert;

  @override
  State<_RestockQuantityDialog> createState() => _RestockQuantityDialogState();
}

class _RestockQuantityDialogState extends State<_RestockQuantityDialog> {
  late final TextEditingController _qtyCtrl;
  bool _saving = false;
  String? _error;

  int get _qty => int.tryParse(_qtyCtrl.text.trim()) ?? 0;

  @override
  void initState() {
    super.initState();
    final initial = widget.alert.recommendedRestockQty.clamp(1, 9999);
    _qtyCtrl = TextEditingController(text: '$initial');
    _qtyCtrl.addListener(_onQtyChanged);
  }

  @override
  void dispose() {
    _qtyCtrl.removeListener(_onQtyChanged);
    _qtyCtrl.dispose();
    super.dispose();
  }

  void _onQtyChanged() {
    if (!mounted) return;
    setState(() => _error = null);
  }

  void _step(int delta) {
    if (_saving) return;
    final next = (_qty + delta).clamp(1, 9999);
    final text = '$next';
    _qtyCtrl.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _submit() async {
    final qty = _qty;
    if (qty <= 0) {
      setState(() => _error = 'Jumlah isi ulang minimal 1.');
      return;
    }
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.controller.applyRestockAlert(
      widget.alert.id,
      qty: qty,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.pop(context, qty);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final alert = widget.alert;
    final validQty = _qty > 0;

    return PopScope(
      canPop: !_saving,
      child: Dialog(
        backgroundColor: palette.surfaceLowest,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xl,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: palette.outlineVariant),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: palette.surfaceContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.inventory_2_outlined,
                        color: palette.onSurfaceVariant,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Isi Ulang Stok',
                            style: AppText.headlineMd(context),
                          ),
                          Text(
                            alert.productName,
                            style: AppText.titleMd(
                              context,
                              color: palette.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceLow,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(color: palette.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Stok saat ini',
                                style: AppText.labelMd(context),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${alert.currentAvailable}',
                                style: AppText.monoMd(
                                  context,
                                  color: palette.onSurface,
                                  weight: FontWeight.w700,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 38,
                        color: palette.outlineVariant,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rekomendasi',
                                style: AppText.labelMd(context),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '+${alert.recommendedRestockQty}',
                                style: AppText.monoMd(
                                  context,
                                  color: palette.primary,
                                  weight: FontWeight.w700,
                                  size: 18,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('Jumlah isi ulang', style: AppText.labelLg(context)),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Kurangi',
                      onPressed: _saving || _qty <= 1 ? null : () => _step(-1),
                      icon: const Icon(Icons.remove, size: 18),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: TextField(
                        controller: _qtyCtrl,
                        enabled: !_saving,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: AppText.monoMd(
                          context,
                          color: palette.onSurface,
                          weight: FontWeight.w700,
                          size: 18,
                        ),
                        decoration: const InputDecoration(
                          hintText: '1',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.md,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconButton.filledTonal(
                      tooltip: 'Tambah',
                      onPressed: _saving ? null : () => _step(1),
                      icon: const Icon(Icons.add, size: 18),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _error!,
                    style: AppText.labelMd(context, color: palette.error),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving || !validQty ? null : _submit,
                        child: _saving
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: palette.onPrimary,
                                ),
                              )
                            : const Text('Isi Ulang'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
