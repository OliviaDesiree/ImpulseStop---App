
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
    model: process.env.OPENAI_MODEL || 'gpt-6-luna',
    instructions: `
      You create gentle, thoughtful purchase reflection questions.

      Rules:
      - Be warm, neutral and non-judgmental.
      - Never create guilt, pressure or shame.
      - Never ask yes/no questions.
      - Return valid JSON only.
      - Include one open-ended question.
      - Include 2 to 5 possible answer suggestions.
      - Do not calculate or invent financial facts.
    `,
    input: JSON.stringify(context),
  });

  const parsed = JSON.parse(response.output_text);

  return ReflectionSchema.parse(parsed);
}

module.exports = { generateReflection };
