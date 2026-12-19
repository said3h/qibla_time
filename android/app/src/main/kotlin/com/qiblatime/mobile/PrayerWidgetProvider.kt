package com.qiblatime.mobile

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import org.json.JSONArray
import java.util.Calendar
import java.util.TimeZone

class PrayerWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, widgetId)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: android.os.Bundle,
    ) {
        updateWidget(context, appWidgetManager, appWidgetId)
    }

    companion object {
        private const val PREFS_NAME = "HomeWidgetPreferences"
        private const val KEY_PRAYER = "next_prayer_name"
        private const val KEY_TIME = "next_prayer_time"
        private const val KEY_COUNTDOWN = "next_prayer_countdown"
        private const val KEY_DAILY_DUA_CYCLE = "daily_dua_cycle_v1"
        private const val LONG_WIDGET_MIN_HEIGHT_DP = 160
        private const val DAY_ZERO_UTC_MS = 1704067200000L

        fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            widgetId: Int
        ) {
            val prefs: SharedPreferences = context.getSharedPreferences(
                PREFS_NAME,
                Context.MODE_PRIVATE
            )

            val dash = "\u2014"
            val prayerName = prefs.getString(KEY_PRAYER, dash) ?: dash
            val prayerTime = prefs.getString(KEY_TIME, dash) ?: dash
            val countdown = prefs.getString(KEY_COUNTDOWN, dash) ?: dash
            val countdownPrefix = context.getString(R.string.widget_countdown_prefix).trim()
            val countdownText = if (countdownPrefix.isBlank()) {
                countdown
            } else {
                "$countdownPrefix $countdown"
            }

            val views = RemoteViews(context.packageName, R.layout.prayer_widget)
            views.setTextViewText(R.id.widget_prayer_name, prayerName)
            views.setTextViewText(R.id.widget_prayer_time, prayerTime)
            views.setTextViewText(R.id.widget_countdown, countdownText)

            val options = appWidgetManager.getAppWidgetOptions(widgetId)
            val isLong = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT) >=
                LONG_WIDGET_MIN_HEIGHT_DP
            val dailyDua = selectDailyDua(
                prefs.getString(KEY_DAILY_DUA_CYCLE, null),
                Calendar.getInstance(),
            )
            views.setViewVisibility(
                R.id.widget_dua_container,
                if (isLong && dailyDua != null) android.view.View.VISIBLE
                else android.view.View.GONE,
            )
            if (isLong) {
                views.setViewVisibility(R.id.widget_label, android.view.View.GONE)
                views.setViewVisibility(R.id.widget_countdown, android.view.View.GONE)
                views.setViewVisibility(R.id.widget_open_btn, android.view.View.GONE)
                views.setTextViewTextSize(
                    R.id.widget_prayer_name,
                    android.util.TypedValue.COMPLEX_UNIT_SP,
                    19f,
                )
                views.setTextViewTextSize(
                    R.id.widget_prayer_time,
                    android.util.TypedValue.COMPLEX_UNIT_SP,
                    12f,
                )
            } else {
                views.setViewVisibility(R.id.widget_label, android.view.View.VISIBLE)
                views.setViewVisibility(R.id.widget_countdown, android.view.View.VISIBLE)
                views.setViewVisibility(R.id.widget_open_btn, android.view.View.VISIBLE)
                views.setTextViewTextSize(
                    R.id.widget_prayer_name,
                    android.util.TypedValue.COMPLEX_UNIT_SP,
                    26f,
                )
                views.setTextViewTextSize(
                    R.id.widget_prayer_time,
                    android.util.TypedValue.COMPLEX_UNIT_SP,
                    14f,
                )
            }
            if (isLong && dailyDua != null) {
                views.setTextViewText(R.id.widget_dua_arabic, dailyDua.getString("arabicText"))
                views.setTextViewText(R.id.widget_dua_translation, dailyDua.getString("translation"))
                views.setTextViewText(
                    R.id.widget_dua_source,
                    "${dailyDua.getString("source")} · ${dailyDua.getString("reference")}",
                )
                val duaIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("qiblatime://daily-dua?id=${Uri.encode(dailyDua.getString("id"))}"),
                )
                views.setOnClickPendingIntent(R.id.widget_dua_container, duaIntent)
            }

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

            appWidgetManager.updateAppWidget(widgetId, views)
        }

        private fun selectDailyDua(rawCycle: String?, localDate: Calendar): org.json.JSONObject? {
            if (rawCycle.isNullOrBlank()) return null
            val cycle = try {
                JSONArray(rawCycle)
            } catch (_: Exception) {
                return null
            }
            if (cycle.length() == 0) return null

            val utc = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply {
                clear()
                set(
                    localDate.get(Calendar.YEAR),
                    localDate.get(Calendar.MONTH),
                    localDate.get(Calendar.DAY_OF_MONTH),
                )
            }
            val dayNumber = Math.floorDiv(utc.timeInMillis - DAY_ZERO_UTC_MS, 86_400_000L)
            val index = Math.floorMod(dayNumber, cycle.length().toLong()).toInt()
            return cycle.optJSONObject(index)
        }
    }
}
