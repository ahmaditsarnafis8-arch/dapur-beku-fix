import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/services/notification_service.dart';
import '../core/utils/content_filter.dart';
import '../core/utils/error_message.dart';
import '../core/utils/formatters.dart';
import '../core/utils/sales_report.dart';
import '../data/models/hitl_approval.dart';
import '../data/models/order_record.dart';
import '../data/models/product.dart';
import '../data/models/restock_alert.dart';
import '../data/models/seller_settings.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/dapur_beku_repository.dart';

class AppController extends ChangeNotifier {
  AppController({required this.authRepo, required this.repo});

  final AuthRepository authRepo;
  final DapurBekuRepository repo;

  bool isLoading = true;
  String? errorMessage;

  List<Product> products = const [];
  List<OrderRecord> orders = const [];
  List<HitlApproval> approvals = const [];
  List<RestockAlert> restockAlerts = const [];
  SellerSettings settings = SellerSettings.empty();
  SellerProfile? profile;

  RealtimeChannel? _channel;
  Timer? _debounce;
  Timer? _stockFlushTimer;
  bool _stockFlushing = false;
  int _stockVersion = 0;
  final Map<String, int> _pendingDeltas = {};
  final Map<String, List<Completer<String?>>> _pendingStockWaiters = {};
  bool _hasInitialSnapshot = false;
  final Map<String, ({String paymentStatus, String fulfillmentStatus})>
      _knownOrderStates = {};

  // --- Memoization cache berbasis identitas referensi agar aman untuk mutasi langsung ---
  List<Product>? _cachedProductsForAttention;
  List<Product> _cachedAttentionProducts = const [];
  List<Product>? _cachedProductsForOverstock;
  List<Product> _cachedOverstockProducts = const [];
  List<HitlApproval>? _cachedApprovalsForPending;
  List<OrderRecord>? _cachedOrdersForPending;
  List<HitlApproval> _cachedPendingApprovals = const [];
  List<OrderRecord>? _cachedOrdersForActive;
  List<OrderRecord> _cachedActiveOrders = const [];
  List<OrderRecord>? _cachedOrdersForScheduled;
  List<OrderRecord> _cachedScheduledDeliveries = const [];
  List<OrderRecord>? _cachedOrdersForConflicts;
  List<
      ({
        String key,
        DateTime date,
        String timeLabel,
        List<OrderRecord> orders,
      })> _cachedConflictingGroups = const [];

  // --- Computed metrics untuk Beranda, Order, & AssistiveTouch AI ---

  List<Product> get attentionProducts {
    if (!identical(_cachedProductsForAttention, products)) {
      _cachedProductsForAttention = products;
      _cachedAttentionProducts =
          products.where((p) => p.status != StockStatus.aman).toList()
            ..sort((a, b) => a.readyStock.compareTo(b.readyStock));
    }
    return _cachedAttentionProducts;
  }

  List<Product> get overstockProducts {
    if (!identical(_cachedProductsForOverstock, products)) {
      _cachedProductsForOverstock = products;
      _cachedOverstockProducts = products
          .where((p) => p.readyStock >= p.minStock * 4 && p.readyStock >= 15)
          .toList();
    }
    return _cachedOverstockProducts;
  }

  List<HitlApproval> get pendingApprovals {
    if (!identical(_cachedApprovalsForPending, approvals) ||
        !identical(_cachedOrdersForPending, orders)) {
      _cachedApprovalsForPending = approvals;
      _cachedOrdersForPending = orders;
      _cachedPendingApprovals = approvals.where((a) {
        if (!a.isPending) return false;
        final linked = orderById(a.orderId);
        return linked == null || !linked.isCancelled;
      }).toList();
    }
    return _cachedPendingApprovals;
  }

  List<OrderRecord> get activeOrders {
    if (!identical(_cachedOrdersForActive, orders)) {
      _cachedOrdersForActive = orders;
      _cachedActiveOrders = orders.where((o) => !o.isCancelled).toList();
    }
    return _cachedActiveOrders;
  }

