import { randomUUID } from 'node:crypto';
import { AppError, PaymentVerificationError } from '../errors.js';
import type { PaymentGateway } from '../payments/index.js';
import type { Repository } from '../store/types.js';
import type { Payment, Reservation, ReservationWithTrip, Trip } from '../types.js';
import type { PushPayload, PushService } from './push.js';

export class BookingService {
  constructor(
    private readonly repo: Repository,
    private readonly gateway: PaymentGateway,
    private readonly options: {
      holdMinutes: number;
      currency: string;
      push?: PushService;
    },
  ) {}

  private notifyUser(userId: string, payload: PushPayload) {
    void this.options.push?.toUser(userId, payload);
  }

  private notifyAdmins(payload: PushPayload) {
    void this.options.push?.toAdmins(payload);
  }

  private async reapExpired(now = new Date()) {
    const expired = await this.repo.expirePendingReservations(now);
    if (expired.length === 0) return;
    const trips = new Map<string, Trip | null>();
    for (const reservation of expired) {
      let trip = trips.get(reservation.tripId);
      if (trip === undefined) {
        trip = await this.repo.getTrip(reservation.tripId);
        trips.set(reservation.tripId, trip);
      }
      this.notifyUser(reservation.userId, {
        title: 'Reservation expired',
        body: `${trip?.busName ?? 'Your bus'}: the payment hold ran out and the seat was released.`,
        data: { type: 'reservation', reservationId: reservation.id },
      });
    }
  }

  private notifyConfirmed(payment: Payment, reservation: Reservation, trip: Trip) {
    const amount = `Rs. ${Math.round(payment.amount / 100)}`;
    this.notifyUser(reservation.userId, {
      title: 'Reservation confirmed',
      body: `${amount} paid for ${trip.busName} (${trip.busNumber}). Your seat is confirmed. Code ${reservation.confirmationCode}.`,
      data: { type: 'reservation', reservationId: reservation.id },
    });
    void this.repo
      .findUserById(reservation.userId)
      .then((user) => {
        const passengerName = user?.name.trim() || 'A passenger';
        this.notifyAdmins({
          title: 'Payment received',
          body: `${passengerName} paid ${amount} for ${trip.busName} (${trip.busNumber}). Code ${reservation.confirmationCode}.`,
          data: { type: 'reservation', reservationId: reservation.id },
        });
      })
      .catch(() => undefined);
  }

  private notifyPaymentFailed(payment: Payment, reservation: Reservation, trip: Trip) {
    this.notifyUser(reservation.userId, {
      title: 'Payment failed',
      body: `Your ${payment.currency} payment for ${trip.busName} did not go through. Try again before the hold expires.`,
      data: { type: 'payment', reservationId: reservation.id },
    });
  }

  async listTrips() {
    return this.repo.listTrips();
  }

  async getTrip(id: string) {
    const trip = await this.repo.getTrip(id);
    if (!trip) throw new AppError(404, 'Bus trip not found', 'TRIP_NOT_FOUND');
    return trip;
  }

  async createReservation(
    userId: string,
    input: { tripId: string; boardingStop: string; destinationUniversity: string },
  ): Promise<ReservationWithTrip> {
    await this.reapExpired();
    const trip = await this.repo.getTrip(input.tripId);
    if (!trip) throw new AppError(404, 'Bus trip not found', 'TRIP_NOT_FOUND');
    const boardingIndex = trip.stops.findIndex(
      (stop) => !stop.isUniversity && stop.name === input.boardingStop,
    );
    const destinationIndex = trip.stops.findIndex(
      (stop) => stop.isUniversity && stop.name === input.destinationUniversity,
    );
    if (boardingIndex === -1) {
      throw new AppError(400, 'That boarding stop is not on this trip', 'INVALID_BOARDING_STOP');
    }
    if (destinationIndex === -1) {
      throw new AppError(
        400,
        'That university is not served by this trip',
        'INVALID_DESTINATION',
      );
    }
    if (destinationIndex <= boardingIndex) {
      throw new AppError(400, 'Choose a university after the boarding stop', 'INVALID_JOURNEY');
    }
    if (trip.availableSeats <= 0) {
      throw new AppError(409, 'No seats are left on this bus', 'NO_SEATS');
    }

    const now = new Date();
    const expiresAt = new Date(now.getTime() + this.options.holdMinutes * 60_000);
    const reservation = await this.repo.createReservationHold({
      userId,
      tripId: trip.id,
      boardingStop: input.boardingStop,
      destinationUniversity: input.destinationUniversity,
      totalPrice: trip.fare,
      expiresAt,
    });
    const updatedTrip = await this.repo.getTrip(trip.id);
    const passenger = await this.repo.findUserById(userId);
    const passengerName = passenger?.name.trim() || 'A passenger';
    this.notifyAdmins({
      title: 'New reservation',
      body: `${passengerName} reserved ${trip.busName} (${trip.busNumber}) — awaiting payment.`,
      data: { type: 'reservation', reservationId: reservation.id },
    });
    return { ...reservation, trip: updatedTrip ?? trip };
  }

