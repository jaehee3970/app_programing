import 'dart:convert';
// ignore: avoid_web_libraries_in_flutter
import 'dart:js_interop';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

// Chrome 웹 브라우저 내장 Tesseract.js + 고대비 반전 스크립트 연결
@JS('recognizeSubscriptionImage')
external JSPromise<JSString> _recognizeSubscriptionImage(JSString base64Image);

void main() {
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const SubGuardApp());
}

// -----------------------------------------------------------------------------
// 디자인 토큰 (한국형 핀테크 라이트 테마)
// -----------------------------------------------------------------------------
class AppColors {
  static const Color background = Color(0xFFF3F5F7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF8FAFC);
  static const Color border = Color(0xFFE5E8EB);

  static const Color textPrimary = Color(0xFF191F28);
  static const Color textSecondary = Color(0xFF4E5968);
  static const Color textTertiary = Color(0xFF8B95A1);

  static const Color primary = Color(0xFF3182F6);
  static const Color primaryLight = Color(0xFFE8F3FF);

  static const Color positive = Color(0xFF00A86B);
  static const Color positiveLight = Color(0xFFE6F6F0);

  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);

  static const Color danger = Color(0xFFE11D48);
  static const Color dangerLight = Color(0xFFFFE4E6);
}

// -----------------------------------------------------------------------------
// [PRD 3] 데이터 모델 및 프리셋 DB
// -----------------------------------------------------------------------------
class Subscription {
  final String id;
  final String name;
  final String category;
  final int price;
  final int rawPrice;
  final bool isAnnual;
  final DateTime lastPaidDate;
  DateTime billingDate;
  bool isFreeTrial;
  final int targetCount;
  final String bepBasis;
  final List<String> cancelSteps;
  final String cancelUrl;
  bool isCanceled;
  bool isEssential;
  final String iconSymbol;
  final Color brandColor;

  Subscription({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    int? rawPrice,
    this.isAnnual = false,
    required this.lastPaidDate,
    required this.billingDate,
    required this.isFreeTrial,
    required this.targetCount,
    this.bepBasis = '단건 이용 단가 비교 기준',
    required this.cancelSteps,
    this.cancelUrl = 'https://www.google.com',
    this.isCanceled = false,
    this.isEssential = false,
    required this.iconSymbol,
    required this.brandColor,
  }) : rawPrice = rawPrice ?? price;
}

class ServicePlanTier {
  final String tierName;
  final int price;

  const ServicePlanTier({required this.tierName, required this.price});
}

class ServicePreset {
  final String name;
  final List<String> keywords;
  final String category;
  final int defaultPrice;
  final List<ServicePlanTier> tiers;
  final int targetCount;
  final String bepBasis;
  final String iconSymbol;
  final Color brandColor;
  final String? currencyNote;
  final List<String> cancelSteps;
  final String cancelUrl;

  const ServicePreset({
    required this.name,
    required this.keywords,
    required this.category,
    required this.defaultPrice,
    required this.tiers,
    required this.targetCount,
    required this.bepBasis,
    required this.iconSymbol,
    required this.brandColor,
    this.currencyNote,
    required this.cancelSteps,
    required this.cancelUrl,
  });
}

