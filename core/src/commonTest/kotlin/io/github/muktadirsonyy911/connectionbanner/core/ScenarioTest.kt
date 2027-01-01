package io.github.muktadirsonyy911.connectionbanner.core

import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.boolean
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.int
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.long
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** Runs spec/scenarios.json against the engine, on a clock the test moves. */
class ScenarioTest {
    @Test
    fun allScenarios() {
        val scenarios = Json.parseToJsonElement(SCENARIOS_JSON).jsonObject.getValue("scenarios").jsonArray
        assertTrue(scenarios.isNotEmpty())
        val failures = scenarios.mapNotNull { element ->
            val scenario = element.jsonObject
            runCatching { run(scenario) }.exceptionOrNull()
                ?.let { "${scenario.getValue("name").jsonPrimitive.content}: ${it.message}" }
        }
        assertEquals(emptyList(), failures)
    }

    private fun run(scenario: JsonObject) {
        val config = ConnectionConfig("https://api.example.com/v1/")
        scenario["config"]?.jsonObject?.forEach { (key, value) ->
            when (key) {
                "serverUrl" -> config.serverUrl = value.jsonPrimitive.contentOrNull
                "showSlowBanner" -> config.showSlowBanner = value.jsonPrimitive.boolean
                "signInPageCheck" -> config.signInPageCheck = value.jsonPrimitive.boolean
                "hiddenBanners" -> config.hiddenBanners =
                    value.jsonArray.map { BannerType.of(it.jsonPrimitive.content)!! }.toSet()
                else -> error("Unknown config $key")
            }
        }
        val phone = FakePlatform()
        phone.setWorld(scenario)
        val engine = ConnectionEngine(config, phone) {}
        engine.start()
        scenario.getValue("steps").jsonArray.forEachIndexed { index, element ->
            val step = element.jsonObject
            phone.setWorld(step)
            step.forEach { (key, value) ->
                when (key) {
                    "server", "internet", "secondInternet", "signInPage" -> Unit
                    "wait" -> phone.advance(value.jsonPrimitive.long)
                    "network" -> phone.onNetwork(
                        when (value.jsonPrimitive.content) {
                            "false" -> NetworkType.NONE
                            "true" -> NetworkType.OTHER
                            "wifi" -> NetworkType.WIFI
                            "mobile" -> NetworkType.MOBILE
                            "vpn" -> NetworkType.VPN
                            "app_blocked" -> NetworkType.APP_BLOCKED
                            else -> error("Unknown network $value")
                        },
                    )
                    "background" -> phone.onForeground(false)
                    "foreground" -> phone.onForeground(true)
                    "apiAnswer" -> engine.apiAnswered(value.jsonPrimitive.long)
                    "apiFailure" -> engine.apiFailed()
                    "retry" -> engine.retry()
                    "dismiss" -> engine.dismiss()
                    "expect" -> expect(value.jsonObject, engine.state, phone, "step ${index + 1}")
                    else -> error("Unknown step $key")
                }
            }
        }
    }

    private fun expect(want: JsonObject, state: ConnectionState, phone: FakePlatform, at: String) {
        want.forEach { (key, value) ->
            val actual = when (key) {
                "status" -> JsonPrimitive(state.status.wireName)
                "banner" -> state.banner?.let { JsonPrimitive(it.wireName) } ?: JsonNull
                "reconnects" -> JsonPrimitive(state.reconnectCount)
                "checks" -> JsonPrimitive(phone.serverChecks)
                "checking" -> JsonPrimitive(state.checking)
                else -> error("Unknown expectation $key")
            }
            assertEquals(value.toString(), actual.toString(), "$at, $key")
        }
    }

    @Test
    fun originOfAnAddress() {
        assertEquals("https://a.com:8443", ConnectionEngine.originOf("https://a.com:8443/api/v1?x=1"))
        assertEquals("http://a.com", ConnectionEngine.originOf(" http://a.com "))
        assertNull(ConnectionEngine.originOf("a.com/api"))
        assertNull(ConnectionEngine.originOf(""))
    }

    @Test
    fun textsAndColorsMatchTheSpec() {
        val spec = Json.parseToJsonElement(BANNER_JSON).jsonObject
        for ((language, element) in spec.getValue("texts").jsonObject) {
            val want = element.jsonObject
            val texts = BannerTexts.forLanguage(language)
            for (type in BannerType.entries) {
                val (title, message) = want.getValue(type.wireName).jsonArray.map { it.jsonPrimitive.content }
                assertEquals(title, texts.title(type))
                assertEquals(message, texts.message(type))
            }
            assertEquals(want.getValue("retry").jsonPrimitive.content, texts.retry)
            assertEquals(want.getValue("checking").jsonPrimitive.content, texts.checking)
            assertEquals(want.getValue("settings").jsonPrimitive.content, texts.settings)
            assertEquals(want.getValue("dismiss").jsonPrimitive.content, texts.dismiss)
        }
        val settings = spec.getValue("settings").jsonObject.values.map { banners ->
            banners.jsonArray.map { BannerType.of(it.jsonPrimitive.content) }.toSet()
        }
        assertTrue(settingsBanners in settings)
        val colors = spec.getValue("colors").jsonObject
        for (type in BannerType.entries) {
            val hex = colors.getValue(type.wireName).jsonPrimitive.content.removePrefix("#")
            assertEquals("ff$hex".lowercase(), BannerColors().of(type).toUInt().toString(16))
        }
    }