  async listReservations(userId: string): Promise<ReservationWithTrip[]> {
    await this.reapExpired();
    return this.repo.listReservations(userId);
  }

  async getReservation(userId: string, id: string): Promise<ReservationWithTrip> {
    await this.reapExpired();
    const reservation = await this.repo.getReservation(userId, id);
    if (!reservation) throw new AppError(404, 'Reservation not found', 'RESERVATION_NOT_FOUND');
    return reservation;
  }

  async cancelReservation(userId: string, id: string) {
    await this.reapExpired();
    const reservation = await this.repo.getReservation(userId, id);
    if (!reservation) throw new AppError(404, 'Reservation not found', 'RESERVATION_NOT_FOUND');
    if (reservation.status === 'cancelled' || reservation.status === 'expired') {
      return { reservation, alreadyCancelled: true };
    }
    if (reservation.status === 'completed') {
      throw new AppError(409, 'Completed reservations cannot be cancelled', 'RESERVATION_COMPLETED');
    }
    const result = await this.repo.cancelReservation(id);
    if (!result) throw new AppError(404, 'Reservation not found', 'RESERVATION_NOT_FOUND');
    if (!result.changed) {
      return { reservation, alreadyCancelled: true };
    }
    const trip = (await this.repo.getTrip(result.reservation.tripId)) ?? reservation.trip;
    this.notifyUser(userId, {
      title: 'Reservation cancelled',
      body: `${trip.busName}: reservation ${result.reservation.confirmationCode} was cancelled and the seat released.`,
      data: { type: 'reservation', reservationId: result.reservation.id },
    });
    const payment = await this.repo.getPaymentByReservation(id);
    if (payment && payment.status === 'pending') {
      payment.status = 'failed';
      payment.updatedAt = new Date();
      await this.repo.savePayment(payment);
    }
    return {
      reservation: { ...result.reservation, trip },
      alreadyCancelled: false,
    };
  }

  async createCheckout(userId: string, reservationId: string) {
    await this.reapExpired();
    const reservation = await this.repo.getReservation(userId, reservationId);
    if (!reservation) throw new AppError(404, 'Reservation not found', 'RESERVATION_NOT_FOUND');
    if (reservation.status !== 'pending_payment') {
      throw new AppError(409, `Reservation is ${reservation.status}`, 'RESERVATION_NOT_PAYABLE');
    }
    if (reservation.expiresAt.getTime() <= Date.now()) {
      throw new AppError(409, 'This payment hold has expired', 'HOLD_EXPIRED');
    }
    const user = await this.repo.findUserById(userId);
    if (!user) throw new AppError(401, 'User account not found', 'USER_NOT_FOUND');

    let payment = await this.repo.getPaymentByReservation(reservationId);
    if (payment?.status === 'succeeded') {
      throw new AppError(409, 'This reservation is already paid', 'ALREADY_PAID');
    }
    if (payment?.status === 'pending' && payment.checkoutUrl) {
      // Mock tracker state is in memory and disappears when the dev server restarts.
      const staleMockCheckout =
        this.gateway.provider === 'mock' &&
        payment.tracker !== null &&
        (await this.gateway.fetchStatus(payment.tracker)).state === 'TRACKER_NOT_FOUND';
      if (!staleMockCheckout) {
        return { payment, reservation, checkoutUrl: payment.checkoutUrl };
      }
    }

    const now = new Date();
    if (!payment) {
      const draft: Payment = {
        id: randomUUID(),
        reservationId,
        userId,
        provider: this.gateway.provider,
        tracker: null,
        amount: Math.round(reservation.totalPrice * 100),
        currency: this.options.currency.toUpperCase(),
        status: 'pending',
        checkoutUrl: null,
        rawPayload: null,
        createdAt: now,
        updatedAt: now,
      };
      payment = await this.repo.createOrGetPayment(draft);
    }
    if (payment.status === 'succeeded') {
      throw new AppError(409, 'This reservation is already paid', 'ALREADY_PAID');
    }
    payment.status = 'pending';
    payment.updatedAt = now;
    payment = await this.repo.savePayment(payment);

    let checkout;
    try {
      checkout = await this.gateway.createCheckout({ payment, reservation, user });
    } catch (error) {
      payment.status = 'failed';
      payment.rawPayload = {
        checkoutError: error instanceof Error ? error.message : 'Unknown payment error',
      };
      payment.updatedAt = new Date();
      await this.repo.savePayment(payment);
      throw error;
    }

    payment.tracker = checkout.tracker;
    payment.checkoutUrl = checkout.checkoutUrl;
    payment.rawPayload = checkout.providerPayload;
    payment.updatedAt = new Date();
    payment = await this.repo.savePayment(payment);
    return { payment, reservation, checkoutUrl: checkout.checkoutUrl };
  }

