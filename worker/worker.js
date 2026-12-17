// Cloudflare Worker: POST {dish} -> {recipe}. Secret: GEMINI_API_KEY.
export default {
  async fetch(req, env) {
    const cors = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'content-type' };
    if (req.method === 'OPTIONS') return new Response(null, { headers: cors });
    const { dish } = await req.json();
    const prompt = `"${dish}" ki ghar wali Pakistani/Indian recipe Roman Urdu mein likhein: ajza (ingredients) aur tareeqa (steps). Mukhtasar rakhein.`;
    // Fall back to a lighter model when the main one is overloaded (503).
    let r;
    for (const model of ['gemini-flash-latest', 'gemini-flash-lite-latest']) {
      r = await fetch(
        `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
        {
          method: 'POST',
          headers: { 'content-type': 'application/json', 'x-goog-api-key': env.GEMINI_API_KEY },
          body: JSON.stringify({ contents: [{ parts: [{ text: prompt }] }] }),
        },
      );
      if (r.ok) break;
    }
    if (!r.ok) return new Response(await r.text(), { status: 502, headers: cors });
    const recipe = (await r.json()).candidates[0].content.parts[0].text;
    return Response.json({ recipe }, { headers: cors });
  },
};
