import { Router } from 'express';
import { z } from 'zod';
import type { AuthService } from '../services/auth.js';
import type { Repository } from '../store/types.js';
import { requireAuth } from './auth-middleware.js';

const feedbackSchema = z.object({
  message: z.string().trim().min(5, 'Please write a little more detail').max(2000),
});

export function feedbackRouter(repo: Repository, auth: AuthService) {
  const router = Router();
  router.use(requireAuth(auth));

  router.post('/', async (req, res) => {
    const input = feedbackSchema.parse(req.body);
    const feedback = await repo.addFeedback(req.user!.userId, input.message);
    res.status(201).json({
      feedback: {
        id: feedback.id,
        message: feedback.message,
        createdAt: feedback.createdAt.toISOString(),
      },
    });
  });

  return router;
}
