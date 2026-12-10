import 'package:flutter/material.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final double? containerSize;
  final Color? backgroundColor;
  final double? borderRadius;

  const AppLogo({
    Key? key,
    this.size = 40,
    this.containerSize,
    this.backgroundColor,
    this.borderRadius,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final logoImage = Image.asset(
      'assets/logo-comunisafe.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Icon(
          Icons.shield,
          size: size,
          color: Theme.of(context).primaryColor,
        );
      },
    );

    if (containerSize == null) {
      return logoImage;
    }

    return Container(
      width: containerSize,
      height: containerSize,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(
          borderRadius ?? (containerSize! * 0.42),
        ),
      ),
      alignment: Alignment.center,
      child: logoImage,
    );
  }
}
