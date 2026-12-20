import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gen_tentra_mobile_application/Favourite/favourite_data.dart';
import 'package:intl/intl.dart';

import '../Drawer Tabs/Party/Tabs/Event Tab/reusable_functions.dart';
import '../Reusable Functions/reusable_functions.dart';
import 'ElectionPage_Data.dart';
import 'ElectionPage_Modal.dart';
import 'ElectionPage_State.dart';

class EventCalendarFilter extends StatefulWidget {
  final DateTime focusedMonth;
  final DateTime? selectedDate;
  final List<EventModel> events;
  final ValueChanged<DateTime?> onDateSelected;
  final ValueChanged<DateTime> onMonthChanged;

  const EventCalendarFilter({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.events,
    required this.onDateSelected,
    required this.onMonthChanged,
  });

  @override
  State<EventCalendarFilter> createState() => _EventCalendarFilterState();
}

class _EventCalendarFilterState extends State<EventCalendarFilter> {
  final ScrollController _dayScrollController = ScrollController();
  static const List<String> _weekdays = [
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
    'SUN',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToInitialDay(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant EventCalendarFilter oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool monthChanged =
        oldWidget.focusedMonth.year != widget.focusedMonth.year ||
        oldWidget.focusedMonth.month != widget.focusedMonth.month;
    final bool dateChanged =
        oldWidget.selectedDate?.year != widget.selectedDate?.year ||
        oldWidget.selectedDate?.month != widget.selectedDate?.month ||
        oldWidget.selectedDate?.day != widget.selectedDate?.day;
    if (monthChanged || (dateChanged && widget.selectedDate != null)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToInitialDay(animate: true);
      });
    }
  }

  @override
  void dispose() {
    _dayScrollController.dispose();
    super.dispose();
  }

  void _scrollToInitialDay({required bool animate}) {
    if (!mounted || !_dayScrollController.hasClients) return;

    final w = MediaQuery.of(context).size.width;
    final horizontalPadding = w * 0.035;
    final itemWidth = (w - horizontalPadding * 2) / 7;

    int targetDay = 1;
    final now = DateTime.now();
    if (widget.selectedDate != null &&
        widget.selectedDate!.year == widget.focusedMonth.year &&
        widget.selectedDate!.month == widget.focusedMonth.month) {
      targetDay = widget.selectedDate!.day;
    } else if (now.year == widget.focusedMonth.year &&
        now.month == widget.focusedMonth.month) {
      targetDay = now.day;
    }

    final int daysInMonth = DateUtils.getDaysInMonth(
      widget.focusedMonth.year,
      widget.focusedMonth.month,
    );

    // Center the target day among the 7 visible slots where possible.
    final int targetIndex = (targetDay - 4).clamp(0, (daysInMonth - 7).clamp(0, daysInMonth));
    final double offset = (targetIndex * itemWidth).clamp(
      0.0,
      _dayScrollController.position.maxScrollExtent,
    );

    if (animate) {
      _dayScrollController.animateTo(
        offset,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _dayScrollController.jumpTo(offset);
    }
  }

  Future<void> _openMonthYearPicker() async {
    final DateTime? picked = await showDialog<DateTime>(
      context: context,
      builder: (_) => _MonthYearPickerDialog(
        initialMonth: widget.focusedMonth,
      ),
    );

    if (picked != null && mounted) {
      widget.onMonthChanged(picked);
    }
  }

  bool _hasEventsOnDay(DateTime day) {
    for (final event in widget.events) {
      if (EventsPageState.matchesSelectedDate(event, day)) {
        return true;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    final double horizontalPadding = w * 0.035;
    final double itemWidth = (w - horizontalPadding * 2) / 7;
    final int daysInMonth = DateUtils.getDaysInMonth(
      widget.focusedMonth.year,
      widget.focusedMonth.month,
    );
    final DateTime now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: w * 0.05,
            right: w * 0.05,
            top: h * 0.018,
            bottom: h * 0.01,
          ),
          child: Row(
            children: [
              InkWell(
                onTap: _openMonthYearPicker,
                borderRadius: BorderRadius.circular(w * 0.02),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: h * 0.004,
                    horizontal: w * 0.01,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('MMM yyyy')
                            .format(widget.focusedMonth)
                            .toUpperCase(),
                        style: TextStyle(
                          fontSize: w * 0.04,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1A1A1A),
                          letterSpacing: 0.4,
                        ),
                      ),
                      SizedBox(width: w * 0.015),
                      SvgPicture.asset(FavouritePageData.downArrow,color: Color(0xFF8E8E93),height:(w * 0.025) ,)
                      // Icon(
                      //   Icons.keyboard_arrow_down_rounded,
                      //   size: (w * 0.052).clamp(18.0, 24.0),
                      //   color: const Color(0xFF8E8E93),
                      // ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              if (widget.selectedDate != null)
                InkWell(
                  onTap: () => widget.onDateSelected(null),
                  borderRadius: BorderRadius.circular(w * 0.04),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: w * 0.03,
                      vertical: h * 0.005,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFE3A31).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(w * 0.04),
                    ),
                    child: Text(
                      EventsPageData.allDates,
                      style: TextStyle(
                        fontSize: (w * 0.04),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFFE3A31),
                      ),
                    ),
                  ),
                )
              else
                InkWell(
                  onTap: () => widget.onDateSelected(DateTime.now()),
                  borderRadius: BorderRadius.circular(w * 0.04),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: w * 0.03,
                      vertical: h * 0.005,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(w * 0.04),
                    ),
                    child: Text(
                      'Today',
                      style: TextStyle(
                        fontSize: (w * 0.03).clamp(11.0, 13.0),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1A1A1A),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: (h * 0.092).clamp(66.0, 86.0),
          child: ListView.builder(
            controller: _dayScrollController,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            itemCount: daysInMonth,
            itemBuilder: (context, index) {
              final dayDate = DateTime(
                widget.focusedMonth.year,
                widget.focusedMonth.month,
                index + 1,
              );
              final bool isSelected = widget.selectedDate != null &&
                  widget.selectedDate!.year == dayDate.year &&
                  widget.selectedDate!.month == dayDate.month &&
                  widget.selectedDate!.day == dayDate.day;
              final bool isToday = now.year == dayDate.year &&
                  now.month == dayDate.month &&
                  now.day == dayDate.day;
              final bool hasEvent = _hasEventsOnDay(dayDate);

              final String weekdayLabel = _weekdays[dayDate.weekday - 1];

              return SizedBox(
                width: itemWidth,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onDateSelected(dayDate),
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: itemWidth * 0.86,
                      padding: EdgeInsets.symmetric(
                        vertical: h * 0.011,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF1C1C1E)
                            : (isToday
                                ? Colors.black.withValues(alpha: 0.04)
                                : Colors.transparent),
                        borderRadius: BorderRadius.circular(w * 0.065),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${dayDate.day}',
                            style: TextStyle(
                              fontSize: (w * 0.044).clamp(15.0, 20.0),
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? Colors.white
                                  : const Color(0xFF1A1A1A),
                              height: 1.15,
                            ),
                          ),
                          SizedBox(height: h * 0.003),
                          Text(
                            weekdayLabel,
                            style: TextStyle(
                              fontSize: (w * 0.025).clamp(9.0, 11.5),
                              fontWeight: FontWeight.w500,
                              color: isSelected
                                  ? Colors.white.withValues(alpha: 0.82)
                                  : const Color(0xFF8E8E93),
                              letterSpacing: 0.3,
                            ),
                          ),
                          SizedBox(height: h * 0.004),
                          Container(
                            width: (w * 0.011).clamp(3.5, 5.0),
                            height: (w * 0.011).clamp(3.5, 5.0),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hasEvent
                                  ? (isSelected
                                      ? Colors.white
                                      : const Color(0xFFFE3A31))
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MonthYearPickerDialog extends StatefulWidget {
  final DateTime initialMonth;

  const _MonthYearPickerDialog({required this.initialMonth});

  @override
  State<_MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<_MonthYearPickerDialog> {
  late int _selectedYear;
  late int _selectedMonth;

  static const List<String> _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialMonth.year;
    _selectedMonth = widget.initialMonth.month;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(w * 0.05),
      ),
      child: Padding(
        padding: EdgeInsets.all(w * 0.05),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () {
                    setState(() {
                      _selectedYear -= 1;
                    });
                  },
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    size: (w * 0.065).clamp(22.0, 28.0),
                    color: const Color(0xFF1A1A1A),
                  ),
                ),
                Text(
                  '$_selectedYear',
                  style: TextStyle(
                    fontSize: (w * 0.048).clamp(16.0, 20.0),
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1A1A1A),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _selectedYear += 1;
                    });
                  },
                  icon: Icon(
                    Icons.chevron_right_rounded,
                    size: (w * 0.065).clamp(22.0, 28.0),
                    color: const Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
            SizedBox(height: h * 0.012),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _months.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: w * 0.025,
                mainAxisSpacing: h * 0.01,
                childAspectRatio: 2.2,
              ),
              itemBuilder: (context, index) {
                final monthNum = index + 1;
                final isSelected = monthNum == _selectedMonth;
                return InkWell(
                  onTap: () {
                    Navigator.pop(
                      context,
                      DateTime(_selectedYear, monthNum, 1),
                    );
                  },
                  borderRadius: BorderRadius.circular(w * 0.03),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient:
                          isSelected ? GradientColors.primaryGradient : null,
                      color: isSelected
                          ? null
                          : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(w * 0.03),
                    ),
                    child: Text(
                      _months[index],
                      style: TextStyle(
                        fontSize: (w * 0.034).clamp(12.0, 15.0),
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF1A1A1A),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class EventTabStrip extends StatelessWidget {
  final List<EventsTabKind> tabs;
  final EventsTabKind selectedTab;
  final ValueChanged<EventsTabKind> onTabSelected;

  const EventTabStrip({
    super.key,
    required this.tabs,
    required this.selectedTab,
    required this.onTabSelected,
  });

  String _tabTitle(EventsTabKind tab) {
    switch (tab) {
      case EventsTabKind.all:
        return EventsPageData.allEventsTab;
      case EventsTabKind.my:
        return EventsPageData.myEventsTab;
      case EventsTabKind.past:
        return EventsPageData.pastEventsTab;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: ColorScheme.of(context).onSurface.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: w * 0.025),
        child: Row(
          children: tabs.map((tab) {
            final bool isSelected = tab == selectedTab;
            return InkWell(
              onTap: () => onTabSelected(tab),
              overlayColor: WidgetStateProperty.all(Colors.transparent),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: w * 0.035),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: h * 0.012),
                      child: Text(
                        _tabTitle(tab),
                        style: TextStyle(
                          fontSize:   w * 0.04,

                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w400,
                          letterSpacing: 0.3,
                          color: isSelected
                              ? Colors.black
                              : const Color(0xFF666666),
                        ),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: (h * 0.003).clamp(2.0, 3.5),
                      width: w * 0.12,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFFFE3A31)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(w * 0.01),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class EventPageCardItem extends StatelessWidget {
  final EventModel eventData;
  final bool canManage;
  final bool isPolitician;
  final bool isJoining;
  final VoidCallback onTap;
  final VoidCallback onShare;
  final VoidCallback onJoin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const EventPageCardItem({
    super.key,
    required this.eventData,
    required this.canManage,
    required this.isPolitician,
    required this.isJoining,
    required this.onTap,
    required this.onShare,
    required this.onJoin,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final w = size.width;
    final h = size.height;

    final bool hasBgImage =
        eventData.bgImageUrl != null && eventData.bgImageUrl!.trim().isNotEmpty;
    final String fromTimeStr =
        eventData.timeFrom == null ? '-' : eventData.timeFrom.toString();

    final Widget card = ReusableEventCard(
      eventData: eventData,
      isAdmin: canManage,
      fromTime: fromTimeStr,
      isJoining: isJoining,
      fromWhichPage: (canManage && isPolitician) ? 'Politician' : 'Party',
      isPolitician: canManage && isPolitician,
      useSoftJoinedStyle: true,
      onShare: onShare,
      onJoin: onJoin,
      onEdit: onEdit,
      onDelete: onDelete,
    );

    return InkWell(
      onTap: onTap,
      overlayColor: WidgetStateProperty.all(Colors.transparent),
      child: hasBgImage
          ? Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: w * 0.032),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(w * 0.055),
                      color: ColorScheme.of(context).surface,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: buildImageWidget(
                      eventData.bgImageUrl!,
                      width: double.infinity,
                      fit: BoxFit.fill,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    top: w * 0.55,
                    left: w * 0.015,
                    right: w * 0.015,
                    bottom: h * 0.018,
                  ),
                  child: card,
                ),
              ],
            )
          : card,
    );
  }
}
