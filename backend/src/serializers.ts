import type { AdminPayment, Payment, Reservation, ReservationWithTrip, Trip, User } from './types.js';

export function publicUser(user: User) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    role: user.role,
    createdAt: user.createdAt,
  };
}

export function publicTrip(trip: Trip) {
  return {
    id: trip.id,
    busName: trip.busName,
    busNumber: trip.busNumber,
    fare: trip.fare,
    availableSeats: trip.availableSeats,
    totalSeats: trip.totalSeats,
    rating: trip.rating,
    isAc: trip.isAc,
    stops: trip.stops,
  };
}

function publicReservationBase(reservation: Reservation) {
  return {
    id: reservation.id,
    tripId: reservation.tripId,
    boardingStop: reservation.boardingStop,
    destinationUniversity: reservation.destinationUniversity,
    totalPrice: reservation.totalPrice,
    status: reservation.status,
    paymentStatus: reservation.paymentStatus,
    confirmationCode: reservation.confirmationCode,
    expiresAt: reservation.expiresAt,
    createdAt: reservation.createdAt,
  };
}

export function publicReservation(reservation: Reservation | ReservationWithTrip) {
  const base = publicReservationBase(reservation);
  if ('trip' in reservation && reservation.trip) {
    return { ...base, trip: publicTrip(reservation.trip) };
  }
  return base;
}

export function publicPayment(payment: Payment) {
  return {
    id: payment.id,
    reservationId: payment.reservationId,
    amount: payment.amount,
    currency: payment.currency,
    status: payment.status,
    checkoutUrl: payment.checkoutUrl,
    createdAt: payment.createdAt,
    updatedAt: payment.updatedAt,
  };
}

export function adminPayment(payment: AdminPayment) {
  return {
    id: payment.id,
    reservationId: payment.reservationId,
    userId: payment.userId,
    userName: payment.userName,
    userEmail: payment.userEmail,
    tripName: payment.tripName,
    provider: payment.provider,
    amount: payment.amount,
    currency: payment.currency,
    status: payment.status,
    reservationStatus: payment.reservationStatus,
    createdAt: payment.createdAt,
    updatedAt: payment.updatedAt,
  };
}
