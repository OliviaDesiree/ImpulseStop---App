
const express = require('express');
const { generateReflection } = require('../services/reflectionService');

const router = express.Router();

router.post('/', async (req, res) => {
  const context = req.body;

  if (
    !context ||
    typeof context !== 'object' ||
    Array.isArray(context)
  ) {
    return res.status(400).json({
      error: 'Invalid request body',
    });
  }

  try {
    const reflection = await generateReflection(context);
    res.json(reflection);
  } catch (error) {
    console.error('Reflection generation failed:', error);

    res.status(502).json({
      error: 'Could not generate reflection',
    });
  }
});

module.exports = router;
