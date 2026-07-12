const { GoogleGenAI } = require('@google/genai');
const config = require('./src/config');
const ai = new GoogleGenAI({ apiKey: config.GEMINI_API_KEY });

async function run() {
  try {
    const response = await ai.models.list();
    // response is a paging helper. Let's see if we can iterate over it.
    console.log('Iterating over models:');
    for (const model of response) {
      if (model.supportedActions && model.supportedActions.includes('generateContent')) {
        console.log(`- ${model.name}`);
      }
    }
  } catch (err) {
    console.error(err);
  }
}
run();
