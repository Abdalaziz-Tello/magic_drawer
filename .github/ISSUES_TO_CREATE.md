# Good first issues to create

These nine issues are ready to paste into GitHub. Each one gets the labels
`good first issue`, `help wanted` and the extra label shown. When an issue
exists, delete its section from this file.

---

## a. Export the drawing as a PNG

Labels: `good first issue`, `help wanted`, `enhancement`

- **What:** add a "Save as PNG" button that saves the current drawing on the phone.
- **Where:** `lib/painters/sketch_painter.dart`: paint onto a `ui.PictureRecorder`, turn it into a `ui.Image` with `toImage()`, then encode it with `toByteData(format: ui.ImageByteFormat.png)`. The button goes on `accelerometer_page.dart` and `gyroscope_page.dart`.
- **Verify on a device:** draw something, tap Save, and open the PNG. It should match the screen.

<div dir="rtl">

- **المطلوب:** زر "حفظ كصورة PNG" يحفظ الرسمة الحالية على الهاتف.
- **الملف:** `lib/painters/sketch_painter.dart`: ارسم على `ui.PictureRecorder`، ثم حوّله إلى `ui.Image` باستخدام `toImage()`، وبعدها رمّزه بـ `toByteData(format: ui.ImageByteFormat.png)`. يوضع الزر في `accelerometer_page.dart` و`gyroscope_page.dart`.
- **التحقق على جهاز:** ارسم شيئاً، اضغط حفظ، وافتح الصورة. يجب أن تطابق ما على الشاشة.

</div>

---

## b. Clear and undo buttons on the sensor pages

Labels: `good first issue`, `help wanted`, `enhancement`

- **What:** an Undo button that removes everything drawn since the last Start, plus the Clear button the gyroscope page is missing.
- **Where:** the `_points` list in `lib/pages/accelerometer_page.dart` (it already has `_clearDrawing`) and `lib/pages/gyroscope_page.dart` (no clear button yet). Remember the length of `_points` when Start is pressed.
- **Verify on a device:** draw, Stop, Start, draw again, then tap Undo. Only the second part should disappear. Clear should empty the canvas on both pages.

<div dir="rtl">

- **المطلوب:** زر تراجع يحذف كل ما رُسم منذ آخر ضغطة على Start، وإضافة زر المسح الناقص في صفحة الجيروسكوب.
- **الملف:** القائمة `_points` في `lib/pages/accelerometer_page.dart` (فيها `_clearDrawing` أصلاً) وفي `lib/pages/gyroscope_page.dart` (لا يوجد فيها زر مسح بعد). احفظ طول `_points` لحظة الضغط على Start.
- **التحقق على جهاز:** ارسم، اضغط Stop ثم Start، ارسم مجدداً، ثم اضغط تراجع. يجب أن يختفي الجزء الثاني فقط، وأن يمسح زر المسح اللوحة في الصفحتين.

</div>

---

## c. Colour and stroke-width picker

Labels: `good first issue`, `help wanted`, `enhancement`

- **What:** let the user choose the line colour and width.
- **Where:** `SketchPainter` in `lib/painters/sketch_painter.dart` already has `currentColor` and `currentSize`, but `paint()` uses `points[0].color` and `points[0].size`. The pages hardcode `Colors.blue` and `2.0` for every `Point`. Pass the chosen values through.
- **Verify on a device:** pick red and a thick width, then draw. The new line should be red and thick.

<div dir="rtl">

- **المطلوب:** السماح للمستخدم باختيار لون الخط وسماكته.
- **الملف:** الكلاس `SketchPainter` في `lib/painters/sketch_painter.dart` يستقبل `currentColor` و`currentSize`، لكن `paint()` يستخدم `points[0].color` و`points[0].size`، والصفحات تثبّت `Colors.blue` و`2.0` لكل `Point`. مرّر القيم التي يختارها المستخدم.
- **التحقق على جهاز:** اختر اللون الأحمر وسماكة كبيرة ثم ارسم. يجب أن يظهر الخط الجديد أحمر وسميكاً.

</div>

---

## d. Sensitivity slider for the cursor speed

Labels: `good first issue`, `help wanted`, `enhancement`

- **What:** a slider that controls how fast the cursor moves.
- **Where:** the multiplier is hardcoded: `event.x * 0.5` in `lib/pages/accelerometer_page.dart` and `event.y * 10` in `lib/pages/gyroscope_page.dart`. Replace each one with a state variable driven by a `Slider`.
- **Verify on a device:** at the lowest setting, tilting barely moves the cursor. At the highest, it moves quickly.

<div dir="rtl">

- **المطلوب:** شريط تمرير يتحكم بسرعة حركة المؤشر.
- **الملف:** المُعامل مثبّت في الشيفرة: `event.x * 0.5` في `lib/pages/accelerometer_page.dart` و`event.y * 10` في `lib/pages/gyroscope_page.dart`. استبدل كلاً منهما بمتغيّر حالة يتحكم به `Slider`.
- **التحقق على جهاز:** عند أدنى قيمة بالكاد يتحرك المؤشر مع إمالة الهاتف، وعند أعلى قيمة يتحرك بسرعة.

</div>

---

## e. Low-pass filter to smooth accelerometer input

Labels: `good first issue`, `help wanted`, `enhancement`

- **What:** smooth the noisy accelerometer readings so the line is less jittery.
- **Where:** `lib/pages/accelerometer_page.dart`, inside the `accelerometerEventStream().listen` callback. A simple exponential filter, `smoothed += alpha * (raw - smoothed)`, is enough. Put it in a small class under `lib/utils/` with a unit test.
- **Verify on a device:** hold the phone still and the cursor should stop trembling. Tilting should still move it.

