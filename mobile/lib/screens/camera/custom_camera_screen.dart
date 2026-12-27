import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../theme/app_theme.dart';

class CustomCameraScreen extends StatefulWidget {
  const CustomCameraScreen({super.key});

  @override
  State<CustomCameraScreen> createState() => _CustomCameraScreenState();
}

class _CustomCameraScreenState extends State<CustomCameraScreen>
    with WidgetsBindingObserver {
  final ImagePicker _picker = ImagePicker();

  List<CameraDescription> _cameras = const [];
  int _selectedCameraIndex = 0;
  CameraController? _controller;

  bool _isInitializing = true;
  bool _isCapturing = false;
  String? _errorMessage;

  FlashMode _flashMode = FlashMode.off;
  double _minZoom = 1.0;
  double _maxZoom = 1.0;
  double _currentZoom = 1.0;
  double _baseZoom = 1.0;

  bool _showGrid = false;
  Offset? _focusPoint;
  Timer? _focusTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _discoverAndInitCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focusTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      _controller = null;
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCameraController(_cameras[_selectedCameraIndex]);
    }
  }

  Future<void> _discoverAndInitCamera() async {
    setState(() {
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      final cameras = await availableCameras();
      if (!mounted) return;

      if (cameras.isEmpty) {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Không tìm thấy camera trên thiết bị.';
        });
        return;
      }

      final backIndex = cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
      );
      _cameras = cameras;
      _selectedCameraIndex = backIndex >= 0 ? backIndex : 0;

      await _initCameraController(_cameras[_selectedCameraIndex]);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Không thể truy cập camera. Vui lòng kiểm tra quyền.';
      });
    }
  }

  Future<void> _initCameraController(CameraDescription camera) async {
    final previous = _controller;
    _controller = null;
    if (previous != null) {
      await previous.dispose();
    }

    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    try {
      await controller.initialize();
      final minZoom = await controller.getMinZoomLevel();
      final maxZoom = await controller.getMaxZoomLevel();

      // Front cameras often don't support flash; reset to off safely.
      FlashMode targetFlash = _flashMode;
      if (camera.lensDirection == CameraLensDirection.front) {
        targetFlash = FlashMode.off;
      }
      try {
        await controller.setFlashMode(targetFlash);
      } catch (_) {
        targetFlash = FlashMode.off;
      }

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _minZoom = minZoom;
        _maxZoom = maxZoom;
        _currentZoom = minZoom.clamp(1.0, maxZoom);
        _flashMode = targetFlash;
        _isInitializing = false;
        _errorMessage = null;
      });
    } on CameraException catch (e) {
      await controller.dispose();
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = e.description ?? 'Không thể khởi động camera.';
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isInitializing || _isCapturing) return;
    setState(() => _isInitializing = true);
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    await _initCameraController(_cameras[_selectedCameraIndex]);
  }

  Future<void> _cycleFlashMode() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_cameras[_selectedCameraIndex].lensDirection ==
        CameraLensDirection.front) {
      _showSnack('Camera trước không hỗ trợ đèn flash.');
      return;
    }

    final nextMode = switch (_flashMode) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.always,
      _ => FlashMode.off,
    };

    try {
      await controller.setFlashMode(nextMode);
      if (mounted) setState(() => _flashMode = nextMode);
    } catch (_) {
      _showSnack('Thiết bị không hỗ trợ chế độ flash này.');
    }
  }

  Future<void> _onTapFocus(
    TapDownDetails details,
    BoxConstraints constraints,
  ) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    final dx = (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0);
    final dy =
        (details.localPosition.dy / constraints.maxHeight).clamp(0.0, 1.0);

    setState(() => _focusPoint = details.localPosition);
    _focusTimer?.cancel();
    _focusTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _focusPoint = null);
    });

    try {
      await controller.setFocusPoint(Offset(dx, dy));
      await controller.setExposurePoint(Offset(dx, dy));
    } catch (_) {
      // Ignore on devices that don't support manual focus/exposure points
    }
  }

  Future<void> _setZoom(double zoom) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final clamped = zoom.clamp(_minZoom, _maxZoom);
    try {
      await controller.setZoomLevel(clamped);
      if (mounted) setState(() => _currentZoom = clamped);
    } catch (_) {}
  }

  void _cycleQuickZoom() {
    if (_maxZoom < 2.0) return;
    final target = _currentZoom < 1.8 ? 2.0 : 1.0;
    _setZoom(target);
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _isCapturing ||
        controller.value.isTakingPicture) {
      return;
    }

    setState(() => _isCapturing = true);
    try {
      final file = await controller.takePicture();
      if (!mounted) return;
      Navigator.of(context).pop<XFile>(file);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isCapturing = false);
      _showSnack('Chụp ảnh thất bại: $e');
    }
  }

  Future<void> _pickFromGallery() async {
    if (_isCapturing) return;
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      Navigator.of(context).pop<XFile>(file);
    } catch (e) {
      if (!mounted) return;
      _showSnack('Không thể mở thư viện ảnh: $e');
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.surfaceElevated,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  IconData get _flashIcon => switch (_flashMode) {
        FlashMode.auto => Icons.flash_auto_rounded,
        FlashMode.always => Icons.flash_on_rounded,
        _ => Icons.flash_off_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(child: _buildViewfinder()),
              ),
            ),
            _buildBottomControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _CircleIconButton(
            icon: Icons.close_rounded,
            tooltip: 'Đóng',
            onTap: () => Navigator.of(context).pop(),
          ),
          Row(
            children: [
              _CircleIconButton(
                icon: _flashIcon,
                tooltip: 'Đèn flash',
                isActive: _flashMode != FlashMode.off,
                onTap: _cycleFlashMode,
              ),
              if (_cameras.length > 1) ...[
                const SizedBox(width: 10),
                _CircleIconButton(
                  icon: Icons.cameraswitch_rounded,
                  tooltip: 'Xoay camera',
                  onTap: _switchCamera,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildViewfinder() {
    return AspectRatio(
      aspectRatio: 3 / 4,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppTheme.borderHighlight, width: 1.2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: _buildViewfinderContent(),
        ),
      ),
    );
  }

  Widget _buildViewfinderContent() {
    if (_isInitializing) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    if (_errorMessage != null ||
        _controller == null ||
        !_controller!.value.isInitialized) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              size: 48,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Camera chưa sẵn sàng.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _discoverAndInitCamera,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Thử lại'),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: _pickFromGallery,
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: const Text('Thư viện'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final controller = _controller!;
    final previewSize = controller.value.previewSize;

    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => _onTapFocus(details, constraints),
          onScaleStart: (_) => _baseZoom = _currentZoom,
          onScaleUpdate: (details) {
            if (details.scale != 1.0) {
              _setZoom(_baseZoom * details.scale);
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (previewSize != null)
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: previewSize.height,
                    height: previewSize.width,
                    child: CameraPreview(controller),
                  ),
                )
              else
                CameraPreview(controller),
              if (_showGrid)
                IgnorePointer(
                  child: CustomPaint(painter: _RuleOfThirdsPainter()),
                ),
              if (_focusPoint != null)
                Positioned(
                  left: _focusPoint!.dx - 28,
                  top: _focusPoint!.dy - 28,
                  child: IgnorePointer(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.primary,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              if (_maxZoom > 1.05)
                Positioned(
                  bottom: 14,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                      onTap: _cycleQuickZoom,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.background.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppTheme.borderHighlight),
                        ),
                        child: Text(
                          '${_currentZoom.toStringAsFixed(1)}x',
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBottomControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _CircleIconButton(
            icon: Icons.photo_library_outlined,
            tooltip: 'Chọn từ thư viện',
            size: 50,
            onTap: _pickFromGallery,
          ),
          GestureDetector(
            onTap: _capturePhoto,
            child: Container(
              width: 78,
              height: 78,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppTheme.textPrimary,
                  width: 3,
                ),
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isCapturing
                      ? AppTheme.primary.withValues(alpha: 0.7)
                      : AppTheme.textPrimary,
                ),
                child: _isCapturing
                    ? const Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: AppTheme.background,
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ),
          _CircleIconButton(
            icon: _showGrid ? Icons.grid_on_rounded : Icons.grid_off_rounded,
            tooltip: 'Lưới căn khung',
            size: 50,
            isActive: _showGrid,
            onTap: () => setState(() => _showGrid = !_showGrid),
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final double size;
  final bool isActive;

  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 44,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: isActive
                ? AppTheme.primary.withValues(alpha: 0.18)
                : AppTheme.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive
                  ? AppTheme.primary.withValues(alpha: 0.6)
                  : AppTheme.borderHighlight,
            ),
          ),
          child: Icon(
            icon,
            color: isActive ? AppTheme.primary : AppTheme.textPrimary,
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _RuleOfThirdsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..strokeWidth = 1;

    final thirdW = size.width / 3;
    final thirdH = size.height / 3;

    canvas.drawLine(Offset(thirdW, 0), Offset(thirdW, size.height), paint);
    canvas.drawLine(
      Offset(thirdW * 2, 0),
      Offset(thirdW * 2, size.height),
      paint,
    );
    canvas.drawLine(Offset(0, thirdH), Offset(size.width, thirdH), paint);
    canvas.drawLine(
      Offset(0, thirdH * 2),
      Offset(size.width, thirdH * 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
