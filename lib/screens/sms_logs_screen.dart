import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';
import '../constants.dart';
import '../services/api_service.dart';
import 'quick_sms_screen.dart';

class SmsLogsScreen extends StatefulWidget {
  const SmsLogsScreen({super.key, this.onQuickSms});

  final VoidCallback? onQuickSms;

  @override
  State<SmsLogsScreen> createState() => _SmsLogsScreenState();
}

class _SmsLogsScreenState extends State<SmsLogsScreen> {
  bool _isLoading = true;
  List<dynamic> _logs = [];
  List<dynamic> _providers = [];
  Map<String, dynamic>? _logsResponseData;
  final TextEditingController _searchController = TextEditingController();

  String _selectedDateFilter = 'This month';
  String? _startDate;
  String? _endDate;
  String? _selectedProviderId; // UUID string
  String _filterStatus = 'All';
  String _searchQuery = '';

  int _currentPage = 1;
  int _lastPage = 1;
  int _totalItems = 0;

  @override
  void initState() {
    super.initState();
    _fetchProvidersAndLogs();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
      _selectedDateFilter = filter;
      _currentPage = 1;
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
          _fetchLogs();
          return;
        } else {
          return;
        }
    }

    _startDate = start != null ? _formatDate(start) : null;
    _endDate = end != null ? _formatDate(end) : null;
    _fetchLogs();
  }

  Future<void> _fetchProvidersAndLogs() async {
    final provResult = await ApiService.getProviders();
    if (provResult['success'] == true) {
      final pData = provResult['data'];
      if (pData is List) {
        _providers = pData;
      } else if (pData is Map) {
        if (pData['data'] is List) {
          _providers = pData['data'];
        } else if (pData['providers'] is List) {
          _providers = pData['providers'];
        } else if (pData['data'] is Map && pData['data']['data'] is List) {
          _providers = pData['data']['data'];
        }
      }
    }
    _applyDateFilter('This month');
  }

  Future<void> _fetchLogs() async {
    setState(() {
      _isLoading = true;
    });

    final result = await ApiService.getSmsLogs(
      startDate: _startDate,
      endDate: _endDate,
      providerId: _selectedProviderId,
      status: _filterStatus,
      search: _searchQuery,
      page: _currentPage,
    );

    setState(() {
      _isLoading = false;
      if (result['success'] == true) {
        final resData = result['data'];
        List<dynamic> foundLogs = [];
        Map<String, dynamic> summaryMap = {};

        if (resData is Map) {
          final dataObj = resData.containsKey('data') && resData['data'] is Map
              ? resData['data'] as Map<dynamic, dynamic>
              : (resData.containsKey('data') && resData['data'] is List
                  ? {'logs': resData['data']}
                  : resData);

          summaryMap = dataObj.map((k, v) => MapEntry(k.toString(), v));

          _currentPage = int.tryParse(dataObj['current_page']?.toString() ?? '1') ?? 1;
          _lastPage = int.tryParse(dataObj['last_page']?.toString() ?? '1') ?? 1;
          _totalItems = int.tryParse(dataObj['total']?.toString() ?? dataObj['total_sms']?.toString() ?? '0') ?? 0;

          if (dataObj['logs'] is List) {
            foundLogs = dataObj['logs'];
          } else if (dataObj['data'] is List) {
            foundLogs = dataObj['data'];
          } else if (dataObj['data'] is Map && dataObj['data']['data'] is List) {
            foundLogs = dataObj['data']['data'];
          } else {
            for (var val in dataObj.values) {
              if (val is List) {
                foundLogs = val;
                break;
              } else if (val is Map) {
                for (var subVal in val.values) {
                  if (subVal is List) {
                    foundLogs = subVal;
                    break;
                  }
                }
              }
            }
          }
        } else if (resData is List) {
          foundLogs = resData;
        }

        _logsResponseData = summaryMap;
        _logs = foundLogs;
        if (_totalItems == 0) _totalItems = _logs.length;
      } else {
        _logs = [];
        _logsResponseData = null;
      }
    });
  }

  Color _getOperatorColor(String operator) {
    final c = operator.toLowerCase();
    if (c.contains('mtn')) {
      return const Color(0xFFDAB814);
    } else if (c.contains('airtel')) {
      return const Color(0xFFDC2626);
    } else if (c.contains('ktrn')) {
      return const Color(0xFFEA580C);
    }
    return AppConstants.primaryColor;
  }

  void _openSmsDetails(BuildContext context, dynamic item) {
    final id = (item['id'] ?? item['uuid'] ?? item['reference'])?.toString();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SmsDetailsModal(initialItem: item, logId: id),
    );
  }

  @override
  Widget build(BuildContext context) {
    int totalCount = _logsResponseData != null && _logsResponseData!['total_sms'] != null
        ? int.tryParse(_logsResponseData!['total_sms'].toString()) ?? _totalItems
        : (_totalItems > 0 ? _totalItems : _logs.length);

    double totalAmountVal = 0.0;
    if (_logsResponseData != null && _logsResponseData!['total_amount'] != null) {
      totalAmountVal = double.tryParse(_logsResponseData!['total_amount'].toString()) ?? 0.0;
    } else {
      for (var log in _logs) {
        var amt = log['total_cost'] ?? log['amount'] ?? log['cost'] ?? 0;
        totalAmountVal += double.tryParse(amt.toString()) ?? 0.0;
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          'SMS Logs & Reports',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppConstants.primaryColor,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.grey.shade200, height: 1),
        ),
        actions: [
          IconButton(
            icon: const HugeIcon(icon: HugeIcons.strokeRoundedRefresh, color: AppConstants.primaryColor, size: 20),
            onPressed: _fetchProvidersAndLogs,
            tooltip: 'Refresh Logs',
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
                  bool isSelected = _selectedDateFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      child: ChoiceChip(
                        showCheckmark: false,
                        avatar: HugeIcon(
                          icon: HugeIcons.strokeRoundedCalendar01,
                          color: isSelected ? Colors.white : AppConstants.primaryColor,
                          size: 14,
                        ),
                        label: Text(
                          filter == 'Custom' && _startDate != null && _selectedDateFilter == 'Custom'
                              ? 'Custom (${_startDate!.substring(5)} to ${_endDate!.substring(5)})'
                              : filter,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                            color: isSelected ? Colors.white : const Color(0xFF475569),
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppConstants.primaryColor,
                        backgroundColor: Colors.grey.shade100,
                        onSelected: (selected) {
                          if (selected) {
                            _applyDateFilter(filter);
                          }
                        },
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: isSelected ? 2 : 0,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  style: GoogleFonts.inter(fontSize: 14),
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                  onSubmitted: (_) {
                    setState(() {
                      _currentPage = 1;
                    });
                    _fetchLogs();
                  },
                  decoration: InputDecoration(
                    hintText: 'Search recipient or message...',
                    hintStyle: GoogleFonts.inter(color: Colors.grey.shade400, fontSize: 14),
                    prefixIcon: const Padding(
                      padding: EdgeInsets.all(12.0),
                      child: HugeIcon(icon: HugeIcons.strokeRoundedSearch01, color: AppConstants.primaryColor, size: 18),
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const HugeIcon(icon: HugeIcons.strokeRoundedCancel01, color: Colors.grey, size: 18),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                                _currentPage = 1;
                              });
                              _fetchLogs();
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppConstants.primaryColor, width: 2)),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: _selectedProviderId,
                        style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
                        decoration: InputDecoration(
                          labelText: 'Provider',
                          labelStyle: GoogleFonts.inter(fontSize: 12),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('All Providers'),
                          ),
                          ..._providers.map((p) {
                            String pId = (p['id'] ?? '').toString();
                            String pName = (p['name'] ?? p['provider'] ?? pId).toString();
                            return DropdownMenuItem<String?>(
                              value: pId,
                              child: Text(pName),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _selectedProviderId = val;
                            _currentPage = 1;
                          });
                          _fetchLogs();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _filterStatus,
                        style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
                        decoration: InputDecoration(
                          labelText: 'Status',
                          labelStyle: GoogleFonts.inter(fontSize: 12),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: ['All', 'Delivered', 'Pending', 'Failed'].map((st) {
                          return DropdownMenuItem(value: st, child: Text(st));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _filterStatus = val;
                              _currentPage = 1;
                            });
                            _fetchLogs();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppConstants.primaryColor))
                : RefreshIndicator(
                    onRefresh: _fetchProvidersAndLogs,
                    color: AppConstants.primaryColor,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF014E84), Color(0xFF0268B1)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: AppConstants.primaryColor.withValues(alpha: 0.25),
                                blurRadius: 15,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'GATEWAY ANALYTICS OVERVIEW',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.1,
                                        color: Colors.white70,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      _selectedDateFilter.toUpperCase(),
                                      style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const HugeIcon(icon: HugeIcons.strokeRoundedMessage01, color: Color(0xFFA5CD39), size: 16),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Total SMS',
                                              style: GoogleFonts.inter(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w500),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            _formatNumber(totalCount),
                                            style: GoogleFonts.jetBrainsMono(
                                              fontSize: 24,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(width: 1, height: 45, color: Colors.white24),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const HugeIcon(icon: HugeIcons.strokeRoundedMoney01, color: Color(0xFFA5CD39), size: 16),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Total Amount',
                                              style: GoogleFonts.inter(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w500),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            'RWF ${_formatNumber(totalAmountVal.toInt())}',
                                            style: GoogleFonts.jetBrainsMono(
                                              fontSize: 22,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SMS Logs Audit (${_logs.length} on page $_currentPage of $_lastPage)',
                              style: GoogleFonts.plusJakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _logs.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(32.0),
                                child: Center(child: Text('No SMS logs found for this filter.', style: GoogleFonts.inter(color: Colors.grey))),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _logs.length,
                                separatorBuilder: (context, index) => const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = _logs[index];
                                  String recipient = _formatPhoneNumber((item['recipient'] ?? item['number'] ?? item['phone'] ?? 'Unknown').toString());
                                  String message = (item['message'] ?? item['body'] ?? item['text'] ?? '').toString();
                                  String status = (item['status'] ?? item['delivery_status'] ?? 'Delivered').toString();
                                  String time = (item['created_at'] ?? item['sent_at'] ?? item['time'] ?? 'Just now').toString();
                                  String operator = (item['operator'] ?? item['carrier'] ?? item['provider'] ?? 'MTN').toString();

                                  Color statusColor;
                                  Color statusBg;
                                  switch (status.toLowerCase()) {
                                    case 'delivered':
                                    case 'sent':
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

                                  return InkWell(
                                    onTap: () => _openSmsDetails(context, item),
                                    borderRadius: BorderRadius.circular(16),
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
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
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: SelectableText(
                                                  recipient,
                                                  style: GoogleFonts.jetBrainsMono(fontWeight: FontWeight.bold, fontSize: 13, color: const Color(0xFF0F172A)),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(
                                                  color: _getOperatorColor(operator).withValues(alpha: 0.1),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  operator.toUpperCase(),
                                                  style: GoogleFonts.jetBrainsMono(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: _getOperatorColor(operator),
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
                                                  style: GoogleFonts.inter(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: statusColor,
                                                  ),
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
                                    ),
                                  );
                                },
                              ),
                        const SizedBox(height: 20),
                        if (_lastPage > 1)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _currentPage > 1
                                    ? () {
                                        setState(() {
                                          _currentPage--;
                                        });
                                        _fetchLogs();
                                      }
                                    : null,
                                icon: const HugeIcon(icon: HugeIcons.strokeRoundedArrowLeft01, color: AppConstants.primaryColor, size: 18),
                                label: Text('Previous', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold)),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppConstants.primaryColor,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(color: Colors.grey.shade300),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Text(
                                'Page $_currentPage of $_lastPage',
                                style: GoogleFonts.jetBrainsMono(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                              ),
                              const SizedBox(width: 16),
                              ElevatedButton.icon(
                                onPressed: _currentPage < _lastPage
                                    ? () {
                                        setState(() {
                                          _currentPage++;
                                        });
                                        _fetchLogs();
                                      }
                                    : null,
                                label: Text('Next', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold)),
                                icon: const HugeIcon(icon: HugeIcons.strokeRoundedArrowRight01, color: AppConstants.primaryColor, size: 18),
                                iconAlignment: IconAlignment.end,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppConstants.primaryColor,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(color: Colors.grey.shade300),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'sms_logs_quick_sms_fab',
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
        icon: const HugeIcon(icon: HugeIcons.strokeRoundedTelegram, color: Colors.white, size: 20),
        label: Text('Quick SMS', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class _SmsDetailsModal extends StatefulWidget {
  final dynamic initialItem;
  final dynamic logId;

  const _SmsDetailsModal({required this.initialItem, this.logId});

  @override
  State<_SmsDetailsModal> createState() => _SmsDetailsModalState();
}

class _SmsDetailsModalState extends State<_SmsDetailsModal> {
  bool _loading = false;
  Map<String, dynamic>? _detailedData;

  @override
  void initState() {
    super.initState();
    if (widget.logId != null) {
      _fetchDetails();
    }
  }

  Future<void> _fetchDetails() async {
    setState(() {
      _loading = true;
    });

    final result = await ApiService.getSmsLogDetails(widget.logId);

    setState(() {
      _loading = false;
      if (result['success'] == true) {
        final d = result['data'];
        if (d is Map<String, dynamic>) {
          _detailedData = d.containsKey('data') && d['data'] is Map ? d['data'] : d;
        }
      }
    });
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

  dynamic _cleanJsonForDisplay(dynamic obj) {
    if (obj is Map) {
      final Map<String, dynamic> cleaned = {};
      obj.forEach((key, value) {
        final kLower = key.toString().toLowerCase();
        if (kLower != 'id' &&
            kLower != 'sms_log_id' &&
            kLower != 'organisation_id' &&
            kLower != 'organization_id' &&
            kLower != 'uuid') {
          cleaned[key.toString()] = _cleanJsonForDisplay(value);
        }
      });
      return cleaned;
    } else if (obj is List) {
      return obj.map((item) => _cleanJsonForDisplay(item)).toList();
    }
    return obj;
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

  @override
  Widget build(BuildContext context) {
    final item = _detailedData ?? (widget.initialItem is Map ? widget.initialItem : {});

    String recipient = _formatPhoneNumber((item['recipient'] ?? item['number'] ?? item['phone'] ?? 'Unknown').toString());
    String message = (item['message'] ?? item['body'] ?? item['text'] ?? '').toString();
    String status = (item['status'] ?? item['delivery_status'] ?? 'Delivered').toString();
    String operator = (item['operator'] ?? item['carrier'] ?? item['provider'] ?? 'MTN').toString();
    String time = (item['created_at'] ?? item['sent_at'] ?? item['time'] ?? 'Just now').toString();
    String senderId = (item['sender_id'] ?? item['sender'] ?? 'RURA').toString();
    String cost = (item['total_cost'] ?? item['amount'] ?? item['cost'] ?? '50').toString();

    var rawResponse = item['delivery_receipt'] ?? item['gateway_response'] ?? item['response'] ?? 'OK (200)';
    String prettyJson = '';
    try {
      dynamic decoded;
      if (rawResponse is String) {
        decoded = jsonDecode(rawResponse);
      } else {
        decoded = rawResponse;
      }
      var cleaned = _cleanJsonForDisplay(decoded);
      prettyJson = const JsonEncoder.withIndent('  ').convert(cleaned);
    } catch (e) {
      prettyJson = rawResponse.toString();
    }

    return Container(
      padding: EdgeInsets.fromLTRB(24, 20, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(0)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'SMS Log Details',
                  style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
                ),
                if (_loading)
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
            const SizedBox(height: 20),
            _detailRow('Recipient Phone', recipient, isMono: true),
            const Divider(height: 24),
            _detailRow('Sender ID', senderId, isMono: true),
            const Divider(height: 24),
            _detailRow('Operator / Carrier', operator.toUpperCase()),
            const Divider(height: 24),
            _detailRow('Delivery Status', status),
            const Divider(height: 24),
            _detailRow('Cost / Amount', 'RWF ${_formatNumber(cost)}', isMono: true),
            const Divider(height: 24),
            _detailRow('Timestamp', _formatDateTime(time), isMono: true),
            const Divider(height: 24),
            Text(
              'Message Content',
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: SelectableText(
                message,
                style: GoogleFonts.inter(fontSize: 13, color: const Color(0xFF0F172A)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Gateway Response / Delivery Receipt',
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade800),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SelectableText(
                  prettyJson,
                  style: GoogleFonts.jetBrainsMono(fontSize: 12, color: const Color(0xFFA5CD39)),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: Text('Close', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool isMono = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
        SelectableText(
          value,
          style: isMono
              ? GoogleFonts.jetBrainsMono(fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A))
              : GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A)),
        ),
      ],
    );
  }
}
