const express = require('express');
const { generateReflection } = require('../services/reflectionService');

const router = express.Router();

router.post('/', async (req, res) => {
  const context = req.body;

  if (
    !context ||
    typeof context !== 'object' ||
    Array.isArray(context) ||
    Object.keys(context).length === 0
  ) {
    return res.status(400).json({
      error: 'Invalid or empty request body',
    });
  }

  if (context.amount !== undefined) {
    const parsedAmount = Number(context.amount);
    if (Number.isNaN(parsedAmount) || parsedAmount < 0) {
      return res.status(400).json({
        error: 'Amount must be a non-negative number',
      });
    }
  }

  if (
    context.merchant !== undefined &&
    (typeof context.merchant !== 'string' || context.merchant.trim().length > 100)
  ) {
    return res.status(400).json({
      error: 'Merchant must be a string up to 100 characters',
    });
  }

  const allowedTones = ['calm', 'direct', 'sciencebased'];
  if (context.tone !== undefined && !allowedTones.includes(context.tone)) {
    return res.status(400).json({
      error: 'Tone must be "calm", "direct", or "social"',
    });
  }

  if (
    context.previousAnswers !== undefined &&
    (!Array.isArray(context.previousAnswers) || context.previousAnswers.length > 10)
  ) {
    return res.status(400).json({
      error: 'previousAnswers must be an array with at most 10 items',
    });
  }

  try {
    const reflection = await generateReflection(context);
    return res.json(reflection);
  } catch (error) {
    console.error('Reflection generation failed:', error);

    if (!process.env.OPENAI_API_KEY) {
      return res.status(500).json({
        error: 'Server configuration error',
      });
    }

    return res.status(502).json({
      error: 'Could not generate reflection',
    });
  }
});

module.exports = router;

