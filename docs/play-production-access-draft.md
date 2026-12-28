# ExpenseFlow: production access answers (draft, not submitted)

Replace every `TODO` with real facts from the closed test before you submit, and delete any sentence that isn't true for your testers. Play reviewers compare these answers with the app and the test data, so a claim that the app doesn't back up can sink the application.

Play rejected the September applications (5 Sep and 23 Sep 2026) because testers weren't engaged and the app wasn't updated in response to feedback. These answers point to concrete feedback and the releases that answered it.

---

## Step 1: About your closed test

**How did you recruit users for your closed test?**
> I invited TODO(number) people by email to the closed testing list: TODO(who they are and where, e.g. friends, classmates and colleagues who track daily spending in UPI and cash). Each one got the opt-in link and a short guide listing what to try: adding expenses, budgets, voice entry, receipt scanning and the AI assistant.

**How easy was it to recruit testers?** Difficult *(keep your current answer)*

**Describe the engagement you received from testers during your closed test**
> Testers logged real daily expenses for TODO(number) days, set monthly budgets and tried voice entry in English, Hindi and Marathi (for example "पेट्रोल 500 कॅश" in Marathi), receipt scanning and the AI assistant. TODO(number) testers used it most days. TODO(only if true: how many signed in and used sync on two devices, or turned on app lock).

**Summarise the feedback you received from testers, including how you collected it**
> I collected feedback through TODO(channels you really used, e.g. a WhatsApp group and one-to-one calls). Main points: TODO(3 or 4 real reports, e.g. "adding an expense took too many taps", "the AI answer gave a wrong total", "the app name under the icon looked unfinished").

## Step 2: About your app

**Who is the intended audience?**
> Students, young professionals and households in India who pay through UPI, cards and cash and want a simple, private way to track spending, budgets and recurring bills in English, Hindi or Marathi, including offline.

**Describe how your app provides value to users**
> ExpenseFlow logs spending in seconds by voice, receipt scan or the home-screen widget. It tracks budgets, recurring bills, trips and shared splits, and exports PDF and CSV statements. An assistant answers questions about your own spending from the figures you recorded, worked out on the phone. Your data is stored encrypted on the phone and works offline. If you sign in, your expenses, groups, settlements and settings are also synced to your account in Google Firebase so they are available on your other devices.

**How many installs do you expect in your first year?** *(pick a band you can justify; "I don't know" is acceptable)*

## Step 3: Production readiness

**What changes did you make based on what you learned during closed testing?**
> TODO(list the tester reports and the version that fixed each, e.g. "1.1.1 fixed X that testers reported on DATE"). Before production I also made these changes: the assistant answers from your recorded figures and never gives tax, investment or loan advice; every assistant answer has a "Report" option; voice entry says clearly when online recognition sends audio to the phone's speech service; and SMS reading is turned off in this release, so the app does not request the SMS permission.

**How did you decide that your app is ready for production?**
> Testers used TODO(version) for TODO(number) days. TODO(how you know it was stable, e.g. "no crashes reported by testers or in Play Console's Android vitals" — only claim what you checked). The main flows (add, budget, sync, export, assistant) work offline and online on TODO(number) device models from Android TODO(x) to TODO(y), and the issues testers reported are fixed in TODO(version).

## Step 4: What did you do differently this time?

> Last time testers installed but rarely used the app, and I didn't ship updates in response. This time I gave testers a task list, kept a feedback channel running, and released TODO(number) updates during the test, each fixing things testers reported.

---

### Before you apply

- **Timing:** Play wants engaged testing with updates shipped in response to feedback. Apply only after testers have used the current build for about 14 days and you've shipped at least one release that fixes something they reported.
- **Store listing and Data safety must match the app:** declare the Firestore sync linked to the signed-in account (expenses, groups and settlements, settings, and device push tokens), the "Report answer" data (user ID, question, answer, reason and answer mode, stored in Firebase), and the optional online speech recognition. Don't mention SMS reading while it's turned off.
- **AI model:** the generative on-device model is turned off in release builds (built without `GENERATIVE_AI`), so don't describe the model download or written AI answers until a build that offers it is in testing.
- **Don't claim:** crash reporting through Firebase Crashlytics (the app doesn't include it), an in-app log report (it isn't shown in Settings), or that all data stays on the phone (sync uploads it when signed in).
