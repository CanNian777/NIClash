package io.niclash.proxy.service.models

data class NotificationParams(
    val title: String = "NIClash",
    val stopText: String = "STOP",
    val onlyStatisticsProxy: Boolean = false,
    val showStopAction: Boolean = true,
)
