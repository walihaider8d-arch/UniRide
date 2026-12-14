import { randomInt } from 'node:crypto';
import pg from 'pg';
import { AppError, PaymentVerificationError } from '../errors.js';
import type {
  AdminFeedback,
  AdminPayment,
  AdminReservation,
  Feedback,
  GatewayPaymentStatus,
  NewTrip,
  PasswordResetRecord,
  Payment,
  PaymentWithReservation,
  Reservation,
  ReservationPaymentStatus,
  ReservationStatus,
  ReservationWithTrip,
  RouteStop,
  SettlementResult,
  Trip,
  User,
  UserRole,
} from '../types.js';
import { pgPoolConfig } from './connection.js';
import type { Repository } from './types.js';

type Queryable = pg.Pool | pg.PoolClient;

interface UserRow {
  id: string;
  name: string;
  email: string;
  password_hash: string;
  role: UserRole;
  created_at: Date | string;
}

interface TripRow {
  id: string;
  bus_number: string;
  bus_name: string;
  fare: number;
  total_seats: number;
  available_seats: number;
  rating: number;
  is_ac: boolean;
  created_at: Date | string;
}

interface StopRow {
  trip_id: string;
  position: number;
  name: string;
  time: string;
  minutes_from_start: number;
  is_university: boolean;
}

interface ReservationRow {
  id: string;
  user_id: string;
  trip_id: string;
  boarding_stop: string;
  destination_university: string;
  total_price: number;
  status: ReservationStatus;
  payment_status: ReservationPaymentStatus;
  confirmation_code: string;
  expires_at: Date | string;
  created_at: Date | string;
  user_name?: string;
  user_email?: string;
}

interface PaymentRow {
  id: string;
  reservation_id: string;
  user_id: string;
  provider: string;
  tracker: string | null;
  amount: string | number;
  currency: string;
  status: GatewayPaymentStatus;
  checkout_url: string | null;
  raw_payload: Record<string, unknown> | null;
  created_at: Date | string;
  updated_at: Date | string;
  user_name?: string;
  user_email?: string;
  trip_name?: string;
  reservation_status?: ReservationStatus;
}

interface FeedbackRow {
  id: string;
  user_id: string;
  message: string;
  created_at: Date | string;
  user_name?: string;
  user_email?: string;
}

interface TrackerRow extends PaymentRow {
  r_trip_id: string;
  boarding_stop: string;
  destination_university: string;
  total_price: number;
  r_status: ReservationStatus;
  payment_status: ReservationPaymentStatus;
  confirmation_code: string;
  expires_at: Date | string;
  r_created_at: Date | string;
}

function mapUser(row: UserRow): User {
  return {
    id: row.id,
    name: row.name,
    email: row.email,
    passwordHash: row.password_hash,
    role: row.role,
    createdAt: new Date(row.created_at),
  };
}

function mapStop(row: StopRow): RouteStop {
  return {
    name: row.name,
    time: row.time,
    minutesFromStart: Number(row.minutes_from_start),
    isUniversity: Boolean(row.is_university),
  };
}

function mapTrip(row: TripRow, stops: RouteStop[]): Trip {
  return {
    id: row.id,
    busNumber: row.bus_number,
    busName: row.bus_name,
    fare: Number(row.fare),
    totalSeats: Number(row.total_seats),
    availableSeats: Number(row.available_seats),
    rating: Number(row.rating),
    isAc: Boolean(row.is_ac),
    stops,
    createdAt: new Date(row.created_at),
  };
}

function mapReservation(row: ReservationRow): Reservation {
  return {
    id: row.id,
    userId: row.user_id,
    tripId: row.trip_id,
    boardingStop: row.boarding_stop,
    destinationUniversity: row.destination_university,
    totalPrice: Number(row.total_price),
    status: row.status,
    paymentStatus: row.payment_status,
    confirmationCode: row.confirmation_code,
    expiresAt: new Date(row.expires_at),
    createdAt: new Date(row.created_at),
  };
}

function mapPayment(row: PaymentRow): Payment {
  return {
    id: row.id,
    reservationId: row.reservation_id,
    userId: row.user_id,
    provider: row.provider,
    tracker: row.tracker,
    amount: Number(row.amount),
    currency: row.currency.trim(),
    status: row.status,
    checkoutUrl: row.checkout_url,
    rawPayload: row.raw_payload,
    createdAt: new Date(row.created_at),
    updatedAt: new Date(row.updated_at),
  };
}

