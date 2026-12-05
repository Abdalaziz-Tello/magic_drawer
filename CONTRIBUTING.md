# Contributing to Magic Drawer

**First-time contributors are welcome here.** If this is your first pull
request ever, that's fine. Pick an issue labelled `good first issue` and ask
questions in it as you go.

## What you need

- The [Flutter SDK](https://docs.flutter.dev/get-started/install) on the
  stable channel (CI uses 3.50.1).
- A **physical** Android or iOS phone. Emulators report no motion or magnetic
  data, so the app can't be tested on them.

## Run the app

```bash
flutter pub get
flutter run
```

## Claim an issue

Comment on the issue ("I'd like to work on this") **before** you start, and
wait for a reply. This stops two people doing the same work. If you go quiet
for two weeks, the issue may be offered to someone else.

## Make your change

1. Fork the repo and create a branch: `feat/<short-name>` for new features,
   `fix/<short-name>` for bug fixes (for example `feat/undo-button`).
2. Keep the pull request focused on one issue.
3. Before you open the PR, run:

   ```bash
   dart format .
   flutter analyze
   flutter test
   ```

4. Test the change on a real device, then open the PR and fill in the
   checklist. Link the issue with `Closes #<number>`.

CI runs the same checks. A red CI is normal at first: read the log, fix it,
and push again.

---

<div dir="rtl">

# المساهمة في Magic Drawer

**أهلاً بالمساهمين الجدد.** إذا كانت هذه أول مساهمة لك على الإطلاق فلا بأس
أبداً. اختر مهمة عليها وسم `good first issue`، واطرح أسئلتك فيها كلما احتجت.

## ما تحتاجه

- [Flutter SDK](https://docs.flutter.dev/get-started/install) على القناة
  المستقرة (نظام الفحص الآلي يستخدم الإصدار 3.50.1).
- هاتف أندرويد أو آيفون **حقيقي**، لأن المحاكيات لا ترسل بيانات حركة ولا
  بيانات مغناطيسية، فلا يمكن تجربة التطبيق عليها.

## تشغيل التطبيق

</div>

```bash
flutter pub get
flutter run
```

<div dir="rtl">

## حجز مهمة

اكتب تعليقاً على المهمة (مثل: "أريد العمل على هذه") **قبل** أن تبدأ، وانتظر
الرد، حتى لا يعمل شخصان على الشيء نفسه. وإذا انقطعت أخبارك أسبوعين، قد تُعرض
المهمة على غيرك.

## تنفيذ التعديل

1. انسخ المستودع (Fork) وأنشئ فرعاً باسم `feat/<اسم-قصير>` للميزات الجديدة،
   أو `fix/<اسم-قصير>` لإصلاح الأخطاء (مثلاً `feat/undo-button`).
2. اجعل طلب الدمج مقتصراً على مهمة واحدة.
3. قبل فتح طلب الدمج شغّل:

</div>

```bash
dart format .
flutter analyze
flutter test
```

<div dir="rtl">

4. جرّب التعديل على جهاز حقيقي، ثم افتح طلب الدمج واملأ قائمة التحقق، واربطه
   بالمهمة بكتابة `Closes #<رقم-المهمة>`.

نظام الفحص الآلي يشغّل الفحوصات نفسها. لا تقلق إن ظهرت النتيجة حمراء في
البداية: اقرأ السجل، أصلح المشكلة، وادفع التعديل من جديد.

</div>
