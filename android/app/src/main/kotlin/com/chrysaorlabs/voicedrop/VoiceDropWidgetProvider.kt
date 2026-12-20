package com.chrysaorlabs.voicedrop

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class VoiceDropWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.voicedrop_widget).apply {
                val pendingCount = widgetData.getInt("pending_count", 0)
                setTextViewText(
                    R.id.widget_count,
                    if (pendingCount == 0) "All clear" else "$pendingCount pending",
                )

                val task1 = widgetData.getString("task_1", "") ?: ""
                val task1Meta = widgetData.getString("task_1_meta", "") ?: ""
                val task2 = widgetData.getString("task_2", "") ?: ""
                val task2Meta = widgetData.getString("task_2_meta", "") ?: ""
                val task3 = widgetData.getString("task_3", "") ?: ""

                if (task1.isEmpty()) {
                    setViewVisibility(R.id.widget_empty, View.VISIBLE)
                    setViewVisibility(R.id.widget_row_1, View.GONE)
                    setViewVisibility(R.id.widget_row_2, View.GONE)
                    setViewVisibility(R.id.widget_row_3, View.GONE)
                } else {
                    setViewVisibility(R.id.widget_empty, View.GONE)
                    setViewVisibility(R.id.widget_row_1, View.VISIBLE)
                    setTextViewText(R.id.widget_task_1, task1)
                    if (task1Meta.isNotEmpty()) {
                        setViewVisibility(R.id.widget_task_1_meta, View.VISIBLE)
                        setTextViewText(R.id.widget_task_1_meta, task1Meta)
                    } else {
                        setViewVisibility(R.id.widget_task_1_meta, View.GONE)
                    }

                    if (task2.isNotEmpty()) {
                        setViewVisibility(R.id.widget_row_2, View.VISIBLE)
                        setTextViewText(R.id.widget_task_2, task2)
                        if (task2Meta.isNotEmpty()) {
                            setViewVisibility(R.id.widget_task_2_meta, View.VISIBLE)
                            setTextViewText(R.id.widget_task_2_meta, task2Meta)
                        } else {
                            setViewVisibility(R.id.widget_task_2_meta, View.GONE)
                        }
                    } else {
                        setViewVisibility(R.id.widget_row_2, View.GONE)
                    }

                    if (task3.isNotEmpty()) {
                        setViewVisibility(R.id.widget_row_3, View.VISIBLE)
                        setTextViewText(R.id.widget_task_3, task3)
                    } else {
                        setViewVisibility(R.id.widget_row_3, View.GONE)
                    }
                }

                // Tap header info or task list body -> open VoiceDrop inbox
                val openAppIntent = Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
                val openAppPending = PendingIntent.getActivity(
                    context,
                    100,
                    openAppIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                setOnClickPendingIntent(R.id.widget_header_open, openAppPending)
                setOnClickPendingIntent(R.id.widget_body_open, openAppPending)

                // Tap "Dump" pill -> deep-link directly into voice capture
                val capturePending = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("voicedrop://capture"),
                )
                setOnClickPendingIntent(R.id.widget_dump_button, capturePending)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