function mapFeedback(row: FeedbackRow): Feedback {
  return {
    id: row.id,
    userId: row.user_id,
    message: row.message,
    createdAt: new Date(row.created_at),
  };
}

export class PostgresRepository implements Repository {
  private readonly pool: pg.Pool;

  constructor(connectionString: string) {
    this.pool = new pg.Pool(pgPoolConfig(connectionString));
  }

  private async transaction<T>(fn: (client: pg.PoolClient) => Promise<T>): Promise<T> {
    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      const result = await fn(client);
      await client.query('COMMIT');
      return result;
    } catch (error) {
      await client.query('ROLLBACK').catch(() => undefined);
      throw error;
    } finally {
      client.release();
    }
  }

  private async getTripWith(client: Queryable, id: string): Promise<Trip | null> {
    const tripResult = await client.query<TripRow>('SELECT * FROM trips WHERE id = $1', [id]);
    if ((tripResult.rowCount ?? 0) === 0) return null;
    const stopsResult = await client.query<StopRow>(
      'SELECT * FROM trip_stops WHERE trip_id = $1 ORDER BY position',
      [id],
    );
    return mapTrip(tripResult.rows[0], stopsResult.rows.map(mapStop));
  }

  private async attachTrips(
    client: Queryable,
    rows: ReservationRow[],
  ): Promise<ReservationWithTrip[]> {
    if (rows.length === 0) return [];
    const tripIds = [...new Set(rows.map((row) => row.trip_id))];
    const tripsResult = await client.query<TripRow>(
      'SELECT * FROM trips WHERE id = ANY($1::uuid[])',
      [tripIds],
    );
    const stopsResult = await client.query<StopRow>(
      'SELECT * FROM trip_stops WHERE trip_id = ANY($1::uuid[]) ORDER BY trip_id, position',
      [tripIds],
    );
    const stopsByTrip = new Map<string, RouteStop[]>();
    for (const stop of stopsResult.rows) {
      const list = stopsByTrip.get(stop.trip_id) ?? [];
      list.push(mapStop(stop));
      stopsByTrip.set(stop.trip_id, list);
    }
    const tripsById = new Map<string, Trip>();
    for (const trip of tripsResult.rows) {
      tripsById.set(trip.id, mapTrip(trip, stopsByTrip.get(trip.id) ?? []));
    }
    return rows.map((row) => ({
      ...mapReservation(row),
      trip: tripsById.get(row.trip_id)!,
    }));
  }

  async createUser(user: User): Promise<User> {
    const result = await this.pool.query<UserRow>(
      `INSERT INTO users (id, name, email, password_hash, role, created_at)
       VALUES ($1, $2, $3, $4, $5, $6) RETURNING *`,
      [user.id, user.name, user.email, user.passwordHash, user.role, user.createdAt],
    );
    return mapUser(result.rows[0]);
  }

  async findUserByEmail(email: string): Promise<User | null> {
    const result = await this.pool.query<UserRow>(
      'SELECT * FROM users WHERE lower(email) = lower($1)',
      [email],
    );
    return result.rows[0] ? mapUser(result.rows[0]) : null;
  }

  async findUserById(id: string): Promise<User | null> {
    const result = await this.pool.query<UserRow>('SELECT * FROM users WHERE id = $1', [id]);
    return result.rows[0] ? mapUser(result.rows[0]) : null;
  }

  async listUsers(): Promise<User[]> {
    const result = await this.pool.query<UserRow>('SELECT * FROM users ORDER BY created_at DESC');
    return result.rows.map(mapUser);
  }

  async listAdminUserIds(): Promise<string[]> {
    const result = await this.pool.query<{ id: string }>(
      "SELECT id FROM users WHERE role = 'admin'",
    );
    return result.rows.map((row) => row.id);
  }

  async deleteUser(id: string): Promise<boolean> {
    const result = await this.pool.query('DELETE FROM users WHERE id = $1', [id]);
    return (result.rowCount ?? 0) > 0;
  }

  async updateUserPassword(userId: string, passwordHash: string): Promise<boolean> {
    const result = await this.pool.query(
      'UPDATE users SET password_hash = $2 WHERE id = $1',
      [userId, passwordHash],
    );
    return (result.rowCount ?? 0) > 0;
  }

  async upsertPasswordReset(
    email: string,
    otpHash: string,
    expiresAt: Date,
    sentAt: Date,
  ): Promise<void> {
    await this.pool.query(
      `INSERT INTO password_resets (email, otp_hash, expires_at, attempts, sent_at)
       VALUES ($1, $2, $3, 0, $4)
       ON CONFLICT (email) DO UPDATE SET
         otp_hash = EXCLUDED.otp_hash,
         expires_at = EXCLUDED.expires_at,
         attempts = 0,
         sent_at = EXCLUDED.sent_at`,
      [email, otpHash, expiresAt, sentAt],
    );
  }

  async getPasswordReset(email: string): Promise<PasswordResetRecord | null> {
    const result = await this.pool.query('SELECT * FROM password_resets WHERE email = $1', [email]);
    const row = result.rows[0];
    if (!row) return null;
    return {
      email: String(row.email),
      otpHash: String(row.otp_hash),
      expiresAt: new Date(String(row.expires_at)),
      attempts: Number(row.attempts),
      sentAt: new Date(String(row.sent_at)),
    };
  }

  async incrementPasswordResetAttempts(email: string): Promise<void> {
    await this.pool.query(
      'UPDATE password_resets SET attempts = attempts + 1 WHERE email = $1',
      [email],
    );
  }

  async deletePasswordReset(email: string): Promise<boolean> {
    const result = await this.pool.query('DELETE FROM password_resets WHERE email = $1', [email]);
    return (result.rowCount ?? 0) > 0;
  }

  async addDeviceToken(userId: string, token: string, platform: string): Promise<void> {
    await this.pool.query(
      `INSERT INTO device_tokens (token, user_id, platform)
       VALUES ($1, $2, $3)
       ON CONFLICT (token, user_id) DO UPDATE SET
         platform = EXCLUDED.platform,
         updated_at = now()`,
      [token, userId, platform],
    );
  }

  async removeDeviceToken(userId: string, token: string): Promise<void> {
    await this.pool.query('DELETE FROM device_tokens WHERE token = $1 AND user_id = $2', [
      token,
      userId,
    ]);
  }

  async listDeviceTokens(userIds: string[]): Promise<string[]> {
    if (userIds.length === 0) return [];
    const result = await this.pool.query<{ token: string }>(
      'SELECT token FROM device_tokens WHERE user_id = ANY($1::uuid[])',
      [userIds],
    );
    return result.rows.map((row) => row.token);
  }

  async removeDeviceTokens(tokens: string[]): Promise<void> {
    if (tokens.length === 0) return;
    await this.pool.query('DELETE FROM device_tokens WHERE token = ANY($1::text[])', [tokens]);
  }

  async listTrips(): Promise<Trip[]> {
    const tripsResult = await this.pool.query<TripRow>('SELECT * FROM trips ORDER BY bus_number');
    if (tripsResult.rows.length === 0) return [];
    const stopsResult = await this.pool.query<StopRow>(
      'SELECT * FROM trip_stops ORDER BY trip_id, position',
    );
    const stopsByTrip = new Map<string, RouteStop[]>();
    for (const stop of stopsResult.rows) {
      const list = stopsByTrip.get(stop.trip_id) ?? [];
      list.push(mapStop(stop));
      stopsByTrip.set(stop.trip_id, list);
    }
    return tripsResult.rows.map((trip) => mapTrip(trip, stopsByTrip.get(trip.id) ?? []));
  }

  async getTrip(id: string): Promise<Trip | null> {
    return this.getTripWith(this.pool, id);
  }

  async createTrip(input: NewTrip): Promise<Trip> {
    return this.transaction(async (client) => {
      const totalSeats = input.totalSeats;
      const availableSeats = Math.min(input.availableSeats ?? totalSeats, totalSeats);
      const result = await client.query<TripRow>(
        `INSERT INTO trips (bus_number, bus_name, fare, total_seats, available_seats, rating, is_ac)
         VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *`,
        [
          input.busNumber,
          input.busName,
          input.fare,
          totalSeats,
          availableSeats,
          input.rating,
          input.isAc,
        ],
      );
      const tripRow = result.rows[0];
      for (const [index, stop] of input.stops.entries()) {
        await client.query(
          `INSERT INTO trip_stops (trip_id, position, name, time, minutes_from_start, is_university)
           VALUES ($1, $2, $3, $4, $5, $6)`,
          [
            tripRow.id,
            index,
            stop.name,
            stop.time,
            stop.minutesFromStart,
            stop.isUniversity,
          ],
        );
      }
      return mapTrip(tripRow, input.stops);
    });
  }

  async updateTrip(id: string, input: NewTrip): Promise<Trip | null> {
    return this.transaction(async (client) => {
      const result = await client.query<TripRow>(
        `UPDATE trips SET
           bus_number = $2,
           bus_name = $3,
           fare = $4,
           total_seats = $5,
           available_seats = LEAST(COALESCE($6::integer, available_seats), $5::integer),
           rating = $7,
           is_ac = $8
         WHERE id = $1 RETURNING *`,
        [
          id,
          input.busNumber,
          input.busName,
          input.fare,
          input.totalSeats,
          input.availableSeats ?? null,
          input.rating,
          input.isAc,
        ],
      );
      if ((result.rowCount ?? 0) === 0) return null;
      await client.query('DELETE FROM trip_stops WHERE trip_id = $1', [id]);
      for (const [index, stop] of input.stops.entries()) {
        await client.query(
          `INSERT INTO trip_stops (trip_id, position, name, time, minutes_from_start, is_university)
           VALUES ($1, $2, $3, $4, $5, $6)`,
          [id, index, stop.name, stop.time, stop.minutesFromStart, stop.isUniversity],
        );
      }
      return mapTrip(result.rows[0], input.stops);
    });
  }

  async deleteTrip(id: string): Promise<boolean> {
    const result = await this.pool.query('DELETE FROM trips WHERE id = $1', [id]);
    return (result.rowCount ?? 0) > 0;
  }

  async createReservationHold(input: {
    userId: string;
    tripId: string;
    boardingStop: string;
    destinationUniversity: string;
    totalPrice: number;
    expiresAt: Date;
  }): Promise<Reservation> {
    return this.transaction(async (client) => {
      const tripResult = await client.query<TripRow>(
        'SELECT * FROM trips WHERE id = $1 FOR UPDATE',
        [input.tripId],
      );
      const trip = tripResult.rows[0];
      if (!trip) throw new AppError(404, 'Bus trip not found', 'TRIP_NOT_FOUND');
      if (Number(trip.available_seats) <= 0) {
        throw new AppError(409, 'No seats are left on this bus', 'NO_SEATS');
      }
      await client.query(
        'UPDATE trips SET available_seats = available_seats - 1 WHERE id = $1',
        [input.tripId],
      );

      let code = '';
      for (let attempt = 0; attempt < 10; attempt++) {
        const candidate = `UR-${String(randomInt(1000, 10000))}`;
        const existing = await client.query(
          'SELECT 1 FROM reservations WHERE confirmation_code = $1',
          [candidate],
        );
        if ((existing.rowCount ?? 0) === 0) {
          code = candidate;
          break;
        }
      }
      if (!code) {
        throw new AppError(500, 'Could not create a confirmation code', 'CODE_GENERATION_FAILED');
      }

      const inserted = await client.query<ReservationRow>(
        `INSERT INTO reservations
           (user_id, trip_id, boarding_stop, destination_university, total_price, confirmation_code, expires_at)
         VALUES ($1, $2, $3, $4, $5, $6, $7)
         RETURNING *`,
        [
          input.userId,
          input.tripId,
          input.boardingStop,
          input.destinationUniversity,
          input.totalPrice,
          code,
          input.expiresAt,
        ],
      );
      return mapReservation(inserted.rows[0]);
    });
  }

  async listReservations(userId: string): Promise<ReservationWithTrip[]> {
    const result = await this.pool.query<ReservationRow>(
      'SELECT * FROM reservations WHERE user_id = $1 ORDER BY created_at DESC',
      [userId],
    );
    return this.attachTrips(this.pool, result.rows);
  }

  async listAllReservations(): Promise<AdminReservation[]> {
    const result = await this.pool.query<ReservationRow>(
      `SELECT r.*, u.name AS user_name, u.email AS user_email
       FROM reservations r
       JOIN users u ON u.id = r.user_id
       ORDER BY r.created_at DESC`,
    );
    const withTrips = await this.attachTrips(this.pool, result.rows);
    return withTrips.map((reservation, index) => ({
      ...reservation,
      userName: result.rows[index].user_name ?? '',
      userEmail: result.rows[index].user_email ?? '',
    }));
  }

  async getReservation(userId: string, id: string): Promise<ReservationWithTrip | null> {
    const result = await this.pool.query<ReservationRow>(
      'SELECT * FROM reservations WHERE id = $1 AND user_id = $2',
      [id, userId],
    );
    if (result.rows.length === 0) return null;
    const withTrips = await this.attachTrips(this.pool, result.rows);
    return withTrips[0];
  }

  async getReservationById(id: string): Promise<Reservation | null> {
    const result = await this.pool.query<ReservationRow>(
      'SELECT * FROM reservations WHERE id = $1',
      [id],
    );
    return result.rows[0] ? mapReservation(result.rows[0]) : null;
  }

  async cancelReservation(
    id: string,
  ): Promise<{ reservation: Reservation; changed: boolean } | null> {
    return this.transaction(async (client) => {
      const result = await client.query<ReservationRow>(
        'SELECT * FROM reservations WHERE id = $1 FOR UPDATE',
        [id],
      );
      if ((result.rowCount ?? 0) === 0) return null;
      const reservation = mapReservation(result.rows[0]);
      if (reservation.status !== 'pending_payment' && reservation.status !== 'confirmed') {
        return { reservation, changed: false };
      }
      await client.query(
        'UPDATE trips SET available_seats = LEAST(total_seats, available_seats + 1) WHERE id = $1',
        [reservation.tripId],
      );
      const updated = await client.query<ReservationRow>(
        "UPDATE reservations SET status = 'cancelled' WHERE id = $1 RETURNING *",
        [id],
      );
      return { reservation: mapReservation(updated.rows[0]), changed: true };
    });
  }

  async expirePendingReservations(now: Date): Promise<Reservation[]> {
    return this.transaction(async (client) => {
      const expired = await client.query<ReservationRow>(
        `UPDATE reservations SET status = 'expired'
         WHERE status = 'pending_payment' AND expires_at <= $1
         RETURNING *`,
        [now],
      );
      if (expired.rows.length > 0) {
        const ids = expired.rows.map((row) => row.id);
        await client.query(
          `UPDATE trips t
           SET available_seats = LEAST(t.available_seats + x.cnt, t.total_seats)
           FROM (
             SELECT trip_id, COUNT(*)::integer AS cnt
             FROM reservations WHERE id = ANY($1::uuid[])
             GROUP BY trip_id
           ) x
           WHERE t.id = x.trip_id`,
          [ids],
        );
      }
      return expired.rows.map(mapReservation);
    });
  }

  async createOrGetPayment(payment: Payment): Promise<Payment> {
    const inserted = await this.pool.query<PaymentRow>(
      `INSERT INTO payments
         (id, reservation_id, user_id, provider, tracker, amount, currency, status, checkout_url, raw_payload, created_at, updated_at)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
       ON CONFLICT (reservation_id) DO NOTHING
       RETURNING *`,
      [
        payment.id,
        payment.reservationId,
        payment.userId,
        payment.provider,
        payment.tracker,
        payment.amount,
        payment.currency,
        payment.status,
        payment.checkoutUrl,
        payment.rawPayload ? JSON.stringify(payment.rawPayload) : null,
        payment.createdAt,
        payment.updatedAt,
      ],
    );
    if ((inserted.rowCount ?? 0) > 0) return mapPayment(inserted.rows[0]);
    const existing = await this.getPaymentByReservation(payment.reservationId);
    if (!existing) throw new AppError(500, 'Could not create payment', 'PAYMENT_CREATE_FAILED');
    return existing;
  }

  async savePayment(payment: Payment): Promise<Payment> {
    const result = await this.pool.query<PaymentRow>(
      `UPDATE payments SET
         provider = $2,
         tracker = $3,
         amount = $4,
         currency = $5,
         status = $6,
         checkout_url = $7,
         raw_payload = $8,
         updated_at = $9
       WHERE id = $1 RETURNING *`,
      [
        payment.id,
        payment.provider,
        payment.tracker,
        payment.amount,
        payment.currency,
        payment.status,
        payment.checkoutUrl,
        payment.rawPayload ? JSON.stringify(payment.rawPayload) : null,
        payment.updatedAt,
      ],
    );
    if ((result.rowCount ?? 0) === 0) {
      throw new AppError(404, 'Payment not found', 'PAYMENT_NOT_FOUND');
    }
    return mapPayment(result.rows[0]);
  }

  async getPayment(id: string): Promise<Payment | null> {
    const result = await this.pool.query<PaymentRow>('SELECT * FROM payments WHERE id = $1', [id]);
    return result.rows[0] ? mapPayment(result.rows[0]) : null;
  }

  async getPaymentByReservation(reservationId: string): Promise<Payment | null> {
    const result = await this.pool.query<PaymentRow>(
      'SELECT * FROM payments WHERE reservation_id = $1',
      [reservationId],
    );
    return result.rows[0] ? mapPayment(result.rows[0]) : null;
  }

  async listAllPayments(): Promise<AdminPayment[]> {
    const result = await this.pool.query<PaymentRow>(
      `SELECT p.*, u.name AS user_name, u.email AS user_email,
              t.bus_name AS trip_name, r.status AS reservation_status
       FROM payments p
       JOIN users u ON u.id = p.user_id
       JOIN reservations r ON r.id = p.reservation_id
       JOIN trips t ON t.id = r.trip_id
       ORDER BY p.created_at DESC`,
    );
    return result.rows.map((row) => ({
      ...mapPayment(row),
      userName: row.user_name ?? '',
      userEmail: row.user_email ?? '',
      tripName: row.trip_name ?? '',
      reservationStatus: row.reservation_status ?? 'pending_payment',
    }));
  }

  async findPaymentByTracker(tracker: string): Promise<PaymentWithReservation | null> {
    const result = await this.pool.query<TrackerRow>(
      `SELECT p.*, r.trip_id AS r_trip_id, r.boarding_stop, r.destination_university,
              r.total_price, r.status AS r_status, r.payment_status, r.confirmation_code,
              r.expires_at, r.created_at AS r_created_at
       FROM payments p
       JOIN reservations r ON r.id = p.reservation_id
       WHERE p.tracker = $1`,
      [tracker],
    );
    const row = result.rows[0];
    if (!row) return null;
    return {
      payment: mapPayment(row),
      reservation: mapReservation({
        id: row.reservation_id,
        user_id: row.user_id,
        trip_id: row.r_trip_id,
        boarding_stop: row.boarding_stop,
        destination_university: row.destination_university,
        total_price: row.total_price,
        status: row.r_status,
        payment_status: row.payment_status,
        confirmation_code: row.confirmation_code,
        expires_at: row.expires_at,
        created_at: row.r_created_at,
      }),
    };
  }

  async settlePayment(
    tracker: string,
    amount: number,
    currency: string,
    rawPayload: Record<string, unknown>,
  ): Promise<SettlementResult | null> {
    return this.transaction(async (client) => {
      const paymentResult = await client.query<PaymentRow>(
        'SELECT * FROM payments WHERE tracker = $1 FOR UPDATE',
        [tracker],
      );
      if ((paymentResult.rowCount ?? 0) === 0) return null;
      const payment = mapPayment(paymentResult.rows[0]);

      if (payment.status === 'succeeded') {
        const reservationResult = await client.query<ReservationRow>(
          'SELECT * FROM reservations WHERE id = $1',
          [payment.reservationId],
        );
        const reservation = mapReservation(reservationResult.rows[0]);
        const trip = await this.getTripWith(client, reservation.tripId);
        if (!trip) throw new AppError(404, 'Bus trip not found', 'TRIP_NOT_FOUND');
        return { payment, reservation, trip, changed: false };
      }
      if (payment.status === 'failed') {
        return null;
      }
      if (payment.amount !== amount || payment.currency !== currency) {
        throw new PaymentVerificationError('Paid amount or currency does not match the reservation');
      }

      const reservationResult = await client.query<ReservationRow>(
        'SELECT * FROM reservations WHERE id = $1 FOR UPDATE',
        [payment.reservationId],
      );
      const reservation = mapReservation(reservationResult.rows[0]);
      let changed = false;
      if (reservation.status === 'pending_payment') {
        const updated = await client.query<ReservationRow>(
          "UPDATE reservations SET status = 'confirmed', payment_status = 'paid' WHERE id = $1 RETURNING *",
          [reservation.id],
        );
        Object.assign(reservation, mapReservation(updated.rows[0]));
        changed = true;
      }

      const updatedPayment = await client.query<PaymentRow>(
        "UPDATE payments SET status = 'succeeded', raw_payload = $2, updated_at = now() WHERE id = $1 RETURNING *",
        [payment.id, JSON.stringify(rawPayload)],
      );
      const trip = await this.getTripWith(client, reservation.tripId);
      if (!trip) throw new AppError(404, 'Bus trip not found', 'TRIP_NOT_FOUND');
      return {
        payment: mapPayment(updatedPayment.rows[0]),
        reservation,
        trip,
        changed,
      };
    });
  }

  async failPayment(
    tracker: string,
    rawPayload: Record<string, unknown> | null,
  ): Promise<{ payment: Payment; reservation: Reservation; trip: Trip } | null> {
    return this.transaction(async (client) => {
      const updated = await client.query<PaymentRow>(
        `UPDATE payments SET status = 'failed',
           raw_payload = COALESCE($2::jsonb, raw_payload),
           updated_at = now()
         WHERE tracker = $1 AND status = 'pending'
         RETURNING *`,
        [tracker, rawPayload ? JSON.stringify(rawPayload) : null],
      );
      if ((updated.rowCount ?? 0) === 0) return null;
      const payment = mapPayment(updated.rows[0]);
      const reservationResult = await client.query<ReservationRow>(
        'SELECT * FROM reservations WHERE id = $1',
        [payment.reservationId],
      );
      const reservation = mapReservation(reservationResult.rows[0]);
      const trip = await this.getTripWith(client, reservation.tripId);
      if (!trip) throw new AppError(404, 'Bus trip not found', 'TRIP_NOT_FOUND');
      return { payment, reservation, trip };
    });
  }

  async insertWebhookEvent(
    eventId: string,
    payload: Record<string, unknown>,
  ): Promise<{ inserted: boolean; processed: boolean }> {
    const inserted = await this.pool.query(
      `INSERT INTO webhook_events (event_id, provider, payload)
       VALUES ($1, 'gateway', $2)
       ON CONFLICT (event_id) DO NOTHING RETURNING event_id`,
      [eventId, JSON.stringify(payload)],
    );
    if ((inserted.rowCount ?? 0) > 0) return { inserted: true, processed: false };
    const existing = await this.pool.query(
      'SELECT processed FROM webhook_events WHERE event_id = $1',
      [eventId],
    );
    return { inserted: false, processed: Boolean(existing.rows[0]?.processed) };
  }

  async markWebhookProcessed(eventId: string): Promise<void> {
    await this.pool.query('UPDATE webhook_events SET processed = true WHERE event_id = $1', [
      eventId,
    ]);
  }

  async addFeedback(userId: string, message: string): Promise<Feedback> {
    const result = await this.pool.query<FeedbackRow>(
      `INSERT INTO feedback (user_id, message) VALUES ($1, $2) RETURNING *`,
      [userId, message],
    );
    return mapFeedback(result.rows[0]);
  }

  async listAllFeedback(): Promise<AdminFeedback[]> {
    const result = await this.pool.query<FeedbackRow>(
      `SELECT f.*, u.name AS user_name, u.email AS user_email
       FROM feedback f
       JOIN users u ON u.id = f.user_id
       ORDER BY f.created_at DESC`,
    );
    return result.rows.map((row) => ({
      ...mapFeedback(row),
      userName: row.user_name ?? '',
      userEmail: row.user_email ?? '',
    }));
  }

  async close(): Promise<void> {
    await this.pool.end();
  }
}
