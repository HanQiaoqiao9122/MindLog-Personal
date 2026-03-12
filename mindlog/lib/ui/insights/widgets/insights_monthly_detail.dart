import 'package:flutter/material.dart';

import '../view_models/insights_view_model.dart';

class InsightsMonthlyDetailPage extends StatelessWidget {
  final InsightsViewModel viewModel;
  final MonthlyInsightItem item;

  const InsightsMonthlyDetailPage({
    super.key,
    required this.viewModel,
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final detail = viewModel.monthlyDetailFor(item);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFD),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(
                title: detail.monthTitle,
                subtitle: detail.reportSubtitle,
              ),
              const SizedBox(height: 28),
              _SectionLabel(text: 'MONTHLY OVERVIEW'),
              const SizedBox(height: 14),
              _OverviewCard(detail: detail),
              const SizedBox(height: 28),
              _SectionLabel(text: 'EMOTIONAL LANDSCAPE'),
              const SizedBox(height: 14),
              _EmotionCard(detail: detail),
              const SizedBox(height: 28),
              _SectionLabel(text: 'HIGHLIGHTS & KEY MOMENTS'),
              const SizedBox(height: 14),
              ...detail.highlights.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _HighlightCard(item: e),
                ),
              ),
              const SizedBox(height: 12),
              _SectionLabel(text: 'DEEP REFLECTIONS'),
              const SizedBox(height: 14),
              ...detail.reflections.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _ReflectionCard(item: e),
                ),
              ),
              const SizedBox(height: 12),
              _SectionLabel(text: 'TOPIC DISTRIBUTION'),
              const SizedBox(height: 14),
              _TopicsCard(detail: detail),
              const SizedBox(height: 28),
              _SectionLabel(text: 'AI-GENERATED INSIGHTS'),
              const SizedBox(height: 14),
              _AiInsightCard(detail: detail),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final String subtitle;

  const _Header({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(18),
            child: Ink(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFEFF3FA),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Color(0xFF44546F),
                size: 26,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0D1B3D),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF587199),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.8,
        color: Color(0xFF8FA2C1),
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final MonthlyDetailData detail;

  const _OverviewCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF3FB),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: const Color(0xFFD8E4F8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF2563FF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      detail.overviewTitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        color: Color(0xFF2563FF),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail.overviewSummary,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0D1B3D),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: detail.overviewStats
                .map(
                  (e) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: e == detail.overviewStats.last ? 0 : 12,
                      ),
                      child: _OverviewStatCard(stat: e),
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

class _OverviewStatCard extends StatelessWidget {
  final MonthlyOverviewStat stat;

  const _OverviewStatCard({required this.stat});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 132,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                stat.value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF2563FF),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                stat.label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4A5D7B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmotionCard extends StatelessWidget {
  final MonthlyDetailData detail;

  const _EmotionCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    final maxCount = detail.emotions.isEmpty
        ? 1
        : detail.emotions
            .map((e) => e.count)
            .reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: const Color(0xFFE7EDF6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: const [
              Icon(
                Icons.favorite_border_rounded,
                size: 28,
                color: Color(0xFF2563FF),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Most Frequent Emotions',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0D1B3D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...detail.emotions.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: _EmotionRow(
                item: e,
                maxCount: maxCount,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmotionRow extends StatelessWidget {
  final MonthlyEmotionStat item;
  final int maxCount;

  const _EmotionRow({
    required this.item,
    required this.maxCount,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = maxCount == 0 ? 0.0 : item.count / maxCount;

    return Row(
      children: [
        SizedBox(
          width: 42,
          child: Text(
            item.emoji,
            style: const TextStyle(fontSize: 38),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0),
              minHeight: 12,
              backgroundColor: const Color(0xFFEBF0F7),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF2563FF),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        SizedBox(
          width: 34,
          child: Text(
            '${item.count}x',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF3B5278),
            ),
          ),
        ),
      ],
    );
  }
}

class _HighlightCard extends StatelessWidget {
  final MonthlyHighlightMoment item;

  const _HighlightCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE7EDF6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF3FA),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              item.emoji,
              style: const TextStyle(fontSize: 30),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0D1B3D),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      item.dateLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF8AA0C2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.7,
                    color: Color(0xFF3D5479),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReflectionCard extends StatelessWidget {
  final MonthlyDeepReflection item;

  const _ReflectionCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFE7EDF6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F0FF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Color(0xFF2563FF),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.dateLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0D1B3D),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  item.quote,
                  style: const TextStyle(
                    fontSize: 17,
                    height: 1.7,
                    fontStyle: FontStyle.italic,
                    color: Color(0xFF243B63),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicsCard extends StatelessWidget {
  final MonthlyDetailData detail;

  const _TopicsCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: const Color(0xFFE7EDF6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.trending_up_rounded,
                size: 28,
                color: Color(0xFF2563FF),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Most Discussed Topics',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0D1B3D),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 12,
            children: detail.topics
                .map((e) => _TopicChip(item: e))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  final MonthlyTopicItem item;

  const _TopicChip({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF3FA),
        borderRadius: BorderRadius.circular(18),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: item.tag,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF2563FF),
              ),
            ),
            TextSpan(
              text: '  ×${item.count}',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF5E7EDB),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiInsightCard extends StatelessWidget {
  final MonthlyDetailData detail;

  const _AiInsightCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F6FB),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: const Color(0xFFE7EDF6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lightbulb_outline_rounded,
                color: Color(0xFFFF9800),
                size: 26,
              ),
              const SizedBox(width: 10),
              Text(
                detail.aiInsightTitle,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: Color(0xFF8AA0C2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.7),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              detail.aiInsightBody,
              style: const TextStyle(
                fontSize: 16,
                height: 1.8,
                color: Color(0xFF243B63),
              ),
            ),
          ),
        ],
      ),
    );
  }
}