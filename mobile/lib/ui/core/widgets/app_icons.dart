import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Exact 1.5px hairline inline SVG icons extracted from the Stitch UI specs.
abstract final class AppIcons {
  static Widget _svg(String body, {double size = 20, Color? color}) {
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">$body</svg>';
    return SvgPicture.string(
      svg,
      width: size,
      height: size,
      colorFilter: color != null ? ColorFilter.mode(color, BlendMode.srcIn) : null,
    );
  }

  static Widget bell({double size = 20, Color? color}) => _svg(
        '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M10.3 21a1.94 1.94 0 0 0 3.4 0" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget brandMark({double size = 16, Color? color, double strokeWidth = 1.75, double rx = 3}) => _svg(
        '<rect width="18" height="18" x="3" y="3" rx="$rx" fill="none" stroke="currentColor" stroke-width="$strokeWidth" stroke-linecap="round" stroke-linejoin="round"/>'
        '<polygon points="10 8 16 12 10 16 10 8" fill="currentColor" stroke="none"/>',
        size: size,
        color: color,
      );

  static Widget search({double size = 20, Color? color}) => _svg(
        '<circle cx="11" cy="11" r="8" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="m21 21-4.3-4.3" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget mic({double size = 20, Color? color}) => _svg(
        '<path d="M12 2a3 3 0 0 0-3 3v7a3 3 0 0 0 6 0V5a3 3 0 0 0-3-3Z" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M19 10v2a7 7 0 0 1-14 0v-2" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<line x1="12" x2="12" y1="19" y2="22" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
        size: size,
        color: color,
      );

  static Widget home({double size = 20, Color? color, bool active = false}) => _svg(
        '<path d="M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8" fill="none" stroke="currentColor" stroke-width="${active ? 1.75 : 1.5}" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M3 10a2 2 0 0 1 .709-1.528l7-5.999a2 2 0 0 1 2.582 0l7 5.999A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z" fill="none" stroke="currentColor" stroke-width="${active ? 1.75 : 1.5}" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget user({double size = 20, Color? color, bool active = false}) => _svg(
        '<path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2" fill="none" stroke="currentColor" stroke-width="${active ? 1.75 : 1.5}" stroke-linecap="round" stroke-linejoin="round"/>'
        '<circle cx="12" cy="7" r="4" fill="none" stroke="currentColor" stroke-width="${active ? 1.75 : 1.5}" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget playFilled({double size = 20, Color? color}) => _svg(
        '<polygon points="6 3 20 12 6 21 6 3" fill="currentColor"/>',
        size: size,
        color: color,
      );

  static Widget pauseFilled({double size = 20, Color? color}) => _svg(
        '<rect x="6" y="4" width="4" height="16" rx="1" fill="currentColor"/>'
        '<rect x="14" y="4" width="4" height="16" rx="1" fill="currentColor"/>',
        size: size,
        color: color,
      );

  static Widget pauseOutline({double size = 16, Color? color}) => _svg(
        '<rect x="6" y="4" width="4" height="16" rx="1" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/>'
        '<rect x="14" y="4" width="4" height="16" rx="1" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget chevronLeft({double size = 20, Color? color}) => _svg(
        '<path d="m15 18-6-6 6-6" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget chevronRight({double size = 20, Color? color}) => _svg(
        '<path d="m9 18 6-6-6-6" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget bookmark({double size = 20, Color? color, bool filled = false}) => _svg(
        '<path d="m19 21-7-4-7 4V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v16z" fill="${filled ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget starFilled({double size = 20, Color? color}) => _svg(
        '<polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2" fill="currentColor"/>',
        size: size,
        color: color,
      );

  static Widget clock({double size = 20, Color? color}) => _svg(
        '<circle cx="12" cy="12" r="10" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/>'
        '<polyline points="12 6 12 12 16 14" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget cast({double size = 20, Color? color}) => _svg(
        '<path d="M2 8V6a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-6" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M2 12a9 9 0 0 1 8 8" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M2 16a5 5 0 0 1 4 4" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<line x1="2" x2="2.01" y1="20" y2="20" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
        size: size,
        color: color,
      );

  static Widget captions({double size = 14, Color? color}) => _svg(
        '<rect width="18" height="14" x="3" y="5" rx="2" ry="2" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M7 15h4M15 15h2M7 11h2M13 11h4" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget rewind10({double size = 20, Color? color}) => _svg(
        '<path d="M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M3 3v5h5" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget forward10({double size = 20, Color? color}) => _svg(
        '<path d="M21 12a9 9 0 1 1-9-9c2.52 0 4.93 1 6.74 2.74L21 8" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M21 3v5h-5" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget fullscreen({double size = 16, Color? color}) => _svg(
        '<path d="M8 3H5a2 2 0 0 0-2 2v3m18 0V5a2 2 0 0 0-2-2h-3m0 18h3a2 2 0 0 0 2-2v-3M3 16v3a2 2 0 0 0 2 2h3" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget thumbsUp({double size = 20, Color? color, bool filled = false}) => _svg(
        '<path d="M7 10v12" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M15 5.88 14 10h5.83a2 2 0 0 1 1.92 2.56l-2.33 8A2 2 0 0 1 17.5 22H4a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2h2.76a2 2 0 0 0 1.79-1.11L12 2a3.13 3.13 0 0 1 3 3.88Z" fill="${filled ? 'currentColor' : 'none'}" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget download({double size = 20, Color? color}) => _svg(
        '<path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<polyline points="7 10 12 15 17 10" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<line x1="12" x2="12" y1="15" y2="3" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
        size: size,
        color: color,
      );

