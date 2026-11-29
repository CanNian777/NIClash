package io.niclash.proxy

import android.animation.Animator
import android.animation.AnimatorListenerAdapter
import android.animation.AnimatorSet
import android.animation.ObjectAnimator
import android.os.Bundle
import android.view.View
import android.view.animation.PathInterpolator
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import io.niclash.proxy.plugins.AppPlugin
import io.niclash.proxy.plugins.BatteryPlugin
import io.niclash.proxy.plugins.LinkPlugin
import io.niclash.proxy.plugins.ServicePlugin
import io.niclash.proxy.plugins.TilePlugin
import io.niclash.proxy.plugins.WifiSsidPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        val splashScreen = installSplashScreen()
        super.onCreate(savedInstanceState)

        splashScreen.setOnExitAnimationListener { splashScreenView ->
            var removed = false
            fun safeRemove() {
                if (!removed) {
                    removed = true
                    runCatching { splashScreenView.remove() }
                }
            }

            runCatching {
                val container = splashScreenView.view
                val iconView = runCatching { splashScreenView.iconView }.getOrNull()
                val easeOut = PathInterpolator(0.22f, 1f, 0.36f, 1f)
                val animators = mutableListOf<Animator>()

                if (iconView != null) {
                    val liftPx = -16f * resources.displayMetrics.density
                    animators += ObjectAnimator.ofFloat(iconView, View.SCALE_X, 1f, 1.14f).apply {
                        duration = 320L
                        interpolator = easeOut
                    }
                    animators += ObjectAnimator.ofFloat(iconView, View.SCALE_Y, 1f, 1.14f).apply {
                        duration = 320L
                        interpolator = easeOut
                    }
                    animators += ObjectAnimator.ofFloat(iconView, View.TRANSLATION_Y, 0f, liftPx).apply {
                        duration = 320L
                        interpolator = easeOut
                    }
                    animators += ObjectAnimator.ofFloat(iconView, View.ALPHA, 1f, 0f).apply {
                        duration = 260L
                        interpolator = easeOut
                    }
                }

                animators += ObjectAnimator.ofFloat(container, View.SCALE_X, 1f, 1.04f).apply {
                    startDelay = 50L
                    duration = 330L
                    interpolator = easeOut
                }
                animators += ObjectAnimator.ofFloat(container, View.SCALE_Y, 1f, 1.04f).apply {
                    startDelay = 50L
                    duration = 330L
                    interpolator = easeOut
                }
                animators += ObjectAnimator.ofFloat(container, View.ALPHA, 1f, 0f).apply {
                    startDelay = 60L
                    duration = 320L
                    interpolator = easeOut
                }

                AnimatorSet().apply {
                    playTogether(animators)
                    addListener(object : AnimatorListenerAdapter() {
                        override fun onAnimationEnd(animation: Animator) = safeRemove()
                        override fun onAnimationCancel(animation: Animator) = safeRemove()
                    })
                    start()
                }
            }.onFailure {
                safeRemove()
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(AppPlugin())
        flutterEngine.plugins.add(BatteryPlugin())
        flutterEngine.plugins.add(LinkPlugin())
        flutterEngine.plugins.add(ServicePlugin())
        flutterEngine.plugins.add(TilePlugin())
        flutterEngine.plugins.add(WifiSsidPlugin())
        ServiceState.attachFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        flutterEngine?.let(ServiceState::detachFlutterEngine)
        super.onDestroy()
    }
}
