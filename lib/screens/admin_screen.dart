import 'package:flutter/material.dart';

import '../models/admin_data.dart';
import '../models/bus_trip.dart';
import '../services/api_client.dart';
import '../services/push_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_mark.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  List<BusTrip> _trips = const [];
  List<AdminUser> _users = const [];
  List<AdminReservation> _reservations = const [];
  List<AdminPayment> _payments = const [];
  List<AdminFeedback> _feedbacks = const [];
  AdminOverview? _overview;
  bool _loading = true;
  bool _refreshing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load({bool showSpinner = true}) async {
    if (_refreshing) return;
    _refreshing = true;
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait<dynamic>([
        ApiClient.instance.fetchAdminOverview(),
        ApiClient.instance.fetchAdminTrips(),
        ApiClient.instance.fetchAdminReservations(),
        ApiClient.instance.fetchAdminPayments(),
        ApiClient.instance.fetchAdminUsers(),
        ApiClient.instance.fetchAdminFeedback(),
      ]);
      if (!mounted) return;
      setState(() {
        _overview = results[0] as AdminOverview;
        _trips = results[1] as List<BusTrip>;
        _reservations = results[2] as List<AdminReservation>;
        _payments = results[3] as List<AdminPayment>;
        _users = results[4] as List<AdminUser>;
        _feedbacks = results[5] as List<AdminFeedback>;
        _loading = false;
        _error = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        if (showSpinner) _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (showSpinner) _error = 'Could not load the admin console.';
        _loading = false;
      });
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _openTripForm({BusTrip? trip}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => AdminTripFormScreen(trip: trip)),
    );
    if (saved == true) await _load(showSpinner: false);
  }

  Future<void> _deleteTrip(BusTrip trip) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete bus trip?'),
        content: Text(
          '${trip.busName} (${trip.busNumber}) will be removed. '
          'Trips with reservations cannot be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB5473F),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ApiClient.instance.deleteTrip(trip.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${trip.busName} deleted.')),
      );
      await _load(showSpinner: false);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _deleteUser(AdminUser user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${user.name}?'),
        content: Text(
          '${user.email} will no longer be able to sign in. '
          'This cannot be undone. Their reservations are removed too.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep account'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB5473F),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ApiClient.instance.deleteAdminUser(user.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${user.name} deleted.')),
      );
      await _load(showSpinner: false);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _signOut() async {
    await PushService.instance.unregister();
    await ApiClient.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  String get _firstName {
    final parts = (ApiClient.instance.currentUser?.name ?? 'Admin')
        .trim()
        .split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Admin' : parts.first;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const BrandMark(compact: true),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.admin_panel_settings_rounded,
                              color: AppColors.tealDark,
                              size: 14,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'ADMIN',
                              style: TextStyle(
                                color: AppColors.tealDark,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: IconButton(
                          tooltip: 'Refresh',
                          onPressed: _loading ? null : _load,
                          icon: const Icon(
                            Icons.refresh_rounded,
                            color: AppColors.secondaryText,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: IconButton(
                          tooltip: 'Sign out',
                          onPressed: _signOut,
                          icon: const Icon(
                            Icons.logout_rounded,
                            color: AppColors.secondaryText,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text(
                    'Hello, $_firstName 👋',
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontSize: 29),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Everything happening across UniRide today.',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
            TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Trips'),
                Tab(text: 'Reservations'),
                Tab(text: 'Payments'),
                Tab(text: 'Users'),
                Tab(text: 'Feedback'),
              ],
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _AdminError(
                          message: _error!,
                          onRetry: () => _load(),
                        )
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _OverviewTab(
                              overview: _overview!,
                              reservations: _reservations,
                              onRefresh: () => _load(showSpinner: false),
                            ),
                            _TripsTab(
                              trips: _trips,
                              onAdd: () => _openTripForm(),
                              onEdit: (trip) => _openTripForm(trip: trip),
                              onDelete: _deleteTrip,
                              onRefresh: () => _load(showSpinner: false),
                            ),
                            _ReservationsTab(
                              reservations: _reservations,
                              onRefresh: () => _load(showSpinner: false),
                            ),
                            _PaymentsTab(
                              payments: _payments,
                              onRefresh: () => _load(showSpinner: false),
                            ),
                            _UsersTab(
                              users: _users,
                              currentUserId: ApiClient.instance.currentUser?.id,
                              onDelete: _deleteUser,
                              onRefresh: () => _load(showSpinner: false),
                            ),
                            _FeedbackTab(
                              feedback: _feedbacks,
                              onRefresh: () => _load(showSpinner: false),
                            ),
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab({
    required this.overview,
    required this.reservations,
    required this.onRefresh,
  });

  final AdminOverview overview;
  final List<AdminReservation> reservations;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final latest = reservations.take(3).toList();
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.teal,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'VERIFIED REVENUE',
                  style: TextStyle(
                    color: AppColors.mint,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Rs. ${overview.revenue}',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${overview.confirmed} confirmed of '
                  '${overview.reservations} reservations',
                  style: const TextStyle(color: AppColors.mint, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.event_available_rounded,
                  label: 'Confirmed seats',
                  value: '${overview.confirmed}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.hourglass_top_rounded,
                  label: 'Active holds',
                  value: '${overview.activeHolds}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.people_alt_rounded,
                  label: 'Passengers',
                  value: '${overview.students}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.directions_bus_rounded,
                  label: 'Bus trips',
                  value: '${overview.trips}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          const Text(
            'Latest reservations',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (latest.isEmpty)
            const _EmptyState(message: 'No reservations yet.')
          else
            ...latest.map(
              (reservation) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ReservationCard(booking: reservation),
              ),
            ),
        ],
      ),
    );
  }
}

class _TripsTab extends StatelessWidget {
  const _TripsTab({
    required this.trips,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    required this.onRefresh,
  });

  final List<BusTrip> trips;
  final VoidCallback onAdd;
  final ValueChanged<BusTrip> onEdit;
  final ValueChanged<BusTrip> onDelete;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        itemCount: trips.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Bus trips',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add trip'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${trips.length} routes visible to passengers',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
              ],
            );
          }
          final trip = trips[index - 1];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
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
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trip.busName,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Bus ${trip.busNumber}',
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _StatusChip(
                            label: 'Rs. ${trip.fare}',
                            color: AppColors.tealDark,
                          ),
                          _StatusChip(
                            label:
                                '${trip.availableSeats}/${trip.totalSeats} seats',
                            color: trip.availableSeats == 0
                                ? AppColors.orange
                                : AppColors.teal,
                          ),
                          _StatusChip(
                            label: trip.isAc ? 'AC' : 'Non-AC',
                            color: AppColors.secondaryText,
                          ),
                          _StatusChip(
                            label: '★ ${trip.rating.toStringAsFixed(1)}',
                            color: AppColors.orange,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    IconButton(
                      tooltip: 'Edit trip',
                      onPressed: () => onEdit(trip),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppColors.tealDark,
                        size: 20,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete trip',
                      onPressed: () => onDelete(trip),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.orange,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ReservationsTab extends StatelessWidget {
  const _ReservationsTab({
    required this.reservations,
    required this.onRefresh,
  });

  final List<AdminReservation> reservations;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        itemCount: reservations.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'All reservations',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${reservations.length} reservations from every passenger',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
              ],
            );
          }
          return _ReservationCard(
            booking: reservations[index - 1],
            detailed: true,
          );
        },
      ),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({required this.booking, this.detailed = false});

  final AdminReservation booking;
  final bool detailed;

  @override
  Widget build(BuildContext context) {
    final reservation = booking.reservation;
    final trip = reservation.trip;
    final color = reservationStatusColor(reservation.status);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.directions_bus_rounded,
                  color: AppColors.tealDark,
                  size: 22,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip?.busName ?? 'Bus trip',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${booking.userName} · ${booking.userEmail}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _StatusChip(
                label: reservation.statusLabel,
                color: color,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${reservation.boardingStop}  →  ${reservation.destinationUniversity}',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _MetaText(
                icon: Icons.confirmation_number_outlined,
                text: reservation.confirmationCode,
              ),
              _MetaText(
                icon: Icons.payments_outlined,
                text: 'Rs. ${reservation.totalPrice}',
              ),
              if (detailed)
                _MetaText(
                  icon: Icons.credit_card_rounded,
                  text: reservation.paymentLabel,
                ),
              _MetaText(
                icon: Icons.schedule_rounded,
                text: formatDateTime(reservation.createdAt),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaymentsTab extends StatelessWidget {
  const _PaymentsTab({required this.payments, required this.onRefresh});

  final List<AdminPayment> payments;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final paid = payments.where((payment) => payment.status == 'succeeded');
    final revenuePaisa = paid.fold<int>(
      0,
      (sum, payment) => sum + payment.amountMinor,
    );

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        itemCount: payments.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Payments',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${payments.length} attempts · '
                  'Rs. ${(revenuePaisa / 100).round()} collected',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
              ],
            );
          }
          final payment = payments[index - 1];
          final color = paymentStatusColor(payment.status);
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            payment.userName,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            payment.userEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Rs. ${(payment.amountMinor / 100).round()}',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _StatusChip(label: payment.statusLabel, color: color),
                    _StatusChip(
                      label: payment.reservationLabel,
                      color: AppColors.secondaryText,
                    ),
                    _StatusChip(
                      label: payment.provider,
                      color: AppColors.tealDark,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _MetaText(
                      icon: Icons.directions_bus_rounded,
                      text: payment.tripName,
                    ),
                    _MetaText(
                      icon: Icons.schedule_rounded,
                      text: formatDateTime(payment.createdAt),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _UsersTab extends StatelessWidget {
  const _UsersTab({
    required this.users,
    required this.onDelete,
    required this.onRefresh,
    this.currentUserId,
  });

  final List<AdminUser> users;
  final ValueChanged<AdminUser> onDelete;
  final Future<void> Function() onRefresh;
  final String? currentUserId;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        itemCount: users.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Users',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${users.length} registered accounts',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
              ],
            );
          }
          final user = users[index - 1];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.mint,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _initials(user.name),
                    style: const TextStyle(
                      color: AppColors.tealDark,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Joined ${formatDateTime(user.createdAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusChip(
                  label: user.roleLabel,
                  color: user.isAdmin
                      ? AppColors.tealDark
                      : AppColors.secondaryText,
                ),
                if (!user.isAdmin && user.id != currentUserId) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: 'Delete account',
                    onPressed: () => onDelete(user),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.orange,
                      size: 20,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FeedbackTab extends StatelessWidget {
  const _FeedbackTab({required this.feedback, required this.onRefresh});

  final List<AdminFeedback> feedback;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 28),
        itemCount: feedback.isEmpty ? 2 : feedback.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Feedback',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  feedback.isEmpty
                      ? 'Messages sent from the app will appear here'
                      : feedback.length == 1
                          ? '1 message from a passenger'
                          : '${feedback.length} messages from passengers',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
              ],
            );
          }
          if (feedback.isEmpty) {
            return const _EmptyState(
              message: 'No complaints or feedback yet.',
            );
          }
          final item = feedback[index - 1];
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.mint,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        _initials(item.userName),
                        style: const TextStyle(
                          color: AppColors.tealDark,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.userName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.userEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  item.message,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                _MetaText(
                  icon: Icons.schedule_rounded,
                  text: formatDateTime(item.createdAt),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class AdminTripFormScreen extends StatefulWidget {
  const AdminTripFormScreen({super.key, this.trip});

  final BusTrip? trip;

  @override
  State<AdminTripFormScreen> createState() => _AdminTripFormScreenState();
}

class _AdminTripFormScreenState extends State<AdminTripFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _busName;
  late final TextEditingController _busNumber;
  late final TextEditingController _fare;
  late final TextEditingController _totalSeats;
  late final TextEditingController _rating;
  late bool _isAc;
  late final List<_StopInput> _stops;
  bool _saving = false;
  String? _error;

  bool get _editing => widget.trip != null;

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    _busName = TextEditingController(text: trip?.busName ?? '');
    _busNumber = TextEditingController(text: trip?.busNumber ?? '');
    _fare = TextEditingController(text: trip == null ? '' : '${trip.fare}');
    _totalSeats = TextEditingController(
      text: trip == null ? '' : '${trip.totalSeats}',
    );
    _rating = TextEditingController(
      text: trip == null ? '4.5' : '${trip.rating}',
    );
    _isAc = trip?.isAc ?? false;
    _stops = trip == null
        ? [
            _StopInput(name: '', time: '', minutes: '', isUniversity: false),
            _StopInput(name: '', time: '', minutes: '', isUniversity: true),
          ]
        : trip.stops
            .map(
              (stop) => _StopInput(
                name: stop.name,
                time: stop.time,
                minutes: '${stop.minutesFromStart}',
                isUniversity: stop.isUniversity,
              ),
            )
            .toList();
  }

  @override
  void dispose() {
    _busName.dispose();
    _busNumber.dispose();
    _fare.dispose();
    _totalSeats.dispose();
    _rating.dispose();
    for (final stop in _stops) {
      stop.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final stops = <RouteStop>[];
    for (var i = 0; i < _stops.length; i++) {
      final stop = _stops[i];
      final minutes = int.tryParse(stop.minutes.text.trim());
      if (stop.name.text.trim().length < 2) {
        setState(() => _error = 'Stop ${i + 1}: enter a stop name.');
        return;
      }
      if (stop.time.text.trim().length < 2) {
        setState(() => _error = 'Stop ${i + 1}: enter a time (e.g. 07:30).');
        return;
      }
      if (minutes == null || minutes < 0) {
        setState(() => _error = 'Stop ${i + 1}: enter minutes from start.');
        return;
      }
      stops.add(
        RouteStop(
          name: stop.name.text.trim(),
          time: stop.time.text.trim(),
          minutesFromStart: minutes,
          isUniversity: stop.isUniversity,
        ),
      );
    }
    final draft = TripDraft(
      busNumber: _busNumber.text,
      busName: _busName.text,
      fare: int.parse(_fare.text.trim()),
      totalSeats: int.parse(_totalSeats.text.trim()),
      rating: double.parse(_rating.text.trim()),
      isAc: _isAc,
      stops: stops,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (_editing) {
        await ApiClient.instance.updateTrip(widget.trip!.id, draft);
      } else {
        await ApiClient.instance.createTrip(draft);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = error.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not save this bus trip.';
      });
    }
  }

  void _addStop() {
    setState(() {
      _stops.add(
        _StopInput(name: '', time: '', minutes: '', isUniversity: false),
      );
    });
  }

  void _removeStop(int index) {
    if (_stops.length <= 2) return;
    setState(() {
      _stops.removeAt(index).dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit bus trip' : 'Add bus trip')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
            children: [
              const _SectionLabel('Bus details'),
              _formField(
                label: 'Bus name',
                controller: _busName,
                hint: 'e.g. Campus Express 1',
                validator: (value) => _required(value, 'Bus name', min: 2),
              ),
              _formField(
                label: 'Bus number',
                controller: _busNumber,
                hint: 'e.g. U-06',
                validator: (value) => _required(value, 'Bus number', min: 2),
              ),
              Row(
                children: [
                  Expanded(
                    child: _formField(
                      label: 'Fare (Rs.)',
                      controller: _fare,
                      hint: '80',
                      keyboardType: TextInputType.number,
                      validator: (value) => _number(
                        value,
                        label: 'Fare',
                        min: 1,
                        max: 1000000,
                        integer: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _formField(
                      label: 'Total seats',
                      controller: _totalSeats,
                      hint: '40',
                      keyboardType: TextInputType.number,
                      validator: (value) => _number(
                        value,
                        label: 'Total seats',
                        min: 1,
                        max: 1000,
                        integer: true,
                      ),
                    ),
                  ),
                ],
              ),
              _formField(
                label: 'Rating (0-5)',
                controller: _rating,
                hint: '4.5',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) =>
                    _number(value, label: 'Rating', min: 0, max: 5),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Air-conditioned',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                value: _isAc,
                onChanged: (value) => setState(() => _isAc = value),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Expanded(child: _SectionLabel('Route stops')),
                  TextButton.icon(
                    onPressed: _addStop,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add stop'),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text(
                  'List boarding stops first, then the university stop(s). '
                  'Minutes are counted from the first stop.',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
              for (var i = 0; i < _stops.length; i++)
                _buildStopCard(i, _stops[i]),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 4),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F0),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: const Color(0xFFF3C6C1)),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: Color(0xFF8A352F),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.white,
                        ),
                      )
                    : Text(_editing ? 'Save changes' : 'Create bus trip'),
              ),
              if (_editing) ...[
                const SizedBox(height: 10),
                const Text(
                  'Available seats stay as they are unless total seats is lowered.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStopCard(int index, _StopInput stop) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'Stop ${index + 1}',
                style: const TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              if (_stops.length > 2)
                IconButton(
                  tooltip: 'Remove stop',
                  onPressed: () => _removeStop(index),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.orange,
                    size: 19,
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TextFormField(
              controller: stop.name,
              decoration: const InputDecoration(labelText: 'Stop name'),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: stop.time,
                    decoration: const InputDecoration(labelText: 'Time'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: stop.minutes,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Minutes from start',
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'University stop',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              value: stop.isUniversity,
              onChanged: (value) => setState(() => stop.isUniversity = value),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formField({
    required String label,
    required TextEditingController controller,
    String? hint,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(labelText: label, hintText: hint),
      ),
    );
  }

  String? _required(String? value, String label, {int min = 2}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter $label';
    if (text.length < min) return 'Use at least $min characters';
    return null;
  }

  String? _number(
    String? value, {
    required String label,
    required num min,
    required num max,
    bool integer = false,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter $label';
    final parsed = integer ? int.tryParse(text) : double.tryParse(text);
    if (parsed == null) return 'Enter a valid $label';
    if (parsed < min || parsed > max) {
      return '$label must be between $min and $max';
    }
    return null;
  }
}

class _StopInput {
  _StopInput({
    required String name,
    required String time,
    required String minutes,
    required this.isUniversity,
  })  : name = TextEditingController(text: name),
        time = TextEditingController(text: time),
        minutes = TextEditingController(text: minutes);

  final TextEditingController name;
  final TextEditingController time;
  final TextEditingController minutes;
  bool isUniversity;

  void dispose() {
    name.dispose();
    time.dispose();
    minutes.dispose();
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.teal, size: 21),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _MetaText extends StatelessWidget {
  const _MetaText({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.secondaryText),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            color: AppColors.secondaryText,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: AppColors.secondaryText,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.secondaryText, fontSize: 13),
      ),
    );
  }
}

class _AdminError extends StatelessWidget {
  const _AdminError({required this.message, required this.onRetry});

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

Color reservationStatusColor(String status) {
  return switch (status) {
    'confirmed' => AppColors.tealDark,
    'pending_payment' => AppColors.orange,
    'cancelled' => const Color(0xFFB5473F),
    'expired' => AppColors.secondaryText,
    'completed' => AppColors.teal,
    _ => AppColors.secondaryText,
  };
}

Color paymentStatusColor(String status) {
  return switch (status) {
    'succeeded' => AppColors.tealDark,
    'pending' => AppColors.orange,
    'failed' => const Color(0xFFB5473F),
    _ => AppColors.secondaryText,
  };
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}

String formatDateTime(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = date.hour == 0
      ? 12
      : date.hour > 12
          ? date.hour - 12
          : date.hour;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '${date.day} ${months[date.month - 1]} ${date.year}, $hour:$minute $suffix';
}
