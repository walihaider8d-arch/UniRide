import { Router } from 'express';
import { z } from 'zod';
import type { AuthService } from '../services/auth.js';
import type { BookingService } from '../services/booking.js';
import { publicReservation } from '../serializers.js';
import { requireAuth } from './auth-middleware.js';

const createReservationSchema = z.object({
  tripId: z.string().uuid(),
  boardingStop: z.string().trim().min(2).max(160),
  destinationUniversity: z.string().trim().min(2).max(160),
});

const idSchema = z.string().uuid();

export function reservationsRouter(service: BookingService, auth: AuthService) {
  const router = Router();
  router.use(requireAuth(auth));

  router.post('/', async (req, res) => {
    const input = createReservationSchema.parse(req.body);
    const reservation = await service.createReservation(req.user!.userId, input);
    res.status(201).json({ reservation: publicReservation(reservation) });
  });

  router.get('/me', async (req, res) => {
    const reservations = await service.listReservations(req.user!.userId);
    res.json({ reservations: reservations.map(publicReservation) });
  });

  router.get('/:id', async (req, res) => {
    const id = idSchema.parse(req.params.id);
    const reservation = await service.getReservation(req.user!.userId, id);
    res.json({ reservation: publicReservation(reservation) });
  });

  router.delete('/:id', async (req, res) => {
    const id = idSchema.parse(req.params.id);
    const result = await service.cancelReservation(req.user!.userId, id);
    res.json({
      reservation: publicReservation(result.reservation),
      alreadyCancelled: result.alreadyCancelled,
    });
  });

  return router;
}