const List<ServicePreset> kServicePresets = [
  ServicePreset(
    name: 'ChatGPT Plus',
    keywords: ['chatgpt', 'chat', 'gpt', '챗지피티', '오픈ai', 'openai'],
    category: 'AI',
    defaultPrice: 29000,
    currencyNote: '\$20/월 환율 기준',
    tiers: [
      ServicePlanTier(tierName: 'Plus (\$20)', price: 29000),
      ServicePlanTier(tierName: 'Pro (\$200)', price: 290000),
    ],
    targetCount: 10,
    bepBasis: 'API 단건 질의 및 전문 자료 요약 대행 단가(약 3,000원) 기준',
    iconSymbol: 'GPT',
    brandColor: Color(0xFF10A37F),
    cancelSteps: [
      '웹 또는 앱 좌측 하단 프로필 선택 후 [Settings] 진입',
      '[Subscription] 또는 [My Plan] 메뉴 선택',
      '[Manage] 클릭 후 [Cancel Plan] 선택하여 해지 확정',
    ],
    cancelUrl: 'https://chatgpt.com/#settings/Subscription',
  ),
  ServicePreset(
    name: 'Claude Pro',
    keywords: ['claude', '클로드', 'anthropic', '앤스로픽'],
    category: 'AI',
    defaultPrice: 29000,
    currencyNote: '\$20/월 환율 기준',
    tiers: [
      ServicePlanTier(tierName: 'Pro (\$20)', price: 29000),
      ServicePlanTier(tierName: 'Max (\$100)', price: 145000),
    ],
    targetCount: 10,
    bepBasis: '문서 분석 및 코딩 보조 단건 유료 툴 이용가(약 3,000원) 기준',
    iconSymbol: 'C',
    brandColor: Color(0xFFD97757),
    cancelSteps: [
      '좌측 하단 계정 아이콘 클릭 후 [Settings] 이동',
      '상단 탭에서 [Billing] 메뉴 선택',
      '[Cancel Subscription] 버튼을 눌러 해지 완료',
    ],
    cancelUrl: 'https://claude.ai/settings/billing',
  ),
  ServicePreset(
    name: 'Google One',
    keywords: ['google one', '구글 원', 'googleone', 'googie one'],
    category: '클라우드',
    defaultPrice: 2400,
    tiers: [
      ServicePlanTier(tierName: '100GB', price: 2400),
      ServicePlanTier(tierName: '200GB', price: 3700),
      ServicePlanTier(tierName: '2TB', price: 11900),
    ],
    targetCount: 1,
    bepBasis: 'Google 드라이브·포토 확장 스토리지 필수 고정 지출',
    iconSymbol: 'G1',
    brandColor: Color(0xFF4285F4),
    cancelSteps: [
      'Google Play 스토어 앱 > 우측 상단 프로필 아이콘 탭',
      '[결제 및 정기 결제] > [정기 결제] 메뉴 진입',
      '[Google One] 선택 후 하단 [정기 결제 취소] 진행',
    ],
    cancelUrl: 'https://play.google.com/store/account/subscriptions',
  ),
  ServicePreset(
    name: '카카오톡 톡클라우드',
    keywords: ['kakaotalk', '카카오톡', '톡클라우드', '톡서랍', 'kakao'],
    category: '클라우드',
    defaultPrice: 3900,
    tiers: [
      ServicePlanTier(tierName: '50GB', price: 1900),
      ServicePlanTier(tierName: '100GB', price: 3900),
    ],
    targetCount: 1,
    bepBasis: '대화·사진 자동 백업용 클라우드 스토리지 기준',
    iconSymbol: '톡',
    brandColor: Color(0xFFFEE500),
    cancelSteps: [
      'Google Play 스토어 또는 App Store [구독/정기 결제] 메뉴 진입',
      '[KakaoTalk : Messenger] 항목 선택',
      '하단 [정기 결제 취소] 버튼을 눌러 해지 완료',
    ],
    cancelUrl: 'https://play.google.com/store/account/subscriptions',
  ),
  ServicePreset(
    name: '넷플릭스 (Netflix)',
    keywords: ['netflix', '넷플릭스', '넷플'],
    category: 'OTT',
    defaultPrice: 13500,
    tiers: [
      ServicePlanTier(tierName: '광고형 스탠다드', price: 5500),
      ServicePlanTier(tierName: '스탠다드', price: 13500),
      ServicePlanTier(tierName: '프리미엄', price: 17000),
    ],
    targetCount: 3,
    bepBasis: 'VOD 단건 구매 및 영화관 티켓 단가(약 5,000원~14,000원) 기준',
    iconSymbol: 'N',
    brandColor: Color(0xFFE50914),
    cancelSteps: [
      '모바일 웹 브라우저에서 netflix.com 로그인 (앱 내 해지 불가)',
      '우측 상단 프로필 아이콘 > [계정] 메뉴 진입',
      '[멤버십 해지] 버튼 클릭 후 [해지 완료] 선택',
    ],
    cancelUrl: 'https://www.netflix.com/cancelplan',
  ),
  ServicePreset(
    name: '유튜브 프리미엄',
    keywords: ['youtube', '유튜브', 'yt'],
    category: 'OTT',
    defaultPrice: 14900,
    tiers: [
      ServicePlanTier(tierName: '개인 멤버십', price: 14900),
      ServicePlanTier(tierName: '라이트', price: 8500),
    ],
    targetCount: 8,
    bepBasis: '음원 스트리밍 단품(약 8,000원) 및 오프라인 저장 가치 기준',
    iconSymbol: 'YT',
    brandColor: Color(0xFFFF0000),
    cancelSteps: [
      '유튜브 앱 우측 하단 [내 페이지] 탭 선택',
      '[구매 항목 및 멤버십] 메뉴 진입',
      'Premium 멤버십 선택 > [비활성화] > [멤버십 해지] 진행',
    ],
    cancelUrl: 'https://www.youtube.com/paid_memberships',
  ),
  ServicePreset(
    name: '쿠팡 와우',
    keywords: ['coupang', '쿠팡', '와우', '로켓'],
    category: '쇼핑',
    defaultPrice: 7890,
    tiers: [ServicePlanTier(tierName: '월간 멤버십', price: 7890)],
    targetCount: 3,
    bepBasis: '일반 온라인몰 건당 기본 배송비(3,000원) 3회 기준',
    iconSymbol: '쿠',
    brandColor: Color(0xFF0073E9),
    cancelSteps: [
      '쿠팡 앱 하단 [마이쿠팡] 아이콘 탭',
      '[와우 멤버십] 메뉴 선택 후 스크롤 하단 이동',
      '[해지하기] 선택 후 혜택 포기 버튼 클릭하여 완료',
    ],
    cancelUrl: 'https://www.coupang.com',
  ),
  ServicePreset(
    name: '스포티파이 (Spotify)',
    keywords: ['spotify', '스포티파이', '음악'],
    category: '음악',
    defaultPrice: 10900,
    tiers: [
      ServicePlanTier(tierName: '개인', price: 10900),
      ServicePlanTier(tierName: '듀오', price: 16350),
    ],
    targetCount: 15,
    bepBasis: '음원 개별 다운로드 단가(곡당 약 700원) 기준',
    iconSymbol: 'S',
    brandColor: Color(0xFF1DB954),
    cancelSteps: [
      '웹 브라우저에서 spotify.com/account 접속 및 로그인',
      '[요금제 관리] > [요금제 변경] 선택',
      '하단 [Spotify Free] 항목에서 [프리미엄 취소] 클릭',
    ],
    cancelUrl: 'https://www.spotify.com/kr-ko/account/overview/',
  ),
  ServicePreset(
    name: '네이버 플러스 멤버십',
    keywords: ['naver', '네이버', '네플'],
    category: '쇼핑',
    defaultPrice: 4900,
    tiers: [
      ServicePlanTier(tierName: '월간 이용권', price: 4900),
      ServicePlanTier(tierName: '연간 이용권(월환산)', price: 3900),
    ],
    targetCount: 2,
    bepBasis: '카페 아메리카노 1잔(4,500원) 및 기본 적립률 환산 기준',
    iconSymbol: 'N+',
    brandColor: Color(0xFF03C75A),
    cancelSteps: [
      '네이버 앱 > [네이버페이] 홈 진입',
      '우측 상단 메뉴 > [네이버플러스 멤버십] 선택',
      '설정(톱니바퀴) > [멤버십 해지하기] 진행',
    ],
    cancelUrl: 'https://nid.naver.com',
  ),
  ServicePreset(
    name: '디즈니+ (Disney+)',
    keywords: ['disney', '디즈니', '디즈니플러스'],
    category: 'OTT',
    defaultPrice: 9900,
    tiers: [
      ServicePlanTier(tierName: '스탠다드', price: 9900),
      ServicePlanTier(tierName: '프리미엄', price: 13900),
    ],
    targetCount: 3,
    bepBasis: '단건 영화 대여료(약 3,500원) 3편 시청 기준',
    iconSymbol: 'D+',
    brandColor: Color(0xFF113CCF),
    cancelSteps: [
      '웹 브라우저에서 disneyplus.com 로그인',
      '우측 상단 프로필 > [계정] 메뉴 진입',
      '멤버십 항목 선택 후 [멤버십 취소] 클릭',
    ],
    cancelUrl: 'https://www.disneyplus.com/account',
  ),
  ServicePreset(
    name: 'DramaBox',
    keywords: ['dramabox', '드라마박스', 'drama', 'dramab'],
    category: 'OTT',
    defaultPrice: 12500,
    tiers: [ServicePlanTier(tierName: '월간 패스', price: 12500)],
    targetCount: 4,
    bepBasis: '숏폼 드라마 에피소드 단건 코인 충전 단가 기준',
    iconSymbol: 'DB',
    brandColor: Color(0xFFE11D48),
    cancelSteps: [
      'iPhone [설정] 앱 > 최상단 [Apple ID] 선택',
      '[구독] 메뉴에서 [DramaBox] 항목 선택',
      '[구독 취소] 버튼을 눌러 해지 확정',
    ],
    cancelUrl: 'https://apps.apple.com/account/subscriptions',
  ),
  ServicePreset(
    name: 'iCloud+ (200GB)',
    keywords: ['icloud', '아이클라우드', '101040', '1cloud', 'ic1oud', 'lcloud'],
    category: '클라우드',
    defaultPrice: 4400,
    tiers: [
      ServicePlanTier(tierName: '50GB', price: 1100),
      ServicePlanTier(tierName: '200GB', price: 4400),
      ServicePlanTier(tierName: '2TB', price: 14000),
    ],
    targetCount: 1,
    bepBasis: '상시 백업 필수 지출(결산 제외 권장)',
    iconSymbol: 'iC',
    brandColor: Color(0xFF3B82F6),
    cancelSteps: [
      'iPhone [설정] 앱 > 최상단 [Apple ID] 선택',
      '[iCloud] > [계정 저장 공간 관리] 진입',
      '[요금제 변경] > [다운그레이드 옵션]에서 무료(5GB) 선택',
    ],
    cancelUrl: 'https://www.icloud.com',
  ),
];

// -----------------------------------------------------------------------------
// [PRD 4] 온디바이스 OCR 정기구독 파서 및 3단 상태 분류 엔진
// -----------------------------------------------------------------------------
enum OcrSubscriptionType {
  regular, // 정기결제
  freeTrial, // 무료 체험
  essential, // 필수 지출
}

class ParsedOcrSubscription {
  String name;
  final String category;
  final int price;
  final DateTime detectedDate;
  final String matchReason;
  final ServicePreset? matchedPreset;
  bool isSelected;
  OcrSubscriptionType subscriptionType;

  ParsedOcrSubscription({
    required this.name,
    required this.category,
    required this.price,
    required this.detectedDate,
    required this.matchReason,
    this.matchedPreset,
    this.isSelected = true,
    OcrSubscriptionType? subscriptionType,
  }) : subscriptionType =
           subscriptionType ??
           ((matchedPreset?.category ?? category) == '클라우드'
               ? OcrSubscriptionType.essential
               : OcrSubscriptionType.regular);

  Subscription toSubscription(int indexOffset) {
    final now = DateTime.now();
    final isFutureDate = detectedDate.isAfter(
      DateTime(now.year, now.month, now.day),
    );
    final DateTime lastPaid = isFutureDate
        ? DateTime(detectedDate.year, detectedDate.month - 1, detectedDate.day)
        : detectedDate;
    final DateTime nextBilling = isFutureDate
        ? detectedDate
        : _calculateNextMonthDate(detectedDate);

    return Subscription(
      id: '${DateTime.now().millisecondsSinceEpoch}_$indexOffset',
      name: name,
      category: matchedPreset?.category ?? category,
      price: price,
      rawPrice: price,
      isAnnual: false,
      lastPaidDate: lastPaid,
      billingDate: nextBilling,
      isFreeTrial: subscriptionType == OcrSubscriptionType.freeTrial,
      targetCount: matchedPreset?.targetCount ?? 4,
      bepBasis: matchedPreset?.bepBasis ?? '단건 이용 단가 비교 기준',
      cancelSteps:
          matchedPreset?.cancelSteps ??
          ['해당 서비스 앱 또는 웹페이지 로그인', '계정 및 멤버십 설정 메뉴 진입', '구독 해지 버튼 선택 후 완료'],
      cancelUrl: matchedPreset?.cancelUrl ?? 'https://www.google.com',
      isCanceled: false,
      isEssential: subscriptionType == OcrSubscriptionType.essential,
      iconSymbol:
          matchedPreset?.iconSymbol ?? name.characters.first.toUpperCase(),
      brandColor: matchedPreset?.brandColor ?? AppColors.primary,
    );
  }

