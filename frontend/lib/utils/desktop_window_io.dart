// ignore_for_file: deprecated_member_use

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:window_manager/legacy.dart';

bool get isMacDesktop => Platform.isMacOS;
bool get isWindowsDesktop => Platform.isWindows;

Future<void> initDesktopWindow() async {
  if (!Platform.isMacOS && !Platform.isWindows) return;
  await windowManager.ensureInitialized();

  const windowOptions = WindowOptions(
    size: Size(1280, 820),
    minimumSize: Size(420, 600),
    center: true,
    titleBarStyle: TitleBarStyle.hidden,
    windowButtonVisibility: true,
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });
}

Widget buildDesktopDragArea({required Widget child}) {
  if (!Platform.isMacOS && !Platform.isWindows) return child;
  return DragToMoveArea(child: child);
}

Future<void> minimizeDesktopWindow() => windowManager.minimize();

Future<void> toggleMaximizeDesktopWindow() async {
  if (await windowManager.isMaximized()) {
    await windowManager.unmaximize();
  } else {
    await windowManager.maximize();
  }
}

Future<void> closeDesktopWindow() => windowManager.close();
