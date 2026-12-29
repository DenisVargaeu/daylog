package com.daylog.daylog

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.le.BluetoothLeScanner
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.ParcelUuid
import androidx.core.content.ContextCompat
import java.util.UUID

/**
 * 100% offline native Android Bluetooth Low Energy (BLE) Heart Rate Profile
 * (`0x180D` / `0x2A37`) receiver.
 *
 * Works with smartwatches and chest straps that broadcast standard BLE Heart
 * Rate data (Huawei Watch "Share heart rate", Garmin HR Broadcast, Polar,
 * Wahoo, Coospo, Amazfit, etc.) — zero third-party SDKs and zero internet.
 */
class BleHeartRateManager(private val context: Context) {

    data class DiscoveredDevice(
        val address: String,
        val name: String,
        val rssi: Int,
        val advertisesHrService: Boolean,
        val isBonded: Boolean,
    ) {
        fun toMap(): Map<String, Any> = mapOf(
            "address" to address,
            "name" to name,
            "rssi" to rssi,
            "advertisesHrService" to advertisesHrService,
            "isBonded" to isBonded,
        )
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val discovered = LinkedHashMap<String, DiscoveredDevice>()

    private var scanner: BluetoothLeScanner? = null
    private var activeGatt: BluetoothGatt? = null
    private var isScanning: Boolean = false
    private var connectionState: String = "disconnected"
    private var connectedDeviceName: String? = null
    private var connectedDeviceAddress: String? = null

    @Volatile
    private var eventListener: ((Map<String, Any?>) -> Unit)? = null

    private val stopScanRunnable = Runnable {
        stopScan()
    }

    fun setEventListener(listener: ((Map<String, Any?>) -> Unit)?) {
        eventListener = listener
    }

    fun isBleSupported(): Boolean {
        return context.packageManager.hasSystemFeature(PackageManager.FEATURE_BLUETOOTH_LE) &&
            getAdapter() != null
    }

    fun isBluetoothEnabled(): Boolean {
        return try {
            getAdapter()?.isEnabled == true
        } catch (_: Exception) {
            false
        }
    }

    fun hasRequiredPermissions(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.BLUETOOTH_SCAN,
            ) == PackageManager.PERMISSION_GRANTED &&
                ContextCompat.checkSelfPermission(
                    context,
                    Manifest.permission.BLUETOOTH_CONNECT,
                ) == PackageManager.PERMISSION_GRANTED
        } else {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.ACCESS_FINE_LOCATION,
            ) == PackageManager.PERMISSION_GRANTED
        }
    }

    fun requiredPermissions(): Array<String> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            arrayOf(
                Manifest.permission.BLUETOOTH_SCAN,
                Manifest.permission.BLUETOOTH_CONNECT,
            )
        } else {
            arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
        }
    }

    fun buildStatusMap(): Map<String, Any?> = mapOf(
        "supported" to isBleSupported(),
        "bluetoothEnabled" to isBluetoothEnabled(),
        "hasPermission" to hasRequiredPermissions(),
        "isScanning" to isScanning,
        "connectionState" to connectionState,
        "connectedDeviceName" to connectedDeviceName,
        "connectedDeviceAddress" to connectedDeviceAddress,
    )

    private fun getAdapter(): BluetoothAdapter? {
        val mgr = context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        return mgr?.adapter
    }

    private fun emitEvent(event: Map<String, Any?>) {
        mainHandler.post { eventListener?.invoke(event) }
    }

    private fun emitDevicesSnapshot() {
        val sorted = discovered.values.sortedWith(
            compareByDescending<DiscoveredDevice> { it.advertisesHrService }
                .thenByDescending { it.isBonded }
                .thenByDescending { it.rssi },
        )
        emitEvent(
            mapOf(
                "type" to "devices",
                "isScanning" to isScanning,
                "devices" to sorted.map { it.toMap() },
            ),
        )
    }

    private fun emitConnectionState(
        state: String,
        deviceName: String? = connectedDeviceName,
        deviceAddress: String? = connectedDeviceAddress,
        error: String? = null,
    ) {
        connectionState = state
        if (state == "disconnected") {
            connectedDeviceName = null
            connectedDeviceAddress = null
        } else {
            connectedDeviceName = deviceName
            connectedDeviceAddress = deviceAddress
        }
        emitEvent(
            mapOf(
                "type" to "connection",
                "state" to state,
                "deviceName" to connectedDeviceName,
                "deviceAddress" to connectedDeviceAddress,
                "error" to error,
            ),
        )
    }

    private val scanCallback = object : ScanCallback() {
        @SuppressLint("MissingPermission")
        override fun onScanResult(callbackType: Int, result: ScanResult) {
            handleScanResult(result)
        }

        @SuppressLint("MissingPermission")
        override fun onBatchScanResults(results: MutableList<ScanResult>) {
            for (r in results) handleScanResult(r)
        }

        override fun onScanFailed(errorCode: Int) {
            isScanning = false
            emitEvent(
                mapOf(
                    "type" to "scanError",
                    "error" to "scan_failed_$errorCode",
                ),
            )
        }
    }

    @SuppressLint("MissingPermission")
    private fun handleScanResult(result: ScanResult) {
        val device = result.device ?: return
        val address = device.address ?: return
        val record = result.scanRecord
        val advertisedUuids = record?.serviceUuids.orEmpty()
        val hasHrUuid = advertisedUuids.any { it == HR_SERVICE_PARCEL_UUID }

        val rawName = try {
            record?.deviceName?.takeIf { it.isNotBlank() }
                ?: device.name?.takeIf { it.isNotBlank() }
        } catch (_: Exception) {
            null
        }

        // Skip unnamed non-HR background beacons to keep the picker clean.
        if (rawName == null && !hasHrUuid) return

        val displayName = rawName ?: "Heart Rate Monitor"
        val isBonded = try {
            device.bondState == BluetoothDevice.BOND_BONDED
        } catch (_: Exception) {
            false
        }

        val prev = discovered[address]
        val entry = DiscoveredDevice(
            address = address,
            name = displayName,
            rssi = result.rssi,
            advertisesHrService = hasHrUuid || (prev?.advertisesHrService == true),
            isBonded = isBonded,
        )
        discovered[address] = entry
        emitDevicesSnapshot()
    }

    @SuppressLint("MissingPermission")
    fun startScan(): Pair<Boolean, String?> {
        if (!isBleSupported()) return Pair(false, "ble_unsupported")
        if (!hasRequiredPermissions()) return Pair(false, "permission_denied")
        if (!isBluetoothEnabled()) return Pair(false, "bluetooth_off")

        stopScan()
        discovered.clear()

        // Pre-populate bonded/connected BLE watches (e.g. Huawei Watch already
        // paired via Huawei Health) so they appear immediately even if quiet.
        try {
            val mgr = context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
            val connectedGatt = mgr?.getConnectedDevices(BluetoothProfile.GATT).orEmpty()
            val bonded = getAdapter()?.bondedDevices.orEmpty()
            for (dev in connectedGatt + bonded) {
                val type = dev.type
                if (type == BluetoothDevice.DEVICE_TYPE_CLASSIC) continue
                val addr = dev.address ?: continue
                val name = dev.name?.takeIf { it.isNotBlank() } ?: continue
                discovered[addr] = DiscoveredDevice(
                    address = addr,
                    name = name,
                    rssi = -55,
                    advertisesHrService = false,
                    isBonded = true,
                )
            }
        } catch (_: Exception) {
        }

        val leScanner = getAdapter()?.bluetoothLeScanner
        if (leScanner == null) {
            return Pair(false, "scanner_unavailable")
        }
        scanner = leScanner

        return try {
            val settings = ScanSettings.Builder()
                .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
                .build()
            leScanner.startScan(null, settings, scanCallback)
            isScanning = true
            mainHandler.removeCallbacks(stopScanRunnable)
            mainHandler.postDelayed(stopScanRunnable, SCAN_DURATION_MS)
            emitDevicesSnapshot()
            Pair(true, null)
        } catch (e: Exception) {
            isScanning = false
            Pair(false, e.message ?: "scan_start_failed")
        }
    }

    @SuppressLint("MissingPermission")
    fun stopScan() {
        mainHandler.removeCallbacks(stopScanRunnable)
        if (isScanning) {
            try {
                scanner?.stopScan(scanCallback)
            } catch (_: Exception) {
            }
            isScanning = false
            emitDevicesSnapshot()
        }
    }

    @SuppressLint("MissingPermission")
    fun connect(address: String, fallbackName: String?): Pair<Boolean, String?> {
        if (!isBleSupported()) return Pair(false, "ble_unsupported")
        if (!hasRequiredPermissions()) return Pair(false, "permission_denied")
        if (!isBluetoothEnabled()) return Pair(false, "bluetooth_off")

        stopScan()
        disconnect()

        val adapter = getAdapter() ?: return Pair(false, "bluetooth_unavailable")
        val device = try {
            adapter.getRemoteDevice(address)
        } catch (_: Exception) {
            return Pair(false, "invalid_address")
        }

        val resolvedName = try {
            device.name?.takeIf { it.isNotBlank() }
        } catch (_: Exception) {
            null
        } ?: fallbackName ?: address

        emitConnectionState("connecting", resolvedName, address)

        val callback = object : BluetoothGattCallback() {
            override fun onConnectionStateChange(
                gatt: BluetoothGatt,
                status: Int,
                newState: Int,
            ) {
                if (status != BluetoothGatt.GATT_SUCCESS) {
                    closeGattInternal()
                    emitConnectionState(
                        "disconnected",
                        error = "gatt_status_$status",
                    )
                    return
                }
                if (newState == BluetoothProfile.STATE_CONNECTED) {
                    emitConnectionState("discovering", resolvedName, address)
                    try {
                        gatt.discoverServices()
                    } catch (e: Exception) {
                        closeGattInternal()
                        emitConnectionState("disconnected", error = e.message)
                    }
                } else if (newState == BluetoothProfile.STATE_DISCONNECTED) {
                    closeGattInternal()
                    emitConnectionState("disconnected")
                }
            }

            override fun onServicesDiscovered(gatt: BluetoothGatt, status: Int) {
                if (status != BluetoothGatt.GATT_SUCCESS) {
                    closeGattInternal()
                    emitConnectionState("disconnected", error = "service_discovery_failed")
                    return
                }
                val hrService = gatt.getService(HR_SERVICE_UUID)
                val hrChar = hrService?.getCharacteristic(HR_MEASUREMENT_UUID)
                if (hrService == null || hrChar == null) {
                    closeGattInternal()
                    emitConnectionState("disconnected", error = "no_hr_service")
                    return
                }

                val notifSet = gatt.setCharacteristicNotification(hrChar, true)
                if (!notifSet) {
                    closeGattInternal()
                    emitConnectionState("disconnected", error = "notify_enable_failed")
                    return
                }

                val cccd = hrChar.getDescriptor(CCCD_UUID)
                if (cccd != null) {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            gatt.writeDescriptor(
                                cccd,
                                BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE,
                            )
                        } else {
                            @Suppress("DEPRECATION")
                            cccd.value = BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
                            @Suppress("DEPRECATION")
                            gatt.writeDescriptor(cccd)
                        }
                    } catch (e: Exception) {
                        closeGattInternal()
                        emitConnectionState("disconnected", error = e.message)
                        return
                    }
                }
                emitConnectionState("connected", resolvedName, address)
            }

            override fun onCharacteristicChanged(
                gatt: BluetoothGatt,
                characteristic: BluetoothGattCharacteristic,
                value: ByteArray,
            ) {
                if (characteristic.uuid == HR_MEASUREMENT_UUID) {
                    handleHeartRatePacket(value)
                }
            }

            @Suppress("DEPRECATION")
            @Deprecated("Deprecated in API 33")
            override fun onCharacteristicChanged(
                gatt: BluetoothGatt,
                characteristic: BluetoothGattCharacteristic,
            ) {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU &&
                    characteristic.uuid == HR_MEASUREMENT_UUID
                ) {
                    val value = characteristic.value ?: return
                    handleHeartRatePacket(value)
                }
            }
        }

        return try {
            activeGatt = device.connectGatt(
                context,
                false,
                callback,
                BluetoothDevice.TRANSPORT_LE,
            )
            Pair(activeGatt != null, if (activeGatt == null) "connect_failed" else null)
        } catch (e: Exception) {
            emitConnectionState("disconnected", error = e.message)
            Pair(false, e.message ?: "connect_failed")
        }
    }

    private fun handleHeartRatePacket(bytes: ByteArray) {
        if (bytes.size < 2) return
        val flags = bytes[0].toInt() and 0xFF
        val is16Bit = (flags and 0x01) != 0
        val bpm = if (is16Bit) {
            if (bytes.size < 3) return
            (bytes[1].toInt() and 0xFF) or ((bytes[2].toInt() and 0xFF) shl 8)
        } else {
            bytes[1].toInt() and 0xFF
        }
        if (bpm < 25 || bpm > 240) return

        val contactBits = (flags shr 1) and 0x03
        val sensorContact = when (contactBits) {
            2 -> false
            3 -> true
            else -> null
        }

        emitEvent(
            mapOf(
                "type" to "heartRate",
                "bpm" to bpm,
                "timestampMs" to System.currentTimeMillis(),
                "sensorContact" to sensorContact,
            ),
        )
    }

    @SuppressLint("MissingPermission")
    fun disconnect() {
        val hadGatt = activeGatt != null || connectionState != "disconnected"
        closeGattInternal()
        if (hadGatt) {
            emitConnectionState("disconnected")
        }
    }

    @SuppressLint("MissingPermission")
    private fun closeGattInternal() {
        val gatt = activeGatt
        activeGatt = null
        if (gatt != null) {
            try {
                gatt.disconnect()
            } catch (_: Exception) {
            }
            try {
                gatt.close()
            } catch (_: Exception) {
            }
        }
    }

    fun release() {
        stopScan()
        disconnect()
        eventListener = null
    }

    companion object {
        private val HR_SERVICE_UUID: UUID =
            UUID.fromString("0000180d-0000-1000-8000-00805f9b34fb")
        private val HR_SERVICE_PARCEL_UUID = ParcelUuid(HR_SERVICE_UUID)
        private val HR_MEASUREMENT_UUID: UUID =
            UUID.fromString("00002a37-0000-1000-8000-00805f9b34fb")
        private val CCCD_UUID: UUID =
            UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")
        private const val SCAN_DURATION_MS = 14_000L
    }
}
