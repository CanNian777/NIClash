package io.niclash.proxy

import android.app.Activity
import android.content.Intent
import android.net.VpnService
import android.os.Bundle
import androidx.core.content.pm.ShortcutManagerCompat
import io.niclash.proxy.common.GlobalState
import io.niclash.proxy.common.QuickAction
import io.niclash.proxy.common.action
import io.niclash.proxy.common.shortcutId
import kotlinx.coroutines.launch

class QuickActionActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handle(intent)
        finish()
    }

    // A caller that repeats an action before this instance is gone reaches it here, not onCreate.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handle(intent)
    }

    private fun handle(intent: Intent) {
        val action = QuickAction.entries.firstOrNull { it.action == intent.action } ?: return
        ShortcutManagerCompat.reportShortcutUsed(this, action.shortcutId)
        val starting = action == QuickAction.START ||
            (action == QuickAction.TOGGLE && !ServiceState.isRunRequested)
        if (starting) {
            warmForegroundForColdStart()
        }
        GlobalState.launch {
            when (action) {
                QuickAction.START -> ServiceState.handleStartAction()
                QuickAction.STOP -> ServiceState.handleStopAction()
                QuickAction.TOGGLE -> ServiceState.handleToggleAction()
            }
        }
    }

    private fun warmForegroundForColdStart() {
        val state = application.sharedState
        val options = state.vpnOptions ?: return
        if (state.setupParams == null) return
        if (options.enable && VpnService.prepare(this) != null) return
        ServiceController.warmStartForeground(options.enable)
    }
}