  async refreshPaymentStatus(userId: string, paymentId: string) {
    await this.reapExpired();
    const payment = await this.repo.getPayment(paymentId);
    if (!payment || payment.userId !== userId) {
      throw new AppError(404, 'Payment not found', 'PAYMENT_NOT_FOUND');
    }
    if (!payment.tracker) {
      throw new AppError(409, 'Payment checkout has not been created', 'NO_PAYMENT_TRACKER');
    }
    if (payment.status !== 'pending') {
      const reservation = await this.repo.getReservation(userId, payment.reservationId);
      return { payment, reservation };
    }

    const status = await this.gateway.fetchStatus(payment.tracker);
    if (status.success) {
      if (status.amount === null || status.currency === null) {
        throw new PaymentVerificationError('Gateway status did not include amount and currency');
      }
      const settlement = await this.repo.settlePayment(
        payment.tracker,
        status.amount,
        status.currency,
        status.payload,
      );
      if (!settlement) {
        const latest = await this.repo.getPayment(payment.id);
        const reservation = await this.repo.getReservation(userId, payment.reservationId);
        return { payment: latest ?? payment, reservation };
      }
      if (settlement.changed) {
        this.notifyConfirmed(settlement.payment, settlement.reservation, settlement.trip);
      }
      return {
        payment: settlement.payment,
        reservation: { ...settlement.reservation, trip: settlement.trip },
      };
    }
    if (status.failed) {
      const failed = await this.repo.failPayment(payment.tracker, status.payload);
      if (failed) {
        this.notifyPaymentFailed(failed.payment, failed.reservation, failed.trip);
        return {
          payment: failed.payment,
          reservation: { ...failed.reservation, trip: failed.trip },
        };
      }
      const latest = await this.repo.getPayment(payment.id);
      const reservation = await this.repo.getReservation(userId, payment.reservationId);
      return { payment: latest ?? payment, reservation };
    }
    const reservation = await this.repo.getReservation(userId, payment.reservationId);
    return { payment, reservation };
  }

  async handleWebhook(rawBody: string, signature: string | undefined) {
    const event = await this.gateway.verifyWebhook(rawBody, signature);
    if (!event.tracker) {
      throw new PaymentVerificationError('Webhook event has no payment tracker');
    }
    const stored = await this.repo.insertWebhookEvent(event.eventId, event.payload);
    if (!stored.inserted && stored.processed) return { duplicate: true };

    if (event.type === 'payment.succeeded') {
      const status = await this.gateway.fetchStatus(event.tracker);
      const amount = status.amount ?? event.amount;
      const currency = status.currency ?? event.currency;
      if (!status.success || amount === null || currency === null) {
        throw new AppError(502, 'Payment is not confirmed by the gateway yet', 'PAYMENT_NOT_SETTLED');
      }
      const settlement = await this.repo.settlePayment(
        event.tracker,
        amount,
        currency,
        status.payload,
      );
      if (settlement?.changed) {
        this.notifyConfirmed(settlement.payment, settlement.reservation, settlement.trip);
      }
    } else if (event.type === 'payment.failed') {
      const found = await this.repo.findPaymentByTracker(event.tracker);
      if (found) {
        const failed = await this.repo.failPayment(event.tracker, event.payload);
        if (failed) this.notifyPaymentFailed(failed.payment, failed.reservation, failed.trip);
      }
    }

    await this.repo.markWebhookProcessed(event.eventId);
    return { duplicate: false };
  }
}
