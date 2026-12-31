# Code Blue — Zon Merah ACLS Simulator

A real-time ACLS training game set in the Red Zone of a fictional Malaysian
government hospital emergency department. You are the MO leading the code.

- **Code Blue** — 8 live cases (VF, PEA, SVT, heart block, unstable VT, a three-rhythm megacode) with a
  sweeping ECG monitor, defibrillator/pacer, drugs, reversible causes, team interruptions and a scored debrief.
- **Latihan CPR** — 30:2 tap-to-the-beat drill.
- **Cabaran ECG** — 10-strip rhythm recognition quiz.

Open `index.html` in a browser. No build step, no dependencies.

Educational simulation only. The hospital, staff and patients are fictional and the game is not
affiliated with KKM. Follow current AHA/NCORT guidelines and local protocols.

## HO assessment (Penilaian HO)

A timed paper (default 45 minutes, 7 stations, 29 questions, 117 marks): STEMI, polytrauma with tension
pneumothorax, sepsis, necrotising fasciitis, severe upper GI bleed, triage categories and dengue.
Candidates enter their name and answer by selecting actions or by typing/dictating free text.

- Settings are at the top of `exam-data.js`: `EXAM_MIN` (time limit) and `EXAM_PIN` (assessor PIN).
- Free text is auto-marked against key points; the assessor sheet (PIN) shows every answer and lets marks be adjusted.
- Attempts are stored in the browser of the device used.
- Copy/print/context menu are blocked, leaving the window is logged, and the candidate's name is watermarked.
  These are deterrents only: a web page cannot stop a phone camera, and the marking scheme is in the page source.
