# magic_drawer

![demo](docs/demo.gif)

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![CI](https://github.com/Abdalaziz-Tello/magic_drawer/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Abdalaziz-Tello/magic_drawer/actions/workflows/ci.yml)

Magic Drawer is a Flutter app that turns your phone's sensors into a pen. Its
main mode draws with a magnet: tape a small magnet to an ordinary pen, move it
over a sheet of paper beside the phone, and the line appears on screen. There is
no Bluetooth, no battery and no digitizer, because the sensor is in the phone,
not in the pen. The app also has modes that draw from the phone's own motion,
and tools to record sessions for improving the tracking.

## How it works

The phone's magnetometer samples the magnetic field many times a second. The app
first measures the Earth's background field and subtracts it, then you calibrate
by holding the magnet on five dots of the printed guide sheet, which lets it fit
a model of how the field changes with the magnet's position. For every new
reading it solves that model to estimate where the magnet is, smooths the
result, and adds the point to a stroke that a `CustomPainter` draws as a `Path`.
Accuracy is still rough: expect wobbly lines and gaps, especially when the
magnet tilts or moves too far from the phone.

## Try it yourself

You need:

- an Android phone with a magnetometer (almost every phone with a compass has one),
- a small magnet, such as a neodymium disc about 8 × 3 mm, taped near the pen tip,
- the guide sheet [`docs/guide_sheet.pdf`](docs/guide_sheet.pdf), printed at 100% (not "fit to page").

```bash
flutter pub get
flutter run
```

A physical device is required: emulators report no sensor data.

## Modes

- **Magnet Draw:** move a magnet near the phone and it draws the path.
- **Accelerometer:** tilt the phone and the cursor rolls across the screen.
- **Gyroscope:** rotate the phone and the cursor follows the rotation.

## Recording sessions

After a one-time consent prompt, every Magnet Draw session is saved on the phone
with its raw sensor readings, calibration and output. In **Trace** mode you
follow a known shape on the guide sheet, and the app scores how close the drawn
line came. These recordings are training data for tuning the tracking and,
later, for a model that corrects it. Nothing leaves the phone unless you share
it from the Recorded Sessions screen. The file format is described in
[`docs/session_log_format.md`](docs/session_log_format.md).

---

<div dir="rtl">

## ما هو Magic Drawer؟

‏Magic Drawer تطبيق مبني بـ Flutter يحوّل حساسات هاتفك إلى قلم. وضعه الأساسي هو الرسم
بالمغناطيس: ثبّت مغناطيساً صغيراً على قلم عادي، وحرّكه فوق ورقة بجانب الهاتف، فيظهر
الخط على الشاشة. لا بلوتوث، ولا بطارية، ولا شاشة لمس خاصة، فالحساس موجود في الهاتف
لا في القلم. وفي التطبيق أيضاً أوضاع ترسم من حركة الهاتف نفسه، وأدوات لتسجيل الجلسات
بهدف تحسين دقة التتبّع.

## كيف يعمل

يقرأ حساس المغناطيس في الهاتف المجال المغناطيسي مرات كثيرة في الثانية. يقيس التطبيق
أولاً المجال المغناطيسي للأرض ويطرحه من القراءات، ثم تُجري المعايرة بوضع المغناطيس على
خمس نقاط في ورقة الدليل المطبوعة، فيتعلّم منها كيف يتغيّر المجال بتغيّر موضع المغناطيس.
ومع كل قراءة جديدة يحسب أين يقع المغناطيس، ثم ينعّم النتيجة ويضيف النقطة إلى خطّ يرسمه
`CustomPainter` على شكل `Path`. الدقة ما زالت تقريبية: توقّع خطوطاً متعرّجة وانقطاعات،
خصوصاً إذا مال المغناطيس أو ابتعد كثيراً عن الهاتف.

## جرّبه بنفسك

تحتاج إلى:

- هاتف أندرويد فيه حساس مغناطيس (وهو موجود في كل هاتف تقريباً فيه بوصلة)،
- مغناطيس صغير، كقرص نيوديميوم بقطر 8 مم وسماكة 3 مم تقريباً، مثبّت قرب رأس القلم،
- ورقة الدليل [`docs/guide_sheet.pdf`](docs/guide_sheet.pdf) مطبوعة بالحجم الفعلي 100%، لا بخيار "ملاءمة الصفحة".

</div>

```bash
flutter pub get
flutter run
```

<div dir="rtl">

لا بدّ من جهاز حقيقي، لأن المحاكيات لا ترسل أي بيانات من الحساسات.

## الأوضاع

- **الرسم بالمغناطيس (Magnet Draw):** حرّك مغناطيساً قرب الهاتف فيرسم مساره.
- **مقياس التسارع (Accelerometer):** أمِل الهاتف فيتدحرج المؤشر على الشاشة.
- **الجيروسكوب (Gyroscope):** أدِر الهاتف فيتبع المؤشر دورانه.

## تسجيل الجلسات

بعد موافقتك مرة واحدة، تُحفظ كل جلسة رسم بالمغناطيس على الهاتف مع قراءات الحساس الخام
والمعايرة والنتيجة. وفي وضع **التتبّع (Trace)** ترسم فوق شكل معروف في ورقة الدليل، فيقيس
التطبيق مدى قرب خطّك منه. هذه التسجيلات بيانات تدريب لضبط التتبّع، ولاحقاً لنموذج يصحّحه.
ولا يخرج شيء من الهاتف إلا إذا شاركته بنفسك من شاشة الجلسات المسجّلة (Recorded Sessions).
وصيغة الملفات موضّحة في [`docs/session_log_format.md`](docs/session_log_format.md).

</div>

## Contributing

This repo is a friendly place for your first pull request. Read
[CONTRIBUTING.md](CONTRIBUTING.md) to get started, and please follow the
[Code of Conduct](CODE_OF_CONDUCT.md).

[docs/prior-art.md](docs/prior-art.md) is the survey of published work this project builds on.

<div dir="rtl">

هذا المستودع مكان مرحِّب لأول طلب دمج (Pull Request) تقدّمه. اقرأ
[دليل المساهمة](CONTRIBUTING.md) للبدء، والتزم بـ[ميثاق السلوك](CODE_OF_CONDUCT.md).

الملف [docs/prior-art.md](docs/prior-art.md) هو مسح للأبحاث المنشورة التي يبني عليها هذا المشروع.

</div>

## Roadmap

Good first issues. Comment on one to claim it.

- [ ] Export the drawing as a PNG
- [ ] Clear and undo buttons on the sensor pages
- [ ] Colour and stroke-width picker
- [ ] Sensitivity slider for the cursor speed
- [ ] Low-pass filter to smooth accelerometer input
- [ ] Haptic feedback when the cursor hits the screen edge
- [ ] Replay the drawing as an animation
- [ ] Arabic/English localization of the UI
- [ ] Unit tests for `SensorChecker`

---

<div dir="rtl">

## خارطة الطريق

مهام مناسبة للمبتدئين. علّق على أي منها لتحجزها.

- [ ] تصدير الرسمة كصورة PNG
- [ ] زرّا المسح والتراجع في صفحات الحساسات
- [ ] اختيار لون الخط وسماكته
- [ ] شريط تمرير للتحكم بسرعة المؤشر
- [ ] مرشّح تمرير منخفض (Low-pass) لتنعيم قراءات مقياس التسارع
- [ ] اهتزاز خفيف عندما يصطدم المؤشر بحافة الشاشة
- [ ] إعادة عرض الرسمة على شكل حركة متتابعة
- [ ] دعم اللغتين العربية والإنجليزية في واجهة التطبيق
- [ ] اختبارات وحدة لـ `SensorChecker`

</div>
