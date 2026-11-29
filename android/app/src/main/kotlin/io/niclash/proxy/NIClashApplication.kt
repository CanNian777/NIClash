package io.niclash.proxy

import android.app.Application
import android.content.Context
import io.niclash.proxy.common.GlobalState

class NIClashApplication : Application() {
    override fun attachBaseContext(base: Context?) {
        super.attachBaseContext(base)
        GlobalState.init(this)
    }
}
