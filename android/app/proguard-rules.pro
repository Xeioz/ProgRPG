# Scheduled notification cache uses Gson TypeToken<List<NotificationDetails>>.
# Preserve generic metadata in R8 full mode (including anonymous subclasses).
-keepattributes Signature,InnerClasses,EnclosingMethod
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken { *; }

# These models are serialized by field name and reconstructed through reflection.
-keep class com.dexterous.flutterlocalnotifications.models.** { *; }
