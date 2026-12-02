
package com.example.weekly_budget_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews

class BudgetWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        manager: AppWidgetManager,
        ids: IntArray
    ) {
        ids.forEach { updateOne(context, manager, it) }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)

        when (intent.action) {
            ACTION_ADD -> openApp(context, "add")
            ACTION_DEDUCT -> openApp(context, "expense")
        }
    }

    private fun openApp(context: Context, action: String) {
        val launch = context.packageManager
            .getLaunchIntentForPackage(context.packageName) ?: return

        launch.action = "es.antonborri.home_widget.action.LAUNCH"
        launch.data = android.net.Uri.parse(
            "budgettracker://$action"
        )

        launch.addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
            Intent.FLAG_ACTIVITY_CLEAR_TOP or
            Intent.FLAG_ACTIVITY_SINGLE_TOP
        )

        context.startActivity(launch)
    }

    companion object {

        const val ACTION_ADD =
            "com.example.weekly_budget_tracker.WIDGET_ADD"

        const val ACTION_DEDUCT =
            "com.example.weekly_budget_tracker.WIDGET_DEDUCT"

        fun updateOne(
            context: Context,
            manager: AppWidgetManager,
            id: Int
        ) {
            val prefs = context.getSharedPreferences(
                "HomeWidgetPreferences",
                Context.MODE_PRIVATE
            )

            val views = RemoteViews(
                context.packageName,
                R.layout.budget_widget
            )

            views.setTextViewText(
                R.id.widget_remaining,
                prefs.getString("remaining", "₱0.00")
            )

            views.setTextViewText(
                R.id.widget_budget,
                "Budget: " + prefs.getString("week_budget", "₱0.00")
            )

            views.setOnClickPendingIntent(
                R.id.widget_add,
                PendingIntent.getBroadcast(
                    context,
                    10,
                    Intent(context, BudgetWidgetProvider::class.java)
                        .setAction(ACTION_ADD),
                    PendingIntent.FLAG_UPDATE_CURRENT or
                        PendingIntent.FLAG_IMMUTABLE
                )
            )

            views.setOnClickPendingIntent(
                R.id.widget_deduct,
                PendingIntent.getBroadcast(
                    context,
                    11,
                    Intent(context, BudgetWidgetProvider::class.java)
                        .setAction(ACTION_DEDUCT),
                    PendingIntent.FLAG_UPDATE_CURRENT or
                        PendingIntent.FLAG_IMMUTABLE
                )
            )

            manager.updateAppWidget(id, views)
        }
    }
}
