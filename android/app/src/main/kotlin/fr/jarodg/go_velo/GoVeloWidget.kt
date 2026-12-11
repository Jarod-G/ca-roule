package fr.jarodg.go_velo

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** Widget d'écran d'accueil : le verdict du jour et le meilleur créneau. */
class GoVeloWidget : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val level = widgetData.getString("level", "maybe")
        val background = when (level) {
            "go" -> R.drawable.widget_bg_go
            "no" -> R.drawable.widget_bg_no
            else -> R.drawable.widget_bg_maybe
        }
        val ink = if (level == "no") 0xFFEDF1F5.toInt() else 0xFF1E2329.toInt()

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.go_velo_widget).apply {
                setInt(R.id.widget_root, "setBackgroundResource", background)
                setTextViewText(R.id.widget_day, widgetData.getString("day", "Go Vélo"))
                setTextViewText(R.id.widget_verdict, widgetData.getString("verdict", "…"))
                setTextViewText(
                    R.id.widget_window,
                    widgetData.getString("window", "Ouvre l’app pour charger la météo"),
                )
                setTextViewText(R.id.widget_detail, widgetData.getString("detail", ""))
                listOf(R.id.widget_day, R.id.widget_verdict, R.id.widget_window, R.id.widget_detail)
                    .forEach { setTextColor(it, ink) }
                setOnClickPendingIntent(
                    R.id.widget_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
