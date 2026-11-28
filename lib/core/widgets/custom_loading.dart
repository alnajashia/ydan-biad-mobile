import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

class CustomLoading extends StatelessWidget {
  const  CustomLoading({super.key,  this.size = 80});
  final double size;
  @override
  Widget build(BuildContext context) {
    return Lottie.asset(
      'assets/animations/yay_jump.json',
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}
