import 'package:flutter/material.dart';

Future<void> initDesktopWindow() async {}

bool get isMacDesktop => false;
bool get isWindowsDesktop => false;

Widget buildDesktopDragArea({required Widget child}) => child;

Future<void> minimizeDesktopWindow() async {}
Future<void> toggleMaximizeDesktopWindow() async {}
Future<void> closeDesktopWindow() async {}
