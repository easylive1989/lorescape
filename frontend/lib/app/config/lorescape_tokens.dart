import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// 設計 token：「滿版照片＋時間軸」那一套，分 [light] 與 [dark]。
///
/// 用 `context.tokens` 讀。欄位名沿用前一版設計（`paper` 是底色、`paperSunk`
/// 是區塊底、`clay` 是連結與勾選的主色），改的只有色值；`record` 是「記下這
/// 裡」專用的強調色，別的地方不要用，這樣它才會一眼看到。
///
/// `inkBg*` / `onDark*` / `accentOnDark` 給永遠是深色的畫面（相機、訂閱、播放
/// 列）用，兩個主題都是深底。
@immutable
class LorescapeTokens extends ThemeExtension<LorescapeTokens> {
  const LorescapeTokens({
    required this.paper,
    required this.paperRaised,
    required this.paperSunk,
    required this.line,
    required this.lineStrong,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.clay,
    required this.clayDeep,
    required this.claySoft,
    required this.clayTint,
    required this.onClay,
    required this.record,
    required this.onRecord,
    required this.sheet,
    required this.danger,
    required this.inkBg,
    required this.inkBg2,
    required this.inkBg3,
    required this.onDark,
    required this.onDark2,
    required this.onDark3,
    required this.accentOnDark,
    required this.onAccentOnDark,
    required this.readBg,
    required this.readInk,
    required this.readDim,
    required this.readLine,
    required this.readCap,
    required this.rSm,
    required this.rMd,
    required this.rLg,
    required this.rXl,
    required this.rImg,
    required this.e1,
    required this.e2,
    required this.e3,
  });

  final Color paper;
  final Color paperRaised;
  final Color paperSunk;
  final Color line;
  final Color lineStrong;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color clay;
  final Color clayDeep;
  final Color claySoft;
  final Color clayTint;
  final Color onClay;
  final Color record;
  final Color onRecord;

  /// 底部跳出來的面板。深色時比底色亮一階，才分得出前後。
  final Color sheet;

  /// 刪除、登出這類文字的顏色。
  final Color danger;
  final Color inkBg;
  final Color inkBg2;
  final Color inkBg3;
  final Color onDark;
  final Color onDark2;
  final Color onDark3;
  final Color accentOnDark;
  final Color onAccentOnDark;
  final Color readBg;
  final Color readInk;
  final Color readDim;
  final Color readLine;
  final Color readCap;
  final double rSm;
  final double rMd;
  final double rLg;
  final double rXl;
  final double rImg;
  final List<BoxShadow> e1;
  final List<BoxShadow> e2;
  final List<BoxShadow> e3;

  /// 淺色。
  static const LorescapeTokens light = LorescapeTokens(
    paper: Color(0xFFF4F4FA),
    paperRaised: Color(0xFFFFFFFF),
    paperSunk: Color(0xFFE6E6F2),
    line: Color(0xFFD0D1E4),
    lineStrong: Color(0xFF74769C),
    ink: Color(0xFF1B1B33),
    ink2: Color(0xFF55567A),
    ink3: Color(0xFF62638A),
    clay: Color(0xFF3B3FA6),
    clayDeep: Color(0xFF2D3088),
    claySoft: Color(0xFFDEDFF6),
    clayTint: Color(0xFFDEDFF6),
    onClay: Color(0xFFFFFFFF),
    record: Color(0xFFD9F06B),
    onRecord: Color(0xFF1B1B33),
    sheet: Color(0xFFF4F4FA),
    danger: Color(0xFFB3261E),
    inkBg: Color(0xFF12122A),
    inkBg2: Color(0xFF23234A),
    inkBg3: Color(0xFF2D2E60),
    onDark: Color(0xFFF1F1FC),
    onDark2: Color(0xFFB0B1D4),
    onDark3: Color(0xFF9A9BC4),
    accentOnDark: Color(0xFFB4B8FF),
    onAccentOnDark: Color(0xFF12122A),
    readBg: Color(0xFFF4F4FA),
    readInk: Color(0xFF1B1B33),
    readDim: Color(0xFF55567A),
    readLine: Color(0xFFD0D1E4),
    readCap: Color(0xFF3B3FA6),
    rSm: 8,
    rMd: 14,
    rLg: 18,
    rXl: 28,
    rImg: 14,
    e1: [
      BoxShadow(
        color: Color.fromRGBO(27, 27, 51, 0.06),
        offset: Offset(0, 1),
        blurRadius: 2,
      ),
    ],
    e2: [
      BoxShadow(
        color: Color.fromRGBO(27, 27, 51, 0.10),
        offset: Offset(0, 6),
        blurRadius: 18,
      ),
    ],
    e3: [
      BoxShadow(
        color: Color.fromRGBO(27, 27, 51, 0.20),
        offset: Offset(0, 18),
        blurRadius: 44,
      ),
    ],
  );

