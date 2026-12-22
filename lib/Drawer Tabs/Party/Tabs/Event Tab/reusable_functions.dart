import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import '../../../../Reusable Functions/reusable_functions.dart';
import '../../party_page_data.dart';
import '../../reusable_functions.dart';
import 'attendance_count_page.dart';
import 'event_modal.dart';
import 'package:intl/intl.dart';

import 'event_tab_bloc.dart';
import 'event_tab_event.dart';
import 'event_tab_state.dart';
String emptyMessage(int selectedTab) {
  switch (selectedTab) {
    case 0:
      return "No upcoming events for now.\nSomething exciting is coming your way. Stay tuned!";

    case 1:
      return "You haven't created any events yet";

    case 2:
      return "No private events found";

    case 3:
      return "No past events found";

    default:
      return "No events found";
  }
}

Widget buildEventTabs(
    BuildContext context,
    EventTabState state,
    ) {
  final tabs = [
    "All",
    "My Events",
    "Private Events",
    "Past Events",
  ];

  final w = MediaQuery.of(context).size.width;

  return SizedBox(
    width: double.infinity,
    height: w*0.1,
    child: ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(
        horizontal: w * 0.035,
      ),
      itemCount: tabs.length,
      itemBuilder: (context, index) {
        return ReusableFilterChip(
          title: tabs[index],
          isSelected: state.selectedTab == index,
          onTap: () {
            context.read<EventsBloc>().add(
              ChangeTabEvent(index),
            );
          },
        );
      },
    ),
  );
}



///----------Media showing

class ReusableMediaWidget<T> extends StatelessWidget {
  final List<T> media;

  /// Builds the actual image/video preview.
  final Widget Function(T item) mediaPreview;

  /// Returns true when the media is a video.
  final bool Function(T item) isVideo;

  /// Opens the full-screen viewer.
  final void Function(BuildContext context, int initialIndex)? onMediaTap;

  final double singleMediaHeight;
  /// Height for 2-media layout.
  final double twoMediaHeight;

  /// Height for 3+ media layout.
  final double threeOrMoreMediaHeight;

  /// Gap between media items.
  final double spacing;

  /// Optional border radius.
  final BorderRadius borderRadius;

  const ReusableMediaWidget({
    super.key,
    required this.media,
    required this.mediaPreview,
    required this.isVideo,
    this.onMediaTap,
    required this.singleMediaHeight,
    required this.twoMediaHeight,
    required this.threeOrMoreMediaHeight,
    required this.spacing,
    this.borderRadius = BorderRadius.zero,
  });

  @override
  Widget build(BuildContext context) {
    if (media.isEmpty) {
      return const SizedBox.shrink();
    }

    switch (media.length) {
      case 1:
        return _buildSingleMedia(context);

      case 2:
        return _buildTwoMedia(context);

      default:
        return _buildThreeOrMoreMedia(context);
    }
  }

  // ============================================================
  // 1 MEDIA
  // ============================================================

  Widget _buildSingleMedia(BuildContext context) {
    return SizedBox(
      height: singleMediaHeight,
      width: double.infinity,
      child: _mediaTile(
        context: context,
        index: 0,
      ),
    );
  }

  // ============================================================
  // 2 MEDIA
  // ============================================================

