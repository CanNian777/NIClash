package io.niclash.proxy.service.modules

import android.app.Notification
import android.app.Notification.FOREGROUND_SERVICE_IMMEDIATE
import android.app.NotificationManager
import android.app.Service
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.content.getSystemService
import io.niclash.proxy.common.BroadcastAction
import io.niclash.proxy.common.Components
import io.niclash.proxy.common.GlobalState
import io.niclash.proxy.common.broadcastPendingIntent
import io.niclash.proxy.common.ensureNotificationChannel
import io.niclash.proxy.common.receiveBroadcastFlow
import io.niclash.proxy.common.startForeground
import io.niclash.proxy.common.stopForegroundCompat
import io.niclash.proxy.common.toPendingIntent
import io.niclash.proxy.service.R
import io.niclash.proxy.service.ServiceConfig
import io.niclash.proxy.service.SpeedTextReader
import io.niclash.proxy.service.models.NotificationParams
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.onStart
import kotlinx.coroutines.launch

private data class ExtendedNotificationParams(
    val title: String,
    val stopText: String,
    val showStopAction: Boolean,
    val contentText: String,
)

private fun createBaseNotificationBuilder(service: Service): NotificationCompat.Builder {
    val intent = Intent(Intent.ACTION_MAIN).apply {
        addCategory(Intent.CATEGORY_LAUNCHER)
        component = Components.mainActivity
        addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP,
        )
    }
    val largeIcon = runCatching {
        BitmapFactory.decodeResource(service.resources, R.drawable.ic_notification_avatar)
    }.getOrNull()

    return NotificationCompat.Builder(
        service,
        GlobalState.NOTIFICATION_CHANNEL,
    ).apply {
        setSmallIcon(R.drawable.ic_service)
        largeIcon?.let(::setLargeIcon)
        setColor(0xFF2EA7F2.toInt())
        setContentTitle("NIClash")
        setContentIntent(intent.toPendingIntent)
        setPriority(NotificationCompat.PRIORITY_LOW)
        setCategory(NotificationCompat.CATEGORY_SERVICE)
        setOngoing(true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            foregroundServiceBehavior = FOREGROUND_SERVICE_IMMEDIATE
        }
        setShowWhen(true)
        setOnlyAlertOnce(true)
    }
}

/**
 * Promotes the service to foreground immediately inside [Service.onStartCommand]
 * so cold starts (Always-On VPN, QS tile, launcher shortcuts) always satisfy
 * Android 12+ foreground-service start deadlines before Core initialization completes.
 */
internal fun Service.startForegroundPlaceholder() {
    ensureNotificationChannel()
    val params = ServiceConfig.notificationParams.value
    val title = params.title.takeIf { it.isNotBlank() } ?: "NIClash"
    val notification: Notification = createBaseNotificationBuilder(this)
        .setContentTitle(title)
        .build()
    startForeground(notification)
}

internal class NotificationModule(
    private val service: Service,
    private val scope: CoroutineScope,
) : ServiceModule {
    private val speedTexts = SpeedTextReader()
    private val notificationLock = Any()
    private var isForeground = false
    private var isStopped = false

    private val notificationManager by lazy {
        service.getSystemService<NotificationManager>()
    }

    private val NotificationParams.extended: ExtendedNotificationParams
        get() = ExtendedNotificationParams(
            title.takeIf { it.isNotBlank() } ?: "NIClash",
            stopText,
            showStopAction,
            speedTexts.read(onlyStatisticsProxy),
        )

    override fun start() {
        service.ensureNotificationChannel()
        synchronized(notificationLock) {
            isStopped = false
            isForeground = false
        }
        update(ServiceConfig.notificationParams.value.extended)
        scope.launch {
            // Some ROMs, vivo's among them, drop updates posted behind the
            // keyguard, so unlocking restarts the loop to post once more.
            // SystemUI, an app, sends USER_PRESENT, which a receiver that is
            // not exported never gets; all three actions are protected.
            service.receiveBroadcastFlow(exported = true) {
                addAction(Intent.ACTION_SCREEN_ON)
                addAction(Intent.ACTION_SCREEN_OFF)
                addAction(Intent.ACTION_USER_PRESENT)
            }.map { intent ->
                intent.action != Intent.ACTION_SCREEN_OFF
            }.onStart {
                emit(isScreenOn())
            }.collectLatest { screenOn ->
                if (!screenOn) return@collectLatest
                combine(
                    flow {
                        while (true) {
                            delay(1_000)
                            emit(Unit)
                        }
                    },
                    ServiceConfig.notificationParams,
                ) { _, params ->
                    params.extended
                }.distinctUntilChanged()
                    .collect(::update)
            }
        }
    }

    private fun isScreenOn() =
        service.getSystemService<PowerManager>()?.isInteractive ?: true

    private val notificationBuilder: NotificationCompat.Builder by lazy {
        createBaseNotificationBuilder(service)
    }

    private val stopIntent by lazy { BroadcastAction.NOTIFICATION_STOP.broadcastPendingIntent }

    private fun update(params: ExtendedNotificationParams) {
        synchronized(notificationLock) {
            if (isStopped) return
            val notification = with(notificationBuilder) {
                setContentTitle(params.title)
                setContentText(params.contentText)
                clearActions()
                if (params.showStopAction) {
                    addAction(0, params.stopText, stopIntent)
                }
                build()
            }
            if (!isForeground) {
                service.startForeground(notification)
                isForeground = true
            } else {
                val manager = notificationManager
                if (manager != null) {
                    manager.notify(GlobalState.NOTIFICATION_ID, notification)
                } else {
                    service.startForeground(notification)
                }
            }
        }
    }

    override fun stop() = synchronized(notificationLock) {
        isStopped = true
        isForeground = false
        service.stopForegroundCompat()
    }
}