  List<OrderRecord> get todayDeliveries {
    final now = DateTime.now();
    return activeOrders
        .where(
          (o) =>
              o.isConfirmed &&
              isSameDay(o.scheduledDate, now) &&
              o.normalizedStatus != 'Selesai',
        )
        .toList();
  }

  int get totalRevenue => activeOrders
      .where((o) => o.isPaid)
      .fold<int>(0, (sum, o) => sum + o.totalAmount);

  static const int maxOverOrderLimit = 15;

  int get effectiveDailyOrderLimit => maxOverOrderLimit;

  int get toPackCount =>
      activeOrders.where((o) => o.normalizedStatus == 'Dikemas').length;

  bool get isOverOrder =>
      settings.overOrderAlertEnabled && toPackCount > maxOverOrderLimit;

  /// Semua pesanan aktif yang harus masuk ke Jadwal Kirim:
  /// pesanan sudah terkonfirmasi atau pesanan wajib diantar yang belum selesai.
  List<OrderRecord> get scheduledDeliveries {
    if (!identical(_cachedOrdersForScheduled, orders)) {
      _cachedOrdersForScheduled = orders;
      final list = activeOrders
          .where(
            (o) =>
                o.normalizedStatus != 'Selesai' &&
                (o.isConfirmed || o.isDeliveryOrder),
          )
          .toList();
      list.sort((a, b) {
        final da = a.scheduledDateTime ?? a.scheduledDate;
        final db = b.scheduledDateTime ?? b.scheduledDate;
        return da.compareTo(db);
      });
      _cachedScheduledDeliveries = list;
    }
    return _cachedScheduledDeliveries;
  }

  /// Kelompok jadwal antar yang bertabrakan (2+ order pada tanggal & jam sama).
  List<
      ({
        String key,
        DateTime date,
        String timeLabel,
        List<OrderRecord> orders,
      })> get conflictingScheduleGroups {
    if (!identical(_cachedOrdersForConflicts, orders)) {
      _cachedOrdersForConflicts = orders;
      final grouped = <String, List<OrderRecord>>{};
      for (final o in scheduledDeliveries) {
        final key = o.scheduleConflictKey;
        if (key == null) continue;
        grouped.putIfAbsent(key, () => []).add(o);
      }
      final result = <({
        String key,
        DateTime date,
        String timeLabel,
        List<OrderRecord> orders,
      })>[];
      for (final entry in grouped.entries) {
        if (entry.value.length < 2) continue;
        final sample = entry.value.first;
        result.add((
          key: entry.key,
          date: sample.scheduledDate,
          timeLabel: sample.formattedScheduledTime,
          orders: entry.value,
        ));
      }
      result.sort((a, b) => a.key.compareTo(b.key));
      _cachedConflictingGroups = result;
    }
    return _cachedConflictingGroups;
  }

  int get jadwalKirimCount => scheduledDeliveries.length;
  int get jadwalRestockCount => syncedRestockAlerts.length;
  int get jadwalTotalCount => jadwalKirimCount + jadwalRestockCount;

  /// Jumlah order baru masuk yang statusnya belum berubah (`Dikemas`).
  int get incomingOrderCount => toPackCount;

  int get aiInsightCount {
    var count = 0;
    if (isOverOrder) count++;
    if (attentionProducts.isNotEmpty) count++;
    if (pendingApprovals.isNotEmpty) count++;
    if (conflictingScheduleGroups.isNotEmpty) count++;
    if (overstockProducts.isNotEmpty) count++;
    return count;
  }

  /// Jumlah total peringatan aktif untuk badge angka AssistiveTouch AI.
  int get aiAlertCount =>
      attentionProducts.length +
      pendingApprovals.length +
      overstockProducts.length +
      conflictingScheduleGroups.length +
      (isOverOrder ? 1 : 0);

  OrderRecord? orderById(String orderId) {
    for (final o in orders) {
      if (o.id == orderId) return o;
    }
    return null;
  }

  HitlApproval? pendingApprovalForOrder(String orderId) {
    for (final a in pendingApprovals) {
      if (a.orderId == orderId) return a;
    }
    return null;
  }

