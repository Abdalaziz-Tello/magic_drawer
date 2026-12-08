# Prior art: tracking a magnet with a phone's magnetometer

## Summary

The problem is **partly solved**. Since 2013, at least five research systems have used
a phone's or tablet's own 3-axis magnetometer to sense a magnet in a pen. However, each one
narrows the problem to make it tractable. MagPen recognises direction and gestures. Abe et al.
fix the magnet to the table plane. TMotion adds an IMU and a battery to the pen. MagBoard
classifies 2 cm grid cells. MagHacker and S3 recognise letters rather than measuring
positions. The best result for continuous position on a plane with only the phone's sensor
is a mean error of about 8 mm within 4–15 cm of the sensor (Abe et al., 2016). No published
work shows free-hand, continuous, millimetre-accurate tracking over a page-sized area with
the magnet free to tilt. No public dataset pairs phone magnetometer readings with true pen
positions, and no maintained open-source implementation or shipping product exists.

## Comparison

| System | Year | Venue / type | Method | Reported accuracy | Working area | Sample rate | Magnets | Assumptions | Link |
|---|---|---|---|---|---|---|---|---|---|
| MagPen | 2013 | MobileHCI, peer-reviewed (read via news page) | Field analysis of a magnet in a capacitive stylus | None stated | Around the phone | UNVERIFIED | 1 per pen | Pen near the phone; direction and gestures, not position | [news](https://www.sciencedaily.com/releases/2013/07/130724114241.htm) |
| Abe, Shizuki, Tanaka | 2016 | CHI EA, peer-reviewed | Analytic bar-magnet model (ratio b_r/b_z, bisection), phone's AK09911 | Mean 8.03 mm: 3.55 mm at 40–70 mm up to 11.3 mm at 130–150 mm | 40–150 mm from the sensor, on the table | Not stated | 1 stylus (2 magnets in series) | Magnet on the table plane, known magnet length, rigid phone | [pdf](http://www.iplab.cs.tsukuba.ac.jp/paper/poster/abe-chilbw2016.pdf) |
| TMotion | 2016 | TEI, peer-reviewed | Numerical field solve with orientation from an IMU in the pen | Mean 4.55 mm | 80 × 120 × 100 mm | Phone magnetometer 75 Hz, output >30 Hz | 1 | Pen has an IMU, BLE and a battery | [pdf](https://engineering.purdue.edu/cdesign/wp/wp-content/uploads/2016/01/p21-yoon.pdf) |
| MagBoard | 2016 | arXiv, accepted to SECON | Factory fingerprint + Bayesian cell estimator | Keys >91% at 2 × 2 cm; median <10 mm | 36 × 16 cm | 50 Hz | 1 | Phone rigidly fixed to the board; per-phone/magnet re-calibration | [arXiv](https://arxiv.org/abs/1605.00284) |
| MagHacker | 2020 | MobiSys, peer-reviewed | Per-letter segmentation (CWT), projected trajectory, CNN classifier | >80% of handwriting at 10 cm (recognition, not mm) | 2 × 2 cm letters, phone 5–20 cm away | 100 Hz | 1 pen | Phone static; recognises letters only | [pdf](https://sites.pitt.edu/~weigao/publications/mobisys20.pdf) |
| S3 | 2021 | IMWUT, peer-reviewed | Particle filter over a pre-built 3D magnetic map, learned motion prior | Top-3: letters 93.9%, digits 96%, shapes 97.9% (no mm error) | Lower half of an iPad screen | 50 Hz | 1 pen (Apple Pencil 2) | Map built offline; device on a table; pen altitude 30–90° | [arXiv](https://arxiv.org/abs/2103.05840) |
| MagAndroid | 2024 | AdaAIoTSys demo + repo | Dipole + LM (Ceres) on an Android phone | Not stated | — | — | — | **External BLE magnetometer array**, not the phone's sensor | [repo](https://github.com/zychen-cs/MagAndroid) |
| Wu et al. | 2022 | arXiv preprint | MLP trained on synthetic data vs L-BFGS dipole fit | Median 1.40 mm (MLP) vs 26.80 mm (baseline) | 0.2 × 0.2 × 0.15 m | 716.9 Hz | 1 | **16-sensor array**, not a phone | [arXiv](https://arxiv.org/abs/2211.07556) |
| MobilePosenet | 2025 | arXiv preprint | Lightweight network vs dipole + LM | 1.54 ± 1.03 mm vs 2.76 ± 1.58 mm (LM) | 90 × 90 × 80 mm | Not read | 1 | **16-sensor array**, not a phone | [arXiv](https://arxiv.org/abs/2501.02809) |
| uTrack | 2013 | UIST, peer-reviewed | Direct position and tilt from two sensors | Mean 4.84 mm in 3D | Hand-sized | 50 Hz | 1 | **Two magnetometers worn on the fingers**, not a phone | [page](https://ubicomplab.cs.washington.edu/publications/utrack) |

## What is still open

Each item below could be filed as its own GitHub issue.

1. **Continuous tracking quality — confirmed open.** No paper reports continuous
   millimetre-level position error with only the phone's sensor over a page-sized area. The
   best published figure (Abe et al.) is about 8 mm mean, and it degrades with distance.
2. **No public dataset — confirmed.** Exact-phrase searches on Zenodo, Hugging Face,
   Kaggle, IEEE DataPort and PhysioNet found nothing that pairs phone magnetometer readings
   with true stylus positions. The nearest is a 16-sensor surgical dataset (IEEE DataPort,
   2025, CC BY, 300 Hz).
3. **Pen-up / pen-down on paper.** S3 needs the screen's vibration, picked up by the
   tablet's IMU, and MagHacker segments per letter. Nobody detects contact on paper from the
   magnetic signal alone.
4. **Free magnet tilt.** One 3-axis sample gives three numbers against five unknowns.
   Published systems avoid this with a fixed plane, an IMU in the pen, fingerprints or a map.
5. **Cross-device calibration.** Sensors, ranges and saturation zones differ by phone.
   Only MagBoard publishes a quick re-calibration, using two cells.
6. **No head-to-head comparison on a phone.** Learned models beat dipole + LM only on
   16-sensor arrays. Nobody has compared the two with a single phone sensor.
7. **No maintained open-source phone implementation.** The repositories found have at
   most 2 stars, no licence, and none uses the phone's own sensor in a maintained project.

## What this means for magic_drawer

- Our pipeline (baseline subtraction, a 5-dot fit of magnet strength and sensor position,
  then dipole + Levenberg–Marquardt on the table plane) is closest to Abe et al. (2016). It
  is the same idea, but with a fitted model instead of a fixed analytic formula.
- **Copy** MagBoard's idea of a quick per-phone and per-magnet re-calibration from very few
  points, which our 5-dot fit already approaches.
- **Copy** Abe's rule of only tracking above the Earth-field magnitude, which matches our
  noise floor, and measure the saturation zone on each device.
- **Promise honestly:** about centimetre-level accuracy within roughly 15 cm of the
  phone's sensor, on a flat surface, with the pen held upright. Only claim more once our
  own Trace sessions measure it.
- Our session recorder and Trace mode can produce **the first public dataset** of this kind
  (gap 2), and a phone-only benchmark of model vs learned methods (gap 6).

## Method

- **Survey date:** 2026-12-08.
- **Search angles:** post-2016 phone magnet tracking; model-based vs learned methods;
  pen-up/pen-down; public datasets (Zenodo and Hugging Face APIs, plus Kaggle, IEEE
  DataPort, PhysioNet and paper repositories); open source (GitHub search API); shipping
  products; hardware limits (AKM AK09918 datasheet, Android and Apple documentation).
- **Hardware notes:**
  - The AK09918, one common phone part, gives 0.15 µT/LSB, a typical range of ±4912 µT
    and modes of 10, 20, 50 and 100 Hz.
  - Android caps `registerListener` at 200 Hz without `HIGH_SAMPLING_RATE_SENSORS`.
- **Not verified:**
  - MagPen's DOI and any numbers (the ACM page returned 403).
  - *Watch my Painting* (CHI EA 2020; 403).
  - MagX (MobiCom 2021; seen only in search snippets).
  - MagBoard section IV onward (read only as a summary).
  - Apple's magnetometer rate (the documentation did not render).
  - Shipping products: none found by search, which is not proof that none exist.

---

<div dir="rtl">

## ملخّص

المسألة **محلولة جزئياً فقط**. منذ عام 2013 استخدمت خمسة أنظمة بحثية على الأقل حساس
المغناطيس المدمج في الهاتف أو الجهاز اللوحي لاستشعار مغناطيس في قلم. لكن كل نظام منها
ضيّق المسألة حتى يصبح حلّها ممكناً: بعضها يتعرّف على الاتجاه أو الإيماءات فقط، وبعضها
يثبّت المغناطيس على سطح الطاولة، وبعضها يضيف إلى القلم حساس حركة وبطارية، وبعضها يتعرّف
على الحروف بدلاً من قياس الموضع. وأفضل نتيجة منشورة لتتبّع الموضع باستمرار بحساس الهاتف
وحده خطأٌ متوسطه نحو 8 مم ضمن 4 إلى 15 سم من الحساس. ولا توجد مجموعة بيانات عامة تجمع
قراءات حساس الهاتف بالمواضع الحقيقية للقلم، ولا تطبيق مفتوح المصدر يُصان، ولا منتج تجاري.

## ما زال مفتوحاً

- **جودة التتبّع المستمر:** لا أحد حقّق دقة بالمليمتر على مساحة بحجم صفحة بحساس الهاتف وحده.
- **غياب مجموعة بيانات عامة:** تأكّدنا من ذلك بالبحث في Zenodo وHugging Face وKaggle وغيرها.
- **رفع القلم ووضعه على الورق:** لا توجد طريقة تكتشفه من الإشارة المغناطيسية وحدها.
- **ميلان المغناطيس بحرية:** القراءة الواحدة تعطي ثلاثة أرقام مقابل خمسة مجاهيل.
- **المعايرة بين الأجهزة:** تختلف الحساسات ومناطق التشبّع من هاتف إلى آخر.
- **المقارنة بين النماذج المتعلّمة والنموذج الفيزيائي:** لم تُجرَ على هاتف بحساس واحد.

## ماذا يعني هذا لمشروعنا

طريقتنا، أي نموذج ثنائي القطب مع خوارزمية Levenberg–Marquardt ومعايرة على خمس نقاط، هي
الأقرب إلى عمل Abe وزملائه (2016)، لكنها تستخدم نموذجاً مُعايَراً بدلاً من صيغة ثابتة.
وعلينا أن نعد بدقة بحدود السنتيمتر ضمن نحو 15 سم من حساس الهاتف وعلى سطح مستوٍ، وألّا نعد
بأكثر من ذلك قبل أن تقيسه جلسات التتبّع الخاصة بنا. ويمكن لمسجّل الجلسات ووضع التتبّع
(Trace) أن ينتجا أول مجموعة بيانات عامة من هذا النوع، وأن يتيحا أول مقارنة عادلة على
الهاتف بين النموذج الفيزيائي والنماذج المتعلّمة.

</div>
