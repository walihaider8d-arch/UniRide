import 'bus_reservation.dart';
import 'bus_trip.dart';

class AdminUser {
  const AdminUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final DateTime createdAt;

  bool get isAdmin => role == 'admin';

  String get roleLabel => isAdmin ? 'Admin' : 'Passenger';

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Passenger',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'student',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }
}

class AdminReservation {
  const AdminReservation({
    required this.reservation,
    required this.userName,
    required this.userEmail,
  });

  final BusReservation reservation;
  final String userName;
  final String userEmail;

  factory AdminReservation.fromJson(Map<String, dynamic> json) {
    return AdminReservation(
      reservation: BusReservation.fromJson(json),
      userName: json['userName'] as String? ?? 'Unknown user',
      userEmail: json['userEmail'] as String? ?? '',
    );
  }
}

class AdminOverview {
  const AdminOverview({
    required this.students,
    required this.trips,
    required this.reservations,
    required this.confirmed,
    required this.activeHolds,
    required this.revenue,
    required this.currency,
  });

  final int students;
  final int trips;
  final int reservations;
  final int confirmed;
  final int activeHolds;
  final int revenue;
  final String currency;

  factory AdminOverview.fromJson(Map<String, dynamic> json) {
    return AdminOverview(
      students: (json['students'] as num?)?.round() ?? 0,
      trips: (json['trips'] as num?)?.round() ?? 0,
      reservations: (json['reservations'] as num?)?.round() ?? 0,
      confirmed: (json['confirmed'] as num?)?.round() ?? 0,
      activeHolds: (json['activeHolds'] as num?)?.round() ?? 0,
      revenue: (json['revenue'] as num?)?.round() ?? 0,
      currency: json['currency'] as String? ?? 'PKR',
    );
  }
}

class AdminPayment {
  const AdminPayment({
    required this.id,
    required this.reservationId,
    required this.userName,
    required this.userEmail,
    required this.tripName,
    required this.provider,
    required this.amountMinor,
    required this.currency,
    required this.status,
    required this.reservationStatus,
    required this.createdAt,
  });

  final String id;
  final String reservationId;
  final String userName;
  final String userEmail;
  final String tripName;
  final String provider;
  final int amountMinor;
  final String currency;
  final String status;
  final String reservationStatus;
  final DateTime createdAt;

  String get statusLabel {
    return switch (status) {
      'succeeded' => 'Paid',
      'pending' => 'Pending',
      'failed' => 'Failed',
      _ => status,
    };
  }

  String get reservationLabel {
    return switch (reservationStatus) {
      'pending_payment' => 'Payment pending',
      'confirmed' => 'Confirmed',
      'cancelled' => 'Cancelled',
      'expired' => 'Expired',
      'completed' => 'Completed',
      _ => reservationStatus,
    };
  }

  factory AdminPayment.fromJson(Map<String, dynamic> json) {
    return AdminPayment(
      id: json['id'] as String,
      reservationId: json['reservationId'] as String? ?? '',
      userName: json['userName'] as String? ?? 'Unknown user',
      userEmail: json['userEmail'] as String? ?? '',
      tripName: json['tripName'] as String? ?? 'Bus trip',
      provider: json['provider'] as String? ?? 'unknown',
      amountMinor: (json['amount'] as num?)?.round() ?? 0,
      currency: json['currency'] as String? ?? 'PKR',
      status: json['status'] as String? ?? 'pending',
      reservationStatus: json['reservationStatus'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }
}

class AdminFeedback {
  const AdminFeedback({
    required this.id,
    required this.userName,
    required this.userEmail,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String userName;
  final String userEmail;
  final String message;
  final DateTime createdAt;

  factory AdminFeedback.fromJson(Map<String, dynamic> json) {
    return AdminFeedback(
      id: json['id'] as String,
      userName: json['userName'] as String? ?? 'Unknown passenger',
      userEmail: json['userEmail'] as String? ?? '',
      message: json['message'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }
}

class TripDraft {
  const TripDraft({
    required this.busNumber,
    required this.busName,
    required this.fare,
    required this.totalSeats,
    required this.rating,
    required this.isAc,
    required this.stops,
  });

  final String busNumber;
  final String busName;
  final int fare;
  final int totalSeats;
  final double rating;
  final bool isAc;
  final List<RouteStop> stops;

  factory TripDraft.fromTrip(BusTrip trip) {
    return TripDraft(
      busNumber: trip.busNumber,
      busName: trip.busName,
      fare: trip.fare,
      totalSeats: trip.totalSeats,
      rating: trip.rating,
      isAc: trip.isAc,
      stops: trip.stops,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'busNumber': busNumber.trim(),
      'busName': busName.trim(),
      'fare': fare,
      'totalSeats': totalSeats,
      'rating': rating,
      'isAc': isAc,
      'stops': stops.map((stop) => stop.toJson()).toList(),
    };
  }
}
