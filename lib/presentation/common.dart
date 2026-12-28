import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../domain/cargo.dart';
export 'package:flutter/material.dart';
export 'package:flutter_riverpod/flutter_riverpod.dart';
export 'package:lucide_icons_flutter/lucide_icons.dart';

const blue = Color(0xff195bf5),
    ink = Color(0xff101e37),
    muted = Color(0xff62718a),
    line = Color(0xffd9e0eb),
    canvas = Color(0xfff5f7fc);
const bold = FontWeight.w700, semi = FontWeight.w600;
const labelStyle = TextStyle(color: ink, fontWeight: semi, fontSize: 14);
const radius = BorderRadius.all(Radius.circular(11));
const heading = TextStyle(
  fontSize: 20,
  fontWeight: bold,
  letterSpacing: -.6,
  color: ink,
);

ThemeData appTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: ColorScheme.fromSeed(
      seedColor: blue,
      primary: blue,
      surface: Colors.white,
      onSurface: ink,
    ),
  );
  const shape = RoundedRectangleBorder(borderRadius: radius);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
  return base.copyWith(
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Inter',
        color: ink,
        fontSize: 19,
        fontWeight: bold,
      ),
    ),
    dividerColor: line,
    dividerTheme: const DividerThemeData(color: line, space: 1),
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: const TextStyle(
        fontSize: 15,
        color: Color(0xff8491a6),
        fontWeight: FontWeight.w400,
      ),
      prefixIconColor: muted,
      suffixIconColor: muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: border(line),
      enabledBorder: border(line),
      focusedBorder: border(blue, 1.6),
      errorBorder: border(Colors.red),
      focusedErrorBorder: border(Colors.red, 1.5),
      errorMaxLines: 2,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: blue,
        foregroundColor: Colors.white,
        minimumSize: const Size(44, 52),
        shape: shape,
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 15,
          fontWeight: semi,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 52),
        shape: shape,
        foregroundColor: ink,
        side: const BorderSide(color: line),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 15,
          fontWeight: semi,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: blue,
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          fontWeight: semi,
        ),
      ),
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key, this.light = false, this.size = 26});
  final bool light;
  final double size;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      CustomPaint(
        size: Size(size * 1.43, size * 1.1),
        painter: _Wing(light ? Colors.white : blue),
      ),
      SizedBox(width: size * .28),
      Text(
        'AirCargo',
        style: TextStyle(
          fontSize: size,
          letterSpacing: -size * .045,
          fontWeight: FontWeight.w800,
          color: light ? Colors.white : ink,
        ),
      ),
    ],
  );
}

class _Wing extends CustomPainter {
  _Wing(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 37);
    final paint = Paint()..color = color;
    canvas.drawPath(
      Path()
        ..moveTo(0, 2)
        ..lineTo(48, 2)
        ..lineTo(27, 36)
        ..lineTo(17, 36)
        ..lineTo(33, 10)
        ..lineTo(5, 10)
        ..close(),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(7, 14)
        ..lineTo(26, 14)
        ..lineTo(21, 22)
        ..lineTo(12, 22)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_Wing old) => old.color != color;
}

class Flight extends StatelessWidget {
  const Flight({super.key, this.width = 156});
  final double width;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Lottie.asset(
      'assets/flight.json',
      width: width,
      height: width / 6,
      animate: !MediaQuery.disableAnimationsOf(context),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xffe5eaf3)),
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}

class BadgeLabel extends StatelessWidget {
  const BadgeLabel(this.stage, {super.key});
  final Stage stage;
  @override
  Widget build(BuildContext context) {
    final color = switch (stage) {
      Stage.booked => const Color(0xff975609),
      Stage.accepted => const Color(0xff6d45b8),
      Stage.inTransit => blue,
      Stage.arrived => const Color(0xff0b7185),
      Stage.delivered => const Color(0xff06835b),
      Stage.cancelled => muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 7, color: color),
          const SizedBox(width: 6),
          Text(
            stage.label,
            style: TextStyle(fontSize: 12, fontWeight: semi, color: color),
          ),
        ],
      ),
    );
  }
}

class Busy extends StatelessWidget {
  const Busy({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(strokeWidth: 2),
  );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, this.child, {super.key, this.trailing});
  final String label;
  final Widget child;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(child: Text(label, style: labelStyle)),
          ?trailing,
        ],
      ),
      const SizedBox(height: 8),
      child,
    ],
  );
}