  static DateTime _calculateNextMonthDate(DateTime base) {
    final targetYear = base.month == 12 ? base.year + 1 : base.year;
    final targetMonth = base.month == 12 ? 1 : base.month + 1;
    final lastDay = DateTime(targetYear, targetMonth + 1, 0).day;
    final day = base.day > lastDay ? lastDay : base.day;
    return DateTime(targetYear, targetMonth, day);
  }
}

class SubscriptionOcrParser {
  static const Map<String, List<int>> _compositeMerchantPrices = {
    '쿠팡': [7890, 4990],
    'coupang': [7890, 4990],
    '네이버': [4900, 3900],
    'naver': [4900, 3900],
  };

  static const List<String> _ignoreWords = [
    '구독 관리',
    '활성 상태',
    '갱신 예정',
    '갱신 영수증',
    '다음 결제',
    '다음결제',
    '결제 예정',
    '결제예정',
    '무료 체험',
    '정렬',
    '옵션',
    '저장 공간',
    '저장공간',
    '포함된 항목',
    '포함',
    '할인',
    '함인',
    '충전',
    '톡클라우드',
  ];

  static List<ParsedOcrSubscription> parse(String rawText) {
    final lines = rawText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final List<ParsedOcrSubscription> results = [];
    final Set<String> addedServiceNames = {};

    for (int i = 0; i < lines.length; i++) {
      final currentLine = lines[i];

      final extractedPrice = _extractPrice(currentLine);
      if (extractedPrice == null) continue;

      final prevLine = i > 0 ? lines[i - 1] : '';
      final prevPrevLine = i > 1 ? lines[i - 2] : '';
      final nextLine = i + 1 < lines.length ? lines[i + 1] : '';

      String candidateTitleLine = currentLine;
      if (_isNoiseOrSubLine(currentLine) ||
          _cleanServiceTitle(currentLine).length < 2) {
        if (prevLine.isNotEmpty && !_isNoiseOrSubLine(prevLine)) {
          candidateTitleLine = prevLine;
        } else if (prevPrevLine.isNotEmpty &&
            !_isNoiseOrSubLine(prevPrevLine)) {
          candidateTitleLine = prevPrevLine;
        }
      }

      final contextBlock = '$prevPrevLine $prevLine $currentLine $nextLine';
      final extractedDate = _extractDate(contextBlock) ?? DateTime.now();
      final lowerContext = contextBlock.toLowerCase();
      final hasTrialKeyword =
          contextBlock.contains('무료 체험') ||
          contextBlock.contains('무료체험') ||
          lowerContext.contains('free trial');

      // [규칙 A] 복합 가맹점(쿠팡, 네이버) 정액 금액 교차 검증
      bool handledComposite = false;
      for (final entry in _compositeMerchantPrices.entries) {
        if (lowerContext.contains(entry.key)) {
          handledComposite = true;
          if (entry.value.contains(extractedPrice)) {
            final preset =
                entry.key.contains('쿠팡') || entry.key.contains('coupang')
                ? kServicePresets.firstWhere((p) => p.name.contains('쿠팡'))
                : kServicePresets.firstWhere((p) => p.name.contains('네이버'));
            if (!addedServiceNames.contains(preset.name)) {
              addedServiceNames.add(preset.name);
              results.add(
                ParsedOcrSubscription(
                  name: preset.name,
                  category: preset.category,
                  price: extractedPrice,
                  detectedDate: extractedDate,
                  matchReason: '멤버십 정액 금액 일치',
                  matchedPreset: preset,
                  subscriptionType: hasTrialKeyword
                      ? OcrSubscriptionType.freeTrial
                      : null,
                ),
              );
            }
          }
          break;
        }
      }
      if (handledComposite) continue;

      // [규칙 B] 기존 프리셋 DB 매칭
      ServicePreset? matchedPreset;
      for (final preset in kServicePresets) {
        if (preset.name.contains('쿠팡') || preset.name.contains('네이버')) continue;
        if (preset.keywords.any(
          (k) => lowerContext.contains(k.toLowerCase()),
        )) {
          matchedPreset = preset;
          break;
        }
      }

      if (matchedPreset != null) {
        String displayName = matchedPreset.name;
        if (matchedPreset.name.startsWith('iCloud+') &&
            extractedPrice == 1100) {
          displayName = 'iCloud+ (50GB)';
        } else if (matchedPreset.name == 'Google One' &&
            extractedPrice == 2400) {
          displayName = 'Google One (100GB)';
        } else if (matchedPreset.name == '카카오톡 톡클라우드' &&
            extractedPrice == 3900) {
          displayName = '카카오톡 톡클라우드 (100GB)';
        }

        if (!addedServiceNames.contains(displayName)) {
          addedServiceNames.add(displayName);
          results.add(
            ParsedOcrSubscription(
              name: displayName,
              category: matchedPreset.category,
              price: extractedPrice,
              detectedDate: extractedDate,
              matchReason: '구독 서비스 자동 매칭',
              matchedPreset: matchedPreset,
              subscriptionType: hasTrialKeyword
                  ? OcrSubscriptionType.freeTrial
                  : null,
            ),
          );
        }
        continue;
      }

      // [규칙 C] 미등록 서비스 추출
      final cleanedTitle = _cleanServiceTitle(candidateTitleLine);
      if (cleanedTitle.length >= 2 &&
          !_isNoiseOrSubLine(cleanedTitle) &&
          !addedServiceNames.contains(cleanedTitle)) {
        addedServiceNames.add(cleanedTitle);
        results.add(
          ParsedOcrSubscription(
            name: cleanedTitle,
            category: '기타',
            price: extractedPrice,
            detectedDate: extractedDate,
            matchReason: '구독 내역 금액 감지',
            matchedPreset: null,
            subscriptionType: hasTrialKeyword
                ? OcrSubscriptionType.freeTrial
                : OcrSubscriptionType.regular,
          ),
        );
      }
    }

    return results;
  }

  static bool _isNoiseOrSubLine(String text) {
    if (_ignoreWords.any((w) => text.contains(w))) return true;
    if (RegExp(r'20\d{2}\s*[.\-/]').hasMatch(text)) return true;
    if (RegExp(
      r'^\d+\s*(?:GB|TB|MB)$',
      caseSensitive: false,
    ).hasMatch(text.trim())) {
      return true;
    }
    return false;
  }

  static int? _extractPrice(String text) {
    final wonRegex = RegExp(
      r'(?:₩|￦|\\|[Ww])\s*(\d{1,3}(?:,\d{3})+|\d{3,6})|(\d{1,3}(?:,\d{3})+)\s*(?:원|>)?|(\d{4,6})\s*원',
    );
    final match = wonRegex.firstMatch(text);
    if (match != null) {
      final rawDigits =
          (match.group(1) ?? match.group(2) ?? match.group(3) ?? '').replaceAll(
            ',',
            '',
          );
      final value = int.tryParse(rawDigits);
      if (value != null &&
          value >= 500 &&
          value <= 1000000 &&
          value != 2025 &&
          value != 2026) {
        return value;
      }
    }
    return null;
  }

  static DateTime? _extractDate(String text) {
    final now = DateTime.now();

    final fullDateRegex = RegExp(
      r'(20\d{2})[.\-/]\s*(\d{1,2})[.\-/]\s*(\d{1,2})',
    );
    final fullMatch = fullDateRegex.firstMatch(text);
    if (fullMatch != null) {
      final y = int.parse(fullMatch.group(1)!);
      final m = int.parse(fullMatch.group(2)!);
      final d = int.parse(fullMatch.group(3)!);
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) return DateTime(y, m, d);
    }

