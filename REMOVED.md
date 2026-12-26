# What Youssef asked to be taken out

Every line here is something the owner asked for, in his own words, and it stays
out. A review that finds one of these missing records it as **مشيل بطلب يوسف**,
not as a defect. A build that brings one back is a build that ignored him.

The standing rule, in his words, twice in one day (20 Dec 2026, 4:22 PM and
4:06 AM the next morning):

> «اللي انا قولتلك شيله خلاص مش ترجع تضيفه»

## The list

| # | What is out | His words | When | What keeps it out |
| --- | --- | --- | --- | --- |
| 1 | Pig imagery of any kind: the four emoji, any asset named after them, and the words pig, piggy, boar and خنزير/خنازير/حلوف in code, assets and file names | «شيل ايقونات الخنازير من التطبيقات» | 20 Dec 2026, 7:53 PM | `test/core/forbidden_marks_test.dart` walks `lib`, `assets`, `android`, `windows`, `test`, `integration_test`, `tools` and `.github`, and fails on any of the four code points or any of the terms. It was written the same night, after a full scan found zero of them in this app. |
| 2 | The images the assistant had produced and sent | «امسحهم من عندك الصور» | 20 Dec 2026, 7:24 PM | Those were files in the assistant's own space, not in the app. Nothing to guard in the repository; recorded here so a later review does not put them back in a report as missing. |

## Decided out, not removed

These were never built, by the owner's decision, and are not gaps:

| # | What | Why it stays out | Where it is written down |
| --- | --- | --- | --- |
| 1 | Google Drive backup and cross-device sync | The app stays local: no account, no cloud, no sync | `README.md`, section O, and the known limits under it |
| 2 | On-device OCR for scanned PDFs | No OCR engine is bundled, and nothing ships that only half works | `README.md`, known limits |

## Not evidence: things that were once claimed as removals

A removal is only listed here when his own message says it. On 20 Dec 2026 at
12:06 AM a review reported that he had asked to remove the «محادثة» and «الوكيل»
tabs from the shell. There is no message from him that says so; the claim came
from reading a forwarded sentence as if it were about those tabs. The assistant
section exists today, and that is correct. Do not "restore" a removal here from
a second-hand summary.

## Marking it in the code

Where a removed thing leaves code behind, the code says so with a comment so the
next person does not re-add it:

```dart
// REMOVED-BY-USER: <what he asked to be taken out>, <date>. See REMOVED.md.
```

The pig rule needs no marker: nothing was ever there to delete, and the test is
the marker.
