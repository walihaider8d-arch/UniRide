import '../models/bus_trip.dart';

abstract final class MockBusData {
  static const trips = <BusTrip>[
    BusTrip(
      id: 'U01-MORNING',
      busName: 'North City Line',
      busNumber: 'U-01',
      stops: [
        RouteStop(
          name: 'Central Terminal',
          time: '6:00 AM',
          minutesFromStart: 0,
        ),
        RouteStop(name: 'Market Stop', time: '6:15 AM', minutesFromStart: 15),
        RouteStop(name: 'Waddu Stop', time: '6:30 AM', minutesFromStart: 30),
        RouteStop(
          name: 'City University',
          time: '6:55 AM',
          minutesFromStart: 55,
          isUniversity: true,
        ),
        RouteStop(
          name: 'Technology University',
          time: '7:15 AM',
          minutesFromStart: 75,
          isUniversity: true,
        ),
        RouteStop(
          name: 'Medical University',
          time: '7:30 AM',
          minutesFromStart: 90,
          isUniversity: true,
        ),
      ],
      fare: 120,
      availableSeats: 12,
      totalSeats: 40,
      rating: 4.8,
      isAc: true,
    ),
    BusTrip(
      id: 'U02-MORNING',
      busName: 'West Connector',
      busNumber: 'U-02',
      stops: [
        RouteStop(name: 'West Gate', time: '6:05 AM', minutesFromStart: 0),
        RouteStop(name: 'Waddu Stop', time: '6:25 AM', minutesFromStart: 20),
        RouteStop(name: 'Market Stop', time: '6:40 AM', minutesFromStart: 35),
        RouteStop(
          name: 'Arts University',
          time: '7:05 AM',
          minutesFromStart: 60,
          isUniversity: true,
        ),
        RouteStop(
          name: 'City University',
          time: '7:20 AM',
          minutesFromStart: 75,
          isUniversity: true,
        ),
      ],
      fare: 90,
      availableSeats: 8,
      totalSeats: 32,
      rating: 4.6,
      isAc: false,
    ),
    BusTrip(
      id: 'U03-MORNING',
      busName: 'South Link',
      busNumber: 'U-03',
      stops: [
        RouteStop(name: 'South Terminal', time: '6:20 AM', minutesFromStart: 0),
        RouteStop(name: 'Waddu Stop', time: '6:45 AM', minutesFromStart: 25),
        RouteStop(
          name: 'City University',
          time: '7:10 AM',
          minutesFromStart: 50,
          isUniversity: true,
        ),
        RouteStop(
          name: 'Medical University',
          time: '7:25 AM',
          minutesFromStart: 65,
          isUniversity: true,
        ),
      ],
      fare: 100,
      availableSeats: 16,
      totalSeats: 36,
      rating: 4.7,
      isAc: true,
    ),
    BusTrip(
      id: 'U04-MORNING',
      busName: 'Market Express',
      busNumber: 'U-04',
      stops: [
        RouteStop(name: 'Waddu Stop', time: '7:20 AM', minutesFromStart: 0),
        RouteStop(name: 'Market Stop', time: '7:35 AM', minutesFromStart: 15),
        RouteStop(
          name: 'Technology University',
          time: '8:00 AM',
          minutesFromStart: 40,
          isUniversity: true,
        ),
        RouteStop(
          name: 'City University',
          time: '8:15 AM',
          minutesFromStart: 55,
          isUniversity: true,
        ),
      ],
      fare: 80,
      availableSeats: 5,
      totalSeats: 28,
      rating: 4.5,
      isAc: false,
    ),
    BusTrip(
      id: 'U05-MORNING',
      busName: 'DAWOOO',
      busNumber: 'U-05',
      stops: [
        RouteStop(name: 'Central Terminal', time: '6:20 AM', minutesFromStart: 0),
        RouteStop(name: 'Waddu Stop', time: '6:45 AM', minutesFromStart: 25),
        RouteStop(name: 'West Gate', time: '7:00 AM', minutesFromStart: 40),
        RouteStop(
          name: 'Medical University',
          time: '7:10 AM',
          minutesFromStart: 50,
          isUniversity: true,
        ),
      ],
      fare: 100,
      availableSeats: 16,
      totalSeats: 36,
      rating: 4.7,
      isAc: true,
    ),
  ];

  static List<String> get boardingStops => trips
      .expand((trip) => trip.stops)
      .where((stop) => !stop.isUniversity)
      .map((stop) => stop.name)
      .toSet()
      .toList();

  static List<String> get universities => trips
      .expand((trip) => trip.stops)
      .where((stop) => stop.isUniversity)
      .map((stop) => stop.name)
      .toSet()
      .toList();
}
