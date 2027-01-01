import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Christmas / New Year look. Turns itself off on 1 Feb 2027.
final DateTime festiveEnd = DateTime(2027, 2, 1);
bool get festiveOn => DateTime.now().isBefore(festiveEnd);

class FestiveColors {
  static const top = Color(0xFF2A2152);
  static const bottom = Color(0xFF0C1028);
  static const card = Color(0xFF1C1E44);
  static const card2 = Color(0xFF26285A);
  static const palettes = <List<Color>>[
    [Color(0xFF5A8CFF), Color(0xFFC86EFF)],
    [Color(0xFFFF5A96), Color(0xFFFFB446)],
    [Color(0xFFAA64FF), Color(0xFF5AC8FF)],
    [Color(0xFF28C882), Color(0xFF28A06E)],
    [Color(0xFFFFAA28), Color(0xFFFF6E3C)],
    [Color(0xFF50AAFF), Color(0xFF50E6C8)],
  ];
  static List<Color> palette(int i) => palettes[i % palettes.length];
  static const rainbow = [
    Color(0xFFFF5050), Color(0xFFFFC83C), Color(0xFF50DC78),
    Color(0xFF50AAFF), Color(0xFFC864FF), Color(0xFFFF5050),
  ];
}

/// Gradient background (dark mode) + falling snow over the whole screen.
class FestiveBackground extends StatelessWidget {
  const FestiveBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!festiveOn) return child;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(children: [
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: dark
                  ? const [FestiveColors.top, FestiveColors.bottom]
                  : const [Color(0xFFEFF3FF), AppColors.lightBg],
            ),
          ),
        ),
      ),
      Positioned.fill(child: child),
      Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: SnowLayer(color: dark ? Colors.white : const Color(0xFF9DB8F0)),
          ),
        ),
      ),
    ]);
  }
}

class SnowLayer extends StatefulWidget {
  const SnowLayer({super.key, this.count = 60, this.color = Colors.white});
  final int count;
  final Color color;
  @override
  State<SnowLayer> createState() => _SnowLayerState();
}

class _Flake {
  _Flake(math.Random r)
      : x = r.nextDouble(),
        y = r.nextDouble(),
        size = 1.5 + r.nextDouble() * 3,
        speed = 1 + r.nextInt(3),
        sway = 1 + r.nextInt(3),
        phase = r.nextDouble(),
        star = r.nextInt(8) == 0,
        alpha = 0.45 + r.nextDouble() * 0.5;
  final double x, y, size, phase, alpha;
  final int speed, sway;
  final bool star;
}

class _SnowLayerState extends State<SnowLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
  late final List<_Flake> _flakes =
      List.generate(widget.count, (i) => _Flake(math.Random(i * 7919 + 13)));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SnowPainter(_c, _flakes, widget.color), size: Size.infinite);
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.anim, this.flakes, this.color) : super(repaint: anim);
  final Animation<double> anim;
  final List<_Flake> flakes;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = anim.value;
    final p = Paint()..strokeCap = StrokeCap.round;
    for (final f in flakes) {
      final y = ((f.y + v * f.speed) % 1.0) * (size.height + 20) - 10;
      final x = (f.x + 0.025 * math.sin(2 * math.pi * (v * f.sway + f.phase))) * size.width;
      p.color = color.withValues(alpha: f.alpha);
      if (f.star) {
        p.strokeWidth = 1.6;
        final r = f.size * 3;
        for (var a = 0; a < 6; a++) {
          final ang = a * math.pi / 3 + v * 2 * math.pi;
          canvas.drawLine(Offset(x, y), Offset(x + r * math.cos(ang), y + r * math.sin(ang)), p);
        }
      } else {
        canvas.drawCircle(Offset(x, y), f.size, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter old) => false;
}

/// A string of blinking coloured bulbs.
class ChristmasLights extends StatefulWidget {
  const ChristmasLights({super.key, this.height = 30});
  final double height;
  @override
  State<ChristmasLights> createState() => _ChristmasLightsState();
}

class _ChristmasLightsState extends State<ChristmasLights> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: CustomPaint(painter: _LightsPainter(_c)),
        ),
      );
}

class _LightsPainter extends CustomPainter {
  _LightsPainter(this.anim) : super(repaint: anim);
  final Animation<double> anim;
  static const cols = [
    Color(0xFFFF5050), Color(0xFFFFD23C), Color(0xFF50DC78),
    Color(0xFF50AAFF), Color(0xFFFF78DC),
  ];

  double _wire(double x, Size s) => 4 + 9 * math.pow(math.sin(x / s.width * math.pi * 5), 2).toDouble();

  @override
  void paint(Canvas canvas, Size size) {
    final wire = Path()..moveTo(0, _wire(0, size));
    for (double x = 4; x <= size.width; x += 4) {
      wire.lineTo(x, _wire(x, size));
    }
    canvas.drawPath(
        wire,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.55));
    final step = size.width / 13;
    final glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    final bulb = Paint();
    final cap = Paint()..color = const Color(0xFF5A5A64);
    var i = 0;
    for (double x = step / 2; x < size.width; x += step, i++) {
      final y = _wire(x, size) + 7;
      final c = cols[i % cols.length];
      // Each bulb fades in and out on its own beat.
      final on = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(2 * math.pi * (anim.value * 2 + i * 0.37)));
      glow.color = c.withValues(alpha: 0.75 * on);
      canvas.drawCircle(Offset(x, y + 3), 9, glow);
      bulb.color = Color.lerp(c.withValues(alpha: 0.55), c, on)!;
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y + 3), width: 8, height: 12), bulb);
      canvas.drawRect(Rect.fromCenter(center: Offset(x, y - 4), width: 5, height: 4), cap);
    }
  }

  @override
  bool shouldRepaint(covariant _LightsPainter old) => false;
}

