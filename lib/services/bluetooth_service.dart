
import 'dart:async';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fbp;
import 'package:permission_handler/permission_handler.dart';

/// Singleton service for ULTRA AGGRESSIVE Bluetooth connection to MlC 11 speaker
class BluetoothService {
  static final BluetoothService _instance = BluetoothService._internal();
  factory BluetoothService() => _instance;
  BluetoothService._internal();

  // Target device name
  static const String targetDeviceName = "MIC 11";

  // Remember the exact device ID once we find it
  String? _targetDeviceId;

  // Connection state management
  final StreamController<fbp.BluetoothConnectionState>
      _connectionStateController =
      StreamController<fbp.BluetoothConnectionState>.broadcast();
  Stream<fbp.BluetoothConnectionState> get connectionStateStream =>
      _connectionStateController.stream;

  final StreamController<int> _attemptCountController =
      StreamController<int>.broadcast();
  Stream<int> get attemptCountStream => _attemptCountController.stream;

  final StreamController<String> _statusMessageController =
      StreamController<String>.broadcast();
  Stream<String> get statusMessageStream => _statusMessageController.stream;

  // Current state
  fbp.BluetoothDevice? _connectedDevice;
  fbp.BluetoothConnectionState _currentState =
      fbp.BluetoothConnectionState.disconnected;
  int _connectionAttempts = 0;
  Timer? _aggressiveConnectionTimer;
  bool _isConnecting = false;
  StreamSubscription<fbp.BluetoothConnectionState>? _connectionSubscription;
  StreamSubscription<List<fbp.ScanResult>>? _scanSubscription;
  bool _shouldKeepTrying = true;

  /// Initialize the Bluetooth service
  Future<void> initialize() async {
    _updateStatus("🔥 Initializing ULTRA AGGRESSIVE mode...");

    // Request permissions
    await _requestPermissions();

    // Check if Bluetooth is available
    if (await fbp.FlutterBluePlus.isSupported == false) {
      _updateStatus("❌ Bluetooth not supported on this device");
      return;
    }

    // Listen to Bluetooth adapter state
    fbp.FlutterBluePlus.adapterState.listen((state) {
      if (state == fbp.BluetoothAdapterState.on) {
        _updateStatus("✅ Bluetooth is ON - Starting ATTACK mode");
        _startAggressiveConnection();
      } else {
        _updateStatus("⚠️ Bluetooth is OFF - Please enable Bluetooth");
        _stopAggressiveConnection();
      }
    });

    // Check if already connected to MlC 11
    _checkAlreadyConnected();

    // Start if Bluetooth is already on
    final adapterState = await fbp.FlutterBluePlus.adapterState.first;
    if (adapterState == fbp.BluetoothAdapterState.on) {
      _startAggressiveConnection();
    }
  }

  /// Request necessary permissions
  Future<void> _requestPermissions() async {
    _updateStatus("📋 Requesting permissions...");

    await Permission.bluetooth.request();
    await Permission.bluetoothScan.request();
    await Permission.bluetoothConnect.request();
    await Permission.location.request();
    await Permission.locationWhenInUse.request();

    _updateStatus("✅ Permissions granted");
  }

  /// Check if already connected
  Future<void> _checkAlreadyConnected() async {
    try {
      final connectedDevices = fbp.FlutterBluePlus.connectedDevices;
      for (var device in connectedDevices) {
        if (device.platformName == targetDeviceName) {
          _updateStatus("🎉 Found already connected MlC 11!");
          _targetDeviceId = device.remoteId.str;
          _setupConnectedDevice(device);
          return;
        }
      }
    } catch (e) {
      _updateStatus("Check connected error: $e");
    }
  }

