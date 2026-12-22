# تشغيل وتصدير JOPAN RACING على Android

## فتح المشروع على الهاتف
1. ثبّت Godot Editor for Android من مصدر Godot الرسمي أو متجر Google Play.
2. نزّل ملفات المشروع من GitHub بصيغة ZIP.
3. فك الضغط داخل مجلد يسهل الوصول إليه.
4. افتح Godot واختر Import ثم حدّد مجلد المشروع الذي يحتوي على `project.godot`.
5. افتح المشروع وشغّل المشهد الرئيسي.

ملاحظة: محرر Godot على Android ما زال في مرحلة الوصول المبكر، وقد تختلف سهولة الاستخدام والأداء بحسب الهاتف.

## إعداد تصدير APK
- ثبّت Export Templates المطابقة لإصدار Godot.
- أضف Android Export Preset من قائمة Project > Export.
- أكمل إعداد Android SDK/JDK إذا طلب المحرر ذلك.
- اختبر Debug APK أولاً على جهازك.
- لا ترفع مفاتيح التوقيع أو كلمات المرور إلى GitHub.

## ملاحظات
هذا المستودع لا يحتوي على APK جاهز حتى الآن، ولا يحتوي على مفاتيح توقيع. يلزم تشغيل المشروع وفحصه على Godot قبل إصدار ملف تثبيت موثوق.

## مراجع Godot الرسمية
- https://docs.godotengine.org/en/4.6/tutorials/editor/using_the_android_editor.html
- https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_android.html
- https://docs.godotengine.org/en/4.6/tutorials/rendering/renderers.html
