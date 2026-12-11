# Positive Reinforcement

> Frame restraint as a strength rather than deprivation, celebrating streaks
> with messages like "You're building serious financial self-mastery — 3
> impulse buys avoided this month."
>
> — MINDSPACE: **Ego**

People act in line with the person they believe themselves to be. If
ImpulseStop reports restraint as a cost ("you went without three things"), it
teaches the user that using the app means losing out. If it reports the same
three decisions as evidence of a capability, the user has a reason to keep
being that person. The facts are identical; only the framing differs, and the
framing is the intervention.

## Where it appears

| Surface | Trigger | Code |
|---|---|---|
| `afterLettingGo` | the user ends a reflection with "I let it go" | `_Celebration` in `features/reflection/presentation/reflection_modal.dart` |
| `afterPostponing` | the user ends a reflection with "I'll decide later" | same |
| `appOpen` | the home screen is shown | `features/reinforcement/presentation/encouragement_card.dart` |

A completed purchase gets no message at all. Commenting on it — even kindly —
is the guilt framing the preliminary design review told us to avoid.

Leaving the flow without choosing is also recorded as "decide later", but
shows no message. Someone who has walked away from the reflection has not
asked for a celebration, and interrupting them with one would be the
opposite of reinforcing. Only an explicit choice earns it.

## Design decisions

**Figures are computed in Dart; the model only chooses words.**
`ReinforcementStats` produces every number. `AiEncouragementSource` sends
those numbers to the backend and rejects any reply containing a figure it did
not send (`quotesOnlySuppliedNumbers`). A message reading "you're 80% of the
way to Lisbon" when the real figure is 10% would destroy the credibility the
whole feature trades on, and a language model asked to do arithmetic will
produce exactly that.

**The offline templates are the floor, not a stopgap.** The home card paints
`TemplateEncouragementSource` on the first frame and swaps in the model's
wording if and when it arrives. The feature therefore works with no backend,
no API key and no network — which is also what makes it safe to demo.

**Postponing is never counted as avoiding.** A parked item may still be
bought tomorrow. `letGoInMonth` and `postponedInMonth` stay separate, and the
postponement copy never says "let go" or "avoided".

**The streak counts reflections, not days.** A day-based streak rewards a user
for not opening a shop at all, which is inactivity rather than self-mastery.
Only a purchase ends a run; a postponement is neutral, because penalising one
of the three outcomes the app itself offers would contradict the reflection
flow.

**Goal progress is measured against what is left.** ImpulseStop moves no
money, so the app never claims the user's savings have grown. It says what
this month's restraint is worth against `Goal.remaining`, which is
arithmetically true and checkable by the user.

**A zero is never shown.** A user with nothing to celebrate yet is invited,
not scored. This is the state most users are in on first open, and a "0 this
month" would frame the app as a scoreboard they are losing.

**Copy is machine-checked.** `EncouragementCopyGuidelines` extends the
existing `ReflectionCopyGuidelines` with deprivation terms ("resisted",
"gave up", "willpower") and loss framing ("don't break your streak", "back to
zero"). Template copy is asserted against it in tests; model copy is checked
at runtime before display.

## Privacy

The payload leaving the device carries aggregates only: counts, amounts, the
currency, the goal title, and which surface is asking. No item names, no
merchants, no URLs, no history, and not the user's name. A test pins the exact
key set so nothing is added by accident. The OpenAI key stays in the backend;
the Flutter app never holds it.

## Tests

- `test/services/reinforcement_stats_test.dart` — month bucketing by decision
  date, postponed vs. let go, unreadable prices, streak edges, goal share.
- `test/services/template_encouragement_source_test.dart` — every surface of
  every situation against the guidelines, zero state, long goal titles.
- `test/services/ai_encouragement_source_test.dart` — fallback on error,
  timeout, unsafe copy and invented figures; the outgoing payload.

## Running it

The AI wording needs the backend:

```sh
cd backend
cp .env.example .env    # then add OPENAI_API_KEY
npm install
npm start               # listens on :3000
```

Without it, the app silently uses the templates.

## Known limitations

- The post-decision message quotes month-to-date figures rather than the price
  of the item just let go, which would be more immediate. Passing the item
  into `EncouragementSource` would fix it.
- Model wording is cached per session, so it only changes when the underlying
  figures do.
- Copy is English only, like the rest of the app.
