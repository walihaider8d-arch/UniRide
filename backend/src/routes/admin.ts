import { Router } from 'express';
import { z } from 'zod';
import { config } from '../config.js';
import { AppError } from '../errors.js';
import type { AuthService } from '../services/auth.js';
import type { Repository } from '../store/types.js';
import {
  adminPayment,
  publicReservation,
  publicTrip,
  publicUser,
} from '../serializers.js';
import { requireAdmin, requireAuth } from './auth-middleware.js';

const idSchema = z.string().uuid();

const stopSchema = z.object({
  name: z.string().trim().min(2).max(160),
  time: z.string().trim().min(2).max(20),
  minutesFromStart: z.number().int().min(0).max(1440),
  isUniversity: z.boolean(),
});

const tripSchema = z
  .object({
    busNumber: z.string().trim().min(2).max(20),
    busName: z.string().trim().min(2).max(120),
    fare: z.number().int().positive().max(1_000_000),
    totalSeats: z.number().int().positive().max(1000),
    availableSeats: z.number().int().min(0).max(1000).optional(),
    rating: z.number().min(0).max(5),
    isAc: z.boolean(),
    stops: z.array(stopSchema).min(2).max(30),
  })
  .refine(
    (value) => value.availableSeats === undefined || value.availableSeats <= value.totalSeats,
    { message: 'availableSeats cannot exceed totalSeats', path: ['availableSeats'] },
  )
  .refine(
    (value) => {
      let seenUniversity = false;
      for (const stop of value.stops) {
        if (stop.isUniversity) {
          seenUniversity = true;
        } else if (seenUniversity) {
          return false;
        }
      }
      return seenUniversity;
    },
    {
      message: 'Boarding stops must come first, followed by at least one university stop',
      path: ['stops'],
    },
  );

export function adminRouter(repo: Repository, auth: AuthService) {
  const router = Router();
  router.use(requireAuth(auth), requireAdmin);
  router.use(async (_req, _res, next) => {
    try {
      await repo.expirePendingReservations(new Date());
      next();
    } catch (error) {
      next(error);
    }
  });

  router.get('/overview', async (_req, res) => {
    const [users, trips, reservations, payments] = await Promise.all([
      repo.listUsers(),
      repo.listTrips(),
      repo.listAllReservations(),
      repo.listAllPayments(),
    ]);
    const revenuePaisa = payments
      .filter((payment) => payment.status === 'succeeded')
      .reduce((sum, payment) => sum + payment.amount, 0);
    res.json({
      overview: {
        students: users.filter((user) => user.role === 'student').length,
        trips: trips.length,
        reservations: reservations.length,
        confirmed: reservations.filter((reservation) => reservation.status === 'confirmed').length,
        activeHolds: reservations.filter((reservation) => reservation.status === 'pending_payment')
          .length,
        revenue: Math.round(revenuePaisa / 100),
        currency: config.currency.toUpperCase(),
      },
    });
  });

  router.get('/users', async (_req, res) => {
    const users = await repo.listUsers();
    res.json({ users: users.map(publicUser) });
  });

  router.delete('/users/:id', async (req, res) => {
    const id = idSchema.parse(req.params.id);
    const user = await repo.findUserById(id);
    if (!user) {
      throw new AppError(404, 'User not found', 'USER_NOT_FOUND');
    }
    if (user.id === req.user!.userId) {
      throw new AppError(400, 'You cannot delete your own account', 'CANNOT_DELETE_SELF');
    }
    if (user.role === 'admin') {
      throw new AppError(403, 'Admin accounts cannot be deleted', 'ADMIN_PROTECTED');
    }
    await repo.deleteUser(id);
    res.json({ ok: true });
  });

  router.get('/trips', async (_req, res) => {
    const trips = await repo.listTrips();
    res.json({ trips: trips.map(publicTrip) });
  });

  router.post('/trips', async (req, res) => {
    const input = tripSchema.parse(req.body);
    const trip = await repo.createTrip(input);
    res.status(201).json({ trip: publicTrip(trip) });
  });

  router.put('/trips/:id', async (req, res) => {
    const id = idSchema.parse(req.params.id);
    const input = tripSchema.parse(req.body);
    const trip = await repo.updateTrip(id, input);
    if (!trip) throw new AppError(404, 'Bus trip not found', 'TRIP_NOT_FOUND');
    res.json({ trip: publicTrip(trip) });
  });

  router.delete('/trips/:id', async (req, res) => {
    const id = idSchema.parse(req.params.id);
    const deleted = await repo.deleteTrip(id);
    if (!deleted) throw new AppError(404, 'Bus trip not found', 'TRIP_NOT_FOUND');
    res.json({ ok: true });
  });

  router.get('/reservations', async (_req, res) => {
    const reservations = await repo.listAllReservations();
    res.json({
      reservations: reservations.map((reservation) => ({
        ...publicReservation(reservation),
        userName: reservation.userName,
        userEmail: reservation.userEmail,
      })),
    });
  });

  router.get('/feedback', async (_req, res) => {
    const feedback = await repo.listAllFeedback();
    res.json({
      feedback: feedback.map((item) => ({
        id: item.id,
        userId: item.userId,
        message: item.message,
        createdAt: item.createdAt.toISOString(),
        userName: item.userName,
        userEmail: item.userEmail,
      })),
    });
  });

  router.get('/payments', async (_req, res) => {
    const payments = await repo.listAllPayments();
    res.json({ payments: payments.map(adminPayment) });
  });

  return router;
}