  /// Start ULTRA AGGRESSIVE connection attempts - EVERY SECOND
  void _startAggressiveConnection() {
    _shouldKeepTrying = true;
    _aggressiveConnectionTimer?.cancel();

    _updateStatus("🔥🔥🔥 STARTING AGGRESSIVE CONNECTION MODE - Every 1 second!");

    // Try connecting EVERY SECOND
    _aggressiveConnectionTimer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) async {
        if (!_shouldKeepTrying) {
          timer.cancel();
          return;
        }

        // If already connected, just monitor
        if (_currentState == fbp.BluetoothConnectionState.connected) {
          // Still connected, do nothing
          return;
        }

        // If not already attempting connection, try now
        if (!_isConnecting) {
          await _attemptConnection();
        }
      },
    );

    // Also try immediately
    _attemptConnection();
  }

  /// Stop aggressive connection
  void _stopAggressiveConnection() {
    _shouldKeepTrying = false;
    _aggressiveConnectionTimer?.cancel();
    _aggressiveConnectionTimer = null;
    _scanSubscription?.cancel();
    _scanSubscription = null;

    try {
      fbp.FlutterBluePlus.stopScan();
    } catch (e) {
      // Ignore
    }
  }

  /// Attempt to find and connect to MlC 11
  Future<void> _attemptConnection() async {
    if (_isConnecting) return;

    _connectionAttempts++;
    _attemptCountController.add(_connectionAttempts);

    // If we already know the device ID, try direct connection
    if (_targetDeviceId != null) {
      _updateStatus("⚡ Attempt #$_connectionAttempts - Direct connect to known MlC 11");
      await _forceConnectById(_targetDeviceId!);
      return;
    }

    // Otherwise, scan for it
    _updateStatus("🔍 Attempt #$_connectionAttempts - Scanning for MlC 11...");
    await _scanAndConnect();
  }

  /// Scan for MlC 11 device
  Future<void> _scanAndConnect() async {
    try {
      // Stop any existing scan
      try {
        await fbp.FlutterBluePlus.stopScan();
      } catch (e) {}

      // Quick scan - 4 seconds
      bool found = false;

      _scanSubscription?.cancel();
      _scanSubscription = fbp.FlutterBluePlus.scanResults.listen((results) {
        if (found) return;

        for (fbp.ScanResult result in results) {
          if (result.device.platformName == targetDeviceName) {
            found = true;
            _targetDeviceId = result.device.remoteId.str;
            _updateStatus("✅ FOUND MlC 11 - Device ID: $_targetDeviceId");
            
            // Stop scan and connect
            fbp.FlutterBluePlus.stopScan().then((_) {
              _forceConnectToDevice(result.device);
            });
            break;
          }
        }
      });

      // Start quick scan
      await fbp.FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 4),
        androidUsesFineLocation: true,
      );

      // Wait for scan to complete
      await Future.delayed(const Duration(seconds: 4));

      if (!found && _targetDeviceId == null) {
        _updateStatus("❌ MlC 11 not found in scan - Will retry in 1 sec");
      }

    } catch (e) {
      _updateStatus("⚠️ Scan error: $e - Retrying...");
    }
  }

  /// Force connect using known device ID
  Future<void> _forceConnectById(String deviceId) async {
    try {
      final device = fbp.BluetoothDevice.fromId(deviceId);
      await _forceConnectToDevice(device);
    } catch (e) {
      _updateStatus("❌ Connect by ID failed: $e");
    }
  }

  /// FORCE connect to device - TAKEOVER MODE
  Future<void> _forceConnectToDevice(fbp.BluetoothDevice device) async {
    if (_isConnecting) return;

    _isConnecting = true;
    
    try {
      _updateStatus("🔥 FORCING connection to ${device.platformName}...");

      // Step 1: Check current state
      fbp.BluetoothConnectionState currentState;
      try {
        currentState = await device.connectionState.first.timeout(
          const Duration(seconds: 2),
          onTimeout: () => fbp.BluetoothConnectionState.disconnected,
        );
      } catch (e) {
        currentState = fbp.BluetoothConnectionState.disconnected;
      }

      // Step 2: If connected to someone else, force disconnect
      if (currentState == fbp.BluetoothConnectionState.connected) {
        _updateStatus("⚔️ Device busy - FORCING disconnect...");
        try {
          await device.disconnect();
          await Future.delayed(const Duration(milliseconds: 800));
        } catch (e) {
          _updateStatus("Disconnect attempt: $e (continuing...)");
        }
      }

      // Step 3: Try to connect aggressively
      _updateStatus("⚡ Attempting takeover connection...");
      
      try {
        await device.connect(
          timeout: const Duration(seconds: 8),
          autoConnect: false, // We control the retries
        );

        // Verify connection
        await Future.delayed(const Duration(milliseconds: 500));
        final verifyState = await device.connectionState.first;
        
        if (verifyState == fbp.BluetoothConnectionState.connected) {
          _updateStatus("🎉🎉🎉 SUCCESS! CONNECTED TO MlC 11!");
          _setupConnectedDevice(device);
        } else {
          throw Exception("Connection not verified");
        }

      } catch (e) {
        _updateStatus("❌ Connection failed: ${e.toString().substring(0, 50)}");
        _isConnecting = false;
      }

    } catch (e) {
      _updateStatus("⚠️ Error in force connect: $e");
      _isConnecting = false;
    }

    _isConnecting = false;
  }

  /// Setup connected device
  void _setupConnectedDevice(fbp.BluetoothDevice device) {
    _connectedDevice = device;
    _currentState = fbp.BluetoothConnectionState.connected;
    _connectionStateController.add(_currentState);
    _targetDeviceId = device.remoteId.str;
    _isConnecting = false;
    
    _updateStatus("🎊 CONNECTED to ${device.platformName} - Monitoring...");

    // Listen for disconnection and IMMEDIATELY retry
    _connectionSubscription?.cancel();
    _connectionSubscription = device.connectionState.listen((state) {
      _currentState = state;
      _connectionStateController.add(state);

      if (state == fbp.BluetoothConnectionState.disconnected) {
        _updateStatus("⚠️⚠️ DISCONNECTED! - Aggressive reconnect starting NOW!");
        _connectedDevice = null;
        _isConnecting = false;
        
        // Immediate reconnection attempt (don't wait for timer)
        Future.delayed(const Duration(milliseconds: 100), () {
          _attemptConnection();
        });
      }
    });
  }

  /// Manually trigger reconnection
  void manualReconnect() {
    _updateStatus("🔄 Manual reconnect triggered - FORCE mode");
    _isConnecting = false;
    _attemptConnection();
  }

  /// Disconnect from current device
  Future<void> disconnect() async {
    _shouldKeepTrying = false;
    _aggressiveConnectionTimer?.cancel();
    
    if (_connectedDevice != null) {
      try {
        await _connectedDevice!.disconnect();
        _updateStatus("✋ Manually disconnected - Aggressive mode STOPPED");
      } catch (e) {
        _updateStatus("Disconnect error: $e");
      }
    }
  }

  /// Resume aggressive connection after manual disconnect
  void resumeAggressiveMode() {
    _updateStatus("🔥 Resuming AGGRESSIVE mode");
    _shouldKeepTrying = true;
    if (_currentState != fbp.BluetoothConnectionState.connected) {
      _startAggressiveConnection();
    }
  }

  /// Update status message
  void _updateStatus(String message) {
    print("🔊 BT: $message");
    _statusMessageController.add(message);
  }

  /// Get current connection state
  fbp.BluetoothConnectionState get currentState => _currentState;

  /// Get connected device
  fbp.BluetoothDevice? get connectedDevice => _connectedDevice;

  /// Get connection attempts count
  int get connectionAttempts => _connectionAttempts;

  /// Dispose resources
  void dispose() {
    _shouldKeepTrying = false;
    _aggressiveConnectionTimer?.cancel();
    _scanSubscription?.cancel();
    _connectionSubscription?.cancel();
    _connectionStateController.close();
    _attemptCountController.close();
    _statusMessageController.close();
    
    try {
      fbp.FlutterBluePlus.stopScan();
    } catch (e) {}
  }
}