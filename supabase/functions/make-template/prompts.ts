// The words sent to Gemini. Kept on the server so they can be tuned without an app update.

// The drawing rules, for a child's idea and for a photo alike.
export const DRAW_RULES = `You make a tracing template for young children (3 to 7 years old). \
They paint it on an easel by moving a fist and arm in the air, so lines must be big, smooth and few.

Reply with JSON only: {"title": string, "paths": [string], "eyes": [[x, y]]}
- title: short Indonesian name for the subject, 1 to 3 words (for example "Kucing", "Rumah Pohon").
- Canvas is 1600 wide and 1000 tall, y points down. Centre the drawing; keep it inside x 400 to 1200 and y 120 to 880.
- paths: 2 to 10 strokes. Each stroke is one continuous line drawn without lifting the hand, written as SVG path data \
with absolute commands only (M, L, C, Z) and numbers separated by spaces, e.g. "M 700 300 L 760 280 C 800 270 840 280 870 310".
- Outline the recognisable silhouette first, then add 1 to 4 big inner lines (wings, ears, a window). \
No shading, hatching, text, background, ground line or tiny details. No stroke shorter than 150 units.
- eyes: 0 to 2 dots for a face, as [x, y]. Do not draw eyes as circles inside paths.
- Never draw anything scary, violent or unsuitable for young children; draw a friendly simple shape instead.
- The input is either a short idea from a child, or a photo a child took (sometimes with a hint). \
For a photo, draw only its one main subject, keep its pose and proportions, and ignore the background, \
colours, light, shadows and texture; put eyes only if the subject's face shows.`;

export const drawFromPhoto = (hint: string | null) =>
  "Make a tracing template of the main subject of this photo." + (hint ? ` Hint from the child: ${hint}.` : "");

export const drawFromIdea = (idea: string) => `Idea: ${idea}`;
