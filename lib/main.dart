import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'auth_wrapper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'IoT Controller',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1E1E2C),
        cardColor: const Color(0xFF2D2D44),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: const Color(0xFF2D2D44),
          hintStyle: TextStyle(color: Colors.grey[600]),
        ),
      ),
      home: const AuthWrapper(), //
    );
  }
}


class HomePage extends StatefulWidget {
  const HomePage({Key? key}) : super(key: key);
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();
  String _mode = "auto";
  bool _lightStatus = false;
  bool _fanStatus = false;
  // Sensor Data
  double _temp = 0.0;
  double _hum = 0.0;
  double _dist = 0.0;
  double _gas = 0.0;

  @override
  void initState() {
    super.initState();
    _activateListeners();
  }

  void _activateListeners() {
    _dbRef.child('Sensor').onValue.listen((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data != null) {
        setState(() {
          _temp = (data['Temperature'] ?? 0).toDouble();
          _hum = (data['Humidity'] ?? 0).toDouble();
          _dist = (data['Ultrasonic'] ?? 0).toDouble();
          _gas = (data['AirQuality'] ?? 0).toDouble();
        });
      }
    });

    _dbRef.child('Actuator').onValue.listen((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data != null) {
        setState(() {
          _mode = data['mode'] ?? "auto";
          _lightStatus = data['light_status'] ?? false;
          _fanStatus = data['fan_status'] ?? false;
        });
      }
    });
  }

  void _toggleMode(String value) {
    _dbRef.child('Actuator').update({'mode': value});
  }

  void _toggleRelay(String type, bool currentVal) {
    if (_mode == "auto") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tukar ke MANUAL mode dulu!")),
      );
      return;
    }

    if (type == "light") {
      _dbRef.child('Actuator').update({'light_status': !currentVal});
    } else {
      _dbRef.child('Actuator').update({'fan_status': !currentVal});
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("IoT Dashboard"),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout, // Tombol Logout
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("SENSOR READINGS", style: TextStyle(color: Colors.grey, letterSpacing: 1.2)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.3,
              children: [
                _buildSensorCard("Temp", "$_temp °C", Icons.thermostat, Colors.orange),
                _buildSensorCard("Humidity", "$_hum %", Icons.water_drop, Colors.blue),
                _buildSensorCard("Distance", "$_dist cm", Icons.settings_ethernet, Colors.purple),
                _buildSensorCard("Air Quality", "$_gas PPM", Icons.air, Colors.green),
              ],
            ),

            const SizedBox(height: 30),

            const Text("SYSTEM MODE", style: TextStyle(color: Colors.grey, letterSpacing: 1.2)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF2D2D44),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _buildModeBtn("Auto", _mode == "auto"),
                  _buildModeBtn("Manual", _mode == "manual"),
                ],
              ),
            ),

            const SizedBox(height: 30),

            const Text("MANUAL OVERRIDE", style: TextStyle(color: Colors.grey, letterSpacing: 1.2)),
            const SizedBox(height: 10),

            _buildControlTile(
                "Light Control",
                _lightStatus,
                Icons.lightbulb,
                Colors.yellow,
                    () => _toggleRelay("light", _lightStatus)
            ),

            const SizedBox(height: 10),

            _buildControlTile(
                "Fan Control",
                _fanStatus,
                Icons.wind_power,
                Colors.teal,
                    () => _toggleRelay("fan", _fanStatus)
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorCard(String title, String value, IconData icon, Color color) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2D2D44),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildModeBtn(String modeName, bool isActive) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _toggleMode(modeName.toLowerCase()),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive ? Colors.blueAccent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
                modeName,
                style: TextStyle(
                    color: isActive ? Colors.white : Colors.grey,
                    fontWeight: FontWeight.bold
                )
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlTile(String title, bool isActive, IconData icon, Color activeColor, VoidCallback onTap) {
    return Opacity(
      opacity: _mode == "auto" ? 0.5 : 1.0,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF2D2D44),
          borderRadius: BorderRadius.circular(16),
        ),
        child: SwitchListTile(
          value: isActive,
          onChanged: _mode == "auto" ? null : (_) => onTap(),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          secondary: Icon(icon, color: isActive ? activeColor : Colors.grey),
          activeColor: activeColor,
        ),
      ),
    );
  }
}