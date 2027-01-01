import 'package:dapur_beku/data/models/hitl_approval.dart';
import 'package:dapur_beku/data/models/order_record.dart';
import 'package:dapur_beku/data/models/product.dart';
import 'package:dapur_beku/data/models/restock_alert.dart';
import 'package:dapur_beku/data/models/seller_settings.dart';
import 'package:dapur_beku/data/repositories/auth_repository.dart';
import 'package:dapur_beku/data/repositories/dapur_beku_repository.dart';
import 'package:dapur_beku/state/app_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<SellerProfile?> fetchProfile() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRepo implements DapurBekuRepository {
  _FakeRepo({
    required this.products,
    required this.orders,
    required this.approvals,
  });

  List<Product> products;
  List<OrderRecord> orders;
  List<HitlApproval> approvals;
  String? lastRejectedOrderId;
  String? lastRejectedApprovalId;
  String? lastRejectedReason;

  @override
  Future<List<Product>> fetchProducts() async => List.of(products);

  @override
  Future<List<OrderRecord>> fetchOrders() async => List.of(orders);

  @override
  Future<List<HitlApproval>> fetchApprovals() async => List.of(approvals);

  @override
  Future<List<RestockAlert>> fetchRestockAlerts() async => const [];

  @override
  Future<SellerSettings> fetchSettings() async => SellerSettings.empty();

  @override
  Future<void> rejectOrder({
    required String orderId,
    String? approvalId,
    String reason = '',
  }) async {
    lastRejectedOrderId = orderId;
    lastRejectedApprovalId = approvalId;
    lastRejectedReason = reason;

    final idx = orders.indexWhere((o) => o.id == orderId);
    if (idx >= 0) {
      final o = orders[idx];
      final wasDeducted =
          o.paymentStatus == 'Lunas' || o.paymentStatus == 'Bayar di Tempat';
      // Simulasi pengembalian stok sesuai RPC `reject_order`
      products = [
        for (final p in products)
          () {
            final qty = o.items
                .where((it) => it.productId == p.id)
                .fold<int>(0, (s, it) => s + it.qty);
            if (qty == 0) return p;
            return Product(
              id: p.id,
              nama: p.nama,
              aliases: p.aliases,
              harga: p.harga,
              availableStock: wasDeducted ? p.availableStock + qty : p.availableStock,
              bookedStock: wasDeducted
                  ? p.bookedStock
                  : (p.bookedStock > qty ? p.bookedStock - qty : 0),
              minStock: p.minStock,
              satuan: p.satuan,
              updatedAt: p.updatedAt,
            );
          }(),
      ];
      orders = [
        for (final cur in orders)
          cur.id == orderId
              ? OrderRecord(
                  id: cur.id,
                  orderCode: cur.orderCode,
                  customerPhone: cur.customerPhone,
                  customerName: cur.customerName,
                  items: cur.items,
                  totalAmount: cur.totalAmount,
                  deliveryMethod: cur.deliveryMethod,
                  deliveryNotes: cur.deliveryNotes,
                  scheduledDate: cur.scheduledDate,
                  scheduledTime: cur.scheduledTime,
                  paymentStatus: 'Dibatalkan',
                  fulfillmentStatus: 'Dibatalkan',
                  createdAt: cur.createdAt,
                  paymentMethod: cur.paymentMethod,
                )
              : cur,
      ];
    }
    approvals = [
      for (final a in approvals)
        (a.id == approvalId || a.orderId == orderId) && a.isPending
            ? HitlApproval(
                id: a.id,
                orderId: a.orderId,
                orderCode: a.orderCode,
                customerPhone: a.customerPhone,
                customerName: a.customerName,
                itemsSummary: a.itemsSummary,
                expectedAmount: a.expectedAmount,
                detectedAmount: a.detectedAmount,
                statusCocok: a.statusCocok,
                aiNotes: a.aiNotes,
                proofImageUrl: a.proofImageUrl,
                approvalStatus: 'Rejected',
                rejectReason: reason,
                createdAt: a.createdAt,
              )
            : a,
    ];
  }

  @override
  Future<void> rejectOrderPayment({
    required String approvalId,
    required String reason,
  }) async {
    throw const PostgrestException(message: 'Seharusnya memakai rejectOrder');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('OrderRecord.isCancelled detects Dibatalkan and Ditolak states', () {
    OrderRecord make(String pay, String ful) => OrderRecord(
      id: 'o1',
      orderCode: 'DB-0001',
      customerPhone: '62811',
      customerName: 'Budi',
      items: const [],
      totalAmount: 50000,
      deliveryMethod: 'Diantar',
      deliveryNotes: '',
      scheduledDate: DateTime(2027, 1, 1),
      scheduledTime: '09:00',
      paymentStatus: pay,
      fulfillmentStatus: ful,
      createdAt: DateTime(2027, 1, 1),
    );

    expect(make('Menunggu Bayar', 'Diproses').isCancelled, isFalse);
    expect(make('Dibatalkan', 'Diproses').isCancelled, isTrue);
    expect(make('Ditolak', 'Diproses').isCancelled, isTrue);
    expect(make('Menunggu Bayar', 'Dibatalkan').isCancelled, isTrue);
    expect(make('Menunggu Bayar', 'Ditolak').isCancelled, isTrue);
  });

  test(
    'rejectOrder restores booked_stock and removes order from Pesanan & Jadwal',
    () async {
      final order = OrderRecord(
        id: 'order-1',
        orderCode: 'DB-9724',
        customerPhone: '628123',
        customerName: 'Ani',
        items: const [
          OrderItem(
            productId: 'p1',
            nama: 'Pempek Palembang',
            qty: 2,
            hargaSatuan: 50000,
            subtotal: 100000,
          ),
          OrderItem(
            productId: 'p2',
            nama: 'Sosis Ayam',
            qty: 5,
            hargaSatuan: 25000,
            subtotal: 125000,
          ),
        ],
        totalAmount: 225000,
        deliveryMethod: 'Diantar',
        deliveryNotes: 'Jl. Merdeka',
        scheduledDate: DateTime.now(),
        scheduledTime: '09:00',
        paymentStatus: 'Menunggu Bayar',
        fulfillmentStatus: 'Diproses',
        createdAt: DateTime.now(),
      );

      final approval = HitlApproval(
        id: 'apr-1',
        orderId: 'order-1',
        orderCode: 'DB-9724',
        customerPhone: '628123',
        customerName: 'Ani',
        itemsSummary: '2x Pempek Palembang, 5x Sosis Ayam',
        expectedAmount: 225000,
        detectedAmount: 150000,
        statusCocok: 'Nominal Kurang',
        aiNotes: 'Kurang Rp75.000',
        proofImageUrl: 'https://example.com/proof.jpg',
        approvalStatus: 'Pending',
        rejectReason: '',
        createdAt: DateTime.now(),
      );

      final repo = _FakeRepo(
        products: [
          Product(
            id: 'p1',
            nama: 'Pempek Palembang',
            aliases: const [],
            harga: 50000,
            availableStock: 10,
            bookedStock: 2,
            minStock: 3,
            satuan: 'pack',
            updatedAt: DateTime.now(),
          ),
          Product(
            id: 'p2',
            nama: 'Sosis Ayam',
            aliases: const [],
            harga: 25000,
            availableStock: 20,
            bookedStock: 5,
            minStock: 3,
            satuan: 'pack',
            updatedAt: DateTime.now(),
          ),
        ],
        orders: [order],
        approvals: [approval],
      );

      final ctrl = AppController(authRepo: _FakeAuthRepository(), repo: repo);
      await ctrl.refresh();

      expect(ctrl.activeOrders, hasLength(1));
      expect(ctrl.scheduledDeliveries, hasLength(1));
      expect(ctrl.pendingApprovals, hasLength(1));
      expect(ctrl.products.firstWhere((p) => p.id == 'p1').readyStock, 8);
      expect(ctrl.products.firstWhere((p) => p.id == 'p2').readyStock, 15);

      final err = await ctrl.rejectOrder(order, reason: 'Nominal kurang');
      expect(err, isNull);
      expect(repo.lastRejectedOrderId, 'order-1');
      expect(repo.lastRejectedApprovalId, 'apr-1');
      expect(repo.lastRejectedReason, 'Nominal kurang');

      // Hilang dari Pesanan, Jadwal, dan antrean HITL Beranda
      expect(ctrl.activeOrders, isEmpty);
      expect(ctrl.scheduledDeliveries, isEmpty);
      expect(ctrl.pendingApprovals, isEmpty);
      expect(ctrl.toPackCount, 0);

      // Stok kembali semula
      final p1 = ctrl.products.firstWhere((p) => p.id == 'p1');
      final p2 = ctrl.products.firstWhere((p) => p.id == 'p2');
      expect(p1.bookedStock, 0);
      expect(p1.readyStock, 10);
      expect(p2.bookedStock, 0);
      expect(p2.readyStock, 20);

      ctrl.dispose();
    },
  );
}
