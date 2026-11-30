import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AlertKind { success, error, warning, info }

class AppAlerts {
  AppAlerts._();

  static Future<void> success(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Entendido',
  }) {
    return _showModal(
      context,
      kind: AlertKind.success,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    );
  }

  static Future<void> error(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Aceptar',
  }) {
    return _showModal(
      context,
      kind: AlertKind.error,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    );
  }

  static Future<void> warning(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Entendido',
  }) {
    return _showModal(
      context,
      kind: AlertKind.warning,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    );
  }

  static Future<void> info(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Entendido',
  }) {
    return _showModal(
      context,
      kind: AlertKind.info,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
    );
  }

  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    String? message,
    Widget? content,
    String confirmLabel = 'Confirmar',
    String cancelLabel = 'Cancelar',
    bool isDanger = false,
    AlertKind kind = AlertKind.warning,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final accent = _accentColor(ctx, isDanger ? AlertKind.error : kind);
        final icon = _iconFor(isDanger ? AlertKind.error : kind);

        return Dialog(
          backgroundColor: ctx.gpCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: ctx.gpBorder),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accent.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(icon, color: accent, size: 32),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: ctx.gpTextPrimary,
                    ),
                  ),
                  if (message != null && message.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: ctx.gpTextSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                  if (content != null) ...[
                    const SizedBox(height: 14),
                    content,
                  ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            foregroundColor: ctx.gpTextPrimary,
                            side: BorderSide(color: ctx.gpBorder),
                          ),
                          child: Text(cancelLabel),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 48),
                            backgroundColor: isDanger
                                ? AppTheme.danger
                                : ctx.gpPrimarySolid,
                            foregroundColor: Colors.white,
                          ),
                          child: Text(confirmLabel),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    return res == true;
  }

  static void toast(
    BuildContext context, {
    required String message,
    AlertKind kind = AlertKind.info,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final accent = _accentColor(context, kind);
    final icon = _iconFor(kind);

    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: context.gpCard,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: accent.withValues(alpha: 0.45), width: 1.2),
        ),
        content: Row(
          children: [
            Icon(icon, color: accent, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: context.gpTextPrimary,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _showModal(
    BuildContext context, {
    required AlertKind kind,
    required String title,
    required String message,
    required String confirmLabel,
  }) {
    return showDialog<void>(
      context: context,
      builder: (ctx) {
        final accent = _accentColor(ctx, kind);
        final icon = _iconFor(kind);
        return Dialog(
          backgroundColor: ctx.gpCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: ctx.gpBorder),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accent.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(icon, color: accent, size: 34),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: ctx.gpTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: ctx.gpTextSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kind == AlertKind.error
                          ? AppTheme.danger
                          : ctx.gpPrimarySolid,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    child: Text(confirmLabel),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static Color _accentColor(BuildContext context, AlertKind kind) {
    switch (kind) {
      case AlertKind.success:
        return context.gpSuccess;
      case AlertKind.error:
        return context.gpDanger;
      case AlertKind.warning:
        return context.gpWarning;
      case AlertKind.info:
        return context.gpPrimary;
    }
  }

  static IconData _iconFor(AlertKind kind) {
    switch (kind) {
      case AlertKind.success:
        return Icons.check_circle_rounded;
      case AlertKind.error:
        return Icons.error_rounded;
      case AlertKind.warning:
        return Icons.warning_amber_rounded;
      case AlertKind.info:
        return Icons.info_rounded;
    }
  }
}
