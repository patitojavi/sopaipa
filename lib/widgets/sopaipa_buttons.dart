import 'package:material_ui/material_ui.dart';

import '../theme/sopaipa_theme.dart';

/// Wrapper táctil obligatorio: press scale 0.98, sin hover glow ni sombras.
class TactilePress extends StatefulWidget {
  const TactilePress({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || widget.onTap == null) return;
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: active ? (_) => _setPressed(true) : null,
      onTapUp: active ? (_) => _setPressed(false) : null,
      onTapCancel: active ? () => _setPressed(false) : null,
      onTap: active ? widget.onTap : null,
      child: AnimatedScale(
        scale: _pressed && active ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Botón primario plano: altura 40–44px, radio 6px, #E59A2B sólido, scale 0.98.
class AmberGlowButton extends StatelessWidget {
  const AmberGlowButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
    this.expand = false,
    this.compact = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool expand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final height = compact ? 40.0 : 42.0;

    final box = Container(
      height: height,
      padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 18),
      decoration: BoxDecoration(
        color: enabled ? SopaipaColors.amber : SopaipaColors.track,
        borderRadius: SopaipaRadii.control,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading) ...[
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: SopaipaColors.onAmber,
              ),
            ),
            const SizedBox(width: 8),
          ] else if (icon != null) ...[
            Icon(
              icon,
              size: 17,
              color: enabled ? SopaipaColors.onAmber : SopaipaColors.textMuted,
            ),
            const SizedBox(width: 7),
          ],
          Text(
            label,
            style: TextStyle(
              color: enabled ? SopaipaColors.onAmber : SopaipaColors.textMuted,
              fontWeight: FontWeight.w600,
              fontSize: 13,
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );

    return TactilePress(
      enabled: enabled,
      onTap: onPressed,
      child: expand ? SizedBox(width: double.infinity, child: box) : box,
    );
  }
}

/// Botón secundario outline/ghost sin relleno: altura 40–42px, radio 6px, scale 0.98.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.ghost = false,
    this.expand = false,
    this.height = 40,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool ghost;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final fg = enabled ? SopaipaColors.textPrimary : SopaipaColors.textMuted;

    final box = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: SopaipaRadii.control,
        border: ghost
            ? null
            : Border.all(color: SopaipaColors.border, width: 1),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: SopaipaColors.textSecondary),
            const SizedBox(width: 7),
          ],
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );

    return TactilePress(
      enabled: enabled,
      onTap: onPressed,
      child: expand ? SizedBox(width: double.infinity, child: box) : box,
    );
  }
}

/// Botón de ícono técnico: 40px, radio 6px, outline sin relleno (o primario sólido si primary=true).
class SquircleActionButton extends StatelessWidget {
  const SquircleActionButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.primary = false,
    this.ghost = false,
    this.size = 40,
    this.iconSize = 18,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool primary;
  final bool ghost;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final effectiveSize = size < 40 ? 40.0 : (size > 44 ? 44.0 : size);

    final bgColor = primary
        ? (enabled ? SopaipaColors.amber : SopaipaColors.track)
        : Colors.transparent;
    final borderColor = primary || ghost
        ? Colors.transparent
        : SopaipaColors.border;
    final fgColor = !enabled
        ? SopaipaColors.textMuted
        : primary
            ? SopaipaColors.onAmber
            : SopaipaColors.textPrimary;

    final button = TactilePress(
      enabled: enabled,
      onTap: onPressed,
      child: Container(
        width: effectiveSize,
        height: effectiveSize,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: SopaipaRadii.control,
          border: primary || ghost
              ? null
              : Border.all(color: borderColor, width: 1),
        ),
        child: Center(
          child: Icon(icon, size: iconSize, color: fgColor),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Card plana de 1 sola capa: fondo #1C1F26, borde 1px #2A2F3A, radio 8px.
/// Usa Material como superficie para que ListTile / RadioListTile / InkWell internos
/// no disparen assertions de visibilidad en modo debug.
class FlatCard extends StatelessWidget {
  const FlatCard({
    super.key,
    required this.child,
    this.padding,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SopaipaColors.surface,
      elevation: 0,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: SopaipaRadii.card,
        side: BorderSide(color: SopaipaColors.border, width: 1),
      ),
      child: padding != null ? Padding(padding: padding!, child: child) : child,
    );
  }
}