    final korDateRegex = RegExp(r'(\d{1,2})월\s*(\d{1,2})일');
    final korMatch = korDateRegex.firstMatch(text);
    if (korMatch != null) {
      final m = int.parse(korMatch.group(1)!);
      final d = int.parse(korMatch.group(2)!);
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31)
        return DateTime(now.year, m, d);
    }

    return null;
  }

  static String _cleanServiceTitle(String line) {
    return line
        .replaceAll(RegExp(r'(?:₩|￦|\\|[Ww])\s*[\d,]+'), '')
        .replaceAll(RegExp(r'[\d,]+원'), '')
        .replaceAll(RegExp(r'^[ㅇoO0\W_]+\s+'), '')
        .replaceAll(RegExp(r'[>•·\-]+$'), '')
        .replaceAll('...', '')
        .trim();
  }
}

// 통합 알림 모델
class NotificationDigestItem {
  final String id;
  final String dateLabel;
  final String badgeText;
  final String title;
  final String description;
  final List<String> targetSubscriptionIds;
  bool isRead;

  NotificationDigestItem({
    required this.id,
    required this.dateLabel,
    required this.badgeText,
    required this.title,
    required this.description,
    required this.targetSubscriptionIds,
    this.isRead = false,
  });
}

// -----------------------------------------------------------------------------
// 앱 루트
// -----------------------------------------------------------------------------
class SubGuardApp extends StatelessWidget {
  const SubGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SubGuard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.positive,
          surface: AppColors.surface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          titleTextStyle: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: AppColors.border,
          thickness: 1,
          space: 1,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

// -----------------------------------------------------------------------------
// [PRD 5.1] 메인 홈 (통합 대시보드)
// -----------------------------------------------------------------------------
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedFilterIndex = 0;
  final Set<String> _keptIdsThisSession = {};
  bool _isUrgentExpanded = false;

  final List<Subscription> _subscriptions = [
    Subscription(
      id: '1',
      name: 'ChatGPT Plus',
      category: 'AI',
      price: 29000,
      lastPaidDate: DateTime.now().subtract(const Duration(days: 6)),
      billingDate: DateTime.now().add(const Duration(days: 1)),
      isFreeTrial: true,
      targetCount: 10,
      bepBasis: '단건 전문 문서 요약 및 자료 조사 대행 단가(약 3,000원) 기준',
      cancelSteps: [
        '웹 또는 앱 좌측 하단 프로필 선택 후 [Settings] 진입',
        '[Subscription] 또는 [My Plan] 메뉴 선택',
        '[Manage] 클릭 후 [Cancel Plan] 선택하여 해지 확정',
      ],
      cancelUrl: 'https://chatgpt.com/#settings/Subscription',
      isEssential: false,
      iconSymbol: 'GPT',
      brandColor: const Color(0xFF10A37F),
    ),
    Subscription(
      id: '2',
      name: '넷플릭스 (Netflix)',
      category: 'OTT',
      price: 13500,
      lastPaidDate: DateTime.now().subtract(const Duration(days: 28)),
      billingDate: DateTime.now().add(const Duration(days: 2)),
      isFreeTrial: false,
      targetCount: 3,
      bepBasis: 'VOD 단건 구매 및 영화 티켓 단가(약 5,000원) 기준',
      cancelSteps: [
        '모바일 웹 브라우저에서 netflix.com 로그인 (앱 내 해지 불가)',
        '우측 상단 프로필 아이콘 > [계정] 메뉴 진입',
        '[멤버십 해지] 버튼 클릭 후 [해지 완료] 선택',
      ],
      cancelUrl: 'https://www.netflix.com/cancelplan',
      isEssential: false,
      iconSymbol: 'N',
      brandColor: const Color(0xFFE50914),
    ),
    Subscription(
      id: '3',
      name: '디즈니+ (Disney+)',
      category: 'OTT',
      price: 9900,
      lastPaidDate: DateTime.now().subtract(const Duration(days: 27)),
      billingDate: DateTime.now().add(const Duration(days: 3)),
      isFreeTrial: false,
      targetCount: 3,
      bepBasis: '단건 영화 대여료(약 3,500원) 3편 시청 기준',
      cancelSteps: [
        '웹 브라우저에서 disneyplus.com 로그인',
        '우측 상단 프로필 > [계정] 메뉴 진입',
        '멤버십 항목 선택 후 [멤버십 취소] 클릭',
      ],
      cancelUrl: 'https://www.disneyplus.com/account',
      isEssential: false,
      iconSymbol: 'D+',
      brandColor: const Color(0xFF113CCF),
    ),
    Subscription(
      id: '4',
      name: '쿠팡 와우',
      category: '쇼핑',
      price: 7890,
      lastPaidDate: DateTime.now().subtract(const Duration(days: 18)),
      billingDate: DateTime.now().add(const Duration(days: 12)),
      isFreeTrial: false,
      targetCount: 3,
      bepBasis: '일반 온라인몰 건당 기본 배송비(3,000원) 3회 기준',
      cancelSteps: [
        '쿠팡 앱 하단 [마이쿠팡] 아이콘 탭',
        '[와우 멤버십] 메뉴 선택 후 스크롤 하단 이동',
        '[해지하기] 선택 후 혜택 포기 버튼 클릭하여 완료',
      ],
      cancelUrl: 'https://www.coupang.com',
      isEssential: false,
      iconSymbol: '쿠',
      brandColor: const Color(0xFF0073E9),
    ),
    Subscription(
      id: '5',
      name: 'iCloud+ (200GB)',
      category: '클라우드',
      price: 4400,
      lastPaidDate: DateTime.now().subtract(const Duration(days: 29)),
      billingDate: DateTime.now().add(const Duration(days: 1)),
      isFreeTrial: false,
      targetCount: 1,
      bepBasis: '상시 데이터 백업용 필수 고정 지출',
      cancelSteps: [
        'iPhone [설정] 앱 > 최상단 [Apple ID] 선택',
        '[iCloud] > [계정 저장 공간 관리] 진입',
        '[요금제 변경] > [다운그레이드 옵션]에서 무료(5GB) 선택',
      ],
      cancelUrl: 'https://www.icloud.com',
      isEssential: true,
      iconSymbol: 'iC',
      brandColor: const Color(0xFF3B82F6),
    ),
  ];

  int _savedAmount = 42300;

  final List<NotificationDigestItem> _notifications = [
    NotificationDigestItem(
      id: 'n1',
      dateLabel: '오늘 오전 09:00',
      badgeText: 'D-1 최종 알림',
      title: 'ChatGPT Plus 무료 체험이 내일 종료됩니다',
      description: '해지하지 않으면 내일 29,000원이 자동 결제됩니다. 유지 또는 해지를 결정해 주세요.',
      targetSubscriptionIds: ['1'],
      isRead: false,
    ),
    NotificationDigestItem(
      id: 'n2',
      dateLabel: '어제 오전 09:00',
      badgeText: 'D-3 통합 결산',
      title: '넷플릭스 외 1건의 결제가 3일 뒤 예정되어 있습니다',
      description: '선택 구독 2건(총 23,400원)의 이용 빈도와 손익분기 기준을 점검해 보세요.',
      targetSubscriptionIds: ['2', '3'],
      isRead: true,
    ),
    NotificationDigestItem(
      id: 'n3',
      dateLabel: '오늘 오전 09:00',
      badgeText: '필수 지출 안내',
      title: 'iCloud+ (200GB) 4,400원이 내일 결제 예정입니다',
      description: '필수 지출로 설정되어 정리 결산 대상에서는 제외되었습니다.',
      targetSubscriptionIds: ['5'],
      isRead: true,
    ),
  ];

  int get _totalMonthlyExpense => _subscriptions
      .where((sub) => !sub.isCanceled && !sub.isFreeTrial)
      .fold(0, (sum, sub) => sum + sub.price);

  int _calculateRemainingDays(DateTime targetDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    return target.difference(today).inDays;
  }

