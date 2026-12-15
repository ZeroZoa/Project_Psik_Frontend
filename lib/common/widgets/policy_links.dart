import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';

/// 이용약관 · 개인정보처리방침 링크 (web/terms.html, web/privacy.html 정적 페이지를 새 탭으로 연다)
class PolicyLinks extends StatelessWidget {
  const PolicyLinks({super.key});

  // 웹은 현재 도메인 기준(로컬/운영 모두 동작), 모바일은 운영 주소
  static Uri _pageUri(String path) =>
      kIsWeb ? Uri.base.resolve('/$path') : Uri.parse('https://psik.kr/$path');

  Future<void> _open(String path) async {
    await launchUrl(_pageUri(path), webOnlyWindowName: '_blank');
  }

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 12, color: AppColors.textSub2);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _LinkText(label: '이용약관', style: style, onTap: () => _open('terms.html')),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text('·', style: style),
        ),
        _LinkText(
          label: '개인정보처리방침',
          // 개인정보처리방침은 법적으로 눈에 띄게 표시해야 해서 굵게 강조
          style: style.copyWith(fontWeight: FontWeight.w700, color: AppColors.textBody),
          onTap: () => _open('privacy.html'),
        ),
      ],
    );
  }
}

class _LinkText extends StatelessWidget {
  const _LinkText({required this.label, required this.style, required this.onTap});

  final String label;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Text(label, style: style),
      ),
    );
  }
}
