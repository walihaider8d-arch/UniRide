import 'package:flutter/material.dart';

import '../models/bus_reservation.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import 'checkout_screen.dart';

class ReservationsScreen extends StatefulWidget {
  const ReservationsScreen({super.key});

  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<ReservationsScreen> {
  List<BusReservation> _reservations = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool showSpinner = false}) async {
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final reservations = await ApiClient.instance.fetchReservations();
      if (!mounted) return;
      setState(() {
        _reservations = reservations;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load your reservations. Pull down to try again.';
        _loading = false;
      });
    }
  }

  Future<void> _pay(BusReservation reservation) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CheckoutScreen(
          reservation: reservation,
          trip: reservation.trip,
        ),
      ),
    );
    if (!mounted) return;
    if (result == true) await _load();
  }

  Future<void> _cancel(BusReservation reservation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel reservation?'),
        content: const Text('The seat will be released back to the bus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel reservation'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ApiClient.instance.cancelReservation(reservation.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reservation cancelled.')),
      );
      await _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My reservations')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _ErrorState(message: _error!, onRetry: () {
                _load(showSpinner: true);
              })
            : RefreshIndicator(
                onRefresh: () => _load(),
                child: _reservations.isEmpty
                    ? _EmptyReservations(
                        onFindBuses: () => Navigator.of(context).pop(),
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                        itemCount: _reservations.length + 1,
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
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium
                                        ?.copyWith(fontSize: 24),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${_reservations.length} '
                                    '${_reservations.length == 1 ? 'reservation' : 'reservations'}',
                                    style: const TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          final reservation = _reservations[index - 1];
                          return _ReservationCard(
                            reservation: reservation,
                            onPay: () => _pay(reservation),
                            onCancel: reservation.isPendingPayment
                                ? () => _cancel(reservation)
                                : null,
                          );
                        },
                      ),
              ),
      ),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({
    required this.reservation,
    required this.onPay,
    this.onCancel,
  });

  final BusReservation reservation;
  final VoidCallback onPay;
  final VoidCallback? onCancel;

  Color _statusColor() {
    return switch (reservation.status) {
      'confirmed' => AppColors.tealDark,
      'pending_payment' => AppColors.orange,
      _ => AppColors.secondaryText,
    };
  }

  Color _statusBackground() {
    return switch (reservation.status) {
      'confirmed' => AppColors.mint,
      'pending_payment' => const Color(0xFFFDF3E7),
      _ => const Color(0xFFF0F3F2),
    };
  }

  @override
  Widget build(BuildContext context) {
    final trip = reservation.trip;
    final pickup = trip?.stopAt(reservation.boardingStop);
    final destination = trip?.stopAt(reservation.destinationUniversity);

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
                      trip?.busName ?? 'Bus trip',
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
                      trip == null ? '' : 'Bus ${trip.busNumber}',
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
                  color: _statusBackground(),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  reservation.statusLabel.toUpperCase(),
                  style: TextStyle(
                    color: _statusColor(),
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
                  value: pickup?.time ?? '—',
                ),
              ),
              Expanded(
                child: _BookingInfo(
                  icon: Icons.flag_outlined,
                  label: 'ARRIVE',
                  value: destination?.time ?? '—',
                ),
              ),
              Expanded(
                child: _BookingInfo(
                  icon: Icons.payments_outlined,
                  label: 'FARE',
                  value: 'Rs. ${reservation.totalPrice}',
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
          if (reservation.isPendingPayment) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onPay,
                icon: const Icon(Icons.lock_outline_rounded, size: 18),
                label: const Text('Pay now'),
              ),
            ),
            if (onCancel != null)
              Center(
                child: TextButton(
                  onPressed: onCancel,
                  child: const Text('Cancel reservation'),
                ),
              ),
          ],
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
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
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
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.secondaryText,
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}