  Future<void> _openAddOrEditScreen({Subscription? existingSub}) async {
    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AddSubscriptionScreen(existingSubscription: existingSub),
      ),
    );

    if (result == null) return;

    if (result is List<Subscription>) {
      if (result.isEmpty) return;
      setState(() {
        _subscriptions.addAll(result);
      });
      if (mounted) {
        _showToast('스크린샷에서 찾은 ${result.length}개의 구독이 한 번에 등록되었습니다.');
      }
      return;
    }

    if (result is Subscription) {
      setState(() {
        if (existingSub != null) {
          final index = _subscriptions.indexWhere(
            (s) => s.id == existingSub.id,
          );
          if (index != -1) {
            _subscriptions[index] = result;
          }
        } else {
          _subscriptions.add(result);
        }
      });
      if (mounted) {
        _showToast(
          existingSub != null
              ? '${result.name} 구독 정보가 수정되었습니다.'
              : '${result.name} 구독이 등록되었습니다.',
        );
      }
    }
  }

  void _openNotificationInbox() {
    setState(() {
      for (final item in _notifications) {
        item.isRead = true;
      }
    });

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NotificationInboxScreen(
          notifications: _notifications,
          subscriptions: _subscriptions,
          onSelectSubscription: (sub) {
            Navigator.pop(context);
            _openDetailScreen(sub);
          },
        ),
      ),
    );
  }

  void _openDetailScreen(Subscription sub) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SubscriptionDetailScreen(
          subscription: sub,
          onToggleEssential: (isEssential) {
            setState(() {
              sub.isEssential = isEssential;
            });
          },
          onEdit: () {
            Navigator.pop(context);
            _openAddOrEditScreen(existingSub: sub);
          },
          onCompleteCancel: () {
            setState(() {
              sub.isCanceled = true;
              _savedAmount += sub.price;
            });
            Navigator.pop(context);
            _showToast(
              '${sub.name} 해지 완료 처리되어 월 ${_formatCurrency(sub.price)}원이 방어 금액에 합산되었습니다.',
            );
          },
          onDeleteRecord: () {
            setState(() {
              _subscriptions.removeWhere((s) => s.id == sub.id);
            });
            Navigator.pop(context);
            _showToast('${sub.name} 구독 내역이 삭제되었습니다.');
          },
        ),
      ),
    );
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.textPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final urgentSubs =
        _subscriptions.where((sub) {
          if (sub.isCanceled ||
              sub.isEssential ||
              _keptIdsThisSession.contains(sub.id)) {
            return false;
          }
          final diff = _calculateRemainingDays(sub.billingDate);
          return diff <= 3 && diff >= 0;
        }).toList()..sort((a, b) {
          if (a.isFreeTrial && !b.isFreeTrial) return -1;
          if (!a.isFreeTrial && b.isFreeTrial) return 1;
          return a.billingDate.compareTo(b.billingDate);
        });

    final activeSubs =
        _subscriptions.where((sub) {
          if (sub.isCanceled) return false;
          if (_selectedFilterIndex == 1) return !sub.isEssential;
          if (_selectedFilterIndex == 2) return sub.isEssential;
          return true;
        }).toList()..sort((a, b) {
          if (a.isFreeTrial && !b.isFreeTrial) return -1;
          if (!a.isFreeTrial && b.isFreeTrial) return 1;
          return a.billingDate.compareTo(b.billingDate);
        });

    final unreadCount = _notifications.where((n) => !n.isRead).length;
    final freeTrialCount = _subscriptions
        .where((s) => !s.isCanceled && s.isFreeTrial)
        .length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Row(
          children: [
            Text('SubGuard'),
            SizedBox(width: 6),
            Text(
              '구독 방어소',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: '통합 알림함',
              onPressed: _openNotificationInbox,
              icon: Badge(
                isLabelVisible: unreadCount > 0,
                backgroundColor: AppColors.danger,
                label: Text(
                  '$unreadCount',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.textPrimary,
                  size: 24,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFinancialOverviewCard(freeTrialCount: freeTrialCount),
            const SizedBox(height: 24),

            if (urgentSubs.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Text(
                        '결제 전 점검이 필요한 구독',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${urgentSubs.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (urgentSubs.length >= 3)
                    TextButton(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        setState(() {
                          for (final sub in urgentSubs) {
                            _keptIdsThisSession.add(sub.id);
                          }
                          _isUrgentExpanded = false;
                        });
                        _showToast(
                          '${urgentSubs.length}건의 구독을 모두 유지하기로 결정했습니다.',
                        );
                      },
                      child: const Text(
                        '모두 유지',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                '결제일 3일 전까지 유지 또는 해지를 결정할 수 있습니다.',
                style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
              ),
              const SizedBox(height: 12),

              ...(_isUrgentExpanded ? urgentSubs : urgentSubs.take(2)).map(
                (sub) => _buildUrgentDecisionCard(sub),
              ),

              if (urgentSubs.length > 2) ...[
                InkWell(
                  onTap: () {
                    setState(() {
                      _isUrgentExpanded = !_isUrgentExpanded;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isUrgentExpanded
                              ? '접기'
                              : '점검 필요한 구독 ${urgentSubs.length - 2}건 더보기',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          _isUrgentExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '이용 중인 구독',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  '총 ${activeSubs.length}개',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textTertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                _buildFilterChip('전체', 0),
                const SizedBox(width: 8),
                _buildFilterChip('선택 구독 (정리 대상)', 1),
                const SizedBox(width: 8),
                _buildFilterChip('필수 지출', 2),
              ],
            ),
            const SizedBox(height: 14),

            if (activeSubs.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 40),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    Text(
                      '해당 조건의 구독 내역이 없습니다.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: activeSubs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  return _buildSubscriptionListRow(activeSubs[index]);
                },
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        onPressed: () => _openAddOrEditScreen(),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text(
          '구독 추가',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
    );
  }

  Widget _buildFinancialOverviewCard({required int freeTrialCount}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '이번 달 고정 지출 예정액',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              if (freeTrialCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '무료 체험 $freeTrialCount건 합계 제외',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.warning,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_formatCurrency(_totalMonthlyExpense)}원',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.6,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '누적 방어 금액',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '해지 완료로 절약한 월 환산 누적액',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.positiveLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '+${_formatCurrency(_savedAmount)}원',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.positive,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUrgentDecisionCard(Subscription sub) {
    final remainingDays = _calculateRemainingDays(sub.billingDate);
    final dDayText = remainingDays == 0 ? '오늘 결제' : 'D-$remainingDays';
    final isTrial = sub.isFreeTrial;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTrial
              ? AppColors.warning.withOpacity(0.5)
              : AppColors.border,
          width: isTrial ? 1.3 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildBrandAvatar(sub, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            sub.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isTrial
                                ? AppColors.warningLight
                                : AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            isTrial ? '무료 체험 $dDayText' : '결제 임박 $dDayText',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: isTrial
                                  ? AppColors.warning
                                  : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isTrial
                          ? '종료 후 월 ${_formatCurrency(sub.price)}원 자동 전환 예정'
                          : '월 ${_formatCurrency(sub.price)}원 · 손익분기 월 ${sub.targetCount}회 이상',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _keptIdsThisSession.add(sub.id);
                    });
                    _showToast('${sub.name} 구독을 유지하기로 결정했습니다.');
                  },
                  child: const Text(
                    '계속 유지',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isTrial
                        ? AppColors.warning
                        : AppColors.textPrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => _openDetailScreen(sub),
                  child: const Text(
                    '해지 가이드 보기',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, int index) {
    final isSelected = _selectedFilterIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilterIndex = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.textPrimary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.textPrimary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildSubscriptionListRow(Subscription sub) {
    final remainingDays = _calculateRemainingDays(sub.billingDate);
    final dDayText = remainingDays == 0 ? 'D-Day' : 'D-$remainingDays';

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openDetailScreen(sub),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              _buildBrandAvatar(sub, size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            sub.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (sub.isFreeTrial)
                          _buildStatusTag(
                            '무료 체험',
                            AppColors.warning,
                            AppColors.warningLight,
                          )
                        else if (sub.isEssential)
                          _buildStatusTag(
                            '필수 지출',
                            AppColors.textSecondary,
                            AppColors.background,
                          )
                        else
                          _buildStatusTag(
                            '정기결제',
                            AppColors.primary,
                            AppColors.primaryLight,
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      sub.isFreeTrial
                          ? '${sub.billingDate.month}월 ${sub.billingDate.day}일 유료 전환 ($dDayText)'
                          : '${sub.billingDate.month}월 ${sub.billingDate.day}일 결제 ($dDayText) · 월 ${sub.targetCount}회 이상 이득',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_formatCurrency(sub.price)}원',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sub.isAnnual ? '연간 환산' : '월간',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusTag(String text, Color textColor, Color bgColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildBrandAvatar(Subscription sub, {double size = 44}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: sub.brandColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Text(
        sub.iconSymbol,
        style: TextStyle(
          fontSize: sub.iconSymbol.length > 2 ? 12 : 16,
          fontWeight: FontWeight.w800,
          color: sub.brandColor,
        ),
      ),
    );
  }

  String _formatCurrency(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }
}

// -----------------------------------------------------------------------------
// [PRD 5.3] 구독 상세 및 단계별 인앱 해지 가이드 화면
// -----------------------------------------------------------------------------
class SubscriptionDetailScreen extends StatefulWidget {
  final Subscription subscription;
  final ValueChanged<bool> onToggleEssential;
  final VoidCallback onEdit;
  final VoidCallback onCompleteCancel;
  final VoidCallback onDeleteRecord;

  const SubscriptionDetailScreen({
    super.key,
    required this.subscription,
    required this.onToggleEssential,
    required this.onEdit,
    required this.onCompleteCancel,
    required this.onDeleteRecord,
  });

  @override
  State<SubscriptionDetailScreen> createState() =>
      _SubscriptionDetailScreenState();
}

class _SubscriptionDetailScreenState extends State<SubscriptionDetailScreen> {
  late bool _isEssential;

  @override
  void initState() {
    super.initState();
    _isEssential = widget.subscription.isEssential;
  }

  int _calculateRemainingDays(DateTime targetDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(targetDate.year, targetDate.month, targetDate.day);
    return target.difference(today).inDays;
  }

  void _confirmCancelCompletion() {
    final sub = widget.subscription;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          '해지 완료로 처리할까요?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          '${sub.name}의 월 환산 금액 ${_formatCurrency(sub.price)}원이 누적 방어 금액에 즉시 반영되며, 활성 구독 목록에서 제외됩니다.',
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              '취소',
              style: TextStyle(color: AppColors.textTertiary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.positive,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(context);
              widget.onCompleteCancel();
            },
            child: const Text(
              '해지 완료 확정',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteRecord() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          '구독 내역을 삭제할까요?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: const Text(
          '단순 기록 삭제는 누적 방어 금액에 반영되지 않습니다.',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              '취소',
              style: TextStyle(color: AppColors.textTertiary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              widget.onDeleteRecord();
            },
            child: const Text(
              '삭제',
              style: TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sub = widget.subscription;
    final remainingDays = _calculateRemainingDays(sub.billingDate);
    final dDayText = remainingDays == 0 ? '오늘' : '$remainingDays일 후';

    return Scaffold(
      appBar: AppBar(
        title: const Text('구독 상세 및 해지 가이드'),
        actions: [
          TextButton(
            onPressed: widget.onEdit,
            child: const Text(
              '수정',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: sub.brandColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          sub.iconSymbol,
                          style: TextStyle(
                            fontSize: sub.iconSymbol.length > 2 ? 13 : 18,
                            fontWeight: FontWeight.w800,
                            color: sub.brandColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sub.category,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textTertiary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              sub.name,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 16),
                  _buildInfoRow(
                    '결제 금액',
                    sub.isAnnual
                        ? '월 ${_formatCurrency(sub.price)}원 (연 ${_formatCurrency(sub.rawPrice)}원)'
                        : '월 ${_formatCurrency(sub.price)}원',
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    sub.isFreeTrial ? '유료 전환 예정일' : '다음 결제 예정일',
                    '${sub.billingDate.year}.${sub.billingDate.month}.${sub.billingDate.day} ($dDayText)',
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    '구독 상태',
                    sub.isFreeTrial ? '무료 체험 진행 중' : '정기결제 이용 중',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '손익분기(BEP) 판단 기준',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '월 최소 ${sub.targetCount}회 이상 이용 시 이득',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          sub.bepBasis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '필수 지출로 분류 (결산 제외)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          '통신비·클라우드 등 필수 항목은 해지 결산 카드에 노출하지 않습니다.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textTertiary,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Switch.adaptive(
                    value: _isEssential,
                    activeColor: AppColors.primary,
                    onChanged: (val) {
                      setState(() => _isEssential = val);
                      widget.onToggleEssential(val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '단계별 해지 경로 안내',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: sub.cancelUrl));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              backgroundColor: AppColors.textPrimary,
                              content: Text(
                                '공식 해지 페이지 주소가 복사되었습니다: ${sub.cancelUrl}',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.open_in_new_rounded,
                          size: 14,
                          color: AppColors.primary,
                        ),
                        label: const Text(
                          '해지 링크 복사',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ...sub.cancelSteps.asMap().entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              '${entry.key + 1}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              entry.value,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.positive,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _confirmCancelCompletion,
                      child: Text(
                        '해지 완료 처리 (월 ${_formatCurrency(sub.price)}원 방어)',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Center(
              child: TextButton(
                onPressed: _confirmDeleteRecord,
                child: const Text(
                  '구독 기록 삭제하기',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textTertiary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textTertiary),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  String _formatCurrency(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }
}

// -----------------------------------------------------------------------------
// [PRD 5.2] 새 구독 등록 / 수정 화면 (+ 스크린샷 OCR 일괄 찾기 통합)
// -----------------------------------------------------------------------------
class AddSubscriptionScreen extends StatefulWidget {
  final Subscription? existingSubscription;

  const AddSubscriptionScreen({super.key, this.existingSubscription});

  @override
  State<AddSubscriptionScreen> createState() => _AddSubscriptionScreenState();
}

class _AddSubscriptionScreenState extends State<AddSubscriptionScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  ServicePreset? _matchedPreset;
  List<ServicePreset> _filteredPresets = [];

  bool _isFreeTrial = false;
  bool _isAnnual = false;
  bool _isEssential = false;
  bool _isOcrProcessing = false;
  DateTime _selectedStartDate = DateTime.now();
  int _trialDays = 7;

  String _selectedCategory = 'OTT';
  int _targetCount = 4;

  final List<String> _categories = ['OTT', 'AI', '쇼핑', '음악', '클라우드', '기타'];

  @override
  void initState() {
    super.initState();
    final existing = widget.existingSubscription;
    if (existing != null) {
      _nameController.text = existing.name;
      _priceController.text = existing.rawPrice.toString();
      _isFreeTrial = existing.isFreeTrial;
      _isAnnual = existing.isAnnual;
      _isEssential = existing.isEssential;
      _selectedStartDate = existing.lastPaidDate;
      _selectedCategory = existing.category;
      _targetCount = existing.targetCount;
    }
    _nameController.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameController.removeListener(_onNameChanged);
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _scanScreenshotFromGallery() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
      );
      if (image == null) return;

      setState(() => _isOcrProcessing = true);
      String extractedText = '';

      if (kIsWeb) {
        final bytes = await image.readAsBytes();
        final base64Image =
            'data:${image.mimeType ?? 'image/png'};base64,${base64Encode(bytes)}';

        final jsText = await _recognizeSubscriptionImage(base64Image.toJS)
            .toDart;
        extractedText = jsText.toDart;
      } else {
        final inputImage = InputImage.fromFilePath(image.path);
        final textRecognizer = TextRecognizer(
          script: TextRecognitionScript.korean,
        );
        try {
          final RecognizedText recognizedText = await textRecognizer
              .processImage(inputImage);
          extractedText = recognizedText.text;
        } finally {
          await textRecognizer.close();
        }
      }

      final parsedList = SubscriptionOcrParser.parse(extractedText);

      if (!mounted) return;
      setState(() => _isOcrProcessing = false);

      if (parsedList.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('정기구독 내역을 찾지 못했습니다. 금액(₩)이 보이는 구독 화면을 올려주세요.'),
          ),
        );
        return;
      }

      _showOcrResultBottomSheet(parsedList);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isOcrProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('이미지를 분석하는 중 오류가 발생했습니다: $e'),
        ),
      );
    }
  }

  void _runSampleOcrDemo() {
    const sampleCapturedText = '''
    App Store 구독 관리
    유튜브 프리미엄
    ₩14,900/월 · 2026년 12월 15일 갱신
    Spotify 개인 요금제
    10,900원 · 다음 결제일 2026.12.08
    토스 카드 결제 내역
    쿠팡 34,200원 (일반 쇼핑 - 자동 제외 대상)
    쿠팡 7,890원 (와우 멤버십)
    네이버 4,900원
    ''';

    final parsedList = SubscriptionOcrParser.parse(sampleCapturedText);
    _showOcrResultBottomSheet(parsedList);
  }

  void _editParsedItemName(
    BuildContext context,
    ParsedOcrSubscription item,
    StateSetter setSheetState,
  ) {
    final editController = TextEditingController(text: item.name);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text(
          '서비스명 수정',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: editController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: '구독 서비스 이름 입력',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              '취소',
              style: TextStyle(color: AppColors.textTertiary),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final updated = editController.text.trim();
              if (updated.isNotEmpty) {
                setSheetState(() {
                  item.name = updated;
                });
              }
              Navigator.pop(dialogContext);
            },
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  // 정기결제 / 무료 체험 / 필수 지출 3단 선택 칩 위젯
  Widget _buildSubscriptionTypeSelector(
    ParsedOcrSubscription item,
    StateSetter setSheetState,
  ) {
    const options = [
      (
        type: OcrSubscriptionType.regular,
        label: '정기결제',
        activeBg: AppColors.primaryLight,
        activeText: AppColors.primary,
        activeBorder: AppColors.primary,
      ),
      (
        type: OcrSubscriptionType.freeTrial,
        label: '무료 체험',
        activeBg: AppColors.warningLight,
        activeText: AppColors.warning,
        activeBorder: AppColors.warning,
      ),
      (
        type: OcrSubscriptionType.essential,
        label: '필수 지출',
        activeBg: AppColors.textPrimary,
        activeText: Colors.white,
        activeBorder: AppColors.textPrimary,
      ),
    ];

    return Row(
      children: options.map((opt) {
        final isSelected = item.subscriptionType == opt.type;
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: GestureDetector(
            onTap: () {
              setSheetState(() {
                item.subscriptionType = opt.type;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected ? opt.activeBg : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected ? opt.activeBorder : AppColors.border,
                ),
              ),
              child: Text(
                opt.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? opt.activeText : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  void _showOcrResultBottomSheet(List<ParsedOcrSubscription> items) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final selectedItems = items.where((e) => e.isSelected).toList();

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Text(
                        '스크린샷에서 찾은 정기구독',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${items.length}건 발견',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '각 항목의 구독 유형(정기결제·무료 체험·필수 지출)을 선택한 뒤 등록해 주세요.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 380),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final preset = item.matchedPreset;

                        return InkWell(
                          onTap: () {
                            setSheetState(() {
                              item.isSelected = !item.isSelected;
                            });
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(8, 12, 10, 12),
                            decoration: BoxDecoration(
                              color: item.isSelected
                                  ? AppColors.primaryLight.withOpacity(0.28)
                                  : AppColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: item.isSelected
                                    ? AppColors.primary
                                    : AppColors.border,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Checkbox(
                                      value: item.isSelected,
                                      activeColor: AppColors.primary,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      onChanged: (val) {
                                        setSheetState(() {
                                          item.isSelected = val ?? false;
                                        });
                                      },
                                    ),
                                    Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color:
                                            (preset?.brandColor ??
                                                    AppColors.primary)
                                                .withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        preset?.iconSymbol ??
                                            item.name.characters.first,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color:
                                              preset?.brandColor ??
                                              AppColors.primary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '월 ${_formatCurrency(item.price)}원 · ${item.matchReason}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: '이름 수정',
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                        color: AppColors.textTertiary,
                                      ),
                                      onPressed: () => _editParsedItemName(
                                        context,
                                        item,
                                        setSheetState,
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: 48,
                                    top: 6,
                                  ),
                                  child: _buildSubscriptionTypeSelector(
                                    item,
                                    setSheetState,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: selectedItems.isEmpty
                          ? null
                          : () {
                              final newSubscriptions = selectedItems
                                  .asMap()
                                  .entries
                                  .map((e) => e.value.toSubscription(e.key))
                                  .toList();
                              Navigator.pop(sheetContext);
                              Navigator.pop(context, newSubscriptions);
                            },
                      child: Text(
                        selectedItems.isEmpty
                            ? '등록할 구독을 선택해 주세요'
                            : '선택한 ${selectedItems.length}개 구독 한 번에 등록하기',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  DateTime get _calculatedNextBillingDate {
    if (_isFreeTrial) {
      return _selectedStartDate.add(Duration(days: _trialDays));
    }
    if (_isAnnual) {
      final targetYear = _selectedStartDate.year + 1;
      final lastDayOfMonth = DateTime(
        targetYear,
        _selectedStartDate.month + 1,
        0,
      ).day;
      final day = _selectedStartDate.day > lastDayOfMonth
          ? lastDayOfMonth
          : _selectedStartDate.day;
      return DateTime(targetYear, _selectedStartDate.month, day);
    } else {
      final targetYear = _selectedStartDate.month == 12
          ? _selectedStartDate.year + 1
          : _selectedStartDate.year;
      final targetMonth = _selectedStartDate.month == 12
          ? 1
          : _selectedStartDate.month + 1;
      final lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
      final day = _selectedStartDate.day > lastDayOfMonth
          ? lastDayOfMonth
          : _selectedStartDate.day;
      return DateTime(targetYear, targetMonth, day);
    }
  }

  void _onNameChanged() {
    final query = _nameController.text.trim().toLowerCase();
    if (query.isEmpty) {
      setState(() {
        _filteredPresets = [];
        _matchedPreset = null;
      });
      return;
    }

    final matches = kServicePresets.where((preset) {
      final inName = preset.name.toLowerCase().contains(query);
      final inKeywords = preset.keywords.any(
        (k) => k.toLowerCase().contains(query),
      );
      return inName || inKeywords;
    }).toList();

    setState(() {
      _filteredPresets = matches;
    });
  }

  void _applyPreset(ServicePreset preset) {
    setState(() {
      _matchedPreset = preset;
      _filteredPresets = [];
      _selectedCategory = preset.category;
      _targetCount = preset.targetCount;
      _isAnnual = false;
      _isEssential = preset.category == '클라우드';
      _priceController.text = preset.defaultPrice.toString();

      _nameController.removeListener(_onNameChanged);
      _nameController.text = preset.name;
      _nameController.selection = TextSelection.fromPosition(
        TextPosition(offset: preset.name.length),
      );
      _nameController.addListener(_onNameChanged);
    });
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedStartDate,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 30)),
      helpText: _isFreeTrial ? '무료 체험 시작일 선택' : '최근 결제일 선택',
      confirmText: '확인',
      cancelText: '취소',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() => _selectedStartDate = picked);
    }
  }

  void _submit() {
    final name = _nameController.text.trim();
    final rawPrice =
        int.tryParse(_priceController.text.replaceAll(',', '').trim()) ?? 0;

    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('서비스 이름을 입력해 주세요.')));
      return;
    }
    if (rawPrice <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('결제 금액을 입력해 주세요.')));
      return;
    }

    final monthlyPrice = _isAnnual ? (rawPrice ~/ 12) : rawPrice;
    final existing = widget.existingSubscription;

    final result = Subscription(
      id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      category: _matchedPreset?.category ?? _selectedCategory,
      price: monthlyPrice,
      rawPrice: rawPrice,
      isAnnual: _isAnnual,
      lastPaidDate: _selectedStartDate,
      billingDate: _calculatedNextBillingDate,
      isFreeTrial: _isFreeTrial,
      targetCount: _targetCount,
      bepBasis: _matchedPreset?.bepBasis ?? '단건 이용 단가 비교 기준',
      cancelSteps:
          _matchedPreset?.cancelSteps ??
          existing?.cancelSteps ??
          ['해당 서비스 앱 또는 웹페이지 로그인', '계정 및 멤버십 설정 메뉴 진입', '구독 해지 버튼 선택 후 완료'],
      cancelUrl:
          _matchedPreset?.cancelUrl ??
          existing?.cancelUrl ??
          'https://www.google.com',
      isCanceled: false,
      isEssential: _isFreeTrial ? false : _isEssential,
      iconSymbol:
          _matchedPreset?.iconSymbol ??
          existing?.iconSymbol ??
          name.characters.first.toUpperCase(),
      brandColor:
          _matchedPreset?.brandColor ??
          existing?.brandColor ??
          AppColors.primary,
    );

    Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final isEditMode = widget.existingSubscription != null;
    final nextDate = _calculatedNextBillingDate;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? '구독 정보 수정' : '새 구독 등록'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isEditMode) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withOpacity(0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.document_scanner_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '스크린샷으로 한 번에 구독 찾기',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                '앱스토어·구글플레이 구독 화면이나 토스 캡처를 올려주세요.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: _isOcrProcessing
                                ? null
                                : _scanScreenshotFromGallery,
                            icon: _isOcrProcessing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.photo_library_outlined,
                                    size: 17,
                                  ),
                            label: Text(
                              _isOcrProcessing ? '텍스트 분석 중...' : '캡처 이미지 선택',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.textSecondary,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onPressed: _runSampleOcrDemo,
                          child: const Text(
                            '시연용 샘플',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            const Text(
              '서비스명',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: '예: 넷플릭스, ChatGPT, 쿠팡 와우',
                hintStyle: const TextStyle(
                  color: AppColors.textTertiary,
                  fontWeight: FontWeight.normal,
                ),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
                suffixIcon: _nameController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.cancel_rounded,
                          size: 18,
                          color: AppColors.textTertiary,
                        ),
                        onPressed: () {
                          _nameController.clear();
                          _priceController.clear();
                        },
                      )
                    : null,
              ),
            ),

            if (_filteredPresets.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: _filteredPresets.map((preset) {
                    return ListTile(
                      dense: true,
                      onTap: () => _applyPreset(preset),
                      leading: CircleAvatar(
                        radius: 14,
                        backgroundColor: preset.brandColor.withOpacity(0.12),
                        child: Text(
                          preset.iconSymbol,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: preset.brandColor,
                          ),
                        ),
                      ),
                      title: Text(
                        preset.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      trailing: Text(
                        '${_formatCurrency(preset.defaultPrice)}원/월',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],

            if (_matchedPreset == null) ...[
              const SizedBox(height: 16),
              const Text(
                '카테고리',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _categories.map((cat) {
                  final isSelected = _selectedCategory == cat;
                  return ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: AppColors.primaryLight,
                    backgroundColor: AppColors.surface,
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    side: BorderSide(
                      color: isSelected ? AppColors.primary : AppColors.border,
                    ),
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isFreeTrial ? '유료 전환 후 결제 금액' : '결제 금액',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _buildCycleSegment(
                        '월간',
                        !_isAnnual,
                        () => setState(() => _isAnnual = false),
                      ),
                      _buildCycleSegment(
                        '연간',
                        _isAnnual,
                        () => setState(() => _isAnnual = true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: const TextStyle(color: AppColors.textTertiary),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                suffixText: _isAnnual ? '원 / 년' : '원 / 월',
                suffixStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),

            if (_matchedPreset != null && _matchedPreset!.tiers.length > 1) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _matchedPreset!.tiers.map((tier) {
                  final isCurrent =
                      _priceController.text == tier.price.toString();
                  return ActionChip(
                    backgroundColor: isCurrent
                        ? AppColors.primaryLight
                        : AppColors.surface,
                    side: BorderSide(
                      color: isCurrent ? AppColors.primary : AppColors.border,
                    ),
                    label: Text(
                      '${tier.tierName} (${_formatCurrency(tier.price)}원)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isCurrent
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: isCurrent
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        _isAnnual = false;
                        _priceController.text = tier.price.toString();
                      });
                    },
                  );
                }).toList(),
              ),
            ],

            if (_isAnnual &&
                (int.tryParse(_priceController.text) ?? 0) > 0) ...[
              const SizedBox(height: 6),
              Text(
                '월 환산 지출액: 월 ${_formatCurrency((int.tryParse(_priceController.text) ?? 0) ~/ 12)}원 (소수점 이하 버림)',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '무료 체험 중',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '유료 전환 D-3 · D-1 사전 알림이 발송됩니다.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                      Switch.adaptive(
                        value: _isFreeTrial,
                        activeColor: AppColors.primary,
                        onChanged: (val) => setState(() => _isFreeTrial = val),
                      ),
                    ],
                  ),
                  if (_isFreeTrial) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '체험 기간',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Row(
                          children: [7, 14, 30].map((days) {
                            final isSelected = _trialDays == days;
                            return Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: ChoiceChip(
                                label: Text(days == 30 ? '1개월' : '$days일'),
                                selected: isSelected,
                                selectedColor: AppColors.warningLight,
                                backgroundColor: AppColors.background,
                                labelStyle: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? AppColors.warning
                                      : AppColors.textSecondary,
                                ),
                                side: BorderSide(
                                  color: isSelected
                                      ? AppColors.warning
                                      : AppColors.border,
                                ),
                                onSelected: (_) =>
                                    setState(() => _trialDays = days),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            InkWell(
              onTap: _pickStartDate,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isFreeTrial ? '무료 체험 시작일' : '최근 결제일',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_selectedStartDate.year}년 ${_selectedStartDate.month}월 ${_selectedStartDate.day}일',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isFreeTrial
                              ? '유료 전환 예정일: ${nextDate.year}.${nextDate.month}.${nextDate.day}'
                              : '다음 결제 예정일: ${nextDate.year}.${nextDate.month}.${nextDate.day}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: AppColors.textTertiary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '손익분기(BEP) 최소 이용 횟수',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            '대체재 단가 기준 본전 판단 횟수',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () {
                              if (_targetCount > 1)
                                setState(() => _targetCount--);
                            },
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              size: 22,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '월 $_targetCount회',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          IconButton(
                            onPressed: () => setState(() => _targetCount++),
                            icon: const Icon(
                              Icons.add_circle_outline,
                              size: 22,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (!_isFreeTrial) ...[
                    const SizedBox(height: 10),
                    const Divider(),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '필수 지출로 등록 (결산 제외)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                '해지 대상이 아닌 필수 고정 지출일 경우 켜주세요.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: _isEssential,
                          activeColor: AppColors.primary,
                          onChanged: (val) =>
                              setState(() => _isEssential = val),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _submit,
                child: Text(
                  isEditMode ? '수정 내용 저장' : '구독 등록 완료',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCycleSegment(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  String _formatCurrency(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }
}

// -----------------------------------------------------------------------------
// [PRD 5.4] 통합 알림함 (D-3 · D-1 사전 통합 알림 이력)
// -----------------------------------------------------------------------------
class NotificationInboxScreen extends StatelessWidget {
  final List<NotificationDigestItem> notifications;
  final List<Subscription> subscriptions;
  final ValueChanged<Subscription> onSelectSubscription;

  const NotificationInboxScreen({
    super.key,
    required this.notifications,
    required this.subscriptions,
    required this.onSelectSubscription,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('통합 알림함')),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: notifications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = notifications[index];
          final targetSub = subscriptions
              .where(
                (s) =>
                    item.targetSubscriptionIds.contains(s.id) && !s.isCanceled,
              )
              .firstOrNull;

          return Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: targetSub != null
                  ? () => onSelectSubscription(targetSub)
                  : null,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.badgeText,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        Text(
                          item.dateLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.description,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                    ),
                    if (targetSub != null) ...[
                      const SizedBox(height: 12),
                      const Row(
                        children: [
                          Text(
                            '구독 상세 및 해지 가이드 확인하기',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
