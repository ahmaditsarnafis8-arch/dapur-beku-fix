import 'package:dapur_beku/data/models/app_notification.dart';
import 'package:dapur_beku/data/models/order_record.dart';
import 'package:dapur_beku/data/repositories/notification_repository.dart';
import 'package:dapur_beku/data/services/local_notification_service.dart';
import 'package:dapur_beku/state/notification_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Repo extends Fake implements NotificationRepository {
  List<AppNotification> rows = [];
  @override
  Future<List<AppNotification>> fetchNotifications({int limit = 50}) async => rows;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final order = OrderRecord.fromMap({'id': 'a', 'payment_method': 'Transfer'});
  test('Pembayaran dan kesiapan kirim terpisah', () {
    expect(order.deliveryProgress, 'Pesanan baru masuk');
    expect(OrderRecord.fromMap({'payment_status': 'Lunas'}).deliveryProgress, 'Sedang dikemas');
    expect(OrderRecord.fromMap({'fulfillment_status': 'Siap Kirim'}).deliveryProgress, 'Akan dikirim');
  });

  test('Lonceng tetap menampilkan pesanan sebelum server, tanpa duplikasi', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = _Repo();
    final controller = NotificationController(repo: repo, localNotifications: LocalNotificationService(), userId: 'seller');
    addTearDown(controller.dispose);
    controller.syncOrders([order]);
    await controller.refresh();
    expect(controller.unreadCount, 1);
    await controller.markAsRead(controller.notifications.single);
    repo.rows = [AppNotification.fromMap({'id': 'server', 'order_id': 'a', 'type': 'order_new'})];
    await controller.refresh();
    expect(controller.notifications.single.id, 'server');
    expect(controller.unreadCount, 0);
  });
}
