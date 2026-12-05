import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'providers/device_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/menu_provider.dart';
import 'screens/setup/setup_screen.dart';
import 'screens/order/order_main_screen.dart';
import 'screens/kitchen/kitchen_screen.dart';
import 'screens/admin/admin_screen.dart';
import 'widgets/doi_vai_tro_button.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('vi_VN');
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
      title: 'Cafe Order',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: const Locale('vi', 'VN'),
      supportedLocales: const [Locale('vi', 'VN')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Consumer<DeviceProvider>(
        builder: (context, device, child) {
          if (!device.isConfigured) return const SetupScreen();

          // Conditional routing based on role.
          // Bọc ChanBackVeChonVaiTro: Back của điện thoại -> hỏi mật khẩu -> về chọn vai trò.
          if (device.role == 'order') {
            return const ChanBackVeChonVaiTro(child: OrderMainScreen());
          }
          if (device.role == 'kitchen') {
            return const ChanBackVeChonVaiTro(child: KitchenScreen());
          }
          if (device.role == 'admin') {
            return const ChanBackVeChonVaiTro(child: AdminScreen());
          }

          return const SetupScreen();
        },
      ),
    );
  }
}