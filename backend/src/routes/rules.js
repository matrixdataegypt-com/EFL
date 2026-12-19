const express = require('express');
const prisma = require('../config/prisma');
const { DEFAULT_SCORING_RULES, VALID_FORMATIONS, SQUAD_POSITION_LIMITS } = require('../services/scoringEngine');

const router = express.Router();

router.get('/', async (req, res, next) => {
  try {
    const cfg = await prisma.scoringConfig.findUnique({ where: { id: 'default' } });
    res.json({
      success: true,
      data: {
        scoring: cfg?.rulesJson || DEFAULT_SCORING_RULES,
        formations: VALID_FORMATIONS,
        squadLimits: SQUAD_POSITION_LIMITS,
        description: cfg?.description || 'Official EFL 2026/27 Scoring Rules',
      },
    });
  } catch (err) {
    next(err);
  }
});

module.exports = router;
