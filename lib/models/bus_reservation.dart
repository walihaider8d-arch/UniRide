import 'bus_trip.dart';

class BusReservation {
  const BusReservation({
    required this.id,
    required this.tripId,
    required this.boardingStop,
    required this.destinationUniversity,
    required this.totalPrice,
    required this.status,
    required this.paymentStatus,
    required this.confirmationCode,
    required this.expiresAt,
    required this.createdAt,
    this.trip,
  });

  final String id;
  final String tripId;
  final String boardingStop;
  final String destinationUniversity;
  final int totalPrice;
  final String status;
  final String paymentStatus;
  final String confirmationCode;
  final DateTime expiresAt;
  final DateTime createdAt;
  final BusTrip? trip;

  bool get isPendingPayment => status == 'pending_payment';
  bool get isConfirmed => status == 'confirmed';
  bool get isCancelled => status == 'cancelled';
  bool get isExpired => status == 'expired';
  bool get isCompleted => status == 'completed';
  bool get isPaid => paymentStatus == 'paid';

  String get statusLabel {
    return switch (status) {
      'pending_payment' => 'Awaiting payment',
      'confirmed' => 'Confirmed',
      'cancelled' => 'Cancelled',
      'expired' => 'Expired',
      'completed' => 'Completed',
      _ => status,
    };
  }

  String get paymentLabel {
    return switch (paymentStatus) {
      'paid' => 'Paid',
      'unpaid' => 'Unpaid',
      _ => paymentStatus,
    };
  }

  factory BusReservation.fromJson(Map<String, dynamic> json) {
    final tripJson = json['trip'];
    return BusReservation(
      id: json['id'] as String,
      tripId: json['tripId'] as String? ?? '',
      boardingStop: json['boardingStop'] as String? ?? '',
      destinationUniversity: json['destinationUniversity'] as String? ?? '',
      totalPrice: (json['totalPrice'] as num?)?.round() ?? 0,
      status: json['status'] as String? ?? 'pending_payment',
      paymentStatus: json['paymentStatus'] as String? ?? 'unpaid',
      confirmationCode: json['confirmationCode'] as String? ?? '',
      expiresAt:
          DateTime.tryParse(json['expiresAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      trip: tripJson is Map<String, dynamic>
          ? BusTrip.fromJson(tripJson)
          : null,
    );
  }
}
