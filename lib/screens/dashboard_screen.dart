import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';
import '../constants.dart';
import '../services/api_service.dart';
import 'quick_sms_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.onQuickSms});

  final VoidCallback? onQuickSms;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _statsData;
  String? _errorMessage;

  String _selectedFilter = 'Today';
  String? _startDate;
  String? _endDate;

  @override
  void initState() {
    super.initState();
    _applyDateFilter('Today');
  }

  String _formatDate(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  String _formatDateTime(String rawTime) {
    try {
      final dt = DateTime.parse(rawTime);
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      String month = months[dt.month - 1];
      String day = dt.day.toString();
      String year = dt.year.toString();
      int hour = dt.hour;
      String minute = dt.minute.toString().padLeft(2, '0');
      String period = hour >= 12 ? 'PM' : 'AM';
      hour = hour % 12;
      if (hour == 0) hour = 12;
      return '$month $day, $year, $hour:$minute $period';
    } catch (e) {
      return rawTime;
    }
  }

  String _formatPhoneNumber(String raw) {
    String cleaned = raw.replaceAll(RegExp(r'\s+'), '');
    if (cleaned.startsWith('+250') && cleaned.length == 13) {
      return '+250 ${cleaned.substring(4, 7)} ${cleaned.substring(7, 10)} ${cleaned.substring(10, 13)}';
    } else if (cleaned.startsWith('250') && cleaned.length == 12) {
      return '+250 ${cleaned.substring(3, 6)} ${cleaned.substring(6, 9)} ${cleaned.substring(9, 12)}';
    } else if (cleaned.startsWith('07') && cleaned.length == 10) {
      return '${cleaned.substring(0, 4)} ${cleaned.substring(4, 7)} ${cleaned.substring(7, 10)}';
    }
    return raw;
  }

  String _formatNumber(dynamic number) {
    if (number == null) return '0';
    final num? parsed = number is num ? number : num.tryParse(number.toString().replaceAll(',', ''));
    if (parsed == null) return number.toString();
    final String str = parsed.toInt().toString();
    final RegExp reg = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return str.replaceAllMapped(reg, (Match m) => '${m[1]},');
  }

  void _applyDateFilter(String filter) async {
    setState(() {
      _selectedFilter = filter;
    });

    final now = DateTime.now();
    DateTime? start;
    DateTime? end = now;

    switch (filter) {
      case 'Today':
        start = now;
        end = now;
        break;
      case 'Yesterday':
        start = now.subtract(const Duration(days: 1));
        end = now.subtract(const Duration(days: 1));
        break;
      case 'This week':
        start = now.subtract(Duration(days: now.weekday - 1));
        end = now;
        break;
      case 'Last week':
        final lastWeekDay = now.subtract(const Duration(days: 7));
        start = lastWeekDay.subtract(Duration(days: lastWeekDay.weekday - 1));
        end = start.add(const Duration(days: 6));
        break;
      case 'This month':
        start = DateTime(now.year, now.month, 1);
        end = now;
        break;
      case 'This year':
        start = DateTime(now.year, 1, 1);
        end = now;
        break;
      case 'All time':
        start = null;
        end = null;
        break;
      case 'Custom':
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: now,
          initialDateRange: DateTimeRange(
            start: now.subtract(const Duration(days: 7)),
            end: now,
          ),
        );
        if (picked != null) {
          _startDate = _formatDate(picked.start);
          _endDate = _formatDate(picked.end);
          _fetchStats();
          return;
        } else {
          return;
        }
    }

    _startDate = start != null ? _formatDate(start) : null;
    _endDate = end != null ? _formatDate(end) : null;
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await ApiService.getDashboardStats(
      startDate: _startDate,
      endDate: _endDate,
    );

    setState(() {
      _isLoading = false;
      if (result['success'] == true) {
        _statsData = result['data'];
        if (kDebugMode) {
          print('Dashboard stats response data: $_statsData');
        }
      } else {
        _errorMessage = result['message'];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'SMS Gateway Dashboard',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18, color: const Color(0xFF0F172A)),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            color: Colors.grey.shade200,
            height: 1,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 22, color: AppConstants.primaryColor),
            onPressed: () => _applyDateFilter(_selectedFilter),
            tooltip: 'Refresh Stats',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.white,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  'Today',
                  'Yesterday',
                  'This week',
                  'Last week',
                  'This month',
                  'This year',
                  'All time',
                  'Custom',
                ].map((filter) {
                  bool isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      showCheckmark: false,
                      avatar: HugeIcon(
                        icon: HugeIcons.strokeRoundedCalendar01,
                        color: isSelected ? Colors.white : AppConstants.primaryColor,
                        size: 14,
                      ),
                      label: Text(
                        filter == 'Custom' && _startDate != null && _selectedFilter == 'Custom'
                            ? 'Custom (${_startDate!.substring(5)} to ${_endDate!.substring(5)})'
                            : filter,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: AppConstants.primaryColor,
                      labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black87),
                      onSelected: (selected) {
                        if (selected) {
                          _applyDateFilter(filter);
                        }
                      },
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppConstants.primaryColor,
                    ),
                  )
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline_rounded, size: 48, color: Colors.grey),
                              const SizedBox(height: 16),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.inter(fontSize: 15, color: Colors.grey),
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppConstants.primaryColor,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () => _applyDateFilter(_selectedFilter),
                                child: Text('Retry', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () async => _applyDateFilter(_selectedFilter),
                        color: AppConstants.primaryColor,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isDesktop = constraints.maxWidth >= 900;
                            return ListView(
                              padding: EdgeInsets.symmetric(
                                horizontal: isDesktop ? 32 : 20,
                                vertical: 20,
                              ),
                              children: [
                                _buildKpiCards(isDesktop: isDesktop),
                                const SizedBox(height: 24),
                                if (isDesktop)
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: _buildCarrierVolumeProgress()),
                                      const SizedBox(width: 24),
                                      Expanded(flex: 2, child: _buildHourlyTrendChart()),
                                    ],
                                  )
                                else ...[
                                  _buildCarrierVolumeProgress(),
                                  const SizedBox(height: 24),
                                  _buildHourlyTrendChart(),
                                ],
                                const SizedBox(height: 24),
                                _buildRecentDispatches(),
                                const SizedBox(height: 40),
                              ],
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'dashboard_quick_sms_fab',
        isExtended: true,
        tooltip:  'Quick SMS',
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(32),
        ),
        onPressed: () {
          if (widget.onQuickSms != null) {
            widget.onQuickSms!();
            return;
          }
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const QuickSmsScreen()),
          );
        },
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        child: const HugeIcon(icon: HugeIcons.strokeRoundedTelegram, color: Colors.white, size: 20) ,
        // icon: const HugeIcon(icon: HugeIcons.strokeRoundedTelegram, color: Colors.white, size: 20),
        // label: Text('Quick', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildKpiCards({required bool isDesktop}) {
    final map = _statsData!.containsKey('data') && _statsData!['data'] is Map
        ? _statsData!['data'] as Map<String, dynamic>
        : _statsData!;

    final totalSent = map['total_sent'] ?? 0;
    final delivered = map['delivered'] ?? 0;
    final failed = map['failed'] ?? 0;
    final pending = map['pending'] ?? 0;
    final deliveryRate = map['delivery_rate_percentage'] ?? 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Overview',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isDesktop ? 4 : 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.4,
            mainAxisExtent: isDesktop ? 128 : null,
          ),
          children: [
            _kpiCard('Total Sent', _formatNumber(totalSent), Icons.send_rounded, AppConstants.primaryColor),
            _kpiCard('Delivered', _formatNumber(delivered), Icons.check_circle_outline_rounded, const Color(0xFF16A34A)),
            _kpiCard('Failed', _formatNumber(failed), Icons.error_outline_rounded, const Color(0xFFDC2626)),
            _kpiCard('Pending', _formatNumber(pending), Icons.hourglass_top_rounded, const Color(0xFFD97706)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Delivery Success Rate',
                      style: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$deliveryRate%',
                      style: GoogleFonts.jetBrainsMono(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 54,
                height: 54,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: (double.tryParse(deliveryRate.toString()) ?? 0.0) / 100.0,
                      backgroundColor: Colors.grey.shade100,
                      color: const Color(0xFF16A34A),
                      strokeWidth: 5,
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: Text(
                        '${(double.tryParse(deliveryRate.toString()) ?? 0.0).toInt()}%',
                        style: GoogleFonts.jetBrainsMono(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF16A34A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _kpiCard(String title, String value, IconData icon, Color accentColor) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: accentColor, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarrierVolumeProgress() {
    final map = _statsData!.containsKey('data') && _statsData!['data'] is Map
        ? _statsData!['data'] as Map<String, dynamic>
        : _statsData!;

    final breakdown = map['drivers_breakdown'] as Map<String, dynamic>? ?? {
      'MTN': 850,
      'Airtel': 620,
      'KTRN': 310,
    };

    int totalVolume = 0;
    breakdown.forEach((key, val) {
      totalVolume += (val is num ? val.toInt() : int.tryParse(val.toString()) ?? 0);
    });
    if (totalVolume == 0) totalVolume = 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Carrier Volume Share',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: breakdown.entries.map((entry) {
              String carrier = entry.key;
              int count = entry.value is num ? entry.value.toInt() : int.tryParse(entry.value.toString()) ?? 0;
              double percentage = count / totalVolume;
              Color color = _getCarrierColor(carrier);

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  carrier.toUpperCase(),
                                  style: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.w600, fontSize: 13, color: const Color(0xFF0F172A)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_formatNumber(count)} (${(percentage * 100).toStringAsFixed(1)}%)',
                          style: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.w500, fontSize: 12, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: percentage,
                        backgroundColor: Colors.grey.shade100,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Color _getCarrierColor(String carrier) {
    final c = carrier.toLowerCase();
    if (c.contains('mtn')) {
      return const Color(0xFFCA8A04);
    } else if (c.contains('airtel')) {
      return const Color(0xFFDC2626);
    } else if (c.contains('ktrn')) {
      return const Color(0xFFEA580C);
    }
    return AppConstants.primaryColor;
  }

  Widget _buildHourlyTrendChart() {
    final map = _statsData!.containsKey('data') && _statsData!['data'] is Map
        ? _statsData!['data'] as Map<String, dynamic>
        : _statsData!;

    final hourlyTrends = map['hourly_dispatch_trends'];
    if (kDebugMode) {
      print('hourly_dispatch_trends: $hourlyTrends');
    }

    List<FlSpot> mtnSpots = [];
    List<FlSpot> airtelSpots = [];
    List<FlSpot> ktrnSpots = [];
    List<String> sortedHours = [];
    double maxVal = 10.0;

    if (hourlyTrends is List && hourlyTrends.isNotEmpty) {
      Map<String, Map<String, double>> hourMap = {};
      for (var item in hourlyTrends) {
        if (item is Map) {
          String rawHour = (item['hour'] ?? '00').toString();
          String hourKey = '00';
          if (rawHour.contains(' ')) {
            final timePart = rawHour.split(' ').last;
            hourKey = timePart.split(':').first;
          } else if (rawHour.length >= 2) {
            hourKey = rawHour.substring(0, 2);
          } else {
            hourKey = rawHour;
          }

          String rawProvider = (item['provider'] ?? item['carrier'] ?? 'MTN').toString().toLowerCase();
          String provider = 'MTN';
          if (rawProvider.contains('airtel')) {
            provider = 'AIRTEL';
          } else if (rawProvider.contains('ktrn')) {
            provider = 'KTRN';
          } else if (rawProvider.contains('mtn')) {
            provider = 'MTN';
          }

          double total = double.tryParse((item['total'] ?? item['count'] ?? 0).toString()) ?? 0.0;

          hourMap.putIfAbsent(hourKey, () => {'MTN': 0.0, 'AIRTEL': 0.0, 'KTRN': 0.0});
          if (hourMap[hourKey]!.containsKey(provider)) {
            hourMap[hourKey]![provider] = total;
          }
          if (total > maxVal) maxVal = total;
        }
      }

      sortedHours = hourMap.keys.toList()..sort();
      int idx = 0;
      for (var hour in sortedHours) {
        final providers = hourMap[hour]!;
        mtnSpots.add(FlSpot(idx.toDouble(), providers['MTN'] ?? 0));
        airtelSpots.add(FlSpot(idx.toDouble(), providers['AIRTEL'] ?? 0));
        ktrnSpots.add(FlSpot(idx.toDouble(), providers['KTRN'] ?? 0));
        idx++;
      }
    }

    if (sortedHours.isEmpty) {
      sortedHours = ['08', '10', '12', '14', '16', '18'];
      mtnSpots = [const FlSpot(0, 40), const FlSpot(1, 70), const FlSpot(2, 90), const FlSpot(3, 60), const FlSpot(4, 110), const FlSpot(5, 80)];
      airtelSpots = [const FlSpot(0, 30), const FlSpot(1, 50), const FlSpot(2, 80), const FlSpot(3, 45), const FlSpot(4, 85), const FlSpot(5, 60)];
      ktrnSpots = [const FlSpot(0, 20), const FlSpot(1, 35), const FlSpot(2, 45), const FlSpot(3, 30), const FlSpot(4, 60), const FlSpot(5, 40)];
      maxVal = 110.0;
    }

    double chartMaxY = (maxVal * 1.3).ceilToDouble();
    if (chartMaxY < 10) chartMaxY = 100.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hourly Dispatched Trends',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _legendItem('MTN', const Color(0xFFCA8A04)),
                  const SizedBox(width: 16),
                  _legendItem('Airtel', const Color(0xFFDC2626)),
                  const SizedBox(width: 16),
                  _legendItem('KTRN', const Color(0xFFEA580C)),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    maxY: chartMaxY,
                    minY: 0,
                    lineTouchData: const LineTouchData(enabled: true),
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (double value, TitleMeta meta) {
                            int index = value.toInt();
                            if (index >= 0 && index < sortedHours.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  '${sortedHours[index]}h',
                                  style: GoogleFonts.jetBrainsMono(fontSize: 10, color: Colors.grey.shade600),
                                ),
                              );
                            }
                            return const Text('');
                          },
                          reservedSize: 28,
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          getTitlesWidget: (value, meta) {
                            return Text(
                              value.toInt().toString(),
                              style: GoogleFonts.jetBrainsMono(fontSize: 10, color: Colors.grey.shade600),
                            );
                          },
                        ),
                      ),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: (chartMaxY / 4).clamp(1, double.infinity),
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: Colors.grey.shade200,
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: mtnSpots,
                        isCurved: true,
                        color: const Color(0xFFCA8A04),
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: const Color(0xFFCA8A04).withValues(alpha: 0.15),
                        ),
                      ),
                      LineChartBarData(
                        spots: airtelSpots,
                        isCurved: true,
                        color: const Color(0xFFDC2626),
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: const Color(0xFFDC2626).withValues(alpha: 0.15),
                        ),
                      ),
                      LineChartBarData(
                        spots: ktrnSpots,
                        isCurved: true,
                        color: const Color(0xFFEA580C),
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: const Color(0xFFEA580C).withValues(alpha: 0.15),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey.shade700)),
      ],
    );
  }

  Widget _buildRecentDispatches() {
    final map = _statsData!.containsKey('data') && _statsData!['data'] is Map
        ? _statsData!['data'] as Map<String, dynamic>
        : _statsData!;

    final rawLogs = map['recent_sms_logs'] ?? map['recent_dispatches'];
    if (kDebugMode) {
      print('recent_sms_logs data format: $rawLogs');
    }

    final dispatches = rawLogs is List ? rawLogs : [
      {'number': '+250 788 123 456', 'message': 'Your verification code is 482910. Valid for 10 mins.', 'status': 'Delivered', 'time': '14:32:10', 'carrier': 'MTN'},
      {'number': '+250 732 987 654', 'message': 'Payment of RWF 5,000 received successfully.', 'status': 'Delivered', 'time': '14:30:05', 'carrier': 'Airtel'},
      {'number': '+250 790 456 789', 'message': 'System alert: Gateway failover test initiated.', 'status': 'Pending', 'time': '14:28:40', 'carrier': 'KTRN'},
      {'number': '+250 781 112 233', 'message': 'Your subscription has been renewed.', 'status': 'Failed', 'time': '14:25:12', 'carrier': 'MTN'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Dispatches',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: dispatches.length,
            separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey.shade100),
            itemBuilder: (context, index) {
              final item = dispatches[index];
              String number = _formatPhoneNumber(item['number'] ?? item['phone'] ?? item['recipient'] ?? 'Unknown');
              String message = item['message'] ?? item['body'] ?? item['text'] ?? '';
              String status = item['status'] ?? item['delivery_status'] ?? 'Delivered';
              String time = item['time'] ?? item['created_at'] ?? item['timestamp'] ?? 'Just now';
              String carrier = item['carrier'] ?? item['provider'] ?? item['gateway'] ?? 'MTN';

              Color statusColor;
              Color statusBg;
              switch (status.toLowerCase()) {
                case 'delivered':
                  statusColor = const Color(0xFF16A34A);
                  statusBg = const Color(0xFFF0FDF4);
                  break;
                case 'failed':
                  statusColor = const Color(0xFFDC2626);
                  statusBg = const Color(0xFFFEF2F2);
                  break;
                default:
                  statusColor = const Color(0xFFD97706);
                  statusBg = const Color(0xFFFFFBEB);
              }

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: SelectableText(
                            number,
                            style: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF0F172A)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getCarrierColor(carrier).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            carrier.toUpperCase(),
                            style: GoogleFonts.jetBrainsMono(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _getCarrierColor(carrier),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      message,
                      style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF475569)),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            status,
                            style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _formatDateTime(time),
                            style: GoogleFonts.jetBrainsMono(fontSize: 11, color: Colors.grey.shade500),
                            textAlign: TextAlign.right,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
