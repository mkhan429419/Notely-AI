import jwt from 'jsonwebtoken';
import { User } from '../models/User.js';

/**
 * Attaches req.user = { id, email, name } when Authorization: Bearer <jwt> is valid.
 */
export async function requireAuth(req, res, next) {
  const header = req.headers.authorization;
  const token = header?.startsWith('Bearer ') ? header.slice(7).trim() : null;

  if (!token) {
    return res.status(401).json({ error: 'Unauthorized', code: 'NO_TOKEN' });
  }

  try {
    const secret = process.env.JWT_SECRET;
    if (!secret) {
      console.error('JWT_SECRET is not set');
      return res.status(500).json({ error: 'Server misconfiguration' });
    }
    const payload = jwt.verify(token, secret);
    const userId = payload.sub;
    if (!userId || typeof userId !== 'string') {
      return res.status(401).json({ error: 'Invalid token', code: 'INVALID_TOKEN' });
    }
    const user = await User.findById(userId).select('_id email name');
    if (!user) {
      return res.status(401).json({ error: 'User not found', code: 'USER_NOT_FOUND' });
    }
    req.user = {
      id: user._id.toString(),
      email: user.email,
      name: user.name ?? '',
    };
    return next();
  } catch {
    return res.status(401).json({ error: 'Invalid or expired token', code: 'INVALID_TOKEN' });
  }
}
