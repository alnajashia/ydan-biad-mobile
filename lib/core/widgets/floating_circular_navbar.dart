// // PERFECT WITHOUT TEXT
// import 'package:dahah/features/auth/presentation/screens/login_screen.dart';
// import 'package:dahah/features/home/presentation/screens/home_screen.dart';
// import 'package:flutter/material.dart';

// class FloatingCircularNavbar extends StatefulWidget {
//   const FloatingCircularNavbar({super.key, this.isInsideHome = false});
//   final bool isInsideHome;
//   @override
//   State<FloatingCircularNavbar> createState() => _FloatingCircularNavbarState();
// }

// class _FloatingCircularNavbarState extends State<FloatingCircularNavbar>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _animation;
//   final double subButtonSize = 70;

//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 350),
//     );
//     _animation = CurvedAnimation(
//       parent: _controller,
//       curve: Curves.easeOutBack,
//       reverseCurve: Curves.easeInBack,
//     );
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   void _toggleMenu() {
//     if (_controller.isDismissed) {
//       _controller.forward();
//     } else {
//       _controller.reverse();
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return SizedBox(
//       height: 180,
//       width: double.infinity,
//       child: Stack(
//         alignment: Alignment.bottomCenter,
//         clipBehavior: Clip.none,
//         children: [
//           // Profile Button (Straight Up)
//           _buildSubButton(
//             icon: Icons.person_rounded,
//             dx: 0,
//             dy: -75,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const LoginScreen()),
//               );
//             },
//           ),
//           // Settings Button (Top Right)
//           _buildSubButton(
//             icon: Icons.settings_rounded,
//             dx: 75,
//             dy: -55,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const LoginScreen()),
//               );
//             },
//           ),
//           // Notifications Button (Top Left)
//           _buildSubButton(
//             icon: Icons.notifications_rounded,
//             dx: -75,
//             dy: -55,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const LoginScreen()),
//               );
//             },
//           ),

//           // Main Button
//           Positioned(
//             bottom: 10,
//             child: GestureDetector(
//               onTap: () {
//                 // إذا كانت القائمة مفتوحة والـ Icon هو الهوم، ننتقل لصفحة الهوم مباشرة
//                 if (_animation.value > 0.5) {
//                   // نقفل القائمة أولاً عشان الأنميشن يرجع لوضعه الطبيعي
//                   _controller.reverse();
//                   if (widget.isInsideHome) {
//                     return;
//                   }
//                   // الانتقال مع استبدال الشاشة الحالية
//                   Navigator.pushReplacement(
//                     context,
//                     MaterialPageRoute(builder: (context) => const HomeScreen()),
//                   );
//                 } else {
//                   // إذا كانت مغلقة، نفتح القائمة العائمة كالعادة
//                   _toggleMenu();
//                 }
//               },
//               child: AnimatedBuilder(
//                 animation: _animation,
//                 builder: (context, child) {
//                   // Check mid-way through animation to swap icons seamlessly
//                   final showHome = _animation.value > 0.5;

//                   return Container(
//                     width: 70,
//                     height: 70,
//                     decoration: BoxDecoration(
//                       color: Color.lerp(
//                         colorScheme.primary,
//                         colorScheme.secondary,
//                         _animation.value,
//                       ),
//                       shape: BoxShape.circle,
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.black.withValues(alpha: 0.2),
//                           blurRadius: 10,
//                           offset: const Offset(0, 4),
//                         ),
//                       ],
//                     ),
//                     child: Icon(
//                       showHome ? Icons.home_filled : Icons.dashboard_rounded,
//                       // color: colorScheme.primary,
//                       color: Colors.white,
//                       size: 40,
//                     ),
//                   );
//                 },
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSubButton({
//     required IconData icon,
//     required double dx,
//     required double dy,
//     required VoidCallback onPressed,
//   }) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return AnimatedBuilder(
//       animation: _animation,
//       builder: (context, child) {
//         final double currentDx = dx * _animation.value;
//         final double currentDy = dy * _animation.value;

//         return Positioned(
//           bottom: 15,
//           child: Transform.translate(
//             offset: Offset(currentDx, currentDy),
//             child: Transform.scale(
//               scale: _animation.value <= 0 ? 0.01 : _animation.value,
//               child: Opacity(
//                 opacity: _animation.value.clamp(0.0, 1.0),
//                 child: Container(
//                   width: 70,
//                   height: 70,
//                   margin: const EdgeInsets.only(bottom: 5),
//                   decoration: BoxDecoration(
//                     color:
//                         Theme.of(context).cardTheme.color ??
//                         colorScheme.surface,
//                     shape: BoxShape.circle,
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withValues(alpha: 0.05),
//                         blurRadius: 8,
//                         offset: const Offset(0, 2),
//                       ),
//                     ],
//                   ),
//                   child: Material(
//                     color: Colors.transparent,
//                     child: InkWell(
//                       customBorder: const CircleBorder(),
//                       onTap: () {
//                         _toggleMenu();
//                         Future.delayed(const Duration(milliseconds: 200), () {
//                           if (mounted) {
//                             onPressed();
//                           }
//                         });
//                       },
//                       child: Icon(icon, color: colorScheme.onSurface, size: 32),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// // PERFECT WITH TEXT
// import 'package:dahah/features/auth/presentation/screens/login_screen.dart';
// import 'package:dahah/features/home/presentation/screens/home_screen.dart';
// import 'package:flutter/material.dart';

// class FloatingCircularNavbar extends StatefulWidget {
//   const FloatingCircularNavbar({super.key, this.isInsideHome = false});
//   final bool isInsideHome;
//   @override
//   State<FloatingCircularNavbar> createState() => _FloatingCircularNavbarState();
// }

// class _FloatingCircularNavbarState extends State<FloatingCircularNavbar>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _animation;

//   // Increased size slightly so text and icon fit comfortably inside the circle
//   final double subButtonSize = 68;

//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 350),
//     );
//     _animation = CurvedAnimation(
//       parent: _controller,
//       curve: Curves.easeOutBack,
//       reverseCurve: Curves.easeInBack,
//     );
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   void _toggleMenu() {
//     if (_controller.isDismissed) {
//       _controller.forward();
//     } else {
//       _controller.reverse();
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return SizedBox(
//       height: 180,
//       width: double.infinity,
//       child: Stack(
//         alignment: Alignment.bottomCenter,
//         clipBehavior: Clip.none,
//         children: [
//           // Profile Button (Straight Up)
//           _buildSubButton(
//             icon: Icons.person_outline_rounded,
//             label: 'الملف', // Kept short to fit inside circle perfectly
//             dx: 0,
//             dy: -85,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const LoginScreen()),
//               );
//             },
//           ),
//           // Settings Button (Top Right)
//           _buildSubButton(
//             icon: Icons.settings_outlined,
//             label: 'الإعدادات',
//             dx: 70,
//             dy: -55,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const LoginScreen()),
//               );
//             },
//           ),
//           // Notifications Button (Top Left)
//           _buildSubButton(
//             icon: Icons.notifications_none_rounded,
//             label: 'الإشعارات',
//             dx: -70,
//             dy: -55,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const LoginScreen()),
//               );
//             },
//           ),

//           // Main Button
//           Positioned(
//             bottom: 10,
//             child: GestureDetector(
//               onTap: () {
//                 if (_animation.value > 0.5) {
//                   _controller.reverse();
//                   if (widget.isInsideHome) {
//                     return;
//                   }
//                   Navigator.pushReplacement(
//                     context,
//                     MaterialPageRoute(builder: (context) => const HomeScreen()),
//                   );
//                 } else {
//                   _toggleMenu();
//                 }
//               },
//               child: AnimatedBuilder(
//                 animation: _animation,
//                 builder: (context, child) {
//                   final showHome = _animation.value > 0.5;

//                   return Container(
//                     width: 60,
//                     height: 60,
//                     decoration: BoxDecoration(
//                       color: Color.lerp(
//                         colorScheme.primary,
//                         colorScheme.secondary,
//                         _animation.value,
//                       ),
//                       shape: BoxShape.circle,
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.black.withValues(alpha: 0.2),
//                           blurRadius: 10,
//                           offset: const Offset(0, 4),
//                         ),
//                       ],
//                     ),
//                     child: Icon(
//                       showHome ? Icons.home_filled : Icons.dashboard_rounded,
//                       color: Colors.white,
//                       size: 32,
//                     ),
//                   );
//                 },
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSubButton({
//     required IconData icon,
//     required String label,
//     required double dx,
//     required double dy,
//     required VoidCallback onPressed,
//   }) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return AnimatedBuilder(
//       animation: _animation,
//       builder: (context, child) {
//         final double currentDx = dx * _animation.value;
//         final double currentDy = dy * _animation.value;

//         return Positioned(
//           bottom: 10,
//           child: Transform.translate(
//             offset: Offset(currentDx, currentDy),
//             child: Transform.scale(
//               scale: _animation.value <= 0 ? 0.01 : _animation.value,
//               child: Opacity(
//                 opacity: _animation.value.clamp(0.0, 1.0),
//                 child: Container(
//                   width: subButtonSize,
//                   height: subButtonSize,
//                   decoration: BoxDecoration(
//                     color:
//                         Theme.of(context).cardTheme.color ??
//                         colorScheme.surface,
//                     shape: BoxShape.circle,
//                     boxShadow: [
//                       BoxShadow(
//                         color: Colors.black.withValues(alpha: 0.15),
//                         blurRadius: 8,
//                         offset: const Offset(0, 2),
//                       ),
//                     ],
//                   ),
//                   child: Material(
//                     color: Colors.transparent,
//                     child: InkWell(
//                       customBorder: const CircleBorder(),
//                       onTap: () {
//                         _toggleMenu();
//                         Future.delayed(const Duration(milliseconds: 200), () {
//                           if (mounted) {
//                             onPressed();
//                           }
//                         });
//                       },
//                       // Center structural element containing both icon and text
//                       child: Padding(
//                         padding: const EdgeInsets.symmetric(vertical: 6),
//                         child: Column(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             Icon(
//                               icon,
//                               color: colorScheme.onSurface,
//                               size:
//                                   24, // Slightly smaller to ensure space for text
//                             ),
//                             const SizedBox(height: 2),
//                             Text(
//                               label,
//                               textAlign: TextAlign.center,
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                               style: TextStyle(
//                                 fontSize:
//                                     9.5, // Crisp, small text size to look modern inside the circle
//                                 fontWeight: FontWeight.bold,
//                                 color: colorScheme.onSurface.withValues(
//                                   alpha: 0.8,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// import 'dart:math' as math;
// import 'package:dahah/features/auth/presentation/screens/login_screen.dart';
// import 'package:dahah/features/home/presentation/screens/home_screen.dart';
// import 'package:flutter/material.dart';

// class FloatingCircularNavbar extends StatefulWidget {
//   const FloatingCircularNavbar({super.key, this.isInsideHome = false});
//   final bool isInsideHome;

//   @override
//   State<FloatingCircularNavbar> createState() => _FloatingCircularNavbarState();
// }

// class _FloatingCircularNavbarState extends State<FloatingCircularNavbar>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;

//   // الأنميشن المتتابع الخاص بأزرارك الأساسية
//   late Animation<double> _leftButtonAnimation;
//   late Animation<double> _centerButtonAnimation;
//   late Animation<double> _rightButtonAnimation;

//   final double subButtonSize = 70;

//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 650),
//     );

//     // منحنى يعطي تلاصق وتمطط شديد في البداية ثم انفلات مرن
//     const curve = Curves.easeInOutQuart;

//     _leftButtonAnimation = CurvedAnimation(
//       parent: _controller,
//       curve: const Interval(0.0, 0.65, curve: curve),
//     );

//     _centerButtonAnimation = CurvedAnimation(
//       parent: _controller,
//       curve: const Interval(0.15, 0.8, curve: curve),
//     );

//     _rightButtonAnimation = CurvedAnimation(
//       parent: _controller,
//       curve: const Interval(0.3, 1.0, curve: curve),
//     );
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   void _toggleMenu() {
//     if (_controller.isDismissed) {
//       _controller.forward();
//     } else {
//       _controller.reverse();
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return SizedBox(
//       height: 180,
//       width: double.infinity,
//       child: Stack(
//         alignment: Alignment.bottomCenter,
//         clipBehavior: Clip.none,
//         children: [
//           // 1. غشاء السائل الخلفي (الذي يربط الأب بالأبناء أثناء الخروج)
//           Positioned(
//             bottom: 10,
//             child: AnimatedBuilder(
//               animation: _controller,
//               builder: (context, child) {
//                 return CustomPaint(
//                   size: const Size(220, 140),
//                   painter: GooeyConnectionPainter(
//                     leftT: _leftButtonAnimation.value,
//                     centerT: _centerButtonAnimation.value,
//                     rightT: _rightButtonAnimation.value,
//                     // يأخذ لون الزر الرئيسي لتبدو المادة سائلة ومتجانسة
//                     gooColor: Color.lerp(
//                       colorScheme.primary,
//                       colorScheme.secondary,
//                       _controller.value,
//                     )!,
//                   ),
//                 );
//               },
//             ),
//           ),

//           // 2. زر الإشعارات الأساسي (يسار)
//           _buildSubButton(
//             animation: _leftButtonAnimation,
//             icon: Icons.notifications_rounded,
//             dx: -75,
//             dy: -55,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const LoginScreen()),
//               );
//             },
//           ),

//           // 3. زر الملف الشخصي الأساسي (منتصف)
//           _buildSubButton(
//             animation: _centerButtonAnimation,
//             icon: Icons.person_rounded,
//             dx: 0,
//             dy: -75,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const LoginScreen()),
//               );
//             },
//           ),

//           // 4. زر الإعدادات الأساسي (يمين)
//           _buildSubButton(
//             animation: _rightButtonAnimation,
//             icon: Icons.settings_rounded,
//             dx: 75,
//             dy: -55,
//             onPressed: () {
//               Navigator.push(
//                 context,
//                 MaterialPageRoute(builder: (context) => const LoginScreen()),
//               );
//             },
//           ),

//           // 5. الزر الرئيسي (Main Button)
//           Positioned(
//             bottom: 10,
//             child: GestureDetector(
//               onTap: () {
//                 if (_controller.value > 0.5) {
//                   _controller.reverse();
//                   if (widget.isInsideHome) return;
//                   Navigator.pushReplacement(
//                     context,
//                     MaterialPageRoute(builder: (context) => const HomeScreen()),
//                   );
//                 } else {
//                   _toggleMenu();
//                 }
//               },
//               child: AnimatedBuilder(
//                 animation: _controller,
//                 builder: (context, child) {
//                   final showHome = _controller.value > 0.5;

//                   return Container(
//                     width: 70,
//                     height: 70,
//                     decoration: BoxDecoration(
//                       color: Color.lerp(
//                         colorScheme.primary,
//                         colorScheme.secondary,
//                         _controller.value,
//                       ),
//                       shape: BoxShape.circle,
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.black.withValues(alpha: 0.2),
//                           blurRadius: 10,
//                           offset: const Offset(0, 4),
//                         ),
//                       ],
//                     ),
//                     child: Icon(
//                       showHome ? Icons.home_filled : Icons.dashboard_rounded,
//                       color: Colors.white,
//                       size: 40,
//                     ),
//                   );
//                 },
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSubButton({
//     required Animation<double> animation,
//     required IconData icon,
//     required double dx,
//     required double dy,
//     required VoidCallback onPressed,
//   }) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return AnimatedBuilder(
//       animation: animation,
//       builder: (context, child) {
//         final double t = animation.value;

//         final double currentDx = dx * t;
//         final double currentDy = dy * t;

//         // تأثير تمطط قطرة الماء للزر الابن أثناء الانفصال
//         final double stretchFactor = math.sin(t * math.pi);
//         final double scaleX = 1.0 + (stretchFactor * 0.20);
//         final double scaleY = 1.0 - (stretchFactor * 0.10);
//         final double angle = math.atan2(dy, dx);

//         return Positioned(
//           bottom: 10,
//           child: Transform(
//             alignment: Alignment.center,
//             transform: Matrix4.identity()
//               ..translate(currentDx, currentDy)
//               ..rotateZ(angle)
//               ..scale(scaleX, scaleY, 1.0)
//               ..rotateZ(-angle),
//             child: Opacity(
//               opacity: (t * 3).clamp(0.0, 1.0),
//               child: Container(
//                 width: subButtonSize,
//                 height: subButtonSize,
//                 decoration: BoxDecoration(
//                   // تم تحويل لون الأزرار الفرعية لتأخذ نفس مادة السائل الملونة لتظهر ملتصقة تماماً
//                   color: Color.lerp(
//                     colorScheme.primary,
//                     colorScheme.secondary,
//                     _controller.value,
//                   ),
//                   shape: BoxShape.circle,
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.black.withValues(alpha: 0.1),
//                       blurRadius: 8,
//                       offset: const Offset(0, 3),
//                     ),
//                   ],
//                 ),
//                 child: Material(
//                   color: Colors.transparent,
//                   child: InkWell(
//                     customBorder: const CircleBorder(),
//                     onTap: () {
//                       _toggleMenu();
//                       Future.delayed(const Duration(milliseconds: 250), () {
//                         if (mounted) onPressed();
//                       });
//                     },
//                     child: Icon(icon, color: Colors.white, size: 30),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// // رسام غشاء السائل المطاطي الذي يربط الزر الرئيسي بالأزرار الفرعية أثناء خروجها
// class GooeyConnectionPainter extends CustomPainter {
//   final double leftT;
//   final double centerT;
//   final double rightT;
//   final Color gooColor;

//   GooeyConnectionPainter({
//     required this.leftT,
//     required this.centerT,
//     required this.rightT,
//     required this.gooColor,
//   });

//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint()
//       ..color = gooColor
//       ..style = PaintingStyle.fill;

//     // مركز الزر الرئيسي في أسفل المنتصف للـ CustomPaint
//     final Offset mainCenter = Offset(size.width / 2, size.height - 35);
//     final double mainRadius = 35.0;
//     final double subRadius = 35.0;

//     // مصفوفة الأزرار وإحداثياتها النهائية بناءً على قيم dx و dy في الأعلى
//     final List<Map<String, dynamic>> subButtons = [
//       {'t': leftT, 'target': const Offset(-75, -55)},
//       {'t': centerT, 'target': const Offset(0, -75)},
//       {'t': rightT, 'target': const Offset(75, -55)},
//     ];

//     for (var button in subButtons) {
//       double t = button['t'];
//       if (t > 0 && t < 0.7) {
//         // الأنميشن في مرحلة التمدد قبل الانفصال التام
//         Offset targetOffset = button['target'];
//         Offset currentSubCenter = mainCenter + (targetOffset * t);

//         // حساب عامل الشد والالتصاق (يقل سمك الغشاء كلما ابتعد الزر)
//         double progress = t / 0.7;
//         double thicknessFactor = 1.0 - (progress * 0.6);

//         final path = Path();

//         // حساب زاوية الحركة لربط أطراف الدوائر ببعضها بشكل انسيابي هلامي
//         double angle = math.atan2(targetOffset.dy, targetOffset.dx);
//         double orthoAngle = angle + math.pi / 2;

//         // نقاط التماس على الدائرة الرئيسية
//         Offset p1 =
//             mainCenter +
//             Offset(math.cos(orthoAngle), math.sin(orthoAngle)) *
//                 mainRadius *
//                 thicknessFactor;
//         Offset p2 =
//             mainCenter -
//             Offset(math.cos(orthoAngle), math.sin(orthoAngle)) *
//                 mainRadius *
//                 thicknessFactor;

//         // نقاط التماس على الزر الابن الخارج
//         Offset p3 =
//             currentSubCenter -
//             Offset(math.cos(orthoAngle), math.sin(orthoAngle)) *
//                 subRadius *
//                 thicknessFactor;
//         Offset p4 =
//             currentSubCenter +
//             Offset(math.cos(orthoAngle), math.sin(orthoAngle)) *
//                 subRadius *
//                 thicknessFactor;

//         // نقطة التحكم المركزية لصنع انحناء السائل (المطاط المشدود)
//         Offset controlPoint = (mainCenter + currentSubCenter) / 2;

//         path.moveTo(p1.dx, p1.dy);
//         path.quadraticBezierTo(controlPoint.dx, controlPoint.dy, p4.dx, p4.dy);
//         path.lineTo(p3.dx, p3.dy);
//         path.quadraticBezierTo(controlPoint.dx, controlPoint.dy, p2.dx, p2.dy);
//         path.close();

//         canvas.drawPath(path, paint);
//       }
//     }
//   }

//   @override
//   bool shouldRepaint(covariant GooeyConnectionPainter oldDelegate) {
//     return oldDelegate.leftT != leftT ||
//         oldDelegate.centerT != centerT ||
//         oldDelegate.rightT != rightT ||
//         oldDelegate.gooColor != gooColor;
//   }
// }

// import 'dart:math' as math;
// import 'package:dahah/features/auth/presentation/screens/login_screen.dart';
// import 'package:dahah/features/home/presentation/screens/home_screen.dart';
// import 'package:flutter/material.dart';

// class FloatingCircularNavbar extends StatefulWidget {
//   const FloatingCircularNavbar({super.key, this.isInsideHome = false});
//   final bool isInsideHome;

//   @override
//   State<FloatingCircularNavbar> createState() => _FloatingCircularNavbarState();
// }

// class _FloatingCircularNavbarState extends State<FloatingCircularNavbar>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;

//   // أنميشن مخصص لكل زر لتحقيق التتابع والسيولة
//   late Animation<double> _leftButtonAnimation;
//   late Animation<double> _centerButtonAnimation;
//   late Animation<double> _rightButtonAnimation;

//   final double subButtonSize = 60;

//   @override
//   void initState() {
//     super.initState();
//     // 700 ملي ثانية لتعطي حركة السائل وقتاً كافياً لتظهر بسلاسة
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 700),
//     );

//     // منحنى مخصص يبدأ ببطء شديد (تلاصق) ثم ينفجر سريعاً (انفصال)
//     const curve = Curves.easeInOutQuart;

//     _leftButtonAnimation = CurvedAnimation(
//       parent: _controller,
//       curve: const Interval(0.0, 0.7, curve: curve),
//     );

//     _centerButtonAnimation = CurvedAnimation(
//       parent: _controller,
//       curve: const Interval(0.15, 0.85, curve: curve),
//     );

//     _rightButtonAnimation = CurvedAnimation(
//       parent: _controller,
//       curve: const Interval(0.3, 1.0, curve: curve),
//     );
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   void _toggleMenu() {
//     if (_controller.isDismissed) {
//       _controller.forward();
//     } else {
//       _controller.reverse();
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return SizedBox(
//       height: 220,
//       width: double.infinity,
//       child: Stack(
//         alignment: Alignment.bottomCenter,
//         clipBehavior: Clip.none,
//         children: [
//           // 1. الخلفية السائلة الذكية (الزر الأب)
//           Positioned(
//             bottom: 0,
//             left: 0,
//             right: 0,
//             child: AnimatedBuilder(
//               animation: _controller,
//               builder: (context, child) {
//                 return CustomPaint(
//                   size: const Size(double.infinity, 75),
//                   painter: LiquidNavbarPainter(
//                     // نمرر قيم الأنميشن للرسام ليتفاعل الأب مع خروج الأبناء
//                     leftProgress: _leftButtonAnimation.value,
//                     centerProgress: _centerButtonAnimation.value,
//                     rightProgress: _rightButtonAnimation.value,
//                     fillColor:
//                         Theme.of(context).cardTheme.color ?? Colors.white,
//                   ),
//                 );
//               },
//             ),
//           ),

//           // 2. محتوى الزر الأب (الأيقونات الجانبية الثابتة)
//           Positioned(
//             bottom: 0,
//             left: 0,
//             right: 0,
//             child: SizedBox(
//               height: 75,
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                 children: [
//                   Icon(
//                     Icons.blur_circular_rounded,
//                     color: colorScheme.onSurface.withValues(alpha: 0.4),
//                     size: 28,
//                   ),
//                   Icon(
//                     Icons.phone_in_talk_rounded,
//                     color: colorScheme.onSurface.withValues(alpha: 0.4),
//                     size: 28,
//                   ),
//                   const SizedBox(
//                     width: 75,
//                   ), // مساحة فارغة في المنتصف للزر الرئيسي
//                   Icon(
//                     Icons.chat_bubble_outline_rounded,
//                     color: colorScheme.onSurface.withValues(alpha: 0.4),
//                     size: 28,
//                   ),
//                   Icon(
//                     Icons.tune_rounded,
//                     color: colorScheme.onSurface.withValues(alpha: 0.4),
//                     size: 28,
//                   ),
//                 ],
//               ),
//             ),
//           ),

//           // 3. الأزرار الفرعية (التي تخرج كقطرات ماء ملتصقة)
//           _buildSubButton(
//             animation: _leftButtonAnimation,
//             icon: Icons.notifications_rounded,
//             dx: -80,
//             dy: -110,
//             onPressed: () => Navigator.push(
//               context,
//               MaterialPageRoute(builder: (context) => const LoginScreen()),
//             ),
//           ),

//           _buildSubButton(
//             animation: _centerButtonAnimation,
//             icon: Icons.person_rounded,
//             dx: 0,
//             dy: -130,
//             onPressed: () => Navigator.push(
//               context,
//               MaterialPageRoute(builder: (context) => const LoginScreen()),
//             ),
//           ),

//           _buildSubButton(
//             animation: _rightButtonAnimation,
//             icon: Icons.settings_rounded,
//             dx: 80,
//             dy: -110,
//             onPressed: () => Navigator.push(
//               context,
//               MaterialPageRoute(builder: (context) => const LoginScreen()),
//             ),
//           ),

//           // 4. الزر الرئيسي (المحرك للأنميشن)
//           Positioned(
//             bottom: 30, // مرتفع قليلاً ليتناسق مع انحناءة الأب
//             child: GestureDetector(
//               onTap: () {
//                 if (_controller.value > 0.5) {
//                   _controller.reverse();
//                   if (widget.isInsideHome) return;
//                   Navigator.pushReplacement(
//                     context,
//                     MaterialPageRoute(builder: (context) => const HomeScreen()),
//                   );
//                 } else {
//                   _toggleMenu();
//                 }
//               },
//               child: AnimatedBuilder(
//                 animation: _controller,
//                 builder: (context, child) {
//                   final showHome = _controller.value > 0.5;
//                   return Container(
//                     width: 65,
//                     height: 65,
//                     decoration: BoxDecoration(
//                       color: Color.lerp(
//                         colorScheme.primary,
//                         colorScheme.secondary,
//                         _controller.value,
//                       ),
//                       shape: BoxShape.circle,
//                       boxShadow: [
//                         BoxShadow(
//                           color: Colors.black.withValues(alpha: 0.15),
//                           blurRadius: 8,
//                           offset: const Offset(0, 4),
//                         ),
//                       ],
//                     ),
//                     child: Icon(
//                       showHome ? Icons.home_filled : Icons.add_rounded,
//                       color: Colors.white,
//                       size: 35,
//                     ),
//                   );
//                 },
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget _buildSubButton({
//     required Animation<double> animation,
//     required IconData icon,
//     required double dx,
//     required double dy,
//     required VoidCallback onPressed,
//   }) {
//     final colorScheme = Theme.of(context).colorScheme;

//     return AnimatedBuilder(
//       animation: animation,
//       builder: (context, child) {
//         final double t = animation.value;
//         if (t == 0) return const SizedBox.shrink();

//         // حساب مكان الزر الحالي
//         final double currentDx = dx * t;
//         final double currentDy = dy * t;

//         // تأثير التمطط (Squash & Stretch) الهلامي: يبلغ ذروته في المنتصف وينتهي عند الاستقرار
//         final double stretch = math.sin(t * math.pi);
//         final double scaleX = 1.0 + (stretch * 0.22);
//         final double scaleY = 1.0 - (stretch * 0.12);

//         // زاوية التدوير ليكون التمطط دائماً باتجاه مسار الخروج
//         final double angle = math.atan2(dy, dx);

//         return Positioned(
//           bottom: 35, // يبدأ تماماً من عمق الزر الرئيسي والأب
//           child: Transform(
//             alignment: Alignment.center,
//             transform: Matrix4.identity()
//               ..translate(currentDx, currentDy)
//               ..rotateZ(angle)
//               ..scale(scaleX, scaleY, 1.0)
//               ..rotateZ(-angle),
//             child: Opacity(
//               // يظهر بسرعة فائقة بمجرد خروجه من حدود الأب
//               opacity: (t * 4).clamp(0.0, 1.0),
//               child: Container(
//                 width: subButtonSize,
//                 height: subButtonSize,
//                 decoration: BoxDecoration(
//                   color: Theme.of(context).cardTheme.color ?? Colors.white,
//                   shape: BoxShape.circle,
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.black.withValues(alpha: 0.1),
//                       blurRadius: 6,
//                       offset: const Offset(0, 3),
//                     ),
//                   ],
//                 ),
//                 child: Material(
//                   color: Colors.transparent,
//                   child: InkWell(
//                     customBorder: const CircleBorder(),
//                     onTap: () {
//                       _toggleMenu();
//                       Future.delayed(const Duration(milliseconds: 250), () {
//                         if (mounted) onPressed();
//                       });
//                     },
//                     child: Icon(icon, color: colorScheme.primary, size: 26),
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// // الرسام السحري الذي يتحكم في تمطط الخلفية وانفصال قطرات الماء عنها
// class LiquidNavbarPainter extends CustomPainter {
//   final double leftProgress;
//   final double centerProgress;
//   final double rightProgress;
//   final Color fillColor;

//   LiquidNavbarPainter({
//     required this.leftProgress,
//     required this.centerProgress,
//     required this.rightProgress,
//     required this.fillColor,
//   });

//   @override
//   void paint(Canvas canvas, Size size) {
//     final paint = Paint()
//       ..color = fillColor
//       ..style = PaintingStyle.fill;

//     final path = Path();

//     // الأبعاد الأساسية للبار
//     double width = size.width;
//     double height = size.height;
//     double radius = 24.0; // زوايا البار الدائرية

//     // تبدأ الرسم من الزاوية اليسرى العليا للبار الثابت
//     path.moveTo(0, radius);
//     path.quadraticBezierTo(0, 0, radius, 0);

//     // --- منطقة التفاعل السائل (المنتصف) ---
//     double centerX = width / 2;

//     // حساب التلة/القبة المطاطية بناءً على حركة الزر الأوسط (الملف الشخصي)
//     // في البداية (Progress < 0.4) يرتفع الأب مع الزر كأنه ملتصق به
//     // بعد ذلك (Progress >= 0.4) ينفصل الزر وينزل الأب ليعمل فجوة مقعرة مثل الصورة الثانية
//     double gooeyY = 0;
//     if (centerProgress > 0 && centerProgress < 0.4) {
//       gooeyY = -35 * (centerProgress / 0.4); // يرتفع للأعلى (تلة ملتصقة)
//     } else if (centerProgress >= 0.4) {
//       double returnT = (centerProgress - 0.4) / 0.6;
//       gooeyY = -35 + (65 * returnT); // ينزل ليعمل فجوة لأسفل بعمق 30 بكسل
//     }

//     // رسم المنحنيات الانسيابية حول المنتصف لتبدو سائلة تماماً
//     path.lineTo(centerX - 80, 0);

//     path.cubicTo(centerX - 45, 0, centerX - 35, gooeyY, centerX, gooeyY);
//     path.cubicTo(centerX + 35, gooeyY, centerX + 45, 0, centerX + 80, 0);

//     // إكمال رسم البار لبقية الجوانب
//     path.lineTo(width - radius, 0);
//     path.quadraticBezierTo(width, 0, width, radius);
//     path.lineTo(width, height);
//     path.lineTo(0, height);
//     path.close();

//     // رسم ظل ناعم خلف البار السائل ليعطيه واقعية
//     canvas.drawShadow(path, Colors.black, 12, false);
//     canvas.drawPath(path, paint);
//   }

//   @override
//   bool shouldRepaint(covariant LiquidNavbarPainter oldDelegate) {
//     return oldDelegate.leftProgress != leftProgress ||
//         oldDelegate.centerProgress != centerProgress ||
//         oldDelegate.rightProgress != rightProgress ||
//         oldDelegate.fillColor != fillColor;
//   }
// }

import 'dart:math' as math;
import 'package:dahah/core/widgets/golden_ratio_dialog.dart';
import 'package:dahah/features/exam/presentation/screens/show_exam_list_screen.dart';
import 'package:dahah/features/settings/presentation/screens/settings_screen.dart';
import 'package:flutter/material.dart';

class FloatingCircularNavbar extends StatefulWidget {
  const FloatingCircularNavbar({super.key, this.isInsideHome = false});
  final bool isInsideHome;

  @override
  State<FloatingCircularNavbar> createState() => _FloatingCircularNavbarState();
}

class _FloatingCircularNavbarState extends State<FloatingCircularNavbar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  late Animation<double> _leftButtonAnimation;
  late Animation<double> _centerButtonAnimation;
  late Animation<double> _rightButtonAnimation;

  final double subButtonSize = 65;
  final double mainButtonSize = 75;
  final _isOpen = ValueNotifier<bool>(false);
  // final isOpen = _controller.value > 0;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    const curve = Curves.easeInOutQuint;

    _leftButtonAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.75, curve: curve),
    );

    _centerButtonAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.1, 0.85, curve: curve),
    );

    _rightButtonAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.2, 1.0, curve: curve),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _closeMenu() {
    if (_isOpen.value) {
      debugPrint('We are here');
      _isOpen.value = false;

      _controller.reverse();
    }
  }

  void _toggleMenu() {
    if (_controller.isAnimating) return;
    if (_controller.value > 0.5) {
      // if (_isOpen.value) {
      _isOpen.value = false;
      _controller.reverse();
    } else {
      _isOpen.value = true;
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return TapRegion(
      onTapOutside: (event) {
        _closeMenu();
      },
      child: SizedBox(
        height: 160,
        width: 220,
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            // 1. Sub-buttons (Emerging from the center baseline)
            _buildSubButton(
              animation: _leftButtonAnimation,
              icon: Icons.settings_rounded,
              dx: -70,
              dy: -70,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SettingsScreen()),
                );
              },
            ),

            _buildSubButton(
              animation: _centerButtonAnimation,
              icon: Icons.person_rounded,
              dx: 0,
              dy: -100,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ShowExamListScreen()),
                );
              },
            ),

            _buildSubButton(
              animation: _rightButtonAnimation,
              icon: Icons.golf_course,
              dx: 70,
              dy: -70,
              onPressed: () {
                //   Navigator.push(
                //   context,
                //   MaterialPageRoute(builder: (context) =>const GoldenRatioDialog()),
                // );
              },
            ),

            // 2. Main Circle Trigger Button (Replaced Liquid Container)
            Positioned(
              bottom:
                  10, // Gives it a slight floating offset from the absolute bottom
              child: ValueListenableBuilder(
                valueListenable: _isOpen,
                builder: (_, isLOpen, _) {
                  return AnimatedContainer(
                    // <-- Changed Container to AnimatedContainer
                    duration: const Duration(
                      milliseconds: 300,
                    ), // <-- Added transition duration
                    curve: Curves
                        .easeInOut, // <-- Added easing curve for the color fade
                    width: mainButtonSize,
                    height: mainButtonSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isLOpen
                          ? Color.lerp(
                                  colorScheme.secondary,
                                  Colors.black,
                                  0.4,
                                )! // 25% darker
                                .withValues(alpha: 0.7)
                          : colorScheme.primary,
                    ),
                    child: RawMaterialButton(
                      shape: const CircleBorder(),
                      onPressed: _toggleMenu,
                      child: Icon(
                        isLOpen ? Icons.home_filled : Icons.dashboard_rounded,
                        color: Colors.white,
                        size: 35,
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubButton({
    required Animation<double> animation,
    required IconData icon,
    required double dx,
    required double dy,
    required VoidCallback onPressed,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final double t = animation.value;
        if (t == 0) return const SizedBox.shrink();

        final double currentDx = dx * t;
        final double currentDy = dy * t;

        final double stretch = math.sin(t * math.pi);
        final double scaleX = t * (1.0 + (stretch * 0.25));
        final double scaleY = t * (1.0 - (stretch * 0.15));

        final double angle = math.atan2(dy, dx);

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translate(currentDx, currentDy)
            ..rotateZ(angle)
            ..scale(scaleX, scaleY, 1.0)
            ..rotateZ(-angle),
          child: Opacity(
            opacity: (t * 3).clamp(0.0, 1.0),
            child: Container(
              width: subButtonSize,
              height: subButtonSize,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                shape: BoxShape.circle,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    _toggleMenu();
                    Future.delayed(const Duration(milliseconds: 250), () {
                      if (mounted) onPressed();
                    });
                  },
                  child: Icon(icon, color: colorScheme.onSurface, size: 32),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
