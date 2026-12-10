import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/colors.dart';
import '../providers/theme_provider.dart';

class AppScreen extends StatelessWidget {
  final Widget child;
  final bool scrollable;
  final EdgeInsetsGeometry? padding;
  final RefreshCallback? onRefresh;
  final ScrollController? controller;

  const AppScreen({
    Key? key,
    required this.child,
    this.scrollable = false,
    this.padding,
    this.onRefresh,
    this.controller,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Provider.of<ThemeProvider>(context).isDark;
    final colors = isDark ? darkColors : lightColors;

    final Widget body = padding != null
        ? Padding(padding: padding!, child: child)
        : child;

    Widget scrollBody = SingleChildScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: body,
    );

    if (onRefresh != null) {
      scrollBody = RefreshIndicator(
        onRefresh: onRefresh!,
        color: colors.primary,
        backgroundColor: colors.surface,
        child: scrollBody,
      );
    }

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: scrollable ? scrollBody : body,
      ),
    );
  }
}