  /// 深色。欄位與 [light] 相同，只換色值。
  static const LorescapeTokens dark = LorescapeTokens(
    paper: Color(0xFF12122A),
    paperRaised: Color(0xFF1B1B3A),
    paperSunk: Color(0xFF23234A),
    line: Color(0xFF383968),
    lineStrong: Color(0xFF8385B5),
    ink: Color(0xFFF1F1FC),
    ink2: Color(0xFFB0B1D4),
    ink3: Color(0xFF9A9BC4),
    clay: Color(0xFFB4B8FF),
    clayDeep: Color(0xFFD0D2FF),
    claySoft: Color(0xFF2D2E60),
    clayTint: Color(0xFF2D2E60),
    onClay: Color(0xFF12122A),
    record: Color(0xFFD9F06B),
    onRecord: Color(0xFF1B1B33),
    sheet: Color(0xFF1F1F42),
    danger: Color(0xFFFFB4AB),
    inkBg: Color(0xFF23234A),
    inkBg2: Color(0xFF2D2E60),
    inkBg3: Color(0xFF383968),
    onDark: Color(0xFFF1F1FC),
    onDark2: Color(0xFFB0B1D4),
    onDark3: Color(0xFF9A9BC4),
    accentOnDark: Color(0xFFB4B8FF),
    onAccentOnDark: Color(0xFF12122A),
    readBg: Color(0xFF12122A),
    readInk: Color(0xFFF1F1FC),
    readDim: Color(0xFFB0B1D4),
    readLine: Color(0xFF383968),
    readCap: Color(0xFFB4B8FF),
    rSm: 8,
    rMd: 14,
    rLg: 18,
    rXl: 28,
    rImg: 14,
    e1: [
      BoxShadow(
        color: Color.fromRGBO(0, 0, 0, 0.06),
        offset: Offset(0, 1),
        blurRadius: 2,
      ),
    ],
    e2: [
      BoxShadow(
        color: Color.fromRGBO(0, 0, 0, 0.10),
        offset: Offset(0, 6),
        blurRadius: 18,
      ),
    ],
    e3: [
      BoxShadow(
        color: Color.fromRGBO(0, 0, 0, 0.20),
        offset: Offset(0, 18),
        blurRadius: 44,
      ),
    ],
  );

  /// 主題沒有註冊這個 extension 時（例如沒套完整主題的 widget test）的後備值。
  static const LorescapeTokens fallback = light;

