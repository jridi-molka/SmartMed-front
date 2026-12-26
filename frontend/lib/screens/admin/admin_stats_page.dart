import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../core/theme/app_colors.dart';
import '../../core/network/api_exception.dart';
import '../../models/admin.dart';
import '../../services/admin_service.dart';
import '../../core/utils/time_utils.dart';
import '../../widgets/app_card.dart';
import '../../widgets/hero_header.dart';
import '../../widgets/state_message.dart';

class AdminStatsPage extends StatefulWidget {
  const AdminStatsPage({super.key, this.load});
  final Future<AdminStats> Function(List<DateTime>)? load;
  @override
  State<AdminStatsPage> createState() => _AdminStatsPageState();
}

class _AdminStatsPageState extends State<AdminStatsPage> {
  final _service = AdminService();
  late List<DateTime> days;
  late Future<AdminStats> request;
  @override
  void initState() {
    super.initState();
    reload(7);
  }

  void reload(int count) {
    days = statsPeriod(DateTime.now(), count);
    request = (widget.load ?? _service.getStats)(days);
  }

  void retry() => setState(() => reload(days.length));
  String date(DateTime d) => "${d.day}/${d.month.toString().padLeft(2, '0')}";
  String value(num? n) => n?.toStringAsFixed(1).replaceAll('.', ',') ?? '—';

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        HeroHeader(
          title: 'Statistiques',
          illustration: const HeroIcon(icon: Icons.insights),
          trailing: IconButton(
            onPressed: retry,
            icon: const Icon(Icons.refresh, color: Colors.white),
            tooltip: 'Actualiser',
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 940),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Text(
                          '${date(days.first)} – ${date(days.last)}/${days.last.year}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SegmentedButton<int>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: 7, label: Text('7 jours')),
                            ButtonSegment(value: 30, label: Text('30 jours')),
                          ],
                          selected: {days.length},
                          onSelectionChanged: (s) =>
                              setState(() => reload(s.first)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FutureBuilder<AdminStats>(
                      future: request,
                      builder: (context, s) {
                        if (s.connectionState != ConnectionState.done) {
                          return const Center(child: LinearProgressIndicator());
                        }
                        if (s.hasError) {
                          final err = s.error;
                          if (err is ApiException && err.statusCode == 403) {
                            return const StateMessage(
                              icon: Icons.lock_outline,
                              title: 'Accès réservé aux administrateurs.',
                            );
                          }
                          return StateMessage.error(
                            'Impossible de charger les statistiques.',
                            onRetry: retry,
                          );
                        }
                        return dashboard(s.requireData);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
  Widget panel(String title, Widget body) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 14),
        body,
      ],
    ),
  );
  Widget pair(Widget a, Widget b) => LayoutBuilder(
    builder: (_, c) => c.maxWidth >= 660
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: 14),
              Expanded(child: b),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, const SizedBox(height: 14), b],
          ),
  );
  Widget item(String name, String number) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(name)),
        Text(
          number,
          style: const TextStyle(
            color: AppColors.primaryDark,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ),
  );
  Widget dashboard(AdminStats s) {
    final total = s.statuses.values.fold<int>(0, (a, b) => a + b);
    final cards = {
      'Rendez-vous': '$total',
      'Absences': '${value(100 * s.rate)} %',
      'Note moyenne': s.rating == null ? '—' : '${value(s.rating)} / 5',
      'Comptes au total': '${s.users.values.fold<int>(0, (a, b) => a + b)}',
    };
    final counts = [for (final d in days) s.daily[apiDate(d)] ?? 0];
    const labels = {
      'booked': 'Réservés',
      'completed': 'Terminés',
      'cancelled': 'Annulés',
      'no_show': 'Absents',
    };
    final bars = [for (final key in labels.keys) s.statuses[key] ?? 0];
    const colors = [
      AppColors.primary,
      AppColors.accent,
      AppColors.amber,
      AppColors.coral,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (_, c) {
            final n = c.maxWidth >= 660 ? 4 : 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final e in cards.entries)
                  Container(
                    width: (c.maxWidth - 10 * (n - 1)) / n,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: e.key == 'Rendez-vous'
                          ? AppColors.primaryDark
                          : AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: DefaultTextStyle(
                      style: TextStyle(
                        color: e.key == 'Rendez-vous'
                            ? Colors.white
                            : AppColors.primaryDark,
                        fontSize: 13,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.key),
                          const SizedBox(height: 6),
                          Text(
                            e.value,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        panel(
          'Utilisateurs · tous les comptes',
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final e in const {
                'patient': 'Patients',
                'doctor': 'Médecins',
                'admin': 'Admins',
              }.entries)
                Text('${e.value}  ${s.users[e.key] ?? 0}'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (total == 0)
          panel('Activité', const Text('Aucun rendez-vous sur cette période.'))
        else
          pair(
            panel(
              'Rendez-vous par jour',
              Column(
                children: [
                  SizedBox(
                    height: 155,
                    child: LineChart(
                      LineChartData(
                        minX: 0,
                        maxX: days.length - 1.0,
                        minY: 0,
                        maxY: math.max(1, counts.reduce(math.max)).toDouble(),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(drawVerticalLine: false),
                        lineTouchData: LineTouchData(
                          touchTooltipData: LineTouchTooltipData(
                            fitInsideHorizontally: true,
                            getTooltipItems: (spots) => [
                              for (final p in spots)
                                LineTooltipItem(
                                  '${date(days[p.x.toInt()])} · ${p.y.toInt()} RDV',
                                  const TextStyle(color: Colors.white),
                                ),
                            ],
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: [
                              for (int i = 0; i < counts.length; i++)
                                FlSpot(i.toDouble(), counts[i].toDouble()),
                            ],
                            color: AppColors.primary,
                            barWidth: 3,
                            dotData: FlDotData(show: days.length == 7),
                            belowBarData: BarAreaData(
                              show: true,
                              color: AppColors.primarySoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(date(days.first)),
                      Text('Pic : ${counts.reduce(math.max)}'),
                      Text(date(days.last)),
                    ],
                  ),
                ],
              ),
            ),
            panel(
              'Par statut',
              Column(
                children: [
                  SizedBox(
                    height: 116,
                    child: BarChart(
                      BarChartData(
                        maxY: math.max(1, bars.reduce(math.max)).toDouble(),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(show: false),
                        barGroups: [
                          for (int i = 0; i < 4; i++)
                            BarChartGroupData(
                              x: i,
                              barRods: [
                                BarChartRodData(
                                  toY: bars[i].toDouble(),
                                  color: colors[i],
                                  width: 24,
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 5,
                    children: [
                      for (int i = 0; i < 4; i++)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, size: 10, color: colors[i]),
                            Text(' ${labels.values.elementAt(i)} · ${bars[i]}'),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 14),
        pair(
          panel(
            'Spécialités demandées',
            s.specialties.isEmpty
                ? const Text('Aucune donnée disponible.')
                : Column(
                    children: [
                      for (final e in s.specialties)
                        item(e.name, '${e.count} RDV'),
                    ],
                  ),
          ),
          panel(
            'Erreur moyenne d’attente',
            s.pairs == 0
                ? const Text(
                    'Aucune consultation avec deux prédictions sur cette période.',
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Consultations comparées : ${s.pairs}'),
                      item('Modèle IA', '${value(s.model)} min'),
                      item('Formule', '${value(s.formula)} min'),
                      const Text(
                        'Une erreur plus faible indique une meilleure précision.',
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
