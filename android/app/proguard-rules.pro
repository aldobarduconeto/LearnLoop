# Regras R8 para o build release reduzido. Mantêm bibliotecas nativas/JNI usadas
# pela IA local (LiteRT-LM) e pelo WebView do YouTube.
-keep class com.google.ai.edge.** { *; }
-keep class com.google.mediapipe.** { *; }
-keep class org.tensorflow.** { *; }
-keep class com.pichillilorenzo.** { *; }
-keepclasseswithmembernames class * { native <methods>; }
-dontwarn com.google.ai.edge.**
-dontwarn com.google.mediapipe.**
-dontwarn org.tensorflow.**
-dontwarn javax.annotation.**