  @override
  LorescapeTokens copyWith({
    Color? paper,
    Color? paperRaised,
    Color? paperSunk,
    Color? line,
    Color? lineStrong,
    Color? ink,
    Color? ink2,
    Color? ink3,
    Color? clay,
    Color? clayDeep,
    Color? claySoft,
    Color? clayTint,
    Color? onClay,
    Color? record,
    Color? onRecord,
    Color? sheet,
    Color? danger,
    Color? inkBg,
    Color? inkBg2,
    Color? inkBg3,
    Color? onDark,
    Color? onDark2,
    Color? onDark3,
    Color? accentOnDark,
    Color? onAccentOnDark,
    Color? readBg,
    Color? readInk,
    Color? readDim,
    Color? readLine,
    Color? readCap,
    double? rSm,
    double? rMd,
    double? rLg,
    double? rXl,
    double? rImg,
    List<BoxShadow>? e1,
    List<BoxShadow>? e2,
    List<BoxShadow>? e3,
  }) {
    return LorescapeTokens(
      paper: paper ?? this.paper,
      paperRaised: paperRaised ?? this.paperRaised,
      paperSunk: paperSunk ?? this.paperSunk,
      line: line ?? this.line,
      lineStrong: lineStrong ?? this.lineStrong,
      ink: ink ?? this.ink,
      ink2: ink2 ?? this.ink2,
      ink3: ink3 ?? this.ink3,
      clay: clay ?? this.clay,
      clayDeep: clayDeep ?? this.clayDeep,
      claySoft: claySoft ?? this.claySoft,
      clayTint: clayTint ?? this.clayTint,
      onClay: onClay ?? this.onClay,
      record: record ?? this.record,
      onRecord: onRecord ?? this.onRecord,
      sheet: sheet ?? this.sheet,
      danger: danger ?? this.danger,
      inkBg: inkBg ?? this.inkBg,
      inkBg2: inkBg2 ?? this.inkBg2,
      inkBg3: inkBg3 ?? this.inkBg3,
      onDark: onDark ?? this.onDark,
      onDark2: onDark2 ?? this.onDark2,
      onDark3: onDark3 ?? this.onDark3,
      accentOnDark: accentOnDark ?? this.accentOnDark,
      onAccentOnDark: onAccentOnDark ?? this.onAccentOnDark,
      readBg: readBg ?? this.readBg,
      readInk: readInk ?? this.readInk,
      readDim: readDim ?? this.readDim,
      readLine: readLine ?? this.readLine,
      readCap: readCap ?? this.readCap,
      rSm: rSm ?? this.rSm,
      rMd: rMd ?? this.rMd,
      rLg: rLg ?? this.rLg,
      rXl: rXl ?? this.rXl,
      rImg: rImg ?? this.rImg,
      e1: e1 ?? this.e1,
      e2: e2 ?? this.e2,
      e3: e3 ?? this.e3,
    );
  }

  @override
  LorescapeTokens lerp(ThemeExtension<LorescapeTokens>? other, double t) {
    if (other is! LorescapeTokens) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    double d(double a, double b) => lerpDouble(a, b, t)!;
    List<BoxShadow> s(List<BoxShadow> a, List<BoxShadow> b) =>
        BoxShadow.lerpList(a, b, t)!;
    return LorescapeTokens(
      paper: c(paper, other.paper),
      paperRaised: c(paperRaised, other.paperRaised),
      paperSunk: c(paperSunk, other.paperSunk),
      line: c(line, other.line),
      lineStrong: c(lineStrong, other.lineStrong),
      ink: c(ink, other.ink),
      ink2: c(ink2, other.ink2),
      ink3: c(ink3, other.ink3),
      clay: c(clay, other.clay),
      clayDeep: c(clayDeep, other.clayDeep),
      claySoft: c(claySoft, other.claySoft),
      clayTint: c(clayTint, other.clayTint),
      onClay: c(onClay, other.onClay),
      record: c(record, other.record),
      onRecord: c(onRecord, other.onRecord),
      sheet: c(sheet, other.sheet),
      danger: c(danger, other.danger),
      inkBg: c(inkBg, other.inkBg),
      inkBg2: c(inkBg2, other.inkBg2),
      inkBg3: c(inkBg3, other.inkBg3),
      onDark: c(onDark, other.onDark),
      onDark2: c(onDark2, other.onDark2),
      onDark3: c(onDark3, other.onDark3),
      accentOnDark: c(accentOnDark, other.accentOnDark),
      onAccentOnDark: c(onAccentOnDark, other.onAccentOnDark),
      readBg: c(readBg, other.readBg),
      readInk: c(readInk, other.readInk),
      readDim: c(readDim, other.readDim),
      readLine: c(readLine, other.readLine),
      readCap: c(readCap, other.readCap),
      rSm: d(rSm, other.rSm),
      rMd: d(rMd, other.rMd),
      rLg: d(rLg, other.rLg),
      rXl: d(rXl, other.rXl),
      rImg: d(rImg, other.rImg),
      e1: s(e1, other.e1),
      e2: s(e2, other.e2),
      e3: s(e3, other.e3),
    );
  }
}

/// Non-null access to the active [LorescapeTokens].
///
/// Returns the registered theme extension, or [LorescapeTokens.fallback] when
/// none is present. Prefer `context.tokens.paper` over
/// `Theme.of(context).extension<LorescapeTokens>()?.paper ?? <literal>` so the
/// fallback values live in exactly one place.
extension LorescapeTokensContext on BuildContext {
  LorescapeTokens get tokens =>
      Theme.of(this).extension<LorescapeTokens>() ?? LorescapeTokens.fallback;
}
