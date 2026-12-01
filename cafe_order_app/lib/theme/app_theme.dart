import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Bảng màu: nâu espresso, nền kem, điểm nhấn vàng đồng.
/// Ít màu, tương phản vừa phải, không gradient.
class AppColors {
  static const espresso = Color(0xFF2B211C); // chữ chính, nút chính
  static const roast = Color(0xFF4A3A31); // chữ phụ đậm
  static const muted = Color(0xFF8C8178); // chữ mờ, icon phụ
  static const line = Color(0xFFE7DFD3); // đường kẻ mảnh
  static const cream = Color(0xFFF6F2EB); // nền
  static const paper = Color(0xFFFFFCF7); // thẻ, bảng
  static const brass = Color(0xFFA6834E); // điểm nhấn
  static const brassSoft = Color(0xFFF1E8D9); // nền nhấn nhạt
  static const sage = Color(0xFF5E7556); // trạng thái xong
  static const sageSoft = Color(0xFFE9EEE5);
  static const rust = Color(0xFFA14A3B); // cảnh báo, lỗi
  static const rustSoft = Color(0xFFF5E6E2);
}

/// Kiểu chữ: Playfair Display cho tiêu đề, Be Vietnam Pro cho nội dung
/// (cả hai đều hiển thị đúng dấu tiếng Việt).
class AppText {
  static TextStyle display(double size, {Color color = AppColors.espresso, FontWeight weight = FontWeight.w600}) =>
      GoogleFonts.playfairDisplay(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.2,
        // Playfair mặc định dùng chữ số kiểu cổ (B02 trông như "Bo2") -> dùng số thẳng hàng
        fontFeatures: const [FontFeature.liningFigures()],
      );

  static TextStyle body(double size, {Color color = AppColors.espresso, FontWeight weight = FontWeight.w400, double? height}) =>
      GoogleFonts.beVietnamPro(fontSize: size, fontWeight: weight, color: color, height: height);

  /// Dòng chữ nhỏ in hoa, giãn chữ: dùng làm nhãn phía trên tiêu đề.
  static TextStyle eyebrow({Color color = AppColors.brass}) =>
      GoogleFonts.beVietnamPro(fontSize: 11, fontWeight: FontWeight.w600, color: color, letterSpacing: 2.2);

  static TextStyle price(double size, {Color color = AppColors.espresso}) =>
      GoogleFonts.beVietnamPro(
        fontSize: size,
        fontWeight: FontWeight.w500,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

class AppTheme {
  static const radius = 10.0;

  static ThemeData get light {
    final base = ThemeData(useMaterial3: true, brightness: Brightness.light);
    final text = base.textTheme.apply(
      fontFamily: GoogleFonts.beVietnamPro().fontFamily,
      bodyColor: AppColors.espresso,
      displayColor: AppColors.espresso,
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.cream,
      colorScheme: const ColorScheme.light(
        primary: AppColors.espresso,
        onPrimary: Colors.white,
        secondary: AppColors.brass,
        onSecondary: Colors.white,
        surface: AppColors.paper,
        onSurface: AppColors.espresso,
        error: AppColors.rust,
        outline: AppColors.line,
        outlineVariant: AppColors.line,
        surfaceTint: Colors.transparent,
      ),
      textTheme: text,
      splashFactory: InkRipple.splashFactory,
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      iconTheme: const IconThemeData(color: AppColors.roast, size: 22),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.espresso,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: AppText.display(22),
        iconTheme: const IconThemeData(color: AppColors.roast),
        actionsIconTheme: const IconThemeData(color: AppColors.roast),
      ),
      cardTheme: CardThemeData(
        color: AppColors.paper,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.espresso,
          foregroundColor: AppColors.cream,
          disabledBackgroundColor: AppColors.line,
          disabledForegroundColor: AppColors.muted,
          elevation: 0,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: shape,
          textStyle: AppText.body(15, weight: FontWeight.w500).copyWith(letterSpacing: 0.3),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.espresso,
          foregroundColor: AppColors.cream,
          shape: shape,
          textStyle: AppText.body(14, weight: FontWeight.w500),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.espresso,
          side: const BorderSide(color: AppColors.line),
          minimumSize: const Size(48, 44),
          shape: shape,
          textStyle: AppText.body(14, weight: FontWeight.w500),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.roast,
          textStyle: AppText.body(14, weight: FontWeight.w500),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.paper,
        labelStyle: AppText.body(14, color: AppColors.muted),
        hintStyle: AppText.body(14, color: AppColors.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
          borderSide: const BorderSide(color: AppColors.brass, width: 1.2),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.paper,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        titleTextStyle: AppText.display(22),
        contentTextStyle: AppText.body(14, color: AppColors.roast, height: 1.5),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: AppColors.line,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.espresso,
        contentTextStyle: AppText.body(14, color: AppColors.cream),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: shape,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.espresso,
        unselectedLabelColor: AppColors.muted,
        indicatorColor: AppColors.brass,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: AppColors.line,
        labelStyle: AppText.body(14, weight: FontWeight.w600),
        unselectedLabelStyle: AppText.body(14),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.paper : AppColors.muted),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.espresso : AppColors.line),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.brass, strokeWidth: 2),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.paper,
        headerBackgroundColor: AppColors.espresso,
        headerForegroundColor: AppColors.cream,
        rangeSelectionBackgroundColor: AppColors.brassSoft,
        rangePickerBackgroundColor: AppColors.paper,
        rangePickerHeaderBackgroundColor: AppColors.espresso,
        rangePickerHeaderForegroundColor: AppColors.cream,
      ),
    );
  }
}

/// Nút icon mảnh, nền trong suốt, viền nhạt: dùng thống nhất trên thanh tiêu đề.
class NutIcon extends StatelessWidget {
  const NutIcon({super.key, required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.line),
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: Icon(icon, size: 19, color: AppColors.roast),
          ),
        ),
      ),
    );
  }
}

/// Nhãn trạng thái nhỏ (Đang pha / Đã xong / Sắp hết…).
class NhanTrangThai extends StatelessWidget {
  const NhanTrangThai(this.text, {super.key, required this.fg, required this.bg});

  final String text;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: AppText.body(12, color: fg, weight: FontWeight.w500)),
    );
  }
}
