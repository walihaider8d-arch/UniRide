class RouteStop {
  const RouteStop({
    required this.name,
    required this.time,
    required this.minutesFromStart,
    this.isUniversity = false,
  });

  final String name;
  final String time;
  final int minutesFromStart;
  final bool isUniversity;
}

class BusTrip {
  const BusTrip({
    required this.id,
    required this.busName,
    required this.busNumber,
    required this.stops,
    required this.fare,
    required this.availableSeats,
    required this.totalSeats,
    required this.rating,
    required this.isAc,
  });

  final String id;
  final String busName;
  final String busNumber;
  final List<RouteStop> stops;
  final int fare;
  final int availableSeats;
  final int totalSeats;
  final double rating;
  final bool isAc;

  RouteStop? stopAt(String name) {
    for (final stop in stops) {
      if (stop.name == name) return stop;
    }
    return null;
  }

  bool servesJourney(String boardingStop, String university) {
    final start = stopAt(boardingStop);
    final destination = stopAt(university);
    return start != null &&
        destination != null &&
        destination.minutesFromStart > start.minutesFromStart;
  }

  int travelMinutes(String boardingStop, String university) {
    final start = stopAt(boardingStop);
    final destination = stopAt(university);
    if (start == null || destination == null) return 0;
    return destination.minutesFromStart - start.minutesFromStart;
  }

  int stopCountBetween(String boardingStop, String university) {
    final startIndex = stops.indexWhere((stop) => stop.name == boardingStop);
    final destinationIndex = stops.indexWhere(
      (stop) => stop.name == university,
    );
    if (startIndex < 0 || destinationIndex <= startIndex) return 0;
    return destinationIndex - startIndex;
  }

  BusTrip copyWith({int? availableSeats}) {
    return BusTrip(
      id: id,
      busName: busName,
      busNumber: busNumber,
      stops: stops,
      fare: fare,
      availableSeats: availableSeats ?? this.availableSeats,
      totalSeats: totalSeats,
      rating: rating,
      isAc: isAc,
    );
  }
}
