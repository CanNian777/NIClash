package io.niclash.proxy.service.models

import io.niclash.proxy.common.AccessControlMode
import com.google.gson.Gson
import java.net.Inet4Address
import java.net.Inet6Address
import java.net.InetAddress

data class AccessControlProps(
    val enable: Boolean = false,
    val mode: AccessControlMode = AccessControlMode.REJECT_SELECTED,
    val acceptList: List<String> = emptyList(),
    val rejectList: List<String> = emptyList(),
)

data class VpnOptions(
    val enable: Boolean = true,
    val port: Int = 7890,
    val ipv6: Boolean = false,
    val dnsHijacking: Boolean = true,
    val accessControlProps: AccessControlProps = AccessControlProps(),
    val allowBypass: Boolean = true,
    val systemProxy: Boolean = true,
    val bypassDomain: List<String> = emptyList(),
    val stack: String = "gvisor",
    val routeAddress: List<String> = emptyList(),
    val mtu: Int = 0,
    val congestionController: String? = null,
)

private const val DEFAULT_TUN_MTU = 9000

// establish() rejects an MTU above 65535, and below 1280 the kernel drops the
// IPv6 address.
private val TUN_MTU_RANGE = 1280..65535

private val gson = Gson()

val VpnOptions.tunMtu: Int
    get() = if (mtu > 0) mtu.coerceIn(TUN_MTU_RANGE) else DEFAULT_TUN_MTU

val VpnOptions.tunOptions: String
    get() = gson.toJson(
        mapOf(
            "mtu" to tunMtu,
            "congestion-controller" to congestionController.orEmpty(),
        ),
    )

data class CIDR(
    val address: InetAddress,
    val prefixLength: Int,
)

private val IPV4_LITERAL = Regex(
    """^((25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)$""",
)
private val IPV6_CHARS = Regex("""^[0-9a-fA-F:.]+$""")

private fun parseNumericIp(ipAddress: String): InetAddress {
    val isIpv4 = IPV4_LITERAL.matches(ipAddress)
    val isIpv6Candidate = ipAddress.contains(':') && IPV6_CHARS.matches(ipAddress)
    require(isIpv4 || isIpv6Candidate) { "Invalid IP literal: $ipAddress" }
    return InetAddress.getByName(ipAddress)
}

fun VpnOptions.getIpv4RouteAddress(): List<CIDR> = routeAddress
    .filterNot { it.contains(':') }
    .map(String::toCIDR)
    .filter { it.address is Inet4Address }

fun VpnOptions.getIpv6RouteAddress(): List<CIDR> = routeAddress
    .filter { it.contains(':') }
    .map(String::toCIDR)
    .filter { it.address is Inet6Address }

fun String.toCIDR(): CIDR {
    val parts = split("/")
    require(parts.size == 2) { "Invalid CIDR format: $this" }
    val ipAddress = parts[0]
    val prefixLength = parts[1].toIntOrNull()
        ?: throw IllegalArgumentException("Invalid prefix length: ${parts[1]}")

    val address = parseNumericIp(ipAddress)
    val maxPrefix = if (address.address.size == 4) 32 else 128
    require(prefixLength in 0..maxPrefix) {
        "Invalid prefix length $prefixLength for $ipAddress"
    }

    return CIDR(address, prefixLength)
}
