import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../core/models/event_model.dart';
import '../../core/theme/app_colors.dart';
import '../../repository/rides_repository.dart';

class EventDetailScreen extends StatefulWidget {
  final EventModel event;

  const EventDetailScreen({super.key, required this.event});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final RidesRepository _ridesRepository = RidesRepository();
  bool _isToggling = false;

  String _formatDateTime(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    final weekday = days[dt.weekday - 1];
    final month = months[dt.month - 1];
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$weekday, $month ${dt.day}, ${dt.year} at $hour:$minute $period';
  }

  Future<void> _handleToggleJoin(EventModel currentEvent, String currentUserId) async {
    if (currentUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to join group rides.')),
      );
      return;
    }

    setState(() => _isToggling = true);
    final bool wasAttending = currentEvent.isUserAttending;

    try {
      await _ridesRepository.toggleRideJoin(currentEvent.id, currentUserId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasAttending
                ? 'You left "${currentEvent.title}".'
                : 'You joined "${currentEvent.title}"! See you there!',
          ),
          backgroundColor: wasAttending ? AppColors.surfaceLight : AppColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update status: $e')),
      );
    } finally {
      if (mounted) setState(() => _isToggling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return StreamBuilder<EventModel?>(
      stream: _ridesRepository.getRideStream(widget.event.id, currentUserId: currentUserId),
      initialData: widget.event,
      builder: (context, snapshot) {
        final currentEvent = snapshot.data ?? widget.event;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      expandedHeight: 250,
                      pinned: true,
                      backgroundColor: AppColors.surfaceDark,
                      iconTheme: const IconThemeData(color: AppColors.textPrimary),
                      flexibleSpace: FlexibleSpaceBar(
                        background: currentEvent.imageUrl.isNotEmpty
                            ? Image.network(
                                currentEvent.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => Container(
                                  color: AppColors.surfaceDark,
                                  child: const Center(
                                    child: Icon(Icons.two_wheeler_rounded, color: AppColors.primary, size: 60),
                                  ),
                                ),
                              )
                            : Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [AppColors.surfaceDark, AppColors.surfaceLight],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                                child: const Center(
                                  child: Icon(Icons.two_wheeler_rounded, color: AppColors.primary, size: 60),
                                ),
                              ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentEvent.title,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                const Icon(Icons.person_pin_circle_rounded, color: AppColors.primary, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'Hosted by ${currentEvent.organizerName.isEmpty ? 'Community Rider' : currentEvent.organizerName}',
                                  style: const TextStyle(
                                    color: AppColors.primaryLight,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.calendar_month_rounded, color: AppColors.primary, size: 20),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _formatDateTime(currentEvent.dateTime),
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(color: AppColors.border, height: 24),
                                  Row(
                                    children: [
                                      const Icon(Icons.location_on_rounded, color: AppColors.primary, size: 20),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          currentEvent.location,
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(color: AppColors.border, height: 24),
                                  Row(
                                    children: [
                                      const Icon(Icons.group_rounded, color: AppColors.primary, size: 20),
                                      const SizedBox(width: 12),
                                      Text(
                                        '${currentEvent.attendeeCount} ${currentEvent.attendeeCount == 1 ? 'Rider' : 'Riders'} Attending',
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const Spacer(),
                                      if (currentEvent.isUserAttending)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: const Text(
                                            'YOU ARE IN',
                                            style: TextStyle(
                                              color: AppColors.textOnPrimary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            const Text(
                              'About this Ride',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              currentEvent.description.isEmpty
                                  ? 'No description provided.'
                                  : currentEvent.description,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                height: 1.6,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: currentEvent.isUserAttending ? AppColors.surfaceLight : AppColors.primary,
                        foregroundColor: currentEvent.isUserAttending ? AppColors.error : AppColors.textOnPrimary,
                        side: currentEvent.isUserAttending
                            ? const BorderSide(color: AppColors.error, width: 1.2)
                            : null,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      onPressed: _isToggling
                          ? null
                          : () => _handleToggleJoin(currentEvent, currentUserId),
                      child: _isToggling
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textPrimary),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  currentEvent.isUserAttending
                                      ? Icons.close_rounded
                                      : Icons.check_circle_outline_rounded,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  currentEvent.isUserAttending ? 'Leave Ride' : 'Join Group Ride',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: currentEvent.isUserAttending ? AppColors.error : AppColors.textOnPrimary,
                                  ),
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
      },
    );
  }
}
