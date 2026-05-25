import 'dart:math' as math;
import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class StudentAnalytics {
  const StudentAnalytics({
    required this.rawText,
    required this.cgpa,
    required this.sgpa,
    required this.totalCredits,
    required this.backlogs,
    required this.clearedSubjects,
    required this.failedSubjects,
    required this.performanceSummary,
    required this.academicSuggestions,
  });

  final String rawText;
  final String cgpa;
  final String sgpa;
  final String totalCredits;
  final String backlogs;
  final List<String> clearedSubjects;
  final List<String> failedSubjects;
  final String performanceSummary;
  final String academicSuggestions;

  factory StudentAnalytics.fromGeminiText(String text) {
    return StudentAnalytics(
      rawText: text,
      cgpa: _valueFor(text, 'CGPA'),
      sgpa: _valueFor(text, 'SGPA'),
      totalCredits: _valueFor(text, 'Total Credits'),
      backlogs: _valueFor(text, 'Number of Backlogs'),
      clearedSubjects: _listFor(text, 'Cleared Subjects'),
      failedSubjects: _listFor(text, 'Failed Subjects'),
      performanceSummary: _sectionFor(text, 'Performance Summary'),
      academicSuggestions: _sectionFor(text, 'Academic Suggestions'),
    );
  }

  double get cgpaValue => _toDouble(cgpa);
  double get sgpaValue => _toDouble(sgpa);
  double get creditsValue => _toDouble(totalCredits);
  double get backlogValue => _toDouble(backlogs);

  int get clearedCount => clearedSubjects.isEmpty ? 0 : clearedSubjects.length;
  int get failedCount => failedSubjects.isEmpty ? 0 : failedSubjects.length;

  static String _valueFor(String text, String label) {
    final section = _sectionFor(text, label);
    if (section == 'Not found') {
      return section;
    }
    final firstLine = section.split('\n').first.trim();
    return firstLine.replaceFirst(RegExp(r'^[-*: ]+'), '').trim();
  }

  static String _sectionFor(String text, String label) {
    final labels = [
      'CGPA',
      'SGPA',
      'Total Credits',
      'Number of Backlogs',
      'Cleared Subjects',
      'Failed Subjects',
      'Performance Summary',
      'Academic Suggestions',
    ];
    final current = RegExp.escape(label);
    final others = labels
        .where((item) => item != label)
        .map(RegExp.escape)
        .join('|');
    final regex = RegExp(
      '(?:^|\\n)\\s*(?:[-*]\\s*)?$current\\s*:?\\s*([\\s\\S]*?)(?=\\n\\s*(?:[-*]\\s*)?(?:$others)\\s*:?|\$)',
      caseSensitive: false,
    );
    final match = regex.firstMatch(text);
    final value = match?.group(1)?.trim();
    if (value == null || value.isEmpty) {
      return 'Not found';
    }
    return value.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  static List<String> _listFor(String text, String label) {
    final section = _sectionFor(text, label);
    if (section == 'Not found') {
      return const [];
    }
    final normalized = section
        .replaceAll(RegExp(r'\bNone\b', caseSensitive: false), '')
        .replaceAll(RegExp(r'\bNil\b', caseSensitive: false), '')
        .trim();
    if (normalized.isEmpty) {
      return const [];
    }
    return normalized
        .split(RegExp(r'\n|,|;'))
        .map((item) => item.replaceFirst(RegExp(r'^[-*\d. )]+'), '').trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }

  static double _toDouble(String value) {
    final match = RegExp(r'-?\d+(\.\d+)?').firstMatch(value);
    return double.tryParse(match?.group(0) ?? '') ?? 0;
  }
}

class AnalyticsDashboard extends StatelessWidget {
  const AnalyticsDashboard({
    super.key,
    required this.analytics,
    required this.onBack,
    required this.onAnalyzeAgain,
  });

  final StudentAnalytics analytics;
  final VoidCallback onBack;
  final VoidCallback onAnalyzeAgain;

  @override
  Widget build(BuildContext context) {
    final cards = [
      MetricCard(
        title: 'CGPA',
        value: analytics.cgpa,
        icon: Icons.auto_graph,
        color: const Color(0xFF32E6A1),
        progress: (analytics.cgpaValue / 10).clamp(0.0, 1.0).toDouble(),
      ),
      MetricCard(
        title: 'SGPA',
        value: analytics.sgpa,
        icon: Icons.stacked_line_chart,
        color: const Color(0xFF68D8FF),
        progress: (analytics.sgpaValue / 10).clamp(0.0, 1.0).toDouble(),
      ),
      MetricCard(
        title: 'Credits',
        value: analytics.totalCredits,
        icon: Icons.workspace_premium_outlined,
        color: const Color(0xFFFFC857),
        progress: (analytics.creditsValue / 180).clamp(0.0, 1.0).toDouble(),
      ),
      MetricCard(
        title: 'Backlogs',
        value: analytics.backlogs,
        icon: Icons.warning_amber_rounded,
        color: const Color(0xFFFF6B7A),
        progress: (1 - (analytics.backlogValue / 12))
            .clamp(0.0, 1.0)
            .toDouble(),
      ),
    ];

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate(
              [
                Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Back to result page',
                      onPressed: onBack,
                      icon: const Icon(Icons.arrow_back),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'AI Academic Analytics',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Analyze again',
                      onPressed: onAnalyzeAgain,
                      icon: const Icon(Icons.auto_awesome),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final columns = width > 700 ? 4 : 2;
                    final itemWidth = (width - ((columns - 1) * 12)) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: cards
                          .map((card) => SizedBox(width: itemWidth, child: card))
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 14),
                GlassPanel(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    height: 210,
                    child: SubjectChart(
                      cleared: analytics.clearedCount,
                      failed: analytics.failedCount,
                      backlogs: analytics.backlogValue.round(),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SubjectListPanel(
                  title: 'Cleared Subjects',
                  icon: Icons.check_circle_outline,
                  color: const Color(0xFF32E6A1),
                  items: analytics.clearedSubjects,
                  emptyText: 'Gemini did not identify cleared subjects.',
                ),
                const SizedBox(height: 14),
                SubjectListPanel(
                  title: 'Failed Subjects',
                  icon: Icons.cancel_outlined,
                  color: const Color(0xFFFF6B7A),
                  items: analytics.failedSubjects,
                  emptyText: 'No failed subjects were identified.',
                ),
                const SizedBox(height: 14),
                InsightPanel(
                  title: 'Performance Summary',
                  text: analytics.performanceSummary,
                  icon: Icons.psychology_alt_outlined,
                ),
                const SizedBox(height: 14),
                InsightPanel(
                  title: 'Academic Suggestions',
                  text: analytics.academicSuggestions,
                  icon: Icons.tips_and_updates_outlined,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.progress,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 4,
                  color: color,
                  backgroundColor: Colors.white.withValues(alpha: 0.10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.68),
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class SubjectChart extends StatelessWidget {
  const SubjectChart({
    super.key,
    required this.cleared,
    required this.failed,
    required this.backlogs,
  });

  final int cleared;
  final int failed;
  final int backlogs;

  @override
  Widget build(BuildContext context) {
    final values = [
      _ChartValue('Cleared', cleared, const Color(0xFF32E6A1)),
      _ChartValue('Failed', failed, const Color(0xFFFF6B7A)),
      _ChartValue('Backlogs', backlogs, const Color(0xFFFFC857)),
    ];
    final maxValue = math.max(1, values.map((item) => item.value).reduce(math.max));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Subject Outcome',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxValue.toDouble() + 1,
              barTouchData: BarTouchData(enabled: true),
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: Colors.white.withValues(alpha: 0.08),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 28,
                    getTitlesWidget: (value, meta) => Text(
                      value.toInt().toString(),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.52),
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index >= values.length) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          values[index].label,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.68),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              barGroups: [
                for (var index = 0; index < values.length; index++)
                  BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: values[index].value.toDouble(),
                        width: 22,
                        borderRadius: BorderRadius.circular(6),
                        color: values[index].color,
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxValue.toDouble() + 1,
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SubjectListPanel extends StatelessWidget {
  const SubjectListPanel({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
    required this.emptyText,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PanelHeader(title: title, icon: icon, color: color),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text(
              emptyText,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.68)),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: items
                  .map(
                    (subject) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: color.withValues(alpha: 0.26)),
                      ),
                      child: Text(
                        subject,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.88),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class InsightPanel extends StatelessWidget {
  const InsightPanel({
    super.key,
    required this.title,
    required this.text,
    required this.icon,
  });

  final String title;
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PanelHeader(
            title: title,
            icon: icon,
            color: const Color(0xFF68D8FF),
          ),
          const SizedBox(height: 12),
          Text(
            text == 'Not found' ? 'Gemini did not return this section.' : text,
            maxLines: 7,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            width: double.infinity,
            padding: padding,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 22,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class AnalyticsLoadingPanel extends StatefulWidget {
  const AnalyticsLoadingPanel({super.key, required this.message});

  final String message;

  @override
  State<AnalyticsLoadingPanel> createState() => _AnalyticsLoadingPanelState();
}

class _AnalyticsLoadingPanelState extends State<AnalyticsLoadingPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 42,
            height: 42,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: const Color(0xFF68D8FF),
              backgroundColor: Colors.white.withValues(alpha: 0.10),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            widget.message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 14),
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return Column(
                children: List.generate(3, (index) {
                  final opacity = 0.18 +
                      (math.sin((_controller.value * math.pi * 2) + index) + 1) *
                          0.12;
                  return Container(
                    height: 10,
                    margin: EdgeInsets.only(bottom: index == 2 ? 0 : 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: opacity),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }
}

class AnalyticsErrorPanel extends StatelessWidget {
  const AnalyticsErrorPanel({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PanelHeader(
            title: 'Analysis Error',
            icon: Icons.error_outline,
            color: const Color(0xFFFF6B7A),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _PanelHeader extends StatelessWidget {
  const _PanelHeader({
    required this.title,
    required this.icon,
    required this.color,
  });

  final String title;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
      ],
    );
  }
}

class _ChartValue {
  const _ChartValue(this.label, this.value, this.color);

  final String label;
  final int value;
  final Color color;
}
