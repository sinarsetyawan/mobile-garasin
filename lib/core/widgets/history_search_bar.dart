import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/formatters.dart';

/// Search box (debounced) + date-range picker used by the service/sales
/// history screens to filter their list server-side.
class HistorySearchBar extends StatefulWidget {
  const HistorySearchBar({
    super.key,
    required this.hintText,
    required this.onQueryChanged,
    required this.range,
    required this.onRangeChanged,
  });

  final String hintText;
  final ValueChanged<String> onQueryChanged;
  final DateTimeRange? range;
  final ValueChanged<DateTimeRange?> onRangeChanged;

  @override
  State<HistorySearchBar> createState() => _HistorySearchBarState();
}

class _HistorySearchBarState extends State<HistorySearchBar> {
  final _controller = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      widget.onQueryChanged(value.trim());
    });
  }

  void _clear() {
    _controller.clear();
    _debounce?.cancel();
    setState(() {});
    widget.onQueryChanged('');
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: widget.range,
      helpText: 'Pilih Rentang Tanggal',
    );
    if (picked != null) widget.onRangeChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  onChanged: _onChanged,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    hintStyle: const TextStyle(fontSize: 13.5),
                    prefixIcon: const Icon(Icons.search,
                        size: 20, color: AppColors.textSecondary),
                    suffixIcon: _controller.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: _clear,
                          )
                        : null,
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: widget.range != null
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _pickRange,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(Icons.date_range_outlined,
                        size: 20,
                        color: widget.range != null
                            ? AppColors.primary
                            : AppColors.textSecondary),
                  ),
                ),
              ),
            ],
          ),
          if (widget.range != null) ...[
            const SizedBox(height: 8),
            InputChip(
              label: Text(
                  '${Formatters.date(widget.range!.start)} - ${Formatters.date(widget.range!.end)}',
                  style: const TextStyle(fontSize: 12)),
              onDeleted: () => widget.onRangeChanged(null),
              backgroundColor: AppColors.primary.withValues(alpha: 0.08),
              deleteIconColor: AppColors.primary,
              side: BorderSide.none,
            ),
          ],
        ],
      ),
    );
  }
}
