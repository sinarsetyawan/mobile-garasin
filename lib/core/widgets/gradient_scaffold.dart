import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'gradient_header.dart';

/// Scaffold standar pasca-login: [GradientHeader] deep-navy di atas, lalu
/// konten mengalir dari "sheet" putih bersudut melengkung.
///
/// Menggantikan pola `Scaffold(appBar: AppBar(...))` yang terbaca datar di atas
/// background terang. Body tetap milik layar masing-masing — termasuk scroll
/// dan padding-nya — supaya migrasi per-layar cukup mengganti pembungkusnya.
class GradientScaffold extends StatelessWidget {
  const GradientScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions,
    this.showBack = true,
    this.leading,
    this.headerChild,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomBar,
    this.sheetPadding,
    this.sheetRadius = 28,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final bool showBack;
  final Widget? leading;

  /// Konten tambahan di area gradient (hero card, TabBar, filter).
  final Widget? headerChild;

  /// Isi sheet putih.
  final Widget body;

  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;

  /// Bar melekat di bawah sheet (mis. tombol aksi utama).
  final Widget? bottomBar;

  /// Padding opsional untuk [body]. Biarkan null bila layar sudah mengatur
  /// padding-nya sendiri (umumnya lewat `ListView.padding`).
  final EdgeInsetsGeometry? sheetPadding;

  final double sheetRadius;

  @override
  Widget build(BuildContext context) {
    final content =
        sheetPadding == null ? body : Padding(padding: sheetPadding!, child: body);

    return Scaffold(
      backgroundColor: AppColors.royalBlue,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      bottomNavigationBar: bottomBar == null
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: const Border(
                  top: BorderSide(color: AppColors.border),
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.deepNavy.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  child: bottomBar!,
                ),
              ),
            ),
      body: Column(
        children: [
          GradientHeader(
            title: title,
            subtitle: subtitle,
            actions: actions,
            showBack: showBack,
            leading: leading,
            child: headerChild,
          ),
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(sheetRadius)),
              ),
              child: bottomBar == null
                  ? SafeArea(top: false, child: content)
                  : content,
            ),
          ),
        ],
      ),
    );
  }
}
