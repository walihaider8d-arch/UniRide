import 'bus_trip.dart';

class BusReservation {
  const BusReservation({
    required this.confirmationCode,
    required this.trip,
    required this.boardingStop,
    required this.destinationUniversity,
  });

  final String confirmationCode;
  final BusTrip trip;
  final String boardingStop;
  final String destinationUniversity;
}
