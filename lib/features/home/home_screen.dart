import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

const String _imgBass =
    'https://images.unsplash.com/photo-1722798485975-8933f4d23344?w=600&auto=format&fit=crop&q=60&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxzZWFyY2h8Mnx8bGFyZ2Vtb3V0aCUyMGJhc3N8ZW58MHx8MHx8fDA%3D';
const String _imgTrout =
    'https://images.unsplash.com/photo-1682942925422-b899fd9b36ce?w=600&auto=format&fit=crop&q=60&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxzZWFyY2h8MTl8fHJhaW5ib3clMjB0cm91dCUyMGZpc2h8ZW58MHx8MHx8fDA%3D';
const String _imgCarp =
    'https://images.unsplash.com/photo-1738526365534-c393e05f440a?w=600&auto=format&fit=crop&q=60&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxzZWFyY2h8M3x8Y29tbW9uJTIwY2FycCUyMGZpc2h8ZW58MHx8MHx8fDA%3D';
const String _imgRod =
    'https://images.unsplash.com/photo-1541742425281-c1d3fc8aff96?w=600&auto=format&fit=crop&q=60&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxzZWFyY2h8Mnx8ZmlzaGluZyUyMHJvZHxlbnwwfHwwfHx8MA%3D%3D';
const String _imgReel =
    'https://images.unsplash.com/photo-1650081484358-b338642813c0?w=600&auto=format&fit=crop&q=60&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxzZWFyY2h8N3x8ZmlzaGluZyUyMHJlZWx8ZW58MHx8MHx8fDA%3D';
