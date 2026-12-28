package com.fkt.matematikavcisi

import android.app.Activity
import com.google.android.gms.common.api.ApiException
import com.google.android.gms.games.PlayGames
import com.google.android.gms.games.leaderboard.LeaderboardVariant
import com.google.android.gms.tasks.Task
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** Play Games sıralaması. Hazır eklentiler her skorda profil resmi de
 *  beklediği için Android'de doğrudan SDK kullanılır (lib/native_services.dart). */
class GamesChannel(private val activity: Activity) : MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "signedIn" -> PlayGames.getGamesSignInClient(activity).isAuthenticated
                .reply(result) { it.isAuthenticated }

            "signIn" -> PlayGames.getGamesSignInClient(activity).signIn()
                .reply(result) { it.isAuthenticated }

            "submit" -> PlayGames.getLeaderboardsClient(activity)
                .submitScoreImmediate(
                    call.argument<String>("id")!!,
                    call.argument<Number>("score")!!.toLong()
                )
                .reply(result) { true }

            "top" -> PlayGames.getLeaderboardsClient(activity)
                .loadTopScores(
                    call.argument<String>("id")!!,
                    LeaderboardVariant.TIME_SPAN_ALL_TIME,
                    LeaderboardVariant.COLLECTION_PUBLIC,
                    call.argument<Int>("count")!!,
                    true
                )
                .reply(result) { annotated ->
                    val data = annotated.get()
                    val rows = data?.scores?.map {
                        mapOf(
                            "r" to it.rank,
                            "n" to it.scoreHolderDisplayName,
                            "s" to it.rawScore,
                            "id" to it.scoreHolder?.playerId
                        )
                    }
                    data?.release()
                    rows ?: emptyList<Any>()
                }

            // Skor yoksa null. Sıra bilinmiyorsa (ör. gizli profil) r = -1.
            "mine" -> PlayGames.getLeaderboardsClient(activity)
                .loadCurrentPlayerLeaderboardScore(
                    call.argument<String>("id")!!,
                    LeaderboardVariant.TIME_SPAN_ALL_TIME,
                    LeaderboardVariant.COLLECTION_PUBLIC
                )
                .reply(result) { annotated ->
                    annotated.get()?.let {
                        mapOf(
                            "r" to it.rank,
                            "s" to it.rawScore,
                            "id" to it.scoreHolder?.playerId
                        )
                    }
                }

            else -> result.notImplemented()
        }
    }

    private fun <T> Task<T>.reply(result: MethodChannel.Result, map: (T) -> Any?) {
        addOnCompleteListener { task ->
            try {
                if (!task.isSuccessful) throw task.exception ?: IllegalStateException()
                result.success(map(task.result))
            } catch (e: Exception) {
                val code = (e as? ApiException)?.statusCode?.toString() ?: e.javaClass.simpleName
                result.error(code, e.message, null)
            }
        }
    }
}