  static Widget share({double size = 20, Color? color}) => _svg(
        '<circle cx="18" cy="5" r="3" fill="none" stroke="currentColor" stroke-width="1.5"/>'
        '<circle cx="6" cy="12" r="3" fill="none" stroke="currentColor" stroke-width="1.5"/>'
        '<circle cx="18" cy="19" r="3" fill="none" stroke="currentColor" stroke-width="1.5"/>'
        '<line x1="8.59" x2="15.42" y1="13.51" y2="17.49" stroke="currentColor" stroke-width="1.5"/>'
        '<line x1="15.41" x2="8.59" y1="6.51" y2="10.49" stroke="currentColor" stroke-width="1.5"/>',
        size: size,
        color: color,
      );

  static Widget settings({double size = 20, Color? color}) => _svg(
        '<path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<circle cx="12" cy="12" r="3" fill="none" stroke="currentColor" stroke-width="1.5"/>',
        size: size,
        color: color,
      );

  static Widget storage({double size = 20, Color? color}) => _svg(
        '<rect width="18" height="12" x="3" y="6" rx="2" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M7 12h.01M11 12h6" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget check({double size = 14, Color? color}) => _svg(
        '<path d="M20 6 9 17l-5-5" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget checkCircle({double size = 14, Color? color}) => _svg(
        '<circle cx="12" cy="12" r="10" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="m9 12 2 2 4-4" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget crown({double size = 14, Color? color}) => _svg(
        '<path d="M11.562 3.266a.5.5 0 0 1 .876 0L15.39 8.87a1 1 0 0 0 1.516.294L21.183 5.5a.5.5 0 0 1 .798.519l-2.834 10.246a1 1 0 0 1-.956.734H5.81a1 1 0 0 1-.957-.734L2.02 6.02a.5.5 0 0 1 .798-.519l4.276 3.664a1 1 0 0 0 1.516-.294z" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M5 21h14" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round"/>',
        size: size,
        color: color,
      );

  static Widget eye({double size = 20, Color? color, bool off = false}) => _svg(
        off
            ? '<path d="M10.733 5.076a10.744 10.744 0 0 1 11.205 6.575 1 1 0 0 1 0 .696 10.747 10.747 0 0 1-1.444 2.49" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
                '<path d="M14.084 14.158a3 3 0 0 1-4.242-4.242" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
                '<path d="M17.479 17.499a10.75 10.75 0 0 1-15.417-5.151 1 1 0 0 1 0-.696 10.75 10.75 0 0 1 4.446-5.143" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
                '<path d="m2 2 20 20" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>'
            : '<path d="M2.062 12.348a1 1 0 0 1 0-.696 10.75 10.75 0 0 1 19.876 0 1 1 0 0 1 0 .696 10.75 10.75 0 0 1-19.876 0" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
                '<circle cx="12" cy="12" r="3" fill="none" stroke="currentColor" stroke-width="1.5"/>',
        size: size,
        color: color,
      );

  static Widget google({double size = 20, Color? color}) => _svg(
        '<path fill="currentColor" d="M21.35 11.1h-9.17v2.73h6.51c-.33 3.81-3.5 5.44-6.5 5.44C8.36 19.27 5 16.25 5 12c0-4.1 3.2-7.27 7.2-7.27 3.09 0 4.9 1.97 4.9 1.97L19 4.72S16.56 2 12.1 2C6.42 2 2.03 6.8 2.03 12c0 5.05 4.13 10 10.22 10 5.35 0 9.25-3.67 9.25-9.09 0-1.15-.15-1.81-.15-1.81Z"/>',
        size: size,
        color: color,
      );

  static Widget mail({double size = 20, Color? color}) => _svg(
        '<rect width="20" height="16" x="2" y="4" rx="2" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="m22 7-8.97 5.7a1.94 1.94 0 0 1-2.06 0L2 7" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>',
        size: size,
        color: color,
      );

  static Widget phone({double size = 20, Color? color}) => _svg(
        '<rect width="14" height="20" x="5" y="2" rx="2" ry="2" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>'
        '<path d="M12 18h.01" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
        size: size,
        color: color,
      );
}
