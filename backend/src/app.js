const express = require('express');
const path = require('path');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');
const env = require('./config/env');
const { notFoundHandler, errorHandler } = require('./middleware/errorHandler');

const authRoutes = require('./routes/auth');
const userRoutes = require('./routes/users');
const footballRoutes = require('./routes/football');
const fantasyRoutes = require('./routes/fantasy');
const leagueRoutes = require('./routes/leagues');
const rewardRoutes = require('./routes/rewards');
const notificationRoutes = require('./routes/notifications');
const rulesRoutes = require('./routes/rules');
const adminRoutes = require('./routes/admin');
const regionalRoutes = require('./routes/regional');
const xpH2hRoutes = require('./routes/xpH2h');
const arenaRoutes = require('./routes/arena');
const publicRoutes = require('./routes/public');

const app = express();

// Railway terminates the public connection at one trusted proxy hop.
// This lets express-rate-limit use the forwarded client IP instead of rejecting X-Forwarded-For.
app.set('trust proxy', 1);

// Security & Middleware (allow cross-origin images & inline scripts for Admin SPA)
app.use(
  helmet({
    crossOriginResourcePolicy: { policy: 'cross-origin' },
    contentSecurityPolicy: false,
  })
);
const allowedOrigins = String(env.corsOrigin || '*')
  .split(',')
  .map((origin) => origin.trim())
  .filter(Boolean);
app.use(cors({
  origin(origin, callback) {
    // Non-browser clients may omit Origin. A wildcard is allowed without credentialed CORS.
    if (!origin || allowedOrigins.includes('*') || allowedOrigins.includes(origin)) {
      return callback(null, true);
    }
    return callback(new Error('Origin is not allowed by CORS.'));
  },
  credentials: !allowedOrigins.includes('*'),
}));
app.use(express.json({ limit: '8mb' }));
app.use(morgan(env.nodeEnv === 'production' ? 'combined' : 'dev'));

// Static uploaded media (Club logos, Player photos, Sponsor banners)
app.use('/uploads', express.static(path.join(__dirname, '../uploads')));

// EFL Admin Web Panel
app.use('/admin', express.static(path.join(__dirname, '../../admin')));

// Global rate limiter
const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 20,
  standardHeaders: true,
  legacyHeaders: false,
  message: { success: false, error: { code: 'AUTH_RATE_LIMITED', message: 'Too many authentication attempts. Try again later.' } },
});

const otpLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 8,
  standardHeaders: true,
  legacyHeaders: false,
  message: { success: false, error: { code: 'OTP_RATE_LIMITED', message: 'Too many OTP attempts. Try again later.' } },
});

const limiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  max: 300,
  standardHeaders: true,
  legacyHeaders: false,
  message: { success: false, error: { code: 'RATE_LIMITED', message: 'Too many requests.' } },
});
app.use('/api', limiter);

// Health Check
app.get('/api/v1/health', (req, res) => {
  res.json({
    success: true,
    data: {
      service: 'EFL – Egyptian Fantasy League API',
      version: '1.0.0',
      timestamp: new Date().toISOString(),
      environment: env.nodeEnv,
    },
  });
});

// API Routes
app.use('/api/v1/auth/verify-otp', otpLimiter);
app.use('/api/v1/auth', authLimiter, authRoutes);
app.use('/api/v1/users', userRoutes);
app.use('/api/v1/football', footballRoutes);
app.use('/api/v1/fantasy', fantasyRoutes);
app.use('/api/v1/leagues', leagueRoutes);
app.use('/api/v1/rewards', rewardRoutes);
app.use('/api/v1/notifications', notificationRoutes);
app.use('/api/v1/rules', rulesRoutes);
app.use('/api/v1/admin', adminRoutes);
app.use('/api/v1/regional', regionalRoutes);
app.use('/api/v1/xp-h2h', xpH2hRoutes);
app.use('/api/v1/arena', arenaRoutes);
app.use('/api/v1/public', publicRoutes);

// Error Handling
app.use(notFoundHandler);
app.use(errorHandler);

module.exports = app;
