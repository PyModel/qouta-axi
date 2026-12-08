const GRAPHEME_SEGMENTER = new Intl.Segmenter("en", {
  granularity: "grapheme",
});

export function displayWidth(text: string): number {
  let width = 0;
  for (const unit of terminalTextUnits(sanitizeTerminalText(text))) {
    width += terminalUnitWidth(unit);
  }
  return width;
}

export function terminalTextUnits(text: string): string[] {
  return [...GRAPHEME_SEGMENTER.segment(text)].map((part) => part.segment);
}

export function sanitizeTerminalText(text: string): string {
  let result = "";
  for (const character of text) {
    const codePoint = character.codePointAt(0) ?? 0;
    if (codePoint === 0x09) {
      result += " ";
    } else if (codePoint > 0x1f && !(codePoint >= 0x7f && codePoint <= 0x9f)) {
      result += character;
    }
  }
  return result;
}

export function terminalUnitWidth(unit: string): number {
  if (
    /\p{Emoji_Presentation}/u.test(unit) ||
    (/\p{Emoji}/u.test(unit) &&
      (unit.includes("\ufe0f") || unit.includes("\u200d")))
  ) {
    return 2;
  }

  let width = 0;
  for (const character of unit) {
    const codePoint = character.codePointAt(0) ?? 0;
    if (
      codePoint === 0x200d ||
      (codePoint >= 0xfe00 && codePoint <= 0xfe0f) ||
      /\p{Mark}/u.test(character)
    ) {
      continue;
    }
    if (codePoint < 0x20 || (codePoint >= 0x7f && codePoint < 0xa0)) continue;
    width += isWideCodePoint(codePoint) ? 2 : 1;
  }
  return width;
}

function isWideCodePoint(codePoint: number): boolean {
  return (
    codePoint >= 0x1100 &&
    (codePoint <= 0x115f ||
      codePoint === 0x2329 ||
      codePoint === 0x232a ||
      (codePoint >= 0x2e80 && codePoint <= 0xa4cf && codePoint !== 0x303f) ||
      (codePoint >= 0xac00 && codePoint <= 0xd7a3) ||
      (codePoint >= 0xf900 && codePoint <= 0xfaff) ||
      (codePoint >= 0xfe10 && codePoint <= 0xfe19) ||
      (codePoint >= 0xfe30 && codePoint <= 0xfe6f) ||
      (codePoint >= 0xff00 && codePoint <= 0xff60) ||
      (codePoint >= 0xffe0 && codePoint <= 0xffe6) ||
      (codePoint >= 0x1f300 && codePoint <= 0x1f6ff) ||
      (codePoint >= 0x1f900 && codePoint <= 0x1faff) ||
      (codePoint >= 0x20000 && codePoint <= 0x3fffd))
  );
}
