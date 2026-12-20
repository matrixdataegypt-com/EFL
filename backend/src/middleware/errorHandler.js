const { ZodError } = require('zod');

class AppError extends Error {
  constructor(message, statusCode = 400, code = 'BAD_REQUEST', details = null) {
    super(message);
    this.statusCode = statusCode;
    this.code = code;
    this.details = details;
    this.isOperational = true;
    Error.captureStackTrace(this, this.constructor);
  }
}

function notFoundHandler(req, res) {
  res.status(404).json({
    success: false,
    error: {
      code: 'NOT_FOUND',
      message: `Route ${req.method} ${req.originalUrl} not found`,
    },
  });
}

// eslint-disable-next-line no-unused-vars
function errorHandler(err, req, res, next) {
  if (err instanceof ZodError) {
    return res.status(400).json({
      success: false,
      error: {
        code: 'VALIDATION_ERROR',
        message: 'Invalid request data',
        details: err.errors.map((e) => ({
          path: e.path.join('.'),
          message: e.message,
        })),
      },
    });
  }

  if (err.code === 'P2002') {
    const target = err.meta?.target;
    const fieldText = Array.isArray(target) ? target.join(', ') : target || 'value';
    return res.status(409).json({
      success: false,
      error: {
        code: 'DUPLICATE_ENTRY',
        message: `A record with this ${fieldText} already exists.`,
      },
    });
  }

  if (err.code === 'P2025') {
    return res.status(404).json({
      success: false,
      error: {
        code: 'RECORD_NOT_FOUND',
        message: 'Requested record was not found.',
      },
    });
  }

  // Prisma P2021/P2022 mean the deployed database schema is missing a
  // table or column expected by this version of the API. Keep the response
  // safe in production while making the deployment issue diagnosable.
  if (err.code === 'P2021' || err.code === 'P2022') {
    console.error(`[DB_SCHEMA_NOT_READY] ${req.method} ${req.originalUrl}:`, err);
    return res.status(503).json({
      success: false,
      error: {
        code: 'DB_SCHEMA_NOT_READY',
        message: 'The database schema is not up to date. Apply the pending database migration, then retry.',
      },
    });
  }

  // Prisma connectivity and timeout errors should be reported as temporary
  // service failures rather than an opaque Internal Server Error.
  if (['P1001', 'P1002', 'P1008'].includes(err.code)) {
    console.error(`[DATABASE_UNAVAILABLE] ${req.method} ${req.originalUrl}:`, err);
    return res.status(503).json({
      success: false,
      error: {
        code: 'DATABASE_UNAVAILABLE',
        message: 'The database is temporarily unavailable. Please retry shortly.',
      },
    });
  }

  const statusCode = err.statusCode || 500;
  const code = err.code || 'INTERNAL_ERROR';
  const message =
    statusCode === 500 && process.env.NODE_ENV === 'production'
      ? 'Internal server error'
      : err.message || 'Unexpected error';

  if (statusCode >= 500) {
    console.error(`[ERROR] ${req.method} ${req.originalUrl}:`, err);
  }

  return res.status(statusCode).json({
    success: false,
    error: {
      code,
      message,
      ...(err.details ? { details: err.details } : {}),
    },
  });
}

module.exports = { AppError, notFoundHandler, errorHandler };