const String _imgLure =
    'https://images.unsplash.com/photo-1592929043000-fbea34bc8ad5?w=600&auto=format&fit=crop&q=60&ixlib=rb-4.1.0&ixid=M3wxMjA3fDB8MHxzZWFyY2h8M3x8ZmlzaGluZyUyMGx1cmV8ZW58MHx8MHx8fDA%3D';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Верхній банер озера із реальним фоновим зображенням води та заходу сонця
          Container(
            height: 170,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
              image: const DecorationImage(
                image: NetworkImage(
                  'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1400&q=80',
                ),
                fit: BoxFit.cover,
              ),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.15),
                    Colors.black.withOpacity(0.70),
                  ],
                ),
              ),
              padding: const EdgeInsets.all(24),
              child: Stack(
                children: [
                  Positioned(
                    bottom: 0,
                    left: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Lake Thompson Fishing Area',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Last trip: Oct 4, 2026 • Calm water, sunny conditions',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.85),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20, color: AppTheme.textPrimary),
                        onPressed: () {},
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Основний контент
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ліва колонка: Statistics
              Expanded(
                flex: 5,
                child: Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Statistics',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Catches This Week',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textMuted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                SizedBox(height: 14),
                                _BarChart(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Catch by Species',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.textMuted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                SizedBox(height: 14),
                                _MultiSpeciesDonutChart(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: const [
                          _LegendItem(color: Color(0xFF00796B), text: 'Bass (45%)'),
                          _LegendItem(color: Color(0xFF0288D1), text: 'Trout (35%)'),
                          _LegendItem(color: Color(0xFFFB8C00), text: 'Carp (20%)'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 24),

              // Права колонка: Top Trofies + My Gear
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    // Top Trofies
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Top Trofies',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: const [
                              Expanded(
                                child: _TrophyCard(
                                  imageUrl: _imgBass,
                                  fallbackIcon: Icons.set_meal,
                                  accentColor: Color(0xFF00796B),
                                  label: 'Largest Bass',
                                  value: '5.2 lbs',
                                ),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: _TrophyCard(
                                  imageUrl: _imgTrout,
                                  fallbackIcon: Icons.phishing,
                                  accentColor: Color(0xFF0288D1),
                                  label: 'Longest Trout',
                                  value: '24 in',
                                ),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: _TrophyCard(
                                  imageUrl: _imgCarp,
                                  fallbackIcon: Icons.water,
                                  accentColor: Color(0xFFE65100),
                                  label: 'Largest Carp',
                                  value: '8.4 lbs',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // My Gear
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'My Gear',
                            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: const [
                              Expanded(
                                child: _GearCard(
                                  imageUrl: _imgRod,
                                  fallbackIcon: Icons.phishing,
                                  accentColor: AppTheme.primary,
                                  label: 'Rods: 3',
                                ),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: _GearCard(
                                  imageUrl: _imgReel,
                                  fallbackIcon: Icons.motion_photos_on,
                                  accentColor: AppTheme.primary,
                                  label: 'Reels: 2',
                                ),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: _GearCard(
                                  imageUrl: _imgLure,
                                  fallbackIcon: Icons.anchor,
                                  accentColor: AppTheme.primary,
                                  label: 'Lures: 15',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrophyCard extends StatelessWidget {
  final String imageUrl;
  final IconData fallbackIcon;
  final Color accentColor;
  final String label;
  final String value;

  const _TrophyCard({
    required this.imageUrl,
    required this.fallbackIcon,
    required this.accentColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: accentColor, width: 1.5),
            ),
            child: ClipOval(
              child: Image.network(
                imageUrl,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accentColor,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: accentColor.withOpacity(0.12),
                    child: Icon(fallbackIcon, size: 26, color: accentColor),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}

class _GearCard extends StatelessWidget {
  final String imageUrl;
  final IconData fallbackIcon;
  final Color accentColor;
  final String label;

  const _GearCard({
    required this.imageUrl,
    required this.fallbackIcon,
    required this.accentColor,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: accentColor, width: 1.5),
            ),
            child: ClipOval(
              child: Image.network(
                imageUrl,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accentColor,
                      ),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    color: accentColor.withOpacity(0.1),
                    child: Icon(fallbackIcon, size: 24, color: accentColor),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _BarChart extends StatelessWidget {
  const _BarChart();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 125,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: const [
          _ChartColumn(heightRatio: 0.35, count: '3', label: 'Mon'),
          _ChartColumn(heightRatio: 0.50, count: '5', label: 'Tue'),
          _ChartColumn(heightRatio: 0.85, count: '12', label: 'Wed'),
          _ChartColumn(heightRatio: 0.40, count: '4', label: 'Thu'),
          _ChartColumn(heightRatio: 0.65, count: '8', label: 'Fri'),
          _ChartColumn(heightRatio: 0.95, count: '15', label: 'Sat'),
          _ChartColumn(heightRatio: 0.70, count: '9', label: 'Sun'),
        ],
      ),
    );
  }
}

class _ChartColumn extends StatelessWidget {
  final double heightRatio;
  final String count;
  final String label;

  const _ChartColumn({
    required this.heightRatio,
    required this.count,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxH = constraints.maxHeight - 38;
        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              count,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppTheme.primary),
            ),
            const SizedBox(height: 4),
            Container(
              width: 12,
              height: maxH * heightRatio,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppTheme.primaryLight, AppTheme.primary],
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
            ),
          ],
        );
      },
    );
  }
}

class _MultiSpeciesDonutChart extends StatelessWidget {
  const _MultiSpeciesDonutChart();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 115,
        height: 115,
        child: CustomPaint(
          size: const Size(115, 115),
          painter: _DonutChartPainter(),
        ),
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    const strokeWidth = 14.0;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    // Сектор 1: Bass 45% (0.45 * 2 * pi = 2.827 рад)
    paint.color = const Color(0xFF00796B);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.5708,
      2.827,
      false,
      paint,
    );

    // Сектор 2: Trout 35% (0.35 * 2 * pi = 2.199 рад)
    paint.color = const Color(0xFF0288D1);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.5708 + 2.827,
      2.199,
      false,
      paint,
    );

    // Сектор 3: Carp 20% (0.20 * 2 * pi = 1.256 рад)
    paint.color = const Color(0xFFFB8C00);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.5708 + 2.827 + 2.199,
      1.256,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String text;
  const _LegendItem({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
      ],
    );
  }
}