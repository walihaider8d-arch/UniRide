import { Router } from 'express';
import { z } from 'zod';
import type { BookingService } from '../services/booking.js';
import { publicTrip } from '../serializers.js';
import type { Trip } from '../types.js';

function serves(
  trip: Trip,
  boardingStop: string,
  university: string,
): boolean {
  const boardingIndex = boardingStop
    ? trip.stops.findIndex((stop) => !stop.isUniversity && stop.name === boardingStop)
    : -1;
  if (boardingStop && boardingIndex === -1) return false;
  if (university) {
    const universityIndex = trip.stops.findIndex(
      (stop) => stop.isUniversity && stop.name === university,
    );
    if (universityIndex === -1) return false;
    if (boardingIndex !== -1 && universityIndex <= boardingIndex) return false;
    return true;
  }
  if (boardingStop) {
    return trip.stops.some((stop, index) => stop.isUniversity && index > boardingIndex);
  }
  return true;
}

export function tripsRouter(booking: BookingService) {
  const router = Router();

  router.get('/', async (req, res) => {
    const allTrips = await booking.listTrips();
    const boardingStop = String(req.query.boardingStop ?? '').trim();
    const university = String(req.query.university ?? '').trim();
    const ac = String(req.query.ac ?? '').trim().toLowerCase();
    const maxFareRaw = String(req.query.maxFare ?? '').trim();
    const maxFare = maxFareRaw === '' ? null : Number(maxFareRaw);

    let trips = allTrips;
    if (boardingStop || university) {
      trips = trips.filter((trip) => serves(trip, boardingStop, university));
    }
    if (ac === 'true' || ac === 'false') {
      const wantAc = ac === 'true';
      trips = trips.filter((trip) => trip.isAc === wantAc);
    }
    if (maxFare !== null && Number.isFinite(maxFare)) {
      trips = trips.filter((trip) => trip.fare <= maxFare);
    }

    const boardingStops = [
      ...new Set(
        allTrips.flatMap((trip) =>
          trip.stops.filter((stop) => !stop.isUniversity).map((stop) => stop.name),
        ),
      ),
    ];
    const universities = [
      ...new Set(
        allTrips.flatMap((trip) =>
          trip.stops.filter((stop) => stop.isUniversity).map((stop) => stop.name),
        ),
      ),
    ];

    res.json({
      trips: trips.map(publicTrip),
      boardingStops,
      universities,
    });
  });

  router.get('/:id', async (req, res) => {
    const id = z.string().uuid().parse(req.params.id);
    res.json({ trip: publicTrip(await booking.getTrip(id)) });
  });

  return router;
}
