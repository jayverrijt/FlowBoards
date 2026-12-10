import 'package:flutter/material.dart';

import '../../utils/desktop_window.dart';

class DesktopWindowShell extends StatelessWidget {
  const DesktopWindowShell({
    super.key,
    required this.child,
    this.darkControls = true,
  });

  final Widget child;
  final bool darkControls;

  @override
  Widget build(BuildContext context) {
    if (!isMacDesktop && !isWindowsDesktop) {
      return child;
    }

    final iconColor = darkControls
        ? Colors.white.withValues(alpha: 0.85)
        : const Color(0xFF374151);

    return Stack(
      children: [
        child,
        // Invisible top drag strip for moving the frameless window
        Positioned(
          top: 0,
          left: isMacDesktop ? 76 : 0,
          right: isWindowsDesktop ? 132 : 0,
          height: 32,
          child: buildDesktopDragArea(
            child: const SizedBox.expand(),
          ),
        ),
        // Custom in-app window controls for Windows
        if (isWindowsDesktop)
          Positioned(
            top: 6,
            right: 10,
            child: Container(
              decoration: BoxDecoration(
                color: darkControls
                    ? Colors.black.withValues(alpha: 0.25)
                    : Colors.black.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _WinBtn(
                    icon: Icons.remove,
                    color: iconColor,
                    tooltip: 'Minimize',
                    onTap: minimizeDesktopWindow,
                  ),
                  _WinBtn(
                    icon: Icons.crop_square_rounded,
                    color: iconColor,
                    tooltip: 'Maximize',
                    onTap: toggleMaximizeDesktopWindow,
                  ),
                  _WinBtn(
                    icon: Icons.close,
                    color: iconColor,
                    hoverColor: const Color(0xFFEF4444),
                    tooltip: 'Close',
                    onTap: closeDesktopWindow,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _WinBtn extends StatelessWidget {
  const _WinBtn({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
    this.hoverColor,
  });

  final IconData icon;
  final Color color;
  final Color? hoverColor;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        hoverColor: hoverColor?.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: 34,
          height: 26,
          child: Icon(icon, size: 15, color: color),
        ),
      ),
    );
  }
}
