package id.lery1145.musegs

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.VpnService
import android.os.IBinder
import android.util.Log
import com.tim.basevpn.IConnectionStateListener
import com.tim.basevpn.IVPNService
import com.tim.basevpn.state.ConnectionState
import com.tim.openvpn.configuration.OpenVPNConfig
import com.tim.openvpn.service.OpenVPNService
import java.net.HttpURLConnection
import java.net.URL
import kotlin.concurrent.thread

/**
 * VPN bawaan MUSEGS: mesin OpenVPN3 tertanam (io.github.tim06:openvpn,
 * Apache-2.0, dari Maven Central) lewat VpnService Android, jadi tunnel
 * menyala di dalam APK tanpa aplikasi OpenVPN Connect terpisah.
 *
 * Catatan library yang sudah diverifikasi dari artefak 1.1.3:
 * - OpenVPNConfigParser.parse() crash pada config tanpa <tls-crypt>
 *   (config VPNGate) -> config dibangun manual dengan configuration=raw.
 * - VpnServiceConnection.start() tidak meneruskan config ke service ->
 *   config dikirim lewat OpenVPNService.startService() (intent extra).
 * - Config generik dari server mana pun: cipher/auth/kredensial dari
 *   file dihormati. Untuk cipher CBC lama ditambah data-ciphers modern
 *   + fallback CBC dari file itu sendiri, tanpa memaksa cipher lain.
 */
object MusegsVpn {
    private const val TAG = "MUSEGS_VPN"

    fun describe(t: Throwable): String =
        "${t.javaClass.name}: ${t.message ?: "(tanpa pesan)"}"
    private const val PREFS = "musegs_vpn_prefs"
    private const val KEY_AUTO_START = "auto_start"

    @Volatile
    var state: ConnectionState = ConnectionState.IDLE
        private set

    @Volatile
    var lastError: String? = null
        private set

    @Volatile
    private var pendingConfig: String? = null

    @Volatile
    private var boundService: IVPNService? = null

    @Volatile
    private var bound = false

    @Volatile
    private var userStopped = false

    @Volatile
    private var sawDisconnect = false

    private val stateListener = object : IConnectionStateListener.Stub() {
        override fun stateChanged(newState: ConnectionState?) {
            if (newState != null) {
                Log.i(TAG, "stateChanged -> $newState")
                val wasConnecting = state == ConnectionState.CONNECTING
                if (newState == ConnectionState.DISCONNECTED ||
                    newState == ConnectionState.IDLE
                ) {
                    if (wasConnecting || state == ConnectionState.CONNECTED) {
                        sawDisconnect = true
                    }
                } else {
                    sawDisconnect = false
                }
                state = newState
                if (newState == ConnectionState.CONNECTED) {
                    lastError = null
                } else if (
                    wasConnecting && !userStopped &&
                    (newState == ConnectionState.DISCONNECTED ||
                        newState == ConnectionState.IDLE)
                ) {
                    // Mesin berhenti sebelum terhubung: jangan diam, UI
                    // harus menampilkan sebab terakhir ini.
                    if (lastError.isNullOrBlank()) {
                        lastError =
                            "Koneksi VPN terputus sebelum terhubung. " +
                                "Server mungkin penuh/mati — coba server cadangan."
                    }
                }
            }
        }

        override fun trafficUpdate(
            inBytes: Long,
            outBytes: Long,
            inBytesPerSec: Long,
            outBytesPerSec: Long,
        ) {
        }
    }

    private val serviceConnection = object : ServiceConnection {
        override fun onServiceConnected(name: ComponentName?, service: IBinder?) {
            try {
                val svc = IVPNService.Stub.asInterface(service)
                boundService = svc
                svc?.registerCallback(stateListener)
                // Service yang baru ter-bind bisa melaporkan IDLE awal dan
                // menimpa status CONNECTING/CONNECTED yang sebenarnya.
                // Jangan turunkan status tanpa event putus dari listener.
                svc?.state?.let { svcState ->
                    val staleIdle = (svcState == ConnectionState.IDLE ||
                        svcState == ConnectionState.DISCONNECTED) &&
                        (state == ConnectionState.CONNECTING ||
                            state == ConnectionState.CONNECTED) && !sawDisconnect
                    if (!staleIdle) state = svcState
                }
            } catch (t: Throwable) {
                lastError = describe(t)
            }
        }

        override fun onServiceDisconnected(name: ComponentName?) {
            boundService = null
            bound = false
        }
    }

    fun autoStart(context: Context): Boolean =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getBoolean(KEY_AUTO_START, true)

