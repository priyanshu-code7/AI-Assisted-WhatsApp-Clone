import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
// Uncomment after running `flutterfire configure`:
// import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 1. Initialize Local Database (Hive)
  await Hive.initFlutter();
  await Hive.openBox('chatCache');
  await Hive.openBox('settings');

  // 2. Initialize Cloud Backend (Firebase)
  await Firebase.initializeApp(
    // options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const PulseChatApp());
}

class PulseChatApp extends StatelessWidget {
  const PulseChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PulseChat 2027',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF075E54)),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

// ==========================================
// 1. AUTHENTICATION & BIOMETRIC HARDWARE GATE
// ==========================================
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isUnlocked = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final settingsBox = Hive.box('settings');
    bool lockEnabled = settingsBox.get('biometricLock', defaultValue: false);

    if (!lockEnabled) {
      setState(() => _isUnlocked = true);
      return;
    }

    try {
      bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Scan fingerprint or face to unlock PulseChat',
        options: const AuthenticationOptions(biometricOnly: false),
      );
      setState(() => _isUnlocked = didAuthenticate);
    } catch (e) {
      setState(() => _isUnlocked = true); // Fallback for emulators without biometrics
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const LoginScreen();
        if (!_isUnlocked) {
          return Scaffold(
            body: Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.fingerprint),
                label: const Text('Unlock Secure Messenger'),
                onPressed: _checkBiometrics,
              ),
            ),
          );
        }
        return const HomeNavigationScreen();
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLogin = true;

  Future<void> _submit() async {
    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
      } else {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailCtrl.text.trim(),
          password: _passCtrl.text.trim(),
        );
        await FirebaseFirestore.instance.collection('users').doc(cred.user!.uid).set({
          'uid': cred.user!.uid,
          'email': _emailCtrl.text.trim(),
          'name': _emailCtrl.text.split('@')[0],
          'status': 'Available on PulseChat 2027',
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PulseChat 2027 Login')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chat_bubble_rounded, size: 72, color: Color(0xFF075E54)),
            const SizedBox(height: 20),
            TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
            TextField(controller: _passCtrl, decoration: const InputDecoration(labelText: 'Password'), obscureText: true),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _submit,
              child: Text(_isLogin ? 'Login' : 'Create Account'),
            ),
            TextButton(
              onPressed: () => setState(() => _isLogin = !_isLogin),
              child: Text(_isLogin ? 'New user? Register here' : 'Already have an account? Login'),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 2. MULTI-TAB HOME NAVIGATION
// ==========================================
class HomeNavigationScreen extends StatefulWidget {
  const HomeNavigationScreen({super.key});

  @override
  State<HomeNavigationScreen> createState() => _HomeNavigationScreenState();
}

class _HomeNavigationScreenState extends State<HomeNavigationScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    ChatListTab(),
    UpdatesTab(),
    ProfileSettingsTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat), label: 'Chats'),
          NavigationDestination(icon: Icon(Icons.auto_awesome), label: 'Updates'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

// ==========================================
// 3. CHAT LIST TAB (CLOUD + OFFLINE FALLBACK)
// ==========================================
class ChatListTab extends StatelessWidget {
  const ChatListTab({super.key});

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PulseChat 2027', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF075E54),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final users = snapshot.data!.docs.where((doc) => doc['uid'] != currentUser.uid).toList();

          if (users.isEmpty) {
            return const Center(child: Text('No other users found. Register a 2nd account to chat!'));
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final peer = users[index];
              return ListTile(
                leading: CircleAvatar(child: Text(peer['name'][0].toUpperCase())),
                title: Text(peer['name']),
                subtitle: Text(peer['status']),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatRoomScreen(
                        peerId: peer['uid'],
                        peerName: peer['name'],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

// ==========================================
// 4. CHAT ROOM (REAL-TIME + HIVE + CAMERA + AI)
// ==========================================
class ChatRoomScreen extends StatefulWidget {
  final String peerId;
  final String peerName;

  const ChatRoomScreen({super.key, required this.peerId, required this.peerName});

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _msgCtrl = TextEditingController();
  final _currentUser = FirebaseAuth.instance.currentUser!;
  final _chatCache = Hive.box('chatCache');
  String _aiSuggestion = '';

  String get _chatRoomId {
    final ids = [_currentUser.uid, widget.peerId]..sort();
    return ids.join('_');
  }

  Future<void> _sendMessage(String text, {String type = 'text'}) async {
    if (text.trim().isEmpty) return;
    _msgCtrl.clear();

    final msgData = {
      'senderId': _currentUser.uid,
      'text': text.trim(),
      'type': type,
      'timestamp': FieldValue.serverTimestamp(),
    };

    // Save to Cloud Firestore
    await FirebaseFirestore.instance
        .collection('chats')
        .doc(_chatRoomId)
        .collection('messages')
        .add(msgData);

    // Cache locally in Hive for offline reading
    List cached = _chatCache.get(_chatRoomId, defaultValue: []);
    cached.add({'senderId': _currentUser.uid, 'text': text.trim(), 'type': type});
    _chatCache.put(_chatRoomId, cached);
  }

  // Hardware Integration: Camera Capture
  Future<void> _capturePhoto() async {
    final picker = ImagePicker();
    final XFile? photo = await picker.pickImage(source: ImageSource.camera, imageQuality: 50);
