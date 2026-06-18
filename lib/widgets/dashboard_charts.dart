// lib/widgets/dashboard_charts.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class DashboardLineChart extends StatelessWidget {
  final List<String> labels; // x-axis labels (e.g., days)
  final List<int> seriesA;
  final Color seriesAColor;
  final String seriesALabel;
  final List<int>? seriesB;
  final Color? seriesBColor;
  final String? seriesBLabel;

  const DashboardLineChart({
    super.key,
    required this.labels,
    required this.seriesA,
    required this.seriesAColor,
    required this.seriesALabel,
    this.seriesB,
    this.seriesBColor,
    this.seriesBLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isEmptyA = seriesA.isEmpty || seriesA.every((e) => e == 0);
    final isEmptyB = seriesB == null || seriesB!.isEmpty || seriesB!.every((e) => e == 0);

    if (isEmptyA && isEmptyB) {
      return _EmptyChartPlaceholder(title: 'No data to display');
    }

    final maxY = [
      ...seriesA,
      ...?seriesB,
    ].fold<int>(0, (prev, e) => e > prev ? e : prev).toDouble();

    List<FlSpot> spots(List<int> data) => List.generate(data.length, (i) => FlSpot(i.toDouble(), data[i].toDouble()));
    return SizedBox(
      height: 220,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: (labels.length - 1).toDouble(),
          minY: 0,
          maxY: (maxY == 0 ? 1 : maxY).toDouble(),
          gridData: FlGridData(show: true, drawVerticalLine: false),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i < 0 || i >= labels.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(labels[i], style: const TextStyle(fontSize: 11)),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(showTitles: true, reservedSize: 36, interval: (maxY / 4).ceilToDouble().clamp(1, double.infinity)),
            ),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: true, border: const Border(bottom: BorderSide(color: Colors.black12), left: BorderSide(color: Colors.black12))),
          lineBarsData: [
            LineChartBarData(
              spots: spots(seriesA),
              isCurved: true,
              color: seriesAColor,
              barWidth: 3,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(show: true, color: seriesAColor.withOpacity(0.12)),
            ),
            if (seriesB != null)
              LineChartBarData(
                spots: spots(seriesB!),
                isCurved: true,
                color: seriesBColor ?? Colors.blue,
                barWidth: 3,
                dotData: FlDotData(show: false),
                belowBarData: BarAreaData(show: true, color: (seriesBColor ?? Colors.blue).withOpacity(0.12)),
              ),
          ],
        ),
      ),
    );
  }
}

class DashboardPieChart extends StatelessWidget {
  final Map<String, int> data; // label -> value
  final List<Color>? colors; // optional colors

  const DashboardPieChart({super.key, required this.data, this.colors});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || data.values.every((v) => v == 0)) {
      return _EmptyChartPlaceholder(title: 'No data to display');
    }
    final entries = data.entries.toList();
    final total = entries.fold<int>(0, (sum, e) => sum + e.value).toDouble();
    final palette = colors ?? _defaultPalette(entries.length);

    return Column(
      children: [
        SizedBox(
          height: 220,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 48,
              sections: List.generate(entries.length, (i) {
                final e = entries[i];
                final percent = total == 0 ? 0 : (e.value / total) * 100;
                return PieChartSectionData(
                  color: palette[i % palette.length],
                  value: e.value.toDouble(),
                  title: '${percent.toStringAsFixed(0)}%',
                  titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                  radius: 60,
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: List.generate(entries.length, (i) {
            final e = entries[i];
            return _LegendItem(color: palette[i % palette.length], label: '${e.key} (${e.value})');
          }),
        ),
      ],
    );
  }

  List<Color> _defaultPalette(int n) {
    const base = [
      Color(0xFF42A5F5), // blue
      Color(0xFF26A69A), // teal
      Color(0xFFFFB74D), // orange
      Color(0xFFF06292), // pink
      Color(0xFF81C784), // green
      Color(0xFF9575CD), // purple
      Color(0xFF4FC3F7), // light blue
      Color(0xFFA1887F), // brown
    ];
    if (n <= base.length) return base.sublist(0, n);
    // repeat if more
    return List.generate(n, (i) => base[i % base.length]);
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
      ],
    );
  }
}

class _EmptyChartPlaceholder extends StatelessWidget {
  final String title;
  const _EmptyChartPlaceholder({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 220,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.insights, color: Colors.grey, size: 28),
          const SizedBox(height: 6),
          Text(title, style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}