class YearPill extends StatelessWidget {
  const YearPill({super.key, this.year = '2027'});
  final String year;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFF14162C),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFFE696).withValues(alpha: 0.5)),
          boxShadow: [BoxShadow(color: AppColors.gold.withValues(alpha: 0.35), blurRadius: 10)],
        ),
        child: Text(year,
            style: const TextStyle(
                color: Color(0xFFFFE696), fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 13)),
      );
}

/// Small Santa hat drawn on top of the "V" of the title.
class SantaHat extends StatelessWidget {
  const SantaHat({super.key, this.size = 26});
  final double size;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size), painter: _HatPainter());
}

class _HatPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final red = Paint()..color = const Color(0xFFDC2832);
    final white = Paint()..color = Colors.white;
    final hat = Path()
      ..moveTo(s.width * 0.08, s.height * 0.78)
      ..quadraticBezierTo(s.width * 0.35, s.height * 0.05, s.width * 0.82, s.height * 0.18)
      ..lineTo(s.width * 0.92, s.height * 0.78)
      ..close();
    canvas.drawPath(hat, red);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(0, s.height * 0.7, s.width, s.height * 0.22), Radius.circular(s.height * 0.11)),
        white);
    canvas.drawCircle(Offset(s.width * 0.84, s.height * 0.17), s.width * 0.12, white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Rounded box with a glowing gradient border. Draws nothing extra when the
/// season is over, so the child looks as before.
class GlowBorder extends StatelessWidget {
  const GlowBorder({
    super.key,
    required this.child,
    this.colors = const [Color(0xFF5A8CFF), Color(0xFFC86EFF)],
    this.radius = 16,
    this.width = 2,
    this.margin = EdgeInsets.zero,
    this.glow = 10,
    this.fill,
  });
  final Widget child;
  final List<Color> colors;
  final double radius, width, glow;
  final EdgeInsets margin;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    if (!festiveOn) return Padding(padding: margin, child: child);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: margin,
      child: CustomPaint(
        painter: _GlowPainter(colors, radius, width, glow, fill ?? (dark ? FestiveColors.card : Colors.white)),
        child: ClipRRect(borderRadius: BorderRadius.circular(radius), child: child),
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.colors, this.radius, this.width, this.glow, this.fill);
  final List<Color> colors;
  final double radius, width, glow;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect.deflate(width / 2), Radius.circular(radius));
    final shader = LinearGradient(colors: colors).createShader(rect);
    canvas.drawRRect(
        rr,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 3
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glow));
    canvas.drawRRect(rr, Paint()..color = fill);
    canvas.drawRRect(
        rr,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = width);
  }

  @override
  bool shouldRepaint(covariant _GlowPainter old) =>
      old.colors != colors || old.fill != fill || old.radius != radius;
}

/// Turning rainbow ring with a soft glow, drawn behind the Connect button.
class FestiveRing extends StatefulWidget {
  const FestiveRing({super.key, this.size = 214, this.stroke = 7});
  final double size, stroke;
  @override
  State<FestiveRing> createState() => _FestiveRingState();
}

class _FestiveRingState extends State<FestiveRing> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(painter: _RingPainter(_c, widget.stroke)),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.anim, this.stroke) : super(repaint: anim);
  final Animation<double> anim;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - stroke - 6;
    final shader = SweepGradient(
      colors: FestiveColors.rainbow,
      transform: GradientRotation(anim.value * 2 * math.pi),
    ).createShader(Rect.fromCircle(center: c, radius: r));
    final p = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(c, r, p..strokeWidth = stroke * 2.4..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14));
    canvas.drawCircle(c, r, p..strokeWidth = stroke..maskFilter = null);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => false;
}

class NewYearBanner extends StatelessWidget {
  const NewYearBanner({super.key});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    const title = 'Happy New Year 2027 🎉';
    return GestureDetector(
      onTap: () => showNewYearCard(context),
      child: GlowBorder(
      radius: 20,
      colors: const [Color(0xFFFF5050), Color(0xFFFFD23C), Color(0xFF50DC78)],
      fill: dark ? const Color(0xFF2A1A34) : const Color(0xFFFFF6E6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: dark ? const Color(0xFFFFE18C) : const Color(0xFFB06A00))),
              const SizedBox(height: 2),
              Text('Season\'s greetings from VPN City',
                  style: TextStyle(fontSize: 12.5, color: dark ? Colors.white70 : Colors.black54)),
            ]),
          ),
          const Text('❄️', style: TextStyle(fontSize: 26)),
        ]),
      ),
    ),
    );
  }
}

const String newYearMessage = '🎊 Happy New Year 2027 🎊\n\n'
    '❄️ May 2027 bring you happiness, good health, endless love, success, and beautiful memories. ❄️\n\n'
    '👍 Wishing you a wonderful year filled with joy and dreams come true! 🎆🥂';

/// Opens the New Year picture and greeting when the banner is tapped.
void showNewYearCard(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: dark ? const Color(0xFF2A1A34) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(children: [
            Image.asset('assets/icon/newyear_2027.jpg', fit: BoxFit.cover, width: double.infinity,
                errorBuilder: (c, e, s) => const SizedBox(height: 8)),
            Positioned(
              top: 8,
              right: 8,
              child: Material(
                color: Colors.black45,
                shape: const CircleBorder(),
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
            ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: Text(newYearMessage,
                style: TextStyle(fontSize: 15.5, height: 1.4, color: dark ? Colors.white : Colors.black87)),
          ),
        ]),
      ),
    ),
  );
}
