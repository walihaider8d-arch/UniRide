export type UserRole = 'student' | 'admin';

export interface User {
  id: string;
  name: string;
  email: string;
  passwordHash: string;
  role: UserRole;
  createdAt: Date;
}

export interface PasswordResetRecord {
  email: string;
  otpHash: string;
  expiresAt: Date;
  attempts: number;
  sentAt: Date;
}

export interface RouteStop {
  name: string;
  time: string;
  minutesFromStart: number;
  isUniversity: boolean;
}

export interface Trip {
  id: string;
  busNumber: string;
  busName: string;
  fare: number;
  totalSeats: number;
  availableSeats: number;
  rating: number;
  isAc: boolean;
  stops: RouteStop[];
  createdAt: Date;
}

export interface NewTrip {
  busNumber: string;
  busName: string;
  fare: number;
  totalSeats: number;
  availableSeats?: number;
  rating: number;
  isAc: boolean;
  stops: RouteStop[];
}

export type ReservationStatus =
  | 'pending_payment'
  | 'confirmed'
  | 'cancelled'
  | 'expired'
  | 'completed';

export type ReservationPaymentStatus = 'unpaid' | 'paid';

export interface Reservation {
  id: string;
  userId: string;
  tripId: string;
  boardingStop: string;
  destinationUniversity: string;
  totalPrice: number;
  status: ReservationStatus;
  paymentStatus: ReservationPaymentStatus;
  confirmationCode: string;
  expiresAt: Date;
  createdAt: Date;
}

export type GatewayPaymentStatus = 'pending' | 'succeeded' | 'failed';

export interface Payment {
  id: string;
  reservationId: string;
  userId: string;
  provider: string;
  tracker: string | null;
  amount: number;
  currency: string;
  status: GatewayPaymentStatus;
  checkoutUrl: string | null;
  rawPayload: Record<string, unknown> | null;
  createdAt: Date;
  updatedAt: Date;
}

export interface WebhookEventRecord {
  eventId: string;
  payload: Record<string, unknown>;
  processed: boolean;
  createdAt: Date;
}

export interface ReservationWithTrip extends Reservation {
  trip: Trip;
}

export interface PaymentWithReservation {
  payment: Payment;
  reservation: Reservation;
}

export interface AdminReservation extends ReservationWithTrip {
  userName: string;
  userEmail: string;
}

export interface AdminPayment extends Payment {
  userName: string;
  userEmail: string;
  tripName: string;
  reservationStatus: Reservation['status'];
}

export interface Feedback {
  id: string;
  userId: string;
  message: string;
  createdAt: Date;
}

export interface AdminFeedback extends Feedback {
  userName: string;
  userEmail: string;
}

export interface SettlementResult {
  payment: Payment;
  reservation: Reservation;
  trip: Trip;
  changed: boolean;
}
