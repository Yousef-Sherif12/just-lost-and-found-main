import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:just_lost_and_found/helpers/explore_options.dart';
import 'package:just_lost_and_found/services/meetup_service.dart';
import 'package:just_lost_and_found/services/theme_manager.dart';

class ScheduleMeetupSheet extends StatefulWidget {
  final String currentUserId;
  final String receiverId;
  final String receiverName;
  final Map<String, dynamic>? linkedPost;
  final MeetupService meetupService;

  const ScheduleMeetupSheet({
    super.key,
    required this.currentUserId,
    required this.receiverId,
    required this.receiverName,
    required this.linkedPost,
    required this.meetupService,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String currentUserId,
    required String receiverId,
    required String receiverName,
    required Map<String, dynamic>? linkedPost,
    required MeetupService meetupService,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ScheduleMeetupSheet(
        currentUserId: currentUserId,
        receiverId: receiverId,
        receiverName: receiverName,
        linkedPost: linkedPost,
        meetupService: meetupService,
      ),
    );
  }

  @override
  State<ScheduleMeetupSheet> createState() => _ScheduleMeetupSheetState();
}

class _ScheduleMeetupSheetState extends State<ScheduleMeetupSheet> {
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late String _selectedLocation;
  late String _selectedHelperId;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final initial = DateTime.now().add(const Duration(minutes: 15));
    _selectedDate = DateTime(initial.year, initial.month, initial.day);
    _selectedTime = TimeOfDay.fromDateTime(initial);

    _selectedLocation = LocationData.locations.first;
    final rawLoc = widget.linkedPost?['location'];
    if (rawLoc is List && rawLoc.isNotEmpty) {
      final firstLoc = rawLoc.first.toString();
      if (LocationData.locations.contains(firstLoc)) {
        _selectedLocation = firstLoc;
      }
    } else if (rawLoc is String && LocationData.locations.contains(rawLoc)) {
      _selectedLocation = rawLoc;
    }

    _selectedHelperId =
        MeetupService.inferHelperId(
          currentUserId: widget.currentUserId,
          otherUserId: widget.receiverId,
          postData: widget.linkedPost,
        ) ??
        widget.receiverId;
  }

  Future<void> _submit() async {
    final combinedDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    if (combinedDateTime.isBefore(
      DateTime.now().subtract(const Duration(minutes: 1)),
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("meetup.err_past_time".tr()),
          backgroundColor: ThemeManager.errorRed,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await widget.meetupService.scheduleMeetup(
        otherUserId: widget.receiverId,
        otherUserName: widget.receiverName,
        scheduledAt: combinedDateTime,
        location: _selectedLocation,
        helperId: _selectedHelperId,
        postId: widget.linkedPost?['postId']?.toString(),
        postTitle: widget.linkedPost?['title']?.toString(),
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: ThemeManager.errorRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 14,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[400],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: ThemeManager.accentGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.event_available_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "meetup.schedule_title".tr(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: theme.textTheme.bodyLarge?.color,
                          ),
                        ),
                        Text(
                          "meetup.schedule_subtitle".tr(
                            args: ['${MeetupService.karmaRewardPoints}'],
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: ThemeManager.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(now.year, now.month, now.day),
                          lastDate: now.add(const Duration(days: 60)),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: ThemeManager.softHighlight.withOpacity(0.5),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "meetup.date_label".tr(),
                              style: const TextStyle(
                                fontSize: 11,
                                color: ThemeManager.mutedText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_rounded,
                                  size: 16,
                                  color: ThemeManager.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  DateFormat(
                                    'dd/MM/yyyy',
                                  ).format(_selectedDate),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: theme.textTheme.bodyLarge?.color,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _selectedTime,
                        );
                        if (picked != null) {
                          setState(() => _selectedTime = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: ThemeManager.softHighlight.withOpacity(0.5),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "meetup.time_label".tr(),
                              style: const TextStyle(
                                fontSize: 11,
                                color: ThemeManager.mutedText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: ThemeManager.secondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _selectedTime.format(context),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: theme.textTheme.bodyLarge?.color,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                "meetup.location_label".tr(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedLocation,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: theme.scaffoldBackgroundColor,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: ThemeManager.softHighlight.withOpacity(0.5),
                    ),
                  ),
                ),
                items: LocationData.locations.map((loc) {
                  return DropdownMenuItem<String>(
                    value: loc,
                    child: Text("locations.$loc".tr()),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedLocation = val);
                  }
                },
              ),
              const SizedBox(height: 16),
              Text(
                "meetup.who_returns_label".tr(),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: theme.textTheme.bodyLarge?.color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "meetup.who_returns_hint".tr(
                  args: ['${MeetupService.karmaRewardPoints}'],
                ),
                style: const TextStyle(
                  fontSize: 11,
                  color: ThemeManager.mutedText,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: SizedBox(
                        width: double.infinity,
                        child: Text(
                          "meetup.me_option".tr(),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      selected: _selectedHelperId == widget.currentUserId,
                      selectedColor: ThemeManager.secondary.withOpacity(0.22),
                      onSelected: (_) {
                        setState(
                          () => _selectedHelperId = widget.currentUserId,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: SizedBox(
                        width: double.infinity,
                        child: Text(
                          widget.receiverName,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      selected: _selectedHelperId == widget.receiverId,
                      selectedColor: ThemeManager.secondary.withOpacity(0.22),
                      onSelected: (_) {
                        setState(() => _selectedHelperId = widget.receiverId);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ThemeManager.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    "meetup.confirm_schedule_btn".tr(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
