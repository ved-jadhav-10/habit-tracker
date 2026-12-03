package com.dailyos.habit_tracker

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** Home-screen summary of today. The app writes the text whenever its data changes. */
class TodayWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.today_widget).apply {
                setTextViewText(R.id.widget_date, widgetData.getString("date", "Today"))
                setTextViewText(R.id.widget_habits, widgetData.getString("habits", "Open the app to get started"))
                showText(this, R.id.widget_tasks, widgetData.getString("tasks", ""))
                showText(this, R.id.widget_next, widgetData.getString("next", ""))
                setProgressBar(R.id.widget_progress, 100, widgetData.getInt("progress", 0), false)
                setOnClickPendingIntent(
                    R.id.widget_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    private fun showText(views: RemoteViews, id: Int, text: String?) {
        views.setTextViewText(id, text ?: "")
        views.setViewVisibility(id, if (text.isNullOrEmpty()) View.GONE else View.VISIBLE)
    }
}
