import 'package:material_ui/material_ui.dart';

import '../desktop/desktop_home.dart';
import '../main.dart';

class DesktopWindow extends StatefulWidget {
  const DesktopWindow({
    super.key,
    required this.window,
    required this.onClose,
    required this.onMinimize,
    required this.onFront,
  });

  final DeskWindow window;
  final VoidCallback onClose;
  final VoidCallback onMinimize;
  final VoidCallback onFront;

  @override
  State<DesktopWindow> createState() => _DesktopWindowState();
}

class _DesktopWindowState extends State<DesktopWindow> {
  Offset? dragStart;
  double originX = 0;
  double originY = 0;
  double originW = 0;
  double originH = 0;

  void _toggleMaximize(Size size) {
    final w = widget.window;
    setState(() {
      if (w.maximized) {
        w.x = originX;
        w.y = originY;
        w.width = originW;
        w.height = originH;
        w.maximized = false;
      } else {
        originX = w.x;
        originY = w.y;
        originW = w.width;
        originH = w.height;
        w.x = 0;
        w.y = 42;
        w.width = size.width;
        w.height = size.height - 94;
        w.maximized = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.window;
    final size = MediaQuery.sizeOf(context);
    return GestureDetector(
      onTap: widget.onFront,
      child: Material(
        elevation: w.lite ? 0 : 16,
        color: const Color(0xff171717),
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            GestureDetector(
              onPanStart: (details) {
                widget.onFront();
                dragStart = details.globalPosition;
                originX = w.x;
                originY = w.y;
              },
              onPanUpdate: (details) {
                if (dragStart == null) return;
                setState(() {
                  w.x = (originX + details.globalPosition.dx - dragStart!.dx)
                      .clamp(0.0, (size.width - 100).clamp(0.0, double.infinity));
                  w.y = (originY + details.globalPosition.dy - dragStart!.dy)
                      .clamp(42.0, (size.height - 80).clamp(42.0, double.infinity));
                });
              },
              child: Container(
                height: 42,
                color: const Color(0xff222222),
                padding: const EdgeInsets.only(left: 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.desktop_windows_outlined,
                      color: gold,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        w.title,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: widget.onMinimize,
                      icon: const Icon(
                        Icons.minimize,
                        color: Color(0xff8A8A8A),
                        size: 17,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _toggleMaximize(size),
                      icon: const Icon(
                        Icons.crop_square,
                        color: Color(0xff8A8A8A),
                        size: 17,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: widget.onClose,
                      icon: const Icon(
                        Icons.close,
                        color: Color(0xff8A8A8A),
                        size: 17,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: widget.window.child),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (details) {
                dragStart = details.globalPosition;
                originW = w.width;
                originH = w.height;
              },
              onPanUpdate: (details) {
                if (dragStart == null) return;
                setState(() {
                  if (w.maximized) return;
                  w.width = (originW + details.globalPosition.dx - dragStart!.dx)
                      .clamp(
                    300.0,
                    (size.width - w.x).clamp(300.0, double.infinity),
                  );
                  w.height =
                      (originH + details.globalPosition.dy - dragStart!.dy)
                          .clamp(
                    180.0,
                    (size.height - w.y - 52)
                        .clamp(180.0, double.infinity),
                  );
                });
              },
              child: const Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: EdgeInsets.all(5),
                  child: Icon(Icons.open_in_full, size: 13, color: gold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
