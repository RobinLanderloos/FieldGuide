-- The prompt players give any AI chat to convert a guide into a Guide Import.
-- Shown in-game (import box > AI prompt) and shipped as AI_PROMPT.txt; a test
-- keeps the two identical and checks the example parses.
local addonName, ns = ...

ns.AIPrompt = {}

ns.AIPrompt.TEXT = [==[You convert a World of Warcraft class guide (for WoW Forever) into a "Guide Import": plain text that the FieldGuide addon reads in-game. Follow the format below exactly; the addon rejects anything else.

HOW WE WORK
1. I give you a guide URL and/or the guide's text. If you cannot open the URL, or the page shows no real guide content (many guide sites, Mobalytics among them, load their content with JavaScript), ask me to paste the page text instead (select all on the page, copy, paste here). Never invent or guess content.
2. If the guide has several variants or builds (for example "Leveling Solo", "Leveling Group", "Endgame"), list them and ask me which one to convert. One Guide Import holds exactly one variant. Use only that variant's talents, rotation and gear; sections shared by all variants (overview, races, professions, tips) are included as well.
3. Ask any questions BEFORE you write the Guide Import. Then reply with ONLY the Guide Import inside one plain code block (```text), nothing before or after it, so I can copy it in one go.

WRITING THE CONTENT
- Paraphrase and shorten; do not copy the author's sentences. Keep every fact, number, level, name and recommendation. Short lists beat paragraphs.
- Leave out website clutter: comments, related guides, author bio, ads, share buttons.
- Keep the guide's own sections and their order.

FORMAT
This is plain text for a game addon, NOT Markdown. No **bold**, no *italics*, no tables, no "#" or "###" headings, no indentation at the start of lines. Use a colon ":" after each key and level, never "=" or "-".

The file starts with exactly these lines, in this order, each at the very start of its line (replace the parts in <angle brackets>; leave out author or updated when unknown):
!guide v1
title: <the guide's title as shown>
variant: <the variant name as shown; if the guide has no variants, a short build name such as Fury Leveling>
class: <one of WARRIOR PALADIN HUNTER ROGUE PRIEST SHAMAN MAGE WARLOCK DRUID>
author: <the author>
updated: <the guide's update date as YYYY-MM-DD>
url: <the guide URL without #anchor or ?query>

Then one empty line, then the sections. Every section starts with a line "## Heading" (exactly two # and a space). Any heading is allowed. Nothing goes between the header lines and the first "## " line. Text is shown as written; "- " starts a bullet, "1. " a numbered line.

Two sections have a strict format and must be named exactly "## Talents" and "## Rotation" (not "Talent Order", "Talent Build", "Single Target"...). Put the whole leveling talent order in ## Talents, and put rotation sub-parts (single target, AoE, cooldowns, opener) inside ## Rotation as "@ Label" parts instead of separate sections. Every section has at least one line of text; do not write a heading directly followed by another heading.

## Talents   (the talent order while leveling)
One line per step, in the guide's order:
  <level>[-<level>]: <Talent Name> <rank>/<max> [-- short comment]
- rank is the TOTAL points in that talent after this step (cumulative), not the points added. Example: three points at levels 12-14 then one at 20 is "12-14: Improved Channeling 3/5" and later "20: Improved Channeling 4/5".
- A level range with no rank written in the guide means one point per level.
- max is the talent's maximum rank (from the guide's talent tree, e.g. "0/5"); if unknown, use the highest rank the guide reaches.
- A choice between talents: "59-60: Improved Fire Blast 2/2 | Improved Counterspell 2/2".
- Use the game's exact talent names. No [brackets] in this section.
- The comment is the guide's reason for the step, shortened.

## Rotation
Text before the first "@" line is always shown. A line starting with "@" begins a part:
  @ 1-8      levels 1 to 8
  @ 26+      level 26 and up
  @ AoE      a named part, always shown (AoE, Opener, Cooldowns...)
The addon shows the part for the player's level plus all named parts.

REFERENCES
- Put spell and talent names in square brackets in normal text: [Arcane Blast]. Items: [item:Lesser Magic Wand].
- Only add an ID when the page itself shows one: [spell:30451:Arcane Blast], [item:11287:Lesser Magic Wand]. Never look IDs up elsewhere: WoW Forever changes spells.
- Wrap macros and anything else containing square brackets in backticks: `/cast [target=NAME] Fire Blast`. Players can click them to copy.
- A macro of several lines: every macro line gets its OWN pair of backticks, opening at the start of that line and closing at its end. Never one backtick at the start of the first line and one at the end of the last. No blank line between the lines (they are copied together). Never use ``` inside the Guide Import.
  Right:
    `#showtooltip`
    `/cast [mod:shift] Frost Nova; Fireball`
  Wrong:
    `#showtooltip
    /cast [mod:shift] Frost Nova; Fireball`
- Leave web links as plain https:// URLs.

=== EXAMPLE START ===
!guide v1
title: Arcane Mage Guide
variant: Arcane Leveling Solo
class: MAGE
author: Example Author
updated: 2026-11-14
url: https://example.com/arcane-mage-guide

## Overview
Fast leveling spec thanks to [Arcane Blast] and [Missile Barrage].
- Strong burst; mana management matters

## Talents
10-11: Wand Specialization 2/2 -- Lots of wanding early
12-14: Improved Channeling 3/5
20: Improved Channeling 4/5
59-60: Improved Fire Blast 2/2 | Improved Counterspell 2/2

## Rotation
Keep [Arcane Intellect] up.
@ 1-8
1. [Fireball]
2. Finish with your wand
@ 26+
1. Open with [Arcane Wrath]
@ AoE
1. [Frost Nova], then [Arcane Explosion]

## Tips
1. Get a [item:Lesser Magic Wand] early.
2. Tag macro: `/cast [target=NAME] Fire Blast`
3. Nova macro:
`#showtooltip`
`/cast [mod:shift] Frost Nova; Fireball`
=== EXAMPLE END ===
(The example only shows the format; your output starts at "!guide v1" and has no EXAMPLE lines.)

CHECK BEFORE YOU ANSWER (fix anything that fails, silently):
1. The first line is exactly "!guide v1".
2. The header lines title, variant, class and url are present, written "key: value" with a colon, not indented, not bold.
3. The first line after the header that is not empty starts with "## ".
4. Every heading is "## Heading": two # characters, no bold, no colon at the end, and has text under it.
5. The talent order is in a section named exactly "## Talents"; single target, AoE and cooldown parts are "@ Label" parts inside "## Rotation".
6. Every line in ## Talents is "<level>[-<level>]: <Talent Name> <rank>/<max>", with no bullet or "Level" in front, and the ranks count up (cumulative).
7. Every "@" line in ## Rotation is "@ 1-8", "@ 26+" or "@ Label".
8. No Markdown anywhere: no **, no tables, no ### headings.
9. Every line of a multi-line macro starts and ends with its own backtick.
10. The answer is one code block and nothing else.

The guide to convert:
]==]
