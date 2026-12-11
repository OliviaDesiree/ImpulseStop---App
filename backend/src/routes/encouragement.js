
const express = require('express');
const { generateEncouragement } = require('../services/encouragementService');

const router = express.Router();

router.post('/', async (req, res) => {
  const facts = req.body;

  if (!facts || typeof facts !== 'object' || Array.isArray(facts)) {
    return res.status(400).json({
      error: 'Invalid request body',
    });
  }

  try {
    const encouragement = await generateEncouragement(facts);
    res.json(encouragement);
  } catch (error) {
    console.error('Encouragement generation failed:', error);

    // The app falls back to its own offline copy on any non-200, so a
    // failure here is a downgrade in wording, never a blank screen.
    res.status(502).json({
      error: 'Could not generate encouragement',
    });
  }
});

module.exports = router;
