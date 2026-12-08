# Latinizator

Example of a complete PROJECT.md. Use it to judge what "complete" means for each field, not as content to copy.

## 1. Goal
Bulgarians often need their names and addresses in Latin letters for bookings, forms and bank transfers. They type Cyrillic and get the official transliteration they can copy. Users: anyone in Bulgaria, on phone or laptop. It matters because informal spellings get rejected by banks and airlines.

## 2. Done (MVP)
For every row in `fixtures/official.csv` (input, expected), the converter returns exactly the expected output, both in the web UI and from `GET /api/convert?text=...`.

## 3. How to verify
- `npm test` passes, including a test that reads every row of `fixtures/official.csv`.
- `curl "localhost:3000/api/convert?text=София"` returns `{"result":"Sofia"}`.
- `curl "localhost:3000/api/convert?text=Христина"` returns `{"result":"Hristina"}`.
- Open `localhost:3000`, type `Българи`, see `Balgari`, press Copy, paste elsewhere: `Balgari`.

## 4. Scope
### MVP
- Conversion following the official Bulgarian transliteration law, including the "-ия" ending rule.
- One page: input, output, copy button.
- The `/api/convert` endpoint.

### Later (by importance)
1. Convert a whole address and keep the line breaks.
2. Latin to Cyrillic, best effort.

### Out of scope
- User accounts, history, saving anything.
- Any other alphabet or language.

## 5. Constraints
- Stack: Next.js and TypeScript.
- Hosting: Vercel.
- Existing code to read: none.
- Deadline: 2 weeks. Hours per week: 10. Buffer: 20-30% on every estimate.

## 6. Decisions
### Made (do not re-ask)
- The official table is the only source of truth. Informal spellings are wrong.
- No database.

### Open product calls (only the user can settle)
- Should the output keep the input's capitalisation exactly, or title-case names?

## 7. Rabbit-hole guard
### Must fix
- Any row in `fixtures/official.csv` that fails.
- The copy button not working on mobile Safari or Chrome.

### Log only, do not fix now
- Rare characters outside the Bulgarian alphabet.
- Pasting more than 10,000 characters.
- Styling beyond clean and readable.
