import 'package:flutter/material.dart';

class _NotificationData {
  final String message;
  final bool isError;
  final Duration duration;
  final Key key;
  final VoidCallback? onTap;

  _NotificationData({
    required this.message,
    required this.isError,
    required this.duration,
    this.onTap,
  }) : key = UniqueKey();
}

class _NotificationManager {
  static final _NotificationManager _instance = _NotificationManager._();
  factory _NotificationManager() => _instance;
  _NotificationManager._();

  final List<_NotificationData> _notifications = [];
  OverlayEntry? _overlayEntry;
  final _notifier = ValueNotifier<int>(0);

  void show(
    BuildContext context,
    String message, {
    bool isError = false,
    Duration duration = const Duration(seconds: 5),
    VoidCallback? onTap,
  }) {
    final notification = _NotificationData(
      message: message,
      isError: isError,
      duration: duration,
      onTap: onTap,
    );

    _notifications.add(notification);
    _notifier.value++;

    if (_overlayEntry == null) {
      _overlayEntry = OverlayEntry(
        builder: (context) =>
            _NotificationOverlay(manager: this, notifier: _notifier),
      );
      Overlay.of(context).insert(_overlayEntry!);
    }

    Future.delayed(duration, () => _remove(notification));
  }

  void _remove(_NotificationData notification) {
    _notifications.remove(notification);
    _notifier.value++;

    if (_notifications.isEmpty && _overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
    }
  }

  void dismiss(_NotificationData notification) {
    _remove(notification);
  }

  List<_NotificationData> get notifications =>
      List.unmodifiable(_notifications);
}

/// Affiche une notification toast en haut à droite de l'écran.
///
/// [context] - Le BuildContext actuel
/// [message] - Le message à afficher
/// [isError] - Si true, affiche une notification rouge (erreur), sinon verte (succès)
/// [duration] - Durée d'affichage de la notification (par défaut 5 secondes)
/// [onTap] - Callback optionnel appelé lors du tap sur la notification
void afficherNotification(
  BuildContext context,
  String message, {
  bool isError = false,
  Duration duration = const Duration(seconds: 5),
  VoidCallback? onTap,
}) {
  _NotificationManager().show(
    context,
    message,
    isError: isError,
    duration: duration,
    onTap: onTap,
  );
}

class _NotificationOverlay extends StatelessWidget {
  const _NotificationOverlay({required this.manager, required this.notifier});

  final _NotificationManager manager;
  final ValueNotifier<int> notifier;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 12,
      right: 12,
      child: ValueListenableBuilder<int>(
        valueListenable: notifier,
        builder: (context, _, __) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: manager.notifications
                .map(
                  (n) => _NotificationItem(
                    key: n.key,
                    data: n,
                    onDismiss: () => manager.dismiss(n),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }
}

class _NotificationItem extends StatefulWidget {
  const _NotificationItem({
    super.key,
    required this.data,
    required this.onDismiss,
  });

  final _NotificationData data;
  final VoidCallback onDismiss;

  @override
  State<_NotificationItem> createState() => _NotificationItemState();
}

class _NotificationItemState extends State<_NotificationItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();
  }

  void _handleTap() {
    widget.data.onTap?.call();
    _dismiss();
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      if (mounted) {
        widget.onDismiss();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.transparent,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _handleTap,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 300),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: widget.data.isError ? Colors.red : Colors.green,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: const [
                      BoxShadow(
                        color: Color.fromRGBO(0, 0, 0, 0.15),
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.data.isError
                            ? Icons.error_outline
                            : Icons.check_circle_outline,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          widget.data.message,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