<div dir="rtl">

- **المطلوب:** تنعيم قراءات مقياس التسارع المشوّشة حتى يصبح الخط أقل اهتزازاً.
- **الملف:** `lib/pages/accelerometer_page.dart` داخل دالة الاستماع `accelerometerEventStream().listen`. يكفي مرشّح أُسّي بسيط: `smoothed += alpha * (raw - smoothed)`. ضعه في كلاس صغير داخل `lib/utils/` مع اختبار وحدة.
- **التحقق على جهاز:** أمسك الهاتف ثابتاً، يجب أن يتوقف المؤشر عن الارتجاف، ومع ذلك يتحرك عند إمالة الهاتف.

</div>

---

## f. Haptic feedback when the cursor hits the screen edge

Labels: `good first issue`, `help wanted`, `enhancement`

- **What:** a short vibration when the cursor reaches the edge of the screen.
- **Where:** the clamp in `lib/pages/accelerometer_page.dart` (20px padding) and `lib/pages/gyroscope_page.dart` (clamps to the screen size). Call `HapticFeedback.lightImpact()` only when the cursor *arrives* at the edge, not on every event while it stays there.
- **Verify on a device:** tilt until the cursor hits an edge and you get one short buzz. Keep tilting and there should be no continuous buzzing.

<div dir="rtl">

- **المطلوب:** اهتزاز قصير عندما يصل المؤشر إلى حافة الشاشة.
- **الملف:** دالة `clamp` في `lib/pages/accelerometer_page.dart` (مع هامش 20 بكسل) وفي `lib/pages/gyroscope_page.dart` (حتى حدود الشاشة). استدعِ `HapticFeedback.lightImpact()` فقط لحظة *وصول* المؤشر إلى الحافة، لا مع كل قراءة ما دام هناك.
- **التحقق على جهاز:** أمِل الهاتف حتى يصل المؤشر إلى الحافة، يجب أن تشعر باهتزاز قصير واحد. ومع استمرار الإمالة لا يجب أن يستمر الاهتزاز.

</div>

---

## g. Replay the drawing as an animation

Labels: `good first issue`, `help wanted`, `enhancement`

- **What:** a Replay button that redraws the current drawing point by point.
- **Where:** the `_points` list in the pages and `SketchPainter` in `lib/painters/sketch_painter.dart`. An `AnimationController` can drive how many points are painted.
- **Verify on a device:** draw, then tap Replay. The line should redraw from the start within a few seconds and end up identical.

<div dir="rtl">

- **المطلوب:** زر إعادة عرض يرسم الرسمة الحالية من جديد نقطةً نقطة.
- **الملف:** القائمة `_points` في الصفحات، و`SketchPainter` في `lib/painters/sketch_painter.dart`. يمكن استخدام `AnimationController` للتحكم بعدد النقاط المرسومة.
- **التحقق على جهاز:** ارسم ثم اضغط إعادة العرض. يجب أن يُعاد رسم الخط من بدايته خلال ثوانٍ وينتهي مطابقاً للأصل.

</div>

---

## h. Arabic/English localization of the UI

Labels: `good first issue`, `help wanted`, `enhancement`

- **What:** show the drawer, button and message text in Arabic or English to match the phone's language, right-to-left in Arabic. Start with the drawer and the accelerometer and gyroscope pages.
- **Where:** hardcoded strings in `lib/main.dart` and `lib/pages/*.dart`. Set up `flutter_localizations` and `gen-l10n` with ARB files in `lib/l10n/`.
- **Verify on a device:** switch the phone to Arabic and the app should show Arabic text laid out right-to-left. Switch back and it should show English.

<div dir="rtl">

- **المطلوب:** عرض نصوص القائمة والأزرار والرسائل بالعربية أو الإنجليزية حسب لغة الهاتف، ومن اليمين إلى اليسار في العربية. ابدأ بالقائمة الجانبية وصفحتي مقياس التسارع والجيروسكوب.
- **الملف:** النصوص المثبّتة في `lib/main.dart` و`lib/pages/*.dart`. أعدّ `flutter_localizations` و`gen-l10n` مع ملفات ARB داخل `lib/l10n/`.
- **التحقق على جهاز:** غيّر لغة الهاتف إلى العربية، يجب أن يظهر التطبيق بالعربية ومن اليمين إلى اليسار. ثم أعدها إلى الإنجليزية.

</div>

---

## i. Unit tests for `SensorChecker`

Labels: `good first issue`, `help wanted`

- **What:** tests for `lib/utils/sensor_checker.dart`: "available" when the stream emits, "unavailable" when it times out or errors.
- **Where:** it calls the `sensors_plus` streams directly, so first let each method accept a stream (an optional parameter is fine) that tests can replace with a fake. Tests go in `test/utils/sensor_checker_test.dart`.
- **Verify on a device:** `flutter test` passes locally and in CI, and the accelerometer page still detects the sensor on a real phone.

<div dir="rtl">

- **المطلوب:** اختبارات للملف `lib/utils/sensor_checker.dart`: "متاح" عندما يرسل البث قراءة، و"غير متاح" عند انتهاء المهلة أو حدوث خطأ.
- **الملف:** الكلاس يستدعي بثّ `sensors_plus` مباشرةً، لذا اجعل كل دالة تقبل البث (كمعامل اختياري مثلاً) ليتمكن الاختبار من تمرير بثّ وهمي. توضع الاختبارات في `test/utils/sensor_checker_test.dart`.
- **التحقق على جهاز:** ينجح `flutter test` على جهازك وفي الفحص الآلي، وتبقى صفحة مقياس التسارع قادرة على اكتشاف الحساس على هاتف حقيقي.

</div>