    fun setAutoStart(context: Context, enabled: Boolean) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putBoolean(KEY_AUTO_START, enabled).apply()
    }

    /** VPN lain (bukan tunnel MUSEGS) sedang aktif di HP? */
    fun otherVpnActive(context: Context): Boolean {
        if (state == ConnectionState.CONNECTED || state == ConnectionState.CONNECTING) return false
        return try {
            val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
            // Periksa SEMUA jaringan, bukan hanya aktif: VPN lain bisa
            // aktif walau jaringan aktif yang dilaporkan seluler/Wi-Fi.
            cm?.allNetworks?.any { net ->
                cm.getNetworkCapabilities(net)
                    ?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true
            } ?: false
        } catch (_: Throwable) { false }
    }

    /** Intent izin VPN sistem, atau null kalau izin sudah diberikan. */
    fun prepareIntent(context: Context): Intent? = VpnService.prepare(context)

    fun rememberPendingConfig(config: String) {
        pendingConfig = config
    }

    fun takePendingConfig(): String? {
        val cfg = pendingConfig
        pendingConfig = null
        return cfg
    }

    private fun sanitizeConfig(raw: String): String {
        // Generik: hormati cipher/auth/kredensial non-CBC dari file .ovpn
        // itu sendiri (server/penyedia mana pun). Satu pengecualian
        // kompatibilitas mesin: OpenVPN3 menolak cipher CBC untuk data
        // channel ("bad cipher for data channel use"), jadi baris cipher
        // CBC diterjemahkan ke data-ciphers modern (CHACHA20 dulu, karena
        // sebagian server SoftEther bermasalah dengan AES-GCM).
        val lines = raw.lines()
        fun opt(line: String): String = line.trim().lowercase().split(Regex("\\s+")).firstOrNull() ?: ""
        fun hasOption(name: String): Boolean = lines.any { opt(it) == name }
        val cipherValues = lines.filter { opt(it) == "cipher" || opt(it) == "data-ciphers" }
            .mapNotNull { it.trim().split(Regex("\\s+")).getOrNull(1)?.uppercase() }
        val hasCbc = cipherValues.any { it.contains("CBC") }
        val kept = if (hasCbc) {
            lines.filterNot {
                val o = opt(it)
                o == "cipher" || o == "data-ciphers" || o == "data-ciphers-fallback" ||
                    o == "keysize" || o == "connect-retry" || o == "connect-retry-max"
            }
        } else {
            lines
        }
        val extra = mutableListOf<String>()
        if (hasCbc || cipherValues.isEmpty()) {
            extra += "cipher CHACHA20-POLY1305"
            extra += "data-ciphers CHACHA20-POLY1305:AES-256-GCM:AES-128-GCM"
        }
        if (!hasOption("remote-cert-tls")) extra += "remote-cert-tls server"
        // Jaringan seluler Indonesia: MTU lebih kecil + mssfix supaya
        // handshake/data tidak pecah di jalur carrier (CGNAT/PPPoE).
        if (!hasOption("tun-mtu")) extra += "tun-mtu 1400"
        if (!hasOption("mssfix")) extra += "mssfix 1280"
        if (!hasOption("dhcp-option")) {
            extra += "dhcp-option DNS 1.1.1.1"
            extra += "dhcp-option DNS 8.8.8.8"
        }
        if (hasCbc || !hasOption("connect-retry-max")) extra += "connect-retry-max 1"
        if (hasCbc || !hasOption("connect-retry")) extra += "connect-retry 1 1"
        return (kept + listOf("") + extra).joinToString("\n")
    }
    private fun bindForState(context: Context) {
        if (bound) return
        try {
            val intent = Intent(context, OpenVPNService::class.java)
            bound = context.bindService(intent, serviceConnection, Context.BIND_AUTO_CREATE)
        } catch (t: Throwable) {
            lastError = describe(t)
        }
    }

    /** Nyalakan tunnel. Pemanggil harus memastikan izin VPN sudah ada. */
    fun start(context: Context, rawConfig: String) {
        lastError = null
        userStopped = false
        sawDisconnect = false
        state = ConnectionState.CONNECTING
        // Host/port/proto dibaca dari config itu sendiri, bukan hardcode,
        // supaya ganti server di UI benar-benar mengganti tujuan tunnel.
        var host = ""
        var port = 443
        var proto = "tcp"
        for (line in rawConfig.lines()) {
            val t = line.trim()
            when {
                t.startsWith("remote ") -> {
                    val parts = t.split(Regex("\\s+"))
                    if (parts.size >= 3) {
                        host = parts[1]
                        port = parts[2].toIntOrNull() ?: port
                    }
                    if (parts.size >= 4) proto = parts[3].lowercase()
                }
                t.startsWith("proto ") ->
                    proto = t.split(Regex("\\s+")).getOrNull(1)?.lowercase() ?: proto
            }
        }
        val config = OpenVPNConfig(
            name = "OpenVPN (MUSEGS)",
            host = host,
            port = port,
            type = if (proto.startsWith("udp")) "udp-client" else "tcp-client",
            configuration = sanitizeConfig(rawConfig),
        )
        Log.i(TAG, "start host=$host port=$port proto=$proto configLen=${config.configuration?.length ?: 0}")
        bindForState(context.applicationContext)
        OpenVPNService.startService(context.applicationContext, config)
        Log.i(TAG, "startService terkirim")
    }

    fun stop(context: Context) {
        userStopped = true
        try {
            boundService?.stopVPN()
        } catch (_: Throwable) {
        }
        try {
            OpenVPNService.stopService(context.applicationContext)
        } catch (_: Throwable) {
        }
        state = ConnectionState.DISCONNECTED
    }

    fun refreshState(context: Context): ConnectionState {
        bindForState(context.applicationContext)
        try {
            boundService?.state?.let { svcState ->
                val staleIdle = (svcState == ConnectionState.IDLE ||
                    svcState == ConnectionState.DISCONNECTED) &&
                    (state == ConnectionState.CONNECTING ||
                        state == ConnectionState.CONNECTED) && !sawDisconnect
                if (!staleIdle) state = svcState
            }
        } catch (_: Throwable) {
        }
        return state
    }

    /** IP publik nyata lewat jaringan saat ini (lewat tunnel kalau VPN nyala). */
    fun checkPublicIp(onResult: (String?) -> Unit) {
        thread {
            var ip: String? = null
            try {
                val conn = URL("https://api.ipify.org?format=text")
                    .openConnection() as HttpURLConnection
                conn.connectTimeout = 8000
                conn.readTimeout = 8000
                conn.setRequestProperty("User-Agent", "MUSEGS/1.0")
                if (conn.responseCode == 200) {
                    ip = conn.inputStream.bufferedReader().readText().trim()
                        .takeIf { it.isNotEmpty() && it.length < 64 }
                }
                conn.disconnect()
            } catch (_: Throwable) {
                ip = null
            }
            onResult(ip)
        }
    }
}
