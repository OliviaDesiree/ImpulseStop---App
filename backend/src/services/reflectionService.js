
const OpenAI = require('openai');
const { z } = require('zod');

const client = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

const ReflectionSchema = z.object({
  question: z.string().min(1).max(250),
  suggestions: z.array(
    z.string().min(1).max(100)
  ).min(2).max(5),
});

async function generateReflection(context) {
  const response = await client.responses.create({
    model: process.env.OPENAI_MODEL || 'gpt-5.5',
    instructions: `
      You create gentle, thoughtful purchase reflection questions.

      Rules:
      - Be warm, neutral and non-judgmental.
      - Never create guilt, pressure or shame.
      - Never ask yes/no questions.
      - Do not calculate or invent financial facts.
      - Always write the question and all answer suggestions in English.
      - Return ONLY valid raw JSON (no markdown, no code blocks) matching this exact structure:
      {
        "question": "Your open-ended question here?",
        "suggestions": ["Option 1", "Option 2", "Option 3"]
      }
      - "suggestions" must be an array of 2 to 5 short strings.
    `,
    input: JSON.stringify(context),
  });

  const cleanedText = response.output_text
    .replace(/```json\s*/gi, '')
    .replace(/```\s*/g, '')
    .trim();
    
  const parsed = JSON.parse(cleanedText);

  return ReflectionSchema.parse(parsed);
}

module.exports = { generateReflection };
