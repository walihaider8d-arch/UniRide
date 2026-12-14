import type {
  AdminFeedback,
  AdminPayment,
  AdminReservation,
  NewTrip,
  PasswordResetRecord,
  Feedback as UserFeedback,
  Payment,
  PaymentWithReservation,
  Reservation,
  ReservationWithTrip,
  SettlementResult,
  Trip,
  User,
} from '../types.js';

export interface Repository {
  createUser(user: User): Promise<User>;
  findUserByEmail(email: string): Promise<User | null>;
  findUserById(id: string): Promise<User | null>;
  listUsers(): Promise<User[]>;
  listAdminUserIds(): Promise<string[]>;
  deleteUser(id: string): Promise<boolean>;
  updateUserPassword(userId: string, passwordHash: string): Promise<boolean>;

  upsertPasswordReset(
    email: string,
    otpHash: string,
    expiresAt: Date,
    sentAt: Date,
  ): Promise<void>;
  getPasswordReset(email: string): Promise<PasswordResetRecord | null>;
  incrementPasswordResetAttempts(email: string): Promise<void>;
  deletePasswordReset(email: string): Promise<boolean>;

  addDeviceToken(userId: string, token: string, platform: string): Promise<void>;
  removeDeviceToken(userId: string, token: string): Promise<void>;
  listDeviceTokens(userIds: string[]): Promise<string[]>;
  removeDeviceTokens(tokens: string[]): Promise<void>;

  listTrips(): Promise<Trip[]>;
  getTrip(id: string): Promise<Trip | null>;
  createTrip(input: NewTrip): Promise<Trip>;
  updateTrip(id: string, input: NewTrip): Promise<Trip | null>;
  deleteTrip(id: string): Promise<boolean>;

  createReservationHold(input: {
    userId: string;
    tripId: string;
    boardingStop: string;
    destinationUniversity: string;
    totalPrice: number;
    expiresAt: Date;
  }): Promise<Reservation>;
  listReservations(userId: string): Promise<ReservationWithTrip[]>;
  listAllReservations(): Promise<AdminReservation[]>;
  getReservation(userId: string, id: string): Promise<ReservationWithTrip | null>;
  getReservationById(id: string): Promise<Reservation | null>;
  cancelReservation(
    id: string,
  ): Promise<{ reservation: Reservation; changed: boolean } | null>;
  expirePendingReservations(now: Date): Promise<Reservation[]>;

  createOrGetPayment(payment: Payment): Promise<Payment>;
  savePayment(payment: Payment): Promise<Payment>;
  getPayment(id: string): Promise<Payment | null>;
  getPaymentByReservation(reservationId: string): Promise<Payment | null>;
  listAllPayments(): Promise<AdminPayment[]>;
  findPaymentByTracker(tracker: string): Promise<PaymentWithReservation | null>;
  settlePayment(
    tracker: string,
    amount: number,
    currency: string,
    rawPayload: Record<string, unknown>,
  ): Promise<SettlementResult | null>;
  failPayment(
    tracker: string,
    rawPayload: Record<string, unknown> | null,
  ): Promise<{ payment: Payment; reservation: Reservation; trip: Trip } | null>;

  insertWebhookEvent(
    eventId: string,
    payload: Record<string, unknown>,
  ): Promise<{ inserted: boolean; processed: boolean }>;
  markWebhookProcessed(eventId: string): Promise<void>;

  addFeedback(userId: string, message: string): Promise<UserFeedback>;
  listAllFeedback(): Promise<AdminFeedback[]>;

  close(): Promise<void>;
}
