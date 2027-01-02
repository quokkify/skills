---
name: creative-asset-approval
description: Use when creating sounds, music, icons, sprites, or illustrations for a product and a person must approve them by ear or eye before they ship, or when such candidates keep being rejected.
---

# Creative Asset Approval

The agent makes candidates and measures them. A person decides. Most rejected rounds come from sketching before anyone has said what the asset has to tell the user.

Do not use this for work that a specification settles completely, such as resizing an approved icon.

## 1. Brief Before Sketches

When several assets are requested, order them by how much they matter to the user and work on one at a time, unless the person asks for a batch. Before making anything, write for the current asset:

- **Meaning:** what it tells the user, in one sentence.
- **Moment:** how often it occurs, and what else is heard or seen then.
- **Count:** how many things it stands for. One event gets one gesture, because a repeat inside it reads as two events.
- **Weight:** a frequent asset is short and plain. A rare, important one deserves more depth.
- **Limits:** what it must not be confused with, size, format, duration, licence.

Ask the person about meaning or weight when the request and the product do not settle it. Settle the rest yourself.

## 2. Offer Different Ideas

- Make two to four directions that differ in material or idea, not in a parameter.
- Measure them against the assets already approved: loudness or contrast, clipping, length, legibility at real size, unwanted repeats.
- Measurements and model scores filter candidates. They never stand in for the person's judgment.
- Keep scripts, full-quality masters, and every sent version outside the repository. Record origin and rights when you make the file, not later.

## 3. Present a Round

Each file opens on the device the person uses, often a phone, and contains in this order:

1. an approved asset for comparison, if there is one;
2. the candidate alone;
3. the candidate in a realistic scene with its neighbours.

Name files by letter, word, and version, such as `B_brass_bell_v2`, and use the same label in the question. Describe each candidate in one plain sentence about what it is like. Always offer "none of these", and reusing an existing asset or using none where that makes sense.

## 4. Turn Feedback Into Rules

- Keep the person's words, and write next to them a property that you can check: "sounds like two" becomes "loudness rises once".
- Apply the rule to every later candidate of every asset.
- After a rejection change the idea, not only the numbers. After two rejected rounds return to the brief.

## 5. Ship and Prove It

Approval is an explicit yes to a named version. Ship that version unchanged, and show any noticeable edit again. Then:

- compare the packed file with the approved master, and state the difference;
- count the uses in the running product: once, at the right moment, and not for similar events;
- check that the product still works when the asset cannot be loaded or played.

Keep one row per file in the repository:

| Asset | Version | Status | File | Hash | Source and rights | Decision |
| --- | --- | --- | --- | --- | --- | --- |
| Reward | B, brass bell, v2 | shipped | `reward_b_v2.ogg` | `<sha256>` | made by own script | `<date>`: chosen over A and C |

Statuses: `proposed`, `in review`, `approved`, `shipped`. Rejected candidates stay as one line with the reason. Leave names and private messages out.

## 6. Stop Cleanly

When the person says it is enough, propose nothing more. Finish the approved asset, then leave one issue with the remaining assets, the taste rules, and the open decisions.

Report three things separately: what the person judged, what was measured, and what nobody has checked.
