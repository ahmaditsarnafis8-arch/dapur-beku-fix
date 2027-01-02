import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/models/app_notification.dart';
import '../state/app_controller.dart';
import '../state/notification_controller.dart';
import '../state/theme_controller.dart';
import 'app_tabs.dart';
import 'screens/beranda_screen.dart';
import 'screens/jadwal_screen.dart';
import 'screens/order_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stok_screen.dart';
import 'widgets/app_chrome.dart';
import 'widgets/draggable_assistive_button.dart';
import 'widgets/liquid_glass.dart';
import 'widgets/notification_center_sheet.dart';
import 'widgets/notifications_sheet.dart';
import 'widgets/tab_entrance.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    required this.notificationController,
    required this.themeController,
  });

  final AppController controller;
  final NotificationController notificationController;
  final ThemeController themeController;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = AppTabs.beranda;
  int _slideDirection = 0;
  final ValueNotifier<int> _openRestockSignal = ValueNotifier<int>(0);
  final ValueNotifier<int> _openJadwalKirimSignal = ValueNotifier<int>(0);
  StreamSubscription<AppNotification>? _notifSub;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_syncOrders);
    widget.controller.start();
    _bindNotifications();
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncOrders);
      widget.controller.addListener(_syncOrders);
    }
    if (oldWidget.notificationController != widget.notificationController) {
      _notifSub?.cancel();
      _bindNotifications();
    }
  }

  void _syncOrders() => widget.notificationController.syncOrders(widget.controller.orders);

  void _bindNotifications() {
    widget.notificationController.start(
      onNotificationTap: () {
        if (mounted) _setTab(AppTabs.order);
      },
    );
    _notifSub = widget.notificationController.onForegroundOrderNew.listen((
      notif,
    ) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${notif.title}: ${notif.body}')),
      );
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    widget.controller.removeListener(_syncOrders);
    _openRestockSignal.dispose();
    _openJadwalKirimSignal.dispose();
    super.dispose();
  }

  void _setTab(int i) {
    if (i == _index) return;
    setState(() {
      _slideDirection = i > _index ? 1 : -1;
      _index = i;
    });
  }

  void _openRestockTab() {
    _openRestockSignal.value++;
    _setTab(AppTabs.jadwal);
  }

  void _openJadwalKirimTab() {
    _openJadwalKirimSignal.value++;
    _setTab(AppTabs.jadwal);
  }

  void _openNotifications() =>
      showNotificationsSheet(context, widget.controller, _setTab);

  Widget _glassTab({required Widget child}) {
    return LiquidGlass(
      borderRadius: BorderRadius.zero,
      blur: 0,
      child: SafeArea(top: false, bottom: false, child: child),
    );
  }

  Widget _buildPageStack() {
    final pages = [
      _glassTab(
        child: TabEntrance(
          isActive: _index == AppTabs.beranda,
          slideDirection: _slideDirection,
          child: _ActiveTabBody(
            controller: widget.controller,
            isActive: _index == AppTabs.beranda,
            builder: () => BerandaScreen(
              controller: widget.controller,
              onNavigateTab: _setTab,
              onNotificationTap: _openNotifications,
            ),
          ),
        ),
      ),
      _glassTab(
        child: TabEntrance(
          isActive: _index == AppTabs.stok,
          slideDirection: _slideDirection,
          child: _ActiveTabBody(
            controller: widget.controller,
            isActive: _index == AppTabs.stok,
            builder: () => StokScreen(
              controller: widget.controller,
              onNotificationTap: _openNotifications,
            ),
          ),
        ),
      ),
      _glassTab(
        child: TabEntrance(
          isActive: _index == AppTabs.settings,
          slideDirection: _slideDirection,
          child: _ActiveTabBody(
            controller: widget.controller,
            isActive: _index == AppTabs.settings,
            builder: () => SettingsScreen(
              controller: widget.controller,
              themeController: widget.themeController,
              onNotificationTap: _openNotifications,
            ),
          ),
        ),
      ),
      _glassTab(
        child: TabEntrance(
          isActive: _index == AppTabs.order,
          slideDirection: _slideDirection,
          child: _ActiveTabBody(
            controller: widget.controller,
            isActive: _index == AppTabs.order,
            builder: () => OrderScreen(
              controller: widget.controller,
              onNotificationTap: _openNotifications,
            ),
          ),
        ),
      ),
      _glassTab(
        child: TabEntrance(
          isActive: _index == AppTabs.jadwal,
          slideDirection: _slideDirection,
          child: _ActiveTabBody(
            controller: widget.controller,
            isActive: _index == AppTabs.jadwal,
            builder: () => JadwalScreen(
              controller: widget.controller,
              onNotificationTap: _openNotifications,
              openRestockSignal: _openRestockSignal,
              openKirimSignal: _openJadwalKirimSignal,
            ),
          ),
        ),
      ),
    ];

    return IndexedStack(
      index: _index,
      sizing: StackFit.expand,
      children: [
        for (var i = 0; i < pages.length; i++)
          TickerMode(enabled: i == _index, child: pages[i]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: ListenableBuilder(
        listenable: widget.controller,
        child: _buildPageStack(),
        builder: (context, pageStack) {
          if (widget.controller.isLoading &&
              widget.controller.products.isEmpty &&
              widget.controller.orders.isEmpty) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          final showOrb =
              widget.controller.settings.stockAlertEnabled ||
              widget.controller.settings.overOrderAlertEnabled;

          return Scaffold(
            backgroundColor: Colors.transparent,
            body: Stack(
              fit: StackFit.expand,
              children: [
                const Positioned.fill(
                  child: RepaintBoundary(child: GlassBackdrop()),
                ),
                NotificationScope(
                  controller: widget.notificationController,
                  onNavigateTab: _setTab,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Column(
                          children: [
                            RepaintBoundary(
                              child: FrostHeader(
                                storeName: widget.controller.settings.storeName,
                                bottomChild: _index == AppTabs.beranda
                                    ? BerandaSummaryCard(
                                        controller: widget.controller,
                                      )
                                    : null,
                              ),
                            ),
                            Expanded(child: pageStack!),
                          ],
                        ),
                      ),
                      if (showOrb)
                        Positioned.fill(
                          child: DraggableAssistiveButton(
                            controller: widget.controller,
                            onNavigateTab: _setTab,
                            onNavigateRestock: _openRestockTab,
                            onNavigateJadwalKirim: _openJadwalKirimTab,
                          ),
                        ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: FloatingGlassNav(
                          currentIndex: _index,
                          orderBadgeCount: widget.controller.incomingOrderCount,
                          jadwalBadgeCount: widget.controller.jadwalTotalCount,
                          onSelect: _setTab,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ActiveTabBody extends StatefulWidget {
  const _ActiveTabBody({
    required this.controller,
    required this.isActive,
    required this.builder,
  });

  final AppController controller;
  final bool isActive;
  final Widget Function() builder;

  @override
  State<_ActiveTabBody> createState() => _ActiveTabBodyState();
}

class _ActiveTabBodyState extends State<_ActiveTabBody> {
  late Widget _page;

  @override
  void initState() {
    super.initState();
    _page = widget.builder();
    if (widget.isActive) widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant _ActiveTabBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.isActive) {
        oldWidget.controller.removeListener(_handleControllerChanged);
      }
      if (widget.isActive) {
        widget.controller.addListener(_handleControllerChanged);
      }
      _page = widget.builder();
      return;
    }

    if (oldWidget.isActive != widget.isActive) {
      if (widget.isActive) {
        widget.controller.addListener(_handleControllerChanged);
        _page = widget.builder();
      } else {
        widget.controller.removeListener(_handleControllerChanged);
      }
    } else if (widget.isActive && oldWidget.builder != widget.builder) {
      _page = widget.builder();
    }
  }

  void _handleControllerChanged() {
    if (!mounted || !widget.isActive) return;
    setState(() => _page = widget.builder());
  }

  @override
  void dispose() {
    if (widget.isActive) {
      widget.controller.removeListener(_handleControllerChanged);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _page;
}
