# Changelog

## Unreleased

- The end of the journey. After a year without smoking Today offers a recap and three choices: "Continuer en mode léger" (patch and landmark cards stop, only the Sunday check-in stays), "J'arrête ici" (confirmed, then every reminder stops, with a few confetti and a closing screen) or "Plus tard" (asked again a month later). "Terminer l'aventure" in Plan opens the same screen at any time. On the closing screen the data can be kept, summarized, or erased after a double confirmation, and the user is invited to delete the app.
- Plan gets an "J'ai arrêté les patchs" button (with a confirmation), the question on Today also comes up when the plan has run out, and once the patches are over the lozenge section leaves Today (the journal keeps the history, and "Afficher les comprimés" in Plan brings it back; the toggle is a real switch, taking a lozenge no longer brings the section back).
- After five days without a patch, Today asks whether the user is done with them: "Oui, j'ai fini" (after a confirmation) ends the patch reminders and the step reminders and lets Super Patch sleep, "Non, je reprends" changes nothing, "Plus tard" asks again a week later. Logging a patch again reopens the plan. The "days without a patch" landmarks now read "Libre de nicotine depuis N jours" and count lozenges too.
- The plant on Today keeps growing for the whole first year instead of stopping at one month: three more stages (a side shoot at 90 days, a second flower at 180, a third at 365) on top of the existing ones, in line with the health landmarks.
- Today shows a short congratulation when a symbolic mark is reached (7, 14, 30... days without smoking, 3, 7, 14, 30 days without a patch, 20, 50, 100... euros kept), one at a time, retired with "Merci".
- Once a week Today asks "C'était bien cette semaine ?" with a recap of the week (cravings overcome, euros kept) and three answers. The reply is kind, and the answer shows in the journal history. A repeating notification on Sunday at 18:00 brings the user back.
- The patch sites can be customized from Plan, under "Personnaliser les endroits": add a site, delete by swipe or with "Modifier" (multi-select, then the bin), reorder, or go back to the default list. Patches already logged keep their site in the journal, and if the last site used is removed the rotation goes to the site unused for the longest.
- A day without a patch can be noted from Today. Super Patch sleeps, the day is celebrated rather than flagged, the widget says so, that day's patch reminder is skipped and the site rotation stays put. The step, the day counter, the piggy bank and cravings are unchanged. The journal history now shows patches put on and days without one.
- Ready for the App Store: privacy policy and manifest, links to health sources, and onboarding states that patch steps are decided with a doctor.
- History dates are shown in French.
- The Breathe tab is now Cravings: the breathing timer up front, a one-line entry that opens a sheet to log a craving or a slip, and what you learn about your cravings below.
- The Journal opens on four figures (cravings this week against the week before, share of cravings overcome without smoking, smoke-free days, money taken out) and a seven-day chart, then the history grouped by day.
- The money counter is now a piggy bank: take money out, optionally note what for, and see both what is left and the total saved since the start. Cash outs show up in the journal history, and the last one can be undone.
- Releases are built and uploaded to TestFlight by GitHub Actions when a GitHub release is published.
- The widget now carries the same version and build number as the app.

## 1.0 — 2026-11-23

First TestFlight build.

- Today: time smoke-free, cigarettes avoided, money kept, today's patch and lozenges.
- Lozenge pacing with a daily cap and a two-hour recharge between doses.
- Breathe: ten-minute paced breathing timer.
- Journal: cravings by intensity and trigger, slips, hourly pattern.
- Plan: editable 21 → 14 → 7 mg taper, patch-time and new-step reminders.
- Home Screen and Lock Screen widgets.
