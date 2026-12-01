import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/device_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/menu_provider.dart';
import 'screens/setup/setup_screen.dart';
import 'screens/order/order_main_screen.dart';
import 'screens/kitchen/kitchen_screen.dart';
import 'screens/admin/admin_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DeviceProvider()..loadConfig()),
        ChangeNotifierProvider(create: (_) => CartProvider()..loadFromDb()),
        ChangeNotifierProxyProvider<CartProvider, MenuProvider>(
          create: (_) => MenuProvider()..fetchMenu(),
          update: (_, cart, menu) => menu!..updateCartProvider(cart),
        ),
        // Future providers like KitchenProvider will be added here
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CafeDB Management',
      theme: ThemeData(primarySwatch: Colors.brown, useMaterial3: true),
      home: Consumer<DeviceProvider>(
        builder: (context, device, child) {
          if (!device.isConfigured) return const SetupScreen();

          // Conditional routing based on role
          if (device.role == 'order') return const OrderMainScreen();
          if (device.role == 'kitchen') return const KitchenScreen();
          if (device.role == 'admin') return const AdminScreen();

          return const SetupScreen();
        },
      ),
    );
  }
}
