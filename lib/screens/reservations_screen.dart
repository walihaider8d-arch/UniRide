import 'package:flutter/material.dart';

import '../models/bus_reservation.dart';
import '../theme/app_theme.dart';

class ReservationsScreen extends StatelessWidget {
  const ReservationsScreen({super.key, required this.reservations});

  final List<BusReservation> reservations;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My reservations')),
      body: SafeArea(
        child: reservations.isEmpty
            ? _EmptyReservations(onFindBuses: () => Navigator.of(context).pop())
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                itemCount: reservations.length + 1,
                separatorBuilder: (_context, _index) =>
                  const SizedBox(height: 13),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your bus bookings',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontSize: 24),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${reservations.length} '
                            '${reservations.length == 1 ? 'reservation' : 'reservations'}',
                            style: const TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                  return _ReservationCard(reservation: reservations[index - 1]);
                },
              ),
      ),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({required this.reservation});

  final BusReservation reservation;

  @override
  Widget build(BuildContext context) {
    final trip = reservation.trip;
    final pickup = trip.stopAt(reservation.boardingStop)!;
    final destination = trip.stopAt(reservation.destinationUniversity)!;

    return Container(
      padding: const EdgeInsets.all(15),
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
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.directions_bus_rounded,
                  color: AppColors.tealDark,
                  size: 23,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip.busName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Bus ${trip.busNumber}',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'CONFIRMED',
                  style: TextStyle(
                    color: AppColors.tealDark,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${reservation.boardingStop}  →  ${reservation.destinationUniversity}',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: _BookingInfo(
                  icon: Icons.trip_origin_rounded,
                  label: 'BOARD',
                  value: pickup.time,
                ),
              ),
              Expanded(
                child: _BookingInfo(
                  icon: Icons.flag_outlined,
                  label: 'ARRIVE',
                  value: destination.time,
                ),
              ),
              Expanded(
                child: _BookingInfo(
                  icon: Icons.payments_outlined,
                  label: 'FARE',
                  value: 'Rs. ${trip.fare}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.page,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.confirmation_number_outlined,
                  color: AppColors.teal,
                  size: 16,
                ),
                const SizedBox(width: 7),
                const Text(
                  'Booking reference',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 10,
                  ),
                ),
                const Spacer(),
                Text(
                  reservation.confirmationCode,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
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

class _BookingInfo extends StatelessWidget {
  const _BookingInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.teal, size: 14),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _EmptyReservations extends StatelessWidget {
  const _EmptyReservations({required this.onFindBuses});

  final VoidCallback onFindBuses;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 67,
              height: 67,
              decoration: const BoxDecoration(
                color: AppColors.mint,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.event_seat_outlined,
                color: AppColors.teal,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No reservations yet',
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            const Text(
              'After you reserve a seat, your bus and trip details will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 19),
            ElevatedButton.icon(
              onPressed: onFindBuses,
              icon: const Icon(Icons.search_rounded),
              label: const Text('Find a bus'),
            ),
          ],
        ),
      ),
    );
  }
}