  HitlApproval? latestApprovalForOrder(String orderId) {
    for (final a in approvals) {
      if (a.orderId == orderId) return a;
    }
    return null;
  }

  /// Bucket penjualan bulanan berbasis waktu lokal untuk Settings & ekspor laporan.
  List<MonthlySalesBucket> get monthlySalesBuckets =>
      groupPaidOrdersByMonth(orders);

  /// Ringkasan penjualan per bulan untuk tab Settings.
  Map<String, ({int count, int revenue})> get monthlySalesSummary {
    final map = <String, ({int count, int revenue})>{};
    for (final bucket in monthlySalesBuckets) {
      map[bucket.monthLabel] = (
        count: bucket.orderCount,
        revenue: bucket.totalRevenue,
      );
    }
    return map;
  }

  Future<void> start() async {
    await refresh();
    if (_disposed) return;
    _channel ??= repo.subscribeAll(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 250), refresh);
    });
  }

  Future<void> refresh() async {
    if (_disposed) return;
    final version = ++_snapshot;
    final confirmed = _confirmedStock.toSet();
    final stockVersion = _stockVersion;
    try {
      final results = await Future.wait([
        repo.fetchProducts(),
        repo.fetchOrders(),
        repo.fetchApprovals(),
        repo.fetchRestockAlerts(),
        repo.fetchSettings(),
        authRepo.fetchProfile(),
      ]);
      if (_disposed || version != _snapshot) return;
      if (stockVersion != _stockVersion) {
        _scheduleStockRefresh();
        return;
      }
      _confirmedStock.removeAll(confirmed);
      _pendingStock.removeAll(confirmed);
      products = _applyPendingStock(results[0] as List<Product>);
      final nextOrders = results[1] as List<OrderRecord>;
      approvals = results[2] as List<HitlApproval>;
      restockAlerts = results[3] as List<RestockAlert>;
      settings = results[4] as SellerSettings;
      profile = results[5] as SellerProfile?;
      _emitOrderNotifications(nextOrders);
      orders = nextOrders;
      errorMessage = null;
    } catch (e) {
      if (!_disposed && version == _snapshot) errorMessage = friendlyError(e);
    } finally {
      if (!_disposed && version == _snapshot) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  void _emitOrderNotifications(List<OrderRecord> nextOrders) {
    if (!_hasInitialSnapshot) {
      for (final o in nextOrders) {
        _knownOrderStates[o.id] = (
          paymentStatus: o.paymentStatus,
          fulfillmentStatus: o.fulfillmentStatus,
        );
      }
      _hasInitialSnapshot = true;
      return;
    }

    for (final o in nextOrders) {
      final prev = _knownOrderStates[o.id];
      if (prev == null) {
        if (!o.isCancelled) {
          NotificationService.show(
            title: 'Pesanan Masuk ${o.orderCode}',
            body:
                '${o.customerName} (${o.paymentMethod.label}) • ${formatRupiah(o.totalAmount)}',
          );
        }
      } else {
        if (prev.paymentStatus != o.paymentStatus && o.isPaid) {
          NotificationService.show(
            title: 'Pesanan ${o.orderCode} Diterima (Lunas)',
            body: '${o.customerName} • ${o.itemsSummary}',
          );
        }
        if (prev.fulfillmentStatus != o.fulfillmentStatus &&
            o.normalizedStatus == 'Selesai') {
          NotificationService.show(
            title: 'Pesanan ${o.orderCode} Selesai',
            body: 'Pesanan ${o.customerName} telah selesai diproses.',
          );
        }
      }
      _knownOrderStates[o.id] = (
        paymentStatus: o.paymentStatus,
        fulfillmentStatus: o.fulfillmentStatus,
      );
    }
  }

  Product _withStock(Product p, int availableStock) => Product(
        id: p.id,
        nama: p.nama,
        aliases: p.aliases,
        harga: p.harga,
        availableStock: availableStock,
        bookedStock: p.bookedStock,
        minStock: p.minStock,
        satuan: p.satuan,
        updatedAt: DateTime.now(),
      );

  List<Product> _applyPendingStock(List<Product> fetched) {
    if (_pendingDeltas.isEmpty) return fetched;
    return [
      for (final p in fetched)
        if (_pendingDeltas.containsKey(p.id))
          _withStock(
            p,
            math.max(p.bookedStock, p.availableStock + _pendingDeltas[p.id]!),
          )
        else
          p,
    ];
  }

  void _scheduleStockRefresh() {
    if (_disposed) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), refresh);
  }

  /// Optimistis: UI langsung berubah, lalu beberapa ketukan beruntun digabung
  /// menjadi satu panggilan server agar tombol + / - terasa instan.
  Future<String?> adjustStock(String productId, int delta) async {
    final index = products.indexWhere((p) => p.id == productId);
    if (index < 0) return 'Produk tidak ditemukan.';
    final current = products[index];
    final nextStock = current.availableStock + delta;
    if (nextStock < current.bookedStock) {
      return 'Stok tidak boleh kurang dari jumlah yang sedang dipesan pembeli';
    }

    final nextProducts = List<Product>.from(products);
    nextProducts[index] = _withStock(current, nextStock);
    products = nextProducts;
    _stockVersion++;
    _pendingDeltas[productId] = (_pendingDeltas[productId] ?? 0) + delta;
    final completer = Completer<String?>();
    _pendingStockWaiters.putIfAbsent(productId, () => []).add(completer);
    notifyListeners();

    _stockFlushTimer?.cancel();
    _stockFlushTimer = Timer(
      const Duration(milliseconds: 140),
      _flushPendingStock,
    );
    return completer.future;
  }

  Future<void> _flushPendingStock() async {
    if (_disposed || _stockFlushing || _pendingDeltas.isEmpty) return;
    _stockFlushing = true;
    final batch = Map<String, int>.from(_pendingDeltas);
    final waiters = Map<String, List<Completer<String?>>>.from(
      _pendingStockWaiters,
    );
    _pendingStockWaiters.clear();
    try {
      for (final entry in batch.entries) {
        final productId = entry.key;
        final delta = entry.value;
        final productWaiters = waiters[productId] ?? const [];
        try {
          await repo.adjustStock(productId, delta);
          _stockVersion++;
          _removePendingDelta(productId, delta);
          for (final c in productWaiters) {
            if (!c.isCompleted) c.complete(null);
          }
        } catch (e) {
          _stockVersion++;
          _removePendingDelta(productId, delta);
          _revertOptimisticStock(productId, delta);
          final message = friendlyError(e);
          for (final c in productWaiters) {
            if (!c.isCompleted) c.complete(message);
          }
        }
      }
    } finally {
      _stockFlushing = false;
    }
    if (_disposed) return;
    if (_pendingDeltas.isNotEmpty) {
      _stockFlushTimer?.cancel();
      _stockFlushTimer = Timer(
        const Duration(milliseconds: 140),
        _flushPendingStock,
      );
    } else {
      _scheduleStockRefresh();
    }
  }

  void _removePendingDelta(String productId, int delta) {
    final left = (_pendingDeltas[productId] ?? 0) - delta;
    if (left == 0) {
      _pendingDeltas.remove(productId);
    } else {
      _pendingDeltas[productId] = left;
    }
  }

  void _revertOptimisticStock(String productId, int delta) {
    final index = products.indexWhere((p) => p.id == productId);
    if (index < 0) return;
    final p = products[index];
    final reverted = math.max(p.bookedStock, p.availableStock - delta);
    final next = List<Product>.from(products);
    next[index] = _withStock(p, reverted);
    products = next;
    notifyListeners();
  }

  Future<String?> updateProduct({
    required String id,
    required String nama,
    required int harga,
    required int availableStock,
  }) async {
    final cleanName = ContentFilter.sanitizeText(nama);
    if (cleanName.isEmpty) {
      return 'Nama produk wajib diisi.';
    }
    if (cleanName.length > 80) {
      return 'Nama produk maksimal 80 karakter.';
    }
    final filterErr = ContentFilter.validateCustomerFacingText(cleanName);
    if (filterErr != null) return filterErr;
    if (harga <= 0) {
      return 'Harga harus lebih dari Rp.0.';
    }
    if (availableStock < 0 || availableStock > 999999) {
      return 'Jumlah stok tidak valid.';
    }
    try {
      await repo.updateProduct(
        id: id,
        nama: cleanName,
        harga: harga,
        availableStock: availableStock,
      );
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> addProduct({
    required String nama,
    required int harga,
    required int availableStock,
    required int minStock,
    required String satuan,
  }) async {
    try {
      await repo.addProduct(
        nama: nama,
        harga: harga,
        availableStock: availableStock,
        minStock: minStock,
        satuan: satuan,
      );
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> deleteProduct(Product product) async {
    if (product.bookedStock > 0) {
      return 'Menu masih dipesan pembeli (${product.bookedStock} ${product.satuan}). Selesaikan atau batalkan pesanan dulu.';
    }
    try {
      await repo.deleteProduct(product.id);
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> approveOrder(OrderRecord order) async {
    try {
      final approval = pendingApprovalForOrder(order.id);
      if (!order.isConfirmed) {
        await repo.approveOrderPayment(
          orderId: order.id,
          approvalId: approval?.id,
        );
      }
      await repo.updateOrderFulfillmentStatus(order.id, 'Siap Kirim');
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> approveHitlOnly(HitlApproval approval) async {
    try {
      await repo.approveOrderPayment(
        orderId: approval.orderId,
        approvalId: approval.id,
      );
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> rejectHitl(HitlApproval approval, String reason) async {
    try {
      final order = orderById(approval.orderId);
      if (order != null) {
        await repo.rejectOrder(
          orderId: order.id,
          approvalId: approval.id,
          reason: reason,
        );
      } else {
        await repo.rejectOrderPayment(approvalId: approval.id, reason: reason);
      }
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// Menolak pesanan dari halaman Pesanan/Jadwal, mengembalikan stok produk,
  /// dan menyembunyikan pesanan dari daftar aktif serta jadwal kirim.
  Future<String?> rejectOrder(OrderRecord order, {String reason = ''}) async {
    try {
      final approval = pendingApprovalForOrder(order.id);
      await repo.rejectOrder(
        orderId: order.id,
        approvalId: approval?.id,
        reason: reason,
      );
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> advanceOrderStatus(String orderId, String nextStatus) async {
    try {
      await repo.updateOrderFulfillmentStatus(orderId, nextStatus);
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// Daftar restock tersinkronisasi antara tabel `restock_alerts` dan produk
  /// yang stoknya menipis/habis di navigasi Stok & AssistiveTouch AI.
  List<RestockAlert> get syncedRestockAlerts {
    final activeDbAlerts = restockAlerts.where((a) => !a.isResolved).toList();
    final coveredProductIds = {
      for (final a in activeDbAlerts)
        if (a.productId.isNotEmpty) a.productId,
    };

    final merged = <RestockAlert>[...activeDbAlerts];
    for (final p in attentionProducts) {
      if (coveredProductIds.contains(p.id)) continue;
      final isOut = p.status == StockStatus.habis;
      final threshold = p.lowStockThreshold;
      final targetStock = math.max(threshold * 2, threshold + 5);
      final recommendedQty = math.max(1, targetStock - p.readyStock);
      merged.add(
        RestockAlert(
          id: 'sync:${p.id}',
          productId: p.id,
          productName: p.nama,
          currentAvailable: p.readyStock,
          minStock: threshold,
          recommendedRestockQty: recommendedQty,
          aiReason: isOut
              ? 'Stok ${p.nama} sudah habis (0 ${p.satuan}). Segera isi ulang agar pesanan tidak tertunda.'
              : 'Stok ${p.nama} menipis (${p.readyStock} ${p.satuan}, minimum $threshold ${p.satuan}). Disarankan segera isi ulang.',
          isResolved: false,
          createdAt: p.updatedAt,
        ),
      );
    }

    merged.sort((a, b) => a.currentAvailable.compareTo(b.currentAvailable));
    merged.removeWhere((a) => _confirmedStock.contains(
          a.productId.isEmpty ? a.id : a.productId,
        ));
    return merged;
  }

  final _pendingStock = <String>{};
  final _confirmedStock = <String>{};
  bool _disposed = false;
  int _snapshot = 0;

  Future<String?> applyRestockAlert(String alertId, {int? qty}) async {
    final alert = syncedRestockAlerts.where((a) => a.id == alertId).firstOrNull;
    if (alert == null) return 'Saran stok sudah tidak aktif.';
    final amount = (qty ?? alert.recommendedRestockQty).clamp(1, 9999);
    final key = alert.productId.isEmpty ? alertId : alert.productId;
    if (!_pendingStock.add(key)) return 'Stok sedang diperbarui.';
    try {
      if (alert.productId.isNotEmpty) {
        await repo.adjustStock(alert.productId, amount);
      } else {
        await repo.applyRestockAlert(alertId);
      }
      if (!_disposed) {
        _confirmedStock.add(key);
        _debounce?.cancel();
        _debounce = Timer(const Duration(milliseconds: 180), refresh);
      }
      return null;
    } catch (e) {
      _pendingStock.remove(key);
      return friendlyError(e);
    }
  }

  Future<String?> requestWaPairing(String rawPhone) async {
    try {
      await repo.requestWaPairing(rawPhone);
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> requestWaDisconnect() async {
    try {
      await repo.requestWaDisconnect();
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updateSettings(Map<String, dynamic> fields) async {
    try {
      await repo.updateSettings(fields);
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updatePaymentMethods({
    bool? acceptCash,
    bool? acceptTransfer,
    bool? transferAutoApprove,
  }) async {
    final nextCash = acceptCash ?? settings.acceptCash;
    final nextTransfer = acceptTransfer ?? settings.acceptTransfer;
    if (!nextCash && !nextTransfer) {
      return 'Minimal satu metode pembayaran harus aktif.';
    }
    try {
      await repo.updateSettings({
        if (acceptCash != null) 'accept_cash': acceptCash,
        if (acceptTransfer != null) 'accept_transfer': acceptTransfer,
        if (transferAutoApprove != null)
          'transfer_auto_approve': transferAutoApprove,
      });
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updateAiPersona(String rawPersona) async {
    final sanitized = ContentFilter.sanitizeText(rawPersona);
    final err = ContentFilter.validateAiPersona(sanitized);
    if (err != null) return err;
    try {
      await repo.updateSettings({'ai_persona': sanitized});
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updatePaymentSettings({
    required String bankName,
    required String bankAccountNumber,
    required String bankAccountHolder,
    required String paymentInstruction,
  }) async {
    final cleanInstruction = ContentFilter.sanitizeText(
      paymentInstruction,
      allowNewlines: true,
    );
    final err = ContentFilter.validateCustomerFacingText(cleanInstruction);
    if (err != null) return err;
    try {
      await repo.updateSettings({
        'bank_name': bankName.trim(),
        'bank_account_number': bankAccountNumber.trim(),
        'bank_account_holder': bankAccountHolder.trim(),
        'payment_instruction': cleanInstruction,
      });
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> updateProfile({
    String? ownerName,
    String? storeName,
    String? storePhone,
  }) async {
    if (storeName != null) {
      final err = ContentFilter.validateCustomerFacingText(storeName);
      if (err != null) return err;
    }
    try {
      await authRepo.updateProfile(
        ownerName: ownerName,
        storeName: storeName,
        storePhone: storePhone,
      );
      await refresh();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    _stockFlushTimer?.cancel();
    for (final waiters in _pendingStockWaiters.values) {
      for (final c in waiters) {
        if (!c.isCompleted) c.complete(null);
      }
    }
    _pendingStockWaiters.clear();
    if (_channel != null) {
      Supabase.instance.client.removeChannel(_channel!);
    }
    super.dispose();
  }
}
