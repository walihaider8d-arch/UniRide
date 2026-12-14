import 'package:flutter/material.dart';

import '../models/bus_trip.dart';
import '../services/api_client.dart';
import '../services/push_service.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_mark.dart';
import 'bus_details_screen.dart';
import 'edit_credentials_screen.dart';
import 'feedback_screen.dart';
import 'reservations_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.userName});

  final String userName;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<BusTrip> _trips = const [];
  List<String> _boardingStops = const [];
  List<String> _universities = const [];
  bool _loading = true;
  String? _error;
  String _selectedBoardingStop = '';
  String _selectedUniversity = '';
  String _selectedFilter = 'All';

  static const _filters = ['All', 'AC', 'Non-AC', 'Under Rs 100'];

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  String get _firstName {
    final parts = widget.userName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Passenger' : parts.first;
  }

  Future<void> _loadTrips({bool showSpinner = false}) async {
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final catalog = await ApiClient.instance.fetchTrips();
      if (!mounted) return;
      setState(() {
        _trips = catalog.trips;
        _boardingStops = catalog.boardingStops;
        _universities = catalog.universities;
        if (!_boardingStops.contains(_selectedBoardingStop)) {
          _selectedBoardingStop = '';
        }
        if (!_universities.contains(_selectedUniversity)) {
          _selectedUniversity = '';
        }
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
        _error = 'Could not load bus routes. Pull down to try again.';
        _loading = false;
      });
    }
  }

  List<BusTrip> get _visibleTrips {
    final boardingStop = _selectedBoardingStop;
    final university = _selectedUniversity;

    return _trips.where((trip) {
      final boarding = boardingStop.isEmpty ? null : trip.stopAt(boardingStop);
      final destination = university.isEmpty ? null : trip.stopAt(university);
      final matchesBoarding = boardingStop.isEmpty ||
          (boarding != null &&
              !boarding.isUniversity &&
              trip.stops.any(
                (stop) =>
                    stop.isUniversity &&
                    stop.minutesFromStart > boarding.minutesFromStart,
              ));
      final matchesUniversity = university.isEmpty ||
          (destination != null &&
              destination.isUniversity &&
              trip.stops.any(
                (stop) =>
                    !stop.isUniversity &&
                    stop.minutesFromStart < destination.minutesFromStart,
              ));
      final matchesOrder = boardingStop.isEmpty || university.isEmpty
          ? true
          : trip.servesJourney(boardingStop, university);
      final matchesFilter = switch (_selectedFilter) {
        'AC' => trip.isAc,
        'Non-AC' => !trip.isAc,
        'Under Rs 100' => trip.fare < 100,
        _ => true,
      };
      return matchesBoarding &&
          matchesUniversity &&
          matchesOrder &&
          matchesFilter;
    }).toList();
  }

  String _boardingStopFor(BusTrip trip) {
    if (_selectedBoardingStop.isNotEmpty) return _selectedBoardingStop;

    if (_selectedUniversity.isNotEmpty) {
      final destinationIndex = trip.stops.indexWhere(
        (stop) => stop.name == _selectedUniversity,
      );
      for (var index = destinationIndex - 1; index >= 0; index--) {
        if (!trip.stops[index].isUniversity) return trip.stops[index].name;
      }
    }

    return trip.stops.firstWhere((stop) => !stop.isUniversity).name;
  }

  String _universityFor(BusTrip trip, String boardingStop) {
    if (_selectedUniversity.isNotEmpty) return _selectedUniversity;

    final boardingIndex = trip.stops.indexWhere(
      (stop) => stop.name == boardingStop,
    );
    for (var index = boardingIndex + 1; index < trip.stops.length; index++) {
      if (trip.stops[index].isUniversity) return trip.stops[index].name;
    }

    return trip.stops.lastWhere((stop) => stop.isUniversity).name;
  }

  Future<void> _showTripDetails(BusTrip trip) async {
    final boardingStop = _boardingStopFor(trip);
    final university = _universityFor(trip, boardingStop);

    final didReserve = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => BusDetailsScreen(
          trip: trip,
          boardingStop: boardingStop,
          destinationUniversity: university,
        ),
      ),
    );
    if (!mounted) return;
    if (didReserve == true || didReserve == false) {
      await _loadTrips();
    }
  }

  Future<void> _openReservations() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ReservationsScreen()),
    );
    if (mounted) await _loadTrips();
  }

  Future<void> _openCredentials() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const EditCredentialsScreen()),
    );
  }

  Future<void> _openFeedback() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const FeedbackScreen()),
    );
  }

  Future<void> _signOut() async {
    await PushService.instance.unregister();
    await ApiClient.instance.logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final trips = _visibleTrips;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _loadTrips(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 17, 20, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const BrandMark(compact: true),
                        const Spacer(),
                        OutlinedButton.icon(
                          onPressed: _openReservations,
                          icon: Container(
                            width: 23,
                            height: 23,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: AppColors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Text(
                              'R',
                              style: TextStyle(
                                color: AppColors.tealDark,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          label: const Text('Reservations'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.tealDark,
                            backgroundColor: AppColors.mint,
                            side: const BorderSide(color: AppColors.border),
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Edit credentials',
                          onPressed: _openCredentials,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.white,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          icon: const Icon(
                            Icons.settings_outlined,
                            color: AppColors.secondaryText,
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          tooltip: 'Sign out',
                          onPressed: _signOut,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.white,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          icon: const Icon(
                            Icons.logout_rounded,
                            color: AppColors.secondaryText,
                            size: 19,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Hello, $_firstName 👋',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontSize: 28),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Find a bus from your stop to your university.',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _RouteSearchPanel(
                      boardingStops: _boardingStops,
                      universities: _universities,
                      selectedBoardingStop: _selectedBoardingStop,
                      selectedUniversity: _selectedUniversity,
                      onBoardingStopChanged: (value) =>
                          setState(() => _selectedBoardingStop = value),
                      onUniversityChanged: (value) =>
                          setState(() => _selectedUniversity = value),
                    ),
                    const SizedBox(height: 16),
                    const _InfoBanner(),
                    const SizedBox(height: 26),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Buses for your trip',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontSize: 19),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Compare departure, fare and available seats',
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${trips.length} buses',
                          style: const TextStyle(
                            color: AppColors.tealDark,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _filters.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final filter = _filters[index];
                          final selected = filter == _selectedFilter;
                          return ChoiceChip(
                            label: Text(filter),
                            selected: selected,
                            onSelected: (_) =>
                                setState(() => _selectedFilter = filter),
                            showCheckmark: false,
                            labelStyle: TextStyle(
                              color: selected
                                  ? AppColors.white
                                  : AppColors.secondaryText,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                            backgroundColor: AppColors.white,
                            selectedColor: AppColors.teal,
                            side: BorderSide(
                              color:
                                  selected ? AppColors.teal : AppColors.border,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 44),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_error != null)
                      _LoadError(
                          message: _error!,
                          onRetry: () {
                            _loadTrips(showSpinner: true);
                          })
                    else if (trips.isEmpty)
                      const _EmptyResults()
                    else
                      ...trips.map((trip) {
                        final boardingStop = _boardingStopFor(trip);
                        final university = _universityFor(trip, boardingStop);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 13),
                          child: _BusTripCard(
                            trip: trip,
                            boardingStop: boardingStop,
                            destinationUniversity: university,
                            onTap: () => _showTripDetails(trip),
                          ),
                        );
                      }),
                    const SizedBox(height: 10),
                    _ComplaintCard(onTap: _openFeedback),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteSearchPanel extends StatelessWidget {
  const _RouteSearchPanel({
    required this.boardingStops,
    required this.universities,
    required this.selectedBoardingStop,
    required this.selectedUniversity,
    required this.onBoardingStopChanged,
    required this.onUniversityChanged,
  });

  final List<String> boardingStops;
  final List<String> universities;
  final String selectedBoardingStop;
  final String selectedUniversity;
  final ValueChanged<String> onBoardingStopChanged;
  final ValueChanged<String> onUniversityChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080E443E),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.alt_route_rounded, color: AppColors.teal, size: 18),
              SizedBox(width: 6),
              Text(
                'PLAN YOUR JOURNEY',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: selectedBoardingStop,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Boarding stop',
              prefixIcon: Icon(Icons.trip_origin_rounded),
              hintText: ' ',
            ),
            items: [
              const DropdownMenuItem<String>(value: '', child: Text(' ')),
              ...boardingStops.map(
                (stop) => DropdownMenuItem<String>(
                  value: stop,
                  child: Text(stop, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (value) => onBoardingStopChanged(value ?? ''),
          ),
          const SizedBox(height: 11),
          DropdownButtonFormField<String>(
            value: selectedUniversity,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Destination university',
              prefixIcon: Icon(Icons.school_outlined),
              hintText: ' ',
            ),
            items: [
              const DropdownMenuItem<String>(value: '', child: Text(' ')),
              ...universities.map(
                (university) => DropdownMenuItem<String>(
                  value: university,
                  child: Text(university, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: (value) => onUniversityChanged(value ?? ''),
          ),
          const SizedBox(height: 8),
          const Text(
            'Leave both blank to see all buses. You can choose one or both filters.',
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.tealDark,
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [AppColors.tealDark, AppColors.teal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.directions_bus_filled_rounded,
            color: AppColors.white,
            size: 28,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'UNIVERSITY BUS ROUTES',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Live schedules and seat availability. Reserve and pay to confirm.',
                  style: TextStyle(color: Color(0xDFFFFFFF), fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BusTripCard extends StatelessWidget {
  const _BusTripCard({
    required this.trip,
    required this.boardingStop,
    required this.destinationUniversity,
    required this.onTap,
  });

  final BusTrip trip;
  final String boardingStop;
  final String destinationUniversity;
  final VoidCallback onTap;

  String _durationLabel(int minutes) {
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    return remaining == 0 ? '${hours}h' : '${hours}h ${remaining}m';
  }

  @override
  Widget build(BuildContext context) {
    final pickup = trip.stopAt(boardingStop)!;
    final destination = trip.stopAt(destinationUniversity)!;
    final duration = trip.travelMinutes(boardingStop, destinationUniversity);
    final stops = trip.stopCountBetween(boardingStop, destinationUniversity);
    final full = trip.availableSeats == 0;
    final availabilityColor = full ? AppColors.orange : AppColors.tealDark;

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x060E443E),
                blurRadius: 15,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.tealDark, AppColors.teal],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.directions_bus_rounded,
                      color: AppColors.white,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 11),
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
                        const SizedBox(height: 4),
                        Text(
                          'Bus ${trip.busNumber}',
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color:
                          trip.isAc ? const Color(0xFFF2EFFA) : AppColors.mint,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      trip.isAc ? 'AC' : 'Non-AC',
                      style: TextStyle(
                        color: trip.isAc
                            ? const Color(0xFF7966A9)
                            : AppColors.tealDark,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '$boardingStop  →  $destinationUniversity',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 12,
                runSpacing: 7,
                children: [
                  _TripMeta(
                    icon: Icons.star_rounded,
                    text: trip.rating.toStringAsFixed(1),
                    color: AppColors.orange,
                  ),
                  _TripMeta(
                    icon: Icons.schedule_rounded,
                    text: pickup.time,
                    color: AppColors.secondaryText,
                  ),
                  _TripMeta(
                    icon: Icons.timelapse_rounded,
                    text: _durationLabel(duration),
                    color: AppColors.secondaryText,
                  ),
                  _TripMeta(
                    icon: Icons.alt_route_rounded,
                    text: '$stops stops',
                    color: AppColors.secondaryText,
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: AppColors.border),
              ),
              Row(
                children: [
                  Text(
                    'Rs. ${trip.fare}',
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    '/ trip',
                    style: TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 10,
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.circle, size: 8, color: availabilityColor),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      full ? 'Full' : '${trip.availableSeats} seats left',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: availabilityColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.secondaryText,
                    size: 17,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Arrives at $destinationUniversity at ${destination.time}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TripMeta extends StatelessWidget {
  const _TripMeta({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 3),
        Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 38, 18, 50),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(
              color: AppColors.mint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.directions_bus_filled_outlined,
              color: AppColors.teal,
              size: 28,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'No matching buses',
            style: TextStyle(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try another boarding stop, university or filter.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Column(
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
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  const _ComplaintCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.campaign_outlined,
                  color: AppColors.tealDark,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Complaint & feedback',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Report a problem or share a suggestion with the admin',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