  Widget _buildTwoMedia(BuildContext context) {
    return SizedBox(
      height: twoMediaHeight,
      child: Row(
        children: [
          Expanded(
            child: _mediaTile(
              context: context,
              index: 0,
            ),
          ),

          SizedBox(width: spacing),

          Expanded(
            child: _mediaTile(
              context: context,
              index: 1,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // 3 OR MORE MEDIA
  // ============================================================

  Widget _buildThreeOrMoreMedia(BuildContext context) {
    final remaining = media.length - 3;

    return SizedBox(
      height: threeOrMoreMediaHeight,
      child: Column(
        children: [
          // ------------------------------------------------------
          // TOP LARGE MEDIA
          // ------------------------------------------------------

          Expanded(
            flex: 2,
            child: _mediaTile(
              context: context,
              index: 0,
            ),
          ),

          SizedBox(height: spacing),

          // ------------------------------------------------------
          // BOTTOM TWO MEDIA
          // ------------------------------------------------------

          Expanded(
            flex: 1,
            child: Row(
              children: [
                Expanded(
                  child: _mediaTile(
                    context: context,
                    index: 1,
                  ),
                ),

                SizedBox(width: spacing),

                Expanded(
                  child: _mediaTile(
                    context: context,
                    index: 2,
                    overlayCount: remaining > 0 ? remaining : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMMON MEDIA TILE
  // ============================================================

  Widget _mediaTile({
    required BuildContext context,
    required int index,
    int? overlayCount,
  }) {
    final w = MediaQuery.sizeOf(context).shortestSide;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onMediaTap == null
          ? null
          : () => onMediaTap!(context, index),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: mediaPreview(media[index]),
            ),

            if (overlayCount != null)
              IgnorePointer(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.55),
                  alignment: Alignment.center,
                  child: Text(
                    "+$overlayCount",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: w * .056,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

            if (isVideo(media[index]))
              Positioned(
                top: w * .025,
                right: w * .025,
                child: IgnorePointer(
                  child: Container(
                    padding: EdgeInsets.all(w * .015),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow,
                      color: Colors.white,
                      size: w * .046,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}


class ReusableMediaViewer<T> extends StatefulWidget {
  final List<T> media;
  final int initialIndex;

  /// Returns true when the media item is a video.
  final bool Function(T item) isVideo;

  /// Returns the video widget for the given media item.
  final Widget Function(T item) videoBuilder;

  /// Returns the image URL for the given media item.
  final String? Function(T item) imageUrlBuilder;
  final Map<String, File> localFiles;

  const ReusableMediaViewer({
    super.key,
    required this.media,
    required this.initialIndex,
    required this.isVideo,
    required this.videoBuilder,
    required this.imageUrlBuilder,
    this.localFiles = const {},
  });

  @override
  State<ReusableMediaViewer<T>> createState() =>
      _ReusableMediaViewerState<T>();
}

class _ReusableMediaViewerState<T>
    extends State<ReusableMediaViewer<T>> {
  late final PageController pageController;
  late int currentIndex;

  @override
  void initState() {
    super.initState();

    currentIndex = widget.initialIndex;

    pageController = PageController(
      initialPage: widget.initialIndex,
    );
  }

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,

      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,

        title: Text(
          "${currentIndex + 1} / ${widget.media.length}",
          style: const TextStyle(
            color: Colors.white,
          ),
        ),
      ),

      body: PageView.builder(
        controller: pageController,
        itemCount: widget.media.length,

        onPageChanged: (index) {
          setState(() {
            currentIndex = index;
          });
        },

        itemBuilder: (context, index) {
          final item = widget.media[index];

          // VIDEO
          if (widget.isVideo(item)) {
            return widget.videoBuilder(item);
          }

          // IMAGE
          final imageUrl = widget.imageUrlBuilder(item);
          final iconSize = MediaQuery.sizeOf(context).shortestSide * .15;

          if (imageUrl == null || imageUrl.isEmpty) {
            return Center(
              child: Icon(
                Icons.image,
                color: Colors.white,
                size: iconSize,
              ),
            );
          }

          final file = widget.localFiles[imageUrl];
          return InteractiveViewer(
            minScale: 1,
            maxScale: 4,

            child: Center(
              child: Image(
                image: file == null ? NetworkImage(imageUrl) : FileImage(file),
                fit: BoxFit.contain,

                errorBuilder: (
                    context,
                    error,
                    stackTrace,
                    ) {
                  return Icon(
                    Icons.image,
                    color: Colors.white,
                    size: iconSize,
                  );
                },

                loadingBuilder: (
                    context,
                    child,
                    loadingProgress,
                    ) {
                  if (loadingProgress == null) {
                    return child;
                  }

                  return Center(
                    child: CircularProgressIndicator(
                      strokeWidth: iconSize * .042,
                      color: const Color(0xFFFE3A31),
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
///--------------------------------




class EventDateRangeField extends StatelessWidget {
  final DateTime? fromDate;
  final DateTime? toDate;
  final ValueChanged<DateTime> onFromDateSelected;
  final ValueChanged<DateTime> onToDateSelected;

  const EventDateRangeField({
    super.key,
    required this.fromDate,
    required this.toDate,
    required this.onFromDateSelected,
    required this.onToDateSelected,
  });


  Future<void> _selectDate(
      BuildContext context, {
        required bool isFromDate,
      }) async {
    final DateTime minDate = isFromDate
        ? DateTime.now()
        : fromDate ?? DateTime.now();

    final DateTime maxDate = isFromDate
        ? (toDate != null && !toDate!.isBefore(minDate)
        ? toDate!
        : DateTime(2100))
        : DateTime(2100);

    DateTime initialDate = isFromDate
        ? fromDate ?? DateTime.now()
        : toDate ?? fromDate ?? DateTime.now();

    // Keep initial date within the allowed range.
    if (initialDate.isBefore(minDate)) {
      initialDate = minDate;
    } else if (initialDate.isAfter(maxDate)) {
      initialDate = maxDate;
    }

    FocusManager.instance.primaryFocus?.unfocus();

    DateTime tempDate = initialDate;

    final DateTime? selectedDate = await showCupertinoModalPopup<DateTime>(
      context: context,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.width*0.7,
          decoration:  BoxDecoration(
            color: ColorScheme.of(context).surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(MediaQuery.of(context).size.width*0.04),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                // Picker toolbar
                Padding(
                  padding:  EdgeInsets.symmetric(
                    horizontal: MediaQuery.of(context).size.width*0.06,
                    vertical: MediaQuery.of(context).size.width*0.01,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child:  Text(
                          'Cancel',
                          style: TextStyle(
                            color: ColorScheme.of(context).onSurface.withValues(alpha: 0.6),
                            fontSize: MediaQuery.of(context).size.width*0.05,
                          ),
                        ),
                      ),

                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          Navigator.pop(context, tempDate);
                        },
                        child:  Text(
                          'Done',
                          style: TextStyle(
                            fontSize: MediaQuery.of(context).size.width*0.05,
                            fontWeight: FontWeight.w600,
                            color: CupertinoColors.activeBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(height: MediaQuery.sizeOf(context).shortestSide * .0025),

                // iOS wheel date picker
                Expanded(
                  child: CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    initialDateTime: initialDate,
                    minimumDate: minDate,
                    maximumDate: maxDate,
                    dateOrder: DatePickerDateOrder.mdy,
                    backgroundColor: CupertinoColors.white,
                    onDateTimeChanged: (DateTime newDate) {
                      tempDate = newDate;
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selectedDate == null) return;

    if (isFromDate) {
      onFromDateSelected(selectedDate);
    } else {
      onToDateSelected(selectedDate);
    }
  }


  String _formatDate(DateTime? date) {
    if (date == null) return 'Select date';
    return DateFormat('dd MMM yyyy').format(date);
  }

  Widget _dateField({
    required BuildContext context,
    required String label,
    required String subtitle,
    required DateTime? date,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final bool isSelected = date != null;
    final w = MediaQuery.sizeOf(context).shortestSide;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(w * .036),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: w * .03,
            vertical: w * .038,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest
                .withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(w * .036),
            border: Border.all(
              color:  ColorScheme.of(context).onSurface.withValues(alpha: 0.3)
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: w * .044,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  SizedBox(width: w * .015),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: w * .0013,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
               SizedBox(height:w*0.02),
              Text(
                _formatDate(date),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? Theme.of(context).colorScheme.onSurface
                      : Theme.of(context).hintColor,
                ),
              ),
               SizedBox(height: w*0.02),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: w*0.035,fontWeight: FontWeight.w600,
                )
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).shortestSide;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Event Date',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: w * .013),
            const Text(
              '*',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
         SizedBox(height: w*0.02),
        Row(
          children: [
            _dateField(
              context: context,
              label: 'FROM DATE',
              subtitle: 'Start date',
              date: fromDate,
              icon: Icons.calendar_month_rounded,
              onTap: () => _selectDate(
                context,
                isFromDate: true,
              ),
            ),
            SizedBox(width: w * .025),
            _dateField(
              context: context,
              label: 'TO DATE',
              subtitle: 'End date',
              date: toDate,
              icon: Icons.event_available_rounded,
              onTap: () => _selectDate(
                context,
                isFromDate: false,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
///------------------------------------------------------------------

class EventTimeRangeField extends StatelessWidget {
  final TimeOfDay? fromTime;
  final TimeOfDay? toTime;

  final ValueChanged<TimeOfDay> onFromTimeSelected;
  final ValueChanged<TimeOfDay> onToTimeSelected;

  const EventTimeRangeField({
    super.key,
    required this.fromTime,
    required this.toTime,
    required this.onFromTimeSelected,
    required this.onToTimeSelected,
  });


  Future<void> _selectTime(
      BuildContext context, {
        required bool isFromTime,
      }) async {
    FocusManager.instance.primaryFocus?.unfocus();

    final TimeOfDay initialTime = isFromTime
        ? fromTime ?? TimeOfDay.now()
        : toTime ?? fromTime ?? TimeOfDay.now();

    int selectedHour = initialTime.hourOfPeriod == 0
        ? 12
        : initialTime.hourOfPeriod;

    int selectedMinute = initialTime.minute;

    bool isPM = initialTime.period == DayPeriod.pm;

    final TimeOfDay? selectedTime =
    await showCupertinoModalPopup<TimeOfDay>(
      context: context,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.width*0.7,
          decoration:  BoxDecoration(
            color: ColorScheme.of(context).surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(MediaQuery.of(context).size.width*0.04),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                // Header
                Padding(
                  padding:  EdgeInsets.symmetric(
                    horizontal: MediaQuery.of(context).size.width*0.06,
                    vertical: MediaQuery.of(context).size.width*0.01,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child:  Text(
                          'Cancel',
                          style: TextStyle(
                            color: ColorScheme.of(context).onSurface.withValues(alpha: 0.6),
                            fontSize: MediaQuery.of(context).size.width*0.05,
                          ),
                        ),
                      ),

                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          int hour = selectedHour % 12;

                          if (isPM) {
                            hour += 12;
                          }

                          Navigator.pop(
                            context,
                            TimeOfDay(
                              hour: hour,
                              minute: selectedMinute,
                            ),
                          );
                        },
                        child:  Text(
                          'Done',
                          style: TextStyle(
                            fontSize: MediaQuery.of(context).size.width*0.05,
                            fontWeight: FontWeight.w600,
                            color: CupertinoColors.activeBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Divider(height: MediaQuery.sizeOf(context).shortestSide * .0025),

                // Cupertino wheel picker
                Expanded(
                  child: Row(
                    children: [
                      // Hour
                      Expanded(
                        child: CupertinoPicker(
                          scrollController:
                          FixedExtentScrollController(
                            initialItem: selectedHour - 1,
                          ),
                          itemExtent: MediaQuery.sizeOf(context).shortestSide * .108,
                          onSelectedItemChanged: (index) {
                            selectedHour = index + 1;
                          },
                          children: List.generate(
                            12,
                                (index) => Center(
                              child: Text(
                                '${index + 1}',
                                style:  TextStyle(
                                  fontSize:   MediaQuery.of(context).size.width*0.06,
                                  color: ColorScheme.of(context).onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Minute
                      Expanded(
                        child: CupertinoPicker(
                          scrollController:
                          FixedExtentScrollController(
                            initialItem: selectedMinute,
                          ),
                          itemExtent: MediaQuery.sizeOf(context).shortestSide * .108,
                          onSelectedItemChanged: (index) {
                            selectedMinute = index;
                          },
                          children: List.generate(
                            60,
                                (index) => Center(
                              child: Text(
                                index.toString().padLeft(2, '0'),
                                style:  TextStyle(
                                  fontSize: MediaQuery.of(context).size.width*0.06,
                                  color: ColorScheme.of(context).onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // AM / PM
                      Expanded(
                        child: CupertinoPicker(
                          scrollController:
                          FixedExtentScrollController(
                            initialItem: isPM ? 1 : 0,
                          ),
                          itemExtent: MediaQuery.sizeOf(context).shortestSide * .108,
                          onSelectedItemChanged: (index) {
                            isPM = index == 1;
                          },
                          children:  [
                            Center(
                              child: Text(
                                'AM',
                                style: TextStyle(
                                  fontSize:  MediaQuery.of(context).size.width*0.05,
                                  color: ColorScheme.of(context).onSurface,
                                ),
                              ),
                            ),
                            Center(
                              child: Text(
                                'PM',
                                style: TextStyle(
                                  fontSize: MediaQuery.of(context).size.width*0.05,
                                  color: ColorScheme.of(context).onSurface,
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
            ),
          ),
        );
      },
    );

    if (selectedTime == null) return;

    if (isFromTime) {
      onFromTimeSelected(selectedTime);
    } else {
      onToTimeSelected(selectedTime);
    }
  }


  Widget _timeField({
    required BuildContext context,
    required String label,
    required String subtitle,
    required TimeOfDay? time,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final bool isSelected = time != null;
    final w = MediaQuery.sizeOf(context).shortestSide;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(w * .036),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: w * .03,
            vertical: w * .038,
          ),
          decoration: BoxDecoration(
            color: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(w * .036),
            border: Border.all(
              color: ColorScheme.of(context).onSurface.withValues(alpha: 0.3)
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: w * .044,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  SizedBox(width: w * .015),
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: w * .0013,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
               SizedBox(height: w*0.02),
              Text(
                time?.format(context) ?? 'Select time',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isSelected
                      ? Theme.of(context).colorScheme.onSurface
                      : Theme.of(context).hintColor,
                ),
              ),
              SizedBox(height: w * .01),
              Text(
                subtitle,
                  style: TextStyle(
                    fontSize: w*0.035,fontWeight: FontWeight.w600,
                  )
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).shortestSide;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Event Time',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: w * .013),
            const Text(
              '*',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        SizedBox(height: w * .025),
        Row(
          children: [
            _timeField(
              context: context,
              label: 'FROM TIME',
              subtitle: 'Start time',
              time: fromTime,
              icon: Icons.access_time_rounded,
              onTap: () => _selectTime(
                context,
                isFromTime: true,
              ),
            ),
            SizedBox(width: w * .025),
            _timeField(
              context: context,
              label: 'TO TIME',
              subtitle: 'End time',
              time: toTime,
              icon: Icons.timer_outlined,
              onTap: () => _selectTime(
                context,
                isFromTime: false,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
///-------------------------------------------------------
class TimeOfDayRange {
  final TimeOfDay start;
  final TimeOfDay end;

  const TimeOfDayRange({
    required this.start,
    required this.end,
  });
}

//-------------- Radio buttons
Widget radioButtons(
    String name,
    bool value,
    bool? selectedValue,
    double screenHeight,
    ValueChanged<bool?> onChanged,
    ) {
  final bool isSelected = selectedValue == value;

  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Radio<bool>(
        value: value,
        groupValue: selectedValue,
        fillColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFFFF2164);
          }
          return Colors.grey;
        }),
        onChanged: onChanged,
      ),

      Text(
        name,
        style: TextStyle(
          fontSize: screenHeight * 0.02,
          fontWeight: isSelected
              ? FontWeight.bold
              : FontWeight.w400,
        ),
      ),
    ],
  );
}
///-------------Image adder
class ReusableImagePicker extends StatelessWidget {
  final List<File> mediaFiles;
  final VoidCallback onAddMedia;
  final ValueChanged<int> onRemoveMedia;
  final String title;
  final double height;

  const ReusableImagePicker({
    super.key,
    required this.mediaFiles,
    required this.onAddMedia,
    required this.onRemoveMedia,
    this.title = "Add Media",
    required this.height,
  });

  bool _isVideo(File file) {
    final extension = file.path.split('.').last.toLowerCase();

    return [
      'mp4',
      'mov',
      'avi',
      'mkv',
      'webm',
    ].contains(extension);
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).shortestSide;
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        minHeight: height,
      ),
      padding: EdgeInsets.all(w * .025),
      decoration: BoxDecoration(
        border: Border.all(
          color: const Color(0xFFBFC1CC),
          width: w * .0025,
        ),
        borderRadius: BorderRadius.circular(w * .005),
      ),
      child: mediaFiles.isEmpty
          ? Center(child: _buildAddButton(context))
          : _buildMediaGrid(context),
    );
  }

  Widget _buildMediaGrid(BuildContext context) {
    final gap = MediaQuery.sizeOf(context).shortestSide * .025;
    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: [
        ...List.generate(
          mediaFiles.length,
              (index) {
            return _buildMediaItem(
              context,
              mediaFiles[index],
              index,
            );
          },
        ),

        // Add Media button
        _buildAddButton(context),
      ],
    );
  }

  Widget _buildMediaItem(
      BuildContext context,
      File file,
      int index,
      ) {
    final bool isVideo = _isVideo(file);
    final w = MediaQuery.sizeOf(context).shortestSide;
    final side = w * .218;

    return SizedBox(
      width: side,
      height: side,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(w * .02),
            child: Container(
              width: side,
              height: side,
              color: const Color(0xFFF0F0F0),
              child: isVideo
                  ? Center(
                child: Icon(
                  Icons.play_circle_outline,
                  size: side * .45,
                  color: const Color(0xFFFF2164),
                ),
              )
                  : Image.file(
                file,
                width: side,
                height: side,
                fit: BoxFit.cover,
              ),
            ),
          ),

          // Delete button
          Positioned(
            top: side * .05,
            right: side * .05,
            child: InkWell(
              onTap: () {
                onRemoveMedia(index);
              },
              child: Container(
                width: side * .26,
                height: side * .26,
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close,
                  size: side * .165,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          // Video label
          if (isVideo)
            Positioned(
              left: side * .06,
              bottom: side * .06,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: side * .06,
                  vertical: side * .024,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(side * .05),
                ),
                child: Text(
                  "VIDEO",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: side * .095,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAddButton(BuildContext context) {
    final w = MediaQuery.sizeOf(context).shortestSide;
    return InkWell(
      onTap: onAddMedia,
      borderRadius: BorderRadius.circular(w * .02),
      child: Container(
        width: w * .35,
        constraints: BoxConstraints(minHeight: w * .11),
        decoration: BoxDecoration(
          color: const Color(0xFF000000).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(w * .05),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(PartyPageData.addImageIcon, width: w * .055),
            SizedBox(width: w * .02),
            Flexible(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: w * .035,
                  fontWeight: FontWeight.w400,
                  color: Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;

  DashedBorderPainter({
    required this.color,
    this.strokeWidth = 1,
    this.dashWidth = 5,
    this.dashSpace = 4,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path();

    // Top
    double x = 0;
    while (x < size.width) {
      path.moveTo(x, 0);
      path.lineTo(
        (x + dashWidth).clamp(0, size.width),
        0,
      );
      x += dashWidth + dashSpace;
    }

    // Bottom
    x = 0;
    while (x < size.width) {
      path.moveTo(x, size.height);
      path.lineTo(
        (x + dashWidth).clamp(0, size.width),
        size.height,
      );
      x += dashWidth + dashSpace;
    }

    // Left
    double y = 0;
    while (y < size.height) {
      path.moveTo(0, y);
      path.lineTo(
        0,
        (y + dashWidth).clamp(0, size.height),
      );
      y += dashWidth + dashSpace;
    }

    // Right
    y = 0;
    while (y < size.height) {
      path.moveTo(size.width, y);
      path.lineTo(
        size.width,
        (y + dashWidth).clamp(0, size.height),
      );
      y += dashWidth + dashSpace;
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
///---------------------------------Attendence
class EventAttendeesPreview extends StatelessWidget {
  final List<AttendeePreview>? attendees;
  final int attendeeCount;
  final double size;

  const EventAttendeesPreview({
    super.key,
    required this.attendees,
    required this.attendeeCount,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final List<AttendeePreview> preview =
        (attendees ?? []).take(4).toList();
    final int effectiveCount =
        attendeeCount > preview.length ? attendeeCount : preview.length;

    if (effectiveCount <= 0) {
      return const SizedBox.shrink();
    }

    final int visibleCount = effectiveCount < 4 ? effectiveCount : 4;
    final double overlapStep = size * 0.62;
    final double stackWidth = (visibleCount - 1) * overlapStep + size;

    return SizedBox(
      height: size,
      width: stackWidth,
      child: Stack(
        children: [
          for (int index = 0; index < visibleCount; index++)
            Positioned(
              left: index * overlapStep,
              child: Container(
                width: size,
                height: size,
                padding: EdgeInsets.all(size * .04),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: _buildAvatarContent(
                    index < preview.length
                        ? (preview[index].user?.imageUrl ?? "")
                        : "",
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAvatarContent(String rawPath) {
    final String path = rawPath.trim();
    if (path.isEmpty) {
      return _personPlaceholder();
    }

    final bool isNetwork = path.startsWith('http://') ||
        path.startsWith('https://') ||
        path.startsWith('/') ||
        path.startsWith('api/') ||
        path.startsWith('uploads/') ||
        path.startsWith('media/') ||
        path.startsWith('images/');

    if (!isNetwork) {
      return Image.file(
        File(path),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _personPlaceholder(),
      );
    }

    String imageUrl = path;
    if (!imageUrl.startsWith('http://') && !imageUrl.startsWith('https://')) {
      imageUrl = imageUrl.startsWith('/') ? '$api$imageUrl' : '$api/$imageUrl';
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: size,
      height: size,
      fit: BoxFit.cover,
      placeholder: (_, _) => _personPlaceholder(),
      errorWidget: (_, _, _) => _personPlaceholder(),
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
    );
  }

  Widget _personPlaceholder() {
    return Container(
      width: size,
      height: size,
      color: const Color(0xFFEAECEF),
      alignment: Alignment.center,
      child: Icon(
        Icons.person,
        size: (size * 0.56).clamp(16.0, 26.0),
        color: Colors.grey.shade600,
      ),
    );
  }
}
//---------------------------
String dateFormating(String date) {
  DateTime parsedDate = DateTime.parse(date);

  String formattedDate = DateFormat('dd MMM yyyy').format(parsedDate);

  return formattedDate;
}
String timingConversionAccordingToPMAM(String fromTime) {
  final trimmed = fromTime.trim();
  if (trimmed.isEmpty || trimmed == 'null' || trimmed == '-') {
    return '-';
  }

  final match = RegExp(r'TimeOfDay\((\d{1,2}):(\d{2})\)').firstMatch(trimmed);

  if (match == null) return trimmed;

  int hour = int.parse(match.group(1)!);
  final int minute = int.parse(match.group(2)!);

  final String period = hour >= 12 ? 'PM' : 'AM';

  hour = hour % 12;
  if (hour == 0) {
    hour = 12;
  }

  return '$hour:${minute.toString().padLeft(2, '0')} $period';
}

class ReusableEventCard extends StatelessWidget {
  final EventModel eventData;
  final bool showPoster;

  final bool isAdmin;
  final String fromTime;

  final bool isJoining;

  final VoidCallback? onShare;
  final VoidCallback? onJoin;

  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final String fromWhichPage;
  final bool isPolitician;
  final bool useSoftJoinedStyle;
  final EdgeInsetsGeometry? margin;
  final double? attendeeAvatarSize;
  const ReusableEventCard({
    super.key,
    required this.eventData,
    this.showPoster = false,
    required this.isAdmin,
    required this.fromTime,
    required this.isJoining,

    this.onShare,
    this.onJoin,
    this.onEdit,
    this.onDelete,
    required this.fromWhichPage,
    required this.isPolitician,
    this.useSoftJoinedStyle = false,
    this.margin,
    this.attendeeAvatarSize,
  });
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    final w = size.width;
    final h = size.height;

    final String addrText = (eventData.address?.addressText ?? "").trim();
    final int rawCount = eventData.attendeeCount ?? 0;
    final int previewLength = eventData.attendeesPreview?.length ?? 0;
    final attendeeCount = math.max(rawCount, previewLength);
    final posterUrl = showPoster ? eventData.bgImageUrl?.trim() : null;
    final hasPoster = posterUrl != null && posterUrl.isNotEmpty;
    final avatarSize = attendeeAvatarSize ?? (w * 0.095).clamp(32.0, 40.0);
    final joinHeight = (h * 0.044).clamp(34.0, 42.0);
    final titleSize = (w * 0.04).clamp(14.5, 17.0);
    final detailSize = (w * 0.036).clamp(12.5, 15.0);
    const titleLines = 3;
    const addressLines = 2;
    const titleHeight = 1.22;
    const detailHeight = 1.4;
    final scaler = MediaQuery.textScalerOf(context);
    // Reserve the full line counts on posters, even for short or missing text.
    final titleLine = (scaler.scale(titleSize) * titleHeight).ceilToDouble();
    final detailLine = (scaler.scale(detailSize) * detailHeight).ceilToDouble();
    final authorSize = (w * 0.12).clamp(42.0, 52.0);
    final detailStyle = TextStyle(
      fontSize: detailSize,
      height: hasPoster ? detailHeight : null,
      fontWeight: FontWeight.w400,
      color: ColorScheme.of(context).secondary,
    );
    final iconFilter = ColorFilter.mode(
      ColorScheme.of(context).secondary.withValues(alpha: 0.55),
      BlendMode.srcIn,
    );

    final card = Card(
      shadowColor: Colors.black.withValues(alpha: 0.16),
      key: ValueKey(eventData.id),
      margin: hasPoster
          ? EdgeInsets.zero
          : margin ?? EdgeInsets.symmetric(horizontal: w * .03),
      color: ColorScheme.of(context).surface,
      elevation: w * .02,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(w * .05),
        side: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: w * 0.038),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: hasPoster
                  ? math.max(authorSize, titleLine * titleLines)
                  : null,
              margin: EdgeInsets.fromLTRB(w * 0.042, w * 0.038, w * 0.042, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: authorSize / 2,
                    backgroundColor: Colors.white,
                    child: ClipOval(
                      child: buildImageWidget(
                        eventData.author?.photoUrl ?? "",
                        width: authorSize,
                        height: authorSize,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  SizedBox(width: w * 0.032),
                  Expanded(
                    child: Text(
                      eventData.title,
                      maxLines: titleLines,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        height: titleHeight,
                        fontWeight: FontWeight.w700,
                        fontSize: titleSize,
                        color: ColorScheme.of(context).onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ======================================
            // DATE + TIME
            // ======================================
            Container(
              height: hasPoster ? detailLine : null,
              margin: EdgeInsets.only(
                top: h * 0.014,
                left: w * 0.055,
                right: w * 0.042,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    SvgPicture.asset(
                      PartyPageData.calenderIcon,
                      colorFilter: iconFilter,
                      width: (w * 0.04).clamp(14.0, 17.0),
                    ),
                    SizedBox(width: w * 0.022),
                    Text(
                      eventData.eventFrom != null
                          ? dateFormating(
                              eventData.eventFrom.toString().substring(0, 10),
                            )
                          : "-",
                      style: detailStyle,
                    ),
                    SizedBox(width: w * 0.065),
                    SvgPicture.asset(
                      PartyPageData.clock,
                      colorFilter: iconFilter,
                      width: (w * 0.04).clamp(14.0, 17.0),
                    ),
                    SizedBox(width: w * 0.022),
                    Text(
                      timingConversionAccordingToPMAM(fromTime),
                      style: detailStyle,
                    ),
                  ],
                ),
              ),
            ),

            // ======================================
            // LOCATION
            // ======================================
            Container(
              height: hasPoster ? detailLine * addressLines : null,
              margin: EdgeInsets.only(
                top: h * 0.011,
                left: w * 0.055,
                right: w * 0.042,
              ),
              child: InkWell(
                onTap: () => _openLocation(context),
                child: Row(
                  children: [
                    SvgPicture.asset(
                      PartyPageData.addressIcon,
                      colorFilter: iconFilter,
                      width: (w * 0.038).clamp(13.0, 16.0),
                    ),
                    SizedBox(width: w * 0.024),
                    Expanded(
                      child: Text(
                        addrText.isEmpty ? "-" : addrText,
                        maxLines: addressLines,
                        overflow: TextOverflow.ellipsis,
                        style: detailStyle,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ======================================
            // ATTENDEES + SHARE + JOIN
            // ======================================
            Container(
              height: hasPoster ? math.max(joinHeight, avatarSize) : null,
              margin: EdgeInsets.only(left: w * 0.042, top: h * 0.015),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (attendeeCount > 0) ...[
                    GestureDetector(
                      onTap: () {
                        if (eventData.id == null) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                AttendanceCountPage(eventId: eventData.id!),
                          ),
                        );
                      },
                      child: EventAttendeesPreview(
                        attendees: eventData.attendeesPreview,
                        attendeeCount: attendeeCount,
                        size: avatarSize,
                      ),
                    ),
                    SizedBox(width: w * 0.03),
                  ],

                  // SHARE
                  InkWell(
                    onTap: onShare,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: w * 0.012,
                        vertical: h * 0.005,
                      ),
                      child: SvgPicture.asset(
                        PartyPageData.shareEvent,
                        width: (w * 0.052).clamp(18.0, 22.0),
                        height: (w * 0.052).clamp(18.0, 22.0),
                      ),
                    ),
                  ),

                  const Spacer(),

                  if (isAdmin ||
                      (isPolitician == true &&
                          fromWhichPage == "Politician")) ...[
                    InkWell(
                      overlayColor: WidgetStateProperty.all(Colors.transparent),
                      onTap: () {
                        _showAdminMenu(context);
                      },
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: w * 0.02,
                          vertical: h * 0.005,
                        ),
                        child: SvgPicture.asset(
                          PartyPageData.threeDots,
                          width: (w * 0.045).clamp(16.0, 20.0),
                        ),
                      ),
                    ),
                    SizedBox(width: w * 0.015),
                  ],

                  // JOIN
                  if (eventData.displayJoinButton == true)
                    _buildJoinButton(context, w, h, joinHeight),
                ],
              ),
            ),
            if (!hasPoster && eventData.displayJoinButton == false)
              SizedBox(height: w * 0.009),
          ],
        ),
      ),
    );

    if (!hasPoster) return card;

    final inset = w * 0.04;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: w * 0.032),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(w * 0.055),
              child: buildImageWidget(posterUrl, fit: BoxFit.cover),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(inset, w * 0.55, inset, inset),
            child: card,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CHECK EVENT ENDED
  // ============================================================

  bool _hasEventEnded(EventModel event) {
    DateTime? endDateTime;
    if (event.eventTo != null) {
      final t = event.timeTo ?? const TimeOfDay(hour: 23, minute: 59);
      endDateTime = DateTime(
        event.eventTo!.year,
        event.eventTo!.month,
        event.eventTo!.day,
        t.hour,
        t.minute,
      );
    } else if (event.eventFrom != null) {
      final t = event.timeTo ?? event.timeFrom ?? const TimeOfDay(hour: 23, minute: 59);
      endDateTime = DateTime(
        event.eventFrom!.year,
        event.eventFrom!.month,
        event.eventFrom!.day,
        t.hour,
        t.minute,
      );
    }

    if (endDateTime == null) return false;

    return DateTime.now().isAfter(endDateTime) ||
        DateTime.now().isAtSameMomentAs(endDateTime);
  }

  // ============================================================
  // JOIN BUTTON
  // ============================================================

  Widget _buildJoinButton(
    BuildContext context,
    double w,
    double h,
    double joinHeight,
  ) {
    final bool hasEnded = _hasEventEnded(eventData);
    final isJoined = eventData.isRequestorAttending == true;
    final bool showSoftJoined = useSoftJoinedStyle && isJoined && !hasEnded;

    return InkWell(
      onTap: (isJoining || hasEnded) ? null : onJoin,
      overlayColor: WidgetStateProperty.all(Colors.transparent),
      child: Container(
        height: joinHeight,
        width: (w * 0.24).clamp(84.0, 108.0),

        decoration: BoxDecoration(
          gradient: showSoftJoined ? null : GradientColors.primaryGradient,
          color: showSoftJoined
              ? const Color(0xFFFE3A31).withValues(alpha: 0.12)
              : null,

          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(w * 0.08),
            bottomLeft: Radius.circular(w * 0.08),
          ),
        ),

        child: Center(
          child: isJoining
              ? SizedBox(
            height: h * 0.025,
            width: h * 0.025,

            child: CircularProgressIndicator(
              strokeWidth: w * .0064,
              color: showSoftJoined ? const Color(0xFFFE3A31) : Colors.white,
            ),
          )

              : FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: w * 0.015),
              child: Text(
                hasEnded
                    ? "ENDED"
                    : (isJoined ? "JOINED" : "JOIN"),

                textAlign: TextAlign.center,

                style: TextStyle(
                  color: showSoftJoined
                      ? const Color(0xFFFE3A31)
                      : ColorScheme.of(context).surface,

                  fontWeight: FontWeight.w700,
                  fontSize: w * 0.035,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // LOCATION
  // ============================================================

  Future<void> _openLocation(
      BuildContext context,
      ) async {
    final link =
        eventData.address?.addressLink ?? "";

    if (link.isEmpty) {
      return;
    }

    final url = Uri.parse(link);

    if (await canLaunchUrl(url)) {
      await launchUrl(
        url,
        mode: LaunchMode.externalApplication,
      );
    } else {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open the map.',
          ),
        ),
      );
    }
  }

  // ============================================================
  // ADMIN MENU
  // ============================================================

  void _showAdminMenu(
      BuildContext context,
      ) {
    showGeneralDialog(
      context: context,

      barrierDismissible: true,

      barrierLabel: 'Close',

      barrierColor:
      Colors.black.withValues(alpha: 0.4),

      pageBuilder: (
          context,
          animation,
          secondaryAnimation,
          ) {
        return Stack(
          children: [
            Positioned(
              bottom:
              MediaQuery.of(context).size.height *
                  0.03 +
                  MediaQuery.of(context).size.width *
                      0.2 +
                  70,

              left: 0,
              right: 0,

              child: Center(
                child: VerticalActionMenu(
                  height:
                  MediaQuery.of(context).size.height *
                      0.35,

                  items: [
                    ActionMenuItem(
                      imageIcon:
                      PartyPageData.editIcon,

                      title:
                      PartyPageData.edit,

                      onTap: () {
                        Navigator.of(context).pop();

                        onEdit?.call();
                      },
                    ),

                    ActionMenuItem(
                      imageIcon:
                      PartyPageData.share,

                      title: "Share",

                      onTap: () {
                        Navigator.of(context).pop();

                        onShare?.call();
                      },
                    ),

                    ActionMenuItem(
                      imageIcon:
                      PartyPageData.deleteIcon,

                      title: "Delete",

                      onTap: () {
                        Navigator.of(context).pop();

                        onDelete?.call();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },

      transitionDuration:
      const Duration(milliseconds: 650),

      transitionBuilder: (
          context,
          animation,
          secondaryAnimation,
          child,
          ) {
        return SlideTransition(
          position:
          Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(
              parent: animation,
              curve:
              Curves.easeInOutCubic,
            ),
          ),

          child: child,
        );
      },
    );
  }
}

///---------------------------Timing conversation

String timingConversion(String fromDate) {
  final trimmed = fromDate.trim();
  if (trimmed.isEmpty || trimmed == 'null' || trimmed == '-') {
    return '-';
  }

  final match = RegExp(r'TimeOfDay\((\d{1,2}):(\d{2})\)').firstMatch(trimmed);
  if (match == null) {
    return trimmed;
  }

  int firstTwoInNumbers = int.parse(match.group(1)!);
  final String lastTwo = match.group(2)!;

  String finalTime = "";

  if (firstTwoInNumbers > 12) {
    firstTwoInNumbers = firstTwoInNumbers - 12;

    finalTime = "${firstTwoInNumbers.toString()}:$lastTwo PM";
  } else if (firstTwoInNumbers == 12) {
    finalTime = "12:$lastTwo PM";
  } else if (firstTwoInNumbers == 0) {
    finalTime = "12:$lastTwo AM";
  } else {
    finalTime = "${firstTwoInNumbers.toString()}:$lastTwo AM";
  }

  return finalTime;
}


///------------------------------------
/// EXISTING EVENT MEDIA GRID
///------------------------------------
class ExistingEventMediaGrid extends StatelessWidget {
  final List<MediaModel> media;
  final void Function(int index) onRemove;

  const ExistingEventMediaGrid({
    super.key,
    required this.media,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    if (media.isEmpty) {
      return const SizedBox.shrink();
    }

    final w = MediaQuery.sizeOf(context).shortestSide;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: media.length,
      gridDelegate:
      SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: w * .02,
        mainAxisSpacing: w * .02,
      ),
      itemBuilder: (context, index) {
        final item = media[index];

        final bool isVideo =
            item.mediaType?.toUpperCase() == 'VIDEO';

        return Stack(
          fit: StackFit.expand,
          children: [
            ///--------------------------------
            /// MEDIA
            ///--------------------------------
            ClipRRect(
              borderRadius: BorderRadius.circular(w * .03),
              child: isVideo
                  ? _ExistingVideoPreview(
                videoUrl: item.url ?? '',
              )
                  : buildImageWidget(
                item.url ?? '',
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
              ),
            ),

            ///--------------------------------
            /// VIDEO PLAY ICON
            ///--------------------------------
            if (isVideo)
              Center(
                child: Container(
                  padding: EdgeInsets.all(w * .018),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.play_arrow,
                    color: Colors.white,
                    size: w * .061,
                  ),
                ),
              ),

            ///--------------------------------
            /// REMOVE BUTTON
            ///--------------------------------
            Positioned(
              top: w * .013,
              right: w * .013,
              child: InkWell(
                onTap: () {
                  onRemove(index);
                },
                child: Container(
                  padding: EdgeInsets.all(w * .01),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: Colors.white,
                    size: w * .041,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

///------------------------------------
/// EXISTING VIDEO PREVIEW
///------------------------------------
class _ExistingVideoPreview extends StatefulWidget {
  final String videoUrl;

  const _ExistingVideoPreview({
    required this.videoUrl,
  });

  @override
  State<_ExistingVideoPreview> createState() =>
      _ExistingVideoPreviewState();
}

class _ExistingVideoPreviewState
    extends State<_ExistingVideoPreview> {
  late VideoPlayerController _controller;

  bool _isInitialized = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();

    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.videoUrl),
    );

    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      await _controller.initialize();

      if (!mounted) return;

      setState(() {
        _isInitialized = true;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _hasError = true;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).shortestSide;
    ///--------------------------------
    /// VIDEO FAILED
    ///--------------------------------
    if (_hasError) {
      return Container(
        color: Colors.black12,
        child: Center(
          child: Icon(
            Icons.video_library_outlined,
            color: Colors.grey,
            size: w * .077,
          ),
        ),
      );
    }

    ///--------------------------------
    /// VIDEO LOADING
    ///--------------------------------
    if (!_isInitialized) {
      return Container(
        color: Colors.black12,
        child: Center(
          child: SizedBox(
            width: w * .056,
            height: w * .056,
            child: CircularProgressIndicator(
              strokeWidth: w * .0064,
              color: const Color(0xFFFE3A31),
            ),
          ),
        ),
      );
    }

    ///--------------------------------
    /// VIDEO
    ///--------------------------------
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: _controller.value.size.width,
          height: _controller.value.size.height,
          child: VideoPlayer(_controller),
        ),
      ),
    );
  }
}
