# تشغيل وتصدير JOPAN RACING على Android

## إنشاء APK من GitHub (الطريقة الأسهل)

تم تجهيز ملف Android Export Preset وسير عمل GitHub Actions لبناء نسخة **Debug APK** مجانية.

1. افتح تبويب **Actions** في مستودع [JOPAN RACING](https://github.com/adeljopan81-byte/JOPAN-RACING-).
2. اختر سير العمل **Build Android APK**.
3. اضغط **Run workflow** ثم أكّد التشغيل.
4. انتظر حتى تصبح النتيجة خضراء (Success).
5. افتح تشغيل البناء الناجح، وانزل إلى **Artifacts**.
6. نزّل `JOPAN-RACING-Android-debug`، ثم فك ملف ZIP وثبّت APK على هاتف Android.

يمكن أيضاً أن يبدأ البناء تلقائياً عند دفع تغييرات تخص المشروع إلى فرع `main`.

## ما نوع ملف APK؟

- الملف الناتج نسخة Debug للتجربة، وليس إصدار متجر Google Play.
- يستخدم البناء مفتاح Debug مؤقتاً يُنشأ داخل GitHub Actions؛ لا توجد مفاتيح توقيع خاصة أو أسرار مطلوبة في المستودع.
- صلاحية ملف Artifact هي 14 يوماً.
- لا تُعدّل إعدادات التوقيع إلى Release ولا ترفع أي keystore أو كلمة مرور إلى GitHub.
- نجاح البناء لا يغني عن تجربة اللعبة بصرياً وعلى الهاتف، وفحص الأداء والحرارة واللمس.

## فتح المشروع مباشرة على Android

1. ثبّت Godot Editor for Android من مصدر Godot الرسمي أو متجر Google Play.
2. نزّل ملفات المشروع من GitHub بصيغة ZIP وفك الضغط.
3. افتح Godot واختر Import ثم حدّد مجلد المشروع الذي يحتوي على `project.godot`.
4. افتح المشروع وشغّل المشهد الرئيسي.

ملاحظة: محرر Godot على Android قد تختلف سهولة استخدامه وأداؤه بحسب الهاتف.

## مراجع Godot الرسمية

- https://docs.godotengine.org/en/4.6/tutorials/editor/using_the_android_editor.html
- https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_android.html
- https://docs.godotengine.org/en/4.6/tutorials/rendering/renderers.html
