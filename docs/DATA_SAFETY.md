# Google Play Data safety form: answers for Easy Farm

Check these against the release build before submitting. The privacy policy
is in `assets/legal/privacy_policy.md`, shown in the app at Settings or About
→ Privacy policy. Its public URL for the store listing is `[PRIVACY POLICY URL]`.

## Overview

| Question | Answer |
|---|---|
| Does the app collect or share user data? | Yes, it collects data. |
| Is all data encrypted in transit? | Yes. The app talks to the backend and Open-Meteo over HTTPS only. |
| Can users ask for their data to be deleted? | Yes. Settings → Delete my data, in the app (phone + server). Also by email: `[PRIVACY EMAIL]`. |
| Independent security review | No (not yet). |

## Data types

**Collected:**

| Data type | Shared? | Optional? | Purposes | Notes |
|---|---|---|---|---|
| Approximate location | Yes: Open-Meteo for weather; Kindwise, rounded, for disease checks | Optional | App functionality | Rounded to ~1 km on the phone. No precise location. |
| Photos | Yes: Kindwise, Anthropic (processing only) | Optional (only when using a check) | App functionality; improving the app only with consent | Deleted after processing unless the farmer ticks "keep photos". EXIF and GPS are removed on the phone. |
| Other user-generated content (chat questions) | Yes: Anthropic (processing only) | Optional | App functionality | History is stored on the phone (last 50 messages). The server does not store chat text. |
| App interactions (thumbs up/down, "Was this right?") | No | Optional | Analytics / improving the app | Message id and rating only. |
| Device or other IDs (random install id, device token) | No | Required to use online checks and chat | Fraud prevention, security; app functionality (limits, deletion) | Not linked to identity. |

**Not collected:** name, email, phone number, contacts, precise location,
financial info, health info, messages (SMS/email), audio, files, calendar,
web history, installed apps, crash logs (no crash reporter yet).

## Notes for the form

- **Voice typing:** speech is turned into text by the phone's own speech
  service. Easy Farm receives only the text. Answer "Audio: not collected" if
  the form treats on-device recognition this way, and check Google's current
  guidance.
- **Data processors:** Anthropic, Kindwise and the cloud host process data on
  Easy Farm's behalf. Google's form lets "service providers" be left out of
  "shared". Decide this with your legal adviser.
- **Children:** the target audience is adults (18+).