    @Test
    fun bridgeMaps() {
        val config = ConnectionConfig.fromMap(
            mapOf(
                "serverUrl" to "https://a.com",
                "slowAfterMs" to 1500,
                "showSlowBanner" to false,
                "signInPageCheck" to false,
                "hiddenBanners" to listOf("back_online", "from_a_newer_version"),
            ),
        )
        assertEquals("https://a.com", config.serverUrl)
        assertEquals(1500, config.slowAfterMs)
        assertEquals(false, config.showSlowBanner)
        assertEquals(false, config.signInPageCheck)
        assertEquals(true, ConnectionConfig.fromMap(emptyMap()).signInPageCheck)
        assertEquals(setOf(BannerType.BACK_ONLINE), config.hiddenBanners)
        assertEquals(45_000, config.connectedIntervalMs)
        assertEquals(
            mapOf(
                "status" to "disconnected",
                "banner" to "offline",
                "reconnectCount" to 2,
                "checking" to false,
            ),
            ConnectionState(ConnectionStatus.DISCONNECTED, BannerType.OFFLINE, 2).toMap(),
        )
        assertEquals(
            mapOf("status" to "connected", "reconnectCount" to 0, "checking" to false),
            ConnectionState(ConnectionStatus.CONNECTED, null, 0).toMap(),
        )
    }

    @Test
    fun ownOfflineLookServesTheOtherNoInternetBanners() {
        val texts = BannerTexts.english()
            .set(BannerType.WIFI_NO_INTERNET, "Wi-Fi", "w")
            .set(BannerType.OFFLINE, "Hors ligne", "h")
        assertEquals("Hors ligne", texts.title(BannerType.MOBILE_NO_INTERNET))
        assertEquals("Wi-Fi", texts.title(BannerType.WIFI_NO_INTERNET))
        val colors = BannerColors().apply { offline = 1; wifiNoInternet = 2 }
        assertEquals(1, colors.of(BannerType.MOBILE_NO_INTERNET))
        assertEquals(2, colors.of(BannerType.WIFI_NO_INTERNET))
    }

    @Test
    fun languageTags() {
        assertEquals("Retry", BannerTexts.forLanguage("fr").retry)
        assertEquals(BannerTexts.bangla().retry, BannerTexts.forLanguage("bn_BD").retry)
        assertEquals(BannerTexts.bangla().retry, BannerTexts.forLanguage("bn-BD").retry)
    }
}

private class FakePlatform : Platform {
    private class Task(val at: Long, val order: Int, val action: () -> Unit)

    private var now = 0L
    private var order = 0
    private val tasks = mutableListOf<Task>()
    private var server = Json.parseToJsonElement("""{"status":200,"ms":100}""").jsonObject
    private var internet = Json.parseToJsonElement("""{"status":204,"ms":100}""").jsonObject

    private var secondInternet: JsonObject? = null
    private var signInPage = Json.parseToJsonElement("""{"found":false,"ms":50}""").jsonObject

    var serverChecks = 0
    lateinit var onNetwork: (NetworkType) -> Unit
    lateinit var onForeground: (Boolean) -> Unit

    fun setWorld(step: JsonObject) {
        step["server"]?.let { server = it.jsonObject }
        step["internet"]?.let { internet = it.jsonObject }
        step["secondInternet"]?.let { secondInternet = it.jsonObject }
        step["signInPage"]?.let { signInPage = it.jsonObject }
    }

    fun advance(ms: Long) {
        val end = now + ms
        while (true) {
            val task = tasks.filter { it.at <= end }.minWithOrNull(compareBy({ it.at }, { it.order })) ?: break
            tasks.remove(task)
            now = task.at
            task.action()
        }
        now = end
    }

    override fun nowMs() = now

    override fun random() = 0.5

    override fun schedule(delayMs: Long, action: () -> Unit): () -> Unit {
        val task = Task(now + delayMs, order++, action)
        tasks += task
        return { tasks.remove(task) }
    }

    override fun onMain(action: () -> Unit) = action()

    override fun head(url: String, timeoutMs: Long, callback: (ProbeAnswer) -> Unit) {
        val defaults = ConnectionConfig()
        val toServer = url != defaults.internetCheckUrl && url != defaults.secondCheckUrl
        if (toServer) serverChecks++
        val world = when (url) {
            defaults.internetCheckUrl -> internet
            defaults.secondCheckUrl -> secondInternet ?: internet
            else -> server
        }
        if ("hang" in world) return
        val answer = when (world["fail"]?.jsonPrimitive?.content) {
            null -> ProbeAnswer.Status(world.getValue("status").jsonPrimitive.int)
            "tls" -> ProbeAnswer.InterceptedTls
            "date" -> ProbeAnswer.WrongDate
            else -> ProbeAnswer.None
        }
        schedule(world.getValue("ms").jsonPrimitive.long) { callback(answer) }
    }

    override fun findSignInPage(
        urls: List<String>,
        timeoutMs: Long,
        callback: (found: Boolean) -> Unit,
    ) {
        if ("hang" in signInPage) return
        val found = signInPage.getValue("found").jsonPrimitive.boolean
        schedule(signInPage.getValue("ms").jsonPrimitive.long) { callback(found) }
    }

    override fun startNetworkUpdates(onChange: (NetworkType) -> Unit) {
        onNetwork = onChange
    }

    override fun startLifecycleUpdates(onChange: (foreground: Boolean) -> Unit) {
        onForeground = onChange
    }

    override fun openSettings(type: BannerType) = Unit

    override fun stop() = Unit
}
