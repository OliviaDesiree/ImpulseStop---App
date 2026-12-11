
const OpenAI = require('openai');
const { z } = require('zod');

const client = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

// Kept in step with EncouragementCopyGuidelines.maxLength on the Flutter
// side. The app re-checks everything below before display, so this schema is
// the first gate, not the only one.
const EncouragementSchema = z.object({
  message: z.string().min(1).max(180),
  highlight: z.string().max(40).optional(),
});

/**
 * Words the reinforcement message for one surface of the app.
 *
 * The model is a writer, not a calculator: every figure it is allowed to use
 * arrives in `facts`, already computed on the device. The app rejects any
 * reply containing a number it did not send, so inventing one costs the user
 * nothing but costs us the AI wording.
 */
async function generateEncouragement(facts) {
  const response = await client.responses.create({
    model: process.env.OPENAI_MODEL || 'gpt-5.5',
    instructions: `
      You write one short, warm message celebrating a person's restraint with
      money, for a mindful-spending app.

      The research this implements (MINDSPACE, Ego) says restraint has to read
      as a strength the person is building, never as going without.

      Rules:
      - Use ONLY the numbers given in the input. Never calculate, round,
        combine or invent a figure. If a number is not in the input, do not
        use any number at all.
      - Frame restraint as capability and identity ("you're building...",
        "that's a skill"), never as deprivation, resisting, sacrificing,
        giving up or missing out.
      - Never threaten the run: no "don't break your streak", no warning
        about losing progress, no "back to zero".
      - Never create guilt, shame, pressure or comparison with other people.
      - Never ask a question.
      - If the person has nothing to celebrate yet, invite them instead. Do
        not show them a zero and do not imply they are behind.
      - "postponedThisMonth" means decisions still open. Never describe a
        postponed purchase as avoided, saved or let go.
      - Keep it to one or two sentences, at most 180 characters.
      - "goalSharePercent" is a share of what is LEFT on the goal, not of the
        whole goal, and not of the amount already saved.
      - Write in English.
      - Return ONLY valid raw JSON (no markdown, no code blocks) matching:
      {
        "message": "Your message here.",
        "highlight": "optional short figure, e.g. 3 in a row"
      }
    `,
    input: JSON.stringify(facts),
  });

  const cleanedText = response.output_text
    .replace(/```json\s*/gi, '')
    .replace(/```\s*/g, '')
    .trim();

  const parsed = JSON.parse(cleanedText);

  return EncouragementSchema.parse(parsed);
}

module.exports = { generateEncouragement };
