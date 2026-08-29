package com.follow.clash.service.models

data class NotificationParams(
    val title: String = "Atrium",
    val stopText: String = "STOP",
    val onlyStatisticsProxy: Boolean = false,
)
