import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart' as fbp;
import 'services/bluetooth_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MlC 11 Connector',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const BluetoothConnectorPage(),
    );
  }
}

class BluetoothConnectorPage extends StatefulWidget {
  const BluetoothConnectorPage({super.key});

  @override
  State<BluetoothConnectorPage> createState() => _BluetoothConnectorPageState();
}

class _BluetoothConnectorPageState extends State<BluetoothConnectorPage>
    with SingleTickerProviderStateMixin {
  final BluetoothService _bluetoothService = BluetoothService();
  fbp.BluetoothConnectionState _connectionState =
      fbp.BluetoothConnectionState.disconnected;
  int _attemptCount = 0;
  String _statusMessage = "Initializing...";
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    
    // Initialize pulse animation
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    // Initialize Bluetooth service
    _initializeBluetooth();
  }

  Future<void> _initializeBluetooth() async {
    await _bluetoothService.initialize();

    // Listen to connection state changes
    _bluetoothService.connectionStateStream.listen((state) {
      setState(() {
        _connectionState = state;
      });
    });

    // Listen to attempt count changes
    _bluetoothService.attemptCountStream.listen((count) {
      setState(() {
        _attemptCount = count;
      });
    });

    // Listen to status messages
    _bluetoothService.statusMessageStream.listen((message) {
      setState(() {
        _statusMessage = message;
      });
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color _getStatusColor() {
    switch (_connectionState) {
      case fbp.BluetoothConnectionState.connected:
        return Colors.green;
      case fbp.BluetoothConnectionState.disconnected:
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  IconData _getStatusIcon() {
    switch (_connectionState) {
      case fbp.BluetoothConnectionState.connected:
        return Icons.bluetooth_connected;
      case fbp.BluetoothConnectionState.disconnected:
        return Icons.bluetooth_disabled;
      default:
        return Icons.bluetooth_searching;
    }
  }

  String _getStatusText() {
    switch (_connectionState) {
      case fbp.BluetoothConnectionState.connected:
        return "CONNECTED";
      case fbp.BluetoothConnectionState.disconnected:
        return "DISCONNECTED";
      default:
        return "CONNECTING...";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.blue.shade900,
              Colors.purple.shade900,
              Colors.black,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App Title
                  Text(
                    'Bluetooth Connector',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [
                        Shadow(
                          blurRadius: 10.0,
                          color: Colors.blue.withOpacity(0.5),
                          offset: const Offset(0, 0),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  
                  // Target Device Name
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Target: ${BluetoothService.targetDeviceName}',
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 60),
                  
                  // Status Indicator with Animation
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      return Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _getStatusColor().withOpacity(
                                _connectionState == fbp.BluetoothConnectionState.connected
                                    ? 0.3
                                    : 0.2 + (_pulseController.value * 0.3),
                              ),
                              blurRadius: 40 + (_pulseController.value * 20),
                              spreadRadius: 10 + (_pulseController.value * 10),
                            ),
                          ],
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                _getStatusColor().withOpacity(0.8),
                                _getStatusColor().withOpacity(0.4),
                              ],
                            ),
                            border: Border.all(
                              color: _getStatusColor(),
                              width: 3,
                            ),
                          ),
                          child: Icon(
                            _getStatusIcon(),
                            size: 80,
                            color: Colors.white,
                          ),
                        ),
                      );
                    },
                  ),
                  
                  const SizedBox(height: 40),
                  
                  // Status Text
                  Text(
                    _getStatusText(),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: _getStatusColor(),
                      letterSpacing: 2,
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Status Message
                  Container(
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      _statusMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 30),
                  
                  // Connection Attempts Counter
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.sync,
                          color: Colors.white70,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Attempts: $_attemptCount',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 40),
                  
                  // Manual Reconnect Button
                  ElevatedButton.icon(
                    onPressed: () {
                      _bluetoothService.manualReconnect();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Manual Reconnect'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 5,
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Disconnect Button (only shown when connected)
                  if (_connectionState == fbp.BluetoothConnectionState.connected)
                    OutlinedButton.icon(
                      onPressed: () {
                        _bluetoothService.disconnect();
                      },
                      icon: const Icon(Icons.bluetooth_disabled),
                      label: const Text('Disconnect'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade300,
                        side: BorderSide(color: Colors.red.shade300),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
