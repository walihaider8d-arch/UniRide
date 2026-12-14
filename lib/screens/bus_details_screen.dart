import 'package:flutter/material.dart';

import '../models/bus_trip.dart';
import '../theme/app_theme.dart';

class BusDetailsScreen extends StatelessWidget {
  const BusDetailsScreen({
    super.key,
    required this.trip,
    required this.boardingStop,
    required this.destinationUniversity,
  });

  final BusTrip trip;
  final String boardingStop;
  final String destinationUniversity;

  Future<void> _reserve(BuildContext context) async {
    if (trip.availableSeats == 0) return;

    final didConfirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.check_circle_outline_rounded,
          color: AppColors.teal,
          size: 39,
        ),
        title: const Text('Reservation confirmed'),
        content: Text(
          'Your demo seat on ${trip.busName} is reserved from '
          '$boardingStop to $destinationUniversity. '
          'This is sample data; no real bus seat has been booked.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Done'),
          ),
        ],
      ),
    );

    if (!context.mounted || didConfirm != true) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final pickup = trip.stopAt(boardingStop)!;
    final destination = trip.stopAt(destinationUniversity)!;
    final availability = trip.totalSeats == 0
        ? 0.0
        : (trip.availableSeats / trip.totalSeats).clamp(0.0, 1.0).toDouble();

    return Scaffold(
      appBar: AppBar(title: const Text('Bus details')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.busName,
                    style: Theme.of(context).textTheme.headlineMedium
                        ?.copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Bus ${trip.busNumber} · ${trip.isAc ? 'Air-conditioned' : 'Non-AC'}',
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 19),
                  Row(
                    children: [
                      Expanded(
                        child: _DetailMetric(
                          icon: Icons.payments_outlined,
                          label: 'FARE',
                          value: 'Rs. ${trip.fare}',
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: _DetailMetric(
                          icon: Icons.schedule_rounded,
                          label: 'BOARDING',
                          value: pickup.time,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: _DetailMetric(
                          icon: Icons.flag_outlined,
                          label: 'ARRIVAL',
                          value: destination.time,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.event_seat_outlined,
                              color: AppColors.teal,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                'Seat availability',
                                style: TextStyle(
                                  color: AppColors.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Text(
                              trip.availableSeats == 0
                                  ? 'Full'
                                  : '${trip.availableSeats} seats left',
                              style: TextStyle(
                                color: trip.availableSeats == 0
                                    ? AppColors.orange
                                    : AppColors.tealDark,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: LinearProgressIndicator(
                            value: availability,
                            minHeight: 8,
                            backgroundColor: AppColors.mint,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.teal,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${trip.availableSeats} of ${trip.totalSeats} seats are available in this sample.',
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: AppColors.mint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.tealDark,
                          size: 17,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Alpha demo: routes, times, fares and seats are mock data.',
                            style: TextStyle(
                              color: AppColors.tealDark,
                              fontSize: 10,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 13),
          decoration: const BoxDecoration(
            color: AppColors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rs. ${trip.fare}',
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'per trip',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 17),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: trip.availableSeats > 0
                      ? () => _reserve(context)
                      : null,
                  icon: const Icon(Icons.event_seat_rounded, size: 18),
                  label: Text(
                    trip.availableSeats > 0 ? 'Reserve a seat' : 'Bus is full',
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

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.teal, size: 18),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
